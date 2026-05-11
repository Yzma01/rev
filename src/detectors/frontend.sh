#!/usr/bin/env bash
set -euo pipefail

detect_frontend_techs() {
  local techs=()

  if [ -f "pubspec.yaml" ]; then
    techs+=("flutter")
  fi

  if [ -f "package.json" ]; then
    techs+=("node")
  fi

  printf "%s\n" "${techs[@]}"
}