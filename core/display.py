"""Display helpers for UI-bound string values."""

from pathlib import Path

from core.paths import normalize_portable_path


def display_str(value: object) -> str:
    return "" if value is None else str(value)


def display_path(path: Path | str) -> str:
    return normalize_portable_path(str(path))
