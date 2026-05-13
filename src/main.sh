#!/usr/bin/env bash
set -euo pipefail

REV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REV_DATA="$REV_ROOT/data"

source "$REV_ROOT/src/logger.sh"
source "$REV_ROOT/src/router.sh"
source "$REV_ROOT/src/scope.sh"
source "$REV_ROOT/src/projects.sh"
source "$REV_ROOT/src/detectors/scope_detector.sh"
source "$REV_ROOT/src/commands/review.sh"
source "$REV_ROOT/src/commands/setup.sh"
source "$REV_ROOT/src/commands/update.sh"
source "$REV_ROOT/src/commands/remove.sh"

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
  -f    Frontend scope
  -b    Backend scope
  -d    Database scope
  -s    Setup project scope
  -u    Update project memory
  -r    Remove project data

  (no scope flags) → auto-detect scopes from current diff

Examples:
  rev sana              # auto-detect scopes from diff
  rev -f sana           # frontend only
  rev -b sana           # backend only
  rev -d sana           # db only
  rev -fb sana          # frontend + backend
  rev -sf sana          # setup frontend
  rev -ub sana "note"   # update backend memory
  rev -r sana           # remove project data

Data: $REV_DATA
HELP
}

build_scopes() {
  local scopes=()
  [ "$FE" = true ] && scopes+=("front")
  [ "$BE" = true ] && scopes+=("back")
  [ "$DB" = true ] && scopes+=("db")
  printf "%s\n" "${scopes[@]}"
}

# Scopes registrados para un proyecto, en orden front/back/db, sin duplicados
registered_scopes() {
  local project="$1"
  local tsv="$REV_DATA/projects.tsv"
  [ -f "$tsv" ] || return 0
  for s in front back db; do
    if grep -qP "^${project}\t${s}\t" "$tsv" 2>/dev/null; then
      echo "$s"
    fi
  done
  return 0
}

# Repos únicos registrados para un proyecto
registered_repos() {
  local project="$1"
  local tsv="$REV_DATA/projects.tsv"
  [ -f "$tsv" ] || return 0
  awk -F'\t' -v p="$project" '$1==p { print $3 }' "$tsv" | sort -u
  return 0
}

# Detecta scopes desde el diff en todos los repos del proyecto.
# Solo retorna scopes que estén registrados en projects.tsv.
# Nunca falla — en el peor caso no imprime nada.
autodetect_scopes() {
  local project="$1"

  local reg_scopes=()
  mapfile -t reg_scopes < <(registered_scopes "$project") || true

  local repos=()
  mapfile -t repos < <(registered_repos "$project") || true

  # Incluir git root actual si no está en la lista
  local git_root=""
  git_root="$(git rev-parse --show-toplevel 2>/dev/null)" || true
  if [ -n "$git_root" ]; then
    local already=false
    for r in "${repos[@]+"${repos[@]}"}"; do
      [ "$r" = "$git_root" ] && already=true && break
    done
    [ "$already" = false ] && repos+=("$git_root")
  fi

  [ ${#repos[@]} -eq 0 ] && return 0
  [ ${#reg_scopes[@]} -eq 0 ] && return 0

  # Detectar en cada repo
  local detected=()
  for repo in "${repos[@]}"; do
    [ -z "$repo" ] && continue
    [ -d "$repo/.git" ] || continue

    local found=()
    mapfile -t found < <(cd "$repo" && detect_scopes_from_diff) || true

    for scope in "${found[@]+"${found[@]}"}"; do
      [ -z "$scope" ] && continue
      for rs in "${reg_scopes[@]}"; do
        [ "$rs" = "$scope" ] && detected+=("$scope") && break
      done
    done
  done

  # Deduplicar en orden canónico
  for s in front back db; do
    for d in "${detected[@]+"${detected[@]}"}"; do
      [ "$d" = "$s" ] && echo "$s" && break
    done
  done
  return 0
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

project="$(detect_project "${1:-}")"
shift || true

# Determinar scopes
mapfile -t scopes < <(build_scopes) || true

if [ ${#scopes[@]} -eq 0 ] && [ "$SETUP" = false ] && [ "$UPDATE" = false ]; then
  mapfile -t scopes < <(autodetect_scopes "$project") || true

  if [ ${#scopes[@]} -eq 0 ]; then
    # Sin diff o sin detección — correr todos los registrados
    mapfile -t scopes < <(registered_scopes "$project") || true
    if [ ${#scopes[@]} -eq 0 ]; then
      log_error "project '$project' is not set up. Run: rev -s $project"
      exit 1
    fi
    log_warn "no diff detected — running all registered scopes: ${scopes[*]}"
  else
    scope_label=""
    for s in "${scopes[@]}"; do
      scope_label+="$(scope_name "$s") "
    done
    log_info "auto-detected scopes: ${scope_label% }"
  fi
fi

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
  [ ${#scopes[@]} -eq 0 ] && scopes=("front" "back" "db")
  run_setup "$project" "${scopes[@]}"
else
  run_review "$project" "${scopes[@]}"
fi