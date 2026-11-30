#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
pkgdir="$root/distro/packages/redbean"
pkgbuild="$pkgdir/PKGBUILD"
build_zig="$pkgdir/build.zig"
backend="$pkgdir/src/main.zig"
shell_qml="$pkgdir/qml/shell.qml"
button_qml="$pkgdir/qml/RedbeanButton.qml"
wrapper="$pkgdir/redbean"
supervisor="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-session-supervisor"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
builder="$root/scripts/build-iso-container.sh"

fail() {
    printf 'redbean_contract: %s\n' "$*" >&2
    exit 1
}

for path in "$pkgbuild" "$build_zig" "$backend" "$shell_qml" "$button_qml" "$wrapper" "$supervisor" "$profile" "$groups" "$builder"; do
    [[ -r "$path" ]] || fail "missing input: ${path#$root/}"
done

grep -Fqx 'pkgname=redbean' "$pkgbuild" || fail 'package identity is not redbean'
grep -Fq 'depends=(quickshell qt6-declarative qt6-wayland' "$pkgbuild" || fail 'Qt6/Quickshell dependencies are missing'
if grep -Eiq 'astal|morghulis|gtk4-layer-shell' "$pkgbuild" "$build_zig" "$backend" "$shell_qml"; then
    fail 'Redbean still depends on Astal, Morghulis or GTK layer shell'
fi
[[ ! -e "$pkgdir/src/gtk.h" ]] || fail 'GTK backend remains in Redbean'

grep -Fq 'gio-2.0' "$build_zig" || fail 'GIO backend link is missing'
grep -Fq 'redbeanctl' "$build_zig" || fail 'redbeanctl target is missing'
grep -Fq 'PanelWindow' "$shell_qml" || fail 'Quickshell panel is missing'
grep -Fq 'redbeanctl' "$shell_qml" || fail 'QML does not use redbeanctl'
grep -Fq 'Accessible.role' "$button_qml" || fail 'launcher button accessibility is missing'
grep -Fq 'exec quickshell' "$wrapper" || fail 'Redbean wrapper does not launch Quickshell'

grep -Fq 'start_required shell redbean' "$supervisor" || fail 'session supervisor does not start Redbean'
if grep -Fq 'morghulis' "$supervisor"; then
    fail 'session supervisor still references Morghulis'
fi
grep -Fq 'start_optional dock dinx-dock' "$supervisor" || fail 'session supervisor does not start the Qt6 dock'
grep -Fqx '    - redbean' "$profile" || fail 'Redbean is missing from the profile'
grep -Fq '    - quickshell' "$profile" || fail 'Quickshell is missing from the profile'
grep -Fq '    - zenkai' "$profile" || fail 'Zenkai is missing from the profile'
grep -Fq '"redbean",' "$groups" || fail 'Redbean is missing from feature groups'
grep -Fq '"zenkai",' "$groups" || fail 'Zenkai is missing from feature groups'
grep -Fq 'build_package redbean' "$builder" || fail 'ISO builder does not build Redbean'
grep -Fq 'build_package zenkai' "$builder" || fail 'ISO builder does not build Zenkai'

[[ ! -d "$root/distro/packages/astal" ]] || fail 'Astal package remains'
[[ ! -d "$root/distro/packages/morghulis" ]] || fail 'Morghulis package remains'
printf 'redbean_contract package=quickshell backend=redbeanctl panel=qt6+quickshell astal=false morghulis=false zenkai=true\n'