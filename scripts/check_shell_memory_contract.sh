#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
redbean="$root/distro/packages/redbean/src"
pori_patch="$root/distro/packages/pori/pori-memory.patch"
supervisor="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-session-supervisor"
kwm="$root/distro/packages/kwm/PKGBUILD"
kwim="$root/distro/packages/kwim/PKGBUILD"
fail() {
  printf 'shell_memory_contract: %s\n' "$*" >&2
  exit 1
}

for path in "$redbean/main.zig" "$pori_patch" \
  "$supervisor" "$kwm" "$kwim"; do
  [[ -r "$path" ]] || fail "missing input: ${path#$root/}"
done

# Redbean is a short-lived Zig CLI: each invocation releases its process-owned
# memory on exit; Qt/Quickshell owns the persistent shell UI.
if grep -Eq 'gtk[0-9]?|Gtk|gdk_' "$redbean/main.zig"; then
  fail 'Redbean backend must not depend on GTK'
fi


# Pori's dialog callback owns option strings through the dialog lifetime, then
# releases its arena after the callback returns.
grep -Fq 'std.heap.ArenaAllocator' "$pori_patch" \
  || fail 'Pori dialog does not isolate option allocations'
grep -Fq 'arena.deinit();' "$pori_patch" \
  || fail 'Pori dialog arena is not released'

# River/KWM/KWIM are long-lived external processes: the supervisor tracks every
# child and terminates all tracked children on every exit path.
grep -Fq 'child_pids=' "$supervisor" \
  || fail 'session supervisor has no child ownership list'
grep -Fq 'trap cleanup EXIT' "$supervisor" \
  || fail 'session supervisor has no exit cleanup'
grep -Fq 'stop_child()' "$supervisor" \
  || fail 'session supervisor has no bounded child teardown'
grep -Fq 'wait "$pid"' "$supervisor" \
  || fail 'session supervisor does not reap tracked children'
grep -Fq 'kill -TERM "$pid"' "$supervisor" \
  || fail 'session supervisor does not terminate tracked children'
grep -Fq -- '-Doptimize=ReleaseSafe' "$kwm" \
  || fail 'KWM is not built with bounded-release optimization'
grep -Fq -- '-Doptimize=ReleaseSafe' "$kwim" \
  || fail 'KWIM is not built with bounded-release optimization'
grep -Fq 'start_required wm kwm' "$supervisor" \
  || fail 'KWM is not supervised as a required River component'
grep -Fq 'starts KWIM' "$supervisor" \
  || fail 'KWIM ownership is not documented at the KWM boundary'


printf 'shell_memory_contract redbean=true pori=true river=true kwm=true kwim=true runtime_valgrind=not_claimed\n'
