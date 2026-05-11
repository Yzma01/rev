#!/usr/bin/env bash
set -euo pipefail

PROJECTS_FILE="$REV_DATA/projects.tsv"

ensure_projects_file() {
  mkdir -p "$REV_DATA"
  touch "$PROJECTS_FILE"
}

register_project_scope() {
  local project="$1"
  local scope="$2"
  local repo_root="$3"

  ensure_projects_file

  grep -v -P "^${project}\t${scope}\t" "$PROJECTS_FILE" > "$PROJECTS_FILE.tmp" || true
  mv "$PROJECTS_FILE.tmp" "$PROJECTS_FILE"

  printf "%s\t%s\t%s\n" "$project" "$scope" "$repo_root" >> "$PROJECTS_FILE"
}

project_scope_path() {
  local project="$1"
  local scope="$2"

  ensure_projects_file

  awk -F '\t' \
    -v project="$project" \
    -v scope="$scope" \
    '$1 == project && $2 == scope { print $3; exit }' \
    "$PROJECTS_FILE"
}

resolve_repo_for_scope() {
  local project="$1"
  local scope="$2"

  local registered_path
  registered_path="$(project_scope_path "$project" "$scope")"

  if [ -n "$registered_path" ] && [ -d "$registered_path/.git" ]; then
    echo "$registered_path"
    return
  fi

  local git_root
  git_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"

  if [ -n "$git_root" ]; then
    echo "$git_root"
    return
  fi

  log_error "project scope is not registered and current directory is not a git repo"
  log_error "run setup first from the repo:"
  log_error "rev -s$(scope_flag "$scope") $project"
  exit 1
}

scope_flag() {
  case "$1" in
    front) echo "f" ;;
    back) echo "b" ;;
    db) echo "d" ;;
  esac
}