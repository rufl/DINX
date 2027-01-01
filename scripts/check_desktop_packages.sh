#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
feature_groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
iso_check="$root/scripts/check-iso-content.sh"
mimeapps="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/xdg/mimeapps.list"
bluetooth_helper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-bluetooth-manager"
retired_overrides=(qps.desktop org.aqueous.Phyto.desktop org.aqueous.Dome.desktop pcmanfm.desktop)
local_apps="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications"
calamares_launcher="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/applications/calamares.desktop"
godot_settings="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/godot/editor_settings-4.tres"
godot_launcher="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/godot"
desktop_approval="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-approve-desktop-launcher"
live_policy="$root/distro/iso/iso-profiles/dinx/live-overlay/etc/polkit-1/rules.d/00-dinx-live-passwordless.rules"
haruna_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/haruna"
haruna_scheme="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/color-schemes/DINXDark.colors"

fail() {
  printf 'desktop_packages_contract: FAIL: %s\n' "$1" >&2
  exit 1
}
if grep -Fqx '    - godot' "$profile"; then
  [[ -r "$godot_settings" ]] || fail 'Godot editor settings are missing'
  grep -Fq 'interface/editor/display_scale = 2' "$godot_settings" \
    || fail 'Godot editor display scale is not fixed at 100%'
  grep -Fq 'interface/editor/custom_display_scale = 1.0' "$godot_settings" \
    || fail 'Godot editor custom display scale is not 100%'
  [[ -x "$godot_launcher" ]] || fail 'Godot launcher wrapper is missing or not executable'
  grep -Fq -- '--display-driver wayland' "$godot_launcher" \
    || fail 'Godot launcher does not select the decorated Wayland path'
fi
[[ -x "$bluetooth_helper" ]] || fail 'DINX Bluetooth launcher is missing or not executable'
sh -n "$bluetooth_helper" || fail 'DINX Bluetooth launcher has invalid shell syntax'
hoptodesk_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/hoptodesk"
hoptodesk_recipe="$root/distro/packages/hoptodesk/PKGBUILD"
hoptodesk_theme="$root/distro/packages/hoptodesk/dinx-theme-default"
[[ -x "$hoptodesk_wrapper" ]] || fail 'HopToDesk launcher is missing or not executable'
sh -n "$hoptodesk_wrapper" || fail 'HopToDesk launcher has invalid shell syntax'
[[ -x "$hoptodesk_theme" ]] || fail 'HopToDesk native theme helper is missing or not executable'
python3 - "$hoptodesk_theme" <<'PY' || fail 'HopToDesk theme helper has invalid Python syntax'
import ast
import pathlib
import sys
ast.parse(pathlib.Path(sys.argv[1]).read_text())
PY
grep -Fq 'HopToDesk_local.toml' "$hoptodesk_theme" \
  || fail 'HopToDesk theme helper does not target the native local settings'
grep -Fq 'if "theme" in settings.get("options", {})' "$hoptodesk_theme" \
  || fail 'HopToDesk theme helper does not preserve an existing user preference'
grep -Fq '/usr/lib/hoptodesk/dinx-theme-default' "$hoptodesk_wrapper" \
  || fail 'HopToDesk launcher does not initialize its native theme'
grep -Fq 'exec /usr/bin/hoptodesk "$@"' "$hoptodesk_wrapper" \
  || fail 'HopToDesk launcher does not preserve arguments to the packaged binary'
grep -Fq 'install -Dm755 "$srcdir/dinx-theme-default"' "$hoptodesk_recipe" \
  || fail 'HopToDesk package does not install its native theme helper'
grep -Fq 'Exec=/usr/local/bin/hoptodesk %u' "$hoptodesk_recipe" \
  || fail 'HopToDesk desktop entry does not resolve through the native-theme launcher'
theme_test_dir=$(mktemp -d)
trap 'rm -rf "$theme_test_dir"' EXIT
XDG_CONFIG_HOME="$theme_test_dir/new" "$hoptodesk_theme" \
  || fail 'HopToDesk could not initialize a fresh dark theme'
mkdir -p "$theme_test_dir/existing/hoptodesk" "$theme_test_dir/light/hoptodesk"
printf '[options]\nlang = "es"\n' >"$theme_test_dir/existing/hoptodesk/HopToDesk_local.toml"
printf '[options]\ntheme = "light"\nlang = "es"\n' >"$theme_test_dir/light/hoptodesk/HopToDesk_local.toml"
XDG_CONFIG_HOME="$theme_test_dir/existing" "$hoptodesk_theme" \
  || fail 'HopToDesk could not default an existing user without a theme preference'
XDG_CONFIG_HOME="$theme_test_dir/light" "$hoptodesk_theme" \
  || fail 'HopToDesk could not preserve an existing light theme'
python3 - "$theme_test_dir" <<'PY' || fail 'HopToDesk native theme defaults or existing user preferences are incorrect'
import pathlib
import sys
import tomllib

root = pathlib.Path(sys.argv[1])
for user, expected_theme in (("new", "dark"), ("existing", "dark"), ("light", "light")):
    with (root / user / "hoptodesk" / "HopToDesk_local.toml").open("rb") as config:
        options = tomllib.load(config)["options"]
    assert options["theme"] == expected_theme, user
    if user != "new":
        assert options["lang"] == "es", user
PY
rm -rf "$theme_test_dir"
trap - EXIT

for package in firewalld firewall-config fwupd gparted flatpak amberol atlas-pm atrium cine open-audio-editor greycard ibis-office formportal pragtical craft-launcher splay faderframe hoptodesk fastfetch pig kdenlive localsend-gtk sessions video-trimmer vengi-voxedit 7zip-gui paint-software pixelorama patchy pori tinycorder udisks2 udisks2-btrfs librewolf morewaita-icon-theme; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
done
for excluded_package in audacity tauridium localsend glass tenacity waveedit obs-studio tailremote ducksdrive rclone trayscale tailscale pi nodejs; do
  if grep -Fqx "    - $excluded_package" "$profile"; then
    fail "retired ISO application remains in the rootfs roster: $excluded_package"
  fi
done
for excluded_build in waveedit obs-studio; do
  if grep -Fq "build_package $excluded_build" "$root/scripts/build-iso-container.sh"; then
    fail "ISO builder still builds $excluded_build"
  fi
done
grep -Fq 'build_package tinycorder' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not build Tinycorder'
awk '
  /pacman_sync_install qt6-tools/ { linguist = NR }
  /build_package open-audio-editor/ { editor = NR; exit }
  END { if (!linguist || !editor || linguist >= editor) exit 1 }
' "$root/scripts/build-iso-container.sh" \
  || fail 'Qt LinguistTools are not installed before Open Audio Editor is built'
for package in hoptodesk formportal pragtical craft-launcher splay faderframe pig; do
  grep -Fq "build_package $package" "$root/scripts/build-iso-container.sh" \
    || fail "ISO builder does not build $package"
done
faderframe_source="$root/distro/packages/faderframe/source.env"
faderframe_recipe="$root/distro/packages/faderframe/PKGBUILD"
source "$faderframe_source"
[[ "$FADERFRAME_VERSION" == 0.47.0 ]] || fail 'FaderFrame version pin changed unexpectedly'
[[ "$FADERFRAME_SOURCE_URL" == "https://github.com/BurningTreeC/faderframe/releases/download/v${FADERFRAME_VERSION}/faderframe-${FADERFRAME_VERSION}-linux-x86_64.tar.xz" ]] \
  || fail 'FaderFrame source is not the pinned upstream Linux tarball'
[[ "$FADERFRAME_SOURCE_SHA256" == c67c0bcbebac3f16441b9e7575c0b2d5765d0c319bdd0a43348f40a1a334b8a7 ]] \
  || fail 'FaderFrame release checksum changed unexpectedly'
