#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "Fixing shell script permissions..."

find "$ROOT_DIR" -type f -name "*.sh" -exec chmod +x {} \;

chmod +x "$ROOT_DIR/bin/rev" 2>/dev/null || true

echo "Done."