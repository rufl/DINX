#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
pkgdir="$root/distro/packages/dinx-first-run"
pkgbuild="$pkgdir/PKGBUILD"
frontend="$pkgdir/src/main.zig"
desktop="$pkgdir/resources/dinx-first-run.desktop"
glue="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-desktop-first-run"
theme_sync="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-sync-session-theme"
session="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session"
migrate="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-config-migrate"
supervisor="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-session-supervisor"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
kwm_config="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/xdg/kwm/config.zon"
rediwm_config="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml"
fail() {
  printf 'dinx_first_run_contract: %s\n' "$*" >&2
  exit 1
}

for path in "$pkgbuild" "$frontend" "$desktop" "$glue" "$theme_sync" "$supervisor" "$session" "$migrate" "$profile" "$kwm_config" "$rediwm_config"; do
  [[ -r "$path" ]] || fail "missing input: $path"
done
# RediWM rejects the whole file when any section/key is unknown. A syntactically
# valid but unsupported desktop/shadow block silently loses the locale and logo.
python3 - "$rediwm_config" "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/dinx/branding/dinx-ray-mark.svg" <<'PY' \
  || fail 'RediWM seed config cannot load the DINX menu icon and desktop settings'
import pathlib
import sys
import tomllib

config = tomllib.loads(pathlib.Path(sys.argv[1]).read_text())
supported = {
    "theme": {"start_button_icon", "radius", "shadow_size", "shadow_offset_y"},
    "compositor": {"desktop_mode", "taskbar_position", "dock_enabled"},
    "desktop": {"enabled"},
}
if set(config) != set(supported) or any(set(config[k]) - v for k, v in supported.items()):
    raise SystemExit("unsupported RediWM section or setting")
if config["theme"]["start_button_icon"] != "/usr/share/dinx/branding/dinx-ray-mark.svg":
    raise SystemExit("start menu icon path differs from the packaged asset")
if not pathlib.Path(sys.argv[2]).is_file() or config["desktop"]["enabled"] is not True:
    raise SystemExit("DINX icon missing or RediWM desktop disabled")
PY


# Package identity: an in-tree Zig app with the toolkit deps the wizard needs.
grep -Fqx 'pkgname=dinx-first-run' "$pkgbuild" || fail 'PKGBUILD package name is not dinx-first-run'
grep -Eq '^[[:space:]]*source=\(\)[[:space:]]*$' "$pkgbuild" || fail 'first-run must build from its checked-in source tree'
grep -Fq 'depends=(gtk4 libadwaita glib2 dconf)' "$pkgbuild" || fail 'first-run runtime dependency contract changed'
grep -Fq 'install -Dm755 "$srcdir/stage/bin/dinx-first-run" "$pkgdir/usr/bin/dinx-first-run"' "$pkgbuild" \
  || fail 'first-run is not installed to /usr/bin/dinx-first-run'
grep -Fqx 'Exec=dinx-first-run' "$desktop" || fail 'first-run desktop entry launch command is incorrect'
grep -Fqx 'NoDisplay=true' "$desktop" || fail 'first-run must not appear in the application menu'

# The GTK4 wizard persists appearance and installer inputs for RediWM and the
# Qt6 session, without configuring the retired GTK shell or a separate dock.
grep -Fq 'dinx/appearance.json' "$frontend" || fail 'first-run does not write the shared appearance file'
grep -Fq 'installer-preferences.json' "$frontend" || fail 'first-run does not persist Calamares installer preferences'
grep -Fq 'desktop-first-run-complete' "$frontend" || fail 'first-run has no completion marker'
grep -Fq 'const Bar = enum { top, bottom };' "$frontend" \
  || fail 'first-run does not offer top and bottom RediWM taskbar placements'
grep -Fq 'bar: Bar = .bottom' "$frontend" || fail 'first-run default bar placement is not bottom'
grep -Fq '"bar":"{s}"' "$frontend" || fail 'first-run does not persist taskbar placement in appearance.json'
grep -Fq 'rediwm/config.toml' "$glue" || fail 'first-run does not configure RediWM'
grep -Fq 'set_rediwm_value' "$glue" || fail 'first-run RediWM configuration is not atomic'
grep -Fq 'desktop_mode' "$glue" && grep -Fq 'classic' "$glue" \
  || fail 'first-run does not keep RediWM in floating classic mode'
grep -Fq 'taskbar_position' "$glue" || fail 'first-run does not persist RediWM taskbar placement'
if grep -Eiq 'com\.arkye\.morghulis|navbar-anchor|dinx-dock' "$frontend"; then
  fail 'first-run still configures the retired shell or dock'
fi
# The interactive wizard must not flash the light Adwaita default before the
# user's appearance choice is committed.
grep -Fq 'ADW_COLOR_SCHEME_FORCE_DARK' "$frontend" \
  || fail 'first-run does not force the dark libadwaita scheme at startup'
grep -Fq '#090b18' "$frontend" || fail 'first-run does not use the RediWM background palette'
grep -Fq '#5eead4' "$frontend" || fail 'first-run does not use the RediWM accent palette'
grep -Fq '    .width = 0,' "$kwm_config" \
  || fail 'KWM window border must be disabled so GTK rounded borders are not wrapped by a square compositor border'
grep -Fq '0x3a4352ff' "$kwm_config" \
  || fail 'KWM focused border is not the neutral DINX border'
