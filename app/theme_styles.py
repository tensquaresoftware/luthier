"""Qt stylesheet fragments for the Luthier dark theme."""

from app.theme import (
    _CARET_SVG,
    _CHECK_SVG,
    Palette,
    _blend,
    _icon_url,
)


def _base_stylesheet() -> str:
    p = Palette
    return f"""
    QWidget {{
        color: {p.TEXT};
        font-size: 13px;
    }}
    QMainWindow, QDialog {{ background: {p.BG_MAIN}; }}
    QScrollArea {{ background: transparent; border: none; }}
    QScrollArea > QWidget > QWidget {{ background: transparent; }}
"""


def _text_input_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    return f"""
    QLineEdit, QPlainTextEdit {{
        background: {p.BG_INPUT};
        border: 1px solid {p.BORDER};
        border-radius: 4px;
        padding: 6px 8px;
        selection-background-color: {accent};
        selection-color: white;
    }}
    QLineEdit:focus, QPlainTextEdit:focus {{ border: 1px solid {accent}; }}
    QLineEdit:read-only {{ color: {p.TEXT_DIM}; }}
    QLineEdit:disabled {{
        background: {p.BG_DISABLED};
        color: {p.TEXT_DIM};
        border: 1px solid {p.BG_DISABLED};
    }}
"""


def _combo_field_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    caret = _icon_url("caret.svg", _CARET_SVG, p.TEXT_DIM)
    caret_muted = _icon_url("caret-muted.svg", _CARET_SVG, p.TEXT_MUTED)
    return f"""
    QComboBox {{
        background: {p.BG_INPUT};
        border: 1px solid {p.BORDER};
        border-radius: 4px;
        padding: 6px 8px;
    }}
    QComboBox:focus {{ border: 1px solid {accent}; }}
    QComboBox:disabled {{
        background: {p.BG_INPUT};
        color: {p.TEXT_MUTED};
        border: 1px solid {p.BG_DISABLED};
    }}
    QComboBox::drop-down {{
        subcontrol-origin: padding;
        subcontrol-position: center right;
        border: none;
        width: 24px;
    }}
    QComboBox::down-arrow {{ image: url("{caret}"); width: 12px; height: 12px; }}
    QComboBox::down-arrow:disabled {{ image: url("{caret_muted}"); width: 12px; height: 12px; }}
"""


def _combo_popup_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    return f"""    QComboBox QAbstractItemView {{
        background: {p.BG_INPUT};
        color: {p.TEXT};
        border: 1px solid {p.BORDER};
        outline: 0;
        margin: 0;
        padding: 0;
    }}
    QComboBox QAbstractScrollArea,
    QComboBox QAbstractScrollArea > QWidget,
    QComboBox QAbstractScrollArea > QWidget > QWidget,
    QComboBox QFrame,
    QComboBoxPrivateContainer {{
        background: {p.BG_INPUT};
        border: none;
    }}
    QComboBoxPrivateScroller {{
        background: {p.BG_INPUT};
        border: none;
        max-height: 0px;
    }}
    QComboBox QAbstractItemView::item {{ min-height: 24px; padding: 3px 8px; border: none; }}
    QComboBox QAbstractItemView::item:hover,
    QComboBox QAbstractItemView::item:selected {{
        background: {accent};
        color: white;
    }}
"""


