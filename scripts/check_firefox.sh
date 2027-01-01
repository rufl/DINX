#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
mimeapps="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/xdg/mimeapps.list"
iso_check="$root/scripts/check-iso-content.sh"
workflow="$root/.github/workflows/p0-iso.yml"

fail() {
  printf 'firefox_contract: FAIL: %s\n' "$1" >&2
  exit 1
}

for path in "$profile" "$groups" "$mimeapps" "$iso_check" "$workflow"; do
  [[ -r "$path" ]] || fail "missing file: ${path#$root/}"
done

grep -Fqx '    - librewolf' "$profile" || fail 'profile is missing LibreWolf'
if grep -Eiq '(^|[[:space:]])firefox(-i18n-[^[:space:]]+)?([[:space:]]|$)|firefox\.desktop' "$profile" "$groups" "$mimeapps"; then
  fail 'Firefox remains selected or registered'
fi
grep -Fq 'dinx-app-env' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/librewolf" \
  || fail 'LibreWolf wrapper does not consume first-run language'
jq -e '.groups.desktop.packages | index("librewolf") != null' "$groups" >/dev/null \
  || fail 'desktop group is missing LibreWolf'
if grep -Eiq '(^|[[:space:]])floorp([[:space:]]|$)|floorp\.desktop' "$profile" "$groups" "$mimeapps"; then
  fail 'Floorp remains selected or registered'
fi
for mime in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
  grep -Fqx "$mime=librewolf.desktop;" "$mimeapps" || fail "LibreWolf is not the default $mime handler"
done
for required in \
  '  usr/bin/librewolf' \
  '  usr/share/applications/librewolf.desktop'; do
  grep -Fqx "$required" "$iso_check" || fail "ISO contract is missing: $required"
done
grep -Fq 'scripts/check_firefox.sh' "$workflow" || fail 'workflow does not run the LibreWolf contract'
printf 'firefox_contract firefox_disabled=true librewolf_default=true floorp=false\n'
