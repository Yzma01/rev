#!/usr/bin/env bash

detect_scopes_from_diff() {
  local changed_files
  changed_files="$(git diff --name-only 2>/dev/null || true)"

  # Sin diff — no retornar nada, el caller decide el fallback
  [ -z "$changed_files" ] && return 0

  local want_front=false
  local want_back=false
  local want_db=false

  while IFS= read -r file; do
    [ -z "$file" ] && continue

    local base
    base="$(basename "$file")"

    # ── frontend ──────────────────────────────────────────────────────────
    case "$file" in
      lib/*|assets/*|web/*|*.dart|*.tsx|*.jsx|*.vue|*.svelte|\
      pubspec.yaml|pubspec.lock)
        want_front=true ;;
    esac

    case "$base" in
      package.json|yarn.lock|package-lock.json|\
      tailwind.config.*|vite.config.*|next.config.*|\
      angular.json|*.component.ts|*.component.html|\
      *.component.css|*.component.scss|\
      *.module.ts|*.routing.ts|\
      *.stories.tsx|*.stories.jsx|\
      *.spec.ts|*.test.tsx|*.test.jsx)
        want_front=true ;;
    esac

    # ── backend ───────────────────────────────────────────────────────────
    case "$file" in
      src/*|app/*|cmd/*|internal/*|pkg/*|\
      *.cs|*.go|*.java|*.kt|*.py|*.rb|*.rs|\
      *.csproj|*.sln|go.mod|go.sum|\
      Dockerfile|docker-compose.yml|docker-compose.yaml|\
      .github/workflows/*.yml|.github/workflows/*.yaml)
        want_back=true ;;
    esac

    case "$base" in
      Program.cs|Startup.cs|appsettings*.json|\
      *Controller*|*Service*|*Repository*|\
      *UseCase*|*Handler*|*Middleware*|\
      *Endpoint*|*Command*|*Query*|\
      *Module*|*DependencyInjection*|\
      *ApplicationBuilder*|*WebApplication*)
        want_back=true ;;
    esac

    # ── db ────────────────────────────────────────────────────────────────
    case "$file" in
      database/*|migrations/*|db/*|\
      *.sql|*.hbm.xml|flyway.conf)
        want_db=true ;;
    esac

    # Directorios de migraciones con cualquier capitalización en el path
    if echo "$file" | grep -qiE '/(migrations|database|db)/'; then
      want_db=true
    fi

    case "$base" in
      *Migration*|*migration*|\
      *DbContext*|*DatabaseContext*|\
      *Schema*|*Seeder*|*Seed*|\
      *EntityConfiguration*|*ModelConfiguration*)
        want_db=true ;;
    esac

    # package.json sin indicadores de backend → frontend
    if [ "$base" = "package.json" ]; then
      if ! echo "$changed_files" | grep -qE '\.(cs|go|java|kt|csproj|sln)$'; then
        want_front=true
      fi
    fi

  done <<< "$changed_files"

  [ "$want_front" = true ] && echo "front"
  [ "$want_back"  = true ] && echo "back"
  [ "$want_db"    = true ] && echo "db"

  return 0
}