grep -Fq 'sha256sums=(' "$faderframe_recipe" \
  || fail 'FaderFrame package does not verify its source checksums'
grep -Fq '"${FADERFRAME_SOURCE_SHA256}"' "$faderframe_recipe" \
  || fail 'FaderFrame package does not verify its release archive checksum'
grep -Fq '"${FADERFRAME_UPSTREAM_SOURCE_SHA256}"' "$faderframe_recipe" \
  || fail 'FaderFrame package does not verify its source archive checksum'
grep -Fq "options=('!strip' '!debug' '!lto')" "$faderframe_recipe" \
  || fail 'FaderFrame package must disable makepkg GCC LTO for its native shim archives'
grep -Fq 'cargo build --package faderframe-app --bin faderframe --release --locked' "$faderframe_recipe" \
  || fail 'FaderFrame package does not compile its localized source binary'
grep -Fq 'extra_env[1]="CARGO_TARGET_DIR=$cargo_target_cache/$package_name/${recipe_sha256%% *}"' \
  "$root/scripts/build-iso-container.sh" \
  || fail 'Cargo cache does not invalidate when native build options change'
grep -Fq 'dinitui|dinxpanel|dinx-dock|dinx-first-run|faderframe)' \
  "$root/scripts/build-iso-container.sh" \
  || fail 'makepkg --clean would delete FaderFrame tracked localization templates'
grep -Fq '${CARGO_TARGET_DIR:-$srcdir/faderframe-${pkgver}/target}/release/faderframe' "$faderframe_recipe" \
  || fail 'FaderFrame package does not install its Cargo target output'
grep -Fq 'cp -a "$tree/lib/." "$app/lib/"' "$faderframe_recipe" \
  || fail 'FaderFrame package omits the private GTK/GStreamer runtime'
grep -Fq '"$tree/share/icons/hicolor/scalable/apps/$desktop_id.svg"' "$faderframe_recipe" \
  || fail 'FaderFrame package omits its desktop icon'
grep -Fq '. /usr/local/libexec/dinx-app-env' "$faderframe_recipe" \
  || fail 'FaderFrame launcher does not apply the first-run locale'
grep -Fq 'exec /usr/lib/faderframe/faderframe "$@"' "$faderframe_recipe" \
  || fail 'FaderFrame launcher does not preserve arguments to the packaged runtime'
for locale in pt_BR pt_PT es; do
  grep -Fq "Name[$locale]=FaderFrame" "$faderframe_recipe" \
    || fail "FaderFrame desktop metadata is missing $locale"
  grep -Fq "GenericName[$locale]=" "$faderframe_recipe" \
    || fail "FaderFrame desktop description is missing $locale"
  grep -Fq "Comment[$locale]=" "$faderframe_recipe" \
    || fail "FaderFrame desktop comment is missing $locale"
done
if grep -Fq 'share/icons/Adwaita/.' "$faderframe_recipe"; then
  fail 'FaderFrame package duplicates the system Adwaita icon theme'
fi

localsend_recipe="$root/distro/packages/localsend-gtk/PKGBUILD"
localsend_wrapper="$root/distro/packages/localsend-gtk/localsend-gtk-wrapper"
grep -Fq 'python3 "$srcdir/generate_catalogs.py" "$PWD"' "$localsend_recipe" \
  || fail 'LocalSend package does not generate its embedded locale catalogs'
grep -Fq 'include_str!("../assets/i18n/pt-BR.json")' "$root/distro/packages/localsend-gtk/generate_catalogs.py" \
  || fail 'LocalSend package does not add Brazilian Portuguese catalogs'
[[ -x "$localsend_wrapper" ]] || fail 'LocalSend locale launcher is missing or not executable'
sh -n "$localsend_wrapper" || fail 'LocalSend locale launcher has invalid shell syntax'
grep -Fq '. /usr/local/libexec/dinx-app-env' "$localsend_wrapper" \
  || fail 'LocalSend launcher does not apply the first-run locale'
grep -Fq 'exec /usr/lib/localsend-gtk/localsend-gtk "$@"' "$localsend_wrapper" \
  || fail 'LocalSend launcher does not preserve arguments'
open_audio_recipe="$root/distro/packages/open-audio-editor/PKGBUILD"
grep -Fq 'python "$srcdir/check_translations.py"' "$open_audio_recipe" \
  || fail 'Open Audio Editor does not validate locale catalogs before compiling'
grep -Fq 'qt_add_translations(OpenAudioEditor' "$root/distro/packages/open-audio-editor/localization.patch" \
  || fail 'Open Audio Editor does not embed translated UI catalogs'
grep -Fq 'AppTranslation::install(app, translator, languages)' "$root/distro/packages/open-audio-editor/localization.patch" \
  || fail 'Open Audio Editor does not select and install the translated UI catalog'
for locale in pt_BR pt_PT es; do
  grep -Fq "Name[$locale]=" "$root/distro/packages/localsend-gtk/localsend-gtk.desktop" \
    || fail "LocalSend desktop entry is missing $locale"
  grep -Fq "Name[$locale]=" "$open_audio_recipe" \
    || fail "Open Audio Editor desktop entry is missing $locale"
done

splay_source="$root/distro/packages/splay/source.env"
splay_recipe="$root/distro/packages/splay/PKGBUILD"
source "$splay_source"
[[ "$SPLAY_VERSION" == 0.2.0 ]] || fail 'Splay version pin changed unexpectedly'
[[ "$SPLAY_SOURCE_URL" == "https://github.com/splay-sh/splay/releases/download/v${SPLAY_VERSION}/splay-x86_64-unknown-linux-gnu.tar.xz" ]] \
  || fail 'Splay binaries are not pinned to the upstream Linux archive'
[[ "$SPLAY_SOURCE_SHA256" == 9f4ae210695a25f350e73feec0c8b94194d7cb7576a8c67cdc20ed3064867a71 ]] \
  || fail 'Splay binary checksum changed unexpectedly'
[[ "$SPLAY_DESKTOP_SOURCE_SHA256" == 13a290d968c90119f71d59fae89e3fb25cdab3a553810a75372ed4859e403866 ]] \
  || fail 'Splay desktop source checksum changed unexpectedly'
grep -Fq 'install -Dm755 "$release/splayctl" "$pkgdir/usr/bin/splayctl"' "$splay_recipe" \
  || fail 'Splay package omits its workspace CLI'
grep -Fq 'install -Dm644 "$assets/linux/$desktop.desktop"' "$splay_recipe" \
  || fail 'Splay package omits its desktop launcher'

for package in inkscape krita; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
done
for package in pori 7zip-gui librewolf notepad-studio paint-software; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
done
pori_recipe="$root/distro/packages/pori/PKGBUILD"
grep -Fq "'pori-i18n.patch'" "$pori_recipe" || fail 'Pori does not apply its translation patch'
for locale in pt_BR pt_PT es; do
  grep -Fq "Name[$locale]=" "$pori_recipe" || fail "Pori desktop entry is missing $locale"
done
pori_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/pori"
grep -Fq 'pt-BR) export LANGUAGE=pt_BR' "$pori_wrapper" \
  || fail 'Pori wrapper does not map pt-BR to its translation catalog'
grep -Fq "'pori-dark.patch'" "$pori_recipe" \
  || fail 'Pori package does not apply its GTK4 dark-default patch'
[[ ! -e "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/com.pori.app.desktop" ]] \
  || fail 'Pori overlay desktop entry shadows the packaged launcher'
krita_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/krita"
grep -Fq 'pt-BR) dinx_krita_languages=pt_BR:pt:en' "$krita_wrapper" \
  || fail 'Krita wrapper does not map pt-BR to its translation catalog'
grep -Fq 'kwriteconfig6 --file "$dinx_krita_override" --group Language --key krita "$dinx_krita_languages"' "$krita_wrapper" \
  || fail 'Krita wrapper does not set Krita’s per-application language override'
