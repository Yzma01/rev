#!/usr/bin/env bash
set -euo pipefail

run_remove() {
  local project="$1"

  if [ -z "$project" ]; then
    log_error "missing project name"
    exit 1
  fi

  local memories_dir="$REV_DATA/memories/$project"
  local cache_dir="$REV_DATA/cache/$project"

  if [ -d "$memories_dir" ]; then
    rm -rf "$memories_dir"
    log_info "removed memories: $memories_dir"
  else
    log_warn "memories not found: $memories_dir"
  fi

  if [ -d "$cache_dir" ]; then
    rm -rf "$cache_dir"
    log_info "removed cache: $cache_dir"
  else
    log_warn "cache not found: $cache_dir"
  fi

  local log_file="$REV_DATA/logs/rev.log"

  if [ -f "$log_file" ]; then
    grep -vi "$project" "$log_file" > "$log_file.tmp" || true
    mv "$log_file.tmp" "$log_file"

    log_info "cleaned logs"
  fi

  log_info "project removed: $project"
}