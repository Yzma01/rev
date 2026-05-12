#!/usr/bin/env bash
set -euo pipefail

source "$REV_ROOT/src/collectors/scope.sh"
source "$REV_ROOT/src/memory.sh"

run_setup() {
  local project="$1"
  shift
  local scopes=("$@")

  ensure_git_repo

  local repo_root
  repo_root="$(git rev-parse --show-toplevel)"

  mkdir -p "$REV_DATA/memories/$project"

  for scope in "${scopes[@]}"; do
    register_project_scope "$project" "$scope" "$repo_root"
    create_memory_file "$project" "$scope"

    (
      cd "$repo_root"
      collect_scope "$project" "$scope"
    )
  done

  log_info "setup completed"
  log_info "project: $project"
}