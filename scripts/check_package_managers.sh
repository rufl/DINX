#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf 'package_managers_contract: %s\n' "$*" >&2
  exit 1
}

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_root"

# paru is the AUR helper (CLI, used by DINXPanel's read-only upgrade report);
# octopi is the interactive pacman/AUR front-end. Atlas is the reviewed
# graphical package manager for Arch, AUR, Flatpak and AppImage sources.
for path in \
  distro/packages/paru/PKGBUILD \
  distro/packages/paru/source.env \
  distro/packages/paru/paru.conf \
  distro/packages/octopi/PKGBUILD \
  distro/packages/octopi/source.env \
  distro/packages/atlas-pm/PKGBUILD \
  distro/packages/atlas-pm/source.env \
  distro/packages/atlas-pm/dinx-locale.patch \
  distro/packages/python-proxy_tools/PKGBUILD \
  distro/packages/python-proxy_tools/source.env \
  distro/packages/python-pywebview/PKGBUILD \
  distro/packages/python-pywebview/source.env; do
  [[ -f "$path" ]] || fail "missing package-management contract file: $path"
done

source distro/packages/paru/source.env
source distro/packages/octopi/source.env
source distro/packages/atlas-pm/source.env

[[ "$PARU_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid paru version: $PARU_VERSION"
[[ "$PARU_SOURCE_URL" == *"Morganamilo/paru/archive/"*"${PARU_VERSION}.tar.gz" ]] \
  || fail 'paru source URL is not pinned to the source release'
grep -Fq 'pkgver="$PARU_VERSION"' distro/packages/paru/PKGBUILD \
  || fail 'paru PKGBUILD version is not wired to source.env'
grep -Fq '"$PARU_SOURCE_SHA256"' distro/packages/paru/PKGBUILD \
  || fail 'paru PKGBUILD checksum is not wired to source.env'
grep -Fq 'cargo update -p openssl --precise 0.10.78' distro/packages/paru/PKGBUILD \
  || fail 'paru does not pin Rust OpenSSL bindings compatible with Artix OpenSSL 4.1'
grep -Fq 'cargo update -p openssl-sys --precise 0.9.118' distro/packages/paru/PKGBUILD \
  || fail 'paru does not pin an openssl-sys release compatible with Artix OpenSSL 4.1'

[[ "$OCTOPI_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid Octopi version: $OCTOPI_VERSION"
[[ "$OCTOPI_SOURCE_URL" == *"aarnt/octopi/archive/refs/tags/v"*"${OCTOPI_VERSION}.tar.gz" ]] \
  || fail 'Octopi source URL is not pinned to the tagged upstream archive'
grep -Fq 'pkgver="$OCTOPI_VERSION"' distro/packages/octopi/PKGBUILD \
  || fail 'Octopi PKGBUILD version is not wired to source.env'
grep -Fq '"$OCTOPI_SOURCE_SHA256"' distro/packages/octopi/PKGBUILD \
  || fail 'Octopi PKGBUILD checksum is not wired to source.env'
# DINX ships sudo for general use, but Octopi must still elevate through pkexec/polkit like
# the installer and GParted, never through qt-sudo's su/sudo/doas backends.
octopi_patch=$(ls distro/packages/octopi/*.patch 2>/dev/null | head -1)
[[ -n "$octopi_patch" ]] || fail 'Octopi has no pkexec elevation patch'
grep -Fq 'pkexec' "$octopi_patch" \
  || fail 'Octopi patch does not route elevation through pkexec'
if grep -Eq '\b(qt-sudo|ctn_QTSUDO)\b' distro/packages/octopi/PKGBUILD; then
  fail 'Octopi recipe still depends on qt-sudo instead of polkit'
fi
grep -Fq 'octopi-pkexec' distro/packages/octopi/PKGBUILD \
  || fail 'Octopi PKGBUILD does not apply the pkexec elevation patch'

[[ "$ATLAS_PM_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid Atlas version: $ATLAS_PM_VERSION"
[[ "$ATLAS_PM_SOURCE_URL" == *"Vatteck/Atlas/archive/refs/tags/v${ATLAS_PM_VERSION}.tar.gz" ]] \
  || fail 'Atlas source URL is not pinned to its tagged upstream archive'
grep -Fq 'pkgver="$ATLAS_PM_VERSION"' distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas PKGBUILD version is not wired to source.env'
grep -Fq '"$ATLAS_PM_SOURCE_SHA256"' distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas PKGBUILD checksum is not wired to source.env'
grep -Fq 'SETUPTOOLS_SCM_PRETEND_VERSION="$pkgver"' distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas build does not provide a deterministic setuptools-scm version'
grep -Fq 'GIT_CEILING_DIRECTORIES="$srcdir"' distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas build can walk into the parent DINX checkout during version detection'
grep -Fq "if key == 'ID' and value in {'arch', 'artix'}:" distro/packages/atlas-pm/dinx-pkexec.patch \
  || fail 'Atlas does not recognize Artix as Arch-compatible'
grep -Fq "if key == 'ID_LIKE' and 'arch' in value.split():" distro/packages/atlas-pm/dinx-pkexec.patch \
  || fail 'Atlas does not parse ID_LIKE values robustly'
grep -Fq "'dinx-locale.patch'" distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas PKGBUILD does not apply the locale patch'
grep -Fq "DINX_APP_LANGUAGE" distro/packages/atlas-pm/dinx-locale.patch \
  || fail 'Atlas locale patch does not read the selected DINX language'
source distro/packages/python-proxy_tools/source.env
[[ "$PROXY_TOOLS_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid proxy_tools version: $PROXY_TOOLS_VERSION"
[[ "$PROXY_TOOLS_SOURCE_URL" == https://files.pythonhosted.org/*/proxy_tools-"${PROXY_TOOLS_VERSION}".tar.gz ]] \
  || fail 'proxy_tools source URL is not pinned to its release archive'
grep -Fq 'pkgver="$PROXY_TOOLS_VERSION"' distro/packages/python-proxy_tools/PKGBUILD \
  || fail 'proxy_tools PKGBUILD version is not wired to source.env'
grep -Fq '"$PROXY_TOOLS_SOURCE_SHA256"' distro/packages/python-proxy_tools/PKGBUILD \
  || fail 'proxy_tools PKGBUILD checksum is not wired to source.env'
source distro/packages/python-pywebview/source.env
[[ "$PYWEBVIEW_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid pywebview version: $PYWEBVIEW_VERSION"
[[ "$PYWEBVIEW_SOURCE_URL" == "https://github.com/r0x0r/pywebview/archive/refs/tags/${PYWEBVIEW_VERSION}.tar.gz" ]] \
  || fail 'pywebview source URL is not pinned to its tagged upstream archive'
grep -Fq 'pkgver="$PYWEBVIEW_VERSION"' distro/packages/python-pywebview/PKGBUILD \
  || fail 'pywebview PKGBUILD version is not wired to source.env'
grep -Fq '"$PYWEBVIEW_SOURCE_SHA256"' distro/packages/python-pywebview/PKGBUILD \
  || fail 'pywebview PKGBUILD checksum is not wired to source.env'
grep -Fq 'python-pywebview' distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas does not declare its pywebview runtime dependency'
grep -Fq "'dinx-locale.patch'" distro/packages/atlas-pm/PKGBUILD \
  || fail 'Atlas does not apply the DINX locale patch'
for locale in pt_br pt_pt; do
  for component in view appimage arch flatpak snap web debian; do
    if [[ "$component" == view ]]; then
      path="distro/packages/atlas-pm/locales/view/$locale"
    else
      path="distro/packages/atlas-pm/locales/$component/$locale"
    fi
    [[ -s "$path" ]] || fail "Atlas is missing $locale translation for $component"
  done
done
grep -Fq 'DINX_FIRST_RUN_LANGUAGE' distro/packages/atlas-pm/dinx-locale.patch \
  || fail 'Atlas does not use the first-run language environment'
grep -Fq 'python-proxy_tools' distro/packages/python-pywebview/PKGBUILD \
  || fail 'pywebview does not declare its proxy_tools runtime dependency'

for package in paru octopi atlas-pm; do
  if grep -Eiq '(^|[^[:alnum:]_])systemd([^[:alnum:]_]|$)' "distro/packages/$package/PKGBUILD"; then
    fail "$package PKGBUILD contains a systemd dependency or integration"
  fi
done
grep -Fq 'etc/paru.conf' distro/packages/paru/PKGBUILD || fail 'paru Artix pacman configuration is not packaged'
grep -Fq 'pacman' distro/packages/octopi/PKGBUILD || fail 'octopi is not tied to the Artix pacman stack'
grep -Fq 'pacman' distro/packages/paru/PKGBUILD || fail 'paru is not tied to the Artix pacman stack'
grep -Fq 'Do not add Arch Linux repositories' distro/packages/paru/paru.conf || fail 'paru configuration does not enforce Artix repositories'

grep -Fq '    - paru' distro/iso/iso-profiles/dinx/profile.yaml || fail 'paru is missing from the DINX payload'
grep -Fq '    - octopi' distro/iso/iso-profiles/dinx/profile.yaml || fail 'octopi is missing from the DINX payload'
grep -Fq '    - atlas-pm' distro/iso/iso-profiles/dinx/profile.yaml || fail 'Atlas is missing from the DINX payload'
grep -Fq '    - pacman-contrib' distro/iso/iso-profiles/dinx/profile.yaml || fail 'pacman-contrib (checkupdates) is missing from the DINX payload'
for retired in seafoam-settings; do
  if grep -Fqx "    - $retired" distro/iso/iso-profiles/dinx/profile.yaml; then
    fail "retired package-manager component remains in the profile: $retired"
  fi
done

builder=scripts/build-iso-container.sh
grep -Fq 'build_package paru' "$builder" || fail 'ISO builder does not build paru'
grep -Fq 'build_package octopi' "$builder" || fail 'ISO builder does not build octopi'
grep -Fq 'build_package python-proxy_tools' "$builder" \
  || fail 'ISO builder does not build proxy_tools for pywebview'
grep -Fq 'build_package python-pywebview' "$builder" \
  || fail 'ISO builder does not build pywebview for Atlas'
proxy_tools_build_line=$(grep -nF 'build_package python-proxy_tools' "$builder" | cut -d: -f1)
pywebview_build_line=$(grep -nF 'build_package python-pywebview' "$builder" | cut -d: -f1)
atlas_build_line=$(grep -nF 'build_package atlas-pm' "$builder" | cut -d: -f1)
[[ "$proxy_tools_build_line" =~ ^[0-9]+$ && "$pywebview_build_line" =~ ^[0-9]+$ && "$atlas_build_line" =~ ^[0-9]+$ ]] \
  || fail 'ISO builder package build order is incomplete'
(( proxy_tools_build_line < pywebview_build_line && pywebview_build_line < atlas_build_line )) \
  || fail 'ISO builder must build proxy_tools, pywebview, then Atlas'
printf 'package_managers_contract paru=%s octopi=%s atlas=%s proxy_tools=%s pywebview=%s elevation=pkexec artix_policy=true pinned_payload=true systemd_dependencies=false\n' \
  "$PARU_VERSION" "$OCTOPI_VERSION" "$ATLAS_PM_VERSION" "$PROXY_TOOLS_VERSION" "$PYWEBVIEW_VERSION"
