#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
root_dm_config="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/rediwm/dm.conf"
users_conf="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/calamares/modules/users.conf"
package_dir="$root/distro/packages/dinx-live-autologin"
wrapper="$package_dir/dinx-live-autologin"
session_launcher="$package_dir/dinx-live-session"
root_ro="$package_dir/root-ro"
root_rw="$package_dir/early-root-rw.target"
pkgbuild="$package_dir/PKGBUILD"
root_overlay="$root/distro/iso/iso-profiles/dinx/root-overlay"
live_overlay="$root/distro/iso/iso-profiles/dinx/live-overlay"
root_dm_service="$root_overlay/etc/dinit.d/rediwm-dm"
live_dm="$live_overlay/etc/dinit.d/rediwm-dm"
live_dm_config="$live_overlay/etc/rediwm/dm.conf"
live_rediwm="$live_overlay/usr/share/wayland-sessions/dinx-rediwm.desktop"
live_policy="$live_overlay/etc/polkit-1/rules.d/00-dinx-live-passwordless.rules"
root_policy="$root_overlay/etc/polkit-1/rules.d/00-dinx-live-passwordless.rules"
service="$package_dir/dinx-live-autologin.service"
workflow="$root/.github/workflows/p0-iso.yml"
builder="$root/scripts/build-iso-container.sh"

fail() {
  printf 'check_dinx_live_autologin: %s\n' "$*" >&2
  exit 1
}

for path in "$profile" "$root_dm_config" "$users_conf" "$wrapper" "$session_launcher" "$service" "$root_ro" "$root_rw" "$pkgbuild" "$workflow" \
  "$live_overlay/etc/default/grub" "$live_overlay/etc/hostname" "$live_policy" "$live_dm" "$live_dm_config" "$live_rediwm" \
  "$live_overlay/etc/dinit.d/seatd" \
  "$root_dm_service"; do
  [[ -r "$path" ]] || fail "missing $path"
done

