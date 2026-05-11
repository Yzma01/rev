#!/usr/bin/env bash
set -euo pipefail

REV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REV_DATA="$REV_ROOT/data"

source "$REV_ROOT/src/logger.sh"
source "$REV_ROOT/src/router.sh"
source "$REV_ROOT/src/scope.sh"
source "$REV_ROOT/src/commands/review.sh"
source "$REV_ROOT/src/commands/setup.sh"
source "$REV_ROOT/src/commands/update.sh"
source "$REV_ROOT/src/commands/remove.sh"
source "$REV_ROOT/src/projects.sh"

FE=false
BE=false
DB=false
SETUP=false
UPDATE=false

show_help() {
  cat <<HELP
rev - AI pre-PR review CLI

Usage:
  rev [flags] [project]

Flags:
  -f    Frontend focus
  -b    Backend focus
  -d    Database focus
  -s    Setup project scope
  -r    Remove project data

Commands:
  update [project] "message"

Examples:
  rev -f sana
  rev -b sana
  rev -d sana
  rev -fb sana
  rev -sf sana
  rev -sb sana
  rev -sd sana
  rev update sana "widgets always go in /presentation/widgets"
  rev -r sana

Data: $REV_DATA
HELP
}

build_scopes() {
  local scopes=()

  [ "$FE" = true ] && scopes+=("front")
  [ "$BE" = true ] && scopes+=("back")
  [ "$DB" = true ] && scopes+=("db")

  if [ ${#scopes[@]} -eq 0 ]; then
    scopes=("front" "back" "db")
  fi

  printf "%s\n" "${scopes[@]}"
}

if [ $# -eq 0 ] || [ "${1:-}" = "--help" ]; then
  show_help
  exit 0
fi

if [ "${1:-}" = "-r" ]; then
  shift

  if [ $# -lt 1 ]; then
    log_error "usage: rev -r [project]"
    exit 1
  fi

  run_remove "$1"
  exit 0
fi

raw_flags=""

if [[ "${1:-}" == -* ]]; then
  raw_flags="${1#-}"
  shift
fi

[[ "$raw_flags" == *s* ]] && SETUP=true
[[ "$raw_flags" == *u* ]] && UPDATE=true

[[ "$raw_flags" == *f* ]] && FE=true
[[ "$raw_flags" == *b* ]] && BE=true
[[ "$raw_flags" == *d* ]] && DB=true

mapfile -t scopes < <(build_scopes)

project="$(detect_project "${1:-}")"

shift || true

if [ "$UPDATE" = true ]; then
  message="$*"

  if [ -z "$message" ]; then
    log_error "missing update message"
    exit 1
  fi

  run_update "$project" "$message" "${scopes[@]}"
  exit 0
fi

if [ "$SETUP" = true ]; then
  run_setup "$project" "${scopes[@]}"
else
  run_review "$project" "${scopes[@]}"
fi

