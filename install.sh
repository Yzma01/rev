#!/usr/bin/env bash
set -euo pipefail

REV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="${HOME}/.local/bin"

mkdir -p "$REV_ROOT/data/config"
mkdir -p "$REV_ROOT/data/standards"
mkdir -p "$REV_ROOT/data/memories"
mkdir -p "$REV_ROOT/data/cache"
mkdir -p "$REV_ROOT/data/logs"
mkdir -p "$REV_ROOT/data/reports"
mkdir -p "$REV_ROOT/data/analytics"
mkdir -p "$BIN_DIR"

touch "$REV_ROOT/data/logs/rev.log"

if [ ! -f "$REV_ROOT/data/standards/global.md" ]; then
  cat > "$REV_ROOT/data/standards/global.md" <<'MD'
# Global Review Standards

## General
- Review only the current diff unless instructed otherwise.
- Do not modify project files during review.
- Report concrete findings with file, line, severity, issue, and suggested fix.

## Severity
- critical: security risk, data loss, broken build, or severe production issue.
- high: likely bug, architectural violation, or serious maintainability issue.
- medium: quality, performance, or testing concern.
- low: style, naming, minor cleanup, or optional improvement.
MD
fi

ln -sf "$REV_ROOT/bin/rev" "$BIN_DIR/rev"

chmod +x "$REV_ROOT/bin/rev" 2>/dev/null || true

echo "rev installed."
echo "Root: $REV_ROOT"
echo "Binary: $BIN_DIR/rev"