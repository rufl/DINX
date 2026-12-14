#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-session-bus"
for tool in dbus-daemon dbus-send dbus-run-session timeout awk; do
  command -v "$tool" >/dev/null || { printf 'smoke_dinx_session_bus: missing %s\n' "$tool" >&2; exit 1; }
done
real_run_session=$(command -v dbus-run-session)
tmp=$(mktemp -d)
pids=()
cleanup() {
  local pid
  if [[ -s "$tmp/manager.pid" ]]; then pids+=("$(cat "$tmp/manager.pid")"); fi
  for pid in "${pids[@]}"; do kill "$pid" 2>/dev/null || true; done
  for pid in "${pids[@]}"; do wait "$pid" 2>/dev/null || true; done
  rm -rf -- "$tmp"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
mkdir -m 700 "$tmp/user" "$tmp/live" "$tmp/bin"
# Isolate only the canonical runtime location: never touch the invoking user's
# actual bus or manager. All probes and command consumers use real D-Bus IPC.
awk -v runtime="$tmp/user" '
  /^user_runtime=\/run\/user\// { print "user_runtime=" runtime; next }
  { print }
' "$wrapper" >"$tmp/wrapper"
chmod +x "$tmp/wrapper"

cat >"$tmp/bin/dinitctl" <<'SH'
#!/bin/sh
set -eu
[ "$DINIT_SOCKET_PATH" = "$TEST_CONTROL" ]
[ "$1" = --user ]
case "$2" in
  list)
    case "$TEST_MANAGER" in
      absent) exit 1 ;;
      hung) sleep 2; exit 1 ;;
      race)
        n=0
        [ ! -f "$TEST_TMP/lists" ] || n=$(cat "$TEST_TMP/lists")
        n=$((n + 1))
        printf '%s\n' "$n" >"$TEST_TMP/lists"
        [ "$n" -ge 3 ]
        ;;
    esac
    ;;
  start)
    [ "$3" = dbus ]
    [ "$TEST_MANAGER" != failed ] || exit 1
    printf 'start\n' >>"$TEST_TMP/starts"
    if [ ! -s "$TEST_TMP/manager.pid" ]; then
      dbus-daemon --session --fork --address="$TEST_BUS" --print-pid=3 3>"$TEST_TMP/manager.pid"
    fi
    ;;
  *) exit 1 ;;
esac
SH
cat >"$tmp/bin/dbus-run-session" <<'SH'
#!/bin/sh
printf 'fallback\n' >>"$TEST_TMP/fallbacks"
exec "$TEST_REAL_RUN_SESSION" "$@"
SH
cat >"$tmp/consumer" <<'SH'
#!/bin/sh
set -eu
[ "$#" -eq 3 ]
[ "$1" = 'space value' ] && [ -z "$2" ] && [ "$3" = '*?[x]' ]
[ "$DINX_LIVE_SESSION" = 1 ]
[ "$XDG_RUNTIME_DIR" = "$TEST_TMP/live" ]
[ "$DINIT_SOCKET_PATH" = "$TEST_CONTROL" ]
[ -z "${TEST_EXPECT_BUS:-}" ] || [ "$DBUS_SESSION_BUS_ADDRESS" = "$TEST_EXPECT_BUS" ]
dbus-send --bus="$DBUS_SESSION_BUS_ADDRESS" --type=method_call --print-reply \
  --dest=org.freedesktop.DBus --reply-timeout=500 /org/freedesktop/DBus \
  org.freedesktop.DBus.GetConnectionUnixProcessID string:org.freedesktop.DBus \
  | awk '/uint32/ { print $2 }' >"$TEST_RESULT"
