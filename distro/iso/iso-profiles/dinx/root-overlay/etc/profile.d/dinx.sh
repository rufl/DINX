#!/bin/sh
# SPDX-FileCopyrightText: 2026 DINX Contributors
# SPDX-License-Identifier: Apache-2.0
export LANG="${LANG:-en_US.UTF-8}"
export LC_ALL="${LC_ALL:-$LANG}"
export LC_MESSAGES="${LC_MESSAGES:-$LANG}"
session_env=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/dinx-session.env
if [ -r "$session_env" ]; then
  . "$session_env"
fi
unset session_env
export SHELL=/bin/fish
export TERMINAL="${TERMINAL:-rediwm-terminal}"
export EDITOR="${EDITOR:-nano}"
export VISUAL="${VISUAL:-$EDITOR}"
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-river}"
export DINX_COLOR_SCHEME="${DINX_COLOR_SCHEME:-dark}"
export QT_QPA_PLATFORMTHEME=qt6ct
export QT_STYLE_OVERRIDE=Fusion
export XCURSOR_THEME="${XCURSOR_THEME:-Adwaita}"
export XCURSOR_SIZE="${XCURSOR_SIZE:-24}"
export REDIWM_ICON_THEME="${REDIWM_ICON_THEME:-MoreWaita}"
export XDG_DATA_DIRS="/usr/local/share:/usr/share${XDG_DATA_DIRS:+:$XDG_DATA_DIRS}"
