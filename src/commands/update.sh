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
    local scope_key
    case "$scope" in
      front) scope_key="front" ;;
      back)  scope_key="back"  ;;
      db)    scope_key="db"    ;;
      *)     scope_key="$scope" ;;
    esac

    local file="$REV_DATA/memories/$project/${scope_key}.md"

    # Crear si no existe pero NO sobreescribir si ya existe
    if [ ! -f "$file" ]; then
      create_memory_file "$project" "$scope_key"
    fi

    {
      echo ""
      echo "## Learned Rule - $(date '+%Y-%m-%d %H:%M:%S')"
      echo "- $message"
    } >> "$file"

    log_info "updated memory: $file"
    log_info "rule: $message"
  done
}