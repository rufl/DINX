#!/usr/bin/env bash
set -euo pipefail

repo_root=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
overlay="$repo_root/distro/iso/iso-profiles/dinx/root-overlay"
profile="$repo_root/distro/iso/iso-profiles/dinx/profile.yaml"
feature_groups="$repo_root/distro/iso/iso-profiles/dinx/feature-groups.json"
palette="$overlay/usr/share/dinx/theme/DINX.json"
profile_shell="$overlay/etc/profile.d/dinx.sh"
grub="$overlay/usr/share/grub/themes/artix/theme.txt"
grub_defaults="$overlay/etc/default/grub.d/10-dinx-branding.cfg"
live_grub="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/usr/share/grub/themes/artix/theme.txt"
live_grub_defaults="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/etc/default/grub"
live_grub_logo="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/usr/share/grub/themes/artix/logo.png"
live_grub_cfg="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/usr/share/grub/cfg/grub.cfg"
live_grub_kernels="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/usr/share/grub/cfg/kernels.cfg"
live_grub_variable="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/usr/share/grub/cfg/variable.cfg"
plymouth_script="$repo_root/distro/packages/dinx-plymouth-theme/dinx.script"
calamares="$overlay/etc/calamares/branding/dinx/stylesheet.qss"
calamares_checkbox_glyph="$overlay/etc/calamares/branding/dinx/checkbox-check.svg"
calamares_radio_glyph="$overlay/etc/calamares/branding/dinx/radio-dot.svg"
calamares_notes="$overlay/etc/calamares/branding/dinx/notesqml.qml"
calamares_branding="$overlay/etc/calamares/branding/dinx/branding.desc"
qt="$overlay/etc/skel/.config/qt6ct/qt6ct.conf"
qt_palette="$overlay/etc/skel/.config/qt6ct/colors/DINX.conf"
qt_palette_seed="$overlay/usr/local/libexec/dinx-qt6ct-palette-seed"
brand_wordmark="$repo_root/design/brand/dinx-linux-logo.svg"
cli_issue="$overlay/etc/issue"
live_cli_issue="$repo_root/distro/iso/iso-profiles/dinx/live-overlay/etc/issue"
brand_ray_source="$repo_root/design/brand/dinx-ray-mark.svg"
fastfetch_logo="$overlay/usr/share/dinx/branding/dinx-ray-mark.txt"
calamares_wordmark="$overlay/etc/calamares/branding/dinx/dinx.svg"
calamares_ray="$overlay/etc/calamares/branding/dinx/dinx-ray-mark.svg"
grub_logo="$overlay/usr/share/grub/themes/artix/logo.png"
boot_mark_source="$repo_root/design/brand/dinx-boot-mark.svg"
dinitui_source="$repo_root/distro/packages/dinitui/src/main.zig"
dinxpanel_source="$repo_root/distro/packages/dinxpanel/src/main.zig"
gtk3_settings="$overlay/etc/skel/.config/gtk-3.0/settings.ini"
gtk4_settings="$overlay/etc/skel/.config/gtk-4.0/settings.ini"
system_gtk3="$overlay/etc/xdg/gtk-3.0/settings.ini"
system_gtk4="$overlay/etc/xdg/gtk-4.0/settings.ini"
dconf_dark="$overlay/etc/dconf/db/local.d/99-dinx-dark"
session_wrapper="$overlay/usr/local/libexec/dinx-rediwm-session"
theme_sync="$overlay/usr/local/libexec/dinx-sync-session-theme"
gtk_themes_pkgbuild="$repo_root/distro/packages/dinx-gtk-themes/PKGBUILD"
patchy_launcher="$repo_root/distro/packages/patchy/patchy"
patchy_force_darkest="$repo_root/distro/packages/patchy/patchy-force-darkest"
godot_settings="$overlay/etc/skel/.config/godot/editor_settings-4.tres"
haruna_wrapper="$overlay/usr/local/bin/haruna"
fail() {
  printf 'check_dinx_theme: %s\n' "$*" >&2
  exit 1
}

for path in "$profile" "$feature_groups" "$palette" "$profile_shell" \
  "$grub" "$grub_defaults" "$grub_logo" "$boot_mark_source" "$calamares" "$calamares_checkbox_glyph" "$calamares_radio_glyph" "$calamares_notes" "$calamares_branding" "$calamares_wordmark" \
  "$calamares_ray" "$brand_wordmark" "$brand_ray_source" "$fastfetch_logo" "$cli_issue" \
  "$qt" "$qt_palette" "$dinitui_source" "$dinxpanel_source" \
  "$gtk3_settings" "$gtk4_settings" "$system_gtk3" "$system_gtk4" "$dconf_dark" \
  "$session_wrapper" "$gtk_themes_pkgbuild" "$qt_palette_seed" "$theme_sync" \
  "$patchy_launcher" "$patchy_force_darkest" "$haruna_wrapper" "$plymouth_script" "$godot_settings"; do
  [[ -r "$path" ]] || fail "missing file: $path"
done
for path in "$live_grub" "$live_grub_defaults" "$live_grub_logo" \
  "$live_grub_cfg" "$live_grub_kernels" "$live_grub_variable" "$live_cli_issue"; do
  [[ -r "$path" ]] || fail "missing file: $path"
done
grep -Fq 'DINX Linux' "$cli_issue" || fail 'CLI login banner is not branded as DINX Linux'
if grep -Eiq 'Artix' "$cli_issue"; then
  fail 'CLI login banner still identifies Artix'
fi
grep -Fq 'DINX Linux' "$live_cli_issue" || fail 'live CLI login banner is not branded as DINX Linux'
if grep -Eiq 'Artix' "$live_cli_issue"; then
  fail 'live CLI login banner still identifies Artix'
