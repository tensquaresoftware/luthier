#!/usr/bin/env python3
"""Comment gate on the git diff.

Simple lint: commented-out code, narrative openers, HTML, changelog comments.
Not a semantic 'why vs what' analyser. False positives are possible.

Usage:
  python3 lint_comments.py
  python3 lint_comments.py --base origin/main
  python3 lint_comments.py --all

Python files use only # comments (shebang excluded). C-style block
markers are not tracked in .py files.

If the requested git base is missing, the gate scans the current tree
as a first import. Findings stay blocking. --all remains diagnostic.
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

TEXT_SUFFIXES = {
    ".h",
    ".hpp",
    ".hh",
    ".cpp",
    ".cc",
    ".cxx",
    ".c",
    ".py",
    ".ts",
    ".tsx",
    ".js",
    ".jsx",
    ".mjs",
    ".cjs",
    ".astro",
    ".css",
    ".cmake",
    ".txt",
}
SKIP_PARTS = {
    ".git",
    "JuceLibraryCode",
    "juce_binarydata",
    "third_party",
    "third-party",
    "vendor",
    "node_modules",
    "Builds",
    "builds",
    ".venv",
    "venv",
    "__pycache__",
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
# Luthier tracks source under build/; comments in that folder stay in scope.
C_STYLE_SUFFIXES = {
    ".h",
    ".hpp",
    ".hh",
    ".cpp",
    ".cc",
    ".cxx",
    ".c",
    ".ts",
    ".tsx",
    ".js",
    ".jsx",
    ".mjs",
    ".cjs",
    ".astro",
}
LICENSE_MARKERS = ("copyright", "spdx-license", "licensed under", "all rights reserved")
NOLINT_RE = re.compile(r"\bNOLINT(NEXTLINE)?\b")
TODO_RE = re.compile(r"\b(TODO|FIXME|XXX)\b")
NARRATIVE_RE = re.compile(
    r"^\s*(this|the)\s+(function|method|class|file|constructor|destructor)\b",
    re.IGNORECASE,
)
HTML_RE = re.compile(r"</?[a-zA-Z][^>]*>")
JOURNAL_RE = re.compile(
    r"\b(created by|changed by|modified by|changed on|updated on|revision history)\b",
    re.IGNORECASE,
)
CODEISH_RE = re.compile(
    r"""(?x)
    ^\s*(
        \#\s*(include|define|ifdef|ifndef|endif|pragma)\b
      | (if|else|for|while|switch|return|break|continue|class|struct|enum)\b
      | [A-Za-z_]\w*(\s*::\s*[A-Za-z_]\w*)*\s*\(
      | [{}();]
    )
    """
)
EXCEPTION_RE = re.compile(
    r"^(?P<path>[^:]+):(?P<line>\d+)\s+(?P<date>\d{4}-\d{2}-\d{2})\s+(?P<reason>.+)$"
)


def git_lines(root: Path, command: list[str]) -> list[str]:
    try:
        out = subprocess.check_output(
            command, cwd=root, text=True, stderr=subprocess.DEVNULL
        ).strip()
    except (subprocess.CalledProcessError, FileNotFoundError):
        return []
    return [line for line in out.splitlines() if line]


def is_text_target(root: Path, rel: str) -> bool:
    path = Path(rel)
    if path.suffix.lower() not in TEXT_SUFFIXES and path.name != "CMakeLists.txt":
        return False
    if any(part in SKIP_PARTS for part in path.parts):
        return False
    return (root / rel).is_file()


def collect_changed_files(root: Path, base: str, head: str) -> list[str]:
    batches: list[list[str]] = []
    if head == "HEAD":
        batches.extend(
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
        batches.append(
            git_lines(
                root,
                ["git", "diff", "--name-only", "--diff-filter=ACMR", f"{base}...{head}"],
            )
        )
    return sorted({f for batch in batches for f in batch if is_text_target(root, f)})


def collect_all_files(root: Path) -> list[str]:
    tracked = git_lines(root, ["git", "ls-files"])
    tracked_targets = sorted(f for f in tracked if is_text_target(root, f))
    if tracked_targets:
        return tracked_targets
    files: list[str] = []
    for path in root.rglob("*"):
        if not path.is_file():
            continue
        rel = str(path.relative_to(root)).replace("\\", "/")
        if is_text_target(root, rel):
            files.append(rel)
    return sorted(files)


def parse_diff_line_ranges(root: Path, base: str, head: str) -> dict[str, set[int]]:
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
            if not is_text_target(root, rel):
                continue
            text = (root / rel).read_text(encoding="utf-8", errors="replace")
            ranges[rel] = set(range(1, len(text.splitlines()) + 1))
    return ranges


def load_exceptions(root: Path) -> set[tuple[str, int]]:
    path = root / "comment-exceptions.txt"
    allowed: set[tuple[str, int]] = set()
    if not path.is_file():
        return allowed
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        match = EXCEPTION_RE.match(line)
        if not match:
            print(
                f"comment-exceptions.txt: undated or malformed line: {raw}",
                file=sys.stderr,
            )
            sys.exit(2)
        allowed.add((match.group("path").replace("\\", "/"), int(match.group("line"))))
    return allowed


def extract_line_comment(line: str, suffix: str) -> str | None:
    stripped = line.strip()
    if suffix == ".py":
        if stripped.startswith("#") and not stripped.startswith("#!"):
            return stripped[1:].strip()
        return None
    if stripped.startswith("///") or stripped.startswith("//!"):
        return stripped[3:].strip()
    if stripped.startswith("//"):
        return stripped[2:].strip()
    if "/*" in stripped and "*/" in stripped:
        inner = stripped.split("/*", 1)[1].rsplit("*/", 1)[0]
        return inner.strip()
    return None


def scan_html_comment_line(raw: str, in_html: bool) -> tuple[bool, str | None]:
    """Collect <!-- --> comments. Used for .astro templates."""
    parts: list[str] = []
    i = 0
    n = len(raw)
    while i < n:
        if in_html:
            end = raw.find("-->", i)
            if end == -1:
                parts.append(raw[i:])
                break
            parts.append(raw[i:end])
            in_html = False
            i = end + 3
            continue
        start = raw.find("<!--", i)
        if start == -1:
            break
        in_html = True
        i = start + 4
    text = "".join(parts).strip()
    return in_html, text or None


def scan_css_line(raw: str, in_block: bool) -> tuple[bool, str | None]:
    """CSS comments are /* */ only. A // in url(https://...) is not a comment."""
    parts: list[str] = []
    i = 0
    n = len(raw)
    while i < n:
        ch = raw[i]
        nxt = raw[i + 1] if i + 1 < n else ""
        if in_block:
            if ch == "*" and nxt == "/":
                in_block = False
                i += 2
                continue
            parts.append(ch)
            i += 1
            continue
        if ch == "/" and nxt == "*":
            in_block = True
            i += 2
            continue
        i += 1
    text = "".join(parts).replace("*/", "").strip()
    return in_block, text or None


def scan_c_style_line(raw: str, in_block: bool) -> tuple[bool, str | None]:
    """Find C-style comments, ignoring /* and // inside strings.

    ESLint ignore globs such as 'dist/*' must not open a block comment.
    """
    parts: list[str] = []
    line_comment: str | None = None
    quote: str | None = None
    i = 0
    n = len(raw)
    while i < n:
        ch = raw[i]
        nxt = raw[i + 1] if i + 1 < n else ""
        if in_block:
            if ch == "*" and nxt == "/":
                in_block = False
                i += 2
                continue
            parts.append(ch)
            i += 1
            continue
        if quote is not None:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == quote:
                quote = None
            i += 1
            continue
        if ch in {"'", '"', "`"}:
            quote = ch
            i += 1
            continue
        if ch == "/" and nxt == "/":
            line_comment = raw[i + 2 :].lstrip("/").strip()
            break
        if ch == "/" and nxt == "*":
            in_block = True
            i += 2
            continue
        i += 1
    text: str | None = None
    if parts:
        text = "".join(parts).replace("*/", "").strip()
    if line_comment:
        text = line_comment if text is None else f"{text} {line_comment}".strip()
    return in_block, text or None


def is_license_context(lines: list[str], index: int) -> bool:
    window = " ".join(lines[: min(len(lines), 12)]).lower()
    if index > 12:
        return False
    return any(marker in window for marker in LICENSE_MARKERS)


def classify(comment: str) -> str | None:
    if not comment:
        return None
    if NOLINT_RE.search(comment) or TODO_RE.search(comment):
        return None
    if any(marker in comment.lower() for marker in LICENSE_MARKERS):
        return None
    if HTML_RE.search(comment):
        return "html-in-comment"
    if JOURNAL_RE.search(comment):
        return "journal-comment"
    if NARRATIVE_RE.search(comment):
        return "narrative-comment"
    if CODEISH_RE.search(comment):
        return "commented-out-code"
    return None


def analyse_file(
    root: Path,
    rel: str,
    changed: set[int] | None,
    exceptions: set[tuple[str, int]],
) -> list[str]:
    path = root / rel
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    findings: list[str] = []
    suffix = path.suffix.lower()
    in_block = False
    in_html = False
    for idx, raw in enumerate(lines, start=1):
        if suffix in C_STYLE_SUFFIXES:
            in_block, scanned = scan_c_style_line(raw, in_block)
            html_comment = None
            if suffix == ".astro":
                in_html, html_comment = scan_html_comment_line(raw, in_html)
            if changed is not None and idx not in changed:
                continue
            if (rel, idx) in exceptions:
                continue
            comment = scanned
            if html_comment:
                comment = html_comment if comment is None else f"{comment} {html_comment}".strip()
        elif suffix == ".css":
            in_block, scanned = scan_css_line(raw, in_block)
            if changed is not None and idx not in changed:
                continue
            if (rel, idx) in exceptions:
                continue
            comment = scanned
        elif suffix == ".py":
            if changed is not None and idx not in changed:
                continue
            if (rel, idx) in exceptions:
                continue
            comment = extract_line_comment(raw, suffix)
        else:
            if changed is not None and idx not in changed:
                if "/*" in raw and "*/" not in raw:
                    in_block = True
                elif "*/" in raw:
                    in_block = False
                continue
            if (rel, idx) in exceptions:
                continue
            comment = extract_line_comment(raw, suffix)
            if comment is None and in_block:
                comment = raw.replace("*/", "").replace("/*", "").strip()
            if "/*" in raw and "*/" not in raw:
                in_block = True
            elif "*/" in raw:
                in_block = False
        if comment is None:
            continue
        if is_license_context(lines, idx):
            continue
        kind = classify(comment)
        if kind:
            findings.append(f"[{kind}] {rel}:{idx}: {comment[:80]}")
    return findings


def main() -> int:
    parser = argparse.ArgumentParser(description="Comment gate on the diff")
    parser.add_argument("--root", default=".", help="Repository root")
    parser.add_argument("--base", default="origin/main")
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()
    root = Path(args.root).resolve()
    exceptions = load_exceptions(root)

    in_git = bool(git_lines(root, ["git", "rev-parse", "--is-inside-work-tree"]))
    if args.all or not in_git:
        files = collect_all_files(root)
        line_map = None
        mode = "full tree"
    elif not git_lines(root, ["git", "rev-parse", "--verify", args.base]):
        print(
            f"Comment gate — git base ref not found: {args.base}; "
            "scanning current tree as first import (blocking)."
        )
        files = collect_all_files(root)
        line_map = None
        mode = "first import"
    else:
        files = collect_changed_files(root, args.base, args.head)
        line_map = parse_diff_line_ranges(root, args.base, args.head)
        mode = "touched lines"

    print(f"Comment gate — {mode} ({len(files)} file(s))")
    findings: list[str] = []
    for rel in files:
        changed = None if line_map is None else line_map.get(rel, set())
        findings.extend(analyse_file(root, rel, changed, exceptions))

    if not findings:
        print("Comment gate OK.")
        return 0
    for item in findings:
        print(f"  {item}")
    if args.all:
        print(f"Diagnostic complete — {len(findings)} finding(s) (exit 0).")
        return 0
    print(f"Comment gate FAILED — {len(findings)} finding(s).", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
