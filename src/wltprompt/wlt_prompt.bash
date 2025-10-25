#!/usr/bin/env bash
# Minimal left-only bash prompt with Nerd Font icons
# Sections: OS icon • path • git • python env

# Locate script dir and source shared theme/helpers if available
__wlt_dir() { cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P; }
WLT_PROMPT_DIR="$(__wlt_dir)"
if [[ -r "$WLT_PROMPT_DIR/theme.sh" ]]; then
  # shellcheck disable=SC1091
  . "$WLT_PROMPT_DIR/theme.sh"
fi
if [[ -r "$WLT_PROMPT_DIR/shared.sh" ]]; then
  # shellcheck disable=SC1091
  . "$WLT_PROMPT_DIR/shared.sh"
fi

# ---- Config (fallbacks if theme not sourced) ----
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

# Icons (Nerd Font) — fallback if theme not sourced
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

# ---- Color helpers ----
__wlt_fg() { printf '\[%b\]' "\e[38;5;${1}m"; }
__wlt_bg() { printf '\[%b\]' "\e[48;5;${1}m"; }
__wlt_bold_on() { printf '\[%b\]' "\e[1m"; }
__wlt_bold_off() { printf '\[%b\]' "\e[22m"; }
# Resets
__wlt_fg_reset() { printf '\[%b\]' "\e[39m"; }   # reset only foreground
__wlt_bg_reset() { printf '\[%b\]' "\e[49m"; }   # reset only background
__wlt_reset_all() { printf '\[%b\]' "\e[0m"; }

# ---- Segments ----
__wlt_capsule() {
  local content="$1" bg="${2:-$WLT_BG_INFO}" fg="${3:-$WLT_FG_INFO}"
  printf "%s%s%s" "$(__wlt_fg "$bg")" "$WLT_ICON_ROUND_LEFT" "$(__wlt_reset_all)"
  printf "%s %s %s" "$(__wlt_bg "$bg")$(__wlt_fg "$fg")" "$content" "$(__wlt_bg_reset)"
  printf "%s%s%s" "$(__wlt_fg "$bg")" "$WLT_ICON_ROUND_RIGHT" "$(__wlt_reset_all)"
}

__wlt_os_icon() {
  local u
  u=$(uname -s 2>/dev/null || printf unknown)
  case "$u" in
    Darwin) printf "%s%s%s" "$(__wlt_fg "$WLT_COLOR_OS")" "$WLT_ICON_OS_DARWIN" "$(__wlt_fg_reset)" ;;
    Linux)  printf "%s%s%s" "$(__wlt_fg "$WLT_COLOR_OS")" "$WLT_ICON_OS_LINUX"  "$(__wlt_fg_reset)" ;;
    MINGW*|MSYS*|CYGWIN*) printf "%s%s%s" "$(__wlt_fg "$WLT_COLOR_OS")" "$WLT_ICON_OS_WINDOWS" "$(__wlt_fg_reset)" ;;
    *)      printf "%s%s%s" "$(__wlt_fg "$WLT_COLOR_OS")" "$WLT_ICON_OS_LINUX"  "$(__wlt_fg_reset)" ;;
  esac
}

__wlt_path() {
  local full full_disp cwd head icon
  full=$(pwd 2>/dev/null || printf ".")
  # Display path with ~ shorthand
  if [[ -n "$HOME" && "$full" == "$HOME"* ]]; then
    full_disp="~${full#"$HOME"}"
  else
    full_disp="$full"
  fi

  # Choose icon
  if [[ "$full" == "$HOME" ]]; then
    icon="$WLT_ICON_HOME"
  else
    icon="$WLT_ICON_PATH"
  fi

  # Split head and cwd for display
  if [[ "$full_disp" == "/" ]]; then
    head=""; cwd="/"
  elif [[ "$full_disp" == "~" ]]; then
    head=""; cwd="~"
  else
    head=${full_disp%/*}
    cwd=${full_disp##*/}
    # If no slash was present, head becomes full; normalize
    [[ "$head" == "$full_disp" ]] && head=""
  fi

  local cwd_fmt
  if [[ "$WLT_CWD_BOLD" == "1" ]]; then
    cwd_fmt="$(__wlt_bold_on)$(__wlt_fg "$WLT_COLOR_CWD")${cwd}$(__wlt_fg_reset)$(__wlt_bold_off)"
  else
    cwd_fmt="$(__wlt_fg "$WLT_COLOR_CWD")${cwd}$(__wlt_fg_reset)"
  fi

  if [[ -n "$head" ]]; then
    printf "%s%s%s %s/%s" "$(__wlt_fg "$WLT_COLOR_PATH")" "$icon" "$(__wlt_fg_reset)" "$(__wlt_fg "$WLT_COLOR_PATH")$head$(__wlt_fg_reset)" "$cwd_fmt"
  else
    printf "%s%s%s %s" "$(__wlt_fg "$WLT_COLOR_PATH")" "$icon" "$(__wlt_fg_reset)" "$cwd_fmt"
  fi
}

