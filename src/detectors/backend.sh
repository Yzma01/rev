#!/usr/bin/env bash
set -euo pipefail

detect_backend_techs() {
  local techs=()

  if find . -name "*.csproj" -print -quit | grep -q .; then
    techs+=("dotnet")
  fi

  if [ -f "package.json" ]; then
    techs+=("node")
  fi

  if find . -name "go.mod" -print -quit | grep -q .; then
    techs+=("go")
  fi

  printf "%s\n" "${techs[@]}"
}