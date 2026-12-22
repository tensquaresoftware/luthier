"""Persist and restore the main-window geometry across sessions."""

from __future__ import annotations

import contextlib
import sys

from PySide6.QtCore import QByteArray, QRect, QTimer
from PySide6.QtGui import QGuiApplication
from PySide6.QtWidgets import QMainWindow

from core.app_state import AppState

_GEOMETRY_SAVE_DELAY_MS = 300
_IS_LINUX = sys.platform == "linux"


class WindowGeometry:
    """Linux uses a clamped rect; other hosts restore the Qt geometry blob."""

    def __init__(self, window: QMainWindow, app_state: AppState) -> None:
        self._window = window
        self._app_state = app_state
        self._restore_on_show = True
        self._timer = QTimer(window)
        self._timer.setSingleShot(True)
        self._timer.timeout.connect(self.persist_to_disk)

    def schedule_save(self) -> None:
        self._timer.start(_GEOMETRY_SAVE_DELAY_MS)

    def persist(self) -> None:
        window = self._window
        if window.isMinimized():
            return
        self._app_state.set_window_maximized(window.isMaximized())
        if window.isMaximized() or window.isFullScreen():
            return
        geo = window.frameGeometry() if _IS_LINUX else window.geometry()
        self._app_state.set_window_rect(geo.x(), geo.y(), geo.width(), geo.height())
        if not _IS_LINUX:
            encoded = bytes(QByteArray(window.saveGeometry()).toBase64().data()).decode("ascii")
            self._app_state.set_window_geometry_b64(encoded)

    def persist_to_disk(self) -> None:
        self.persist()
        with contextlib.suppress(OSError):
            self._app_state.save()

    def restore_on_first_show(self) -> None:
        if not self._restore_on_show:
            return
        self._restore_on_show = False
        self._restore()

    def stop_and_persist(self) -> None:
        self._timer.stop()
        self.persist()
        with contextlib.suppress(OSError):
            self._app_state.save()

    def _restore(self) -> None:
        window = self._window
        if self._app_state.window_maximized():
            window.showMaximized()
            return
        if _IS_LINUX:
            self._restore_linux_rect()
            return
        encoded = self._app_state.window_geometry_b64()
        if (
            encoded
            and window.restoreGeometry(QByteArray.fromBase64(encoded.encode("ascii")))
            and self._current_geometry_is_usable()
        ):
            return
        rect = self._app_state.window_rect()
        if rect and self._rect_is_usable(rect):
            window.setGeometry(rect["x"], rect["y"], rect["width"], rect["height"])
            return
        self._default_geometry()

    def _restore_linux_rect(self) -> None:
        rect = self._app_state.window_rect()
        if not rect or not self._rect_is_usable(rect):
            self._default_geometry()
            return
        clamped = self._clamp_rect_to_screen(rect)
        QTimer.singleShot(
            0,
            lambda: self._window.setGeometry(
                clamped["x"],
                clamped["y"],
                clamped["width"],
                clamped["height"],
            ),
        )

    def _default_geometry(self) -> None:
        window = self._window
        window.resize(window.minimumWidth(), window.minimumHeight())
        self._center_on_screen()

    def _clamp_rect_to_screen(self, rect: dict) -> dict:
        window = self._window
        target = QRect(rect["x"], rect["y"], rect["width"], rect["height"])
        for screen in QGuiApplication.screens():
            available = screen.availableGeometry()
            if not available.intersects(target):
                continue
            clamped = available.intersected(target)
            if (
                clamped.width() >= window.minimumWidth()
                and clamped.height() >= window.minimumHeight()
            ):
                return {
                    "x": clamped.x(),
                    "y": clamped.y(),
                    "width": clamped.width(),
                    "height": clamped.height(),
                }
        screen = QGuiApplication.primaryScreen()
        if screen is None:
            return rect
        available = screen.availableGeometry()
        width = min(rect["width"], available.width())
        height = min(rect["height"], available.height())
        width = max(width, window.minimumWidth())
        height = max(height, window.minimumHeight())
        x = max(
            available.x(),
            min(rect["x"], available.right() - width + 1),
        )
        y = max(
            available.y(),
            min(rect["y"], available.bottom() - height + 1),
        )
        return {"x": x, "y": y, "width": width, "height": height}

    def _current_geometry_is_usable(self) -> bool:
        geo = self._window.geometry()
        return self._rect_is_usable(
            {
                "x": geo.x(),
                "y": geo.y(),
                "width": geo.width(),
                "height": geo.height(),
            }
        )

    def _rect_is_usable(self, rect: dict) -> bool:
        window = self._window
        if rect["width"] < window.minimumWidth() or rect["height"] < window.minimumHeight():
            return False
        target = QRect(rect["x"], rect["y"], rect["width"], rect["height"])
        for screen in QGuiApplication.screens():
            if screen.availableGeometry().intersects(target):
                return True
        return False

    def _center_on_screen(self) -> None:
        screen = QGuiApplication.primaryScreen()
        if screen is None:
            return
        frame = self._window.frameGeometry()
        frame.moveCenter(screen.availableGeometry().center())
        self._window.move(frame.topLeft())
