"""Unit tests for core.project_spec — to_dict / from_dict serialization."""

import json
import sys
from dataclasses import fields
from typing import Any

import pytest

from core.paths import host_workspace_field_key
from core.plugin_settings import TYPE_INSTRUMENT
from core.project_spec import ProjectSpec
from tests.conftest import workspace_attr


def _default_spec_kwargs() -> dict[str, Any]:
    defaults: dict[str, Any] = dict(
        project_name="MyPlugin",
        project_display_name="My Plugin",
        project_version="2.1.0",
        manufacturer_name="Acme",
        manufacturer_code="Acme",
        plugin_code="Mypl",
        company_copyright="Copyright 2026",
        company_website="https://acme.example",
        company_email="dev@acme.example",
        destination_dir_windows="",
        destination_dir_macos="",
        destination_dir_linux="",
        juce_dir_windows="",
        juce_dir_macos="",
        juce_dir_linux="",
        plugin_type=TYPE_INSTRUMENT,
        plugin_formats="VST3 AU",
        cxx_standard="C++20",
        preprocessor_definitions="FOO=1",
        header_search_paths="/extra/include",
        copy_to_system_folders=True,
        copy_to_artefacts_dir=False,
        artefacts_dir_windows="C:/out",
        artefacts_dir_macos="/out/mac",
        artefacts_dir_linux="/out/linux",
        needs_midi_input=True,
        needs_midi_output=False,
        is_synth=True,
        is_midi_effect=False,
        editor_wants_keyboard_focus=False,
        plugin_description="Matrix style",
        audio_io_preset="stereo",
        vst_num_midi_ins=16,
        vst_num_midi_outs=8,
    )
    defaults[workspace_attr(host_workspace_field_key("destination"))] = "/tmp/out"
    return defaults


def _make_spec(**kwargs: Any) -> ProjectSpec:
    defaults = _default_spec_kwargs()
    host_dest = host_workspace_field_key("destination")
    if "destination_dir" in kwargs:
        dest = kwargs.pop("destination_dir")
        defaults[workspace_attr(host_dest)] = dest
    if "juce_dir" in kwargs:
        juce = kwargs.pop("juce_dir")
        defaults[workspace_attr(host_workspace_field_key("juce"))] = juce
    defaults.update(kwargs)
    return ProjectSpec(**defaults)


def _assert_fields_equal(restored: ProjectSpec, original: ProjectSpec) -> None:
    for field in fields(original):
        assert getattr(restored, field.name) == getattr(original, field.name), field.name


def test_juce_dir_round_trip_non_empty():
    host_juce = host_workspace_field_key("juce")
    original = _make_spec(juce_dir="/Applications/JUCE")
    restored = ProjectSpec.from_dict(original.to_dict())
    assert restored.host_juce_dir() == "/Applications/JUCE"
    _assert_fields_equal(restored, original)
    assert original.to_dict()[host_juce] == "/Applications/JUCE"


def test_from_dict_normalizes_windows_path_separators():
    restored = ProjectSpec.from_dict({"artefactsDirWindows": r"C:\team\out"})
    assert restored.artefacts_dir_windows == "C:/team/out"


def test_to_dict_from_dict_round_trip_all_fields():
    original = _make_spec()
    restored = ProjectSpec.from_dict(original.to_dict())
    _assert_fields_equal(restored, original)


def test_to_dict_from_dict_round_trip_defaults():
    original = ProjectSpec()
    restored = ProjectSpec.from_dict(original.to_dict())
    _assert_fields_equal(restored, original)


def test_to_dict_json_serializable_empty_optionals():
    spec = ProjectSpec()
    json.dumps(spec.to_dict())


@pytest.mark.parametrize(
    "copy_to_system_folders,copy_to_artefacts_dir",
    [(False, True), (True, False), (True, True), (False, False)],
)
def test_to_dict_json_serializable_populated(copy_to_system_folders, copy_to_artefacts_dir):
    spec = _make_spec(
        copy_to_system_folders=copy_to_system_folders,
        copy_to_artefacts_dir=copy_to_artefacts_dir,
    )
    json.dumps(spec.to_dict())


