#!/usr/bin/env bash
set -euo pipefail

collect_diff() {
  local output_dir="$1"

  mkdir -p "$output_dir"

  git diff > "$output_dir/diff.patch" || true
  git diff --name-only > "$output_dir/files_changed.txt" || true
}