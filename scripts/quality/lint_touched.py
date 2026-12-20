#!/usr/bin/env python3
"""Python quality gate — workshop metrics on the ticket diff.

Uses the standard library ast module. Does not use lizard.
Scopes and UI/glue markers come from quality-gate.json at the repo root.

Usage:
  python3 lint_touched.py
  python3 lint_touched.py --base origin/main
  python3 lint_touched.py --all
"""

from __future__ import annotations

import argparse
import ast
import json
import re
import subprocess
import sys
from collections import defaultdict
from dataclasses import dataclass
from pathlib import Path

DEFAULTS = {
    "scopes": ["src/", "core/", "app/", "tests/", "tools/"],
    "skip_path_parts": [
        "third_party",
        "third-party",
        "vendor",
        ".venv",
        "venv",
        "__pycache__",
    ],
    "ui_markers": ["src/app/", "/app/", "app/", "/ui/", "ui/"],
    "glue_markers": [],
    "max_nloc_logic": 40,
    "max_nloc_ui": 50,
    "max_params": 4,
    "max_ccn_logic": 10,
    "max_ccn_ui": 12,
    "max_nesting": 4,
    "max_py_useful_lines": 400,
}

NESTING_NODES = (
    ast.If,
    ast.For,
    ast.AsyncFor,
    ast.While,
    ast.With,
    ast.AsyncWith,
    ast.Try,
    ast.Match,
)


@dataclass(frozen=True)
class Finding:
    path: str
    kind: str
    detail: str
    severity: str
    score: float


def load_config(root: Path) -> dict:
    cfg = dict(DEFAULTS)
    path = root / "quality-gate.json"
    if path.is_file():
        cfg.update(json.loads(path.read_text(encoding="utf-8")))
    return cfg


def git_lines(root: Path, command: list[str]) -> list[str]:
    try:
        out = subprocess.check_output(
            command, cwd=root, text=True, stderr=subprocess.DEVNULL
        ).strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        return []
    return [line for line in out.splitlines() if line]


def is_gate_target(root: Path, rel: str, cfg: dict) -> bool:
    norm = rel.replace("\\", "/")
    if not any(norm.startswith(p) for p in cfg["scopes"]):
        return False
    path = Path(norm)
    if path.suffix.lower() != ".py":
        return False
    if any(skip in path.parts for skip in cfg["skip_path_parts"]):
        return False
    return (root / norm).is_file()


def collect_changed_files(root: Path, cfg: dict, base: str, head: str) -> list[str]:
    sets: list[list[str]] = []
    if head == "HEAD":
        sets.extend(
            [
                git_lines(root, ["git", "diff", "--name-only", "--diff-filter=ACMR", "HEAD"]),
                git_lines(
                    root, ["git", "diff", "--name-only", "--diff-filter=ACMR", "--cached"]
                ),
                git_lines(root, ["git", "ls-files", "--others", "--exclude-standard"]),
            ]
        )
    if git_lines(root, ["git", "rev-parse", "--verify", base]) and git_lines(
        root, ["git", "rev-parse", "--verify", head]
    ):
        sets.append(
            git_lines(
                root,
                ["git", "diff", "--name-only", "--diff-filter=ACMR", f"{base}...{head}"],
            )
        )
    return sorted({f for batch in sets for f in batch if is_gate_target(root, f, cfg)})


def collect_all_files(root: Path, cfg: dict) -> list[str]:
    tracked = git_lines(root, ["git", "ls-files"])
    if tracked:
        return sorted(f for f in tracked if is_gate_target(root, f, cfg))
    files: list[str] = []
    for prefix in cfg["scopes"]:
        folder = root / prefix.rstrip("/")
        if not folder.exists():
            continue
        for path in folder.rglob("*.py"):
            rel = str(path.relative_to(root)).replace("\\", "/")
            if is_gate_target(root, rel, cfg):
                files.append(rel)
    return sorted(set(files))


