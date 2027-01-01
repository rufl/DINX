#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
profile="$repo_root/distro/iso/iso-profiles/dinx/profile.yaml"
common="$repo_root/distro/iso/iso-profiles/common/common.yaml"
groups="$repo_root/distro/iso/iso-profiles/dinx/feature-groups.json"
mimeapps="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/etc/xdg/mimeapps.list"
iso_check="$repo_root/scripts/check-iso-content.sh"
workflow="$repo_root/.github/workflows/p0-iso.yml"
builder="$repo_root/scripts/build-iso-container.sh"
calamares_check="$repo_root/scripts/check_calamares_partitioning.sh"
package_updates="$repo_root/.github/package-updates.json"
pori_dir="$repo_root/distro/packages/pori"

fail() {
  printf 'pori_storage_contract: %s\n' "$*" >&2
  exit 1
}

require_file() {
  [[ -r "$1" ]] || fail "missing file: ${1#$repo_root/}"
}

for path in \
  "$profile" "$common" "$groups" "$mimeapps" "$iso_check" "$workflow" "$builder" "$calamares_check" \
  "$package_updates" \
  "$pori_dir/PKGBUILD" "$pori_dir/source.env" \
  "$pori_dir/units-dinit.zig" "$pori_dir/privops-dinit.zig" \
  "$pori_dir/pori-dinit.patch" "$pori_dir/pori-memory.patch" \
  "$pori_dir/pori-i18n.zig" "$pori_dir/pori-ui-i18n.patch" \
  "$pori_dir/pori-mount-service" \
  "$pori_dir/pori-memory.patch" \
  "$repo_root/scripts/smoke_pori_zig.sh"; do
  require_file "$path"
done

for package in 7zip gparted rediwm pori; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
  jq -e --arg package "$package" '.groups.desktop.packages | index($package) != null' "$groups" >/dev/null \
    || fail "desktop feature group is missing $package"
done
grep -Fqx '  - linux' "$common" || fail 'common profile no longer installs the kernel ntfs3 driver'

grep -Fqx 'inode/directory=rediwm-files.desktop;' "$mimeapps" \
  || fail 'RediWM Files is not the default directory handler'

for removed in nemo gvfs gvfs-afc gvfs-gphoto2 gvfs-mtp gvfs-nfs gvfs-smb partitionmanager thunar thunar-archive-plugin thunar-volman tumbler phyto pcmanfm; do
  if grep -Fqx "    - $removed" "$profile"; then
    fail "removed storage package remains in profile: $removed"
  fi
  if jq -e --arg package "$removed" 'any(.groups[].packages[]; . == $package)' "$groups" >/dev/null; then
    fail "removed storage package remains in feature groups: $removed"
  fi
done

# Phyto was retired from the DINX roster: no recipe, no update manifest entry, no
# desktop override, no ISO payload requirement and no builder step may come back.
for phyto_path in \
  "$repo_root/distro/packages/phyto" \
  "$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/org.aqueous.Phyto.desktop"; do
  if [[ -e "$phyto_path" ]]; then
    fail "retired Phyto artifact remains in the tree: ${phyto_path#$repo_root/}"
  fi
done
if grep -Fq 'phyto' "$package_updates"; then
  fail 'retired Phyto package remains in the upstream update manifest'
fi
if grep -Fq 'build_package phyto' "$builder"; then
  fail 'ISO builder still builds the retired Phyto package'
fi
for retired_payload in \
  '  usr/bin/phyto' \
  '  usr/share/applications/org.aqueous.Phyto.desktop'; do
  if grep -Fqx "$retired_payload" "$iso_check"; then
    fail "ISO contract still requires the retired Phyto payload: $retired_payload"
  fi
done
for required in \
  '  usr/bin/pori' \
  '  usr/local/libexec/pori-mount-service' \
  '  usr/bin/7z' \
  '  usr/bin/gparted' \
  '  usr/share/applications/com.pori.app.desktop' \
  '  usr/lib/7zip/7z.so' \
  '  usr/share/applications/org.sevenzipl.SevenZipL.desktop' \
  '  usr/share/applications/gparted.desktop'; do
  grep -Fqx "$required" "$iso_check" || fail "ISO contract is missing: $required"
done

if grep -Eiq 'labwc|noctalia' "$profile" "$groups" "$mimeapps"; then
  fail 'retired Labwc or Noctalia integration remains in the storage contract'
fi