fi
cmp -s "$cli_issue" "$live_cli_issue" || fail 'live and installed CLI login banners differ'

# --- the removed theme stack must stay gone -----------------------------------
for removed in \
  "$repo_root/distro/packages/dinx-pearl-themes/PKGBUILD" \
  "$repo_root/distro/packages/pearl/PKGBUILD" \
  "$repo_root/distro/packages/aqueous/PKGBUILD" \
  "$repo_root/distro/packages/matugen/PKGBUILD" \
  "$repo_root/distro/packages/pearl/dinx-first-run-wizard.c" \
  "$overlay/usr/share/pearl" \
  "$overlay/etc/pearl" \
  "$overlay/etc/skel/.config/pearl" \
  "$overlay/usr/local/libexec/dinx-pearl-shell" \
  "$overlay/usr/local/libexec/dinx-pearl-greeter-host" \
  "$overlay/usr/local/libexec/dinx-aqueous-pearl" \
  "$overlay/usr/local/libexec/dinx-aqueous-init"; do
  if [[ -e "$removed" ]]; then
    fail "retired theme payload is still present: $removed"
  fi
done
for retired in pearl aqueous dinx-pearl-themes dinx-aqueous matugen; do
  if grep -Eq "^[[:space:]]*- $retired$" "$profile"; then
    fail "profile still installs a retired theme package: $retired"
  fi
  if grep -Fq "\"$retired\"" "$feature_groups"; then
    fail "feature groups still list a retired theme package: $retired"
  fi
done

python - "$palette" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as stream:
    palette = json.load(stream)

roles = {
    "mPrimary", "mOnPrimary", "mSecondary", "mOnSecondary", "mTertiary",
    "mOnTertiary", "mError", "mOnError", "mSurface", "mOnSurface",
    "mSurfaceVariant", "mOnSurfaceVariant", "mOutline", "mShadow",
    "mHover", "mOnHover",
}
terminal_roles = {"background", "foreground", "cursor", "cursorText", "selectionBg", "selectionFg"}
ansi_roles = {"black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"}
for mode in ("dark", "light"):
    values = palette.get(mode)
    if not isinstance(values, dict):
        raise SystemExit(f"{mode} palette is missing")
    if not roles <= values.keys():
        raise SystemExit(f"{mode} palette is missing semantic roles")
    terminal = values.get("terminal")
    if not isinstance(terminal, dict) or not terminal_roles <= terminal.keys():
        raise SystemExit(f"{mode} palette is missing terminal roles")
    if not isinstance(terminal.get("normal"), dict) or not ansi_roles <= terminal["normal"].keys():
        raise SystemExit(f"{mode} palette is missing normal ANSI colors")
    if not isinstance(terminal.get("bright"), dict) or not ansi_roles <= terminal["bright"].keys():
        raise SystemExit(f"{mode} palette is missing bright ANSI colors")
PY

python - "$repo_root" "$brand_ray_source" "$brand_wordmark" \
  "$calamares_wordmark" "$calamares_ray" "$grub_logo" "$fastfetch_logo" "$boot_mark_source" <<'PY'
import pathlib
import struct
import sys
import xml.etree.ElementTree as ET

(root, ray_source_path, wordmark_path,
 cal_wordmark_path, cal_ray_path, grub_logo_path, fastfetch_logo_path, boot_mark_path) = map(pathlib.Path, sys.argv[1:])
brand = root / "design/brand/dinx-wordmark-compact.svg"
ns = "{http://www.w3.org/2000/svg}"
accent = "#F4515B"
stroke = {
    "fill": "none",
    "stroke": accent,
    "stroke-width": "29",
    "stroke-linecap": "round",
    "stroke-linejoin": "round",
}

source_root = ET.parse(brand).getroot()
source_d = source_root.find(f".//{ns}path")
assert source_d is not None, "compact DINX wordmark has no D path"
source_group = source_root.find(f".//{ns}g")
assert source_group is not None, "compact DINX wordmark has no shared stroke group"
for key, value in stroke.items():
    assert source_group.attrib.get(key) == value, f"source D has unexpected {key}"

def d_path(path):
    svg = ET.parse(path).getroot()
    element = svg.find(f".//{ns}path[@id='dinx-d']")
    assert element is not None, f"{path} has no reusable DINX D path"
    assert element.attrib.get("d") == source_d.attrib.get("d"), f"{path} D geometry differs from the compact wordmark"
    for key, value in stroke.items():
        assert element.attrib.get(key) == value, f"{path} D has unexpected {key}"
    return svg

wordmark = d_path(wordmark_path)
ray_source = d_path(ray_source_path)
assert ray_source.find(f".//{ns}path[@fill='{accent}']") is not None, "reduced D-ray source has no DINX coral bolt"
assert not ray_source.findall(f".//{ns}rect"), "reduced D-ray source paints an opaque background"
assert all(node.attrib.get("fill") != "#000000" for node in ray_source.iter()), "reduced D-ray source contains a black background fill"
assert cal_wordmark_path.read_bytes() == wordmark_path.read_bytes(), "Calamares wordmark diverges from DINX Linux artwork"
assert cal_ray_path.read_bytes() == ray_source_path.read_bytes(), "Calamares D-ray mark diverges from DINX artwork"
ascii_logo_lines = fastfetch_logo_path.read_text(encoding="ascii").splitlines()
assert 8 <= len(ascii_logo_lines) <= 20, "DINX D-ray ASCII logo has unexpected height"
assert 15 <= max(map(len, ascii_logo_lines)) <= 40, "DINX D-ray ASCII logo has unexpected width"
assert all(set(line) <= set(" .:-=+*#%@") for line in ascii_logo_lines), "DINX D-ray logo uses unsupported characters"
assert all(line == line.rstrip() for line in ascii_logo_lines), "DINX D-ray ASCII logo has trailing spaces"
assert any("@" in line for line in ascii_logo_lines) and any("#" in line for line in ascii_logo_lines), "DINX D-ray ASCII logo is missing density detail"


