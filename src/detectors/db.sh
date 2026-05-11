#!/usr/bin/env bash
set -euo pipefail

detect_db_techs() {
  local techs=()

  if find . -name "*.sql" -print -quit | grep -q .; then
    techs+=("sql")
  fi

  if find . -iname "*migration*" -print -quit | grep -q .; then
    techs+=("sql")
  fi

  printf "%s\n" "${techs[@]}" | sort -u
}