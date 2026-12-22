"""AD-8 guard: Qt-free core modules must not load Qt on first import."""

import subprocess
import sys
from pathlib import Path

import pytest

_REPO_ROOT = Path(__file__).resolve().parents[2]
_QT_FREE_CORE_MODULES = (
    "core.accent_colors",
    "core.display",
    "core.json_files",
    "core.paths",
    "core.plugin_settings",
    "core.project_form_state",
    "core.project_generator",
    "core.project_spec",
    "core.project_writer",
    "core.render_context",
    "core.rendering",
    "core.validation",
)


@pytest.mark.parametrize("module", _QT_FREE_CORE_MODULES)
def test_core_module_import_does_not_load_qt(module: str) -> None:
    script = (
        "import importlib, sys\n"
        f"importlib.import_module({module!r})\n"
        "loaded = [name for name in sys.modules if 'PySide6' in name or 'PyQt' in name]\n"
        "if loaded:\n"
        "    raise SystemExit(', '.join(loaded))\n"
    )
    completed = subprocess.run(
        [sys.executable, "-c", script],
        cwd=_REPO_ROOT,
        check=False,
        capture_output=True,
        text=True,
    )
    assert completed.returncode == 0, completed.stderr or completed.stdout