def png_info(path):
    data = path.read_bytes()
    assert data[:8] == bytes([137, 80, 78, 71, 13, 10, 26, 10]), f"{path} is not PNG"
    width, height = struct.unpack(">II", data[16:24])
    return width, height, data[25]

assert png_info(grub_logo_path) == (512, 512, 6), "GRUB DINX boot mark must be 512x512 RGBA"
PY



declare -A dark_token
while IFS='=' read -r name value; do
  dark_token["$name"]=$value
done < <(python - "$palette" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    values = json.load(stream)["dark"]

for key in (
    "mPrimary", "mOnPrimary", "mSecondary", "mError", "mSurface", "mOnSurface",
    "mSurfaceVariant", "mOnSurfaceVariant", "mOutline", "mHover", "mOnHover",
):
    print(f"{key}={values[key]}")
print(f"terminalYellow={values['terminal']['normal']['yellow']}")
PY
)

# --- stock GTK default and optional theme package ------------------------------
grep -Fqx '    - qt6ct' "$profile" || fail 'profile does not install qt6ct'
grep -Fqx '    - adw-gtk-theme' "$profile" || fail 'profile does not install adw-gtk-theme'
grep -Fqx '    - dinx-noto-latin' "$profile" || fail 'profile does not install the custom Noto Latin subset'
if grep -Fqx '    - dinx-gtk-themes' "$profile"; then
  fail 'profile still installs the optional DINX GTK theme package'
fi
if grep -Eq '^[[:space:]]*build_package dinx-gtk-themes([[:space:]]|$)' "$repo_root/scripts/build-iso-container.sh"; then
  fail 'ISO builder still builds the optional DINX GTK theme package'
fi
if grep -Fqx '    - dinx-pearl-themes' "$profile"; then
  fail 'profile still installs the retired theme package'
fi
grep -Fq 'pkgname=dinx-gtk-themes' "$gtk_themes_pkgbuild" || fail 'GTK theme package recipe is not dinx-gtk-themes'
grep -Fq "makedepends=('sassc' 'python')" "$gtk_themes_pkgbuild" \
  || fail 'GTK theme package no longer builds from SASS with the shell-free makedepends'
grep -Fq 'theme_dir="$pkgdir/usr/share/themes"' "$gtk_themes_pkgbuild" \
  || fail 'GTK theme package does not install into /usr/share/themes'
for gtk_theme_name in Orchis-Light Orchis-Dark Orchis-Square-Light Orchis-Square-Dark \
  Skeuos-Blue-Light Skeuos-Blue-Dark Skeuos-Blue-Light-Square Skeuos-Blue-Dark-Square \
  Fluent-Light Fluent-Dark Fluent-Square-Light Fluent-Square-Dark \
  Jasper-Light Jasper-Dark Jasper-Square-Light Jasper-Square-Dark; do
  grep -Fq "$gtk_theme_name" "$gtk_themes_pkgbuild" \
    || fail "GTK theme package does not ship the ported theme: $gtk_theme_name"
done
if grep -Fq '"dinx-gtk-themes"' "$feature_groups"; then
  fail 'feature groups still select the optional DINX GTK theme package'
fi
if grep -Eiq 'pearl|matugen' "$gtk_themes_pkgbuild"; then
  fail 'GTK theme package recipe still depends on the retired shell theme stack'
fi

# --- fixed dark session defaults ----------------------------------------------
grep -Fqx 'export DINX_COLOR_SCHEME=dark' "$profile_shell" || fail 'DINX color scheme environment contract is missing'
grep -Fqx 'export EDITOR="${EDITOR:-nano}"' "$profile_shell" || fail 'DINX editor default is not nano'
grep -Fqx 'export DINX_COLOR_SCHEME=dark' "$session_wrapper" || fail 'RediWM session does not export the DINX dark scheme'
if grep -Eq 'ADW_COLOR_SCHEME_FORCE_DARK|GTK_THEME=' "$session_wrapper" "$profile_shell"; then
  fail 'session defaults override the selected GTK theme or libadwaita color scheme'
fi
grep -Fqx 'export QT_QPA_PLATFORMTHEME=qt6ct' "$session_wrapper" || fail 'RediWM session does not force Qt6ct for GUI apps'
grep -Fq 'qt6ct/qt6ct.conf' "$session_wrapper" || fail 'River session does not seed the Qt6ct config for existing users'
grep -Fq 'qt6ct/colors/DINX.conf' "$session_wrapper" || fail 'River session does not seed the DINX Qt palette for existing users'
grep -Fq 'dinx-qt6ct-palette-seed' "$session_wrapper" \
  || fail 'RediWM session does not safely migrate the stock Qt6ct palette'
[[ -x "$qt_palette_seed" ]] || fail 'Qt6ct palette seed helper is not executable'
sh -n "$qt_palette_seed" || fail 'Qt6ct palette seed helper has invalid shell syntax'
grep -Fq 'if [ -L "$target" ]; then' "$qt_palette_seed" \
  || fail 'Qt6ct palette seed helper may overwrite a user-managed symlink'
grep -Fq 'install -Dm644 "$seed" "$target"' "$qt_palette_seed" \
  || fail 'Qt6ct palette seed helper does not install the DINX palette'
if grep -Fq 'preferences.json' "$session_wrapper"; then
  fail 'RediWM session still reads a saved shell theme selection'
