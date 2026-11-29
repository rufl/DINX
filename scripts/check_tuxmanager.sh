#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
pkg="$root/distro/packages/tuxmanager/PKGBUILD"
patch_file="$root/distro/packages/tuxmanager/dinit-servicehelper.patch"
source_env="$root/distro/packages/tuxmanager/source.env"
builder="$root/scripts/build-iso-container.sh"
workflow="$root/.github/workflows/p0-iso.yml"
iso_check="$root/scripts/check-iso-content.sh"
fail() { printf 'tuxmanager_contract: %s\n' "$*" >&2; exit 1; }

for path in "$profile" "$groups" "$pkg" "$source_env" "$patch_file" "$builder" "$workflow" "$iso_check"; do
  [[ -r "$path" ]] || fail "missing ${path#$root/}"
done
grep -Fq 'patch -Np1 -i "$startdir/dinit-servicehelper.patch"' "$pkg" \
  || fail 'PKGBUILD does not apply the dinit service patch'
grep -Fq 'IsDinitAvailable' "$patch_file" || fail 'dinit availability support is missing'
grep -Fq 'ListServicesViaDinitctl' "$patch_file" || fail 'dinit service listing support is missing'
grep -Fq 'ManageUnitViaDinitctl' "$patch_file" || fail 'dinit service management support is missing'
source "$source_env"
[[ "$TUXMANAGER_VERSION" == 1.1.0 ]] || fail 'TuxManager version changed without a reviewed pin'
[[ "$TUXMANAGER_SOURCE_SHA256" =~ ^[0-9a-f]{64}$ ]] || fail 'TuxManager source checksum is invalid'
grep -Fqx '    - tuxmanager' "$profile" || fail 'profile is missing tuxmanager'
grep -Fq '                "tuxmanager",' "$groups" || fail 'desktop group is missing tuxmanager'
grep -Fq 'pkgname=tuxmanager' "$pkg" || fail 'package name is not tuxmanager'
grep -Fq 'source.env' "$pkg" || fail 'package does not load source.env'
grep -Fq '$TUXMANAGER_SOURCE_URL' "$pkg" || fail 'upstream TuxManager archive is not pinned'
grep -Fq 'qmake6 src/TuxManager.pro' "$pkg" || fail 'package does not use the Qt6 project file'
grep -Fq 'build_package tuxmanager' "$builder" || fail 'ISO builder does not build TuxManager'
grep -Fq 'tuxmanager-*.pkg.tar.zst' "$builder" || fail 'ISO builder does not install TuxManager before ISO assembly'
grep -Fq 'scripts/check_tuxmanager.sh' "$workflow" || fail 'workflow does not run the TuxManager contract'
for required in \
  '  usr/bin/tux-manager' \
  '  usr/local/bin/tux-manager' \
  '  usr/share/icons/hicolor/scalable/apps/tux_manager_icon.svg' \
  '  usr/share/applications/io.github.benapetr.TuxManager.desktop' \
  '  usr/share/metainfo/io.github.benapetr.TuxManager.metainfo.xml'; do
  grep -Fqx "$required" "$iso_check" || fail "ISO contract is missing: $required"
done
wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/tux-manager"
[[ -x "$wrapper" ]] || fail 'DINX TuxManager dark wrapper is missing'
grep -Fqx 'exec /usr/bin/tux-manager "$@"' "$wrapper" \
  || fail 'DINX TuxManager wrapper does not exec the packaged binary'
grep -Fqx 'export QT_QPA_PLATFORMTHEME=qt6ct' "$wrapper" \
  || fail 'DINX TuxManager wrapper does not force qt6ct'
printf 'tuxmanager_contract version=%s source_sha256=true upstream=github base=true\n' "$TUXMANAGER_VERSION"
