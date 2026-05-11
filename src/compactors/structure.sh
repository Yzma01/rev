#!/usr/bin/env bash
set -euo pipefail

compact_structure() {
  local output_dir="$1"
  local scope="${2:-}"

  local input="$output_dir/structure.txt"
  local output="$output_dir/structure.compact.txt"

  if [ ! -f "$input" ]; then
    echo "_No structure available._" > "$output"
    return
  fi

  {
    echo "# Compact Structure"
    echo

    case "$scope" in
      frontend)
        grep -E '^\./(lib|assets|test|tests|web)(/|$)' "$input" || true
        ;;

      backend)
        grep -E '^\./src(/|$)' "$input" \
          | grep -Ev '/(bin|obj|Debug|Release|node_modules|build|dist|coverage|\.dart_tool|\.gradle)(/|$)' \
          || true
        ;;

      db)
        grep -E '^\./(database|migrations)(/|$)' "$input" || true
        ;;

      *)
        grep -E '^\./(lib|src|app|core|features|test|tests|assets|config|database|migrations)(/|$)' "$input" \
          | grep -Ev '/(bin|obj|Debug|Release|node_modules|build|dist|coverage|\.dart_tool|\.gradle)(/|$)' \
          || true
        ;;
    esac

    echo
    echo "# Config Files"

    case "$scope" in
      frontend)
        find . \
          -maxdepth 3 \
          \( \
            -name "pubspec.yaml" -o \
            -name "analysis_options.yaml" -o \
            -name "package.json" \
          \) \
          -print 2>/dev/null || true
        ;;

      backend)
        find . \
          -maxdepth 4 \
          \( \
            -name "*.sln" -o \
            -name "*.csproj" -o \
            -name "Dockerfile" -o \
            -name "docker-compose.yml" -o \
            -name "docker-compose.yaml" \
          \) \
          -print 2>/dev/null || true
        ;;

      db)
        find . \
          -maxdepth 4 \
          \( \
            -name "flyway.conf" -o \
            -name "docker-compose.yml" -o \
            -name "docker-compose.yaml" \
          \) \
          -print 2>/dev/null || true
        ;;

      *)
        find . \
          -maxdepth 3 \
          \( \
            -name "*.sln" -o \
            -name "*.csproj" -o \
            -name "pubspec.yaml" -o \
            -name "package.json" -o \
            -name "docker-compose.yml" -o \
            -name "docker-compose.yaml" -o \
            -name "Dockerfile" -o \
            -name "analysis_options.yaml" \
          \) \
          -print 2>/dev/null || true
        ;;
    esac
  } | awk '!seen[$0]++' | head -220 > "$output"
}