for path in "$pori_dir/units-dinit.zig" "$pori_dir/privops-dinit.zig" "$pori_dir/watch-dinit.zig" "$pori_dir/PKGBUILD" "$pori_dir/pori-mount-service"; do
  if grep -Eiq 'systemd|systemctl|/etc/systemd' "$path"; then
    fail "Pori dinit implementation contains systemd references: ${path#$repo_root/}"
  fi
done
for required in '/etc/dinit.d' 'dinitctl --system' 'type = process' 'pori-mount-service' 'restart = true' 'restart-delay = 5' 'restart-limit-count = 0' 'ntfs3'; do
  grep -Fq -- "$required" "$pori_dir/privops-dinit.zig" || fail "Pori dinit implementation is missing: $required"
done
grep -Fq 'std.heap.ArenaAllocator' "$pori_dir/pori-memory.patch" \
  || fail 'Pori dialog allocation lifetime patch is missing'
grep -Fq 'arena.deinit();' "$pori_dir/pori-memory.patch" \
  || fail 'Pori dialog allocation lifetime patch does not release its arena'
grep -Fq "'pori-i18n.zig'" "$pori_dir/PKGBUILD" \
  || fail 'Pori package does not install its language helper'
grep -Fq "'pori-ui-i18n.patch'" "$pori_dir/PKGBUILD" \
  || fail 'Pori package does not apply its language patch'
grep -Fq 'DINX_APP_LANGUAGE' "$pori_dir/pori-i18n.zig" \
  || fail 'Pori language helper does not read the selected DINX language'
grep -Fq 'i18n.translate' "$pori_dir/pori-ui-i18n.patch" \
  || fail 'Pori UI patch does not translate visible strings'

source "$pori_dir/source.env"
[[ "$PORI_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid Pori version: $PORI_VERSION"
[[ "$PORI_SOURCE_SHA256" =~ ^[0-9a-f]{64}$ ]] || fail 'Pori source checksum is invalid'
grep -Fq 'pkgver="$PORI_VERSION"' "$pori_dir/PKGBUILD" \
  || fail 'Pori package version is not wired to source.env'
# Verify local package sources before the full ISO build invokes makepkg.
mount_service_digest=$(
  cd "$pori_dir"
  startdir=$PWD
  source ./PKGBUILD
  for index in "${!source[@]}"; do
    if [[ "${source[index]}" == pori-mount-service ]]; then
      printf '%s\n' "${sha256sums[index]}"
    fi
  done
)
[[ -n "$mount_service_digest" ]] || fail 'Pori mount service is missing from package sources'
[[ "$(sha256sum "$pori_dir/pori-mount-service" | cut -d' ' -f1)" == "$mount_service_digest" ]] \
  || fail 'Pori mount service checksum does not match the package recipe'
grep -Fq '"$PORI_SOURCE_SHA256"' "$pori_dir/PKGBUILD" \
  || fail 'Pori package checksum is not wired to source.env'
if grep -Fq 'pori-zig17.patch' "$pori_dir/PKGBUILD"; then
  fail 'Pori still applies the obsolete pre-0.2.0 Zig compatibility patch'
fi

grep -Fq 'build_package pori' "$builder" || fail 'ISO builder does not build Pori'
grep -Fq '"${ZIG:-zig}" build' "$pori_dir/PKGBUILD" || fail 'Pori package does not honor the selected Zig toolchain'
grep -Fq 'zig_version=0.17.0' "$builder" || fail 'ISO builder does not pin Zig 0.17 for Pori'
grep -Fq 'zig_sha256=1cbe9df9f27e6b78d14ccbca43b6703a404ef79ef1c463de901d7f088d4e2026' "$builder" \
  || fail 'ISO builder does not verify the Zig 0.17 archive'
grep -Fq 'extra_env+=("ZIG=$zig_root/zig")' "$builder" \
  || fail 'ISO builder does not pass Zig 0.17 to Pori'
grep -Fq 'scripts/smoke_pori_zig.sh' "$workflow" || fail 'workflow does not run the Pori Zig source smoke'
grep -Fq 'scripts/check_pori_storage.sh' "$workflow" || fail 'workflow does not run the Pori storage contract'
grep -Fq 'ntfs3\.ko' "$iso_check" || fail 'ISO contract does not require the kernel ntfs3 module'

printf 'pori_storage_contract pori=true rediwm_files=true directory_handler=rediwm-files.desktop dinit=true udisks2_backend=true archive_tool=7zip partition_editor=gparted old_storage_stack=false phyto=false ntfs3_live_rw=true ntfs3_legacy_optional=true pori_zig=0.17.0 qhostty=false\n'
