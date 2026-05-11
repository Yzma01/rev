#!/usr/bin/env bash
set -euo pipefail

get_git_root() {
  git rev-parse --show-toplevel 2>/dev/null || true
}

ensure_git_repo() {
  local git_root
  git_root="$(get_git_root)"

  if [ -z "$git_root" ]; then
    log_error "not inside a git repository"
    log_error "move into a project repo or pass from inside one"
    exit 1
  fi

  cd "$git_root"
}

parse_scopes() {
  local flags="$1"
  local scopes=()

  [[ "$flags" == *f* ]] && scopes+=("front")
  [[ "$flags" == *b* ]] && scopes+=("back")
  [[ "$flags" == *d* ]] && scopes+=("db")

  if [ ${#scopes[@]} -eq 0 ]; then
    scopes=("front" "back" "db")
  fi

  printf "%s\n" "${scopes[@]}"
}

detect_project() {
  local explicit_project="${1:-}"

  if [ -n "$explicit_project" ]; then
    echo "$explicit_project"
    return
  fi

  local git_root
  git_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"

  if [ -n "$git_root" ]; then
    basename "$git_root"
    return
  fi

  basename "$PWD"
}