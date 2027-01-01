#!/usr/bin/env bash
set -euo pipefail

if ! command -v ps >/dev/null 2>&1; then
  printf 'dinx_session_measurement unavailable=ps\n'
  exit 0
fi

# Aggregate one snapshot for the current desktop user; RSS includes shared
# mappings and must not be interpreted as physical memory unique to DINX.
# ps %CPU is an average over each process lifetime, not instantaneous idle CPU.
printf 'dinx_session_measurement source=procfs snapshot=true cpu_scope=lifetime uid=%s\n' "$(id -u)"
awk '$1 == "MemTotal:" {total = $2} $1 == "MemAvailable:" {available = $2}
  END {printf "system_mem_total_kib=%d system_mem_available_kib=%d\n", total, available}' /proc/meminfo
ps -u "$(id -u)" -o comm=,rss=,%cpu= | awk '
BEGIN {
  # Linux comm is limited to 15 bytes; use the actual truncated names.
  n = split("rediwm dinit dbus-daemon dbus-broker pipewire pipewire-pulse wireplumber octopi-notifier lxqt-policykit- xdg-desktop-por at-spi-bus-laun Xwayland", names, " ")
  for (i = 1; i <= n; i++) tracked[names[i]] = 1
}
$1 in tracked {
  count[$1]++
  rss[$1] += $2
  cpu[$1] += $3
}
END {
  for (i = 1; i <= n; i++) {
    process = names[i]
    if (count[process] == 0) {
      printf "process=%s state=absent rss_kib=0 cpu_percent=0.00\n", process
    } else {
      printf "process=%s state=present instances=%d rss_kib=%d cpu_percent=%.2f\n", process, count[process], rss[process], cpu[process]
    }
  }
}'
