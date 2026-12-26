#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
repo_root=$(cd -- "$script_dir/.." && pwd -P)
wrapper="$repo_root/scripts/iso-tools/mksquashfs"

fail() {
  printf 'check_dinx_compression: %s\n' "$*" >&2
  exit 1
}

[[ -x "$wrapper" ]] || fail "compression wrapper is missing or not executable: $wrapper"
for required in \
  '-comp xz' \
  '-Xbcj x86' \
  '-Xdict-size 1M' \
  '-processors 4' \
  '-b 1M' \
  "'usr/src/linux*'" \
  "'var/cache/pacman/pkg/*'" \
  "'var/log/*'" \
  'strip_documentation()' \
  'strip_build_metadata()' \
  'usr/bin/msgfmt' \
  'usr/lib/gettext' \
  'usr/share/gettext' \
  'usr/share/gtk-4.0/valgrind' \
  'compile_dconf_database()' \
  'strip_python_bytecode()' \
  'trim_i18n_locales()' \
  'trim_icon_variants()' \
  'strip_static_libs()' \
  'usr/share/man' \
  'usr/share/gtk-doc' \
  'usr/share/gir-1.0'; do
  grep -Fq -- "$required" "$wrapper" || fail "compression wrapper is missing: $required"
done

work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
args_file="$work_dir/args"
fake="$work_dir/mksquashfs"
cat > "$fake" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$@" > "$DINX_COMPRESSION_ARGS"
EOF
chmod +x "$fake"

fixture_root="$work_dir/rootfs"
mkdir -p "$fixture_root/usr/share/doc/demo" "$fixture_root/usr/share/man/man1" \
  "$fixture_root/usr/include/ghostty/vt" "$fixture_root/usr/include/gtk-4.0" \
  "$fixture_root/usr/share/gir-1.0" "$fixture_root/usr/lib/cmake/demo" \
  "$fixture_root/usr/lib/pkgconfig" "$fixture_root/usr/share/vala" \
  "$fixture_root/usr/share/aclocal" \
  "$fixture_root/usr/lib/python3.14/__pycache__" "$fixture_root/usr/lib/python3.14/idlelib" \
  "$fixture_root/usr/share/i18n/locales" "$fixture_root/usr/share/i18n/charmaps" \
  "$fixture_root/usr/share/icons/MoreWaita" "$fixture_root/usr/share/icons/breeze-dark" \
  "$fixture_root/usr/share/icons/breeze" "$fixture_root/usr/share/icons/Adwaita/cursors" \
  "$fixture_root/usr/share/icons/AdwaitaLegacy" "$fixture_root/usr/share/icons/hicolor/512x512/apps" \
  "$fixture_root/usr/share/icons/default" "$fixture_root/usr/share/imlib2/data/fonts" \
  "$fixture_root/usr/share/fonts/dinx-noto-latin" "$fixture_root/usr/share/fonts/Adwaita" \
  "$fixture_root/opt/app/fonts" \
  "$fixture_root/usr/lib/python3.14/config-3.14-x86_64-linux-gnu" \
  "$fixture_root/usr/lib/gettext" "$fixture_root/usr/lib/python3.14/Tools/i18n" \
  "$fixture_root/usr/share/gettext" "$fixture_root/usr/share/gettext-1.0/its" \
  "$fixture_root/usr/share/emacs/site-lisp" \
  "$fixture_root/usr/share/gtk-4.0/valgrind" \
  "$fixture_root/usr/share/bash-completion/completions" \
  "$fixture_root/usr/bin"
