#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
profile="$root/distro/iso/iso-profiles/dinx/profile.yaml"
feature_groups="$root/distro/iso/iso-profiles/dinx/feature-groups.json"
iso_packages=$(jq -er '[.groups[] | select(.iso == true) | .packages[]] | .[]' "$feature_groups")
iso_check="$root/scripts/check-iso-content.sh"
mimeapps="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/xdg/mimeapps.list"
file_roller_override="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/org.gnome.FileRoller.desktop"
file_roller_mime_cache="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications/mimeinfo.cache"
bluetooth_helper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-bluetooth-manager"
local_apps="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/share/applications"
pcmanfm_override="$local_apps/pcmanfm-qt.desktop"
retired_overrides=(qps.desktop org.aqueous.Phyto.desktop com.shellyorg.shelly.desktop org.aqueous.Dome.desktop pcmanfm.desktop vlc.desktop onlyoffice.desktop org.onlyoffice.desktop)
haruna_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/haruna"
haruna_scheme="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/color-schemes/DINXDark.colors"
gapless_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/g4music"
gapless_alias="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/gapless"
haruna_override="$local_apps/org.kde.haruna.desktop"
qt6ct_config="$root/distro/iso/iso-profiles/dinx/root-overlay/etc/skel/.config/qt6ct/qt6ct.conf"
display_launcher="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/share/applications/network.cycles.wdisplays.desktop"
tuxmanager_wrapper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/bin/tux-manager"

fail() {
  printf 'desktop_packages_contract: FAIL: %s\n' "$1" >&2
  exit 1
}

[[ -x "$bluetooth_helper" ]] || fail 'DINX Bluetooth launcher is missing or not executable'
sh -n "$bluetooth_helper" || fail 'DINX Bluetooth launcher has invalid shell syntax'
grep -Fqx 'exec /usr/bin/g4music "$@"' "$gapless_wrapper" || fail 'Gapless wrapper can recurse instead of launching the packaged binary'
grep -Fqx 'exec /usr/bin/g4music "$@"' "$gapless_alias" || fail 'Gapless alias can recurse instead of launching the packaged binary'
grep -Fqx 'Exec=haruna %U' "$haruna_override" || fail 'Haruna does not use its DINX launcher'
grep -Fqx 'color_scheme_path=~/.config/qt6ct/colors/DINX.conf' "$qt6ct_config" || fail 'Qt6ct does not select the DINX dark palette'
grep -Fqx 'custom_palette=true' "$qt6ct_config" || fail 'Qt6ct DINX dark palette is disabled'
grep -Fqx 'Name=Display Settings' "$display_launcher" || fail 'Display launcher English name is incorrect'
grep -Fqx 'Exec=dinx-wdisplays' "$display_launcher" || fail 'Display launcher does not use the persistence wrapper'

for package in firewalld firewall-config file-roller fwupd galculator gapless gparted haruna flatpak pori shikane udisks2 udisks2-btrfs ntfs-3g wdisplays firefox papirus-icon-theme obs-studio tuxmanager; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
done
for package in pcmanfm-qt octopi pacman-contrib redbean quickshell zenkai dinx-dock dinx-first-run; do
  grep -Fqx "    - $package" "$profile" || fail "profile is missing $package"
  jq -e --arg package "$package" '.groups.desktop.packages | index($package) != null' "$feature_groups" >/dev/null \
    || fail "desktop feature group is missing $package"
done
if grep -Fqx '    - wizp-lean' "$profile" \
  || jq -e '.groups.desktop.packages | index("wizp-lean") != null' "$feature_groups" >/dev/null; then
  fail 'wizp-lean remains selected by the ISO desktop feature group'
fi
for package in qogir-icon-theme breeze-icons breeze breeze-cursors qqc2-breeze-style plasma-integration plasma-workspace xdg-desktop-portal-kde zathura zathura-pdf-mupdf libmupdf; do
  if grep -Fqx "    - $package" "$profile"; then
    fail "$package remains explicitly selected in the DINX profile"
  fi
  if grep -Fqx "$package" <<<"$iso_packages"; then
    fail "$package remains in an ISO feature group"
  fi
done
for retired in vlc vlc-cli wordcraft gridcraft deckcraft pdfcraft onlyoffice zrythm impasto floorp topgrade \
  qps glances sane blockbench transit phyto dome shelly seafoam-settings morghulis pcmanfm mission-center; do
  if grep -Fqx "    - $retired" "$profile" || grep -Fq "\"$retired\"" "$feature_groups"; then
    fail "$retired remains explicitly selected for the DINX ISO"
  fi
