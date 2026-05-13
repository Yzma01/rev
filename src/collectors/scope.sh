#!/usr/bin/env bash
set -euo pipefail

source "$REV_ROOT/src/collectors/common/diff.sh"
source "$REV_ROOT/src/collectors/common/structure.sh"

source "$REV_ROOT/src/detectors/frontend.sh"
source "$REV_ROOT/src/detectors/backend.sh"
source "$REV_ROOT/src/detectors/db.sh"

source "$REV_ROOT/src/compactors/index.sh"

run_collector() {
  local scope_dir="$1"
  local tech="$2"
  local project="$3"
  local output_dir="$4"

  [ -z "$tech" ] && return

  local collector="$REV_ROOT/src/collectors/$scope_dir/$tech.sh"
  local fn="collect_${scope_dir}_${tech}"

  if [ ! -f "$collector" ]; then
    log_warn "collector not found: $collector"
    return
  fi

  source "$collector"

  if ! declare -F "$fn" >/dev/null 2>&1; then
    log_warn "collector function not found: $fn"
    return
  fi

  "$fn" "$project" "$output_dir"
}

collect_scope() {
  local project="$1"
  local scope="$2"
  local output_dir

  output_dir="$(scope_cache_dir "$project" "$scope")"
  mkdir -p "$output_dir"

  log_info "collecting $(scope_name "$scope") diff..."
  collect_diff "$output_dir"

  log_info "collecting $(scope_name "$scope") structure..."
  collect_structure "$output_dir"

  : > "$output_dir/techs.txt"

  case "$scope" in
    front)
      mapfile -t techs < <(detect_frontend_techs)
      for tech in "${techs[@]}"; do
        [ -z "$tech" ] && continue
        echo "frontend:$tech" >> "$output_dir/techs.txt"
        run_collector "frontend" "$tech" "$project" "$output_dir"
      done
      ;;

    back)
      mapfile -t techs < <(detect_backend_techs)
      for tech in "${techs[@]}"; do
        [ -z "$tech" ] && continue
        echo "backend:$tech" >> "$output_dir/techs.txt"
        run_collector "backend" "$tech" "$project" "$output_dir"
      done
      ;;

    db)
      mapfile -t techs < <(detect_db_techs)
      for tech in "${techs[@]}"; do
        [ -z "$tech" ] && continue
        echo "db:$tech" >> "$output_dir/techs.txt"
        run_collector "db" "$tech" "$project" "$output_dir"
      done
      ;;
  esac

  compact_scope_context "$output_dir" "$(scope_name "$scope")"

  python "$REV_ROOT/src/analyzer/prompt_builder.py" \
    --root "$REV_ROOT" \
    --project "$project" \
    --scope "$(scope_name "$scope")" \
    --output "$output_dir/context.md"

  log_info "context generated: $output_dir/context.md"

  local repo_root
  repo_root="$(git rev-parse --show-toplevel)"

  log_info "running Codex for $(scope_name "$scope")..."

  # Sin pipe — agent.py escribe [info]/[warn]/[error] directo a stderr
  # Los tracebacks de Python también llegan al terminal en vez de silenciarse
  python "$REV_ROOT/src/analyzer/agent.py" \
    --root "$REV_ROOT" \
    --repo-root "$repo_root" \
    --project "$project" \
    --scope "$(scope_name "$scope")" \
    --model "${REV_MODEL:-}" || true

  local report="$output_dir/report.md"

  if [ -f "$report" ]; then
    echo
    echo "=============================="
    echo " Review report: $(scope_name "$scope")"
    echo "=============================="
    echo
    cat "$report"
    echo
  else
    log_warn "report not found: $report"
  fi
}