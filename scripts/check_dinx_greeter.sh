#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
pkg="$root/distro/packages/dinx-greeter"
overlay="$root/distro/iso/iso-profiles/dinx/root-overlay"
live_overlay="$root/distro/iso/iso-profiles/dinx/live-overlay"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
builder="$root/scripts/build-iso-container.sh"
session_wrapper="$overlay/usr/local/libexec/dinx-greeter-session"
init_wrapper="$overlay/usr/local/libexec/dinx-greeter-init"
root_greetd="$overlay/etc/greetd/config.toml"
live_greetd="$live_overlay/etc/greetd/config.toml"

fail() { printf 'dinx_greeter_contract: %s\n' "$*" >&2; exit 1; }

for path in \
  "$pkg/PKGBUILD" "$pkg/build.zig" "$pkg/build.zig.zon" \
  "$pkg/src/main.zig" "$pkg/src/greetd_ipc.zig" \
  "$session_wrapper" "$init_wrapper" "$root_greetd" "$live_greetd" \
  "$profile" "$groups" "$builder"; do
  [[ -r "$path" ]] || fail "missing input: ${path#$root/}"
done

[[ -x "$session_wrapper" && -x "$init_wrapper" ]] || fail 'greeter wrappers are not executable'
sh -n "$session_wrapper" "$init_wrapper" || fail 'greeter wrappers have invalid shell syntax'
if grep -Fq 'riverctl' "$init_wrapper"; then
  fail 'River 0.5 rejects any riverctl string in greeter init'
fi

grep -Fqx 'pkgname=dinx-greeter' "$pkg/PKGBUILD" || fail 'package identity is not dinx-greeter'
grep -Fq 'layer-shell-qt' "$pkg/PKGBUILD" || fail 'LayerShellQt dependency is missing'
grep -Fq 'LayerShellQtInterface' "$pkg/build.zig" || fail 'LayerShellQt is not linked'
grep -Fq 'libqt6zig' "$pkg/build.zig.zon" || fail 'Qt6 Zig binding is missing'
grep -Fq 'create_session' "$pkg/src/greetd_ipc.zig" || fail 'greetd create_session IPC is missing'
grep -Fq 'start_session' "$pkg/src/greetd_ipc.zig" || fail 'greetd start_session IPC is missing'
grep -Fq 'GREETD_SOCK' "$pkg/src/main.zig" || fail 'GREETD_SOCK binding is missing'
grep -Fq '/usr/share/wayland-sessions' "$pkg/src/main.zig" || fail 'session discovery is missing'
grep -Fq 'LayerOverlay' "$pkg/src/main.zig" || fail 'LayerShell overlay placement is missing'
grep -Fq 'exec river -c /usr/local/libexec/dinx-greeter-init' "$session_wrapper" || fail 'greeter session does not launch River'
grep -Fq '/usr/bin/dinx-greeter' "$init_wrapper" || fail 'greeter init does not launch dinx-greeter'
grep -Fq 'command = "/usr/local/libexec/dinx-greeter-session"' "$root_greetd" || fail 'installed greetd config does not run dinx-greeter-session'
grep -Fq 'command = "/usr/local/libexec/dinx-greeter-session --cmd /usr/local/libexec/dinx-live-session"' "$live_greetd" || fail 'live greetd fallback does not run dinx-greeter-session'
grep -Fqx '    - dinx-greeter' "$profile" || fail 'dinx-greeter is missing from profile.yaml'
jq -e '.groups.foundation.packages | index("dinx-greeter") != null' "$groups" >/dev/null || fail 'dinx-greeter is missing from foundation feature group'
grep -Fq 'build_package dinx-greeter' "$builder" || fail 'ISO builder does not build dinx-greeter'

if command -v zig >/dev/null 2>&1; then
  (cd "$pkg" && zig test -lc src/greetd_ipc.zig >/dev/null) || fail 'greetd_ipc.zig unit tests failed'
fi

printf 'dinx_greeter_contract package=zig+qt6 layer_shell=true greetd_ipc=true river=true live_logout=true installed=true\n'
