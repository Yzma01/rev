#!/usr/bin/env python3
from __future__ import annotations

import argparse
import shutil
import subprocess
from pathlib import Path


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", required=True)
    parser.add_argument("--repo-root", required=True)
    parser.add_argument("--project", required=True)
    parser.add_argument("--scope", required=True, choices=["frontend", "backend", "db"])
    parser.add_argument("--model", default="")

    args = parser.parse_args()

    rev_root = Path(args.root).resolve()
    cache_dir = rev_root / "data" / "cache" / args.project / args.scope

    context_file = cache_dir / "context.md"
    raw_output = cache_dir / "raw_output.txt"
    report = cache_dir / "report.md"

    if not context_file.exists():
      raise SystemExit(f"context not found: {context_file}")

    if shutil.which("codex") is None:
      raise SystemExit("codex CLI not found in PATH")

    provider = rev_root / "src" / "analyzer" / "providers" / "codex.py"

    result = subprocess.run(
        [
            "python",
            str(provider),
            "--repo-root",
            str(Path(args.repo_root).resolve()),
            "--context",
            str(context_file),
            "--output",
            str(raw_output),
            "--model",
            args.model,
        ],
        check=False,
    )

    if result.returncode != 0:
        raise SystemExit(result.returncode)

    report.write_text(raw_output.read_text(encoding="utf-8", errors="replace"), encoding="utf-8")


if __name__ == "__main__":
    main()