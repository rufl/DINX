#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
pkg="$root/distro/packages/mission-center/PKGBUILD"
source_env="$root/distro/packages/mission-center/source.env"
builder="$root/scripts/build-iso-container.sh"
workflow="$root/.github/workflows/p0-iso.yml"
iso_check="$root/scripts/check-iso-content.sh"
overlay="$root/distro/iso/iso-profiles/dinx/root-overlay"
fail() { printf 'mission_center_disabled_contract: %s\n' "$*" >&2; exit 1; }

for path in "$profile" "$groups" "$pkg" "$source_env" "$builder" "$workflow" "$iso_check"; do
  [[ -r "$path" ]] || fail "missing ${path#$root/}"
done

if grep -Fqx '    - mission-center' "$profile"; then
  fail 'Mission Center remains selected in the NEXT profile'
fi
if jq -e '[.groups[] | select(.iso == true) | .packages[]] | index("mission-center") != null' "$groups" >/dev/null; then
  fail 'Mission Center remains selected in an ISO feature group'
fi
if grep -Fq 'build_package mission-center' "$builder" \
  || grep -Fq 'mission-center-*.pkg.tar.zst' "$builder"; then
  fail 'ISO builder still builds or installs Mission Center'
fi
if grep -Fq 'Download latest Mission Center package' "$workflow" \
  || grep -Fq 'mission-center-lean-' "$workflow" \
  || grep -Fq 'DINX_PRECOMPILED_ONLY: mission-center' "$workflow"; then
  fail 'NEXT P0 still downloads or requires a Mission Center artifact'
fi
for required in \
  '  usr/bin/missioncenter' \
  '  usr/share/applications/io.missioncenter.MissionCenter.desktop' \
  '  usr/share/metainfo/io.missioncenter.MissionCenter.metainfo.xml' \
  '  usr/share/licenses/mission-center/COPYING'; do
  if grep -Fqx "$required" "$iso_check"; then
    fail "ISO content contract still requires disabled payload: ${required#  }"
  fi
done
[[ ! -e "$overlay/usr/local/bin/missioncenter-dinx" ]] \
  || fail 'obsolete Mission Center launcher wrapper remains in the rootfs overlay'
[[ ! -e "$overlay/usr/local/share/applications/io.missioncenter.MissionCenter.desktop" ]] \
  || fail 'obsolete Mission Center desktop override remains in the rootfs overlay'

# Keep the pinned recipe available for optional/manual installation, but never
# make the NEXT base ISO depend on it.
source "$source_env"
[[ "$MISSION_CENTER_VERSION" == 1.2.0 ]] || fail 'optional Mission Center version changed without a reviewed pin'
[[ "$MISSION_CENTER_SOURCE_SHA256" =~ ^[0-9a-f]{64}$ ]] || fail 'optional Mission Center source checksum is invalid'
grep -Fq 'pkgname=mission-center' "$pkg" || fail 'optional package recipe name is not mission-center'
printf 'mission_center_contract base_iso=false optional_recipe=true p0_artifact=false\n'
