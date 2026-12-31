#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
pkg="$root/distro/packages/dinx-dock"
fail() { printf 'dinx_dock_contract: %s\n' "$*" >&2; exit 1; }
for path in "$pkg/PKGBUILD" "$pkg/build.zig" "$pkg/build.zig.zon" "$pkg/src/main.zig" "$pkg/dinx-dockctl"; do
  [[ -r "$path" ]] || fail "missing input: ${path#$root/}"
done
grep -Fqx 'pkgname=dinx-dock' "$pkg/PKGBUILD" || fail 'package identity is not dinx-dock'
grep -Fq 'layer-shell-qt' "$pkg/PKGBUILD" || fail 'LayerShellQt dependency is missing'
grep -Fq 'LayerShellQtInterface' "$pkg/build.zig" || fail 'LayerShellQt is not linked'
grep -Fq 'QVBoxLayout.new(window)' "$pkg/src/main.zig" || fail 'vertical edge layout is missing'
for anchor in AnchorTop AnchorBottom AnchorLeft AnchorRight; do
  grep -Fq "layer_enums.Anchor.$anchor" "$pkg/src/main.zig" || fail "edge anchor is missing: $anchor"
done
grep -Fq 'if (reserve_space) dock_thickness + 8 else 0' "$pkg/src/main.zig" || fail 'exclusive zone ignores reserve-space preference'
grep -Fq 'onHideTimer' "$pkg/src/main.zig" || fail 'auto-hide is missing'
grep -Fq 'libqt6zig' "$pkg/build.zig.zon" || fail 'Qt6 Zig binding is missing'
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
feature_groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
grep -Fqx '    - dinx-dock' "$profile" || fail 'dock is not installed in rootfs'
grep -Fq 'build_package dinx-dock' "$root/scripts/build-iso-container.sh" || fail 'ISO does not build the dock package'
jq -e '.groups.desktop.packages | index("dinx-dock") != null' "$feature_groups" >/dev/null || fail 'dock is not in the ISO desktop package group'
session="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-desktop-first-run"
grep -Fq '"$dock_helper" apply' "$session" || fail 'RediWM session does not apply the dock appearance'
"$root/scripts/smoke_dinx_dockctl.sh"
printf 'dinx_dock_contract package=qt6 layer_shell=true rediwm=true edges=4 appearance=true\n'
