#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
pkgdir="$root/distro/packages/dinx-first-run"
pkgbuild="$pkgdir/PKGBUILD"
frontend="$pkgdir/src/main.zig"
desktop="$pkgdir/resources/dinx-first-run.desktop"
bar_helper="$pkgdir/resources/apply-rediwm-bar"
appearance_helper="$pkgdir/resources/apply-rediwm-appearance"
glue="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-desktop-first-run"
theme_sync="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-sync-session-theme"
rediwm_session="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session"
rediwm_ready="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session-ready"
rediwm_config="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml"
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
fail() {
  printf 'dinx_first_run_contract: %s\n' "$*" >&2
  exit 1
}

for path in "$pkgbuild" "$frontend" "$desktop" "$bar_helper" "$appearance_helper" "$glue" "$theme_sync" "$rediwm_session" "$rediwm_config" "$profile"; do
  [[ -r "$path" ]] || fail "missing input: $path"
done

# Package identity: an in-tree Zig app with the toolkit deps the wizard needs.
grep -Fqx 'pkgname=dinx-first-run' "$pkgbuild" || fail 'PKGBUILD package name is not dinx-first-run'
grep -Eq '^[[:space:]]*source=\(\)[[:space:]]*$' "$pkgbuild" || fail 'first-run must build from its checked-in source tree'
grep -Fq 'depends=(gtk4 libadwaita glib2 jq)' "$pkgbuild" || fail 'first-run runtime dependency contract changed'
grep -Fq 'install -Dm755 "$srcdir/stage/bin/dinx-first-run" "$pkgdir/usr/bin/dinx-first-run"' "$pkgbuild" \
  || fail 'first-run is not installed to /usr/bin/dinx-first-run'
grep -Fq 'install -Dm755 resources/apply-rediwm-bar "$pkgdir/usr/libexec/dinx-first-run/apply-rediwm-bar"' "$pkgbuild" \
  || fail 'RediWM bar helper is not packaged at its wizard invocation path'
sh -n "$bar_helper" || fail 'RediWM bar helper has invalid shell syntax'
grep -Fq 'install -Dm755 resources/apply-rediwm-appearance "$pkgdir/usr/libexec/dinx-first-run/apply-rediwm-appearance"' "$pkgbuild" \
  || fail 'RediWM appearance helper is not packaged at its wizard invocation path'
sh -n "$appearance_helper" || fail 'RediWM appearance helper has invalid shell syntax'
grep -Fq '/usr/libexec/dinx-first-run/apply-rediwm-appearance' "$frontend" \
  || fail 'first-run does not invoke its packaged RediWM appearance helper'
grep -Fq '/usr/libexec/dinx-first-run/apply-rediwm-bar' "$frontend" \
  || fail 'first-run does not invoke its packaged RediWM bar helper'
grep -Fqx 'Exec=dinx-first-run' "$desktop" || fail 'first-run desktop entry launch command is incorrect'
grep -Fqx 'NoDisplay=true' "$desktop" || fail 'first-run must not appear in the application menu'

# The GTK4 wizard persists locale, bar, dock, appearance and installer inputs
# without configuring the retired GTK shell.
grep -Fq 'dinx/appearance.json' "$frontend" || fail 'first-run does not write the shared appearance file'
grep -Fq 'installer-preferences.json' "$frontend" || fail 'first-run does not persist Calamares installer preferences'
grep -Fq 'desktop-first-run-complete' "$frontend" || fail 'first-run has no completion marker'
grep -Fq 'const Bar = enum { top, bottom };' "$frontend" \
  || fail 'first-run does not offer top and bottom RediWM bar placements'
grep -Fq 'bar: Bar = .bottom' "$frontend" || fail 'first-run default bar placement is not bottom'
grep -Fq '"bar":"{s}"' "$frontend" || fail 'first-run does not persist bar placement in appearance.json'
for setting in '"dock":"{s}"' '"dock_auto_hide":{}' '"dock_reserve_space":{}' 'self.makePage("dock"' 'applyDock();'; do
  grep -Fq "$setting" "$frontend" || fail "first-run missing dock setting: $setting"
done
if grep -Eiq 'com\.arkye\.morghulis|navbar-anchor' "$frontend"; then
  fail 'first-run still configures the retired shell'