grep -Fq 'export KDE_COLOR_SCHEME=DINXDark' "$krita_wrapper" \
  || fail 'Krita wrapper does not force the DINX dark KDE scheme'
paint_recipe="$root/distro/packages/paint-software/PKGBUILD"
for locale_file in es.json pt-PT.json; do
  [[ -s "$root/distro/packages/paint-software/$locale_file" ]] \
    || fail "Paint.software catalog is missing: $locale_file"
  grep -Fq "$locale_file" "$paint_recipe" || fail "Paint.software does not install: $locale_file"
done
grep -Fq "'translation-locales.patch'" "$paint_recipe" \
  || fail 'Paint.software does not add the requested locale resources'
for wrapper in atlas-pm pori 7zipl notepad-studio librewolf cine sessions por-ai pi amberol video-trimmer calamares paru tailremote ibis-office; do
  wrapper_path="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/$wrapper"
  [[ -x "$wrapper_path" ]] || fail "missing locale wrapper: $wrapper"
  grep -Fq 'dinx-app-env' "$wrapper_path" || fail "locale wrapper does not load dinx-app-env: $wrapper"
done
atlas_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/atlas-pm"
grep -Fq 'pt-BR)' "$atlas_wrapper" \
  || fail 'Atlas wrapper does not branch on the first-run language'
grep -Fq 'export DINX_FIRST_RUN_LANGUAGE=pt-BR' "$atlas_wrapper" \
  || fail 'Atlas wrapper does not preserve the pt-BR first-run language'
grep -Fq 'export LANGUAGE=pt_BR:pt:en' "$atlas_wrapper" \
  || fail 'Atlas wrapper does not expose the pt-BR catalog fallback'
grep -Fq 'Exec=/usr/local/bin/atlas-pm' "$root/distro/packages/atlas-pm/PKGBUILD" \
  || fail 'Atlas desktop entry does not resolve through the locale wrapper'
grep -Fq 'Exec=/usr/local/bin/pori' "$pori_recipe" \
  || fail 'Pori desktop entry does not resolve through the locale wrapper'
grep -Fq 'Exec=notepad-studio %F' "$root/distro/packages/notepad-studio/PKGBUILD" \
  || fail 'Notepad Studio desktop entry does not resolve through the locale wrapper'
for wrapper in 7zipl cine sessions por-ai pi amberol video-trimmer calamares paru tailremote; do
  wrapper_path="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/$wrapper"
  sh -n "$wrapper_path" || fail "locale wrapper has invalid shell syntax: $wrapper"
  grep -Fq "exec /usr/bin/$wrapper" "$wrapper_path" \
    || fail "locale wrapper does not preserve the packaged executable: $wrapper"
done
sevenzip_gui_desktop="$root/distro/packages/7zip-gui/PKGBUILD"
grep -Fq 'case ${DINX_COLOR_SCHEME:-dark} in' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/7zipl" \
  || fail '7zipl wrapper does not follow the selected color scheme'
grep -Fq 'Exec=/usr/local/bin/7zipl %f' "$sevenzip_gui_desktop" \
  || fail '7zipl desktop entry does not resolve through the DINX locale/theme wrapper'
grep -Fq 'dinx-app-env' "$root/distro/packages/pixelorama/pixelorama" \
  || fail 'Pixelorama launcher does not load the first-run locale environment'
grep -Fq 'pt_PT:pt:pt_BR:en' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-app-env" \
  || fail 'first-run locale fallback does not try generic Portuguese catalogs'
for recipe in atrium ibis-office oxybrush vengi-voxedit; do
  recipe_path="$root/distro/packages/$recipe/PKGBUILD"
  grep -Fq 'Name[pt_BR]' "$recipe_path" || fail "$recipe desktop metadata lacks pt-BR"
  grep -Fq 'Name[pt_PT]' "$recipe_path" || fail "$recipe desktop metadata lacks pt-PT"
  grep -Fq 'Name[es]' "$recipe_path" || fail "$recipe desktop metadata lacks Spanish"
done
locale_pruner="$root/scripts/iso-tools/mksquashfs"
grep -Fq 'trim_shared_translation_locales' "$locale_pruner" \
  || fail 'SquashFS cleanup does not preserve shared application translations'
for locale in 'pt_*' 'es_*'; do
  grep -Fq "$locale" "$locale_pruner" || fail "SquashFS cleanup does not preserve $locale gettext catalogs"
done
if grep -Fq 'usr/share/locale usr/share/omf' "$locale_pruner"; then
  fail 'SquashFS cleanup removes all shared gettext catalogs'
fi
if grep -Eq '^[[:space:]]+- (deetty|qhostty|qterminal|ghostty-vt-runtime|ptyxis|qtfm)([[:space:]]|$)' "$profile"; then
  fail 'profile enables a retired terminal emulator or file manager'
fi
if grep -Eq '^[[:space:]]+- gvfs(-[^[:space:]]+)?([[:space:]]|$)' "$profile" \
  || jq -e '[.groups[] | select(.iso) | .packages[] | select(. == "gvfs" or startswith("gvfs-"))] | length > 0' "$feature_groups" >/dev/null; then
  fail 'GVFS remains selected for the DINX ISO'
fi
for package in octopi pacman-contrib libdecor rediwm flatpak polkit lxqt-policykit vengi-voxedit 7zip 7zip-gui; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
  jq -e --arg package "$package" '.groups.desktop.packages | index($package) != null' "$feature_groups" >/dev/null \
    || fail "desktop feature group is missing $package"
done
grep -Fq 'build_package 7zip' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not build the 7-Zip package'
grep -Fq 'pacman_install_local "$package_repo"/7zip-*.pkg.tar.zst' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not install 7-Zip before compiling the GUI package'
grep -Fq 'build_package 7zip-gui' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not build the 7-Zip GUI package'
grep -Fq 'pacman_install_local "$package_repo"/7zip-*.pkg.tar.zst' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not install 7z.so before compiling 7zipl'
sevenzip_recipe="$root/distro/packages/7zip/PKGBUILD"
grep -Fq 'Format7zF' "$sevenzip_recipe" \
  || fail '7-Zip package does not build the shared 7-Zip format library'
grep -Fq 'usr/lib/7zip/7z.so' "$sevenzip_recipe" \
  || fail '7-Zip package does not install the shared 7-Zip format library'
if grep -Fq 'usr/share/applications/7zip.desktop' "$sevenzip_recipe"; then
  fail '7-Zip CLI still installs a start-menu launcher'
fi
grep -Fq 'SEVENZIP_SOURCE_CODE_URL' "$root/distro/packages/7zip/source.env" \
  || fail '7-Zip package source pin is missing the shared library source archive'
sevenzip_gui_recipe="$root/distro/packages/7zip-gui/PKGBUILD"
grep -Fq 'cmake -S "$srcdir/7zipl-${pkgver}"' "$sevenzip_gui_recipe" \
  || fail '7-Zip GUI package does not build the translated upstream source'
grep -Fq "'dinx-7zipl-i18n.patch'" "$sevenzip_gui_recipe" \
  || fail '7-Zip GUI package does not apply the DINX translation patch'
grep -Fq 'DINX_FIRST_RUN_LANGUAGE' "$root/distro/packages/7zip-gui/dinx-7zipl-i18n.patch" \
  || fail '7-Zip GUI translation patch does not honor the first-run language'
grep -Fq 'const Table pt' "$root/distro/packages/7zip-gui/dinx-7zipl-i18n.patch" \
  || fail '7-Zip GUI translation patch lacks Portuguese translations'
grep -Fq 'const Table es' "$root/distro/packages/7zip-gui/dinx-7zipl-i18n.patch" \
  || fail '7-Zip GUI translation patch lacks Spanish translations'
