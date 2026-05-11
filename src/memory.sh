#!/usr/bin/env bash
set -euo pipefail

create_memory_file() {
  local project="$1"
  local scope="$2"

  local file="$REV_DATA/memories/$project/$scope.md"

  mkdir -p "$(dirname "$file")"

  if [ ! -f "$file" ]; then
    cat > "$file" <<EOF
# ${project} / ${scope} Memory

## Architecture

## Technologies

## Conventions

## Learned Rules

## Exceptions

## Review Checklist
EOF

    log_info "created memory: $file"
  fi
}