fi
# Appearance is explicitly selected; theme families and unknown keys survive.
for setting in 'ADW_COLOR_SCHEME_FORCE_DARK' 'ADW_COLOR_SCHEME_FORCE_LIGHT' 'variant: Variant = .dark' 'corners: Corners = .square' 'desktop_mode: DesktopMode = .classic' 'self.makePage("appearance"' 'self.makePage("desktop"' 'applyRediwmAppearance();'; do
  grep -Fq "$setting" "$frontend" || fail "first-run missing appearance setting: $setting"
done
grep -Fq 'fn writeAppearance(' "$frontend" || fail 'first-run does not preserve existing appearance settings'
grep -Fq 'if (!changed) return;' "$frontend" || fail 'first-run rewrites unchanged appearance records'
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
grep -Fq 'c.adw_toolbar_view_set_content(@ptrCast(toolbar), content);' "$frontend" \
  || fail 'first-run split content is not attached below the branded toolbar'
grep -Fq 'c.adw_application_window_set_content(window, toolbar);' "$frontend" \
  || fail 'first-run window bypasses the branded toolbar'
grep -Fq 'app_id = "com.dinx.FirstRun"' "$rediwm_config" \
  || fail 'RediWM does not identify the setup window for centered placement'
grep -Fq 'center = true' "$rediwm_config" \
  || fail 'RediWM does not center the setup window'

# The session glue runs the wizard once, applies locale, then syncs the toolkits,
# and it must never be able to abort the session.
sh -n "$glue" || fail 'first-run glue has invalid shell syntax'
grep -Fq 'DINX_FIRST_RUN_COMMAND' "$glue" || fail 'first-run glue does not allow overriding the wizard command'
grep -Fq 'dinx-sync-session-theme' "$glue" || fail 'first-run glue does not run the theme synchronizer'
if ! grep -Fq 'GTK_APPLICATION_PREFER_DARK_THEME=1' "$glue" \
  || ! grep -Fq 'ADW_COLOR_SCHEME_FORCE_DARK=1' "$glue"; then
  fail 'first-run glue does not launch the wizard with the dark toolkit environment'
fi
if grep -Eq 'wizard_gtk_theme|GTK_THEME=|Orchis|Skeuos|Fluent|Jasper' "$glue"; then
  fail 'first-run glue still selects a preview theme'
fi
grep -Fq 'dinx-session.env' "$glue" || fail 'first-run glue does not publish the locale to session children'
grep -Fq 'LC_MESSAGES' "$glue" || fail 'first-run glue does not publish LC_MESSAGES'
grep -Fq 'dbus-update-activation-environment' "$glue" || fail 'first-run glue does not refresh D-Bus activation locale'
grep -Fq 'dinitctl --user setenv' "$glue" || fail 'first-run glue does not refresh user-service locale'
grep -Fq "tr '-' '_'" "$glue" || fail 'first-run glue does not convert the BCP47 language to a gettext LANGUAGE for session children'
grep -Fq 'pt_PT:pt:pt_BR:en' "$glue" \
  || fail 'first-run glue does not fall back from PT-PT to available Portuguese catalogs'
grep -Fq 'pt_BR:pt:pt_PT:en' "$glue" \
  || fail 'first-run glue does not fall back from PT-BR to available Portuguese catalogs'
grep -Fq 'DINX_FIRST_RUN_LANGUAGE' "$glue" || fail 'first-run glue does not publish the Atlas language'
if grep -Fq 'export LANGUAGE=$language_value' "$glue"; then
  fail 'first-run glue exports the BCP47 language as LANGUAGE (pt-BR matches no gettext/KF catalog)'
fi
grep -Fq 'dinx-rediwm-session-ready' "$rediwm_session" || fail 'the RediWM session does not launch the session-ready helper'
grep -Fq 'dinx-desktop-first-run' "$rediwm_ready" || fail 'the session-ready helper does not run the first-run glue'
grep -Fq '    - dinx-first-run' "$profile" || fail 'the DINX profile does not install dinx-first-run'

printf 'dinx_first_run_contract package=in-tree gtk4_wizard=true appearance=variant+corners+preserve_custom desktop=classic+canvas+tiling installer_preferences=true marker=true rediwm_bar=appearance_json+config_toml helpers=packaged glue=locale+sync session_hook=true systemd=false\n'