grep -Fq 'org.sevenzipl.SevenZipL.desktop' "$sevenzip_gui_recipe" \
  || fail '7-Zip GUI package does not install its desktop entry'
if grep -Fqx '    - flameshot' "$profile" \
  || jq -e '.groups | any(.[]; .iso and (.packages | index("flameshot") != null))' "$feature_groups" >/dev/null \
  || grep -Fq 'build_package flameshot' "$root/scripts/build-iso-container.sh"; then
  fail 'Flameshot remains enabled in the ISO roster or builder'
fi
grep -Fq 'build_package ibis-office' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not build the DINX Ibis Office package'
for archive_mime in application/zip application/x-7z-compressed application/vnd.rar application/x-rar application/x-tar application/gzip application/x-gzip application/x-bzip2 application/x-xz application/zstd; do
  grep -Fqx "$archive_mime=org.sevenzipl.SevenZipL.desktop;" "$mimeapps" \
    || fail "7-Zip GUI is not the default archive handler for $archive_mime"
done
ibis_recipe="$root/distro/packages/ibis-office/PKGBUILD"
grep -Fq 'unsquashfs -no-progress' "$ibis_recipe" \
  || fail 'Ibis Office recipe still depends on the broken AppImage runtime'
grep -Fq 'exec /opt/ibis-office/usr/bin/ibisOffice' "$ibis_recipe" \
  || fail 'Ibis Office launcher does not execute the extracted application'
ibis_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/ibis-office"
grep -Fq 'export LANGUAGE=' "$ibis_wrapper" \
  || fail 'Ibis Office wrapper does not pass the selected language through gettext'
if grep -Fq -- '--lang=' "$ibis_wrapper"; then
  fail 'Ibis Office wrapper passes an unsupported --lang option'
fi
grep -Fqx 'exec /usr/bin/ibis-office --no-font-prompt "$@"' "$ibis_wrapper" \
  || fail 'Ibis Office still fetches the font setup list at startup'
atlas_recipe="$root/distro/packages/atlas-pm/PKGBUILD"
atlas_patch="$root/distro/packages/atlas-pm/dinx-pkexec.patch"
atlas_locale_patch="$root/distro/packages/atlas-pm/dinx-locale.patch"
[[ -r "$atlas_patch" ]] || fail 'Atlas DINX PolicyKit patch is missing'
[[ -r "$atlas_locale_patch" ]] || fail 'Atlas DINX locale patch is missing'
grep -Fq "'dinx-pkexec.patch'" "$atlas_recipe" \
  || fail 'Atlas package does not apply the DINX PolicyKit patch'
for component in view appimage arch flatpak snap web debian; do
  [[ -s "$root/distro/packages/atlas-pm/locales/$component/es" ]] \
    || fail "Atlas Spanish catalog is missing: $component"
  grep -Fq 'locales/$component/es' "$atlas_recipe" \
    || fail "Atlas does not install Spanish catalog: $component"
done
grep -Fq "USE_PKEXEC = shutil.which('sudo') is None and shutil.which('pkexec') is not None" "$atlas_patch" \
  || fail 'Atlas does not detect DINX PolicyKit elevation'
grep -Fq "final_cmd.append('pkexec')" "$atlas_patch" \
  || fail 'Atlas privileged commands still require sudo'
grep -Fq "if USE_PKEXEC:" "$atlas_patch" \
  || fail 'Atlas does not bypass the sudo password prompt for PolicyKit'
grep -Fq "if key == 'ID' and value in {'arch', 'artix'}:" "$atlas_patch" \
  || fail 'Atlas does not recognize Artix as an Arch-compatible distribution'
grep -Fq "if key == 'ID_LIKE' and 'arch' in value.split():" "$atlas_patch" \
  || fail 'Atlas does not parse ID_LIKE Arch values robustly'
grep -Fqx '  git' "$atlas_recipe" \
  || fail 'Atlas treats its required AUR git backend as optional'
grep -Fqx '  polkit' "$atlas_recipe" \
  || fail 'Atlas does not declare its DINX PolicyKit runtime dependency'
grep -Fqx '  libayatana-appindicator' "$atlas_recipe" \
  || fail 'Atlas does not install its Ayatana tray backend'
grep -Fqx '  python-cairo' "$atlas_recipe" \
  || fail 'Atlas cannot render its update-count tray badge'
for python_app in atlas-pm cine; do
  grep -Fqx "    - $python_app" "$profile" || fail "profile is missing Python application $python_app"
  jq -e --arg package "$python_app" '.groups.desktop.packages | index($package) != null' "$feature_groups" >/dev/null \
    || fail "desktop feature group is missing Python application $python_app"
done
for dependency in python-gobject python-mpv python-pillow; do
  grep -Fqx "  $dependency" "$root/distro/packages/cine/PKGBUILD" \
    || fail "Cine is missing its Python runtime dependency: $dependency"
done
for dependency in python python-jsonschema python-toml python-pyyaml; do
  grep -Fqx "  $dependency" "$root/distro/packages/calamares/PKGBUILD" \
    || fail "Calamares is missing its Python runtime dependency: $dependency"
done
grep -Fq '#!/usr/bin/env python3' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/dinx-import-theme" \
  || fail 'DINX theme importer does not declare its Python runtime'
grep -Fq '#!/usr/bin/python3' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-approve-desktop-launcher" \
  || fail 'desktop launcher approval helper does not declare its Python runtime'
for rediwm_app in rediwm-files rediwm-video rediwm-terminal rediwm-calculator; do
  if grep -Fqx "    - $rediwm_app" "$profile" \
    || jq -e --arg package "$rediwm_app" '.groups.desktop.packages | index($package) != null' "$feature_groups" >/dev/null; then
    fail "$rediwm_app must not be selected as a separate roster package"
  fi
done
for package in wizp wizp-lite wizp-lean; do
  if grep -Fqx "    - $package" "$profile" \
    || jq -e --arg package "$package" '.groups.desktop.packages | index($package) != null' "$feature_groups" >/dev/null; then
    fail "$package remains selected by the ISO desktop feature group"
  fi
done
flatpak_roster="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/dinx/flatpak-apps.json"
[[ -r "$flatpak_roster" ]] || fail 'Flatpak app roster is missing'
jq -e '.schema == "dinx-flatpak-apps/v1" and (.apps | length == 0)' "$flatpak_roster" >/dev/null \
  || fail 'Flatpak roster still contains preinstalled applications'
for package in elementary-calculator qalculate-qt galculator; do
  if grep -Fqx "    - $package" "$profile" \
    || grep -Fq "\"$package\"" "$feature_groups"; then
    fail "$package remains selected by the ISO desktop roster"
  fi
done
for package in qogir-icon-theme breeze-icons breeze breeze-cursors qqc2-breeze-style plasma-integration plasma-workspace xdg-desktop-portal-kde zathura zathura-pdf-mupdf libmupdf; do
  if grep -Fqx "    - $package" "$profile"; then
    fail "$package remains explicitly selected in the DINX profile"
  fi
  if grep -Fq "\"$package\"" "$feature_groups"; then
    fail "$package remains in an ISO feature group"
  fi
done
for retired in vlc vlc-cli wordcraft gridcraft deckcraft pdfcraft onlyoffice zrythm impasto floorp topgrade \
  qps sane blockbench transit phyto dome seafoam-settings morghulis pcmanfm faro top-player nemo ashyterm python-asyncssh; do
  # glances stays in scripts/iso-builder/packages.txt for the builder-only Deetty P2
  # qualification; it must not be selected for the ISO itself.
  if grep -Fqx "    - $retired" "$profile" || grep -Fq "\"$retired\"" "$feature_groups"; then
    fail "$retired remains explicitly selected for the DINX ISO"
  fi
