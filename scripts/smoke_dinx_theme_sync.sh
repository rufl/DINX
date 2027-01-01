#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
theme_sync="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-sync-session-theme"
seed_palette="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/qt6ct/colors/DINX.conf"
for tool in dbus-run-session dconf; do
  command -v "$tool" >/dev/null 2>&1 || { printf 'smoke_dinx_theme_sync: missing tool: %s\n' "$tool" >&2; exit 1; }
done
[[ -x "$theme_sync" && -r "$seed_palette" ]] || {
  printf '%s\n' 'smoke_dinx_theme_sync: required session theme inputs are missing' >&2
  exit 1
}

tmp=$(mktemp -d)
cleanup() { rm -rf -- "$tmp"; }
trap cleanup EXIT HUP INT TERM
home="$tmp/home"
config_home="$tmp/config"
profile="$tmp/dconf-profile"
runtime="$tmp/runtime"
mkdir -p "$runtime" "$home" "$config_home/gtk-3.0" "$config_home/gtk-4.0" \
  "$config_home/qt6ct/colors" "$config_home/dconf"
chmod 700 "$runtime"
printf 'user-db:user\n' >"$profile"
cp "$seed_palette" "$config_home/qt6ct/colors/DINX.conf"
for version in 3.0 4.0; do
  printf '[Settings]\ngtk-icon-theme-name=MoreWaita\n' >"$config_home/gtk-$version/settings.ini"
  chmod 640 "$config_home/gtk-$version/settings.ini"
done
cat >"$config_home/qt6ct/qt6ct.conf" <<'INI'
[Appearance]
icon_theme=MoreWaita
style=Fusion
[Fonts]
general="Noto Sans,10"
INI

env HOME="$home" XDG_CONFIG_HOME="$config_home" XDG_RUNTIME_DIR="$runtime" DCONF_PROFILE="$profile" GIO_USE_VFS=local \
  dbus-run-session -- bash -s -- "$theme_sync" "$config_home" "$tmp" <<'BASH'
set -euo pipefail
theme_sync=$1 config_home=$2 tmp=$3
color_scheme_key=/org/gnome/desktop/interface/color-scheme
button_layout_key=/org/gnome/desktop/wm/preferences/button-layout

ini_value() {
  awk -F= -v key="$2" '$1 == key { value = $2; found = 1 } END { if (found) print value }' "$1"
}
run_sync() {
  "$theme_sync" >"$tmp/stdout" 2>"$tmp/stderr"
}

# Missing settings receive stock dark defaults, not optional GTK families.
run_sync
[[ $(dconf read "$color_scheme_key") == "'prefer-dark'" ]]
for gtk_version in 3.0 4.0; do
  settings="$config_home/gtk-$gtk_version/settings.ini"
  [[ $(ini_value "$settings" gtk-application-prefer-dark-theme) == 1 ]]
  [[ $(ini_value "$settings" gtk-theme-name) == adw-gtk3-dark ]]
  [[ $(ini_value "$settings" gtk-icon-theme-name) == MoreWaita ]]
  [[ $(stat -c '%a' "$settings") == 640 ]]
done
qt_config="$config_home/qt6ct/qt6ct.conf"
[[ $(ini_value "$qt_config" color_scheme_path) == "$config_home/qt6ct/colors/DINX.conf" ]]
[[ $(ini_value "$qt_config" custom_palette) == true ]]
[[ $(ini_value "$qt_config" icon_theme) == MoreWaita ]]
[[ $(ini_value "$qt_config" style) == Fusion ]]
grep -Fqx 'general="Noto Sans,10"' "$qt_config"
[[ -z "$(find "$config_home" -name "*.tmp.*" -print -quit)" ]]

# Repeated login leaves toolkit settings byte-for-byte unchanged.
for settings_dir in gtk-3.0 gtk-4.0 qt6ct; do
  cp -a "$config_home/$settings_dir" "$tmp/snapshot-$settings_dir"
