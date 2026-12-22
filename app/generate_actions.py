"""Generate, regenerate, and create-new actions for the project form."""

from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

from PySide6.QtWidgets import QFileDialog, QMessageBox, QWidget

from app.confirm import confirm_discard_unsaved, confirm_yes_no
from app.pages.project import ProjectPage
from core.app_state import AppState
from core.display import display_path
from core.paths import resolve_dir
from core.project_generator import (
    GENERATE_BLOCKED_MESSAGE,
    GenerateBlockedError,
    ProjectGenerator,
    destination_blocks_generate,
    resolved_project_dir_for_spec,
    session_regenerate_eligible,
)
from core.project_spec import ProjectSpec

StatusFn = Callable[[str, bool], None]


@dataclass(frozen=True)
class GenerateContext:
    window: QWidget
    project_page: ProjectPage
    generator: ProjectGenerator
    app_state: AppState
    set_status: StatusFn
    form_defaults: Callable[[], dict]


def create_new_project(ctx: GenerateContext) -> None:
    if ctx.project_page.is_dirty() and not confirm_discard_unsaved(
        ctx.window,
        "Create New Project",
        "The project form has unsaved changes. Discard them and start a new project?",
    ):
        return
    ctx.project_page.reset(ctx.form_defaults())
    ctx.set_status("New project — defaults from Preferences.", True)


def generate_project(ctx: GenerateContext) -> None:
    spec = ctx.project_page.spec()
    dest = spec.host_destination_dir().strip()
    if not dest or resolve_dir(dest) is None:
        chosen = QFileDialog.getExistingDirectory(
            ctx.window,
            "Choose destination folder",
            ctx.app_state.dialog_start_dir(dest),
        )
        if not chosen:
            return
        ctx.project_page.set_destination(chosen)
        spec = ctx.project_page.spec()
        if not ctx.project_page.is_valid():
            return
    project_dir = resolved_project_dir_for_spec(spec)
    if destination_blocks_generate(project_dir):
        _handle_blocked_destination(ctx, spec, project_dir)
        return
    _run_generation(ctx, spec)


def _handle_blocked_destination(ctx: GenerateContext, spec: ProjectSpec, project_dir: Path) -> None:
    last_generated = ctx.app_state.last_generated_project_dir()
    if session_regenerate_eligible(project_dir, last_generated):
        message = (
            f'This will replace everything in "{spec.project_name}" except the '
            ".git folder. Any changes you made in Finder or your IDE since the "
            "last generation will be lost. Continue?"
        )
        if not confirm_yes_no(
            ctx.window,
            "Regenerate Project",
            message,
            default_yes=False,
        ):
            return
        _run_generation(ctx, spec, allow_overwrite=True)
        return
    ctx.set_status(GENERATE_BLOCKED_MESSAGE, False)
    QMessageBox.warning(ctx.window, "Generate Project", GENERATE_BLOCKED_MESSAGE)


def _run_generation(
    ctx: GenerateContext, spec: ProjectSpec, *, allow_overwrite: bool = False
) -> None:
    try:
        project_dir = ctx.generator.generate(spec, allow_overwrite=allow_overwrite)
    except GenerateBlockedError as error:
        ctx.set_status(error.message, False)
        QMessageBox.warning(ctx.window, "Generate Project", error.message)
        return
    except Exception as error:
        ctx.set_status(f"Generation failed: {error}", False)
        return
    ctx.project_page.load(spec)
    ctx.app_state.remember_parent(spec.host_destination_dir())
    ctx.app_state.remember_generated_project(project_dir)
    try:
        ctx.app_state.save()
    except OSError as error:
        verb = "regenerated" if allow_overwrite else "generated"
        ctx.set_status(
            f"Project {verb} at {display_path(project_dir)} — could not remember folder: {error}",
            False,
        )
        return
    if allow_overwrite:
        ctx.set_status(f"Project regenerated at {display_path(project_dir)}", True)
    else:
        ctx.set_status(f"Project generated at {display_path(project_dir)}", True)