done
for retired_override in "${retired_overrides[@]}"; do
  if [[ -e "$local_apps/$retired_override" ]]; then
    fail "retired $retired_override desktop override remains in the ISO overlay"
  fi
done
for retired_recipe in blockbench transit phyto dome seafoam-settings; do
  if [[ -e "$root/distro/packages/$retired_recipe/PKGBUILD" ]]; then
    fail "retired $retired_recipe package recipe remains in the tree"
  fi
done
[[ ! -e "$local_apps/vlc.desktop" ]] || fail 'retired VLC desktop override remains in the ISO overlay'
haruna_recipe="$root/distro/packages/haruna/PKGBUILD"
haruna_source="$root/distro/packages/haruna/source.env"
source "$haruna_source"
[[ "$HARUNA_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid Haruna version: $HARUNA_VERSION"
[[ "$HARUNA_SOURCE_URL" == "https://download.kde.org/stable/haruna/${HARUNA_VERSION}/haruna-${HARUNA_VERSION}.tar.xz" ]] \
  || fail 'Haruna source URL does not match its stable release pin'
[[ "$HARUNA_SOURCE_SHA256" =~ ^[0-9a-f]{64}$ ]] || fail 'Haruna source checksum is invalid'
[[ -x "$haruna_wrapper" ]] || fail 'Haruna dark-theme launcher is missing or not executable'
sh -n "$haruna_wrapper" || fail 'Haruna dark-theme launcher has invalid shell syntax'
grep -Fq "scheme='DINX Dark'" "$haruna_wrapper" || fail 'Haruna launcher does not default to the DINX dark color scheme'
grep -Fq -- '--key ColorScheme "$scheme"' "$haruna_wrapper" || fail 'Haruna launcher does not force its application color scheme'
grep -Fq 'exec /usr/bin/haruna "$@"' "$haruna_wrapper" || fail 'Haruna launcher does not preserve launch arguments'
[[ -r "$haruna_scheme" ]] || fail 'DINX KDE color scheme is missing'
grep -Fqx 'Name=DINX Dark' "$haruna_scheme" || fail 'DINX KDE color scheme has an incorrect name'
grep -Fqx 'BackgroundNormal=11,13,18' "$haruna_scheme" || fail 'DINX KDE color scheme does not use the dark DINX surface'
grep -Fq 'pkgver="$HARUNA_VERSION"' "$haruna_recipe" || fail 'Haruna package version is not wired to source.env'
grep -Fq '${HARUNA_SOURCE_URL}' "$haruna_recipe" || fail 'Haruna source URL is not wired to source.env'
grep -Fq '"$HARUNA_SOURCE_SHA256"' "$haruna_recipe" || fail 'Haruna checksum is not wired to source.env'

# Wrapped apps force the first-run language (via dinx-app-env) and the
# chosen DINX toolkit appearance. Absolute-Exec package desktops need a
# /usr/local/share override pointing at the wrapper; bare-Exec ones
# resolve the wrapper through the session PATH (/usr/local/bin first).
app_env_helper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-app-env"
[[ -x "$app_env_helper" ]] || fail 'shared DINX app environment helper is missing or not executable'
sh -n "$app_env_helper" || fail 'shared DINX app environment helper has invalid shell syntax'
grep -Fq 'export QT_QPA_PLATFORMTHEME=qt6ct' "$app_env_helper" \
  || fail 'app environment helper does not force qt6ct'
grep -Fq 'adw-gtk3-dark' "$app_env_helper" \
  || fail 'app environment helper does not default GTK_THEME to the stock dark theme'
grep -Fq 'GTK_THEME=${GTK_THEME:-' "$app_env_helper" \
  || fail 'app environment helper overrides an explicit GTK_THEME'
grep -Fq 'DINX_APP_LOCALE' "$app_env_helper" \
  || fail 'app environment helper does not export the resolved DINX locale'
grep -Fq "tr '-' '_'" "$app_env_helper" \
  || fail 'app environment helper does not convert the BCP47 wizard language to a gettext LANGUAGE'
if grep -Fq 'export LANGUAGE=$dinx_app_env_language' "$app_env_helper"; then
  fail 'app environment helper exports the BCP47 language as LANGUAGE (pt-BR matches no gettext/KF catalog)'
fi
for wrapped_app in krita kdenlive inkscape beemodel Arandu vengi-voxedit altered-audio-editor oxybrush atrium; do
  wrapped_launcher="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/$wrapped_app"
  [[ -x "$wrapped_launcher" ]] || fail "wrapped app launcher is missing or not executable: $wrapped_app"
  sh -n "$wrapped_launcher" || fail "wrapped app launcher has invalid shell syntax: $wrapped_app"
  grep -Fqx '. /usr/local/libexec/dinx-app-env' "$wrapped_launcher" \
    || fail "wrapped app launcher does not source the DINX app environment: $wrapped_app"
  grep -Fq "exec /usr/bin/$wrapped_app \"\$@\"" "$wrapped_launcher" \
    || fail "wrapped app launcher does not exec the packaged binary: $wrapped_app"
done
# Well-formed XML alone is insufficient: Inkscape refuses a namespaced SVG
# root and disables saving. Match its preferences root and theme-group format.
python - "$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/inkscape/preferences.xml" <<'PY'
import sys
import xml.etree.ElementTree as ET

preferences = ET.parse(sys.argv[1]).getroot()
assert preferences.tag == "inkscape", "invalid Inkscape preferences root"
assert preferences.get("version") == "1", "invalid Inkscape preferences version"
theme = preferences.find("group[@id='theme']")
assert theme is not None and theme.get("preferDarkTheme") == "1", "Inkscape dark preference is missing"
boot = preferences.find("group[@id='options']/group[@id='boot']")
assert boot is not None, "Inkscape startup preferences are missing"
assert boot.get("mode") == "0", "older Inkscape still opens the welcome dialog"
assert boot.get("showsplash") == "0", "Inkscape still opens the startup splash"
assert boot.get("showwelcome") == "0", "Inkscape still opens the welcome dialog"
PY
grep -Fq 'export BEEMODEL_THEME="${BEEMODEL_THEME:-dark}"' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/beemodel" \
  || fail 'BeeModel wrapper does not default to dark while preserving user choice'
beemodel_recipe="$root/distro/packages/beemodel/PKGBUILD"
grep -Fq "'dinx-noto-latin'" "$beemodel_recipe" \
  || fail 'BeeModel package lacks the scalable Noto font provider'
beemodel_icon="$root/distro/packages/beemodel/beemodel.svg"
[[ -r "$beemodel_icon" ]] || fail 'BeeModel icon asset is missing'
grep -Fq "install -Dm644 \"\$startdir/beemodel.svg\"" "$beemodel_recipe" \
  || fail 'BeeModel package does not install its application icon'
grep -Fq 'Icon=beemodel' "$beemodel_recipe" \
  || fail 'BeeModel package desktop does not select its application icon'
grep -Fq 'Icon=beemodel' "$local_apps/beemodel.desktop" \
  || fail 'BeeModel DINX desktop override does not select its application icon'
grep -Fq 'hicolor-icon-theme' "$beemodel_recipe" \
  || fail 'BeeModel package does not depend on the icon theme lookup base'
grep -Fq -- '-set ui_style 1' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/vengi-voxedit" \
  || fail 'VoxEdit wrapper does not force the dark UI style'
[[ ! -e "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/obs" ]] \
  || fail 'retired OBS launcher remains in the ISO overlay'
dinx_lock_helper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-lock"
[[ -x "$dinx_lock_helper" ]] || fail 'DINX lock helper is missing or not executable'
sh -n "$dinx_lock_helper" || fail 'DINX lock helper has invalid shell syntax'
grep -Fq 'action open-power-menu' "$dinx_lock_helper" \
  || fail 'DINX lock helper does not open the RediWM power menu'
grep -Fq 'key-press --key Return' "$dinx_lock_helper" \
  || fail 'DINX lock helper does not activate the Lock tile'
if grep -Fq -- '--key super+l' "$dinx_lock_helper"; then
  fail 'DINX lock helper uses the super+l chord (UnknownKey in RediWM IPC)'
fi
grep -Fq 'automation = true' "$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/rediwm/config.toml" \
  || fail 'skel RediWM config does not enable IPC automation for dinx-lock'
grep -Fq 'DINX ipc automation' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session" \
  || fail 'RediWM session does not seed IPC automation for existing configs'
for kde_app in krita kdenlive; do
  grep -Fq -- '--key ColorScheme DINXDark' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/$kde_app" \
    || fail "KDE wrapper does not seed DINXDark into kdeglobals: $kde_app"
done
krita_desktop_override="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/org.kde.krita.desktop"
[[ -r "$krita_desktop_override" ]] || fail 'Krita desktop override is missing'
grep -Fqx 'Exec=/usr/local/bin/krita %F' "$krita_desktop_override" \
  || fail 'Krita desktop entry does not resolve through the locale wrapper'
grep -Fqx 'TryExec=/usr/local/bin/krita' "$krita_desktop_override" \
  || fail 'Krita desktop entry lacks the locale wrapper TryExec'
for override in beemodel oxybrush; do
  override_file="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/$override.desktop"
  [[ -r "$override_file" ]] || fail "desktop override for wrapped app is missing: $override"
  grep -Fq 'Exec=/usr/local/bin/' "$override_file" \
    || fail "desktop override does not launch the DINX wrapper: $override"
  grep -Fq 'TryExec=/usr/local/bin/' "$override_file" \
    || fail "desktop override lacks wrapper TryExec: $override"
done
if grep -Fqx '    - haruna' "$profile"; then
  grep -Fq 'build_package haruna' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Haruna'
  for mime in video/mp4 video/mpeg video/webm video/x-matroska; do
    grep -Fqx "$mime=org.kde.haruna.desktop;" "$mimeapps" || fail "Haruna is not the default video handler for $mime"
  done
else
  if grep -Fqx '    - mydia' "$profile"; then
  grep -Fq 'build_package mydia' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Mydia'
  for mime in video/mp4 video/mpeg video/webm video/x-matroska; do
    grep -Fqx "$mime=mydia.desktop;" "$mimeapps" || fail "Mydia is not the default video handler for $mime"
  done
  fi
fi
for dependency in ffmpeg mpvqt qt6-base qt6-declarative; do
  grep -Fqx "  $dependency" "$haruna_recipe" || fail "Haruna dependency is missing: $dependency"
done
grep -Fqx 'makedepends=(extra-cmake-modules)' "$haruna_recipe" || fail 'Haruna extra-cmake-modules build dependency is missing'
grep -Fqx 'extra-cmake-modules' "$root/scripts/iso-builder/packages.txt" || fail "Artix builder omits Haruna's build dependency"
for mime in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
  grep -Fqx "$mime=librewolf.desktop;" "$mimeapps" || fail "LibreWolf is not the default handler for $mime"
done
if grep -Fqx '    - eurooffice' "$profile"; then
  grep -Fqx 'application/pdf=eurooffice.desktop;' "$mimeapps" || fail 'EuroOffice is not the default PDF handler'
fi
grep -Fqx 'inode/directory=rediwm-files.desktop;' "$mimeapps" || fail 'RediWM Files is not the default directory handler'
for shell_defaults in \
  "$root/distro/iso/iso-profiles/dinx/root-overlay/etc/profile.d/dinx.sh" \
  "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session"; do
  grep -Fq 'export TERMINAL="${TERMINAL:-rediwm-terminal}"' "$shell_defaults" \
    || fail "RediTerm is not the terminal default in ${shell_defaults#$root/}"
done
grep -Fq 'set -gx TERMINAL rediwm-terminal' "$root/distro/iso/iso-profiles/dinx/root-overlay/etc/fish/config.fish" \
  || fail 'RediTerm is not the Fish terminal default'
for native_default in 'default_file_manager = "rediwm-files.desktop"' 'default_terminal = "rediwm-terminal.desktop"'; do
  grep -Fq "$native_default" "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-rediwm-session" \
    || fail "RediWM session does not seed $native_default"
done
if grep -Fqx 'inode/directory=pcmanfm.desktop;' "$mimeapps"; then
  fail 'retired GTK PCManFM remains the default directory handler'
fi
if grep -Fq 'org.aqueous.Phyto.desktop' "$mimeapps"; then
  fail 'MIME defaults retain the retired Phyto directory handler'
fi
if grep -Fq 'floorp.desktop\|onlyoffice.desktop' "$mimeapps"; then
  fail 'MIME defaults retain a retired browser or office desktop entry'
fi
if grep -Fq 'vlc.desktop' "$mimeapps"; then
  fail 'MIME defaults retain the retired VLC desktop entry'
fi
if grep -Fqx '    - kolourpaint' "$profile"; then
  fail 'KolourPaint remains in the DINX profile'
fi
if [[ -e "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/org.kde.kolourpaint.desktop" ]]; then
  fail 'retired KolourPaint desktop override remains in the ISO overlay'
fi
for package in patchy; do
  launcher="$root/distro/packages/$package/$package.desktop"
  [[ -r "$launcher" ]] || fail "$package desktop launcher is missing"
  grep -Fqx '[Desktop Entry]' "$launcher" || fail "$package desktop launcher has no entry header"
  case "$package" in
    patchy) expected_name=Patchy; expected_tryexec=patchy ;;
    paintfe) expected_name=PaintFE; expected_tryexec=/usr/bin/paintfe ;;
  esac
  grep -Fqx "Name=$expected_name" "$launcher" || fail "$package desktop launcher name is missing"
  grep -Fqx "Name[pt_BR]=$expected_name" "$launcher" || fail "$package Portuguese desktop launcher name is missing"
  grep -Fqx "TryExec=$expected_tryexec" "$launcher" || fail "$package desktop launcher prerequisite is incorrect"
  if [[ "$package" == paintfe ]]; then
    grep -Eq '^Exec=/usr/bin/paintfe %F$' "$launcher" || fail "$package desktop launcher does not use its absolute wrapper path"
    grep -Eq '^MimeType=[^;]+;' "$launcher" || fail "$package desktop launcher registers no MIME types"
  fi
  grep -Fq '!strip' "$root/distro/packages/$package/PKGBUILD" || fail "$package AppImage package must disable binary stripping"
  if grep -Eq "^(Hidden|NoDisplay)=true$" "$launcher"; then
    fail "$package desktop launcher is hidden"
  fi
  grep -Fq "build_package $package" "$root/scripts/build-iso-container.sh" || fail "ISO builder does not build $package"