done
run_sync
for settings_dir in gtk-3.0 gtk-4.0 qt6ct; do
  diff -r "$tmp/snapshot-$settings_dir" "$config_home/$settings_dir"
done

# Explicit user choices survive, including light preferences and custom Qt colors.
dconf write "$color_scheme_key" "'prefer-light'"
dconf write "$button_layout_key" "'close:minimize'"
for gtk_version in 3.0 4.0; do
  settings="$config_home/gtk-$gtk_version/settings.ini"
  printf '[Settings]\ngtk-theme-name=UserChosen\ngtk-application-prefer-dark-theme=0\ngtk-decoration-layout=close:minimize\ngtk-icon-theme-name=UserIcons\n' >"$settings"
  cp "$settings" "$tmp/user-gtk-$gtk_version.ini"
done
cat >"$qt_config" <<'INI'
[Appearance]
color_scheme_path=/custom/User.conf
custom_palette=false
icon_theme=UserIcons
style=Fusion
[Fonts]
general="Noto Sans,12"
INI
cp "$qt_config" "$tmp/user-qt6ct.conf"
run_sync
[[ $(dconf read "$color_scheme_key") == "'prefer-light'" ]]
[[ $(dconf read "$button_layout_key") == "'close:minimize'" ]]
for gtk_version in 3.0 4.0; do
  cmp "$tmp/user-gtk-$gtk_version.ini" "$config_home/gtk-$gtk_version/settings.ini"
done
cmp "$tmp/user-qt6ct.conf" "$qt_config"

