#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
package_dir="$repo_root/distro/packages/rediwm"
source_env="$package_dir/source.env"
pkgbuild="$package_dir/PKGBUILD"
patch="$package_dir/low-performance-defaults.patch"
i18n_patch="$package_dir/i18n-raw-label.patch"
date_patch="$package_dir/lock-date-locale.patch"
tray_patch="$package_dir/tray-activate-menu-fallback.patch"
config="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml"
session="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session"
first_run="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-desktop-first-run"
session_ready="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session-ready"
greeter="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/rediwm-greeter-launch"
p0_workflow="$repo_root/.github/workflows/p0-iso.yml"
builder="$repo_root/scripts/build-iso-container.sh"
profile="$repo_root/distro/iso/iso-profiles/dinx/profile.yaml"
fail() { printf 'check_rediwm: %s\n' "$*" >&2; exit 1; }

[[ -r "$source_env" && -r "$pkgbuild" && -r "$patch" && -r "$i18n_patch" && -r "$date_patch" && -r "$tray_patch" && -r "$config" && -r "$session" && -r "$first_run" && -r "$session_ready" && -r "$greeter" && -r "$p0_workflow" && -r "$builder" && -r "$profile" ]] \
  || fail 'RediWM package, patch, profile, workflow or session helper is missing'
for locale in pt_BR pt_PT es; do
  catalog="$package_dir/locales/$locale.po"
  [[ -s "$catalog" ]] || fail "RediWM catalog is missing: $locale"
  catalog_stats=$(msgfmt --check --statistics -o /dev/null "$catalog" 2>&1) \
    || fail "RediWM catalog is invalid: $locale: $catalog_stats"
  [[ "$catalog_stats" != *"untranslated message"* ]] \
    || fail "RediWM catalog has untranslated entries: $locale"
  ! grep -Fxq '#, fuzzy' "$catalog" || fail "RediWM catalog still contains fuzzy entries: $locale"
  grep -Fq 'No power profile service is running.' "$catalog" \
    || fail "RediWM catalog is missing the completed battery translation key: $locale"
  grep -Fq 'Replace All' "$catalog" \
    || fail "RediWM catalog is missing the completed editor translation key: $locale"
done
for locale in pt_BR pt_PT es; do
  grep -Fq "install -Dm644 \"\$startdir/locales/$locale.po\"" "$pkgbuild" \
    || fail "PKGBUILD does not install the $locale RediWM catalog"
done
source "$source_env"
[[ "$REDIWM_VERSION" == 0.4.5 ]] || fail "RediWM source is not pinned to 0.4.5: $REDIWM_VERSION"
[[ "$REDIWM_SOURCE_URL" == https://github.com/oxydizer/rediwm/archive/refs/tags/v0.4.5.tar.gz ]] \
  || fail 'RediWM source URL is not the v0.4.5 archive'
[[ "$REDIWM_SOURCE_SHA256" == 4a97b2684c2b2d807fb25d72f16bfc12b5a881244725fc1653aceb1e03dd2dec ]] \
  || fail 'RediWM v0.4.5 archive checksum is incorrect'

sha256=$(sha256sum "$patch" | cut -d' ' -f1)
grep -Fq "  '$sha256'" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match low-performance-defaults.patch'
i18n_sha256=$(sha256sum "$i18n_patch" | cut -d' ' -f1)
grep -Fq "  '$i18n_sha256'" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match i18n-raw-label.patch'
date_sha256=$(sha256sum "$date_patch" | cut -d' ' -f1)
grep -Fq "  '$date_sha256'" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match lock-date-locale.patch'
tray_sha256=$(sha256sum "$tray_patch" | cut -d' ' -f1)
grep -Fq "  '$tray_sha256'" "$pkgbuild" \
  || fail 'PKGBUILD checksum does not match tray-activate-menu-fallback.patch'
grep -Fq 'patch -d "rediwm-${pkgver}" -p1 < "$srcdir/tray-activate-menu-fallback.patch"' "$pkgbuild" \
  || fail 'PKGBUILD does not apply the tray Activate fallback patch'
grep -Fq 'zig build test-dinx-config test-dinx-video-thumbnails test-clock-locales test-lock-locales' "$pkgbuild" \
  || fail 'RediWM build does not qualify lock and greeter dates'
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
grep -Fq 'rm -rf "$pkgdir/usr/local/share/rediwm/wallpapers"' "$pkgbuild" \
  || fail 'RediWM package retains its default wallpaper'
wallpapers_dir="$package_dir/wallpapers"
for index in {1..10}; do
  [[ -s "$wallpapers_dir/wallp${index}.jpg" ]] || fail "DINX wallpaper is missing: wallp${index}.jpg"
done
[[ $(find "$wallpapers_dir" -maxdepth 1 -type f | wc -l) -eq 10 ]] \
  || fail 'DINX wallpaper directory does not contain exactly ten images'
grep -Fq 'install -Dm644 "$startdir/wallpapers/wallp${index}.jpg"' "$pkgbuild" \
  || fail 'RediWM package does not install the DINX wallpapers'
grep -Fq 'wallpaper = "wallp1.jpg"' "$session" \
  || fail 'DINX RediWM session does not select the packaged wallpaper'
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
if grep -Fq '/usr/local/libexec/dinx-octopi-notifier' "$first_run"; then
  fail 'RediWM first-login glue must not autostart Octopi Notifier'
fi
grep -Fq 'default_file_manager = "rediwm-files.desktop"' "$session" \
  || fail 'RediWM session does not use RediWM Files desktop entry ID'
grep -Fq 'default_terminal = "rediwm-terminal.desktop"' "$session" \
  || fail 'RediWM session does not use RediTerm desktop entry ID'
grep -Fq 'migrate_default_app_ids' "$session" \
  || fail 'RediWM session does not migrate stale default application IDs'
grep -Fq 'REDIWM_FORCE_DBUS=${REDIWM_FORCE_DBUS:-1}' "$session" \
  || fail 'RediWM direct session does not enable its native StatusNotifier tray host'
grep -Fq '*wayland*|*headless*)' "$session" \
  || fail 'nested RediWM sessions could claim the host status notifier bus'
grep -Fq 'workspace_window_chrome = false$/workspace_window_chrome = true' "$session" \
  || fail 'RediWM session does not restore window chrome for existing configs'
printf 'rediwm_contract version=%s source_sha256=%s low_effect_defaults=true projections=false borders=false transparency=false natural_scroll=false clock_bold=true terminal=rediwm-terminal.desktop file_manager=rediwm-files.desktop icon_theme=MoreWaita\n' \
  "$REDIWM_VERSION" "$REDIWM_SOURCE_SHA256"