done
if grep -Fqx '    - paintfe' "$profile"; then
paintfe_launcher="$root/distro/packages/paintfe/paintfe"
[[ -x "$paintfe_launcher" ]] || fail 'PaintFE launcher is missing or not executable'
sh -n "$paintfe_launcher" || fail 'PaintFE launcher has invalid shell syntax'
grep -Fqx 'exec /opt/paintfe/AppRun "$@"' "$paintfe_launcher" \
  || fail 'PaintFE launcher does not exec the pre-extracted AppRun tree'
grep -Fqx 'export GTK_APPLICATION_PREFER_DARK_THEME=1' "$paintfe_launcher" \
  || fail 'PaintFE launcher does not request the dark GTK theme'

blender_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/blender"
blender_desktop_override="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/applications/blender.desktop"
eurooffice_desktop_override="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/applications/eurooffice.desktop"
eurooffice_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/eurooffice"
for wrapper in "$blender_wrapper" "$eurooffice_wrapper"; do
  [[ -x "$wrapper" ]] || fail "DINX wrapper is missing or not executable: ${wrapper#$root/}"
  sh -n "$wrapper" || fail "DINX wrapper has invalid shell syntax: ${wrapper#$root/}"
done
grep -Fqx 'exec /usr/bin/blender --factory-startup "$@"' "$blender_wrapper" \
  || fail 'Blender wrapper does not bypass a broken user startup.blend'
