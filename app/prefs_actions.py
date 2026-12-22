"""Import and export actions for the Preferences tab."""

import contextlib
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

from PySide6.QtWidgets import QFileDialog, QMessageBox, QWidget

from app.pages.preferences import PreferencesPage
from core.app_state import AppState
from core.display import display_path

StatusFn = Callable[[str, bool], None]


@dataclass(frozen=True)
class PrefsContext:
    window: QWidget
    prefs_page: PreferencesPage
    app_state: AppState
    set_status: StatusFn
    on_imported: Callable[[], None]


def _remember_profile_dir(app_state: AppState, path: str) -> None:
    app_state.remember_prefs_profile_dir(path)
    with contextlib.suppress(OSError):
        app_state.save()


def import_preferences(ctx: PrefsContext) -> None:
    path, _ = QFileDialog.getOpenFileName(
        ctx.window,
        "Import Preferences",
        ctx.app_state.prefs_profile_dir(),
        "JSON (*.json);;All files (*)",
    )
    if not path:
        return
    _remember_profile_dir(ctx.app_state, path)
    ok, message = ctx.prefs_page.import_from_file(path)
    if ok:
        ctx.on_imported()
        ctx.set_status(f"Preferences imported from {display_path(path)}.", True)
    else:
        QMessageBox.warning(ctx.window, "Import Preferences", message)
        ctx.set_status("Preferences import failed.", False)


def export_preferences(ctx: PrefsContext) -> None:
    start_dir = ctx.app_state.prefs_profile_dir()
    path, _ = QFileDialog.getSaveFileName(
        ctx.window,
        "Export Preferences",
        str(Path(start_dir) / "preferences.json"),
        "JSON (*.json);;All files (*)",
    )
    if not path:
        return
    _remember_profile_dir(ctx.app_state, path)
    ok, message = ctx.prefs_page.export_to_file(path)
    if ok:
        ctx.set_status(f"Preferences exported to {display_path(path)}.", True)
    else:
        QMessageBox.warning(ctx.window, "Export Preferences", message)
        ctx.set_status("Preferences export failed.", False)
