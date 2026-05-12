#!/usr/bin/env bash
set -euo pipefail

source "$REV_ROOT/src/collectors/scope.sh"

run_review() {
  local project="$1"
  shift
  local scopes=("$@")

  for scope in "${scopes[@]}"; do
    local repo_root
    repo_root="$(resolve_repo_for_scope "$project" "$scope")"

    (
      cd "$repo_root"
      collect_scope "$project" "$scope"
    )
  done

  log_info "review context generated"
  log_info "cache: $REV_DATA/cache/$project"
}