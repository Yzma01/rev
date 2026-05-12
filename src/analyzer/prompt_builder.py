#!/usr/bin/env python3
from __future__ import annotations

import argparse
from pathlib import Path


SCOPE_MEMORY_FILES = {
    "frontend": "front.md",
    "backend": "back.md",
    "db": "db.md",
}

SKIP_COLLECTOR_FILES = {
    "techs.txt",
    "files_changed.txt",
    "structure.txt",
    "structure.compact.txt",
    # Salidas internas del pipeline — no son collector outputs
    "raw_output.txt",
    "context.md",
    "report.md",
}


def read_file(path: Path) -> str:
    if not path.exists():
        return ""
    return path.read_text(encoding="utf-8", errors="replace")


def section(title: str, content: str) -> str:
    content = content.strip()
    if not content:
        content = "_No content._"
    return f"\n\n# {title}\n\n{content}\n"


def compact_path_for(cache_dir: Path, name: str) -> Path:
    if name.endswith(".txt"):
        return cache_dir / name.replace(".txt", ".compact.txt")
    if name.endswith(".patch"):
        return cache_dir / name.replace(".patch", ".compact.patch")
    return cache_dir / name


def read_prefer_compact(cache_dir: Path, name: str) -> str:
    compact = compact_path_for(cache_dir, name)
    raw = cache_dir / name

    if compact.exists():
        return read_file(compact)

    return read_file(raw)


def collector_outputs(cache_dir: Path) -> list[Path]:
    # Archivos internos del pipeline que nunca deben incluirse como collector output
    skip_compact = {
        "structure.compact.txt",
        "techs.compact.txt",
        "files_changed.compact.txt",
        "raw_output.compact.txt",
        "context.compact.txt",
        "report.compact.txt",
    }

    compact_files = sorted(cache_dir.glob("*.compact.txt"))

    if compact_files:
        return [file for file in compact_files if file.name not in skip_compact]

    return [
        file
        for file in sorted(cache_dir.glob("*.txt"))
        if file.name not in SKIP_COLLECTOR_FILES
    ]


def build_context(rev_root: Path, project: str, scope: str) -> str:
    data_dir = rev_root / "data"
    cache_dir = data_dir / "cache" / project / scope

    # Ruta corregida: el prompt vive en src/analyzer/prompts/review.md
    prompt_path = rev_root / "src" / "analyzer" / "prompts" / "review.md"
    prompt_template = read_file(prompt_path)

    if not prompt_template:
        import sys
        print(f"[warn] review prompt not found: {prompt_path}", file=sys.stderr)

    global_memory = read_file(data_dir / "standards" / "global.md")

    memory_file = SCOPE_MEMORY_FILES.get(scope)
    scope_memory = ""
    if memory_file:
        scope_memory = read_file(data_dir / "memories" / project / memory_file)

    diff = read_prefer_compact(cache_dir, "diff.patch")

    parts: list[str] = []

    parts.append(prompt_template)
    parts.append(section("Project", project))
    parts.append(section("Scope", scope))
    parts.append(section("Global Standards", global_memory))
    parts.append(section("Scope Memory", scope_memory))
    parts.append(section("Detected Technologies", read_file(cache_dir / "techs.txt")))
    parts.append(section("Changed Files", read_file(cache_dir / "files_changed.txt")))
    parts.append(section("Structure", read_prefer_compact(cache_dir, "structure.txt")))

    for file in collector_outputs(cache_dir):
        parts.append(section(f"Collector Output: {file.name}", read_file(file)))

    if diff.strip() and diff.strip() != "_No diff provided._":
        parts.append(
            section(
                "Review Mode",
                "Diff-based review. Review only the changed code and directly related context.",
            )
        )
    else:
        parts.append(
            section(
                "Review Mode",
                "Baseline context review. No diff was provided. Summarize architecture risks and setup observations only.",
            )
        )

    parts.append(section("Diff", diff))

    return "\n".join(parts).strip() + "\n"


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", required=True)
    parser.add_argument("--project", required=True)
    parser.add_argument("--scope", required=True, choices=["frontend", "backend", "db"])
    parser.add_argument("--output", required=True)

    args = parser.parse_args()

    rev_root = Path(args.root).resolve()
    output = Path(args.output).resolve()

    content = build_context(rev_root, args.project, args.scope)

    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(content, encoding="utf-8")


if __name__ == "__main__":
    main()