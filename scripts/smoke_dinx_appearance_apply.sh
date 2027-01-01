#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
helper="$root/distro/packages/dinx-first-run/resources/apply-rediwm-appearance"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/home/.config/dinx" "$tmp/home/.config/rediwm" "$tmp/bin"
cat > "$tmp/bin/theme-sync" <<'EOF'
#!/bin/sh
set -eu
[ "$#" -eq 2 ] && [ "$1" = --apply ]
case $2 in dark|light) ;; *) exit 2 ;; esac
printf '%s\n' "$2" >> "$DINX_TEST_SYNC_LOG"
EOF
cat > "$tmp/bin/rediwm-msg" <<'EOF'
#!/bin/sh
set -eu
[ "$#" -eq 1 ] && [ "$1" = reload ]
printf '%s\n' reload >> "$DINX_TEST_RELOAD_LOG"
EOF
chmod +x "$tmp/bin/theme-sync" "$tmp/bin/rediwm-msg"
export PATH="$tmp/bin:$PATH"
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config"
export DINX_THEME_SYNC_HELPER="$tmp/bin/theme-sync"
export DINX_TEST_SYNC_LOG="$tmp/sync.log" DINX_TEST_RELOAD_LOG="$tmp/reload.log"
config="$XDG_CONFIG_HOME/rediwm/config.toml"
appearance="$XDG_CONFIG_HOME/dinx/appearance.json"

# Custom expanded grid, theme overrides, comments and unrelated settings must be retained.
cat > "$config" <<'EOF'
# User custom configuration
[custom]
value = 42

[compositor]
# Keep this comment
desktop_mode = "canvas"
canvas_columns = 4
canvas_rows = 4
custom_switch = true

[theme]
window_bg = "rgba(1,2,3,1)"
font = "Noto Sans"
EOF
for spec in 'light rounded classic' 'dark square canvas' 'light square tiling'; do
  set -- $spec
  variant=$1 corners=$2 mode=$3
  jq -n --arg variant "$variant" --arg corners "$corners" --arg mode "$mode" \
    '{variant:$variant,corners:$corners,desktop_mode:$mode,custom:"kept"}' > "$appearance"
  "$helper"
  grep -Fq '# User custom configuration' "$config"
  grep -Fq 'value = 42' "$config"
  grep -Fq 'custom_switch = true' "$config"
  grep -Fq 'font = "Noto Sans"' "$config"
  grep -Fq "desktop_mode = \"$mode\"" "$config"
  grep -Fq "base = \"rediwm-$variant\"" "$config"
  if [[ $variant == dark ]]; then
    grep -Fq 'dark_mode = true' "$config"
    grep -Fq 'window_bg = "rgba(8,9,11,1)"' "$config"
  else
    grep -Fq 'dark_mode = false' "$config"
    grep -Fq 'window_bg = "rgba(246,247,249,1)"' "$config"
  fi
  if [[ $corners == square ]]; then
    grep -Eq '^radius = 0$' "$config"
    grep -Fq 'border_radius = 0' "$config"
    grep -Fq 'taskbar_shape = ""' "$config"
  else
    grep -Eq '^radius = 5$' "$config"
    grep -Fq 'border_radius = 10' "$config"
    grep -Fq 'chrome_round_buttons = true' "$config"
  fi
  # A custom canvas grid is not overwritten.
  if [[ $mode == canvas && $spec == 'dark square canvas' ]]; then
    grep -Fq 'canvas_columns = 4' "$config"
    grep -Fq 'canvas_rows = 4' "$config"
  fi
done
[[ $(cat "$DINX_TEST_SYNC_LOG" | wc -l) -eq 3 ]]
[[ $(cat "$DINX_TEST_RELOAD_LOG" | wc -l) -eq 3 ]]

# Repeated Apply must be byte-for-byte idempotent and must not reload.
before=$(sha256sum "$config")
reload_before=$(wc -l < "$DINX_TEST_RELOAD_LOG")
"$helper"
[[ $(sha256sum "$config") == "$before" ]]
[[ $(wc -l < "$DINX_TEST_RELOAD_LOG") -eq $reload_before ]]

# Invalid persisted choices must be refused before changing either file.
cp "$config" "$tmp/before-invalid" 2>/dev/null || true
cp "$config" "$tmp/config-before-invalid"
printf '%s\n' '{"variant":"invalid","corners":"rounded","desktop_mode":"classic"}' > "$appearance"
if "$helper" >/dev/null 2>&1; then
  echo 'invalid appearance was accepted' >&2
  exit 1
fi
cmp "$config" "$tmp/config-before-invalid"
printf 'appearance apply smoke: variants, corners, desktop modes, custom preservation, idempotence, invalid refusal PASS\n'