fi
grep -Fq 'color_scheme_path=~/.config/qt6ct/colors/DINX.conf' "$qt" || fail 'Qt6ct does not consume DINX colors'
grep -Fq 'custom_palette=true' "$qt" || fail 'Qt6ct does not enable the DINX custom palette'
grep -Fq 'icon_theme=MoreWaita' "$qt" || fail 'Qt6ct default icon theme is not MoreWaita'
python - "$qt_palette" "$palette" <<'PY'
import configparser
import json
import sys

config = configparser.ConfigParser(interpolation=None)
config.read(sys.argv[1], encoding="utf-8")
with open(sys.argv[2], encoding="utf-8") as stream:
    tokens = json.load(stream)["dark"]

# Qt6ct serializes colors by QPalette::ColorRole numeric order.
roles = (
    "WindowText", "Button", "Light", "Midlight", "Dark", "Mid", "Text",
    "BrightText", "ButtonText", "Base", "Window", "Shadow", "Highlight",
    "HighlightedText", "Link", "LinkVisited", "AlternateBase", "NoRole",
    "ToolTipBase", "ToolTipText", "PlaceholderText",
)
active_roles = {
    "WindowText": "mOnSurface", "Button": "mSurfaceVariant", "Light": "mHover",
    "Midlight": "mOutline", "Dark": "mShadow", "Mid": "mSurface",
    "Text": "mOnSurface", "BrightText": "mError", "ButtonText": "mOnSurface",
    "Base": "mSurface", "Window": "mSurface", "Shadow": "mShadow",
    "Highlight": "mHover", "HighlightedText": "mOnHover", "Link": "mPrimary",
    "LinkVisited": "mTertiary", "AlternateBase": "mSurfaceVariant",
    "NoRole": "mSurface", "ToolTipBase": "mSurfaceVariant",
    "ToolTipText": "mOnSurface", "PlaceholderText": "mOnSurfaceVariant",
}
disabled_roles = {
    "WindowText": "mOnSurfaceVariant", "Button": "mSurfaceVariant",
    "Light": "mOutline", "Midlight": "mSurfaceVariant", "Dark": "mShadow",
    "Mid": "mSurface", "Text": "mOnSurfaceVariant",
    "BrightText": "mOnSurfaceVariant", "ButtonText": "mOnSurfaceVariant",
    "Base": "mSurfaceVariant", "Window": "mSurfaceVariant", "Shadow": "mShadow",
    "Highlight": "mHover", "HighlightedText": "mOnSurfaceVariant",
    "Link": "mOnSurfaceVariant", "LinkVisited": "mOnSurfaceVariant",
    "AlternateBase": "mSurfaceVariant", "NoRole": "mSurfaceVariant",
    "ToolTipBase": "mSurfaceVariant", "ToolTipText": "mOnSurfaceVariant",
    "PlaceholderText": "mOnSurfaceVariant",
}

def qt_color(token):
    return "#ff" + tokens[token][1:].lower()

for group, expected_roles in (
    ("active_colors", active_roles),
    ("inactive_colors", active_roles),
    ("disabled_colors", disabled_roles),
):
    colors = [color.strip().lower() for color in config["ColorScheme"][group].split(",")]
    if len(colors) != len(roles):
        raise SystemExit(f"{group} has {len(colors)} colors; expected {len(roles)} Qt palette roles")
    for index, role in enumerate(roles):
        expected = qt_color(expected_roles[role])
        if colors[index] != expected:
            raise SystemExit(f"{group} maps {role} to {colors[index]}, expected {expected}")
PY
grep -Fq "color-scheme='prefer-dark'" "$dconf_dark" || fail 'system dconf database does not default to the dark color scheme'
grep -Fq '[org/gnome/desktop/interface]' "$dconf_dark" || fail 'system dconf dark default has no interface schema'

# --- non-overwriting stock defaults for existing and new accounts -------------
[[ -x "$theme_sync" ]] || fail 'GTK/Qt theme synchronizer is not executable'
sh -n "$theme_sync" || fail 'GTK/Qt theme synchronizer has invalid shell syntax'
grep -Fq 'gtk_theme=adw-gtk3-dark' "$theme_sync" || fail 'Theme sync has no stock dark GTK default'
if grep -Eq 'appearance\.json|DINX_THEME_VARIANT|Orchis|Skeuos|Fluent|Jasper' "$theme_sync"; then
  fail 'Theme sync still selects optional GTK families or variants'
fi
grep -Fq 'set_ini_default' "$theme_sync" || fail 'Theme sync does not preserve existing toolkit settings'
grep -Fq 'gtk-application-prefer-dark-theme 1' "$theme_sync" || fail 'GTK dark preference is not seeded'
grep -Fq 'dconf read' "$theme_sync" || fail 'Theme sync does not preserve existing dconf settings'
grep -Fq 'dconf write' "$theme_sync" || fail 'GTK/libadwaita color-scheme is not seeded'
grep -Fq "'prefer-dark'" "$theme_sync" || fail 'Theme sync does not seed the dark dconf color-scheme'
grep -Fq 'custom_palette true' "$theme_sync" || fail 'Theme sync does not seed the DINX Qt palette'
grep -Fq 'colors/DINX.conf' "$theme_sync" || fail 'Theme sync does not consume the DINX Qt palette'
grep -Fq 'preserving user-managed symlink' "$theme_sync" || fail 'Theme sync does not preserve user-managed symlinks'
if grep -Eiq 'pearl|matugen' "$theme_sync"; then
  fail 'Theme sync still reads the retired shell theme catalog'
fi
for stale_input in 'preferences.json' 'last-good.json' 'gtk_drop_down_set_selected'; do
  if grep -Fq "$stale_input" "$theme_sync"; then
    fail "Theme sync still depends on retired shell input: $stale_input"
  fi
done