def is_relaxed_path(rel: str, cfg: dict) -> bool:
    norm = rel.replace("\\", "/")
    markers = list(cfg.get("ui_markers", [])) + list(cfg.get("glue_markers", []))
    return any(marker in norm or norm.startswith(marker.lstrip("/")) for marker in markers)


def useful_line_count(text: str) -> int:
    count = 0
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        count += 1
    return count


def parse_diff_line_ranges(root: Path, cfg: dict, base: str, head: str) -> dict[str, set[int]]:
    ranges: dict[str, set[int]] = defaultdict(set)
    hunk_re = re.compile(r"^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@")

    def ingest(diff_text: str) -> None:
        current: str | None = None
        for line in diff_text.splitlines():
            if line.startswith("+++ b/"):
                current = line[6:]
                continue
            if line.startswith("+++ /dev/null"):
                current = None
                continue
            match = hunk_re.match(line)
            if not match or current is None:
                continue
            start = int(match.group(1))
            count = int(match.group(2) or "1")
            if count == 0:
                continue
            for n in range(start, start + count):
                ranges[current].add(n)

    blobs: list[str] = []
    if head == "HEAD":
        for cmd in (["git", "diff", "-U0", "HEAD"], ["git", "diff", "-U0", "--cached"]):
            try:
                blobs.append(
                    subprocess.check_output(
                        cmd, cwd=root, text=True, stderr=subprocess.DEVNULL
                    )
                )
            except (subprocess.CalledProcessError, FileNotFoundError):
                pass
    if git_lines(root, ["git", "rev-parse", "--verify", base]) and git_lines(
        root, ["git", "rev-parse", "--verify", head]
    ):
        try:
            blobs.append(
                subprocess.check_output(
                    ["git", "diff", "-U0", f"{base}...{head}"],
                    cwd=root,
                    text=True,
                    stderr=subprocess.DEVNULL,
                )
            )
        except (subprocess.CalledProcessError, FileNotFoundError):
            pass
    for blob in blobs:
        ingest(blob)

    if head == "HEAD":
        for rel in git_lines(root, ["git", "ls-files", "--others", "--exclude-standard"]):
            if not is_gate_target(root, rel, cfg):
                continue
            text = (root / rel).read_text(encoding="utf-8", errors="replace")
            ranges[rel] = set(range(1, len(text.splitlines()) + 1))
    return ranges


def function_intersects(start: int, end: int, changed: set[int] | None) -> bool:
    if changed is None:
        return True
    if not changed:
        return False
    return any(line in changed for line in range(start, end + 1))


def severity_for_nloc(nloc: int, limit: int) -> str:
    if nloc >= limit * 2:
        return "critical"
    if nloc >= int(limit * 1.4):
        return "serious"
    return "light"


def severity_for_ccn(ccn: int, limit: int) -> str:
    if ccn >= limit + 8:
        return "critical"
    if ccn >= limit + 3:
        return "serious"
    return "light"


def severity_for_file(useful: int) -> str:
    if useful >= 800:
        return "critical"
    if useful >= 550:
        return "serious"
    return "light"


def base_file_useful_lines(root: Path, rel: str, base: str) -> int | None:
    if not git_lines(root, ["git", "rev-parse", "--verify", base]):
        return None
    try:
        blob = subprocess.check_output(
            ["git", "show", f"{base}:{rel}"],
            cwd=root,
            text=True,
            stderr=subprocess.DEVNULL,
        )
    except (subprocess.CalledProcessError, FileNotFoundError):
        return None
    return useful_line_count(blob)


def parameter_count(node: ast.FunctionDef | ast.AsyncFunctionDef) -> int:
    args = node.args
    names = [a.arg for a in (*args.posonlyargs, *args.args, *args.kwonlyargs)]
    if args.vararg:
        names.append(args.vararg.arg)
    if args.kwarg:
        names.append(args.kwarg.arg)
    if names and names[0] in {"self", "cls"}:
        names = names[1:]
    return len(names)


