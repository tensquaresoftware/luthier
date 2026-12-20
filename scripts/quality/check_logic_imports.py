#!/usr/bin/env python3
"""Fail if logic imports UI, or Qt by default.

New gate. Luthier core/ must not import app/; some core modules import
QStandardPaths — that is a product exception, not the pack default.

Usage:
  python3 check_logic_imports.py
  python3 check_logic_imports.py --all
"""

from __future__ import annotations

import argparse
import ast
import json
import subprocess
import sys
from pathlib import Path

DEFAULTS = {
    "logic_roots": ["src/core/", "core/"],
    "ui_modules": ["app", "ui"],
    "qt_modules": ["PySide6", "PyQt5", "PyQt6", "PySide2"],
    "qt_allow_files": [],
    "qt_widget_needles": ["QtWidgets", "QWidget"],
}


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


def is_logic_file(rel: str, cfg: dict) -> bool:
    norm = rel.replace("\\", "/")
    return any(norm.startswith(prefix) for prefix in cfg.get("logic_roots", [])) and Path(
        norm
    ).suffix == ".py"


def collect_logic_files(root: Path, cfg: dict, *, all_files: bool, base: str) -> list[str]:
    if all_files or not git_lines(root, ["git", "rev-parse", "--is-inside-work-tree"]):
        found: list[str] = []
        for prefix in cfg.get("logic_roots", []):
            folder = root / prefix.rstrip("/")
            if not folder.exists():
                continue
            for path in folder.rglob("*.py"):
                rel = str(path.relative_to(root)).replace("\\", "/")
                if is_logic_file(rel, cfg):
                    found.append(rel)
        return sorted(found)

    names: set[str] = set()
    names.update(git_lines(root, ["git", "diff", "--name-only", "--diff-filter=ACMR", "HEAD"]))
    names.update(git_lines(root, ["git", "diff", "--name-only", "--diff-filter=ACMR", "--cached"]))
    names.update(git_lines(root, ["git", "ls-files", "--others", "--exclude-standard"]))
    if git_lines(root, ["git", "rev-parse", "--verify", base]):
        names.update(
            git_lines(root, ["git", "diff", "--name-only", "--diff-filter=ACMR", f"{base}...HEAD"])
        )
    return sorted(n for n in names if is_logic_file(n, cfg) and (root / n).is_file())


def module_root(name: str) -> str:
    return name.split(".", 1)[0]


def imported_names(tree: ast.AST) -> list[tuple[int, str]]:
    found: list[tuple[int, str]] = []
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                found.append((node.lineno, alias.name))
        elif isinstance(node, ast.ImportFrom):
            if node.level and not node.module:
                continue
            if node.module:
                found.append((node.lineno, node.module))
            for alias in node.names:
                if node.module:
                    found.append((node.lineno, f"{node.module}.{alias.name}"))
                else:
                    found.append((node.lineno, alias.name))
    return found


def is_ui_import(name: str, ui_modules: list[str]) -> bool:
    root = module_root(name)
    return root in ui_modules


def is_qt_import(name: str, qt_modules: list[str]) -> bool:
    root = module_root(name)
    return root in qt_modules


def is_widget_import(name: str, needles: list[str]) -> bool:
    return any(needle in name for needle in needles)


def analyse_file(root: Path, rel: str, cfg: dict) -> list[str]:
    path = root / rel
    text = path.read_text(encoding="utf-8", errors="replace")
    try:
        tree = ast.parse(text, filename=rel)
    except SyntaxError as exc:
        return [f"{rel}:{exc.lineno}: syntax error: {exc.msg}"]

    allowed_qt = {p.replace("\\", "/") for p in cfg.get("qt_allow_files", [])}
    ui_modules = list(cfg.get("ui_modules", []))
    qt_modules = list(cfg.get("qt_modules", []))
    widget_needles = list(cfg.get("qt_widget_needles", []))
    findings: list[str] = []
    for lineno, name in imported_names(tree):
        if is_ui_import(name, ui_modules):
            findings.append(f"{rel}:{lineno}: logic imports UI ({name})")
            continue
        if not is_qt_import(name, qt_modules):
            continue
        if rel not in allowed_qt:
            findings.append(f"{rel}:{lineno}: logic imports Qt ({name})")
            continue
        if is_widget_import(name, widget_needles):
            findings.append(f"{rel}:{lineno}: Qt exception must not import widgets ({name})")
    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description="Logic must not import UI or Qt by default")
    parser.add_argument("--root", default=".")
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()
    root = Path(args.root).resolve()
    cfg = load_config(root)

    if not cfg.get("logic_roots"):
        print("Logic import gate skipped (no logic roots).")
        return 0

    files = collect_logic_files(root, cfg, all_files=args.all, base=args.base)
    print(f"Logic import gate — {len(files)} file(s)")
    findings: list[str] = []
    for rel in files:
        findings.extend(analyse_file(root, rel, cfg))

    if not findings:
        print("Logic import gate OK.")
        return 0
    for item in findings:
        print(f"  {item}")
    print(
        "Logic import gate FAILED — logic must not import UI; Qt is forbidden by default.",
        file=sys.stderr,
    )
    return 1


if __name__ == "__main__":
    sys.exit(main())