grep -Fqx 'export GTK_APPLICATION_PREFER_DARK_THEME=1' "$eurooffice_wrapper" \
  || fail 'EuroOffice overlay wrapper does not request the dark GTK theme'
grep -Fqx 'export QT_QPA_PLATFORMTHEME=qt6ct' "$eurooffice_wrapper" \
  || fail 'EuroOffice overlay wrapper does not use qt6ct'
grep -Fqx 'exec /usr/bin/eurooffice --theme=dark "$@"' "$eurooffice_wrapper" \
  || fail 'EuroOffice overlay wrapper does not pass the dark theme to the staged binary'
blender_package="$root/distro/packages/blender/PKGBUILD"
blender_desktop_build="$root/distro/graphics/blender/build.sh"
grep -Fq 'Exec=/usr/local/bin/blender %f' "$blender_package" "$blender_desktop_build" \
  || fail 'Blender package desktop entry does not use the DINX wrapper'
grep -Fq 'TryExec=/usr/local/bin/blender' "$blender_package" "$blender_desktop_build" \
  || fail 'Blender package desktop TryExec does not use the DINX wrapper'
grep -Fqx 'Exec=/usr/local/bin/blender %f' "$blender_desktop_override" \
  || fail 'Blender ISO overlay desktop entry does not use the DINX wrapper'
grep -Fqx 'TryExec=/usr/local/bin/blender' "$blender_desktop_override" \
  || fail 'Blender ISO overlay desktop TryExec does not use the DINX wrapper'
grep -Fqx 'Exec=/usr/local/bin/eurooffice %U' "$eurooffice_desktop_override" \
  || fail 'EuroOffice ISO overlay desktop entry does not use the dark-theme wrapper'
grep -Fqx 'TryExec=/usr/local/bin/eurooffice' "$eurooffice_desktop_override" \
  || fail 'EuroOffice ISO overlay desktop TryExec does not use the dark-theme wrapper'
eurooffice_desktop="$root/distro/office/eurooffice/assets/eurooffice.desktop"
grep -Fqx 'Exec=/usr/local/bin/eurooffice %U' "$eurooffice_desktop" \
  || fail 'EuroOffice desktop entry does not use the dark-theme wrapper'
grep -Fqx 'TryExec=/usr/local/bin/eurooffice' "$eurooffice_desktop" \
  || fail 'EuroOffice desktop TryExec does not use the dark-theme wrapper'