printf 'build-only message compiler\n' > "$fixture_root/usr/bin/msgfmt"
printf 'runtime gettext\n' > "$fixture_root/usr/bin/gettext"
printf 'build-only GTK builder\n' > "$fixture_root/usr/bin/gtk4-builder-tool"
printf 'build-only gettext library\n' > "$fixture_root/usr/lib/libgettextlib-1.0.so"
printf 'build-only gettext metadata\n' > "$fixture_root/usr/share/gettext/ABOUT-NLS"
printf 'build-only gettext ITS\n' > "$fixture_root/usr/share/gettext-1.0/its/gtkbuilder.its"
printf 'build-only Emacs mode\n' > "$fixture_root/usr/share/emacs/site-lisp/po-mode.el"
printf 'build-only Python tool\n' > "$fixture_root/usr/lib/python3.14/Tools/i18n/pygettext.py"
printf 'build-only GTK valgrind data\n' > "$fixture_root/usr/share/gtk-4.0/valgrind/gtk.supp"
printf 'build-only completion\n' > "$fixture_root/usr/share/bash-completion/completions/gtk4-builder-tool"
printf 'build-only GTK render tool\n' > "$fixture_root/usr/bin/gtk4-rendernode-tool"
printf 'build-only extractor\n' > "$fixture_root/usr/bin/xgettext"
printf 'license\n' > "$fixture_root/usr/share/doc/demo/LICENSE"
printf 'runtime-irrelevant documentation\n' > "$fixture_root/usr/share/doc/demo/README"
printf 'manual\n' > "$fixture_root/usr/share/man/man1/demo.1"
# Translations are runtime payloads, including the pt catalog used by pt-PT.
for language in pt_BR pt es; do
  mkdir -p "$fixture_root/usr/share/locale/$language/LC_MESSAGES"
  for application in krita inkscape; do
    printf 'runtime translation\n' > "$fixture_root/usr/share/locale/$language/LC_MESSAGES/$application.mo"
  done
done
printf 'vt header required by the Deetty build contract\n' > "$fixture_root/usr/include/ghostty/vt.h"
printf 'nested vt header\n' > "$fixture_root/usr/include/ghostty/vt/grid.h"
printf 'build-only header\n' > "$fixture_root/usr/include/gtk-4.0/gtk.h"
printf 'build-only introspection source\n' > "$fixture_root/usr/share/gir-1.0/Gtk-4.0.gir"
printf 'build-only cmake config\n' > "$fixture_root/usr/lib/cmake/demo/demo.cmake"
printf 'build-only pkg-config record\n' > "$fixture_root/usr/lib/pkgconfig/demo.pc"
printf 'build-only vala binding\n' > "$fixture_root/usr/share/vala/demo.vapi"
printf 'build-only aclocal macro\n' > "$fixture_root/usr/share/aclocal/demo.m4"
printf 'bytecode\n' > "$fixture_root/usr/lib/python3.14/__pycache__/demo.pyc"
for locale in en_US pt_BR fr_FR de_DE nl_NL da_DK pt_PT es_ES it_IT en_GB uk_UA ja_JP zh_CN zh_TW ru_RU; do
  printf 'locale\n' > "$fixture_root/usr/share/i18n/locales/$locale"
done
printf 'charmap\n' > "$fixture_root/usr/share/i18n/charmaps/UTF-8.gz"
printf 'charmap\n' > "$fixture_root/usr/share/i18n/charmaps/IBM437.gz"
printf 'embedded Breeze resource library\n' > "$fixture_root/usr/lib/libKF6BreezeIcons.so.6.33.0"
ln -s libKF6BreezeIcons.so.6.33.0 "$fixture_root/usr/lib/libKF6BreezeIcons.so.6"
for theme in MoreWaita breeze breeze-dark Adwaita AdwaitaLegacy hicolor default; do
  printf 'theme metadata\n' > "$fixture_root/usr/share/icons/$theme/index.theme"
done
printf 'cursor\n' > "$fixture_root/usr/share/icons/Adwaita/cursors/left_ptr"
printf 'official app icon\n' > "$fixture_root/usr/share/icons/hicolor/512x512/apps/patchy.png"
for font in cinema grunge morpheus notepad; do
  printf 'sample font\n' > "$fixture_root/usr/share/imlib2/data/fonts/$font.ttf"
done
printf 'selected font\n' > "$fixture_root/usr/share/fonts/dinx-noto-latin/NotoSans-Regular.ttf"
printf 'fallback font\n' > "$fixture_root/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf"
printf 'private font\n' > "$fixture_root/opt/app/fonts/grunge.ttf"
printf 'static\n' > "$fixture_root/usr/lib/libdemo.a"
printf 'build config\n' > "$fixture_root/usr/lib/python3.14/config-3.14-x86_64-linux-gnu/Makefile"
DINX_MKSQUASHFS_REAL="$fake" \
DINX_COMPRESSION_ARGS="$args_file" \
  "$wrapper" "$fixture_root" "$work_dir/fixture.img"
[[ ! -e "$fixture_root/usr/share/doc" ]] \
  || fail 'documentation directory remains in the final filesystem'
[[ ! -e "$fixture_root/usr/share/man" ]] \
  || fail 'manual pages remain in the final filesystem'
