#!/usr/bin/env bash
set -euo pipefail

compact_collector_outputs() {
  local output_dir="$1"

  for input in "$output_dir"/*.txt; do
    [ -f "$input" ] || continue

    local name
    name="$(basename "$input")"

    case "$name" in
      structure.txt|structure.compact.txt|techs.txt|files_changed.txt|*.compact.txt)
        continue
        ;;
    esac

    local output="${input%.txt}.compact.txt"

    {
      grep -E '^(#|warning|error|Error|Warning|[0-9]+ issue|.*detected|.*not found|.*found|.*Projects:|.*Controllers:|.*Dependencies:)' "$input" || true
    } | head -160 > "$output"

    if [ ! -s "$output" ]; then
      head -80 "$input" > "$output"
    fi
  done
}
