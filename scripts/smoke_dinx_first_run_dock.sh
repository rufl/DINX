#!/usr/bin/env bash
set -euo pipefail

binary=${1:?usage: smoke_dinx_first_run_dock.sh PATH_TO_DINX_FIRST_RUN}
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
cat > "$root/dock-helper" <<'EOF'
#!/bin/sh
printf '%s\n' "$1" >> "$DINX_TEST_DOCK_LOG"
EOF
cat > "$root/bar-helper" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "$root/dock-helper" "$root/bar-helper"

for edge in none top bottom left right; do
  for hide in true false; do
    for reserve in true false; do
      case_dir=$root/$edge-$hide-$reserve
      mkdir -p "$case_dir/config/dinx" "$case_dir/state"
      printf '%s\n' '{"version":1,"theme":"custom","bar":"bottom","custom_key":"retained"}' > "$case_dir/config/dinx/appearance.json"
      jq -n --arg edge "$edge" --argjson hide "$hide" --argjson reserve "$reserve" \
        '{dock:$edge,dock_auto_hide:$hide,dock_reserve_space:$reserve}' > "$case_dir/preset.json"
      env HOME="$case_dir" XDG_CONFIG_HOME="$case_dir/config" XDG_STATE_HOME="$case_dir/state" \
        DINX_FIRST_RUN_PRESET="$case_dir/preset.json" DINX_FIRST_RUN_BAR_HELPER="$root/bar-helper" \
        DINX_FIRST_RUN_DOCK_HELPER="$root/dock-helper" DINX_TEST_DOCK_LOG="$case_dir/dock.log" \
        DINX_FIRST_RUN_APPEARANCE_HELPER="$root/bar-helper" \
        "$binary"
      jq -e --arg edge "$edge" --argjson hide "$hide" --argjson reserve "$reserve" \
        '.dock == $edge and .dock_auto_hide == $hide and .dock_reserve_space == $reserve and .theme == "custom" and .custom_key == "retained"' \
        "$case_dir/config/dinx/appearance.json" >/dev/null
      [[ -f "$case_dir/state/dinx/desktop-first-run-complete" ]]
      [[ $(cat "$case_dir/dock.log") == apply ]]
    done
  done
done

# A missing or malformed dock choice is disabled by default, not silently enabled.
env DINX_FIRST_RUN_PRESET="$root/missing" "$binary" --dry-run | jq -e \
  '.dock == "none" and .dock_auto_hide == true and .dock_reserve_space == false' >/dev/null
printf '%s\n' 'dinx_first_run_dock_smoke: 20 presets, five positions, both boolean values, preservation, helper, default OK'
