"""Unit tests for buses_properties_body — createBusesProperties() C++ generation."""

from typing import NamedTuple

import pytest

from core.plugin_settings import buses_properties_body

_EMPTY = "    return {};"
_STEREO_OUT = 'withOutput("Output", juce::AudioChannelSet::stereo(), true)'
_MONO_OUT = 'withOutput("Output", juce::AudioChannelSet::mono(), true)'
_STEREO_IN = 'withInput("Input", juce::AudioChannelSet::stereo(), true)'
_MONO_IN = 'withInput("Input", juce::AudioChannelSet::mono(), true)'


class BusesPresetCase(NamedTuple):
    is_synth: bool
    is_midi_effect: bool
    preset: str
    expect_in: str | None
    expect_out: str | None
    expect_empty: bool


@pytest.mark.parametrize(
    "case",
    [
        BusesPresetCase(False, False, "stereo", _STEREO_IN, _STEREO_OUT, False),
        BusesPresetCase(True, False, "stereo", None, _STEREO_OUT, False),
        BusesPresetCase(False, False, "mono", _MONO_IN, _MONO_OUT, False),
        BusesPresetCase(True, False, "mono", None, _MONO_OUT, False),
        BusesPresetCase(True, False, "synth-no-input", None, _STEREO_OUT, False),
        BusesPresetCase(False, True, "stereo", None, None, True),
        BusesPresetCase(False, False, "midi-effect", None, None, True),
    ],
)
def test_buses_properties_body_presets(case: BusesPresetCase) -> None:
    body = buses_properties_body(case.is_synth, case.is_midi_effect, case.preset)
    if case.expect_empty:
        assert body == _EMPTY
        return
    assert case.expect_out is not None
    assert case.expect_out in body
    if case.expect_in:
        assert case.expect_in in body
    else:
        assert "withInput" not in body


def test_buses_properties_body_midi_effect_overrides_stereo_preset():
    body = buses_properties_body(True, True, "stereo")
    assert body == _EMPTY


def test_buses_properties_body_normalizes_legacy_preset():
    body = buses_properties_body(False, False, "synth_no_input")
    assert _STEREO_OUT in body
    assert "withInput" not in body
