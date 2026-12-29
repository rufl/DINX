#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
helper=$root/distro/packages/dinx-first-run/resources/apply-rediwm-bar
fail() { printf 'test_dinx_first_run_bar: %s\n' "$*" >&2; exit 1; }

sandbox=$(mktemp -d)
trap 'rm -rf -- "$sandbox"' 0
trap 'exit 1' 1 2 3 15
export XDG_CONFIG_HOME="$sandbox/config with spaces"
export reload_log="$sandbox/reloads"
mkdir -p "$sandbox/bin"
cat > "$sandbox/bin/rediwm-msg" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >> "$reload_log"
exit "${reload_status:-0}"
EOF
chmod +x "$sandbox/bin/rediwm-msg"
PATH="$sandbox/bin:$PATH"
export PATH
config=$XDG_CONFIG_HOME/rediwm/config.toml

sh "$helper" top
printf '[compositor]\ntaskbar_position = "top"\n' > "$sandbox/expected"
cmp -s "$sandbox/expected" "$config" || fail 'top did not create compositor config'
[ "$(cat "$reload_log")" = reload ] || fail 'initial write did not reload'
[ "$(stat -c %a "$config")" = 600 ] || fail 'new config is not private'
inode=$(stat -c %i "$config")
sh "$helper" top
[ "$(stat -c %i "$config")" = "$inode" ] || fail 'unchanged config was replaced'
[ "$(wc -l < "$reload_log")" -eq 1 ] || fail 'unchanged config reloaded'

printf '[compositor]\n  taskbar_position   =   "top" # custom formatting\n' > "$config"
inode=$(stat -c %i "$config")
sh "$helper" top
[ "$(stat -c %i "$config")" = "$inode" ] || fail 'equivalent custom formatting was replaced'
[ "$(wc -l < "$reload_log")" -eq 1 ] || fail 'equivalent custom formatting reloaded'
sh "$helper" bottom
printf '[compositor]\n  taskbar_position   =   "bottom" # custom formatting\n' > "$sandbox/expected"
cmp -s "$sandbox/expected" "$config" || fail 'key formatting or comment was lost'
[ "$(wc -l < "$reload_log")" -eq 2 ] || fail 'formatted change did not reload'

cat > "$config" <<'EOF'
# Personal RediWM settings
[theme]
accent = "blue"

[compositor] # keep this section comment
focus_follows_mouse = true
taskbar_position = "top"
animations = false

[bindings]
mod = "Super"
EOF
chmod 640 "$config"
cat > "$sandbox/expected" <<'EOF'
# Personal RediWM settings
[theme]
accent = "blue"

[compositor] # keep this section comment
focus_follows_mouse = true
taskbar_position = "bottom"
animations = false

[bindings]
mod = "Super"
EOF
sh "$helper" bottom
cmp -s "$sandbox/expected" "$config" || fail 'bottom did not preserve unrelated settings'
[ "$(stat -c %a "$config")" = 640 ] || fail 'existing permissions changed'
[ "$(wc -l < "$reload_log")" -eq 3 ] || fail 'bottom did not reload exactly once'
sh "$helper" bottom
[ "$(wc -l < "$reload_log")" -eq 3 ] || fail 'unchanged bottom reloaded'

for invalid in 'top;touch injected' left ''; do
  if sh "$helper" "$invalid" 2>/dev/null; then fail 'invalid position was accepted'; fi
  cmp -s "$sandbox/expected" "$config" || fail 'invalid position modified config'
done
if sh "$helper" 2>/dev/null || sh "$helper" top bottom 2>/dev/null; then
  fail 'invalid argument count was accepted'
fi
[ "$(wc -l < "$reload_log")" -eq 3 ] || fail 'invalid request reloaded'
[ ! -e injected ] || fail 'invalid argument was executed'

cat > "$config" <<'EOF'
# Keep all existing settings
[theme]
accent = "red"
EOF
cat > "$sandbox/expected" <<'EOF'
# Keep all existing settings
[theme]
accent = "red"

[compositor]
taskbar_position = "top"
EOF
sh "$helper" top
cmp -s "$sandbox/expected" "$config" || fail 'missing compositor table was not appended'
[ "$(wc -l < "$reload_log")" -eq 4 ] || fail 'new compositor table did not reload'

printf 'do not overwrite\n' > "$sandbox/symlink-target"
rm "$config"
ln -s "$sandbox/symlink-target" "$config"
if sh "$helper" bottom 2>/dev/null; then fail 'symlink config was accepted'; fi
[ "$(cat "$sandbox/symlink-target")" = 'do not overwrite' ] || fail 'symlink target was overwritten'
rm "$config"
mkdir "$config"
if sh "$helper" bottom 2>/dev/null; then fail 'nonregular config was accepted'; fi
[ "$(wc -l < "$reload_log")" -eq 4 ] || fail 'failed writes reloaded'
rmdir "$config"

reload_status=1; export reload_status
sh "$helper" bottom 2>/dev/null
[ "$(cat "$config")" = "$(printf '[compositor]\ntaskbar_position = \"bottom\"')" ] \
  || fail 'reload failure lost saved config'
[ "$(wc -l < "$reload_log")" -eq 5 ] || fail 'failed reload was not attempted'

# Exercise the command-missing case with a controlled PATH, not the host PATH.
mkdir "$sandbox/without-rediwm-msg"
for command in awk chmod cmp mkdir mktemp mv rm; do
  ln -s "/usr/bin/$command" "$sandbox/without-rediwm-msg/$command"
done
rm "$config"
PATH="$sandbox/without-rediwm-msg" /bin/sh "$helper" top
[ "$(cat "$config")" = "$(printf '[compositor]\ntaskbar_position = "top"')" ] \
  || fail 'missing rediwm-msg lost saved config'
[ "$(wc -l < "$reload_log")" -eq 5 ] || fail 'missing command attempted reload'

printf 'test_dinx_first_run_bar: passed\n'
