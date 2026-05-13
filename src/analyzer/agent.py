#!/usr/bin/env python3
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path


# ---------------------------------------------------------------------------
# Markdown → JSON parser
# ---------------------------------------------------------------------------

def parse_summary(text: str) -> dict[str, int]:
    summary: dict[str, int] = {"critical": 0, "high": 0, "medium": 0, "low": 0}
    for key in summary:
        m = re.search(rf"^\s*-\s*{key}\s*:\s*(\d+)", text, re.IGNORECASE | re.MULTILINE)
        if m:
            summary[key] = int(m.group(1))
    return summary


def parse_findings(text: str) -> list[dict]:
    findings = []
    blocks = re.split(r"^###\s+", text, flags=re.MULTILINE)
    for block in blocks[1:]:
        lines = block.strip().splitlines()
        if not lines:
            continue

        header = lines[0].strip()
        body = "\n".join(lines[1:])

        sev_match = re.match(r"\[(\w+)\]\s+(.*)", header)
        severity = sev_match.group(1).lower() if sev_match else "unknown"
        title = sev_match.group(2).strip() if sev_match else header

        def field(name: str) -> str:
            m = re.search(rf"^\s*-\s*{name}\s*:\s*(.+)", body, re.IGNORECASE | re.MULTILINE)
            return m.group(1).strip() if m else ""

        raw_line = strip_md(field("Line"))
        findings.append({
            "severity": severity,
            "title": strip_md(title),
            "scope": strip_md(field("Scope")),
            "file": strip_md(field("File")),
            "line": int(raw_line) if raw_line.isdigit() else raw_line,
            "issue": strip_md(field("Issue")),
            "why_it_matters": strip_md(field("Why it matters")),
            "suggested_fix": strip_md(field("Suggested fix")),
        })
    return findings


def parse_notes(text: str) -> list[str]:
    m = re.search(r"^##\s+Notes\s*\n(.*?)(?=^##|\Z)", text, re.MULTILINE | re.DOTALL)
    if not m:
        return []
    block = m.group(1).strip()
    return [l.strip().lstrip("-").strip() for l in block.splitlines() if l.strip().lstrip("-").strip()]


def strip_md(value: str) -> str:
    """Elimina marcado inline de markdown de un valor de campo."""
    value = re.sub(r"```[a-z]*\n?", "", value)
    value = re.sub(r"`([^`]*)`", r"\1", value)
    value = re.sub(r"\*\*([^*]*)\*\*", r"\1", value)
    value = re.sub(r"\*([^*]*)\*", r"\1", value)
    value = re.sub(r"(?<![\w])_([^_]+)_(?![\w])", r"\1", value)
    return value.strip()


def markdown_to_json(report_md: str) -> dict:
    return {
        "summary": parse_summary(report_md),
        "findings": parse_findings(report_md),
        "notes": parse_notes(report_md),
    }


# ---------------------------------------------------------------------------
# Raw output parser — separa las secciones de raw_output.txt
# ---------------------------------------------------------------------------

def parse_raw_output(raw_text: str) -> tuple[str, str, int | None]:
    """Retorna (report_content, stderr_content, tokens)."""
    tokens: int | None = None
    tokens_match = re.search(r"--- TOKENS ---\s*\n\s*(\d+)", raw_text)
    if tokens_match:
        tokens = int(tokens_match.group(1))
        raw_text = raw_text[: tokens_match.start()].rstrip()

    if "--- STDERR ---" in raw_text:
        report_content, stderr_content = raw_text.split("--- STDERR ---", 1)
    else:
        report_content = raw_text
        stderr_content = ""

    return report_content.strip(), stderr_content.strip(), tokens


# ---------------------------------------------------------------------------
# Analytics
# ---------------------------------------------------------------------------

def record_token_usage(
    analytics_base: Path,
    project: str,
    scope: str,
    run_slug: str,
    tokens: int | None,
    model: str,
    review_mode: str,
    findings_count: int,
    summary: dict[str, int],
    timestamp: str,
) -> None:
    """Agrega una línea JSONL al registro de tokens de este proyecto/scope."""
    # Separar por año y mes para facilitar análisis histórico
    ts_dt = datetime.fromisoformat(timestamp)
    year  = ts_dt.strftime("%Y")
    month = ts_dt.strftime("%m")

    analytics_dir = analytics_base / project / scope / year / month
    analytics_dir.mkdir(parents=True, exist_ok=True)

    record = {
        "ts": timestamp,
        "run": run_slug,
        "tokens": tokens,
        "model": model or "unknown",
        "review_mode": review_mode,
        "findings": findings_count,
        "summary": summary,
    }

    tokens_log = analytics_dir / "tokens.jsonl"
    with tokens_log.open("a", encoding="utf-8") as f:
        f.write(json.dumps(record, ensure_ascii=False) + "\n")


