#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
pkg="$root/distro/packages/dinx-dock"
fail() { printf 'dinx_dock_contract: %s\n' "$*" >&2; exit 1; }
for path in "$pkg/PKGBUILD" "$pkg/build.zig" "$pkg/build.zig.zon" "$pkg/src/main.zig" "$pkg/src/kwm_ipc.zig"; do
  [[ -r "$path" ]] || fail "missing input: ${path#$root/}"
done
grep -Fqx 'pkgname=dinx-dock' "$pkg/PKGBUILD" || fail 'package identity is not dinx-dock'
grep -Fq 'layer-shell-qt' "$pkg/PKGBUILD" || fail 'LayerShellQt dependency is missing'
grep -Fq 'LayerShellQtInterface' "$pkg/build.zig" || fail 'LayerShellQt is not linked'
grep -Fq 'KwmIpc.query' "$pkg/src/main.zig" || fail 'KWM polling is missing'
grep -Fq 'KwmIpc.focus' "$pkg/src/main.zig" || fail 'window focus action is missing'
grep -Fq 'KwmIpc.closeWindow' "$pkg/src/main.zig" || fail 'window close action is missing'
grep -Fq 'onHideTimer' "$pkg/src/main.zig" || fail 'auto-hide is missing'
grep -Fq 'libqt6zig' "$pkg/build.zig.zon" || fail 'Qt6 Zig binding is missing'
printf 'dinx_dock_contract package=qt6 layer_shell=true kwm=true focus=true close=true auto_hide=true\n'
