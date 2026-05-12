#!/usr/bin/env bash
set -euo pipefail

detect_db_techs() {
  local techs=()

  if find . -name "*.sql" -print -quit | grep -q .; then
    techs+=("sql")
  elif find . -iname "*migration*" -print -quit | grep -q .; then
    # Solo agrega si no fue agregado ya por la rama de *.sql
    techs+=("sql")
  fi

  printf "%s\n" "${techs[@]}"
}