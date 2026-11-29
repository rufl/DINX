#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
pkgdir="$root/distro/packages/redbean"
pkgbuild="$pkgdir/PKGBUILD"
launcher="$pkgdir/redbean"
backend="$pkgdir/src/main.zig"
shell="$pkgdir/qml/shell.qml"
supervisor="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-session-supervisor"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
zenkai="$root/distro/packages/zenkai/PKGBUILD"

fail() {
  printf 'redbean_contract: %s\n' "$*" >&2
  exit 1
}

for path in "$pkgbuild" "$launcher" "$backend" "$shell" "$supervisor" "$profile" "$zenkai"; do
  [[ -r "$path" ]] || fail "missing input: $path"
done

# Redbean owns the Quickshell UI and its Zig desktop/action backend.
grep -Fqx 'pkgname=redbean' "$pkgbuild" || fail 'Redbean package identity is incorrect'
grep -Eq '^[[:space:]]*source=\(\)[[:space:]]*$' "$pkgbuild" || fail 'Redbean must build from checked-in source'
grep -Fq 'quickshell' "$pkgbuild" || fail 'Redbean does not depend on Quickshell'
grep -Fq 'qt6-declarative' "$pkgbuild" || fail 'Redbean does not depend on Qt6 Declarative'
grep -Fq '/usr/bin/redbeanctl' "$pkgbuild" || fail 'Redbean backend is not installed'
grep -Fq '/usr/bin/redbean' "$pkgbuild" || fail 'Redbean launcher is not installed'
grep -Fq '/usr/share/redbean/shell.qml' "$pkgbuild" || fail 'Redbean shell is not installed'
grep -Fq '/usr/share/redbean/RedbeanButton.qml' "$pkgbuild" || fail 'Redbean shell button component is not installed'
grep -Fqx 'exec quickshell -p /usr/share/redbean/shell.qml "$@"' "$launcher" \
  || fail 'Redbean launcher does not start the packaged Quickshell UI'
grep -Fq 'import Quickshell' "$shell" || fail 'Redbean shell does not import Quickshell'
grep -Fq 'PanelWindow {' "$shell" || fail 'Redbean shell lacks a panel'
grep -Fq 'exclusiveZone:' "$shell" || fail 'Redbean panel does not reserve screen space'
grep -Fq 'NotificationServer {' "$shell" || fail 'Redbean shell lacks notifications'
grep -Fq 'SystemTray.items' "$shell" || fail 'Redbean shell lacks a system tray'
grep -Fq '"/usr/bin/redbeanctl"' "$shell" || fail 'Redbean UI does not use its Zig backend'
grep -Fq 'launcher.zenkai' "$shell" || fail 'Redbean UI does not expose Zenkai'
grep -Fq 'launcher.files' "$shell" || fail 'Redbean UI does not expose the file manager'
grep -Fq '"pcmanfm-qt.desktop"' "$backend" || fail 'Redbean backend does not launch PCManFM-Qt'
grep -Fq '"/usr/bin/zenkai"' "$backend" || fail 'Redbean backend does not launch Zenkai'
grep -Fq 'g_desktop_app_info_new' "$backend" || fail 'Redbean backend does not resolve desktop IDs'
grep -Fq 'validDesktopId' "$backend" || fail 'Redbean backend does not validate desktop IDs'
grep -Fq 'start_required shell redbean' "$supervisor" || fail 'session supervisor does not require Redbean'
grep -Fqx '    - redbean' "$profile" || fail 'profile does not ship Redbean'
grep -Fqx '    - quickshell' "$profile" || fail 'profile does not ship Quickshell'

# Zenkai is a checksum-pinned release, shipped as an actual package and launcher.
grep -Fqx 'pkgname=zenkai' "$zenkai" || fail 'Zenkai package identity is incorrect'
grep -Fqx 'pkgver=1.7' "$zenkai" || fail 'Zenkai release pin changed'
grep -Fqx "sha256sums=('307c8abd7cfebaa6b8e45363f58c36a6c03abc247ffb5553b2b61d15ae88d5b8')" "$zenkai" \
  || fail 'Zenkai release checksum changed'
grep -Fq 'github.com/dayvster/zenkai/releases/download/v${pkgver}' "$zenkai" \
  || fail 'Zenkai source is not tied to its pinned release'
for payload in /usr/bin/zenkai /usr/share/applications/zenkai.desktop; do
  grep -Fq "$payload" "$zenkai" || fail "Zenkai package does not install $payload"
done
grep -Fqx '    - zenkai' "$profile" || fail 'profile does not ship Zenkai'

for retired in morghulis dinx-dock pcmanfm; do
  if grep -Fqx "    - $retired" "$profile"; then
    fail "retired desktop package remains selected: $retired"
  fi
done
printf 'redbean_contract package=in-tree backend=zig shell=quickshell panel=true notifications=true tray=true zenkai=pinned pcmanfm_qt=true supervisor=required retired_shell=false\n'