__wlt_git_info() {
  git rev-parse --is-inside-work-tree &>/dev/null || return 0

  local parts=""
  local branch ahead behind staged unstaged untracked conflicted
  if declare -F wltp_git_info >/dev/null 2>&1; then
    IFS=$'\t' read -r branch ahead behind staged unstaged untracked conflicted < <(wltp_git_info) || return 0
  else
    # Fallback local logic if shared helper not available
    local st_out counts
    branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null || git describe --tags --always 2>/dev/null)
    ahead=0; behind=0
    if git rev-parse --abbrev-ref --symbolic-full-name @{u} &>/dev/null; then
      counts=$(git rev-list --left-right --count @{u}...HEAD 2>/dev/null || printf "0\t0")
      behind=${counts%%[[:space:]]*}; ahead=${counts##*[[:space:]]}
      [[ -n "$behind" ]] || behind=0
      [[ -n "$ahead"  ]] || ahead=0
    fi
    st_out=$(git status --porcelain 2>/dev/null)
    untracked=$(printf "%s" "$st_out" | grep -E '^\?\? ' | wc -l | tr -d '[:space:]')
    staged=$(printf   "%s" "$st_out" | grep -E '^[AMDRC]'   | wc -l | tr -d '[:space:]')
    unstaged=$(printf "%s" "$st_out" | grep -E '^.[MD]'     | wc -l | tr -d '[:space:]')
    conflicted=$(printf "%s" "$st_out" | grep -E '^UU '      | wc -l | tr -d '[:space:]')
  fi

  parts+="$(__wlt_fg "$WLT_COLOR_GIT_CLEAN")$WLT_ICON_GIT$(__wlt_fg_reset) "
  parts+="$(__wlt_fg "$WLT_COLOR_GIT_CLEAN")$WLT_ICON_GIT_BRANCH$(__wlt_fg_reset) ${branch}"
  if (( behind > 0 )); then parts+=" $(__wlt_fg "$WLT_COLOR_GIT_CLEAN")⇣${behind}$(__wlt_fg_reset)"; fi
  if (( ahead  > 0 )); then parts+=" $(__wlt_fg "$WLT_COLOR_GIT_CLEAN")⇡${ahead}$(__wlt_fg_reset)"; fi
  if (( staged > 0 )); then parts+=" $(__wlt_fg "$WLT_COLOR_GIT_MOD")+${staged}$(__wlt_fg_reset)"; fi
  if (( unstaged > 0 )); then parts+=" $(__wlt_fg "$WLT_COLOR_GIT_MOD")!${unstaged}$(__wlt_fg_reset)"; fi
  if (( untracked > 0 )); then parts+=" $(__wlt_fg "$WLT_COLOR_GIT_UNTRACKED")?${untracked}$(__wlt_fg_reset)"; fi
  if (( conflicted > 0 )); then parts+=" $(__wlt_fg "$WLT_COLOR_GIT_CONFLICT")~${conflicted}$(__wlt_fg_reset)"; fi

  printf "%s" "$parts"
}

__wlt_pyenv() {
  local name=""
  if declare -F wltp_pyenv_name >/dev/null 2>&1; then
    name=$(wltp_pyenv_name || true)
  else
    if [[ -n "${VIRTUAL_ENV:-}" ]]; then
      local base
      base=$(basename -- "$VIRTUAL_ENV")
      if [[ "$base" == "venv" || "$base" == ".venv" ]]; then
        name=$(basename -- "$(dirname -- "$VIRTUAL_ENV")")
      else
        name="$base"
      fi
    elif [[ -n "${CONDA_DEFAULT_ENV:-}" ]]; then
      name="$CONDA_DEFAULT_ENV"
    elif command -v pyenv >/dev/null 2>&1; then
      local v
      v=$(pyenv version-name 2>/dev/null)
      if [[ -n "$v" && "$v" != "system" ]]; then
        name="$v"
      fi
    fi
  fi
  [[ -n "$name" ]] || return 0
  printf "%s %s" "$(__wlt_fg "$WLT_COLOR_PY")$WLT_ICON_PY_ENV$(__wlt_fg_reset)" "$name"
}

__wlt_status_symbol() {
  local last=$1
  if [[ $last -eq 0 ]]; then
    printf "%s%s%s" "$(__wlt_fg "$WLT_COLOR_OK")" "$WLT_ICON_PROMPT" "$(__wlt_fg_reset)"
  else
    printf "%s%s%s" "$(__wlt_fg "$WLT_COLOR_ERR")" "$WLT_ICON_PROMPT" "$(__wlt_fg_reset)"
  fi
}

# Build PS1 on each prompt
__wlt_build_prompt() {
  local last_status=$?
  local sep="$(__wlt_fg "$WLT_FG_INFO")$WLT_ICON_SEP$(__wlt_fg_reset)"
  local seg_os seg_path seg_git seg_py left
  seg_os="$(__wlt_os_icon)"
  seg_path="$(__wlt_path)"
  if git rev-parse --is-inside-work-tree &>/dev/null; then
    seg_git="$(__wlt_git_info)"
  else
    seg_git=""
  fi
  seg_py="$(__wlt_pyenv)"

  left="$seg_os $sep $seg_path"
  [[ -n "$seg_git" ]] && left+=" $sep $seg_git"

  # Two-line prompt: separate capsules for base and python env
  local top bottom
  top="$(__wlt_capsule "$left")"
  if [[ -n "$seg_py" ]]; then
    top+=" $(__wlt_capsule "$seg_py" "$WLT_BG_PY" "$WLT_FG_PY")"
  fi

  bottom=" $(__wlt_status_symbol "$last_status") "

  # Final PS1 with newline
  PS1="${top}\n${bottom}"
}

# Public API: enable the prompt in bash
wlt_prompt::enable() {
  # Avoid duplicate installation
  if [[ "${PROMPT_COMMAND:-}" == *"__wlt_build_prompt"* ]]; then
    return 0
  fi
  # Prepend our builder to PROMPT_COMMAND so $? is from last command
  if [[ -n "${PROMPT_COMMAND:-}" ]]; then
    PROMPT_COMMAND="__wlt_build_prompt; ${PROMPT_COMMAND}"
  else
    PROMPT_COMMAND="__wlt_build_prompt"
  fi
}

# Auto-enable if sourced in bash (not subshell executing)
if [[ -n "$BASH_VERSION" ]] && [[ "${BASH_SOURCE[0]}" != "$0" ]]; then
  wlt_prompt::enable
fi
