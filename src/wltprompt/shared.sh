#!/usr/bin/env sh
# Shell-agnostic helpers for wlt_prompt. These functions avoid shell-specific
# prompt formatting so both bash and zsh can use them.

# Detect OS id: prints one of darwin|linux|windows|other
wltp_os_id() {
  os=$(uname -s 2>/dev/null || printf unknown)
  case "$os" in
    Darwin) printf darwin;;
    Linux) printf linux;;
    MINGW*|MSYS*|CYGWIN*) printf windows;;
    *) printf other;;
  esac
}

# Print git status summary if inside a repo, tab-separated fields:
# branch  ahead  behind  staged  unstaged  untracked  conflicted
wltp_git_info() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1 || return 1
  branch=$(git symbolic-ref --quiet --short HEAD 2>/dev/null || git describe --tags --always 2>/dev/null)

  ahead=0; behind=0
  if git rev-parse --abbrev-ref --symbolic-full-name @{u} >/dev/null 2>&1; then
    counts=$(git rev-list --left-right --count @{u}...HEAD 2>/dev/null || printf "0\t0")
    behind=${counts%%[[:space:]]*}
    ahead=${counts##*[[:space:]]}
    [ -n "$behind" ] || behind=0
    [ -n "$ahead" ] || ahead=0
  fi

  st_out=$(git status --porcelain 2>/dev/null)
  untracked=$(printf "%s" "$st_out" | grep -E '^\?\? ' | wc -l | tr -d '[:space:]')
  staged=$(printf   "%s" "$st_out" | grep -E '^[AMDRC]'   | wc -l | tr -d '[:space:]')
  unstaged=$(printf "%s" "$st_out" | grep -E '^.[MD]'     | wc -l | tr -d '[:space:]')
  conflicted=$(printf "%s" "$st_out" | grep -E '^UU '      | wc -l | tr -d '[:space:]')

  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s" \
    "$branch" "$ahead" "$behind" "$staged" "$unstaged" "$untracked" "$conflicted"
}

# Print Python environment name if active; empty otherwise
wltp_pyenv_name() {
  if [ -n "${VIRTUAL_ENV:-}" ]; then
    base=$(basename -- "$VIRTUAL_ENV")
    if [ "$base" = "venv" ] || [ "$base" = ".venv" ]; then
      basename -- "$(dirname -- "$VIRTUAL_ENV")"
    else
      printf "%s" "$base"
    fi
    return 0
  fi

  if [ -n "${CONDA_DEFAULT_ENV:-}" ]; then
    printf "%s" "$CONDA_DEFAULT_ENV"
    return 0
  fi

  if command -v pyenv >/dev/null 2>&1; then
    v=$(pyenv version-name 2>/dev/null)
    if [ -n "$v" ] && [ "$v" != "system" ]; then
      printf "%s" "$v"
      return 0
    fi
  fi
  return 1
}