[ -s "$TEST_RESULT" ]
printf '%s\n' "$DBUS_SESSION_BUS_ADDRESS" >"$TEST_RESULT.address"
exit "${TEST_EXIT:-0}"
SH
chmod +x "$tmp/bin/"* "$tmp/consumer"
export PATH="$tmp/bin:$PATH" TEST_TMP="$tmp" TEST_REAL_RUN_SESSION="$real_run_session"
export TEST_BUS="unix:path=$tmp/user/bus" TEST_CONTROL="$tmp/control"
export DINIT_SOCKET_PATH="$TEST_CONTROL" DINX_LIVE_SESSION=1 XDG_RUNTIME_DIR="$tmp/live"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$tmp/dead" TEST_MANAGER=race TEST_EXPECT_BUS="$TEST_BUS"
export TEST_RESULT="$tmp/result"
run_consumer() { "$tmp/wrapper" "$tmp/consumer" 'space value' '' '*?[x]'; }

# userspawn startup race, then repeated starts must use the same actual daemon.
run_consumer
manager_pid=$(cat "$tmp/manager.pid")
[[ $(cat "$TEST_RESULT") == "$manager_pid" ]]
run_consumer
[[ $(cat "$TEST_RESULT") == "$manager_pid" ]]
[[ $(wc -l <"$tmp/starts") -eq 2 && ! -e "$tmp/fallbacks" ]]

# Without a manager, reuse the canonical bus before a dead inherited address.
export TEST_MANAGER=absent
unset DINIT_SOCKET_PATH
export TEST_CONTROL="$tmp/user/dinitctl"
run_consumer
[[ $(cat "$TEST_RESULT") == "$manager_pid" && ! -e "$tmp/fallbacks" ]]
kill "$manager_pid"
rm "$tmp/manager.pid"
# D-Bus removes its socket during shutdown; wait before testing other buses.
for ((i=0; i<50; i++)); do [[ -S "$tmp/user/bus" ]] || break; sleep 0.02; done
[[ ! -S "$tmp/user/bus" ]]

# A working inherited bus is valid when userspawn is absent.
dbus-daemon --session --nofork --address="unix:path=$tmp/inherited" &
inherited_pid=$!
pids+=("$inherited_pid")
for ((i=0; i<50; i++)); do [[ ! -S "$tmp/inherited" ]] || break; sleep 0.02; done
export DBUS_SESSION_BUS_ADDRESS="unix:path=$tmp/inherited" TEST_EXPECT_BUS="unix:path=$tmp/inherited"
run_consumer
[[ $(cat "$TEST_RESULT") == "$inherited_pid" && ! -e "$tmp/fallbacks" ]]
# An abruptly terminated daemon leaves a stale socket that must not be joined.
kill -KILL "$inherited_pid"
wait "$inherited_pid" 2>/dev/null || true
pids=()

# No manager or working bus: real standalone daemon, exact argv, live runtime,
# propagated command status, and daemon cleanup after the command exits.
export TEST_EXPECT_BUS= TEST_EXIT=17
status=0
run_consumer || status=$?
[[ "$status" -eq 17 && $(wc -l <"$tmp/fallbacks") -eq 1 ]]
standalone_pid=$(cat "$TEST_RESULT")
! kill -0 "$standalone_pid" 2>/dev/null
! dbus-send --bus="$(cat "$TEST_RESULT.address")" --type=method_call --print-reply \
  --dest=org.freedesktop.DBus --reply-timeout=500 /org/freedesktop/DBus org.freedesktop.DBus.GetId >/dev/null 2>&1
unset TEST_EXIT

# A present but failed/unresponsive manager must not spawn a private bus.
for TEST_MANAGER in failed hung; do
  export TEST_MANAGER
  status=0
  run_consumer >/dev/null 2>&1 || status=$?
  [[ "$status" -ne 0 && $(wc -l <"$tmp/fallbacks") -eq 1 ]]
done
status=0
"$tmp/wrapper" >/dev/null 2>&1 || status=$?
[[ "$status" -eq 64 ]]
printf 'dinx_session_bus_smoke shared_bus=true manager_race=true inherited_bus=true stale_bus_rejected=true standalone_cleanup=true argv=true live_runtime=true manager_failure_closed=true\n'
