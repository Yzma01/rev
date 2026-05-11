#!/usr/bin/env bash
set -euo pipefail

collect_db_sql() {
  local project="$1"
  local output_dir="$2"

  mkdir -p "$output_dir"

  {
    echo "# Database / SQL"
    echo

    echo "SQL files:"
    find . -name "*.sql" || true

    echo
    echo "Migration-like files:"
    find . -iname "*migration*" || true
  } > "$output_dir/sql.txt"
}