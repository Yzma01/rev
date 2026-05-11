#!/usr/bin/env bash
set -euo pipefail

scope_name() {
  case "$1" in
    front) echo "frontend" ;;
    back) echo "backend" ;;
    db) echo "db" ;;
    *) echo "$1" ;;
  esac
}

scope_cache_dir() {
  local project="$1"
  local scope="$2"

  echo "$REV_DATA/cache/$project/$(scope_name "$scope")"
}