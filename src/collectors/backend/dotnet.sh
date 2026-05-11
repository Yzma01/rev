#!/usr/bin/env bash
set -euo pipefail

collect_backend_dotnet() {
  local project="$1"
  local output_dir="$2"

  mkdir -p "$output_dir"

  {
    echo "# Backend / .NET"
    echo

    echo "Projects:"
    find . -name "*.csproj" || true

    echo
    echo "Controllers:"
    find . -path "*Controllers*" -name "*.cs" || true

    echo
    echo "Build:"
    if command -v dotnet >/dev/null 2>&1; then
      dotnet build 2>&1 || true
    else
      echo "dotnet not found"
    fi
  } > "$output_dir/dotnet.txt"
}