# --- consumers of the fixed dark appearance ----------------------------------
grep -Fq "scheme='DINX Dark'" "$haruna_wrapper" || fail 'Haruna does not select the fixed DINX dark scheme'
if grep -Fq 'preferences.json' "$haruna_wrapper"; then
  fail 'Haruna still reads the retired shell theme selection'
fi
app_env_helper="$overlay/usr/local/libexec/dinx-app-env"
[[ -x "$app_env_helper" ]] || fail 'shared app environment helper is missing or not executable'
grep -Fq 'export QT_QPA_PLATFORMTHEME=qt6ct' "$app_env_helper" \
  || fail 'wrapped apps do not force the DINX qt6ct palette'
grep -Fq 'adw-gtk3-dark' "$app_env_helper" \
  || fail 'wrapped apps do not default to the stock dark GTK theme'
grep -Fq 'GTK_THEME=${GTK_THEME:-' "$app_env_helper" \
  || fail 'wrapped apps override an explicit GTK_THEME'
grep -Fq 'export GTK_APPLICATION_PREFER_DARK_THEME=1' "$app_env_helper" \
  || fail 'wrapped apps do not prefer the dark GTK variant'
for kde_app in krita kdenlive; do
  grep -Fq -- '--key ColorScheme DINXDark' "$overlay/usr/local/bin/$kde_app" \
    || fail "KDE app does not seed DINXDark into kdeglobals: $kde_app"
done
grep -Fq 'export KDE_COLOR_SCHEME=DINXDark' "$overlay/usr/local/bin/krita" \
  || fail 'Krita wrapper does not force the DINX KDE color scheme'
pori_dark_patch="$repo_root/distro/packages/pori/pori-dark.patch"
grep -Fq 'applyDefaultTheme();' "$pori_dark_patch" \
  || fail 'Pori does not initialize its GTK4 theme before application creation'
grep -Fq '"Adwaita:dark"' "$pori_dark_patch" \
  || fail 'Pori does not default to the GTK4 dark theme'
grep -Fq 'export LANGUAGE=pt_BR' "$overlay/usr/local/bin/pori" \
  || fail 'Pori wrapper does not force the selected Portuguese catalog'
grep -Fq 'pt-BR) dinx_krita_languages=pt_BR:pt:en' "$overlay/usr/local/bin/krita" \
  || fail 'Krita wrapper does not force the selected Portuguese catalog'
grep -Fq 'export BEEMODEL_THEME="${BEEMODEL_THEME:-dark}"' "$overlay/usr/local/bin/beemodel" \
  || fail 'BeeModel does not default to dark while respecting an explicit theme'
grep -Fq -- '-set ui_style 1' "$overlay/usr/local/bin/vengi-voxedit" \
  || fail 'VoxEdit does not force its dark UI style'
[[ -x "$patchy_force_darkest" ]] || fail 'Patchy Darkest-theme helper is not executable'
sh -n "$patchy_force_darkest" || fail 'Patchy Darkest-theme helper has invalid shell syntax'
grep -Fq '/usr/lib/patchy/patchy-force-darkest' "$patchy_launcher" || fail 'Patchy does not force its internal Darkest theme'
if grep -Fq 'export GTK_THEME=' "$patchy_launcher"; then
  fail 'Patchy launcher overrides the selected GTK theme'
fi
grep -Fq 'export GTK_APPLICATION_PREFER_DARK_THEME=1' "$patchy_launcher" || fail 'Patchy does not prefer the dark GTK variant'
grep -Fq 'customThemeId=bundled:darkest.patchytheme' "$patchy_force_darkest" || fail 'Patchy internal theme is not forced to Darkest'
grep -Fq 'colorScheme=dark' "$patchy_force_darkest" || fail 'Patchy is not forced to the dark color scheme'

# --- boot and installer branding ---------------------------------------------
grep -Fq 'item_font = "unicode 20"' "$grub" || fail 'GRUB menu font is not the readable Unicode font'
grep -Fq 'left = 37%' "$grub" || fail 'GRUB menu is not placed on the right of the logo'
grep -Fq 'left = 5%' "$grub" || fail 'GRUB logo is not placed on the left'
grep -Fq 'indicator.sprite.SetOpacity' "$plymouth_script" || fail 'Plymouth splash has no boot animation'
grep -Fq 'file = "logo.png"' "$grub" || fail 'GRUB theme does not display the DINX logo asset'
grep -Fq 'GRUB_DISTRIBUTOR="DINX"' "$grub_defaults" || fail 'GRUB menu distributor is not DINX'
grep -Fq 'GRUB_THEME="/usr/share/grub/themes/artix/theme.txt"' "$grub_defaults" || fail 'GRUB does not activate the DINX theme'
if grep -Eiq 'artix' "$grub"; then
  fail 'DINX GRUB theme retains Artix branding'
fi
grep -Fq 'file = "logo.png"' "$live_grub" || fail 'live ISO GRUB theme does not display the DINX logo'
grep -Fq 'GRUB_DISTRIBUTOR="DINX"' "$live_grub_defaults" || fail 'live ISO GRUB distributor is not DINX'
grep -Fq 'GRUB_THEME="/usr/share/grub/themes/artix/theme.txt"' "$live_grub_defaults" \
  || fail 'live ISO GRUB does not activate the DINX theme'
if grep -Eiq 'artix' "$live_grub"; then
  fail 'live ISO DINX GRUB theme retains Artix branding'
fi
cmp -s "$grub" "$live_grub" || fail 'live ISO and installed GRUB themes diverge'
cmp -s "$grub_logo" "$live_grub_logo" || fail 'live ISO and installed DINX boot marks differ'
grep -Fq 'set default=0' "$live_grub_cfg" || fail 'live ISO GRUB default is not the DINX boot option'
grep -Fq 'set timeout=6' "$live_grub_cfg" || fail 'live ISO GRUB timeout is not six seconds'
grep -Fq 'set timeout_style=menu' "$live_grub_cfg" || fail 'live ISO GRUB menu is not visible during timeout'

