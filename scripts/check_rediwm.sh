#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
package_dir="$repo_root/distro/packages/rediwm"
source_env="$package_dir/source.env"
pkgbuild="$package_dir/PKGBUILD"
patch="$package_dir/low-performance-defaults.patch"
config="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml"
session="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session"
fail() { printf 'check_rediwm: %s\n' "$*" >&2; exit 1; }

[[ -r "$source_env" && -r "$pkgbuild" && -r "$patch" && -r "$config" && -r "$session" ]] \
  || fail 'RediWM package, patch, profile config or session helper is missing'
source "$source_env"
[[ "$REDIWM_VERSION" == 0.4.1 ]] || fail "RediWM source is not pinned to 0.4.1: $REDIWM_VERSION"
[[ "$REDIWM_SOURCE_URL" == https://github.com/oxydizer/rediwm/archive/refs/tags/v0.4.1.tar.gz ]] \
  || fail 'RediWM source URL is not the v0.4.1 archive'
[[ "$REDIWM_SOURCE_SHA256" == ae51825ddbb1c49c370b5672e0dab5bb1cabc1a2f4e2ea29aa5d6656b808d30a ]] \
  || fail 'RediWM v0.4.1 archive checksum is incorrect'

sha256=$(sha256sum "$patch" | cut -d' ' -f1)
grep -Fqx "  '$sha256')" <(tail -n1 <(sed -n '/^sha256sums=/,$p' "$pkgbuild")) 2>/dev/null \
  || grep -Fq "'$sha256')" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match low-performance-defaults.patch'
grep -Fq "'low-performance-defaults.patch'" "$pkgbuild" || fail 'PKGBUILD does not ship the low-performance defaults patch'
grep -Fq 'patch -d "rediwm-${pkgver}" -p1 < "$srcdir/low-performance-defaults.patch"' "$pkgbuild" \
  || fail 'PKGBUILD does not apply the low-performance defaults patch'

for required in \
  '--- a/src/config/loader.zig' \
  '--- a/src/ui/theme.zig' \
  'desktop_mode: DesktopMode = .classic' \
  'workspace_window_chrome: bool = false' \
  'taskbar_previews: bool = false' \
  'popup_projection: bool = false' \
  'start_projection: bool = false' \
  'projection_beams: bool = false' \
  'projection_haze: f32 = 0.0' \
  'projection_blur: f32 = 0' \
  'popup_material: types.PopupMaterial = .clear' \
  'font_rendering: FontRendering = .grayscale' \
  'window_border_width: f32 = 0' \
  'taskbar_outline_width: f32 = 0' \
  'selection_alpha: f32 = 1' \
  'shadow_size: f32 = 0'; do
  grep -Fq -- "$required" "$patch" || fail "low-performance patch is missing: $required"
done

for required in \
  'font_rendering = "grayscale"' \
  'border_glow_enabled = false' \
  'button_hover_glow_enabled = false' \
  'window_border_width = 0' \
  'window_inner_border_width = 0' \
  'taskbar_outline_width = 0' \
  'selection_alpha = 1' \
  'glass = "rgba(15,19,38,1)"' \
  'shadow_size = 0' \
  'radius = 0'; do
  grep -Fqx "$required" "$config" || fail "DINX RediWM config is missing: $required"
done
for required in \
  'DINX low-performance defaults' \
  'desktop_mode = "classic"' \
  'taskbar_previews = false' \
  'popup_projection = false' \
  'start_projection = false' \
  'projection_blur = 0' \
  'popup_material = "clear"' \
  'canvas_columns = 1'; do
  grep -Fq "$required" "$session" || fail "RediWM session helper is missing: $required"
done
sh -n "$session"
printf 'rediwm_contract version=%s source_sha256=%s low_effect_defaults=true projections=false borders=false transparency=false\n' \
  "$REDIWM_VERSION" "$REDIWM_SOURCE_SHA256"