def _checkable_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    accent_muted = _blend(accent, p.TEXT_DIM, 0.55)
    check = _icon_url("check.svg", _CHECK_SVG, accent)
    check_disabled = _icon_url("check-disabled.svg", _CHECK_SVG, accent_muted)
    return f"""
    QCheckBox, QRadioButton {{ spacing: 8px; padding: 4px 2px; }}
    QCheckBox:disabled, QRadioButton:disabled {{ color: {p.TEXT_MUTED}; }}
    QCheckBox::indicator, QRadioButton::indicator {{
        width: 16px;
        height: 16px;
        border: 1px solid {p.BORDER};
        background: {p.BG_INPUT};
    }}
    QCheckBox::indicator {{ border-radius: 3px; }}
    QRadioButton::indicator {{ border-radius: 9px; }}
    QCheckBox::indicator:checked {{
        border: 1px solid {p.BORDER};
        image: url("{check}");
    }}
    QCheckBox::indicator:checked:disabled {{
        border: 1px solid {p.BG_DISABLED};
        background: {p.BG_INPUT};
        image: url("{check_disabled}");
    }}
    QRadioButton::indicator:checked {{
        background: qradialgradient(cx:0.5, cy:0.5, radius:0.5, fx:0.5, fy:0.5,
            stop:0 {accent}, stop:0.4 {accent}, stop:0.46 {p.BG_INPUT}, stop:1 {p.BG_INPUT});
    }}
    QCheckBox::indicator:disabled, QRadioButton::indicator:disabled {{
        border: 1px solid {p.BG_DISABLED};
    }}
"""


def _tab_bar_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    return f"""
    #TabBarContainer {{
        background: {p.BG_SIDEBAR};
        border-bottom: 1px solid {p.BORDER};
    }}
    #TopTabBar {{
        background: transparent;
        border: none;
        qproperty-drawBase: 0;
    }}
    #TopTabBar::tab {{
        background: transparent;
        color: {p.TEXT_DIM};
        padding: 10px 20px;
        border: none;
        margin: 0;
        min-width: 80px;
        font-size: 13px;
    }}
    #TopTabBar::tab:selected {{
        background: {accent};
        color: white;
        font-weight: bold;
        border: none;
        margin: 0;
    }}
    #TopTabBar::tab:hover:!selected {{
        background: {p.BG_INPUT};
        color: {p.TEXT};
        border: none;
        margin: 0;
    }}
"""


def _scrollbar_stylesheet() -> str:
    p = Palette
    return f"""
    QScrollBar:vertical {{
        background: transparent;
        width: 6px;
        margin: 0;
        border: none;
    }}
    QScrollBar::handle:vertical {{
        background: {p.BORDER};
        border-radius: 3px;
        min-height: 24px;
    }}
    QScrollBar::handle:vertical:hover {{
        background: {p.TEXT_DIM};
    }}
    QScrollBar::add-line:vertical, QScrollBar::sub-line:vertical {{ height: 0; }}
    QScrollBar::add-page:vertical, QScrollBar::sub-page:vertical {{ background: none; }}
"""


def _push_button_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    return f"""
    QPushButton {{
        background: {p.BG_INPUT};
        color: {p.TEXT};
        border: 1px solid {p.BORDER};
        border-radius: 4px;
        padding: 7px 20px;
    }}
    QPushButton:hover {{ background: {p.BG_INPUT}; border: 1px solid {accent}; }}
    QPushButton:disabled {{ color: {p.TEXT_DIM}; }}
"""


def _chrome_stylesheet() -> str:
    p = Palette
    primary = p.PRIMARY()
    return f"""
    #BottomBar {{ background: {p.BG_BAR}; border-top: 1px solid {p.BORDER}; }}
    #PluginTypeHintPanel {{
        background: {p.BG_BAR};
        border: 1px solid {p.BORDER};
        border-radius: 6px;
    }}
    #PluginTypeHintTitle {{
        color: white;
        font-weight: bold;
    }}
    #StatusBar {{
        background: {p.BG_INPUT};
        border-top: 1px solid {p.BORDER};
    }}
    #StatusOk, #StatusErr {{
        color: white;
        font-size: 11px;
        font-weight: 600;
        padding: 6px 14px;
        border-radius: 10px;
    }}
    #StatusOk {{ background-color: {primary}; }}
    #StatusErr {{ background-color: {p.ERR}; }}
    #StatusCapsule[state="ok"] {{
        background-color: {primary};
        border-radius: 10px;
    }}
    #StatusCapsule[state="err"] {{
        background-color: {p.ERR};
        border-radius: 10px;
    }}
    #StatusCapsuleText {{
        color: white;
        background: transparent;
        font-size: 11px;
        font-weight: 600;
    }}
    #StatusDismiss {{
        background: transparent;
        border: none;
        padding: 0;
        margin: 0;
    }}
    #AboutCard {{ background: {p.BG_BAR}; border: 1px solid {p.BORDER}; border-radius: 10px; }}
"""