# ---------------------------------------------------------------------------
# Run slug
# ---------------------------------------------------------------------------

def build_slug(context_md: str, scope: str) -> str:
    parts: list[str] = [scope]
    parts.append("diff" if "Diff-based review" in context_md else "baseline")

    techs_m = re.search(r"^# Detected Technologies\s*\n(.*?)(?=^#|\Z)", context_md, re.MULTILINE | re.DOTALL)
    if techs_m:
        tech_lines = [l.strip() for l in techs_m.group(1).splitlines() if l.strip()]
        tech_names = [t.split(":")[-1] for t in tech_lines if ":" in t]
        if tech_names:
            parts.append("-".join(tech_names[:2]))

    return "_".join(parts)


# ---------------------------------------------------------------------------
# Versioned report directory
# ---------------------------------------------------------------------------

def make_report_dir(reports_base: Path, project: str, scope: str, slug: str) -> Path:
    ts = datetime.now(tz=timezone.utc).strftime("%Y-%m-%d_%H%M%S")
    run_dir = reports_base / project / scope / f"{ts}_{slug}"
    run_dir.mkdir(parents=True, exist_ok=True)

    latest = reports_base / project / scope / "latest"
    try:
        if latest.is_symlink() or latest.exists():
            latest.unlink()
    except OSError:
        pass
    latest.symlink_to(run_dir.name)

    return run_dir


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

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
    reports_base = rev_root / "data" / "reports"
    analytics_base = rev_root / "data" / "analytics"

    context_file = cache_dir / "context.md"
    raw_output = cache_dir / "raw_output.txt"
    report_md_cache = cache_dir / "report.md"
    report_json_cache = cache_dir / "report.json"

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

    raw_text = raw_output.read_text(encoding="utf-8", errors="replace")
    report_content, stderr_content, tokens = parse_raw_output(raw_text)

    if stderr_content:
        # Truncar si es muy largo (probablemente es el echo del prompt)
        if len(stderr_content) > 500:
            preview = stderr_content[:300].strip()
            print(f"[warn] codex stderr (truncated):\n{preview}\n...", file=sys.stderr)
        else:
            print(f"[warn] codex stderr:\n{stderr_content}", file=sys.stderr)

    if not report_content:
        print("[error] codex produced no report content", file=sys.stderr)
        raise SystemExit(1)

    # MD y JSON en cache
    report_md_cache.write_text(report_content + "\n", encoding="utf-8")
    report_data = markdown_to_json(report_content)
    report_json_cache.write_text(json.dumps(report_data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # Directorio versionado
    context_text = context_file.read_text(encoding="utf-8", errors="replace")
    slug = build_slug(context_text, args.scope)
    now = datetime.now(tz=timezone.utc)
    ts_str = now.strftime("%Y-%m-%d_%H%M%S")
    run_dir = reports_base / args.project / args.scope / now.strftime("%Y") / now.strftime("%m") / f"{ts_str}_{slug}"
    run_dir.mkdir(parents=True, exist_ok=True)

    latest = reports_base / args.project / args.scope / "latest"  # apunta siempre al run más reciente sin importar el mes
    try:
        if latest.is_symlink() or latest.exists():
            latest.unlink()
    except OSError:
        pass
    latest.symlink_to(run_dir.name)

    for src, dst_name in [
        (report_md_cache,   "report.md"),
        (report_json_cache, "report.json"),
        (raw_output,        "raw_output.txt"),
        (context_file,      "context.md"),
    ]:
        if src.exists():
            shutil.copy2(src, run_dir / dst_name)

    # Analytics — registro de tokens
    review_mode = "diff" if "Diff-based review" in context_text else "baseline"
    findings_count = len(report_data.get("findings", []))

    record_token_usage(
        analytics_base=analytics_base,
        project=args.project,
        scope=args.scope,
        run_slug=f"{ts_str}_{slug}",
        tokens=tokens,
        model=args.model,
        review_mode=review_mode,
        findings_count=findings_count,
        summary=report_data.get("summary", {}),
        timestamp=now.isoformat(),
    )

    tokens_str = f"{tokens:,}" if tokens is not None else "unknown"
    print(f"[info] report: {run_dir}/report.md", file=sys.stderr)
    print(f"[info] json:   {run_dir}/report.json", file=sys.stderr)
    print(f"[info] tokens: {tokens_str} → data/analytics/{args.project}/{args.scope}/{now.strftime('%Y/%m')}/tokens.jsonl", file=sys.stderr)
    print(f"[info] latest: {reports_base / args.project / args.scope}/latest", file=sys.stderr)


if __name__ == "__main__":
    main()