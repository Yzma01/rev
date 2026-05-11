#!/usr/bin/env python3
from __future__ import annotations

import argparse
import subprocess
from pathlib import Path


def read_file(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="replace")


def run_codex(repo_root: Path, context_file: Path, output_file: Path, model: str | None) -> int:
    prompt = read_file(context_file)

    cmd = ["codex", "exec", "--cd", str(repo_root)]

    if model:
        cmd.extend(["--model", model])

    cmd.append(prompt)

    result = subprocess.run(
        cmd,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        check=False,
    )

    output_file.parent.mkdir(parents=True, exist_ok=True)

    output_file.write_text(
        result.stdout.strip() + "\n\n--- STDERR ---\n\n" + result.stderr.strip() + "\n",
        encoding="utf-8",
    )

    return result.returncode


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--repo-root", required=True)
    parser.add_argument("--context", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--model", default="")

    args = parser.parse_args()

    code = run_codex(
        repo_root=Path(args.repo_root).resolve(),
        context_file=Path(args.context).resolve(),
        output_file=Path(args.output).resolve(),
        model=args.model or None,
    )

    raise SystemExit(code)


if __name__ == "__main__":
    main()