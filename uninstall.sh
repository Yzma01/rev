#!/usr/bin/env bash
set -euo pipefail

BIN_PATH="${HOME}/.local/bin/rev"

if [ -L "$BIN_PATH" ] || [ -f "$BIN_PATH" ]; then
  rm -f "$BIN_PATH"
fi

echo "rev uninstalled."
echo "Project data was not deleted."
