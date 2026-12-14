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
[[ -x "$rediwm_ready" ]] || fail 'RediWM session readiness helper is not executable'
if grep -Fq 'wayland-*' "$rediwm_session"; then fail 'RediWM session still scans the runtime dir for a Wayland socket'; fi
printf 'dinx_session_contract session=rediwm=true greeter=rediwm=true autologin=false x11=false uwsm=false\n'