awk '
  /^rootfs:/ { in_rootfs = 1; next }
  /^livefs:/ { in_rootfs = 0 }
  in_rootfs && /^    - dinx-plymouth-theme$/ { found = 1 }
  END { exit !found }
' "$profile" || fail 'DINX Plymouth theme package is missing from the live rootfs profile'
grep -Fq 'set kopts="quiet splash"' "$live_grub_cfg" || fail 'live ISO GRUB does not enable Plymouth and quiet boot'
grep -Fq 'grub_theme=/boot/grub/themes/artix/theme.txt' "$live_grub_variable" \
  || fail 'live ISO GRUB does not select the DINX boot theme'
[[ $(grep -Fc 'menuentry ' "$live_grub_kernels") -eq 5 ]] \
  || fail 'live ISO GRUB does not define exactly the default, compatibility, software-GL, safe-graphics and verbose DINX boot options'
grep -Fq 'menuentry "Start DINX Linux"' "$live_grub_kernels" \
  || fail 'DINX default boot option is missing'
grep -Fq 'menuentry "Start DINX Linux (compatibility)"' "$live_grub_kernels" \
  || fail 'DINX compatibility boot option is missing'
grep -Fq 'menuentry "Start DINX Linux (software GL)"' "$live_grub_kernels" \
  || fail 'DINX software-GL boot option is missing'
grep -Fq 'menuentry "Start DINX Linux (safe graphics)"' "$live_grub_kernels" \
  || fail 'DINX safe-graphics boot option is missing'
grep -Fqx '        linux /boot/vmlinuz-$2' "$live_grub_kernels" \
  || fail 'DINX default boot option does not use the stock kernel parameters'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll' "$live_grub_kernels" \
  || fail 'DINX compatibility boot option does not pass the legacy interrupt parameters'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll dinx.software-gl=1' "$live_grub_kernels" \
  || fail 'DINX software-GL boot option does not pass the software-GL kernel parameter'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll nomodeset plymouth.enable=0' "$live_grub_kernels" \
  || fail 'DINX safe-graphics boot option does not disable the GPU modeset and splash'
grep -Fq 'linux /boot/vmlinuz-$2 noapic irqpoll ignore_loglevel loglevel=8 plymouth.enable=0 vt.default_utf8=0' "$live_grub_kernels" \
  || fail 'DINX verbose boot option does not expose the full kernel console'
[[ $(grep -Fc 'menuentry ' "$live_grub_cfg") -eq 1 ]] \
  || fail 'live ISO GRUB has unexpected entries outside its single firmware option'
grep -Fq 'if [ "$grub_platform" = "efi" ]; then' "$live_grub_cfg" \
  || fail 'live ISO GRUB firmware option is not limited to UEFI'
grep -Fq 'menuentry "Boot to the Firmware/BIOS"' "$live_grub_cfg" \
  || fail 'live ISO GRUB firmware option is missing'
grep -Fq 'fwsetup' "$live_grub_cfg" || fail 'live ISO GRUB firmware option does not call fwsetup'
grep -Fq 'productIcon: "dinx-ray-mark.svg"' "$calamares_branding" || fail 'Calamares icon does not use the DINX D-ray mark'
grep -Fq 'productLogo: "dinx-emblem.png"' "$calamares_branding" || fail 'Calamares logo does not use the DINX emblem'
grep -Fq 'productWelcome: "dinx-emblem.png"' "$calamares_branding" || fail 'Calamares welcome does not use the DINX emblem'
grep -Fq 'start_button_icon = "/usr/share/dinx/branding/dinx-emblem.png"' "$overlay/etc/skel/.config/rediwm/config.toml" \
  || fail 'RediWM start button does not use the DINX emblem art'
cmp -s "$overlay/usr/share/dinx/branding/dinx-emblem.png" \
  "$repo_root/distro/packages/dinx-plymouth-theme/dinx-logo.png" \
  || fail 'RediWM start button emblem differs from the Plymouth bootscreen logo'
cmp -s "$overlay/usr/share/dinx/branding/dinx-emblem.png" \
  "$overlay/etc/calamares/branding/dinx/dinx-emblem.png" \
  || fail 'RediWM start button emblem differs from the Calamares product logo'
grep -Fq 'HOOKS=(${HOOKS[@]/udev/udev plymouth})' "$overlay/etc/mkinitcpio.conf.d/20-dinx-plymouth.conf" \
  || fail 'mkinitcpio drop-in does not enable the plymouth hook (splash never starts)'
grep -Fq 'restartNowCommand: "loginctl reboot"' "$overlay/etc/calamares/modules/finished.conf" \
  || fail 'Calamares finished page does not restart via loginctl on this dinit system'
grep -Fq 'mainWindowStateV7=' "$overlay/etc/skel/.config/PaintDali/PaintDali.conf" \
  || fail 'skel paint.software config does not seed the docked Paint.NET layout'
grep -Fq "desktop-color: \"${dark_token[mSurface]}\"" "$grub" || fail 'GRUB surface does not use DINX background'
grep -Fq "selected_item_color = \"${dark_token[mPrimary]}\"" "$grub" || fail 'GRUB selection does not use DINX primary color'
if grep -Eq '^[[:space:]]*(desktop-image|menu_pixmap_style|selected_item_pixmap_style)[[:space:]]*=' "$grub"; then
  fail 'GRUB still uses an opaque/image-backed DINX-incompatible surface'
