#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
helper="$root/distro/iso/iso-profiles/dinx/root-overlay/usr/local/libexec/dinx-app-env"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/config/dinx" "$tmp/config/gtk-4.0"
probe() {
  env -u GTK_THEME -u LANGUAGE -u LC_ALL HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" \
    ADW_COLOR_SCHEME_FORCE_DARK=1 sh -c '. "$1"; printf "%s|%s|%s|%s|%s\n" "$DINX_COLOR_SCHEME" "$GTK_APPLICATION_PREFER_DARK_THEME" "$GTK_THEME" "${ADW_COLOR_SCHEME_FORCE_DARK:-unset}" "${LANGUAGE:-}"' sh "$helper"
}
[[ $(probe) == 'dark|1|adw-gtk3-dark|unset|' ]]
for language in pt-BR pt-PT es; do
  case $language in
    pt-BR) gettext='pt_BR:pt:pt_PT:en' ;;
    pt-PT) gettext='pt_PT:pt:pt_BR:en' ;;
    es) gettext='es:en' ;;
  esac
  for variant in light dark; do
    jq -n --arg language "$language" --arg variant "$variant" '{language:$language,variant:$variant}' >"$tmp/config/dinx/appearance.json"
    if [[ $variant == light ]]; then
      [[ $(probe) == "light|0|adw-gtk3|unset|$gettext" ]]
    else
      [[ $(probe) == "dark|1|adw-gtk3-dark|unset|$gettext" ]]
    fi
  done
done
printf '{"variant":"light"}\n' >"$tmp/config/dinx/appearance.json"
result=$(env HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" GTK_THEME=UserTheme sh -c '. "$1"; printf "%s" "$GTK_THEME"' sh "$helper")
[[ $result == UserTheme ]]
printf '[Settings]\ngtk-theme-name=CustomPalette\n' >"$tmp/config/gtk-4.0/settings.ini"
[[ $(probe) == 'light|0|CustomPalette|unset|' ]]
rm "$tmp/config/gtk-4.0/settings.ini"
for invalid in '{"variant":"unknown"}' '{broken'; do
  printf '%s\n' "$invalid" >"$tmp/config/dinx/appearance.json"
  [[ $(probe) == 'dark|1|adw-gtk3-dark|unset|' ]]
done
printf 'App theme smoke: light/dark, locale, explicit overrides and invalid preferences PASS\n'