done
for retired_override in "${retired_overrides[@]}"; do
  if [[ -e "$local_apps/$retired_override" ]]; then
    fail "retired $retired_override desktop override remains in the ISO overlay"
  fi
done
for retired_recipe in blockbench transit phyto dome shelly seafoam-settings; do
  if [[ -e "$root/distro/packages/$retired_recipe/PKGBUILD" ]]; then
    fail "retired $retired_recipe package recipe remains in the tree"
  fi
done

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
grep -Fq 'build_package haruna' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Haruna'
for dependency in ffmpeg mpvqt qt6-base qt6-declarative; do
  grep -Fqx "  $dependency" "$haruna_recipe" || fail "Haruna dependency is missing: $dependency"
done
grep -Fqx 'makedepends=(extra-cmake-modules)' "$haruna_recipe" || fail 'Haruna extra-cmake-modules build dependency is missing'
grep -Fqx 'extra-cmake-modules' "$root/scripts/iso-builder/packages.txt" || fail "Artix builder omits Haruna's build dependency"

for mime in video/mp4 video/mpeg video/webm video/x-matroska; do
  grep -Fqx "$mime=org.kde.haruna.desktop;" "$mimeapps" || fail "Haruna is not the default video handler for $mime"
done
for mime in text/html application/xhtml+xml x-scheme-handler/http x-scheme-handler/https; do
  grep -Fqx "$mime=firefox.desktop;" "$mimeapps" || fail "Firefox is not the default handler for $mime"
done
for mime in audio/mpeg audio/x-mpeg audio/x-mp3 audio/ogg audio/x-vorbis audio/x-vorbis+ogg audio/x-opus+ogg audio/flac audio/x-flac audio/wav audio/x-wav; do
  grep -Fqx "$mime=com.github.neithern.g4music.desktop;" "$mimeapps" || fail "Gapless is not the default audio handler for $mime"
done
grep -Fqx 'image/png=swayimg.desktop;' "$mimeapps" || fail 'Swayimg is no longer the default image viewer'
grep -Fqx 'application/pdf=firefox.desktop;' "$mimeapps" || fail 'Firefox is not the default PDF handler'
grep -Fqx 'inode/directory=pcmanfm-qt.desktop;' "$mimeapps" || fail 'PCManFM-Qt is not the default directory handler'
if grep -Fqx 'inode/directory=pcmanfm.desktop;' "$mimeapps"; then
  fail 'retired GTK PCManFM remains the default directory handler'
fi
for mime in application/zip application/x-7z-compressed application/vnd.rar application/x-rar application/x-tar application/gzip application/x-gzip application/x-bzip2 application/x-xz application/zstd; do
  grep -Fqx "$mime=org.gnome.FileRoller.desktop;" "$mimeapps" || fail "File Roller is not the default archive handler for $mime"
done

[[ -r "$pcmanfm_override" ]] || fail 'the PCManFM-Qt file manager desktop override is missing'
grep -Fqx 'Exec=pcmanfm-qt %U' "$pcmanfm_override" || fail 'the PCManFM-Qt desktop override command is incorrect'
grep -Fqx 'TryExec=pcmanfm-qt' "$pcmanfm_override" || fail 'the PCManFM-Qt desktop override prerequisite is incorrect'
if grep -Eq '^(Hidden|NoDisplay)=true$' "$pcmanfm_override"; then
  fail 'the PCManFM-Qt desktop override is hidden'
fi
grep -Fq 'start_optional desktop "$libexec_dir/dinx-pcmanfm-desktop"' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-session-supervisor" \
  || fail 'the DINX session supervisor does not start the PCManFM-Qt desktop surface'
grep -Fq 'exec pcmanfm-qt --desktop --profile=dinx' "$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-pcmanfm-desktop" \
  || fail 'the desktop surface does not start PCManFM-Qt'

[[ -x "$tuxmanager_wrapper" ]] || fail 'TuxManager wrapper is missing or not executable'
sh -n "$tuxmanager_wrapper" || fail 'TuxManager wrapper has invalid shell syntax'
grep -Fqx 'export QT_QPA_PLATFORMTHEME=qt6ct' "$tuxmanager_wrapper" \
  || fail 'TuxManager wrapper does not use qt6ct'
