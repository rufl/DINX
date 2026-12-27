#!/bin/sh
# Exercise the installed executable's GTK UI calls, not translation source text.
set -eu
binary=${1:?usage: test-runtime-i18n.sh /path/to/installed/usr/bin/7zipl}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

cc -std=c11 -shared -fPIC -o "$tmp/capture.so" -x c - $(pkg-config --cflags --libs gtk4) -ldl <<'C'
#define _GNU_SOURCE
#include <dlfcn.h>
#include <gtk/gtk.h>
#include <stdio.h>

GMenuItem *g_menu_item_new(const char *label, const char *action) {
    GMenuItem *(*next)(const char *, const char *) = dlsym(RTLD_NEXT, "g_menu_item_new");
    fprintf(stderr, "MENU|%s\n", label ? label : "");
    return next(label, action);
}
void g_menu_append_submenu(GMenu *menu, const char *label, GMenuModel *submenu) {
    void (*next)(GMenu *, const char *, GMenuModel *) = dlsym(RTLD_NEXT, "g_menu_append_submenu");
    fprintf(stderr, "SUBMENU|%s\n", label ? label : "");
    next(menu, label, submenu);
}
GtkWidget *gtk_label_new(const char *text) {
    GtkWidget *(*next)(const char *) = dlsym(RTLD_NEXT, "gtk_label_new");
    fprintf(stderr, "LABEL|%s\n", text ? text : "");
    return next(text);
}
GtkColumnViewColumn *gtk_column_view_column_new(const char *title, GtkListItemFactory *factory) {
    GtkColumnViewColumn *(*next)(const char *, GtkListItemFactory *) = dlsym(RTLD_NEXT, "gtk_column_view_column_new");
    fprintf(stderr, "COLUMN|%s\n", title ? title : "");
    return next(title, factory);
}
C

assert_seen() {
    if ! grep -Fxq -- "$2" "$1"; then
        printf 'missing rendered GTK label: %s\n' "$2" >&2
        exit 1
    fi
}
run_case() {
    case_name=$1 language=$2 system_lang=$3 expected_menu=$4 expected_toolbar=$5 expected_file=$6 override=${7-} action=${8-} expected_tab=${9-}
    mkdir -p "$tmp/$case_name/home" "$tmp/$case_name/config"
    env -u LC_ALL -u LC_MESSAGES -u LANGUAGE -u DINX_FIRST_RUN_LANGUAGE \
        HOME="$tmp/$case_name/home" XDG_CONFIG_HOME="$tmp/$case_name/config" \
        GSETTINGS_BACKEND=memory GTK_THEME=Adwaita:dark SZL_SCREENSHOT_ACTION="$action" \
        LANG="$system_lang" LANGUAGE="$override" DINX_FIRST_RUN_LANGUAGE="$language" LD_PRELOAD="$tmp/capture.so" \
        xvfb-run -a "$binary" --profile "$tmp/$case_name/config/7zipl" \
        --screenshot "$tmp/$case_name/window.png" >"$tmp/$case_name/log" 2>&1
    test -s "$tmp/$case_name/window.png"
    assert_seen "$tmp/$case_name/log" "SUBMENU|$expected_menu"
    assert_seen "$tmp/$case_name/log" "LABEL|$expected_toolbar"
    assert_seen "$tmp/$case_name/log" "MENU|$expected_file"
    case "$expected_menu" in
        _Arquivo) expected_column=Arquivos ;;
        _Ficheiro) expected_column=Ficheiros ;;
        _Archivo) expected_column=Archivos ;;
        _File) expected_column=Files ;;
    esac
    assert_seen "$tmp/$case_name/log" "COLUMN|$expected_column"
    if [ -n "$expected_tab" ]; then
        assert_seen "$tmp/$case_name/log" "LABEL|$expected_tab"
    fi
    printf '%s: installed GUI labels and screenshot OK\n' "$case_name"
}

run_case pt-BR pt-BR C _Arquivo Adicionar '_Excluir'
run_case pt-PT pt-PT pt_BR.UTF-8 _Ficheiro Adicionar '_Eliminar'
run_case es es pt_BR.UTF-8 _Archivo Añadir '_Eliminar'
run_case en en-US pt_BR.UTF-8 _File Add '_Delete'
run_case fallback fr pt_BR.UTF-8 _File Add '_Delete'
# No first-run setting: a user's LANGUAGE override must beat the system locale.
run_case language-override '' pt_BR.UTF-8 _Archivo Añadir '_Eliminar' es
run_case locale-only '' es_ES.UTF-8 _Archivo Añadir '_Eliminar'
run_case options-pt-BR pt-BR C _Arquivo Adicionar '_Excluir' '' win.options Sistema
run_case options-pt-PT pt-PT C _Ficheiro Adicionar '_Eliminar' '' win.options Definições
run_case options-es es C _Archivo Añadir '_Eliminar' '' win.options Configuración
