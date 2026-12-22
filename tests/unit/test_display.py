"""Display helpers used by status messages."""

from core.display import display_path, display_str


def test_display_str_none_is_empty() -> None:
    assert display_str(None) == ""


def test_display_path_normalizes_separators() -> None:
    assert display_path(r"C:\Example\dev\Plugin") == "C:/Example/dev/Plugin"
