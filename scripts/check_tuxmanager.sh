#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
pkg="$root/distro/packages/tuxmanager/PKGBUILD"
source_env="$root/distro/packages/tuxmanager/source.env"
dinit_patch="$root/distro/packages/tuxmanager/tuxmanager-dinit.patch"
builder="$root/scripts/build-iso-container.sh"
workflow="$root/.github/workflows/p0-iso.yml"
iso_check="$root/scripts/check-iso-content.sh"
fail() { printf 'tuxmanager_contract: %s\n' "$*" >&2; exit 1; }

for path in "$profile" "$groups" "$pkg" "$source_env" "$dinit_patch" "$builder" "$workflow" "$iso_check"; do
  [[ -r "$path" ]] || fail "missing ${path#$root/}"
done
source "$source_env"
[[ "$TUXMANAGER_VERSION" == 1.1.0 ]] || fail 'TuxManager version changed without a reviewed pin'
[[ "$TUXMANAGER_SOURCE_SHA256" =~ ^[0-9a-f]{64}$ ]] || fail 'TuxManager source checksum is invalid'
dinit_patch_sha256=$(sha256sum -- "$dinit_patch" | awk '{ print $1 }')
! grep -Fqx '    - tuxmanager' "$profile" || fail 'tuxmanager must stay off the ISO roster (off-rootfs package)'
jq -e '.groups.desktop.packages | index("tuxmanager") == null' "$groups" >/dev/null || fail 'desktop group must not list the off-rootfs tuxmanager package'
grep -Fq 'pkgname=tuxmanager' "$pkg" || fail 'package name is not tuxmanager'
grep -Fq 'source.env' "$pkg" || fail 'package does not load source.env'
grep -Fq '$TUXMANAGER_SOURCE_URL' "$pkg" || fail 'upstream TuxManager archive is not pinned'
grep -Fq 'tuxmanager-dinit.patch' "$pkg" || fail 'package does not ship the dinit compatibility patch'
grep -Fq "$dinit_patch_sha256" "$pkg" || fail 'PKGBUILD checksum does not match tuxmanager-dinit.patch'
grep -Fq 'patch --fuzz=0 --forward --strip=1 < "$srcdir/tuxmanager-dinit.patch"' "$pkg" \
  || fail 'package prepare() does not apply tuxmanager-dinit.patch cleanly'
for required_symbol in \
  'ListServicesViaDinit' \
  'ParseDinitListLine' \
  'IsSafeDinitServiceName' \
  'QueryServiceStatus' \
  'QueryServiceLog' \
  'UnitAction::Pause' \
  'UnitAction::Resume' \
  'dinitctl' \
  'pkexec' \
  '/etc/dinit.d'; do
  grep -Fq "$required_symbol" "$dinit_patch" \
    || fail "dinit compatibility patch is missing: $required_symbol"
done
grep -Fq 'qmake6 src/TuxManager.pro' "$pkg" || fail 'package does not use the Qt6 project file'
grep -Fq 'build_package tuxmanager' "$builder" || fail 'ISO builder does not build TuxManager'
! grep -Fq 'pacman_install_local "$package_repo"/tuxmanager-*.pkg.tar.zst' "$builder" || fail 'ISO builder must not install TuxManager into the ISO (off-rootfs package)'
grep -Fq 'scripts/check_tuxmanager.sh' "$workflow" || fail 'workflow does not run the TuxManager contract'
for forbidden in \
  '  usr/bin/tux-manager' \
  '  usr/local/bin/tux-manager' \
  '  usr/share/icons/hicolor/scalable/apps/tux_manager_icon.svg' \
  '  usr/share/applications/io.github.benapetr.TuxManager.desktop' \
  '  usr/share/metainfo/io.github.benapetr.TuxManager.metainfo.xml'; do
  ! grep -Fqx "$forbidden" "$iso_check" || fail "ISO contract still requires the off-rootfs TuxManager payload: $forbidden"
done
wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/tux-manager"
[[ ! -e "$wrapper" ]] || fail 'DINX TuxManager wrapper must not ship on the ISO'
printf 'tuxmanager_contract version=%s source_sha256=true upstream=github base=true dinit=true iso=false\n' "$TUXMANAGER_VERSION"