class McCabeVisitor(ast.NodeVisitor):
    def __init__(self) -> None:
        self.value = 1

    def visit_If(self, node: ast.If) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_IfExp(self, node: ast.IfExp) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_For(self, node: ast.For) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_AsyncFor(self, node: ast.AsyncFor) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_While(self, node: ast.While) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_ExceptHandler(self, node: ast.ExceptHandler) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_With(self, node: ast.With) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_AsyncWith(self, node: ast.AsyncWith) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_Assert(self, node: ast.Assert) -> None:
        self.value += 1
        self.generic_visit(node)

    def visit_BoolOp(self, node: ast.BoolOp) -> None:
        self.value += max(0, len(node.values) - 1)
        self.generic_visit(node)

    def visit_comprehension(self, node: ast.comprehension) -> None:
        self.value += len(node.ifs)
        self.generic_visit(node)

    def visit_Match(self, node: ast.Match) -> None:
        self.value += max(0, len(node.cases) - 1)
        self.generic_visit(node)

    def visit_FunctionDef(self, node: ast.FunctionDef) -> None:
        return

    def visit_AsyncFunctionDef(self, node: ast.AsyncFunctionDef) -> None:
        return

    def visit_ClassDef(self, node: ast.ClassDef) -> None:
        return


def cyclomatic_complexity(node: ast.AST) -> int:
    visitor = McCabeVisitor()
    for child in ast.iter_child_nodes(node):
        visitor.visit(child)
    return visitor.value


