# DINX shell defaults are deliberately small so recovery TTYs remain usable.
# Fish is the DINX login shell; keep this POSIX fallback for recovery and non-Fish callers.
export SHELL=/bin/fish
export TERMINAL="${TERMINAL:-qhostty}"
export EDITOR="${EDITOR:-dintor}"
export VISUAL="${VISUAL:-$EDITOR}"
export XDG_CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-river}"
export DINX_COLOR_SCHEME=dark
export DINTOR_THEME=prefer-dark
export QT_QPA_PLATFORMTHEME=qt6ct
export QT_STYLE_OVERRIDE=Fusion
export XCURSOR_THEME="${XCURSOR_THEME:-phinger-cursors-light}"
export XCURSOR_SIZE="${XCURSOR_SIZE:-24}"
