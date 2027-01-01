#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
cat >"$tmp/bin/ps" <<'EOF'
#!/bin/sh
cat "$DINX_PS_FIXTURE"
EOF
chmod +x "$tmp/bin/ps"
export PATH="$tmp/bin:$PATH"
export DINX_PS_FIXTURE="$tmp/processes"

# Live and installed sessions should have no resident audio server before a
# client connects. The notifier remains present to keep the tray icon usable.
cat >"$DINX_PS_FIXTURE" <<'EOF'
rediwm 64000 0.1
dbus-daemon 2000 0.0
octopi-notifier 16000 0.2
EOF
output=$("$root/scripts/measure_dinx_session.sh")
grep -Eq '^system_mem_total_kib=[1-9][0-9]* system_mem_available_kib=[0-9]+$' <<<"$output"
grep -Fqx 'process=rediwm state=present instances=1 rss_kib=64000 cpu_percent=0.10' <<<"$output"
grep -Fqx 'process=octopi-notifier state=present instances=1 rss_kib=16000 cpu_percent=0.20' <<<"$output"
for process in pipewire pipewire-pulse wireplumber; do
  grep -Fqx "process=$process state=absent rss_kib=0 cpu_percent=0.00" <<<"$output"
done

# Audio clients demand-start all three services, and two clients may share a
# daemon without being counted as one process.
cat >"$DINX_PS_FIXTURE" <<'EOF'
rediwm 64000 0.1
pipewire 8000 0.4
pipewire 9000 0.3
pipewire-pulse 10000 0.2
wireplumber 12000 0.1
EOF
output=$("$root/scripts/measure_dinx_session.sh")
grep -Fqx 'process=pipewire state=present instances=2 rss_kib=17000 cpu_percent=0.70' <<<"$output"
grep -Fqx 'process=pipewire-pulse state=present instances=1 rss_kib=10000 cpu_percent=0.20' <<<"$output"
grep -Fqx 'process=wireplumber state=present instances=1 rss_kib=12000 cpu_percent=0.10' <<<"$output"
printf 'dinx_session_measurement_test idle=true audio_on_demand=true\n'
