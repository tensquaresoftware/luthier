"""Main window: top tab bar, page stack, and dynamic action bar."""

from collections.abc import Callable

from PySide6.QtCore import QEvent, Qt
from PySide6.QtGui import QCloseEvent, QMoveEvent, QResizeEvent, QShowEvent
from PySide6.QtWidgets import (
    QApplication,
    QHBoxLayout,
    QMainWindow,
    QPushButton,
    QStackedWidget,
    QTabBar,
    QVBoxLayout,
    QWidget,
)

from app.generate_actions import GenerateContext, create_new_project, generate_project
from app.pages.about import AboutPage
from app.pages.preferences import PreferencesPage
from app.pages.project import ProjectPage
from app.pages.templates import TemplatesPage
from app.prefs_actions import PrefsContext, export_preferences, import_preferences
from app.resources import app_icon
from app.theme import apply_accent_theme
from app.widgets.status_capsule import (
    BAR_MIN_HEIGHT,
    ROW_SPACING,
    STATUS_BAR_MARGIN_LEFT,
    STATUS_BAR_MARGIN_RIGHT,
    STATUS_BAR_V_PAD,
    StatusCapsule,
    StatusMessageHeading,
    status_capsule_max_width,
)
from app.window_geometry import WindowGeometry
from core import plugin_settings, templates_store
from core.app_state import AppState
from core.preferences import Preferences
from core.project_generator import ProjectGenerator

_TABS = ["Project", "Preferences", "Templates", "About"]
_PROJECT_TAB_INDEX = _TABS.index("Project")
_PREFS_TAB_INDEX = _TABS.index("Preferences")
_ABOUT_TAB_INDEX = _TABS.index("About")
_MIN_WINDOW_WIDTH = 720
# UltraWide HiDPI 1720x720 logical needs room for the macOS menu bar
# and title bar so the client area and action bar stay on screen.
_MIN_WINDOW_HEIGHT = 720 - 30 - 32


def _make_btn(label: str, object_name: str, slot: Callable[..., object]) -> QPushButton:
    btn = QPushButton(label)
    btn.setObjectName(object_name)
    btn.clicked.connect(slot)
    return btn


def _make_button_bar(buttons: list[QPushButton]) -> QWidget:
    widget = QWidget()
    row = QHBoxLayout(widget)
    row.setContentsMargins(0, 0, 0, 0)
    row.setSpacing(8)
    row.addStretch(1)
    for btn in buttons:
        row.addWidget(btn)
    row.addStretch(1)
    return widget