for language in pt_BR pt es; do
  for application in krita inkscape; do
    [[ -s "$fixture_root/usr/share/locale/$language/LC_MESSAGES/$application.mo" ]] \
      || fail "$application runtime catalog was stripped: $language"
  done
done
for build_metadata in usr/share/gir-1.0 usr/lib/cmake usr/lib/pkgconfig usr/share/vala usr/share/aclocal; do
  [[ ! -e "$fixture_root/$build_metadata" ]] \
    || fail "build-only metadata remains in the final filesystem: $build_metadata"
done
[[ ! -e "$fixture_root/usr/include/gtk-4.0" ]] \
  || fail 'build-only headers remain in the final filesystem'
[[ -f "$fixture_root/usr/include/ghostty/vt.h" \
   && -f "$fixture_root/usr/include/ghostty/vt/grid.h" ]] \
  || fail 'the ghostty VT headers required by the Deetty build contract were stripped'
[[ ! -e "$fixture_root/usr/lib/python3.14/__pycache__" \
   && ! -e "$fixture_root/usr/lib/python3.14/idlelib" ]] \
  || fail 'Python bytecode/idle payloads remain in the final filesystem'
for locale in en_US pt_BR fr_FR de_DE nl_NL da_DK pt_PT es_ES it_IT en_GB uk_UA ja_JP zh_CN zh_TW; do
  [[ -f "$fixture_root/usr/share/i18n/locales/$locale" ]] \
    || fail "EuroOffice locale was removed: $locale"
done
[[ ! -e "$fixture_root/usr/share/i18n/locales/ru_RU" \
   && -f "$fixture_root/usr/share/i18n/charmaps/UTF-8.gz" \
   && ! -e "$fixture_root/usr/share/i18n/charmaps/IBM437.gz" ]] \
  || fail 'glibc i18n trim did not keep EuroOffice locales and UTF-8 charmaps'
[[ ! -e "$fixture_root/usr/share/icons/breeze-dark" \
   && ! -e "$fixture_root/usr/share/icons/breeze" \
   && -s "$fixture_root/usr/lib/libKF6BreezeIcons.so.6" ]] \
  || fail 'duplicate Breeze themes remain or the embedded runtime library was removed'
for theme in MoreWaita Adwaita AdwaitaLegacy hicolor default; do
  [[ -s "$fixture_root/usr/share/icons/$theme/index.theme" ]] \
    || fail "selected/inherited icon or cursor theme was removed: $theme"
done
[[ -s "$fixture_root/usr/share/icons/Adwaita/cursors/left_ptr" \
   && -s "$fixture_root/usr/share/icons/hicolor/512x512/apps/patchy.png" ]] \
  || fail 'cursor or authentic application icon was removed'
for font in cinema grunge morpheus; do
  [[ ! -e "$fixture_root/usr/share/imlib2/data/fonts/$font.ttf" ]] \
    || fail "unused decorative sample font remains: $font"
done
for font in usr/share/imlib2/data/fonts/notepad.ttf \
  usr/share/fonts/dinx-noto-latin/NotoSans-Regular.ttf \
  usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf opt/app/fonts/grunge.ttf; do
  [[ -s "$fixture_root/$font" ]] || fail "runtime font was removed: $font"
done

# Without the embedded library, never remove the remaining filesystem fallback.
fallback_root="$work_dir/fallback-root"
mkdir -p "$fallback_root/usr/share/icons/breeze" "$fallback_root/usr/share/icons/breeze-dark"
printf 'fallback metadata\n' > "$fallback_root/usr/share/icons/breeze/index.theme"
DINX_MKSQUASHFS_REAL="$fake" DINX_COMPRESSION_ARGS="$args_file" \
  "$wrapper" "$fallback_root" "$work_dir/fallback.img"
[[ -s "$fallback_root/usr/share/icons/breeze/index.theme" \
   && ! -e "$fallback_root/usr/share/icons/breeze-dark" ]] \
  || fail 'filesystem Breeze fallback was removed without an embedded library'
[[ ! -e "$fixture_root/usr/lib/libdemo.a" \
   && ! -e "$fixture_root/usr/lib/python3.14/config-3.14-x86_64-linux-gnu" ]] \
  || fail 'static archives or Python build configuration remain in the final filesystem'
