#!/usr/bin/env zsh
# Minimal left-only zsh prompt with Nerd Font icons
# Sections: OS icon • path • git • python env

emulate -L zsh
setopt prompt_subst

# Try to source shared theme and helpers if present (relative to this file)
typeset -g WLT_PROMPT_DIR=${0:A:h}
[[ -r $WLT_PROMPT_DIR/theme.sh ]] && source $WLT_PROMPT_DIR/theme.sh
[[ -r $WLT_PROMPT_DIR/shared.sh ]] && source $WLT_PROMPT_DIR/shared.sh

# --- Config (edit to taste) ---
# Colors (xterm-256 indexes) derived from your P10K config
typeset -g WLT_COLOR_OS=${WLT_COLOR_OS:-255}
typeset -g WLT_COLOR_PATH=${WLT_COLOR_PATH:-31}
typeset -g WLT_COLOR_GIT_CLEAN=${WLT_COLOR_GIT_CLEAN:-76}
typeset -g WLT_COLOR_GIT_MOD=${WLT_COLOR_GIT_MOD:-178}
typeset -g WLT_COLOR_GIT_UNTRACKED=${WLT_COLOR_GIT_UNTRACKED:-39}
typeset -g WLT_COLOR_GIT_CONFLICT=${WLT_COLOR_GIT_CONFLICT:-196}
typeset -g WLT_COLOR_PY=${WLT_COLOR_PY:-37}
typeset -g WLT_COLOR_OK=${WLT_COLOR_OK:-76}
typeset -g WLT_COLOR_ERR=${WLT_COLOR_ERR:-196}
typeset -g WLT_BG_INFO=${WLT_BG_INFO:-238}        # background for top info line
typeset -g WLT_BG_PROMPT=${WLT_BG_PROMPT:-238}      # background for prompt line
typeset -g WLT_BG_PY=${WLT_BG_PY:-240}              # background for python capsule
typeset -g WLT_FG_INFO=${WLT_FG_INFO:-255}        # default fg over info background
typeset -g WLT_FG_PY=${WLT_FG_PY:-255}              # foreground for python capsule
typeset -g WLT_COLOR_CWD=${WLT_COLOR_CWD:-255}      # color for current directory (bright white)
typeset -g WLT_CWD_BOLD=${WLT_CWD_BOLD:-1}         # bold the current directory name

# Icons (Nerd Font) — use theme if provided, else fall back to defaults
typeset -g WLT_ICON_OS_DARWIN=${WLT_ICON_OS_DARWIN:-$'\uf179'}
typeset -g WLT_ICON_OS_LINUX=${WLT_ICON_OS_LINUX:-$'\uf17c'}
typeset -g WLT_ICON_OS_WINDOWS=${WLT_ICON_OS_WINDOWS:-$'\uf17a'}
typeset -g WLT_ICON_PATH=${WLT_ICON_PATH:-$'\uf07c'}
typeset -g WLT_ICON_HOME=${WLT_ICON_HOME:-$'\uf015'}
typeset -g WLT_ICON_SEP=${WLT_ICON_SEP:-$'\uE0BD'}
typeset -g WLT_ICON_GIT=${WLT_ICON_GIT:-$'\uF1D3'}
typeset -g WLT_ICON_GIT_BRANCH=${WLT_ICON_GIT_BRANCH:-$'\uF126'}
typeset -g WLT_ICON_PY_ENV=${WLT_ICON_PY_ENV:-$'\uED1B'}
typeset -g WLT_ICON_PROMPT=${WLT_ICON_PROMPT:-$'❯'}
typeset -g WLT_ICON_ROUND_LEFT=${WLT_ICON_ROUND_LEFT:-$'\uE0B6'}   # 
typeset -g WLT_ICON_ROUND_RIGHT=${WLT_ICON_ROUND_RIGHT:-$'\uE0B4'}  # 

# --- Helpers ---
_wlt_os_icon() {
  local u=$(uname -s)
  case $u in
    Darwin) print -r -- %F{$WLT_COLOR_OS}$WLT_ICON_OS_DARWIN%f ;;
    Linux)  print -r -- %F{$WLT_COLOR_OS}$WLT_ICON_OS_LINUX%f ;;
    MINGW*|MSYS*|CYGWIN*) print -r -- %F{$WLT_COLOR_OS}$WLT_ICON_OS_WINDOWS%f ;;
    *)      print -r -- %F{$WLT_COLOR_OS}$WLT_ICON_OS_LINUX%f ;;
  esac
}

_wlt_path() {
  # Build a path with only the current directory highlighted
  local full cwd head icon
  full=$(print -P %~)
  cwd=$(print -P %1~)
  # Choose folder vs home icon
  if [[ $PWD == $HOME ]]; then
    icon=$WLT_ICON_HOME
  else
    icon=$WLT_ICON_PATH
  fi
  if [[ $full == $cwd ]]; then
    head=""
  else
    head="${full%/${cwd}}"
    # If no match occurred, keep head empty to avoid duplication
    [[ $head == $full ]] && head=""
  fi

  local cwd_fmt
  if (( ${+WLT_CWD_BOLD} && WLT_CWD_BOLD )); then
    cwd_fmt=%B%F{$WLT_COLOR_CWD}${cwd}%f%b
  else
    cwd_fmt=%F{$WLT_COLOR_CWD}${cwd}%f
  fi

  if [[ -n $head ]]; then
    print -r -- %F{$WLT_COLOR_PATH}${icon}%f" ${head}/"$cwd_fmt
  else
    print -r -- %F{$WLT_COLOR_PATH}${icon}%f" "$cwd_fmt
  fi
}

