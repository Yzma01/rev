mkdir -p rev/{bin,src/{commands,collectors,analyzer/providers},prompts}

cat > rev/.gitignore <<'EOF'
data/
__pycache__/
*.pyc
.env
EOF

cat > rev/install.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

REV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="${HOME}/.local/bin"

mkdir -p "$REV_ROOT/data/config"
mkdir -p "$REV_ROOT/data/standards"
mkdir -p "$REV_ROOT/data/memories"
mkdir -p "$REV_ROOT/data/cache"
mkdir -p "$REV_ROOT/data/logs"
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
EOF

cat > rev/uninstall.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

BIN_PATH="${HOME}/.local/bin/rev"

if [ -L "$BIN_PATH" ] || [ -f "$BIN_PATH" ]; then
  rm -f "$BIN_PATH"
fi

echo "rev uninstalled."
echo "Project data was not deleted."
EOF

cat > rev/bin/rev <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

REV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

exec "$REV_ROOT/src/main.sh" "$@"
EOF

cat > rev/src/main.sh <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

REV_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REV_DATA="$REV_ROOT/data"

show_help() {
  cat <<HELP
rev - AI pre-PR review CLI

Usage:
  rev --help
  rev -r setup [project]
  rev -r [project]
  rev -r update [project] [scope] "message"

Data:
  $REV_DATA
HELP
}

if [ "${1:-}" = "--help" ] || [ $# -eq 0 ]; then
  show_help
  exit 0
fi

if [ "${1:-}" != "-r" ]; then
  echo "error: expected -r"
  show_help
  exit 1
fi

shift

case "${1:-}" in
  setup)
    echo "setup command not implemented yet"
    ;;
  update)
    echo "update command not implemented yet"
    ;;
  "")
    echo "error: missing project or command"
    show_help
    exit 1
    ;;
  *)
    echo "review command not implemented yet"
    echo "project: $1"
    ;;
esac
EOF

cat > rev/README.md <<'EOF'
# rev

Self-contained AI pre-PR review CLI.

## Install

```bash
./install.sh
```
EOF