[[ ! -e "$fixture_root/usr/bin/xgettext" \
   && ! -e "$fixture_root/usr/bin/gtk4-rendernode-tool" \
   && ! -e "$fixture_root/usr/bin/msgfmt" \
   && ! -e "$fixture_root/usr/bin/gtk4-builder-tool" \
   && ! -e "$fixture_root/usr/lib/gettext" \
   && ! -e "$fixture_root/usr/lib/libgettextlib-1.0.so" \
   && ! -e "$fixture_root/usr/share/gettext" \
   && ! -e "$fixture_root/usr/share/gettext-1.0" \
   && ! -e "$fixture_root/usr/share/emacs" \
   && ! -e "$fixture_root/usr/share/gtk-4.0/valgrind" \
   && ! -e "$fixture_root/usr/lib/python3.14/Tools" \
   && ! -e "$fixture_root/usr/share/bash-completion/completions/gtk4-builder-tool" \
   && -f "$fixture_root/usr/bin/gettext" ]] \
  || fail 'build-only gettext/GTK/Python payload remains or runtime gettext was removed'

# The system dconf default must be compiled for freedesktop consumers to see it:
# the egui Craft apps and libadwaita/GTK apps fall back to light when the portal
# reports no color-scheme preference, and the overlay keyfiles are inert until
# dconf compiles them. The functional check needs dconf, which the builder
# manifest requires; keep it conditional so this contract still runs where dconf
# is absent.
theme_overlay="$repo_root/distro/iso/iso-profiles/dinx/root-overlay/etc/dconf"
grep -Fqx 'system-db:local' "$theme_overlay/profile/user" \
  || fail 'the dconf user profile does not include the system database'
grep -Fq "color-scheme='prefer-dark'" "$theme_overlay/db/local.d/99-dinx-dark" \
  || fail 'the seeded system dconf default does not select the dark color scheme'
if command -v dconf >/dev/null 2>&1; then
  dconf_fixture="$work_dir/dconf-root"
  mkdir -p "$dconf_fixture/etc/dconf/db"
  cp -a "$theme_overlay/db/local.d" "$dconf_fixture/etc/dconf/db/"
  mkdir -p "$dconf_fixture/etc/dconf/profile"
  cp -a "$theme_overlay/profile/user" "$dconf_fixture/etc/dconf/profile/"
  DINX_MKSQUASHFS_REAL="$fake" \
  DINX_COMPRESSION_ARGS="$args_file" \
    "$wrapper" "$dconf_fixture" "$work_dir/dconf.img"
  [[ -s "$dconf_fixture/etc/dconf/db/local" ]] \
    || fail 'the system dconf database was not compiled for the final filesystem'
  [[ "$(stat -c '%a' "$dconf_fixture/etc/dconf/db/local")" == 644 ]] \
    || fail 'the compiled system dconf database is not world-readable'
  grep -aq "prefer-dark" "$dconf_fixture/etc/dconf/db/local" \
    || fail 'the compiled dconf database does not carry the dark color-scheme default'
else
  printf '%s\n' 'dinx_compression_contract: dconf unavailable, skipping the compiled-database functional check'
fi

DINX_MKSQUASHFS_REAL="$fake" \
DINX_COMPRESSION_ARGS="$args_file" \
  "$wrapper" rootfs.img output.img -processors 4 \
  -comp=zstd -b=128K -Xbcj=arm -Xcompression-level=1 -Xdict-size=64K \
  -wildcards -e old-exclude

guard_output=''
if guard_output=$(DINX_MKSQUASHFS_REAL="$wrapper" "$wrapper" rootfs.img output.img 2>&1); then
  guard_status=0
else
  guard_status=$?
fi
[[ "$guard_status" -eq 125 ]] || fail 'wrapper did not reject self-recursion'
grep -Fq 'real binary resolves to the wrapper itself' <<<"$guard_output" \
  || fail 'wrapper self-recursion diagnostic is missing'


expected=$(cat <<'EOF'
rootfs.img
output.img
-processors
4
-wildcards
-e
old-exclude
-comp
xz
-Xbcj
x86
-b
1M
-Xdict-size
1M
-processors
4
-wildcards
-e
usr/src/linux*
var/cache/pacman/pkg/*
var/log/*
EOF
)
actual=$(cat "$args_file")
[[ "$actual" == "$expected" ]] || {
  printf 'expected arguments:\n%s\nactual arguments:\n%s\n' "$expected" "$actual" >&2
  fail 'wrapper did not enforce the deterministic compression arguments'
}

printf 'dinx_compression_contract compression=xz bcj=x86 block=1M dict=1M processors=4 excludes=kernel-source+pacman-cache+logs override_safe=true\n'