fi
for gtk_theme in "$overlay"/usr/share/themes/{DINX,Orchis*,Skeuos*,Fluent*,Jasper*}; do
  [[ ! -e "$gtk_theme" && ! -L "$gtk_theme" ]] \
    || fail "optional or retired GTK theme remains in the root overlay: $gtk_theme"
done
for gtk_settings in "$gtk3_settings" "$gtk4_settings" "$system_gtk3" "$system_gtk4"; do
  grep -Fq 'gtk-theme-name=adw-gtk3-dark' "$gtk_settings" || fail "GTK settings do not default to stock adw-gtk3-dark: $gtk_settings"
  grep -Fq 'gtk-icon-theme-name=MoreWaita' "$gtk_settings" || fail "GTK settings omit the MoreWaita icon default: $gtk_settings"
  grep -Fq 'gtk-font-name=Noto Sans 10' "$gtk_settings" || fail "GTK settings omit Noto Sans 10: $gtk_settings"
  grep -Fq 'gtk-application-prefer-dark-theme=1' "$gtk_settings" || fail "GTK settings omit dark preference: $gtk_settings"
done
if rg -n 'GTK_THEME=DINX|DINX:dark' "$overlay/usr/local" "$repo_root/distro/packages/patchy" >/dev/null; then
  fail 'a launcher still forces the removed DINX GTK theme'
fi
grep -Fq "background: ${dark_token[mSurface]}" "$calamares" || fail 'Calamares surface does not use DINX background'
grep -Fq "background: ${dark_token[mSurfaceVariant]}" "$calamares" || fail 'Calamares control surface does not use DINX panel'
grep -Fq "background: ${dark_token[mHover]}" "$calamares" || fail 'Calamares hover state does not use DINX hover'
grep -Fq 'QMessageBox,' "$calamares" || fail 'Calamares error dialogs do not have an explicit dark surface'
grep -Fq 'QTextBrowser,' "$calamares" || fail 'Calamares diagnostic text does not have an explicit dark surface'
python - "$calamares" "$calamares_checkbox_glyph" "$calamares_radio_glyph" "$palette" <<'PY'
import json
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

style_path, glyph_path, radio_glyph_path, palette_path = map(pathlib.Path, sys.argv[1:])
dark = json.loads(palette_path.read_text())["dark"]
rules = {}
style = re.sub(r"/\*.*?\*/", "", style_path.read_text(), flags=re.S)
for selectors, body in re.findall(r"([^{}]+)\{([^{}]*)\}", style):
    properties = dict(re.findall(r"([\w-]+)\s*:\s*([^;]+);", body))
    for selector in selectors.split(","):
        rules.setdefault(selector.strip(), {}).update(properties)

def require(selector, property_name, value):
    actual = rules.get(selector, {}).get(property_name)
    if actual != value:
        sys.exit(f"Calamares {selector} {property_name}: expected {value}, got {actual}")

require("QCheckBox", "border", "1px solid transparent")
require("QCheckBox:focus", "border-color", dark["mPrimary"])
require("QCheckBox:disabled", "color", dark["mOnSurfaceVariant"])
for state in ("unchecked", "checked"):
    selector = f"QCheckBox::indicator:{state}"
    require(selector, "width", "18px")
    require(selector, "height", "18px")
require("QCheckBox::indicator:unchecked", "background", dark["mSurfaceVariant"])
require("QCheckBox::indicator:unchecked", "border", f"2px solid {dark['mOnSurfaceVariant']}")
require("QCheckBox::indicator:unchecked:hover", "background", dark["mHover"])
require("QCheckBox::indicator:unchecked:hover", "border-color", dark["mPrimary"])
require("QCheckBox::indicator:checked", "background", dark["mPrimary"])
require("QCheckBox::indicator:checked", "border-color", dark["mPrimary"])
require("QCheckBox::indicator:checked:hover", "border-color", dark["mOnSurface"])
require("QCheckBox::indicator:unchecked:disabled", "border-color", dark["terminal"]["bright"]["black"])
require("QCheckBox::indicator:checked:disabled", "background", dark["mOnSurfaceVariant"])
for state in ("checked", "checked:disabled"):
    require(f"QCheckBox::indicator:{state}", "image", "url(/etc/calamares/branding/dinx/checkbox-check.svg)")

require("QRadioButton", "border", "1px solid transparent")
require("QRadioButton:focus", "border-color", dark["mPrimary"])
require("QRadioButton:disabled", "color", dark["mOnSurfaceVariant"])
for state in ("unchecked", "checked"):
    selector = f"QRadioButton::indicator:{state}"
    require(selector, "width", "18px")
    require(selector, "height", "18px")
    require(selector, "border-radius", "11px")
require("QRadioButton::indicator:unchecked", "background", dark["mSurfaceVariant"])
require("QRadioButton::indicator:unchecked", "border", f"2px solid {dark['mOnSurfaceVariant']}")
require("QRadioButton::indicator:unchecked:hover", "background", dark["mHover"])
require("QRadioButton::indicator:unchecked:hover", "border-color", dark["mPrimary"])
require("QRadioButton::indicator:checked", "background", dark["mPrimary"])
require("QRadioButton::indicator:checked", "border-color", dark["mPrimary"])
require("QRadioButton::indicator:checked:hover", "border-color", dark["mOnSurface"])
require("QRadioButton::indicator:unchecked:disabled", "border-color", dark["terminal"]["bright"]["black"])
require("QRadioButton::indicator:checked:disabled", "background", dark["mOnSurfaceVariant"])
for state in ("checked", "checked:disabled"):
    require(f"QRadioButton::indicator:{state}", "image", "url(/etc/calamares/branding/dinx/radio-dot.svg)")

