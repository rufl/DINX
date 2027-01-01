#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
helper="$root/distro/packages/dinx-dock/dinx-dockctl"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/config/dinx" "$tmp/runtime"

cat >"$tmp/bin/pgrep" <<'EOF'
#!/bin/sh
[ -e "$DINX_DOCK_TEST_RUNNING" ]
EOF
cat >"$tmp/bin/pkill" <<'EOF'
#!/bin/sh
[ "$1" = -TERM ] || exit 1
rm -f "$DINX_DOCK_TEST_RUNNING"
EOF
cat >"$tmp/bin/dinx-dock" <<'EOF'
#!/bin/sh
touch "$DINX_DOCK_TEST_RUNNING"
printf '%s %s %s\n' "$DINX_DOCK_EDGE" "$DINX_DOCK_AUTO_HIDE" "$DINX_DOCK_RESERVE_SPACE" >> "$DINX_DOCK_TEST_STARTS"
EOF
chmod +x "$tmp/bin/pgrep" "$tmp/bin/pkill" "$tmp/bin/dinx-dock"
export PATH="$tmp/bin:/usr/bin:/bin"
export XDG_CONFIG_HOME="$tmp/config"
export XDG_RUNTIME_DIR="$tmp/runtime"
export DINX_DOCK_TEST_RUNNING="$tmp/running"
export DINX_DOCK_TEST_STARTS="$tmp/starts"
export DINX_DOCK_TEST_CONFIG="$tmp/config/dinx/appearance.json"

wait_for_dock() {
  for _ in {1..50}; do
    [[ -e "$DINX_DOCK_TEST_RUNNING" ]] && return 0
    sleep 0.02
  done
  printf 'smoke_dinx_dockctl: dock did not start\n' >&2
  return 1
}

[[ $("$helper" list | wc -l) -eq 3 ]]
"$helper" add com.example.Test.desktop
[[ ! -e "$DINX_DOCK_TEST_RUNNING" ]]
"$helper" list | grep -Fxq com.example.Test.desktop
"$helper" remove com.example.Test.desktop
"$helper" list | grep -Fxq rediwm-terminal.desktop
"$helper" list | grep -Fxq rediwm-files.desktop

# Settings written outside a Wayland session cannot spawn a surface.
"$helper" set-edge top
[[ ! -e "$DINX_DOCK_TEST_RUNNING" ]]
export WAYLAND_DISPLAY=wayland-test
"$helper" apply
wait_for_dock
[[ $(tail -n 1 "$DINX_DOCK_TEST_STARTS") = 'top true false' ]]
"$helper" apply
[[ $(wc -l < "$DINX_DOCK_TEST_STARTS") -eq 1 ]]
"$helper" set-auto-hide false
wait_for_dock
[[ $(tail -n 1 "$DINX_DOCK_TEST_STARTS") = 'top false false' ]]
"$helper" set-reserve-space true
wait_for_dock
[[ $(tail -n 1 "$DINX_DOCK_TEST_STARTS") = 'top false true' ]]
for edge in bottom left right; do
  "$helper" set-edge "$edge"
  wait_for_dock
  [[ $(tail -n 1 "$DINX_DOCK_TEST_STARTS") = "$edge false true" ]]
done
"$helper" set-edge none
[[ ! -e "$DINX_DOCK_TEST_RUNNING" ]]
"$helper" apply
[[ ! -e "$DINX_DOCK_TEST_RUNNING" ]]
"$helper" set-edge left
wait_for_dock
[[ $(tail -n 1 "$DINX_DOCK_TEST_STARTS") = 'left false true' ]]

printf '%s\n' '{"version":1,"dock":"left","favorites":["only.desktop"]}' > "$DINX_DOCK_TEST_CONFIG"
if "$helper" remove only.desktop >"$tmp/remove.out" 2>&1; then
  printf 'smoke_dinx_dockctl: removing the final favorite unexpectedly succeeded\n' >&2
  exit 1
fi
grep -Fq 'cannot remove the final favorite' "$tmp/remove.out"

printf 'smoke_dinx_dockctl: edges=true startup_gate=true preferences=true disabled_stop=true final_favorite_guard=true\n'
