#!/usr/bin/env bash
set -euo pipefail

source "$REV_ROOT/src/compactors/structure.sh"
source "$REV_ROOT/src/compactors/diff.sh"
source "$REV_ROOT/src/compactors/collector_output.sh"

compact_scope_context() {
  local output_dir="$1"
  local scope="$2"

  compact_structure "$output_dir" "$scope"
  compact_diff "$output_dir"
  compact_collector_outputs "$output_dir"
}