for variant in 'prefer-dark' 'prefer-light'; do
  grep -Fq "$variant" "$frontend" || fail "first-run does not offer the $variant color scheme"
done
for family in Skeuos Orchis Fluent Jasper; do
  grep -Fq "$family" "$frontend" || fail "first-run does not offer the $family theme family"
done
grep -Fq 'theme: Theme = .orchis' "$frontend" || fail 'first-run default theme is not Orchis'
if grep -Fq '    "DINX",' "$frontend"; then
  fail 'first-run still offers the retired DINX GTK theme'
fi
for language in 'en-US' 'pt-BR' '"fr"' '"de"' '"nl"' '"da"' 'pt-PT' '"es"' '"it"' 'en-GB' '"uk"' '"ja"' 'zh-CN' 'zh-TW'; do
  grep -Fq "$language" "$frontend" || fail "first-run does not support EuroOffice language: $language"
done
for locale in en_US.UTF-8 pt_BR.UTF-8 fr_FR.UTF-8 de_DE.UTF-8 nl_NL.UTF-8 da_DK.UTF-8 pt_PT.UTF-8 es_ES.UTF-8 it_IT.UTF-8 en_GB.UTF-8 uk_UA.UTF-8 ja_JP.UTF-8 zh_CN.UTF-8 zh_TW.UTF-8; do
  grep -Fq "$locale" "$frontend" || fail "first-run does not generate locale: $locale"
done
for location in America/New_York America/Chicago America/Denver America/Los_Angeles America/Anchorage Pacific/Honolulu America/Sao_Paulo America/Manaus America/Rio_Branco America/Noronha Europe/Paris Europe/Berlin Europe/Amsterdam Europe/Copenhagen Europe/Lisbon Atlantic/Madeira Atlantic/Azores Europe/Madrid Atlantic/Canary Europe/Rome Europe/London Europe/Kyiv Asia/Tokyo Asia/Shanghai Asia/Urumqi Asia/Taipei; do
  grep -Fq "$location" "$frontend" || fail "first-run does not offer location: $location"
done
grep -Fq 'c.adw_window_title_new("DINX", "Configuração inicial / Initial setup")' "$frontend" \
  || fail 'first-run header does not expose DINX setup identity'
grep -Fq 'c.adw_toolbar_view_set_content(@ptrCast(toolbar), stack_widget);' "$frontend" \
  || fail 'first-run pages are not attached below the branded toolbar'
grep -Fq 'c.adw_application_window_set_content(window, toolbar);' "$frontend" \
  || fail 'first-run window bypasses the branded toolbar'

# The session glue runs the wizard once, applies locale, then syncs the toolkits,
# and it must never be able to abort the session.
sh -n "$glue" || fail 'first-run glue has invalid shell syntax'
sh -n "$session" || fail 'RediWM session has invalid shell syntax'
sh -n "$migrate" || fail 'RediWM config migration helper has invalid shell syntax'
migration_tmp=$(mktemp -d)
trap 'rm -rf -- "$migration_tmp"' EXIT
cat >"$migration_tmp/config.toml" <<'TOML'
[theme]
radius = 5.0
[shadow]
enable = true
size = 8.0
[desktop]
show_icons = true
[region]
locale = "pt_BR.UTF-8"
TOML
"$migrate" "$migration_tmp/config.toml" || fail 'RediWM migration failed on legacy config'
if grep -Fqx '[shadow]' "$migration_tmp/config.toml" \
  || grep -Eq '^[[:space:]]*show_icons[[:space:]]*=' "$migration_tmp/config.toml"; then
  fail 'RediWM migration left unsupported legacy keys in the config'
fi
grep -Fqx 'enabled = true' "$migration_tmp/config.toml" \
  || fail 'RediWM migration did not enable the desktop'
grep -Fqx 'locale = "pt_BR.UTF-8"' "$migration_tmp/config.toml" \
  || fail 'RediWM migration lost the saved locale'
grep -Fq 'start_button_icon = "/usr/share/dinx/branding/dinx-ray-mark.svg"' "$migration_tmp/config.toml" \
  || fail 'RediWM migration did not restore the DINX menu icon'
grep -Fq 'DINX_FIRST_RUN_COMMAND' "$glue" || fail 'first-run glue does not allow overriding the wizard command'
grep -Fq 'dinx-sync-session-theme' "$glue" || fail 'first-run glue does not run the theme synchronizer'
if ! grep -Fq "GTK_THEME='Orchis-Dark'" "$glue" \
  || ! grep -Fq 'GTK_APPLICATION_PREFER_DARK_THEME=1' "$glue" \
  || ! grep -Fq 'ADW_COLOR_SCHEME_FORCE_DARK=1' "$glue"; then
  fail 'first-run glue does not force the Orchis dark toolkit environment before launching the wizard'
fi
grep -Fq 'dinx-session.env' "$glue" || fail 'first-run glue does not publish the locale to session children'
grep -Fq 'dinx-desktop-first-run' "$supervisor" || fail 'the supervisor does not run the first-run glue'
grep -Fq '    - dinx-first-run' "$profile" || fail 'the DINX profile does not install dinx-first-run'

printf 'dinx_first_run_contract package=in-tree gtk4_wizard=true rediwm=true appearance=true installer_preferences=true marker=true taskbar=appearance_json theme_variant=true rediwm_config=true floating_classic=true glue=locale+sync supervisor_hook=true systemd=false\n'
