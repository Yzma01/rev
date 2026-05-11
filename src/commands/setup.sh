#!/usr/bin/env bash
set -euo pipefail

source "$REV_ROOT/src/commands/review.sh"
source "$REV_ROOT/src/memory.sh"

run_setup() {
  local project="$1"
  shift

  ensure_git_repo

  local repo_root
  repo_root="$(git rev-parse --show-toplevel)"

  local scopes=("$@")

  mkdir -p "$REV_DATA/standards"
  mkdir -p "$REV_DATA/memories/$project"

  if [ ! -f "$REV_DATA/standards/global.md" ]; then
    cat > "$REV_DATA/standards/global.md" <<'EOF'
# Global Review Standards

## General
- Review only the current diff unless instructed otherwise.
- Do not modify project files during review.
- Report concrete findings with file, line, severity, issue, and suggested fix.

## Severity
- critical: security risk, data loss, broken build, or severe production issue.
- high: likely bug, architectural violation, or serious maintainability issue.
- medium: quality, performance, or testing concern.
- low: style, naming, minor cleanup, or optional improvement.
EOF
  fi

  for scope in "${scopes[@]}"; do
    register_project_scope "$project" "$scope" "$repo_root"
    create_memory_file "$project" "$scope"
    collect_scope "$project" "$scope"
  done

  log_info "setup completed"
  log_info "project: $project"
}