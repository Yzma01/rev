#!/usr/bin/env bash
set -euo pipefail

source "$REV_ROOT/src/memory.sh"

run_update() {
  local project="$1"
  local message="$2"
  shift 2

  local scopes=("$@")

  if [ -z "$message" ]; then
    log_error "missing update message"
    exit 1
  fi

  mkdir -p "$REV_DATA/memories/$project"

  for scope in "${scopes[@]}"; do
    create_memory_file "$project" "$scope"

    local file="$REV_DATA/memories/$project/$scope.md"

    {
      echo ""
      echo "## Learned Rule - $(date '+%Y-%m-%d %H:%M:%S')"
      echo "- $message"
    } >> "$file"

    log_info "updated memory: $file"
  done
}