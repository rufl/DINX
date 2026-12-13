#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
rediwm_pkgbuild="$root/distro/packages/rediwm/PKGBUILD"
overlay="$root/distro/iso/iso-profiles/dinx/root-overlay"
live_overlay="$root/distro/iso/iso-profiles/dinx/live-overlay"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
builder="$root/scripts/build-iso-container.sh"
root_dm_config="$overlay/etc/rediwm/dm.conf"
root_dm_service="$overlay/etc/dinit.d/rediwm-dm"
live_dm_config="$live_overlay/etc/rediwm/dm.conf"
live_dm_service="$live_overlay/etc/dinit.d/rediwm-dm"
pam_dm="$overlay/etc/pam.d/rediwm-dm"
pam_autologin="$overlay/etc/pam.d/rediwm-dm-autologin"
pam_greeter="$overlay/etc/pam.d/rediwm-greeter"
sysusers="$overlay/etc/sysusers.d/rediwm-dm.conf"

fail() { printf 'dinx_greeter_contract: %s\n' "$*" >&2; exit 1; }

for path in \
  "$rediwm_pkgbuild" "$root_dm_config" "$root_dm_service" \
  "$live_dm_config" "$live_dm_service" "$pam_dm" "$pam_autologin" \
  "$pam_greeter" "$sysusers" "$profile" "$builder"; do
  [[ -r "$path" ]] || fail "missing input: ${path#$root/}"
done

# The DINX Qt6 greeter and greetd are disabled: no service or config ships.
[[ ! -e "$overlay/etc/dinit.d/greetd" ]] || fail 'installed greetd service still ships'
[[ ! -e "$overlay/etc/greetd/config.toml" ]] || fail 'installed greetd config still ships'
[[ ! -e "$live_overlay/etc/dinit.d/greetd" ]] || fail 'live greetd service still ships'
[[ ! -e "$live_overlay/etc/greetd/config.toml" ]] || fail 'live greetd config still ships'
live_services=$(awk '/^  services:/{in_s=1; next} in_s && /^  user-services:/{exit} in_s{print}' "$profile")
if grep -Eq '^[[:space:]]+- (greetd|dinx-greeter)$' <<<"$live_services"; then
  fail 'live session profile still enables the greetd/DINX greeter service'
fi
grep -Fqx '    - rediwm-dm' <<<"$live_services" || fail 'live session profile does not enable rediwm-dm'

# Installed rediwm-dm launches the built-in RediWM greeter on VT7.
grep -Fqx 'vt = 7' "$root_dm_config" || fail 'installed rediwm-dm does not use VT7'
grep -Fqx 'greeter_user = rediwm-greeter' "$root_dm_config" || fail 'installed rediwm-dm greeter user is not greeter'
grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' "$root_dm_config" \
  || fail 'installed rediwm-dm does not launch the RediWM greeter'
grep -Fqx 'export WLR_RENDERER_ALLOW_SOFTWARE=1' "$overlay/usr/local/libexec/rediwm-greeter-launch" \
  || fail 'greeter launcher does not permit software rendering on VMs without hardware GL'
grep -Fqx '  XDG_RUNTIME_DIR=/var/lib/rediwm-greeter/runtime' "$overlay/usr/local/libexec/rediwm-greeter-launch" \
  || fail 'greeter launcher does not provision a runtime dir (no logind session for the greeter)'
! grep -Fq 'autologin_user' "$root_dm_config" || fail 'installed rediwm-dm enables autologin'
grep -Fqx 'type             = process' "$root_dm_service" || fail 'installed rediwm-dm service is not a process service'
grep -Fqx 'command          = /usr/local/bin/rediwm-dm' "$root_dm_service" || fail 'installed rediwm-dm service command is incorrect'
grep -Fqx 'depends-on       = login.target' "$root_dm_service" || fail 'installed rediwm-dm service dropped login.target'

# Live rediwm-dm autologins once, then returns to the greeter after logout.
grep -Fqx 'autologin_user = dinx' "$live_dm_config" || fail 'live rediwm-dm does not autologin dinx'
grep -Fqx 'autologin_session = dinx-rediwm' "$live_dm_config" || fail 'live rediwm-dm autologin session is not dinx-rediwm'
grep -Fqx 'greeter_command = /usr/local/libexec/rediwm-greeter-launch' "$live_dm_config" \
  || fail 'live rediwm-dm does not launch the RediWM greeter'
grep -Fqx 'command          = /usr/local/bin/rediwm-dm' "$live_dm_service" || fail 'live rediwm-dm service command is incorrect'
# PAM services are hardcoded in rediwm-dm (rediwm-greeter / rediwm-dm /
# rediwm-dm-autologin); the greeter service admits only its own account.
grep -Fq 'u      rediwm-greeter' "$sysusers" || fail 'sysusers does not provision the rediwm-greeter account'
grep -Fq 'm      rediwm-greeter  seat' "$sysusers" || fail 'sysusers does not add rediwm-greeter to the seat group (seatd denies the greeter seat)'
grep -Fq 'm      rediwm-greeter  video' "$sysusers" || fail 'sysusers does not add rediwm-greeter to the video group (EGL cannot open the DRM node)'
grep -Fq 'user = rediwm-greeter' "$pam_greeter" || fail 'greeter PAM does not pin the greeter user'
grep -Fq 'pam_permit.so' "$pam_greeter" || fail 'greeter PAM does not permit the greeter account'
grep -Fq 'pam_deny.so' "$pam_greeter" || fail 'greeter PAM does not deny other accounts'
grep -Fq 'pam_loginuid.so' "$pam_greeter" || fail 'greeter PAM session lacks loginuid'

# RediWM is built from its pinned source with the baseline CPU target.
grep -Fq 'zig build -Dcpu=baseline' "$rediwm_pkgbuild" \
  || fail 'rediwm package does not build from source for the baseline CPU'
grep -Fq 'cp -a "$stage/bin/." "$pkgdir/usr/local/bin/"' "$rediwm_pkgbuild" \
  || fail 'rediwm package does not install the built binaries'
grep -Fq 'build_package rediwm' "$builder" || fail 'ISO builder does not build rediwm'

printf 'dinx_greeter_contract dm=rediwm-dm greeter=rediwm vt=7 pam_greeter_only=true live_autologin=true dinx_greeter_disabled=true\n'
