#!/usr/bin/env bash
set -euo pipefail

binary=$(realpath -- "${1:?usage: smoke_dinx_first_run_appearance.sh PATH_TO_DINX_FIRST_RUN}")
root=$(mktemp -d)
trap 'rm -rf -- "$root"' EXIT
cat > "$root/appearance-helper" <<'EOF'
#!/bin/sh
set -eu
[ "$#" -eq 0 ]
# Observe the real persisted record at invocation time, not the preset.
jq -ce '{variant,corners,desktop_mode}' "$XDG_CONFIG_HOME/dinx/appearance.json" >> "$DINX_TEST_APPEARANCE_LOG"
EOF
cat > "$root/other-helper" <<'EOF'
#!/bin/sh
exit 0
EOF
chmod +x "$root/appearance-helper" "$root/other-helper"

run_case() {
  env HOME="$case_dir" XDG_CONFIG_HOME="$case_dir/config" XDG_STATE_HOME="$case_dir/state" \
    DISPLAY= WAYLAND_DISPLAY= GDK_BACKEND=x11 \
    DINX_FIRST_RUN_PRESET="$case_dir/preset.json" \
    DINX_FIRST_RUN_BAR_HELPER="$root/other-helper" DINX_FIRST_RUN_DOCK_HELPER="$root/other-helper" \
    DINX_FIRST_RUN_APPEARANCE_HELPER="$root/appearance-helper" \
    DINX_TEST_APPEARANCE_LOG="$case_dir/appearance.log" "$binary" "$@"
}

for variant in light dark; do
  for corners in rounded square; do
    for mode in classic canvas tiling; do
      case_dir=$root/$variant-$corners-$mode
      mkdir -p "$case_dir/config/dinx" "$case_dir/state"
      printf '%s\n' '{"version":1,"theme":"custom-theme","variant":"dark","corners":"square","desktop_mode":"classic","custom_key":{"nested":[1,true,"retained"]}}' > "$case_dir/config/dinx/appearance.json"
      printf '%s\n' '{"language":"fr","locale":"fr_FR.UTF-8","timezone":"Europe/Paris","keyboard":"fr"}' > "$case_dir/config/dinx/installer-preferences.json"
      cp "$case_dir/config/dinx/installer-preferences.json" "$case_dir/installer-before.json"
      jq -n --arg variant "$variant" --arg corners "$corners" --arg mode "$mode" \
        '{variant:$variant,corners:$corners,desktop_mode:$mode,language:"en-US",locale:"en_US.UTF-8",timezone:"America/Los_Angeles",bar:"top",dock:"left",dock_auto_hide:false,dock_reserve_space:true}' > "$case_dir/preset.json"
      run_case
      jq -e --arg variant "$variant" --arg corners "$corners" --arg mode "$mode" \
        '.variant == $variant and .corners == $corners and .desktop_mode == $mode and .theme == "custom-theme" and .custom_key == {nested:[1,true,"retained"]} and .bar == "top" and .dock == "left" and .dock_auto_hide == false and .dock_reserve_space == true and .locale == "en_US.UTF-8" and .timezone == "America/Los_Angeles"' \
        "$case_dir/config/dinx/appearance.json" >/dev/null
      jq -e --arg variant "$variant" --arg corners "$corners" --arg mode "$mode" \
        '. == {variant:$variant,corners:$corners,desktop_mode:$mode}' "$case_dir/appearance.log" >/dev/null
      [[ $(wc -l < "$case_dir/appearance.log") -eq 1 ]]
      [[ -f "$case_dir/state/dinx/desktop-first-run-complete" ]]
      [[ $(stat -c %a "$case_dir/config/dinx/appearance.json") == 600 ]]
      cmp "$case_dir/installer-before.json" "$case_dir/config/dinx/installer-preferences.json"

      # An existing marker blocks both writes and helper invocation.
      cp "$case_dir/config/dinx/appearance.json" "$case_dir/appearance-before.json"
      run_case
      cmp "$case_dir/appearance-before.json" "$case_dir/config/dinx/appearance.json"
      [[ $(wc -l < "$case_dir/appearance.log") -eq 1 ]]

      # Reload through the same parser used when the interactive wizard reopens.
      cp "$case_dir/config/dinx/appearance.json" "$case_dir/preset.json"
      run_case --dry-run | jq -e --arg variant "$variant" --arg corners "$corners" --arg mode "$mode" \
        '.variant == $variant and .corners == $corners and .desktop_mode == $mode and .bar == "top" and .dock == "left" and .locale == "en_US.UTF-8" and .timezone == "America/Los_Angeles"' >/dev/null

      # Explicitly reapplying unchanged values must not replace the record.
      rm "$case_dir/state/dinx/desktop-first-run-complete"
      before_inode=$(stat -c %i "$case_dir/config/dinx/appearance.json")
      run_case
      [[ $(stat -c %i "$case_dir/config/dinx/appearance.json") == "$before_inode" ]]
      cmp "$case_dir/appearance-before.json" "$case_dir/config/dinx/appearance.json"
      [[ $(wc -l < "$case_dir/appearance.log") -eq 2 ]]

      # No display takes the same non-applying commit path as Skip/close.
      rm "$case_dir/state/dinx/desktop-first-run-complete" "$case_dir/preset.json"
      run_case
      cmp "$case_dir/appearance-before.json" "$case_dir/config/dinx/appearance.json"
      cmp "$case_dir/installer-before.json" "$case_dir/config/dinx/installer-preferences.json"
      [[ $(wc -l < "$case_dir/appearance.log") -eq 2 ]]
      [[ -f "$case_dir/state/dinx/desktop-first-run-complete" ]]
    done
  done
done

case_dir=$root/defaults
mkdir -p "$case_dir/config" "$case_dir/state"
run_case --dry-run | jq -e '.variant == "dark" and .corners == "square" and .desktop_mode == "classic" and .dock == "none"' >/dev/null
printf '%s\n' '{"variant":"invalid","corners":false,"desktop_mode":"unknown"}' > "$case_dir/preset.json"
run_case --dry-run | jq -e '.variant == "dark" and .corners == "square" and .desktop_mode == "classic"' >/dev/null
rm "$case_dir/preset.json"
run_case
jq -e '.variant == "dark" and .corners == "square" and .desktop_mode == "classic" and .dock == "none"' "$case_dir/config/dinx/appearance.json" >/dev/null
[[ ! -e "$case_dir/appearance.log" ]]

# A failed save must not apply selections that were never persisted.
case_dir=$root/failed-save
mkdir -p "$case_dir/config/dinx/appearance.json" "$case_dir/state"
printf '%s\n' '{"variant":"light","corners":"rounded","desktop_mode":"tiling"}' > "$case_dir/preset.json"
run_case
[[ ! -e "$case_dir/appearance.log" ]]
[[ -d "$case_dir/config/dinx/appearance.json" ]]

printf '%s\n' 'dinx_first_run_appearance_smoke: 12 presets, persisted-before-helper, reload parsing, idempotence, preservation, headless skip, defaults, failed-save gate OK'
