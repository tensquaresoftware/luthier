"""Projucer-inspired dark theme: palette and Qt stylesheet."""

from pathlib import Path

from PySide6.QtCore import QStandardPaths
from PySide6.QtWidgets import QApplication

from core.accent_colors import DEFAULT_ACCENT_COLOR, normalize_accent_color

_CHECK_SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">'
    '<path d="M3.5 8.4 L6.6 11.4 L12.5 4.8" fill="none" stroke="{color}" '
    'stroke-width="2.0" stroke-linecap="round" stroke-linejoin="round"/></svg>'
)

_CARET_SVG = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 12 12">'
    '<path d="M2.5 4.5 L6 8 L9.5 4.5" fill="none" stroke="{color}" '
    'stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>'
)

_current_accent = DEFAULT_ACCENT_COLOR


def accent_color() -> str:
    """Return the active UI accent colour."""
    return _current_accent


def set_accent_color(color: str) -> str:
    """Set the active accent colour; returns the normalized preset used."""
    global _current_accent
    _current_accent = normalize_accent_color(color)
    return _current_accent


def apply_accent_theme(app: QApplication, color: str) -> str:
    """Update accent colour and re-apply the global stylesheet."""
    normalized = set_accent_color(color)
    app.setStyleSheet(build_stylesheet())
    return normalized


def _lighten(color: str, amount: float) -> str:
    """Mix a hex colour toward white by `amount` (0..1)."""
    channels = (int(color[i : i + 2], 16) for i in (1, 3, 5))
    mixed = (round(c + (255 - c) * amount) for c in channels)
    return "#" + "".join(f"{value:02X}" for value in mixed)


def _darken(color: str, amount: float) -> str:
    """Mix a hex colour toward black by `amount` (0..1)."""
    channels = (int(color[i : i + 2], 16) for i in (1, 3, 5))
    mixed = (round(c * (1.0 - amount)) for c in channels)
    return "#" + "".join(f"{value:02X}" for value in mixed)


def _blend(color_a: str, color_b: str, ratio: float) -> str:
    """Blend color_a toward color_b; ratio 0 keeps a, 1 returns b."""
    pairs = zip(
        (int(color_a[i : i + 2], 16) for i in (1, 3, 5)),
        (int(color_b[i : i + 2], 16) for i in (1, 3, 5)),
        strict=True,
    )
    return "#" + "".join(f"{round(a + (b - a) * ratio):02X}" for a, b in pairs)


def _icon_url(name: str, svg: str, color: str) -> str:
    """Write a colour-themed SVG into the cache dir and return its file URL path."""
    cache = Path(QStandardPaths.writableLocation(QStandardPaths.StandardLocation.CacheLocation))
    cache.mkdir(parents=True, exist_ok=True)
    path = cache / name
    path.write_text(svg.format(color=color), encoding="utf-8")
    return path.as_posix()


class Palette:
    BG_MAIN = "#323e44"
    BG_SIDEBAR = "#2b343a"
    BG_BAR = "#2b343a"
    BG_INPUT = "#262f34"
    BG_DISABLED = "#3a444a"
    BORDER = "#44525a"
    TEXT = "#e8eaeb"
    TEXT_DIM = "#9aa6ac"
    TEXT_MUTED = _blend(TEXT_DIM, BG_MAIN, 0.28)
    ERR = "#f44336"
    ERR_DARK = _darken("#f44336", 0.22)

    @classmethod
    def ACCENT(cls) -> str:
        return _current_accent

    @classmethod
    def PRIMARY(cls) -> str:
        return _current_accent

    @classmethod
    def PRIMARY_HOVER(cls) -> str:
        return _lighten(_current_accent, 0.12)

    @classmethod
    def PRIMARY_DARK(cls) -> str:
        return _darken(_current_accent, 0.28)


def build_stylesheet() -> str:
    from app.theme_styles import build_stylesheet as assemble_stylesheet

    return assemble_stylesheet()