bash -n "$wrapper" || fail 'live autologin wrapper has invalid shell syntax'
sh -n "$session_launcher" || fail 'live session launcher has invalid shell syntax'
[[ -x "$session_launcher" ]] || fail 'live session launcher is not executable'
(
  cd "$package_dir"
  source ./PKGBUILD
  [[ ${#source[@]} -eq ${#sha256sums[@]} ]] || exit 1
  for index in "${!source[@]}"; do
    printf '%s  %s\n' "${sha256sums[$index]}" "${source[$index]}" | sha256sum --check --status || exit 1
  done
) || fail 'live autologin package source checksums are invalid'

grep -Fq '  autologin: true' "$profile" || fail 'live-session autologin is not enabled'
grep -Fq '  hostname: dinxlive' "$profile" || fail 'live-session profile hostname is not dinxlive'
grep -Fqx 'dinxlive' "$live_overlay/etc/hostname" \
  || fail 'live overlay hostname file is not dinxlive'
grep -Fq '    - rediwm-dm' "$profile" || fail 'live session profile does not enable rediwm-dm'

livefs_packages=$(awk '
  /^livefs:/{in_live=1; next}
  in_live && /^  packages:/{in_packages=1; next}
  in_packages && /^  packages-init:/{exit}
  in_packages{print}
' "$profile")
grep -Fqx '    - dinx-live-autologin' <<<"$livefs_packages" \
  || fail 'live-only autologin package is not in livefs packages'
rootfs_packages=$(awk '
  /^rootfs:/{in_root=1; next}
  in_root && /^  packages:/{in_packages=1; next}
  in_packages && /^  packages-init:/{exit}
  in_packages{print}
' "$profile")
! grep -Fqx '    - dinx-live-autologin' <<<"$rootfs_packages" \
  || fail 'live autologin package leaked into installed rootfs packages'

grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' "$root_dm_config" \
  || fail 'installed rediwm-dm does not launch the RediWM greeter'
grep -Fqx 'vt = 7' "$root_dm_config" \
  || fail 'installed rediwm-dm must use its dedicated VT, separate from tty1 getty'
grep -Fqx 'greeter_user = rediwm-greeter' "$root_dm_config" \
  || fail 'installed rediwm-dm greeter user is not the standard greeter account'
! grep -Fq 'autologin_user' "$root_dm_config" \
  || fail 'installed rediwm-dm config must not enable autologin'
grep -Fq 'displayAutologin: false' "$users_conf" \
  || fail 'Calamares display autologin must remain disabled'
grep -Fq 'doAutologin: false' "$users_conf" \
  || fail 'Calamares user autologin must remain disabled'
grep -Fqx '    - render' "$users_conf" \
  || fail 'installed users are missing DRM render-node access'

grep -Fqx 'autologin_user = dinx' "$live_dm_config" \
  || fail 'live rediwm-dm config does not autologin the live user'
grep -Fqx 'autologin_session = dinx-rediwm' "$live_dm_config" \
  || fail 'live rediwm-dm autologin does not invoke dinx-rediwm'
grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' "$live_dm_config" \
  || fail 'live rediwm-dm logout does not return to the RediWM greeter'
[[ ! -e "$live_overlay/usr/share/wayland-sessions/dinx-river-kwm-morghulis.desktop" ]] \
  || fail 'retired live Morghulis session entry remains'
grep -Fqx 'Exec=/usr/local/libexec/dinx-live-session' "$live_rediwm" \
  || fail 'live RediWM session entry is incorrect'
grep -Fqx 'type             = process' "$live_dm" \
  || fail 'live rediwm-dm service is not a process service'
grep -Fqx 'command          = /usr/local/bin/rediwm-dm' "$live_dm" \
  || fail 'live rediwm-dm service does not start rediwm-dm'

grep -Fq "AUTOLOGIN=true" "$wrapper" || fail 'live wrapper does not guard on AUTOLOGIN=true'
grep -Fq 'install -d -o dinx -g dinx -m 0700 /run/dinx-session' "$wrapper" \
  || fail 'live wrapper does not provision the private session runtime dir'
grep -Fq 'usermod --append --groups render dinx' "$wrapper" \
  || fail 'live user is missing DRM render-node access'
grep -Fq 'getent group render' "$wrapper" \
  || fail 'live autologin does not guard render-group enrollment'
grep -Fq 'usermod --append --groups video dinx' "$wrapper" \
  || fail 'live user is missing the video group required for backlight control'
grep -Fq 'getent group video' "$wrapper" \
  || fail 'live autologin does not guard video-group enrollment'
grep -Fq "printf '%s\\n' 'dinxlive' > /etc/hostname" "$wrapper" \
  || fail 'live wrapper does not persist the dinxlive hostname'
grep -Fq 'hostname dinxlive' "$wrapper" || fail 'live wrapper does not set the active dinxlive hostname'
hostname_setup_line=$(grep -nF "printf '%s\\n' 'dinxlive' > /etc/hostname" "$wrapper" | cut -d: -f1)
autologin_gate_line=$(grep -nF 'if [ ! -r "$live_conf" ]' "$wrapper" | cut -d: -f1)
! grep -Fq '/usr/bin/pacman-key' "$wrapper" \
  || fail 'live greeter startup must not run keyring operations that can block rediwm-dm'
((hostname_setup_line < autologin_gate_line)) \
  || fail 'hostname setup is incorrectly gated on autologin'
grep -Fqx 'depends-on = local.target' "$service" \
  || fail 'live hostname service does not depend on local.target'
grep -Fqx 'depends-on = artix-live' "$service" \
  || fail 'live hostname service does not depend on artix-live'
! grep -Fqx 'depends-on = pacman-init' "$service" \
  || fail 'live autologin must not be gated on pacman keyring setup'
! grep -Fqx 'waits-for = firewalld' "$service" \
  || fail 'live autologin must not block the desktop on Firewalld startup'
grep -Fq "depends=('dinit' 'seatd' 'firewalld-dinit' 'kbd')" "$pkgbuild" \
  || fail 'live autologin dependencies must include dinit, seatd, Firewalld and console keyboard support'
grep -Fq "'firewalld-dinit'" "$pkgbuild" \
  || fail 'live autologin package does not declare its Firewalld service dependency'
! grep -Fqx 'depends-on = local.target artix-live' "$service" \
  || fail 'live hostname service combines dependencies into one unresolved service name'
grep -Fq 'before = rediwm-dm' "$service" || fail 'live autologin service does not precede rediwm-dm'
grep -Fq 'before = login.target' "$service" || fail 'live autologin service does not precede the login target'

grep -Fq 'DINX_LIVE_SESSION=1' "$session_launcher" \
  || fail 'live session launcher does not mark the session as live'
grep -Fqx 'exec /usr/local/libexec/dinx-rediwm-session' "$session_launcher" \
  || fail 'live session launcher does not start the RediWM session'
grep -Fq 'XDG_RUNTIME_DIR=/run/dinx-session' "$session_launcher" \
  || fail 'live session launcher does not select the private runtime dir'
grep -Fqx 'type = process' "$live_overlay/etc/dinit.d/seatd" \
  || fail 'live seatd service is not a process service'
grep -Fqx 'command = /usr/bin/seatd -g seat -n 3' "$live_overlay/etc/dinit.d/seatd" \
  || fail 'live seatd service does not serve the seat group socket'
grep -Fq '$1 == "seat"' "$wrapper" \
  || fail 'live boot helper does not grant the dinx user seatd access'
for overlay in "$live_overlay" "$root_overlay"; do
  grep -Fqx 'ready-notification = pipefd:3' "$overlay/etc/dinit.d/seatd" \
    || fail 'seatd does not report socket readiness to dinit'
  grep -Eq '^waits-for[[:space:]]*=[[:space:]]*seatd$' "$overlay/etc/dinit.d/rediwm-dm" \
    || fail 'display manager can start before seatd is ready'
done
grep -Fq 'PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin' "$wrapper" \
  || fail 'live autologin helper does not set an explicit PATH for dinit service execution'
! grep -Fq 'rediwm-dm.service' "$pkgbuild" \
  || fail 'live autologin package must not replace rediwm-dm service files'
! grep -Fq 'pkgdir/etc/dinit.d/rediwm-dm' "$pkgbuild" \
  || fail 'live autologin package must not own rediwm-dm service files'
grep -Fq 'boot.d/dinx-live-autologin' "$pkgbuild" \
  || fail 'live autologin boot link is not installed by the package'

grep -Fq "'root-ro' 'early-root-rw.target'" "$pkgbuild" \
  || fail 'live root remount overrides are not package sources'
grep -Fq 'pkgdir/etc/dinit.d/root-ro' "$pkgbuild" \
  || fail 'live root-ro override is not installed by the package'
grep -Fq 'pkgdir/etc/dinit.d/early-root-rw.target' "$pkgbuild" \
  || fail 'live early-root-rw override is not installed by the package'
for unit in "$root_ro" "$root_rw"; do
  grep -Fqx 'command = /bin/true' "$unit" \
    || fail "live overlay remount is not bypassed in $unit"
done
for unit in "$root_overlay/etc/dinit.d/root-ro" "$root_overlay/etc/dinit.d/early-root-rw.target"; do
  [[ ! -e "$unit" ]] || fail "live-only override leaked into installed rootfs overlay: $unit"
done
grep -Fqx 'type             = process' "$root_dm_service" \
  || fail 'installed rediwm-dm override is not a process service'
grep -Fqx 'command          = /usr/local/bin/rediwm-dm' "$root_dm_service" \
  || fail 'installed rediwm-dm override does not start rediwm-dm'
grep -Fqx 'smooth-recovery  = true' "$root_dm_service" \
  || fail 'installed rediwm-dm override does not preserve smooth recovery'
grep -Fqx 'restart-delay    = 7' "$root_dm_service" \
  || fail 'installed rediwm-dm override does not wait for greeter teardown'
grep -Fqx 'depends-on       = login.target' "$root_dm_service" \
  || fail 'installed rediwm-dm override dropped its login target dependency'
! grep -Fq 'dinx-live-autologin' "$root_dm_service" \
  || fail 'live-only autologin dependency leaked into the installed rediwm-dm service'
[[ ! -e "$root_policy" ]] \
  || fail 'live-only Polkit authorization leaked into the installed rootfs overlay'
grep -Fq 'subject.user === "dinx"' "$live_policy" \
  || fail 'live Polkit rule is not scoped to the dinx live user'
if grep -Eq 'subject\.(active|local)' "$live_policy"; then
  fail 'live Polkit rule still requires elogind session state'
fi
grep -Fq 'return polkit.Result.YES;' "$live_policy" \
  || fail 'live Polkit rule does not authorize without credentials'
if grep -Eq 'auth_(admin|self)' "$live_policy"; then
  fail 'live Polkit rule still requires authentication'
fi

grep -Fq 'build_package dinx-live-autologin' "$builder" \
  || fail 'ISO builder does not build the live autologin package'
grep -Fq './scripts/check_dinx_session.sh' "$workflow" \
  || fail 'CI dropped the River/KWM/Redbean session contract'
! grep -Fq 'DINX_QEMU_POST_KEYS' "$workflow" \
  || fail 'Linux QEMU smoke still injects manual live credentials'

printf 'dinx_live_autologin_contract live=true rediwm_dm_autologin=true logout_to_rediwm_greeter=true session=redbean seatd=true private_runtime_dir=true greeter_installed_only=true keyring_independent=true render_group=true video_group=true live_root_overrides=true installed_rootfs_clean=true polkit_live_only=true dinit=true\n'
