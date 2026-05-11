#!/usr/bin/env bash
set -euo pipefail

collect_structure() {
  local output_dir="$1"

  mkdir -p "$output_dir"

  find . \
    -type d \( \
      -name '.git' -o \
      -name 'build' -o \
      -name 'bin' -o \
      -name 'obj' -o \
      -name 'node_modules' -o \
      -name '.dart_tool' -o \
      -name '.cache' -o \
      -name '.gradle' -o \
      -name 'Pods' -o \
      -name 'vendor' -o \
      -name 'dist' -o \
      -name 'coverage' -o \
      -name '.idea' -o \
      -name '.vscode' \
    \) -prune -o \
    -type d \
    -print 2>/dev/null \
    | head -500 \
    > "$output_dir/structure.txt"
}