def max_nesting(node: ast.AST) -> int:
    def walk(current: ast.AST, depth: int) -> int:
        best = depth
        for child in ast.iter_child_nodes(current):
            if isinstance(child, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
                continue
            next_depth = depth + 1 if isinstance(child, NESTING_NODES) else depth
            best = max(best, walk(child, next_depth))
        return best

    return walk(node, 0)


def iter_functions(tree: ast.AST) -> list[ast.FunctionDef | ast.AsyncFunctionDef]:
    found: list[ast.FunctionDef | ast.AsyncFunctionDef] = []
    for node in ast.walk(tree):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            found.append(node)
    return found


def function_useful_lines(lines: list[str], start: int, end: int) -> int:
    chunk = "\n".join(lines[start - 1 : end])
    return useful_line_count(chunk)


def analyse_file(
    root: Path,
    rel: str,
    cfg: dict,
    *,
    changed_lines: set[int] | None,
    base: str | None,
    full_tree: bool,
) -> list[Finding]:
    path = root / rel
    text = path.read_text(encoding="utf-8", errors="replace")
    lines = text.splitlines()
    findings: list[Finding] = []
    relaxed = is_relaxed_path(rel, cfg)
    max_nloc = int(cfg["max_nloc_ui"] if relaxed else cfg["max_nloc_logic"])
    max_ccn = int(cfg["max_ccn_ui"] if relaxed else cfg["max_ccn_logic"])
    max_params = int(cfg["max_params"])
    max_nest = int(cfg["max_nesting"])
    max_useful = int(cfg["max_py_useful_lines"])

    useful = useful_line_count(text)
    if useful > max_useful:
        report_file = full_tree
        if not full_tree and base is not None:
            before = base_file_useful_lines(root, rel, base)
            report_file = before is None or useful > before
        elif not full_tree and base is None:
            report_file = True
        if report_file:
            findings.append(
                Finding(
                    path=rel,
                    kind="file-size",
                    detail=f"useful lines {useful} > {max_useful}",
                    severity=severity_for_file(useful),
                    score=float(useful),
                )
            )

    try:
        tree = ast.parse(text, filename=rel)
    except SyntaxError as exc:
        findings.append(
            Finding(
                path=rel,
                kind="syntax",
                detail=f"syntax error: {exc.msg} (L{exc.lineno})",
                severity="critical",
                score=1000.0,
            )
        )
        return findings

    for fn in iter_functions(tree):
        start = int(fn.lineno)
        end = int(fn.end_lineno or fn.lineno)
        if not function_intersects(start, end, changed_lines):
            continue
        nloc = function_useful_lines(lines, start, end)
        params = parameter_count(fn)
        ccn = cyclomatic_complexity(fn)
        nesting = max_nesting(fn)
        name = fn.name
        if nloc > max_nloc:
            findings.append(
                Finding(
                    path=rel,
                    kind="function-length",
                    detail=f"{name} nloc={nloc} > {max_nloc} (L{start}-{end})",
                    severity=severity_for_nloc(nloc, max_nloc),
                    score=float(nloc),
                )
            )
        if params > max_params:
            findings.append(
                Finding(
                    path=rel,
                    kind="parameters",
                    detail=f"{name} params={params} > {max_params} (L{start})",
                    severity="serious" if params >= 7 else "light",
                    score=float(params),
                )
            )
        if ccn > max_ccn:
            findings.append(
                Finding(
                    path=rel,
                    kind="complexity",
                    detail=f"{name} ccn={ccn} > {max_ccn} (L{start})",
                    severity=severity_for_ccn(ccn, max_ccn),
                    score=float(ccn),
                )
            )
        if nesting > max_nest:
            findings.append(
                Finding(
                    path=rel,
                    kind="nesting",
                    detail=f"{name} nesting={nesting} > {max_nest} (L{start})",
                    severity="serious" if nesting >= 7 else "light",
                    score=float(nesting),
                )
            )
    return findings


def print_report(findings: list[Finding]) -> None:
    if not findings:
        print("Quality gate OK — no threshold violations.")
        return
    by_sev: dict[str, list[Finding]] = defaultdict(list)
    for finding in findings:
        by_sev[finding.severity].append(finding)
    for sev in ("critical", "serious", "light"):
        items = by_sev.get(sev, [])
        if not items:
            continue
        print(f"\n=== {sev.upper()} ({len(items)}) ===")
        for item in sorted(items, key=lambda x: (-x.score, x.path, x.detail)):
            print(f"  [{item.kind}] {item.path}: {item.detail}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Python quality gate on the diff")
    parser.add_argument("--root", default=".")
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()
    root = Path(args.root).resolve()
    cfg = load_config(root)

    in_git = bool(git_lines(root, ["git", "rev-parse", "--is-inside-work-tree"]))
    full_tree = args.all or not in_git
    if not full_tree and not git_lines(root, ["git", "rev-parse", "--verify", args.base]):
        print(f"Quality gate FAILED — git base ref not found: {args.base}", file=sys.stderr)
        return 1

    files = (
        collect_all_files(root, cfg)
        if full_tree
        else collect_changed_files(root, cfg, args.base, args.head)
    )
    if not files:
        print("No Python files in gate scopes — quality gate OK.")
        return 0

    mode = "full tree" if full_tree else "touched files (hunk-aware)"
    print(f"Quality gate — {mode} ({len(files)} file(s))")
    if not full_tree:
        for rel in files:
            print(f"  - {rel}")

    line_map = None if full_tree else parse_diff_line_ranges(root, cfg, args.base, args.head)
    findings: list[Finding] = []
    for rel in files:
        changed = None if full_tree else line_map.get(rel, set())
        findings.extend(
            analyse_file(
                root,
                rel,
                cfg,
                changed_lines=changed,
                base=None if full_tree else args.base,
                full_tree=full_tree,
            )
        )

    print_report(findings)
    if findings:
        if full_tree:
            print(
                f"\nDiagnostic complete — {len(findings)} finding(s) in the tree (exit 0)."
            )
            return 0
        print(
            f"\nQuality gate FAILED — {len(findings)} finding(s). "
            "Fix signals on changed functions; do not redesign unrelated code.",
            file=sys.stderr,
        )
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
