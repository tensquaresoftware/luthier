#!/usr/bin/env python3
"""Fail if tracked text files contain personal machine paths or sync-folder roots.

Patterns are built from parts so this script can live in a product tree
without matching itself.

Usage:
  python3 check_machine_paths.py
  python3 check_machine_paths.py --root /path/to/repo
"""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

SKIP_PARTS = {
    ".git",
    "Builds",
    "builds",
    "node_modules",
    "JuceLibraryCode",
    "__pycache__",
    ".venv",
    "venv",
    ".pytest_cache",
    ".ruff_cache",
    ".expo",
    ".astro",
    "dist",
    "web-build",
    "coverage",
    ".metro-health-check",
    "_local",
}
# Luthier tracks source under build/ (generate_icons.py). Do not skip that folder.
SKIP_SUFFIXES = {
    ".png",
    ".jpg",
    ".jpeg",
    ".gif",
    ".webp",
    ".ico",
    ".pdf",
    ".zip",
    ".vst3",
    ".exe",
    ".dll",
    ".dylib",
    ".so",
    ".a",
    ".o",
    ".obj",
    ".pyc",
}
BLOCKED_NAMES = {"CMakeUserPresets.json", ".env", "credentials.json"}
ALLOWED_TRACKED_LOCAL = {"templates/CMakeUserPresets.json"}


def patterns() -> list[tuple[str, str]]:
    users = "/" + "Users/"
    win_users = "C:/" + "Users/"
    win_users_bs = "C:\\" + "Users\\"
    dropbox = "Drop" + "box"
    cloud = "Cloud" + "Storage/" + dropbox
    volumes_home = "/" + "Volumes/" + "Guillaume/"
    return [
        ("unix-home", users),
        ("windows-home", win_users),
        ("windows-home", win_users_bs),
        ("dropbox", dropbox),
        ("dropbox-cloud", cloud),
        ("personal-volume", volumes_home),
    ]


def git_tracked(root: Path) -> list[str]:
    try:
        out = subprocess.check_output(
            ["git", "ls-files"], cwd=root, text=True, stderr=subprocess.DEVNULL
        )
    except (subprocess.CalledProcessError, FileNotFoundError):
        return []
    return [line for line in out.splitlines() if line]


def iter_files(root: Path) -> list[str]:
    tracked = git_tracked(root)
    if tracked:
        return tracked
    files: list[str] = []
    for path in root.rglob("*"):
        if path.is_file():
            files.append(str(path.relative_to(root)).replace("\\", "/"))
    return files


def is_allowed_tracked_local(rel: str) -> bool:
    return rel.replace("\\", "/") in ALLOWED_TRACKED_LOCAL


def is_blocked_local_name(rel: str) -> bool:
    if is_allowed_tracked_local(rel):
        return False
    return Path(rel).name in BLOCKED_NAMES


def is_skipped(rel: str) -> bool:
    path = Path(rel)
    if is_blocked_local_name(rel):
        return False
    if any(part in SKIP_PARTS for part in path.parts):
        return True
    if path.suffix.lower() in SKIP_SUFFIXES:
        return True
    return False


def main() -> int:
    parser = argparse.ArgumentParser(description="Machine-path gate")
    parser.add_argument("--root", default=".")
    args = parser.parse_args()
    root = Path(args.root).resolve()
    compiled = patterns()
    findings: list[str] = []

    for rel in iter_files(root):
        if is_blocked_local_name(rel):
            findings.append(f"[tracked-local-file] {rel}: must stay out of Git")
            continue
        if is_skipped(rel):
            continue
        path = root / rel
        if not path.is_file():
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        for idx, line in enumerate(text.splitlines(), start=1):
            for kind, needle in compiled:
                if needle in line:
                    findings.append(f"[{kind}] {rel}:{idx}: {needle}")

    print(f"Machine-path gate — {root}")
    if not findings:
        print("Machine-path gate OK.")
        return 0
    for item in findings:
        print(f"  {item}")
    print(f"Machine-path gate FAILED — {len(findings)} finding(s).", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
