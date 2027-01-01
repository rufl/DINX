#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
overlay="$root/distro/iso/iso-profiles/dinx/root-overlay"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
greetd_config="$overlay/etc/rediwm/dm.conf"
tmpfiles="$overlay/etc/tmpfiles.d/dinx-dinit.conf"
desktop_approval="$overlay/usr/local/libexec/dinx-approve-desktop-launcher"
palette_seed="$overlay/usr/local/libexec/dinx-qt6ct-palette-seed"
desktop_installer="${overlay%/*}/live-overlay/etc/skel/Desktop/Install DINX.desktop"
graphics_helper="$overlay/usr/local/libexec/dinx-graphics-profile"
graphics_environment="$overlay/usr/local/libexec/dinx-graphics-environment.sh"
theme_sync="$overlay/usr/local/libexec/dinx-sync-session-theme"
theme_set="$overlay/usr/local/libexec/dinx-set-theme"
installer="$overlay/usr/local/libexec/dinx-installer"
session_dir="$overlay/usr/share/wayland-sessions"
directory_defaults="$overlay/etc/xdg/mimeapps.list"
live_overlay="$root/distro/iso/iso-profiles/dinx/live-overlay"
shell_profile="$overlay/etc/profile.d/dinx.sh"
fish_config="$overlay/etc/fish/config.fish"
useradd_defaults="$overlay/etc/default/useradd"
users_conf="$overlay/etc/calamares/modules/users.conf"
gtk3_system="$overlay/etc/xdg/gtk-3.0/settings.ini"
gtk3_skel="$overlay/etc/skel/.config/gtk-3.0/settings.ini"
gtk4_system="$overlay/etc/xdg/gtk-4.0/settings.ini"
gtk4_skel="$overlay/etc/skel/.config/gtk-4.0/settings.ini"
qemu_session_checker="$root/scripts/check_dinx_qemu_session.sh"
iso_smoke="$root/scripts/smoke-iso.sh"
install_smoke="$root/scripts/smoke-install.sh"

fail() {
  printf 'check_dinx_session: %s\n' "$*" >&2
  exit 1
}

if grep -Fqx '    - redbean' "$profile"; then
  fail 'retired Redbean shell package remains in the ISO profile roster'
fi
grep -Fqx '    - rediwm' "$profile" || fail 'RediWM package is missing from the ISO profile roster'
live_services=$(awk '/^  services:/{active=1; next} active && /^  user-services:/{exit} active{print}' "$profile")
live_user_services=$(awk '/^  user-services:/{active=1; next} active && /^rootfs:/{exit} active{print}' "$profile")
grep -Fqx '    - polkit' <<<"$live_services" || fail 'live session must retain the Polkit daemon'
if grep -Fqx '    - polkit-gnome' <<<"$live_services"; then
  fail 'live session starts a redundant Polkit agent alongside RediWM'
fi
grep -Fqx '    - dbus' <<<"$live_user_services" || fail 'live session must start the user D-Bus service'
if grep -Eq '^[[:space:]]+- (pipewire|pipewire-pulse|wireplumber)$' <<<"$live_user_services"; then
  fail 'live session eagerly starts audio instead of its socket listeners'
fi
installed_user_services="$overlay/etc/calamares/modules/postcfg.conf"
grep -Fqx '  - name: dbus' "$installed_user_services" || fail 'installed session must start the user D-Bus service'
if grep -Eq 'name: (pipewire|pipewire-pulse|wireplumber)$' "$installed_user_services"; then
  fail 'installed session eagerly starts audio instead of its socket listeners'
fi
rediwm_session="$overlay/usr/local/libexec/dinx-rediwm-session"
rediwm_ready="$overlay/usr/local/libexec/dinx-rediwm-session-ready"
session_bus="$overlay/usr/local/libexec/dinx-session-bus"
rediwm_entry="$session_dir/dinx-rediwm.desktop"
live_rediwm_entry="$live_overlay/usr/share/wayland-sessions/dinx-rediwm.desktop"
for path in "$profile" "$greetd_config" "$tmpfiles" "$rediwm_session" "$session_bus" "$rediwm_entry" "$live_rediwm_entry" \
  "$desktop_approval" "$palette_seed" "$desktop_installer" "$theme_sync" "$theme_set" "$installer" "$directory_defaults" \
  "$shell_profile" "$fish_config" "$useradd_defaults" "$users_conf" "$graphics_helper" "$graphics_environment" \
  "$gtk3_system" "$gtk3_skel" "$gtk4_system" "$gtk4_skel" "$qemu_session_checker" "$iso_smoke" "$install_smoke"; do
  [[ -r "$path" ]] || fail "missing $path"
