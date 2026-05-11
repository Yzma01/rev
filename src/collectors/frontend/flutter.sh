#!/usr/bin/env bash
set -euo pipefail

collect_frontend_flutter() {
  local project="$1"
  local output_dir="$2"

  mkdir -p "$output_dir"

  {
    echo "# Frontend / Flutter"
    echo

    if [ -f "pubspec.yaml" ]; then
      echo "pubspec.yaml detected"
      echo

      echo "SDK:"
      grep "sdk:" pubspec.yaml || true

      echo
      echo "Dependencies:"
      grep ":" pubspec.yaml | head -80 || true

      echo
      echo "Dart analyze:"
      if command -v dart >/dev/null 2>&1; then
        dart analyze 2>&1 || true
      else
        echo "dart not found"
      fi
    else
      echo "Flutter not detected"
    fi
  } > "$output_dir/flutter.txt"
}