# Explicit Apply changes both toolkits and dconf, but not icons, fonts or chrome.
for variant in light dark; do
  "$theme_sync" --apply "$variant" >"$tmp/stdout" 2>"$tmp/stderr"
  [[ $(dconf read "$color_scheme_key") == "'prefer-$variant'" ]]
  [[ $(dconf read "$button_layout_key") == "'close:minimize'" ]]
  if [[ $variant == light ]]; then
    gtk_theme=adw-gtk3 prefer_dark=0
  else
    gtk_theme=adw-gtk3-dark prefer_dark=1
  fi
  [[ $(dconf read /org/gnome/desktop/interface/gtk-theme) == "'$gtk_theme'" ]]
  for gtk_version in 3.0 4.0; do
    settings="$config_home/gtk-$gtk_version/settings.ini"
    [[ $(ini_value "$settings" gtk-theme-name) == "$gtk_theme" ]]
    [[ $(ini_value "$settings" gtk-application-prefer-dark-theme) == "$prefer_dark" ]]
    [[ $(ini_value "$settings" gtk-icon-theme-name) == UserIcons ]]
    [[ $(ini_value "$settings" gtk-decoration-layout) == close:minimize ]]
    [[ $(stat -c '%a' "$settings") == 640 ]]
  done
  palette="$config_home/qt6ct/colors/DINX-$variant.conf"
  [[ $(ini_value "$qt_config" color_scheme_path) == "$palette" ]]
  [[ $(ini_value "$qt_config" custom_palette) == true ]]
  [[ $(ini_value "$qt_config" icon_theme) == UserIcons ]]
  grep -Fqx 'general="Noto Sans,12"' "$qt_config"
  for group in active_colors inactive_colors disabled_colors; do
    [[ $(ini_value "$palette" "$group") == \#ff* ]]
  done
  for settings_dir in gtk-3.0 gtk-4.0 qt6ct; do
    cp -a "$config_home/$settings_dir" "$tmp/applied-$variant-$settings_dir"
  done
  inode=$(stat -c '%i' "$qt_config")
  "$theme_sync" --apply "$variant" >/dev/null
  run_sync
  [[ $(stat -c '%i' "$qt_config") == "$inode" ]]
  for settings_dir in gtk-3.0 gtk-4.0 qt6ct; do
    diff -r "$tmp/applied-$variant-$settings_dir" "$config_home/$settings_dir"
  done
done
# Light must survive login too, not only the default dark variant.
"$theme_sync" --apply light >/dev/null
run_sync
[[ $(dconf read "$color_scheme_key") == "'prefer-light'" ]]
[[ $(ini_value "$qt_config" color_scheme_path) == "$config_home/qt6ct/colors/DINX-light.conf" ]]
[[ $(ini_value "$config_home/gtk-4.0/settings.ini" gtk-theme-name) == adw-gtk3 ]]

# User-managed symlinks are neither followed nor replaced, including Qt settings.
symlink_target="$tmp/user-gtk-settings.ini"
printf '[Settings]\ngtk-theme-name=UserChosen\n' >"$symlink_target"
cp "$symlink_target" "$tmp/user-gtk-snapshot.ini"
cp "$tmp/user-qt6ct.conf" "$tmp/user-qt6ct-snapshot.conf"
rm -f "$config_home/gtk-3.0/settings.ini" "$qt_config"
ln -s "$symlink_target" "$config_home/gtk-3.0/settings.ini"
ln -s "$tmp/user-qt6ct.conf" "$qt_config"
run_sync
[[ -L "$config_home/gtk-3.0/settings.ini" && -L "$qt_config" ]]
cmp "$tmp/user-gtk-snapshot.ini" "$symlink_target"
cmp "$tmp/user-qt6ct-snapshot.conf" "$qt_config"
grep -Fq 'preserving user-managed symlink' "$tmp/stderr"

# A fresh account with no config tree receives the stock GTK and Qt defaults.
fresh_config="$tmp/fresh-config"
export XDG_CONFIG_HOME="$fresh_config"
run_sync
for gtk_version in 3.0 4.0; do
  settings="$fresh_config/gtk-$gtk_version/settings.ini"
  [[ $(ini_value "$settings" gtk-theme-name) == adw-gtk3-dark ]]
  [[ $(ini_value "$settings" gtk-application-prefer-dark-theme) == 1 ]]
done
[[ $(ini_value "$fresh_config/qt6ct/qt6ct.conf" custom_palette) == true ]]

# Legacy appearance families and invalid variants no longer select absent themes.
mkdir -p "$fresh_config/dinx"
for appearance in \
  '{"version":1,"theme":"Jasper","variant":"light","corners":"square"}' \
  '{"version":1,"theme":"DINX","variant":"neon","corners":"diagonal"}'; do
  printf '%s\n' "$appearance" >"$fresh_config/dinx/appearance.json"
  cp "$fresh_config/dinx/appearance.json" "$tmp/appearance-snapshot.json"
  rm -f "$fresh_config/gtk-3.0/settings.ini" "$fresh_config/gtk-4.0/settings.ini"
  run_sync
  for gtk_version in 3.0 4.0; do
    settings="$fresh_config/gtk-$gtk_version/settings.ini"
    [[ $(ini_value "$settings" gtk-theme-name) == adw-gtk3-dark ]]
    [[ $(ini_value "$settings" gtk-application-prefer-dark-theme) == 1 ]]
  done
  cmp "$tmp/appearance-snapshot.json" "$fresh_config/dinx/appearance.json"
done

# With no config directory at all the synchronizer still succeeds.
env -u HOME -u XDG_CONFIG_HOME "$theme_sync" >"$tmp/empty-stdout" 2>"$tmp/empty-stderr"
grep -Fq 'no config directory' "$tmp/empty-stderr"
[[ ! -s "$tmp/empty-stdout" ]]
BASH

printf 'dinx_theme_sync_smoke stock_gtk_dark_default=true explicit_light_dark=true legacy_appearance_ignored=true dconf_scheme=true gtk3=true gtk4=true qt6=true existing_settings=preserved permissions_preserved=true icon_settings_preserved=true idempotent=true symlink_guard=true fresh_home=true empty_home=true\n'
