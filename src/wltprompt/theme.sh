#!/usr/bin/env sh
# Shared theme configuration for wlt_prompt (bash + zsh)
# Define colors, icons, and defaults here so both shells stay in sync.
# Users can override any of these before sourcing.

# --- Colors (xterm-256 indexes) ---
: "${WLT_COLOR_OS:=255}"
: "${WLT_COLOR_PATH:=31}"
: "${WLT_COLOR_GIT_CLEAN:=76}"
: "${WLT_COLOR_GIT_MOD:=178}"
: "${WLT_COLOR_GIT_UNTRACKED:=39}"
: "${WLT_COLOR_GIT_CONFLICT:=196}"
: "${WLT_COLOR_PY:=37}"
: "${WLT_COLOR_OK:=76}"
: "${WLT_COLOR_ERR:=196}"
: "${WLT_BG_INFO:=238}"
: "${WLT_BG_PROMPT:=238}"
: "${WLT_BG_PY:=240}"
: "${WLT_FG_INFO:=255}"
: "${WLT_FG_PY:=255}"
: "${WLT_COLOR_CWD:=255}"
: "${WLT_CWD_BOLD:=1}"

# --- Icons (Nerd Font) as literal glyphs ---
# Ensure a Nerd Font is active in your terminal.
: "${WLT_ICON_OS_DARWIN:=}"
: "${WLT_ICON_OS_LINUX:=}"
: "${WLT_ICON_OS_WINDOWS:=}"
: "${WLT_ICON_PATH:=}"
: "${WLT_ICON_HOME:=}"
: "${WLT_ICON_SEP:=}"
: "${WLT_ICON_GIT:=}"
: "${WLT_ICON_GIT_BRANCH:=}"
: "${WLT_ICON_PY_ENV:=}"
: "${WLT_ICON_PROMPT:=❯}"
: "${WLT_ICON_ROUND_LEFT:=}"
: "${WLT_ICON_ROUND_RIGHT:=}"