grep -Fqx 'export QT_STYLE_OVERRIDE=fusion' "$tuxmanager_wrapper" \
  || fail 'TuxManager wrapper does not force the Fusion dark-capable style'
grep -Fqx 'exec /usr/bin/tux-manager "$@"' "$tuxmanager_wrapper" \
  || fail 'TuxManager wrapper does not exec the packaged binary'

octopi_dir="$root/distro/packages/octopi"
octopi_recipe="$octopi_dir/PKGBUILD"
octopi_source="$octopi_dir/source.env"
for recipe_file in "$octopi_recipe" "$octopi_source"; do
  [[ -r "$recipe_file" ]] || fail "Octopi contract file is missing: ${recipe_file#$root/}"
done
grep -RqF 'pkexec' "$octopi_dir" \
  || fail 'Octopi package does not elevate through pkexec'
if grep -Eq '^[[:space:]]*(sudo|qt-sudo)([[:space:]]|$)' "$octopi_recipe"; then
  fail 'Octopi package still depends on sudo, which DINX replaced with pkexec/polkit elevation'
fi
grep -Eq '^[[:space:]]*polkit([[:space:]]|$)' "$octopi_recipe" \
  || fail 'Octopi package does not depend on polkit for pkexec elevation'
grep -Fq 'build_package octopi' "$root/scripts/build-iso-container.sh" || fail 'ISO builder does not build Octopi'

if grep -RqF 'shelly' "$root/distro/packages/dinxpanel/src/main.zig" "$root/distro/packages/redbean/src/main.zig"; then
  fail 'the retired Shelly package manager still backs DINXPanel or Redbean'
fi
grep -Fq '"octopi.desktop"' "$root/distro/packages/redbean/src/main.zig" || fail 'Redbean does not offer octopi.desktop'
grep -Fq '"pcmanfm-qt.desktop"' "$root/distro/packages/redbean/src/main.zig" || fail 'Redbean does not pin pcmanfm-qt.desktop'
grep -Fq '"octopi"' "$root/distro/packages/dinxpanel/src/main.zig" || fail 'DINXPanel does not launch Octopi as the package manager'
grep -Fq '"checkupdates"' "$root/distro/packages/dinxpanel/src/main.zig" || fail 'DINXPanel does not use checkupdates from pacman-contrib'
for artix_only in pcmanfm-qt pacman-contrib quickshell; do
  if [[ -e "$root/distro/packages/$artix_only" ]]; then
    fail "$artix_only must ship from the Artix repository, not a local DINX recipe"
  fi
done

for expected_iso_path in \
  '  usr/bin/fwupdmgr' \
  '  usr/bin/flatpak' \
  '  usr/bin/pcmanfm-qt' \
  '  usr/bin/redbean' \
  '  usr/bin/redbeanctl' \
  '  usr/bin/quickshell' \
  '  usr/bin/dinx-dock' \
  '  usr/bin/zenkai' \
  '  usr/bin/tux-manager' \
  '  usr/bin/g4music' \
  '  usr/bin/galculator' \
  '  usr/bin/file-roller' \
  '  usr/bin/gparted' \
  '  usr/bin/shikane' \
  '  usr/bin/shikanectl' \
  '  usr/bin/wdisplays' \
  '  usr/share/flatpak/remotes.d/flathub.flatpakrepo' \
  '  usr/share/applications/com.pori.app.desktop' \
  '  usr/local/share/applications/pcmanfm-qt.desktop' \
  '  usr/share/applications/com.github.neithern.g4music.desktop' \
  '  usr/share/applications/galculator.desktop' \
  '  usr/share/applications/org.gnome.FileRoller.desktop' \
  '  usr/local/share/applications/org.gnome.FileRoller.desktop' \
  '  usr/local/share/applications/mimeinfo.cache' \
  '  usr/share/applications/gparted.desktop' \
  '  usr/share/applications/network.cycles.wdisplays.desktop' \
  '  usr/share/applications/firewall-config.desktop'; do
  grep -Fqx "$expected_iso_path" "$iso_check" || fail "ISO payload check is missing: $expected_iso_path"
done

printf 'desktop_packages_contract pcmanfm_qt=true redbean=true quickshell=true zenkai=true dinx_dock=true tuxmanager=true octopi=true pacman_contrib=true obs_studio=true pori=true ntfs3g=true directory_handler=pcmanfm-qt.desktop pdf_handler=firefox creative_apps=disabled graphics_apps=disabled office=optional-channel retired_apps=false\n'