class MainWindow(QMainWindow):
    def __init__(self, prefs: Preferences | None = None):
        super().__init__()
        self.setWindowTitle("Luthier")
        self._prefs = prefs or Preferences(Preferences.default_path())
        self._prefs.ensure_initialized()
        app = QApplication.instance()
        if isinstance(app, QApplication):
            apply_accent_theme(app, self._prefs.accent_color)
        self._app_state = AppState(AppState.default_path())
        self._app_state.load()
        self._folder_start = lambda value: self._app_state.dialog_start_dir(value)
        self._generator = ProjectGenerator(overrides=templates_store.overrides_dir())
        self._defaults = self._prefs.seed_dict()
        self._geometry = WindowGeometry(self, self._app_state)
        self._status_text = ""
        self._status_ok = True
        self._build_ui()
        icon = app_icon()
        if not icon.isNull():
            self.setWindowIcon(icon)
        self.setMinimumSize(_MIN_WINDOW_WIDTH, _MIN_WINDOW_HEIGHT)
        config_warnings = [w for w in (self._prefs.load_warning, self._app_state.load_warning) if w]
        if self._generator.error:
            self._set_status(self._generator.error, ok=False)
        elif config_warnings:
            self._set_status(" ".join(config_warnings), ok=False)
        elif self._prefs.accent_color_warning:
            self._set_status(self._prefs.accent_color_warning, ok=False)
        self._refresh_generate_enabled()

    def _form_defaults(self) -> dict:
        return self._prefs.seed_dict()

    def _generate_context(self) -> GenerateContext:
        return GenerateContext(
            window=self,
            project_page=self._project_page,
            generator=self._generator,
            app_state=self._app_state,
            set_status=self._set_status_pair,
            form_defaults=self._form_defaults,
        )

    def _prefs_context(self) -> PrefsContext:
        return PrefsContext(
            window=self,
            prefs_page=self._prefs_page,
            app_state=self._app_state,
            set_status=self._set_status_pair,
            on_imported=self._on_prefs_imported,
        )

    def _set_status_pair(self, text: str, ok: bool) -> None:
        self._set_status(text, ok=ok)

    def _on_prefs_imported(self) -> None:
        self._defaults = self._prefs.seed_dict()
        self._apply_accent_theme(self._prefs.accent_color)

    def _build_ui(self) -> None:
        central = QWidget()
        layout = QVBoxLayout(central)
        layout.setContentsMargins(0, 0, 0, 0)
        layout.setSpacing(0)
        layout.addWidget(self._build_tab_bar())
        layout.addWidget(self._build_stack(), 1)
        layout.addWidget(self._build_status_bar())
        self._bottom_bar = self._build_bottom_bar()
        layout.addWidget(self._bottom_bar)
        self.setCentralWidget(central)

    def _build_tab_bar(self) -> QWidget:
        container = QWidget()
        container.setObjectName("TabBarContainer")
        row = QHBoxLayout(container)
        row.setContentsMargins(0, 0, 0, 0)
        row.setSpacing(0)
        self._tab_bar = QTabBar()
        self._tab_bar.setObjectName("TopTabBar")
        for name in _TABS:
            self._tab_bar.addTab(name)
        self._tab_bar.currentChanged.connect(self._on_section_changed)
        row.addWidget(self._tab_bar)
        row.addStretch(1)
        return container

    def _on_prefs_accent_changed(self, color: str) -> None:
        self._apply_accent_theme(color)

    def _apply_accent_theme(self, color: str) -> None:
        app = QApplication.instance()
        if isinstance(app, QApplication):
            apply_accent_theme(app, color)
        if self._status_text and self._status_ok:
            self._status.set_tone(True)

    def _on_section_changed(self, index: int) -> None:
        self._stack.setCurrentIndex(index)
        self._btn_stack.setCurrentIndex(index)
        self._bottom_bar.setVisible(index != _ABOUT_TAB_INDEX)
        if index in (_PROJECT_TAB_INDEX, _PREFS_TAB_INDEX):
            self._apply_accent_theme(self._prefs.accent_color)

    def _build_stack(self) -> QStackedWidget:
        stack = QStackedWidget()
        self._project_page = ProjectPage(
            self._defaults, plugin_settings.bundle_id, self._prefs, self._folder_start
        )
        self._prefs_page = PreferencesPage(self._prefs, self._folder_start)
        self._templates_page = TemplatesPage()
        self._about_page = AboutPage()
        stack.addWidget(self._project_page)
        stack.addWidget(self._prefs_page)
        stack.addWidget(self._templates_page)
        stack.addWidget(self._about_page)
        self._project_page.validityChanged.connect(self._refresh_generate_enabled)
        self._prefs_page.accent_section().colorChanged.connect(self._on_prefs_accent_changed)
        self._stack = stack
        return stack

    def _build_status_bar(self) -> QWidget:
        bar = QWidget()
        bar.setObjectName("StatusBar")
        self._status_bar = bar
        bar.setFixedHeight(0)
        bar.setMaximumHeight(0)
        layout = QHBoxLayout(bar)
        layout.setContentsMargins(
            STATUS_BAR_MARGIN_LEFT,
            STATUS_BAR_V_PAD,
            STATUS_BAR_MARGIN_RIGHT,
            STATUS_BAR_V_PAD,
        )
        layout.setSpacing(ROW_SPACING)
        self._status_heading = StatusMessageHeading()
        self._status = StatusCapsule()
        self._status.dismissed.connect(self._clear_status_message)
        layout.addWidget(self._status_heading, 0, Qt.AlignmentFlag.AlignVCenter)
        layout.addWidget(self._status, 0, Qt.AlignmentFlag.AlignVCenter)
        layout.addStretch(1)
        return bar

    def _set_status_bar_open(self, open_: bool) -> None:
        height = BAR_MIN_HEIGHT if open_ else 0
        self._status_bar.setFixedHeight(height)
        self._status_bar.setMaximumHeight(height)
        if open_:
            self._status_heading.restart_pulse()
        else:
            self._status_heading.stop_pulse()

    def _clear_status_message(self) -> None:
        self._status_text = ""
        self._status.clear()
        self._set_status_bar_open(False)

    def _build_bottom_bar(self) -> QWidget:
        bar = QWidget()
        bar.setObjectName("BottomBar")
        layout = QHBoxLayout(bar)
        layout.setContentsMargins(16, 8, 16, 8)
        self._btn_stack = self._build_button_stack()
        layout.addWidget(self._btn_stack)
        return bar

    def _build_button_stack(self) -> QStackedWidget:
        stack = QStackedWidget()
        stack.addWidget(self._project_buttons())
        stack.addWidget(self._prefs_buttons())
        stack.addWidget(self._templates_buttons())
        stack.addWidget(QWidget())
        return stack

    def _project_buttons(self) -> QWidget:
        self._new_btn = _make_btn("Create New Project", "ActionButton", self._on_create_new_project)
        self._generate_btn = _make_btn("Generate Project", "GenerateButton", self._on_generate)
        return _make_button_bar([self._new_btn, self._generate_btn])

    def _prefs_buttons(self) -> QWidget:
        return _make_button_bar(
            [
                _make_btn("Import Preferences…", "ActionButton", self._on_prefs_import),
                _make_btn("Export Preferences…", "ActionButton", self._on_prefs_export),
            ]
        )

    def _templates_buttons(self) -> QWidget:
        tp = self._templates_page
        return _make_button_bar(
            [
                _make_btn("Load from file…", "ActionButton", tp.load_from_file),
                _make_btn("Reset to default", "ActionButton", tp.reset_to_default),
                _make_btn("Save override", "SaveButton", tp.save_override),
            ]
        )

    def _refresh_generate_enabled(self, _valid: bool = False) -> None:
        ready = self._generator.error is None and self._project_page.is_valid()
        self._generate_btn.setEnabled(ready)

    def showEvent(self, event: QShowEvent) -> None:
        super().showEvent(event)
        self._geometry.restore_on_first_show()

    def changeEvent(self, event: QEvent) -> None:
        super().changeEvent(event)
        if event.type() == QEvent.Type.WindowStateChange:
            self._geometry.schedule_save()

    def resizeEvent(self, event: QResizeEvent) -> None:
        super().resizeEvent(event)
        self._refresh_status_display()
        self._geometry.schedule_save()

    def moveEvent(self, event: QMoveEvent) -> None:
        super().moveEvent(event)
        self._geometry.schedule_save()

    def closeEvent(self, event: QCloseEvent) -> None:
        self._geometry.stop_and_persist()
        super().closeEvent(event)

    def _on_prefs_import(self) -> None:
        import_preferences(self._prefs_context())

    def _on_prefs_export(self) -> None:
        export_preferences(self._prefs_context())

    def _on_generate(self) -> None:
        generate_project(self._generate_context())

    def _on_create_new_project(self) -> None:
        create_new_project(self._generate_context())

    def _set_status(self, text: str, ok: bool) -> None:
        self._status_text = text
        self._status_ok = ok
        if not text:
            self._clear_status_message()
            return
        self._set_status_bar_open(True)
        self._status.set_message(text, ok)
        self._refresh_status_display()

    def _refresh_status_display(self) -> None:
        if not self._status_text or self._status_bar.height() == 0:
            return
        bar_width = self._status_bar.width()
        max_width = status_capsule_max_width(bar_width)
        if max_width > 0:
            self._status.set_max_width(max_width)
        elif self._status_text:
            self._status.set_message(self._status_text, self._status_ok)