_wlt_git_info() {
  command git rev-parse --is-inside-work-tree &>/dev/null || return 0

  local branch; local -i ahead=0 behind=0 untracked=0 staged=0 unstaged=0 conflicted=0
  if (( $+functions[wltp_git_info] )); then
    local raw parts_a
    raw=$(wltp_git_info 2>/dev/null)
    parts_a=(${(ps:	:)raw})
    branch=$parts_a[1]
    ahead=$parts_a[2]
    behind=$parts_a[3]
    staged=$parts_a[4]
    unstaged=$parts_a[5]
    untracked=$parts_a[6]
    conflicted=$parts_a[7]
  else
    local st_out counts
    branch=$(command git symbolic-ref --quiet --short HEAD 2>/dev/null || command git describe --tags --always 2>/dev/null)
    if command git rev-parse --abbrev-ref --symbolic-full-name @{u} &>/dev/null; then
      counts=$(command git rev-list --left-right --count @{u}...HEAD 2>/dev/null)
      behind=${counts%% *}; ahead=${counts##* }
      [[ -n $behind ]] || behind=0
      [[ -n $ahead  ]] || ahead=0
    fi
    st_out=$(command git status --porcelain 2>/dev/null)
    untracked=$(printf %s "$st_out" | command grep -E '^\?\? ' | wc -l | tr -d '[:space:]')
    staged=$(printf %s   "$st_out" | command grep -E '^[AMDRC]'  | wc -l | tr -d '[:space:]')
    unstaged=$(printf %s "$st_out" | command grep -E '^.[MD]'    | wc -l | tr -d '[:space:]')
    conflicted=$(printf %s "$st_out" | command grep -E '^UU '     | wc -l | tr -d '[:space:]')
  fi

  local parts="%F{$WLT_COLOR_GIT_CLEAN}$WLT_ICON_GIT%f %F{$WLT_COLOR_GIT_CLEAN}$WLT_ICON_GIT_BRANCH%f $branch"
  (( behind > 0 )) && parts+=" %F{$WLT_COLOR_GIT_CLEAN}⇣$behind%f"
  (( ahead  > 0 )) && parts+=" %F{$WLT_COLOR_GIT_CLEAN}⇡$ahead%f"
  (( staged > 0 )) && parts+=" %F{$WLT_COLOR_GIT_MOD}+${staged}%f"
  (( unstaged > 0 )) && parts+=" %F{$WLT_COLOR_GIT_MOD}!${unstaged}%f"
  (( untracked > 0 )) && parts+=" %F{$WLT_COLOR_GIT_UNTRACKED}?${untracked}%f"
  (( conflicted > 0 )) && parts+=" %F{$WLT_COLOR_GIT_CONFLICT}~${conflicted}%f"

  print -r -- "$parts"
}

_wlt_pyenv() {
  local name=""
  if (( $+functions[wltp_pyenv_name] )); then
    name=$(wltp_pyenv_name 2>/dev/null)
  else
    if [[ -n $VIRTUAL_ENV ]]; then
      local base=${VIRTUAL_ENV:t}
      if [[ $base == venv || $base == .venv ]]; then
        name=${VIRTUAL_ENV:h:t}
      else
        name=$base
      fi
    elif [[ -n $CONDA_DEFAULT_ENV ]]; then
      name=$CONDA_DEFAULT_ENV
    else
      if command -v pyenv &>/dev/null; then
        local v; v=$(pyenv version-name 2>/dev/null)
        [[ $v != "system" && -n $v ]] && name=$v
      fi
    fi
  fi
  [[ -n $name ]] || return 0
  print -r -- %F{$WLT_COLOR_PY}$WLT_ICON_PY_ENV%f" "$name
}

_wlt_status_symbol() {
  if [[ $RETVAL -eq 0 ]]; then
    print -r -- %F{$WLT_COLOR_OK}$WLT_ICON_PROMPT%f
  else
    print -r -- %F{$WLT_COLOR_ERR}$WLT_ICON_PROMPT%f
  fi
}

# Render a single "capsule" (rounded bubble) around given content
_wlt_capsule() {
  local content="$1" bg="${2:-$WLT_BG_INFO}" fg="${3:-$WLT_FG_INFO}"
  print -r -- %F{$bg}$WLT_ICON_ROUND_LEFT%f%K{$bg}%F{$fg} "$content" %f%k%F{$bg}$WLT_ICON_ROUND_RIGHT%f
}

# Build prompt each time
autoload -Uz add-zsh-hook
_wlt_build_prompt() {
  RETVAL=$?
  local left sep="%F{$WLT_FG_INFO}$WLT_ICON_SEP%f"
  local seg_os="$(_wlt_os_icon)"
  local seg_path="$(_wlt_path)"
  local seg_git=""

  if command git rev-parse --is-inside-work-tree &>/dev/null; then
    seg_git="$(_wlt_git_info)"
  fi

  local py="$(_wlt_pyenv)"

  # Base capsule: OS • path • optional git
  left="$seg_os $sep $seg_path"
  [[ -n $seg_git ]] && left+=" $sep $seg_git"

  # Build top line with separate capsules: base, then python (if present)
  local top_line
  top_line="$(_wlt_capsule "$left")"
  if [[ -n $py ]]; then
    top_line+=" $(_wlt_capsule "$py" "$WLT_BG_PY" "$WLT_FG_PY")"
  fi

  # Second line: plain status symbol
  PROMPT="$top_line"$'\n'" $(_wlt_status_symbol) %f"
  RPROMPT=
}
add-zsh-hook precmd _wlt_build_prompt