done
sh -n "$session_bus" "$rediwm_session" "$rediwm_ready" "$theme_sync" "$theme_set" "$installer" "$desktop_approval" || fail 'RediWM session helper has invalid shell syntax'
[[ -x "$session_bus" ]] || fail 'session bus wrapper is not executable'
grep -Fqx 'Exec=/usr/local/libexec/dinx-session-bus /usr/local/libexec/dinx-rediwm-session' "$rediwm_entry" || fail 'RediWM session Exec is incorrect'
grep -Fqx 'inode/directory=rediwm-files.desktop;' "$directory_defaults" || fail 'RediWM Files is not the default directory handler'
grep -Fq 'DINX legacy-GL performance' "$rediwm_session" || fail 'RediWM session does not seed legacy-GL performance defaults'
grep -Fq 'desktop_mode = "classic"' "$rediwm_session" || fail 'legacy-GL seed does not select the classic desktop mode'
grep -Fq 'dinx-rediwm-session-ready' "$rediwm_session" || fail 'RediWM session does not launch the readiness helper'
grep -Fq 'welcome-shown' "$rediwm_session" || fail 'RediWM native welcome is not suppressed before compositor startup'
grep -Fq 'apply-rediwm-appearance' "$overlay/usr/local/libexec/dinx-set-theme" || fail 'Theme CLI does not apply the selected desktop appearance'
[[ -x "$rediwm_ready" ]] || fail 'RediWM session readiness helper is not executable'
grep -Fq 'dinitctl --user start pipewire' "$rediwm_session" \
  || fail 'RediWM session no longer starts the PipeWire socket listener'
grep -Fq 'dinitctl --user start pipewire-pulse' "$rediwm_session" \
  || fail 'RediWM session no longer starts the Pulse socket listener'
if grep -Fq 'wayland-*' "$rediwm_session"; then fail 'RediWM session still scans the runtime dir for a Wayland socket'; fi
# Exercise the real migration without starting a compositor or touching HOME.
migration_tmp=$(mktemp -d)
trap 'rm -rf "$migration_tmp"' EXIT
(
  export HOME="$migration_tmp"
  config_home="$HOME/.config"
  mkdir -p "$config_home/rediwm"
  eval "$(sed -n '/^migrate_default_app_ids() {$/,/^}$/p' "$rediwm_session")"
  check_app_migration() {
    local file_manager=$1 terminal=$2 expected_file_manager=$3 expected_terminal=$4
    local config="$config_home/rediwm/config.toml"
    printf 'default_file_manager = "%s"\ndefault_terminal = "%s"\ndefault_browser = "custom-browser.desktop"\nworkspace_window_chrome = true\n' \
      "$file_manager" "$terminal" >"$config"
    chmod 640 "$config"
    migrate_default_app_ids
    migrate_default_app_ids
    printf 'default_file_manager = "%s"\ndefault_terminal = "%s"\ndefault_browser = "custom-browser.desktop"\nworkspace_window_chrome = true\n' \
      "$expected_file_manager" "$expected_terminal" >"$HOME/expected.toml"
    cmp -s "$config" "$HOME/expected.toml" \
      || fail "app migration changed unrelated choices or missed $file_manager / $terminal"
    [[ $(stat -c '%a' "$config") == 640 ]] || fail 'app migration changed config permissions'
  }
  for file_manager in nemo nemo.desktop qtfm qtfm.desktop rediwm-files; do
    check_app_migration "$file_manager" custom-terminal.desktop rediwm-files.desktop custom-terminal.desktop
  done
  for terminal in ptyxis ptyxis.desktop ashyterm ashyterm.desktop org.communitybig.ashyterm org.communitybig.ashyterm.desktop rediwm-terminal; do
    check_app_migration custom-files.desktop "$terminal" custom-files.desktop rediwm-terminal.desktop
  done
  check_app_migration nemo.desktop org.communitybig.ashyterm.desktop rediwm-files.desktop rediwm-terminal.desktop
  check_app_migration custom-files.desktop custom-terminal.desktop custom-files.desktop custom-terminal.desktop
  check_app_migration rediwm-files.desktop rediwm-terminal.desktop rediwm-files.desktop rediwm-terminal.desktop
)
printf 'dinx_session_contract session=rediwm=true greeter=rediwm=true autologin=false x11=false uwsm=false app_migrations=true\n'

