#!/usr/bin/env python3
from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path


def read_file(path: Path) -> str:
    return path.read_text(encoding="utf-8", errors="replace")


def extract_report_from_stderr(stderr: str) -> tuple[str, str, int | None]:
    """
    Extrae (report_content, leftover_stderr, tokens_used).

    Codex escribe en stderr:
      - banner de sesión
      - bloque 'user\n<prompt>'
      - bloque 'codex\n<respuesta>'
      - 'tokens used\nN'

    El leftover elimina el echo del prompt para no saturar el log.
    """
    # Tokens usados
    tokens: int | None = None
    tokens_match = re.search(r"^tokens used\s*\n(\d[\d\s]*)", stderr, re.MULTILINE)
    if tokens_match:
        tokens = int(tokens_match.group(1).replace(" ", "").replace("\xa0", "").replace("\u202f", ""))

    # Respuesta del modelo: entre "codex\n" y "tokens used" (o fin)
    match = re.search(
        r"^codex\s*\n(.*?)(?=^tokens used|\Z)",
        stderr,
        re.MULTILINE | re.DOTALL,
    )
    if match:
        report = match.group(1).strip()
        leftover = stderr[: match.start()] + stderr[match.end():]
    else:
        report = ""
        leftover = stderr

    # Eliminar el echo del prompt buscando anclas explícitas
    _user_m  = re.search(r'^user\s*$',        leftover, re.MULTILINE)
    _codex_m = re.search(r'^codex\s*$',       leftover, re.MULTILINE)
    _tok_m   = re.search(r'^tokens used\s*$', leftover, re.MULTILINE)
    if _user_m:
        _end = None
        if _codex_m and _codex_m.start() > _user_m.start():
            _end = _codex_m.start()
        elif _tok_m and _tok_m.start() > _user_m.start():
            _end = _tok_m.start()
        leftover = (
            (leftover[:_user_m.start()] + leftover[_end:]).strip()
            if _end is not None
            else leftover[:_user_m.start()].strip()
        )

    # Eliminar la línea "tokens used\nN" del leftover (ya la capturamos)
    leftover = re.sub(r"^tokens used\s*\n[\d\s]+", "", leftover, flags=re.MULTILINE).strip()

    return report, leftover, tokens


def extract_errors(stderr: str) -> list[str]:
    """Extrae líneas ERROR: del stderr de Codex, deduplicadas y sin el prefijo ERROR:."""
    errors = re.findall(r"^ERROR:.*$", stderr, re.MULTILINE)
    seen: set[str] = set()
    unique = [e for e in errors if not (e in seen or seen.add(e))]  # type: ignore[func-returns-value]
    return [e.removeprefix("ERROR:").strip() for e in unique]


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

    stdout = result.stdout.strip()
    stderr = result.stderr.strip()

    errors = extract_errors(stderr)
    if errors and not stdout:
        for msg in errors:
            print(f"[error] codex: {msg}", file=sys.stderr)
        output_file.parent.mkdir(parents=True, exist_ok=True)
        output_file.write_text(
            "--- STDERR ---\n\n" + "\n".join(errors) + "\n",
            encoding="utf-8",
        )
        return result.returncode if result.returncode != 0 else 1

    if stdout:
        report_content = stdout
        leftover_stderr = stderr
        tokens: int | None = None
        tokens_match = re.search(r"^tokens used\s*\n(\d[\d\s]*)", stderr, re.MULTILINE)
        if tokens_match:
            tokens = int(tokens_match.group(1).replace(" ", "").replace("\xa0", "").replace("\u202f", ""))
    else:
        report_content, leftover_stderr, tokens = extract_report_from_stderr(stderr)

    output_file.parent.mkdir(parents=True, exist_ok=True)

    # Incluir tokens como metadata al final del archivo para que agent.py los lea
    tokens_line = f"\n--- TOKENS ---\n\n{tokens}\n" if tokens is not None else ""

    output_file.write_text(
        report_content + "\n\n--- STDERR ---\n\n" + leftover_stderr + tokens_line + "\n",
        encoding="utf-8",
    )

    if report_content:
        return 0

    return result.returncode if result.returncode != 0 else 1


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