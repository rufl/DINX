#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
package_dir="$repo_root/distro/packages/rediwm"
source_env="$package_dir/source.env"
pkgbuild="$package_dir/PKGBUILD"
patch="$package_dir/low-performance-defaults.patch"
config="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml"
session="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session"
first_run="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-desktop-first-run"
session_ready="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session-ready"
greeter="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/rediwm-greeter-launch"
p0_workflow="$repo_root/.github/workflows/p0-iso.yml"
builder="$repo_root/scripts/build-iso-container.sh"
profile="$repo_root/distro/iso/iso-profiles/dinx/profile.yaml"
fail() { printf 'check_rediwm: %s\n' "$*" >&2; exit 1; }

[[ -r "$source_env" && -r "$pkgbuild" && -r "$patch" && -r "$config" && -r "$session" && -r "$first_run" && -r "$session_ready" && -r "$greeter" && -r "$p0_workflow" && -r "$builder" && -r "$profile" ]] \
  || fail 'RediWM package, patch, profile, workflow or session helper is missing'
source "$source_env"
[[ "$REDIWM_VERSION" == 0.4.3 ]] || fail "RediWM source is not pinned to 0.4.3: $REDIWM_VERSION"
[[ "$REDIWM_SOURCE_URL" == https://github.com/oxydizer/rediwm/archive/refs/tags/v0.4.3.tar.gz ]] \
  || fail 'RediWM source URL is not the v0.4.3 archive'
[[ "$REDIWM_SOURCE_SHA256" == 518b4ed1c48b2b5602bcfe68e13705bfeb1296d550b03a248f652afe2ba65c0d ]] \
  || fail 'RediWM v0.4.3 archive checksum is incorrect'

sha256=$(sha256sum "$patch" | cut -d' ' -f1)
grep -Fq "  '$sha256'" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match low-performance-defaults.patch'
config_tests="$package_dir/dinx-config-tests.zig"
[[ -r "$config_tests" ]] || fail 'DINX config round-trip regression test is missing'
test_sha256=$(sha256sum "$config_tests" | cut -d' ' -f1)
grep -Fq "  '$test_sha256')" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match dinx-config-tests.zig'
grep -Fq 'zig build test-dinx-config' "$pkgbuild" \
  || fail 'RediWM build does not validate config loading and Settings persistence'
for local_source in video-thumbnail-only.patch video-thumbnail-main.zig; do
  local_sha256=$(sha256sum "$package_dir/$local_source" | cut -d' ' -f1)
  grep -Fq "  '$local_sha256'" "$pkgbuild" \
    || fail "PKGBUILD checksum does not match $local_source"
done
grep -Fq 'test-dinx-video-thumbnails' "$pkgbuild" \
  || fail 'RediWM build does not qualify video thumbnails without the removed player'
grep -Fqx 'distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml' "$package_dir/cache-inputs" \
  || fail 'RediWM package cache does not include the tested ISO config'
grep -Fq "'low-performance-defaults.patch'" "$pkgbuild" || fail 'PKGBUILD does not ship the low-performance defaults patch'
grep -Fq 'patch -d "rediwm-${pkgver}" -p1 < "$srcdir/low-performance-defaults.patch"' "$pkgbuild" \
  || fail 'PKGBUILD does not apply the low-performance defaults patch'
grep -Fq '    - rediwm' "$profile" || fail 'ISO profile does not install RediWM'
grep -Fq 'distro/packages/rediwm/**' "$p0_workflow" || fail 'P0 does not trigger when RediWM sources change'
grep -Fq 'scripts/check_rediwm.sh' "$p0_workflow" || fail 'P0 does not validate RediWM before assembly'
grep -Fq 'build_package rediwm' "$builder" || fail 'ISO builder does not build RediWM'
grep -Fq 'rediwm_package=$(find "$package_repo"' "$builder" || fail 'ISO builder does not verify the generated RediWM package'
grep -Fq 'find "$pkgdir/usr/local/share/rediwm/wallpapers" -type f ! -name default.png -delete' "$pkgbuild" \
  || fail 'RediWM package does not prune bundled wallpapers while preserving its fallback'
grep -Fq "find \"\$pkgdir/usr/local/share/rediwm/themes\" -type f -path '*/wallpapers/*' -delete" "$pkgbuild" \
  || fail 'RediWM package does not prune theme wallpaper payloads'
grep -Fq 'sed -i -E' "$pkgbuild" \
  || fail 'RediWM package does not neutralize theme wallpaper references'

for required in \
  '--- a/src/config/default.zig' \
  '--- a/src/config/loader.zig' \
  '--- a/src/ui/theme.zig' \
  '--- a/src/ui/theme_file.zig' \
  '+    if (eql(u8, name, "window_border_width")) return .{ .min = 0, .max = 16 };' \
  'natural_scroll: bool = false' \
  'default_file_manager: []const u8 = "rediwm-files.desktop"' \
  'default_terminal: []const u8 = "rediwm-terminal.desktop"' \
  'icon_theme: []const u8 = "MoreWaita"' \
  'desktop_mode: DesktopMode = .classic' \
  'workspace_window_chrome: bool = true' \
  'taskbar_previews: bool = false' \
  'popup_projection: bool = false' \
  'start_projection: bool = false' \
  'projection_beams: bool = false' \
  'projection_haze: f32 = 0.0' \
  'projection_blur: f32 = 0' \
  'popup_material: types.PopupMaterial = .clear' \
  'font_rendering: FontRendering = .crisp' \
  'window_border_width: f32 = 0' \
  'taskbar_outline_width: f32 = 0' \
  'selection_alpha: f32 = 1' \
  'shadow_size: f32 = 0'; do
  grep -Fq -- "$required" "$patch" || fail "low-performance patch is missing: $required"
done

for required in \
  'font_rendering = "crisp"' \
  'clock_bold = true' \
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
  'icon_theme = "MoreWaita"' \
  'default_file_manager = "rediwm-files.desktop"' \
  'default_terminal = "rediwm-terminal.desktop"' \
  'workspace_window_chrome = true' \
  'taskbar_previews = false' \
  'popup_projection = false' \
  'start_projection = false' \
  'projection_blur = 0' \
  'popup_material = "clear"' \
  'canvas_columns = 1'; do
  grep -Fq "$required" "$session" || fail "RediWM session helper is missing: $required"
done
for helper in "$session" "$first_run" "$session_ready" "$greeter"; do
  sh -n "$helper"
done
for required in \
  'REDIWM_ICON_THEME="${REDIWM_ICON_THEME:-MoreWaita}"' \
  'XDG_DATA_DIRS="/usr/local/share:/usr/share${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"'; do
  grep -Fq "$required" "$session" || fail "RediWM session helper is missing: $required"
  grep -Fq "$required" "$greeter" || fail "RediWM greeter launcher is missing: $required"
done
grep -Fq 'apply_rediwm_region' "$first_run" || fail 'First-run helper does not persist the chosen locale for RediWM'
grep -Fq 'LANG LANGUAGE LC_ALL TZ XKB_DEFAULT_LAYOUT' "$session_ready" \
  || fail 'RediWM readiness helper does not propagate the chosen locale'
grep -Fq 'default_file_manager = "rediwm-files.desktop"' "$session" \
  || fail 'RediWM session does not use RediWM Files desktop entry ID'
grep -Fq 'default_terminal = "rediwm-terminal.desktop"' "$session" \
  || fail 'RediWM session does not use RediTerm desktop entry ID'
grep -Fq 'migrate_default_app_ids' "$session" \
  || fail 'RediWM session does not migrate stale default application IDs'
grep -Fq 'workspace_window_chrome = false$/workspace_window_chrome = true' "$session" \
  || fail 'RediWM session does not restore window chrome for existing configs'
printf 'rediwm_contract version=%s source_sha256=%s low_effect_defaults=true projections=false borders=false transparency=false natural_scroll=false clock_bold=true terminal=rediwm-terminal.desktop file_manager=rediwm-files.desktop icon_theme=MoreWaita\n' \
  "$REDIWM_VERSION" "$REDIWM_SOURCE_SHA256"