def test_from_dict_missing_keys_use_defaults():
    restored = ProjectSpec.from_dict({"projectName": "OnlyName"})
    defaults = ProjectSpec()
    assert restored.project_name == "OnlyName"
    for field in fields(defaults):
        if field.name == "project_name":
            continue
        assert getattr(restored, field.name) == getattr(defaults, field.name), field.name


def test_to_dict_camel_case_keys():
    spec = _make_spec(
        project_name="Alpha",
        copy_to_artefacts_dir=False,
        artefacts_dir_linux="/linux/out",
        needs_midi_output=True,
        plugin_description="Desc",
        vst_num_midi_outs=4,
    )
    d = spec.to_dict()
    assert d["projectName"] == "Alpha"
    assert d["copyToArtefactsDir"] is False
    assert d["artefactsDirLinux"] == "/linux/out"
    assert d["needsMidiOutput"] is True
    assert d["pluginDescription"] == "Desc"
    assert d["vstNumMidiOuts"] == 4
    assert "accentColor" not in d
    assert ProjectSpec.from_dict(d).project_name == "Alpha"


def test_to_dict_key_order_matches_project_form():
    from core.project_spec import _SIDECAR_KEY_ORDER

    spec = _make_spec()
    keys = list(spec.to_dict())
    assert keys == list(_SIDECAR_KEY_ORDER)
    assert keys.index("pluginType") < keys.index("pluginFormats")
    assert keys.index("pluginFormats") < keys.index("cxxStandard")
    assert keys.index("copyToSystemFolders") < keys.index("artefactsDirWindows")


def test_from_dict_missing_characteristic_keys_use_instrument_defaults():
    restored = ProjectSpec.from_dict({"projectName": "OnlyName"})
    assert restored.needs_midi_input is True
    assert restored.needs_midi_output is False
    assert restored.is_synth is True
    assert restored.is_midi_effect is False
    assert restored.editor_wants_keyboard_focus is False
    assert restored.plugin_description == ""
    assert restored.audio_io_preset == "stereo"
    assert restored.vst_num_midi_ins == 16
    assert restored.vst_num_midi_outs == 16


@pytest.mark.parametrize(
    "value,expected", [("synth_no_input", "synth-no-input"), ("midi_effect", "midi-effect")]
)
def test_from_dict_normalizes_legacy_audio_io_values(value, expected):
    restored = ProjectSpec.from_dict({"audioIoPreset": value})
    assert restored.audio_io_preset == expected


@pytest.mark.parametrize("value,expected", [(0, 16), (17, 16), ("12", 12), ("x", 16)])
def test_from_dict_clamps_midi_counts(value, expected):
    restored = ProjectSpec.from_dict({"vstNumMidiIns": value, "vstNumMidiOuts": value})
    assert restored.vst_num_midi_ins == expected
    assert restored.vst_num_midi_outs == expected


def test_from_dict_ignores_legacy_accent_color_key():
    restored = ProjectSpec.from_dict({"projectName": "Alpha", "accentColor": "#6113D7"})
    assert restored.project_name == "Alpha"
    assert "accentColor" not in restored.to_dict()


def test_from_dict_coerces_string_bools():
    restored = ProjectSpec.from_dict(
        {
            "copyToSystemFolders": "ON",
            "copyToArtefactsDir": "false",
        }
    )
    assert restored.copy_to_system_folders is True
    assert restored.copy_to_artefacts_dir is False


@pytest.mark.parametrize(
    "value,expected",
    [
        ("OFF", False),
        ("true", True),
        ("1", True),
        ("0", False),
        (None, True),
    ],
)
def test_from_dict_coerces_bool_variants(value, expected):
    restored = ProjectSpec.from_dict({"copyToArtefactsDir": value})
    assert restored.copy_to_artefacts_dir is expected


def test_project_spec_import_without_qt():
    before = {k for k in sys.modules if "PySide6" in k or "PyQt" in k}
    import core.project_spec  # noqa: F401

    after = {k for k in sys.modules if "PySide6" in k or "PyQt" in k}
    assert before == after