def _primary_button_stylesheet() -> str:
    p = Palette
    primary = p.PRIMARY()
    primary_hover = p.PRIMARY_HOVER()
    return f"""    #GenerateButton {{
        background: {primary};
        color: white;
        border: none;
        border-radius: 5px;
        padding: 9px 20px;
        font-weight: bold;
    }}
    #GenerateButton:hover {{ background: {primary_hover}; }}
    #GenerateButton:disabled {{ background: {p.BG_DISABLED}; color: {p.TEXT_DIM}; }}

    #SaveButton, #ActionButton {{
        background: {primary};
        color: white;
        border: none;
        border-radius: 5px;
        padding: 7px 20px;
        font-weight: bold;
    }}
    #SaveButton:hover, #ActionButton:hover {{ background: {primary_hover}; }}
"""


def _section_about_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    return f"""
    #SectionTitle {{
        font-size: 18px;
        font-weight: bold;
        color: {p.TEXT};
        padding: 0;
        margin: 0;
    }}
    #SectionDivider {{
        background: {p.BORDER};
        border: none;
    }}
    #AboutInfoLine {{ color: {p.TEXT_DIM}; }}
    #AboutInfoValue {{ color: {p.TEXT}; }}
    #AboutInfoLinkValue {{ color: {p.TEXT}; }}
    #AboutInfoLinkValue:hover {{ color: {accent}; }}
    #AboutFieldHint {{ color: {p.TEXT_DIM}; font-size: 11px; font-style: italic; }}
    #AboutHintLink {{ color: {p.TEXT_DIM}; font-size: 11px; font-style: italic; }}
    #AboutHintLink:hover {{ color: {accent}; }}
"""


def _field_stylesheet() -> str:
    p = Palette
    accent = p.ACCENT()
    return f"""    #FieldLabel {{ color: {p.TEXT_DIM}; }}
    #FieldHint {{ color: {p.TEXT_DIM}; font-size: 11px; }}
    #FieldMark[state="ok"] {{ color: {accent}; }}
    #FieldMark[state="err"] {{ color: {p.ERR}; }}
    #FieldError {{ color: {p.ERR}; font-size: 11px; }}
    #SavedIndicator {{
        background-color: {accent};
        color: white;
        font-size: 11px;
        font-weight: 600;
        padding: 0 14px;
        min-height: 20px;
        max-height: 20px;
        border-radius: 10px;
    }}
"""


def _accent_picker_stylesheet() -> str:
    p = Palette
    return f"""    #AccentColorTitle {{
        font-size: 13px;
        font-weight: bold;
        color: {p.TEXT};
    }}
    #AccentColorHint {{
        color: {p.TEXT_DIM};
        font-size: 11px;
    }}
    #AccentColorPill {{
        background: {p.BG_INPUT};
        border: 1px solid {p.BORDER};
        border-radius: 14px;
    }}
    #AccentColorSwatch {{
        background: transparent;
        border: none;
        padding: 0;
        margin: 0;
    }}
    """


def build_stylesheet() -> str:
    return (
        _base_stylesheet()
        + _text_input_stylesheet()
        + _combo_field_stylesheet()
        + _combo_popup_stylesheet()
        + _checkable_stylesheet()
        + _tab_bar_stylesheet()
        + _scrollbar_stylesheet()
        + _push_button_stylesheet()
        + _chrome_stylesheet()
        + _primary_button_stylesheet()
        + _section_about_stylesheet()
        + _field_stylesheet()
        + _accent_picker_stylesheet()
    )