pixelorama_source="$root/distro/packages/pixelorama/source.env"
pixelorama_recipe="$root/distro/packages/pixelorama/PKGBUILD"
pixelorama_launcher="$root/distro/packages/pixelorama/pixelorama"
pixelorama_desktop="$root/distro/packages/pixelorama/pixelorama.desktop"
source "$pixelorama_source"
[[ "$PIXELORAMA_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid Pixelorama version: $PIXELORAMA_VERSION"
[[ "$PIXELORAMA_SOURCE_URL" == "https://github.com/Orama-Interactive/Pixelorama/releases/download/v${PIXELORAMA_VERSION}/Pixelorama-Linux-64bit.tar.gz" ]] \
  || fail 'Pixelorama source URL does not match its pinned release'
for checksum in "$PIXELORAMA_SOURCE_SHA256" "$PIXELORAMA_LICENSE_SHA256" "$PIXELORAMA_ICON_SHA256" "$PIXELORAMA_MIME_SHA256"; do
  [[ "$checksum" =~ ^[0-9a-f]{64}$ ]] || fail 'Pixelorama source checksum is invalid'
done
grep -Fq 'pkgver="$PIXELORAMA_VERSION"' "$pixelorama_recipe" || fail 'Pixelorama package version is not wired to source.env'
for pin in PIXELORAMA_SOURCE_SHA256 PIXELORAMA_LICENSE_SHA256 PIXELORAMA_ICON_SHA256 PIXELORAMA_MIME_SHA256; do
  grep -Fq "\"\$$pin\"" "$pixelorama_recipe" || fail "Pixelorama package does not verify $pin"
done
grep -Fq '!strip' "$pixelorama_recipe" || fail 'Pixelorama release binary must not be stripped'
grep -Fq '${PIXELORAMA_SOURCE_URL}' "$pixelorama_recipe" || fail 'Pixelorama source URL is not wired to source.env'
[[ -x "$pixelorama_launcher" ]] || fail 'Pixelorama launcher is missing or not executable'
bash -n "$pixelorama_launcher" || fail 'Pixelorama launcher has invalid shell syntax'
grep -Fqx 'exec /opt/pixelorama/Pixelorama.x86_64 "$@"' "$pixelorama_launcher" || fail 'Pixelorama launcher does not pass arguments to the packaged binary'
grep -Fqx 'Name=Pixelorama' "$pixelorama_desktop" || fail 'Pixelorama desktop name is missing'
grep -Fqx 'Name[pt_BR]=Pixelorama' "$pixelorama_desktop" || fail 'Pixelorama Portuguese desktop name is missing'
grep -Fqx 'Exec=pixelorama %u' "$pixelorama_desktop" || fail 'Pixelorama desktop command is incorrect'
grep -Fqx 'TryExec=pixelorama' "$pixelorama_desktop" || fail 'Pixelorama desktop prerequisite is incorrect'
if grep -Eq '^(Hidden|NoDisplay)=true$' "$pixelorama_desktop"; then
  fail 'Pixelorama desktop entry is hidden'
fi
grep -Fq 'build_package pixelorama' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Pixelorama'
if grep -Fqx '    - audionaut' "$profile"; then
audionaut_source="$root/distro/packages/audionaut/source.env"
audionaut_recipe="$root/distro/packages/audionaut/PKGBUILD"
audionaut_launcher="$root/distro/packages/audionaut/audionaut"
audionaut_desktop="$root/distro/packages/audionaut/audionaut.desktop"
for recipe_file in "$audionaut_source" "$audionaut_recipe" "$audionaut_launcher" "$audionaut_desktop"; do
  [[ -r "$recipe_file" ]] || fail "Audionaut contract file is missing: ${recipe_file#$root/}"
done
source "$audionaut_source"
[[ "$AUDIONAUT_VERSION" =~ ^[0-9]+([.][0-9]+)+$ ]] || fail "invalid Audionaut version: $AUDIONAUT_VERSION"
[[ "$AUDIONAUT_SOURCE_URL" == "https://github.com/kvoltmer/Audionaut/releases/download/v${AUDIONAUT_VERSION}/Audionaut-${AUDIONAUT_VERSION}-x86_64.AppImage" ]] \
  || fail 'Audionaut source URL does not match its pinned AppImage release'
[[ "$AUDIONAUT_LICENSE_URL" == "https://raw.githubusercontent.com/kvoltmer/Audionaut/v${AUDIONAUT_VERSION}/LICENSE.md" ]] \
  || fail 'Audionaut license URL does not match its pinned release'
for pin in AUDIONAUT_SOURCE_SHA256 AUDIONAUT_LICENSE_SHA256; do
  [[ "${!pin}" =~ ^[0-9a-f]{64}$ ]] || fail "Audionaut $pin is invalid"
  grep -Fq "\"\$$pin\"" "$audionaut_recipe" || fail "Audionaut package does not verify $pin"
done
grep -Fq 'pkgver="$AUDIONAUT_VERSION"' "$audionaut_recipe" || fail 'Audionaut package version is not wired to source.env'
grep -Fq '${AUDIONAUT_SOURCE_URL}' "$audionaut_recipe" || fail 'Audionaut source URL is not wired to source.env'
grep -Fq '!strip' "$audionaut_recipe" || fail 'Audionaut AppImage package must disable binary stripping'
[[ -x "$audionaut_launcher" ]] || fail 'Audionaut launcher is missing or not executable'
sh -n "$audionaut_launcher" || fail 'Audionaut launcher has invalid shell syntax'
grep -Fqx 'exec /opt/audionaut/Audionaut.AppImage --appimage-extract-and-run "$@"' "$audionaut_launcher" \
  || fail 'Audionaut launcher does not run the packaged AppImage in extract-and-run mode'
grep -Fqx 'Name=Audionaut' "$audionaut_desktop" || fail 'Audionaut desktop name is missing'
grep -Fqx 'Name[pt_BR]=Audionaut' "$audionaut_desktop" || fail 'Audionaut Portuguese desktop name is missing'
grep -Fqx 'Exec=audionaut %F' "$audionaut_desktop" || fail 'Audionaut desktop command is incorrect'
grep -Fqx 'TryExec=audionaut' "$audionaut_desktop" || fail 'Audionaut desktop prerequisite is incorrect'
if grep -Eq '^(Hidden|NoDisplay)=true$' "$audionaut_desktop"; then
  fail 'Audionaut desktop entry is hidden'
fi
grep -Fq 'build_package audionaut' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Audionaut'
fi

fi
octopi_dir="$root/distro/packages/octopi"
octopi_recipe="$octopi_dir/PKGBUILD"
octopi_source="$octopi_dir/source.env"
for recipe_file in "$octopi_recipe" "$octopi_source"; do
  [[ -r "$recipe_file" ]] || fail "Octopi contract file is missing: ${recipe_file#$root/}"
done
grep -RqF 'pkexec' "$octopi_dir" \
  || fail 'Octopi package does not elevate through pkexec'
# octopi declares its dependencies as a multi-line depends=(...) array, so match
# the dependency tokens on their own lines rather than on the depends= line.
if grep -Eq '^[[:space:]]*(sudo|qt-sudo)([[:space:]]|$)' "$octopi_recipe"; then
  fail 'Octopi package still depends on sudo, which DINX replaced with pkexec/polkit elevation'
fi
grep -Eq '^[[:space:]]*polkit([[:space:]]|$)' "$octopi_recipe" \
  || fail 'Octopi package does not depend on polkit for pkexec elevation'
grep -Fq 'build_package octopi' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Octopi'

# Blender is generated on the branch and consumed from a verified pin.
blender_dir="$root/distro/packages/blender"
blender_recipe="$blender_dir/PKGBUILD"
blender_source="$blender_dir/source.env"
blender_pin="$root/distro/graphics/blender/blender.pin"
for blender_file in "$blender_recipe" "$blender_source" "$blender_pin" \
  "$root/scripts/lib/stage-blender.sh"; do
  [[ -r "$blender_file" ]] || fail "Blender contract file is missing: ${blender_file#$root/}"
done
grep -Fq 'scripts/lib/stage-blender.sh' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not stage generated Blender packages'
grep -Fq 'pacman_install_local "$package_repo/$blender_package"' "$root/scripts/build-iso-container.sh" \
  || fail 'ISO builder does not install the pinned lean Blender package'
blender_all_deps=$(sed -n '/^depends=(/,/^)/p; /^makedepends=(/,/^)/p' "$blender_recipe")
if grep -Eq '^[[:space:]]*(intel-oneapi|usd|materialx|openvdb|opensubdiv|embree|openimagedenoise)([[:space:]]|$)' <<<"$blender_all_deps"; then
  fail 'Blender package still carries Artix bloat dependencies'
fi
blender_runtime_deps=$(sed -n '/^depends=(/,/^)/p' "$blender_recipe")
for required_dep in libepoxy libxfixes libxkbcommon libxrender libxxf86vm opencolorio openexr shaderc; do
  grep -Eq "^[[:space:]]*$required_dep([[:space:]]|$)" <<<"$blender_runtime_deps" \
    || fail "Blender runtime dependency is missing: $required_dep"
done
if grep -Eq '^[[:space:]]*(openshadinglanguage|clang|clang-libs|llvm)([[:space:]]|$)' <<<"$blender_runtime_deps"; then
  fail 'Blender runtime still pulls the Cycles OSL compiler toolchain'
fi
grep -Eq '^[[:space:]]*-DWITH_CYCLES_OSL=OFF' "$blender_recipe" \
  || fail 'Blender does not disable Cycles Open Shading Language support'
grep -Eq '^[[:space:]]*-DWITH_CYCLES_DEVICE_ONEAPI=OFF' "$blender_recipe" \
  || fail 'Blender does not disable Intel oneAPI (SYCL) device support'
if grep -Eq '^tag=blender(-staging)?/v[0-9]+(\.[0-9]+)+-dinx[1-9][0-9]*$' "$blender_pin"; then
  :
else
  fail 'Blender pin tag is invalid'
fi
grep -Eq '^package=blender-[0-9]+(\.[0-9]+)+-[0-9]+-x86_64\.pkg\.tar\.zst$' "$blender_pin" \
  || fail 'Blender lean package pin is invalid'
if grep -Eq '^tag=blender-staging/' "$blender_pin"; then
  grep -Eq '^mode=lean-only-staging$' "$blender_pin" \
    || fail 'Blender staging pin mode is invalid'
  staging_package=$(awk -F= '$1 == "package" { print $2; exit }' "$blender_pin")
  staging_full_package=$(awk -F= '$1 == "full_package" { print $2; exit }' "$blender_pin")
  [[ "$staging_package" == "$staging_full_package" ]] \
    || fail 'Blender lean-only staging pin must not advertise a supplemental package'
else
  grep -Eq '^full_package=blender-full-[0-9]+(\.[0-9]+)+-[0-9]+-x86_64\.pkg\.tar\.zst$' "$blender_pin" \
    || fail 'Blender full package pin is invalid'
fi
grep -Fq 'packed_tag=$(gh api' "$root/distro/graphics/blender/detect-release.sh" \
  || fail 'Blender detector does not compare published package releases'

grep -Fq '"octopi"' "$root/distro/packages/dinxpanel/src/main.zig" || fail 'DINXPanel does not launch Octopi as the package manager'
grep -Fq '"checkupdates"' "$root/distro/packages/dinxpanel/src/main.zig" || fail 'DINXPanel does not use checkupdates from pacman-contrib'
for artix_only in pcmanfm-qt pacman-contrib quickshell; do
  if [[ -e "$root/distro/packages/$artix_only" ]]; then
    fail "$artix_only must ship from the Artix repository, not a local DINX recipe"
  fi
done
grep -Fq 'DesktopEditors.conf' "$root/distro/office/eurooffice/build.sh" \
  || fail 'EuroOffice launcher does not initialize the DesktopEditors settings file'
grep -Fq 'export GTK_APPLICATION_PREFER_DARK_THEME=1' "$root/distro/office/eurooffice/build.sh" \
  || fail 'EuroOffice launcher does not force the dark GTK theme'
grep -Fq 'export QT_QPA_PLATFORMTHEME=qt6ct' "$root/distro/office/eurooffice/build.sh" \
  || fail 'EuroOffice launcher does not use qt6ct'
grep -Fq 'theme=dark' "$root/distro/office/eurooffice/build.sh" \
  || fail 'EuroOffice launcher does not persist the dark Office theme'
grep -Fq -- '--theme=dark' "$root/distro/office/eurooffice/build.sh" \
  || fail 'EuroOffice launcher does not pass the dark theme to DesktopEditors'
printf 'desktop_packages_contract rediwm=true blender=true octopi=true pacman-contrib=true directory_handler=rediwm-files.desktop terminal=rediwm-terminal retired_appimage=false\n'


