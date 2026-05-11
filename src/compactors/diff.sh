#!/usr/bin/env bash
set -euo pipefail

compact_diff() {
  local output_dir="$1"

  local input="$output_dir/diff.patch"
  local output="$output_dir/diff.compact.patch"

  if [ ! -f "$input" ] || [ ! -s "$input" ]; then
    echo "_No diff provided._" > "$output"
    return
  fi

  {
    grep -E '^(diff --git|--- |\+\+\+ |@@ )' "$input" || true
  } | head -300 > "$output"
}