radio_glyph = ET.parse(radio_glyph_path).getroot()
dot = radio_glyph.find(f"{{http://www.w3.org/2000/svg}}circle")
if dot is None or dot.get("fill") != dark["mOnPrimary"] or dot.get("r") != "4":
    sys.exit("Calamares selected radio indicator has no visible dark dot")

glyph = ET.parse(glyph_path).getroot()
svg = "{http://www.w3.org/2000/svg}"
mark = glyph.find(f"{svg}path")
if mark is None or not mark.get("d") or mark.get("stroke") != dark["mOnPrimary"]:
    sys.exit("Calamares checked indicator has no visible dark check mark")

def luminance(color):
    channels = [int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    linear = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in channels]
    return sum(a * b for a, b in zip(linear, (.2126, .7152, .0722)))

def contrast(a, b):
    bright, dim = sorted((luminance(a), luminance(b)), reverse=True)
    return (bright + .05) / (dim + .05)

for name, foreground, background, minimum in (
    ("unchecked border", dark["mOnSurfaceVariant"], dark["mSurfaceVariant"], 3),
    ("checked indicator", dark["mPrimary"], dark["mSurface"], 3),
    ("check mark", dark["mOnPrimary"], dark["mPrimary"], 4.5),
    ("radio dot", dark["mOnPrimary"], dark["mPrimary"], 4.5),
    ("keyboard focus", dark["mPrimary"], dark["mSurface"], 3),
):
    if contrast(foreground, background) < minimum:
        sys.exit(f"Calamares {name} has insufficient contrast")

for selector, properties in rules.items():
    radius = properties.get("border-radius")
    if radius and radius != "0" and not (
        selector in {"QRadioButton::indicator:unchecked", "QRadioButton::indicator:checked"}
        and radius == "11px"
    ):
        sys.exit(f"Calamares {selector} has rounded controls outside the radio indicators")
PY
grep -Fq "        color: \"${dark_token[mSurface]}\"" "$calamares_notes" || fail 'Calamares install guidance does not paint a dark QML surface'
grep -Fq "            color: \"${dark_token[mOnSurface]}\"" "$calamares_notes" || fail 'Calamares install guidance text does not use DINX foreground'
grep -Fq "SidebarBackground: \"${dark_token[mSurfaceVariant]}\"" "$calamares_branding" || fail 'Calamares sidebar does not use DINX panel'
grep -Fq "SidebarText: \"${dark_token[mOnSurfaceVariant]}\"" "$calamares_branding" || fail 'Calamares sidebar text does not use DINX muted text'
grep -Fq "SidebarTextCurrent: \"${dark_token[mOnSurface]}\"" "$calamares_branding" || fail 'Calamares current sidebar text does not use DINX text'
grep -Fq "SidebarBackgroundCurrent: \"${dark_token[mHover]}\"" "$calamares_branding" || fail 'Calamares current sidebar does not use DINX hover'
grep -Fq 'font-family: Noto Sans;' "$calamares" || fail 'Calamares font family is not Noto Sans'
grep -Fq 'font-size: 10pt;' "$calamares" || fail 'Calamares font size is not 10pt'
if grep -Eq '#(31415d|151923|2859a8)' "$calamares"; then
  fail 'Calamares contains an out-of-contract color'
fi
for source in "$dinitui_source" "$dinxpanel_source"; do
  grep -Fq 'ADW_COLOR_SCHEME_FORCE_DARK' "$source" || fail "internal app does not force the DINX dark scheme: $source"
done
grep -Fq "background: ${dark_token[mSurface]}" "$dinitui_source" || fail 'DinitUI output surface does not use DINX background'
grep -Fq "color: ${dark_token[mOnSurface]}" "$dinitui_source" || fail 'DinitUI output text does not use DINX foreground'
grep -Fq "color: ${dark_token[mSecondary]}" "$dinitui_source" || fail 'DinitUI started state does not use DINX secondary'
grep -Fq "color: ${dark_token[terminalYellow]}" "$dinitui_source" || fail 'DinitUI transitional state does not use DINX terminal yellow'
grep -Fq "color: ${dark_token[mError]}" "$dinitui_source" || fail 'DinitUI failed state does not use DINX error'
grep -Fq "color: ${dark_token[mOnSurfaceVariant]}" "$dinitui_source" || fail 'DinitUI stopped state does not use DINX muted text'
grep -Fq "background-color: ${dark_token[mPrimary]}" "$dinitui_source" || fail 'DinitUI action does not use DINX primary'
grep -Fq "color: ${dark_token[mOnPrimary]}" "$dinitui_source" || fail 'DinitUI action text does not use DINX on-primary'
grep -Fq "background-color: ${dark_token[mHover]}" "$dinitui_source" || fail 'DinitUI selection does not use DINX hover'
grep -Fq "border-color: ${dark_token[mOutline]}" "$dinitui_source" || fail 'DinitUI controls do not use DINX outline'
grep -Fq "background: ${dark_token[mSurface]}" "$dinxpanel_source" || fail 'DINXPanel output surface does not use DINX background'
grep -Fq "color: ${dark_token[mOnSurface]}" "$dinxpanel_source" || fail 'DINXPanel output text does not use DINX foreground'
grep -Fq "background-color: ${dark_token[mPrimary]}" "$dinxpanel_source" || fail 'DINXPanel action does not use DINX primary'
grep -Fq "color: ${dark_token[mOnPrimary]}" "$dinxpanel_source" || fail 'DINXPanel action text does not use DINX on-primary'
printf 'dinx_theme_contract session=rediwm appearance_selectable=false stock_gtk_dark_default=true palette=true optional_gtk_package=false qt=true qt_palette=true qt_session_seed=true dconf_scheme=true existing_settings=preserved patchy_darkest=true haruna_dark=true no_pearl=true grub=true calamares=true branding=true wordmark_d_geometry=true ascii_logo=true boot_mark=true\n'
