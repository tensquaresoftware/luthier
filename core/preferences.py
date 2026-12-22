"""User preferences persisted as JSON, replacing generator-configuration.py edits."""

import contextlib
import json
from pathlib import Path

from PySide6.QtCore import QStandardPaths

from core import validation
from core.accent_colors import (
    ACCENT_COLOR_CORRECTED_MESSAGE,
    DEFAULT_ACCENT_COLOR,
    accent_color_file_value_differs,
    normalize_accent_color,
    validate_accent_color,
)
from core.json_files import atomic_write_text
from core.paths import (
    WORKSPACE_KEYS,
    host_workspace_field_key,
    normalize_path_dict_values,
    normalize_portable_path,
)
from core.plugin_settings import PLUGIN_TYPES, TYPE_INSTRUMENT

_DEFAULTS = {
    "manufacturer": "My Company",
    "manufacturerCode": "Myco",
    "pluginCode": "Mypl",
    "companyCopyright": "",
    "companyWebsite": "",
    "companyEmail": "",
    "destinationDirWindows": "",
    "destinationDirMacos": "",
    "destinationDirLinux": "",
    "juceDirWindows": "",
    "juceDirMacos": "",
    "juceDirLinux": "",
    "pluginType": TYPE_INSTRUMENT,
    "pluginFormats": "AU VST3 Standalone",
    "cxxStandard": "C++17",
    "preprocessorDefinitions": "",
    "headerSearchPaths": "",
    "artefactsDirWindows": "",
    "artefactsDirMacos": "",
    "artefactsDirLinux": "",
    "copyToSystemFolders": False,
    "copyToArtefactsDir": False,
}

_PROFILE_KEYS = (
    "manufacturer",
    "manufacturerCode",
    "pluginCode",
    "companyCopyright",
    "companyWebsite",
    "companyEmail",
    *WORKSPACE_KEYS,
    "pluginType",
    "pluginFormats",
    "cxxStandard",
    "preprocessorDefinitions",
    "headerSearchPaths",
    "copyToSystemFolders",
    "copyToArtefactsDir",
    "artefactsDirWindows",
    "artefactsDirMacos",
    "artefactsDirLinux",
)

_IDENTITY_KEYS = (
    "manufacturer",
    "manufacturerCode",
    "pluginCode",
    "companyCopyright",
    "companyWebsite",
    "companyEmail",
)

_WORKSPACE_KEYS = WORKSPACE_KEYS

_ARTEFACT_KEYS = (
    "copyToSystemFolders",
    "copyToArtefactsDir",
    "artefactsDirWindows",
    "artefactsDirMacos",
    "artefactsDirLinux",
)

_COMPILATION_KEYS = ("cxxStandard", "preprocessorDefinitions", "headerSearchPaths")

_PLUGIN_KEYS = ("pluginType", "pluginFormats")

_VALID_PLUGIN_TYPES = frozenset(key for key, _ in PLUGIN_TYPES)
_VALID_PLUGIN_FORMATS = frozenset({"AU", "VST3", "Standalone"})
_VALID_CXX = frozenset({"C++17", "C++20", "C++23"})
_IDENTITY_CHECKS = (
    ("manufacturer", validation.validate_manufacturer_name),
    ("manufacturerCode", validation.validate_manufacturer_code),
    ("pluginCode", validation.validate_plugin_code),
    ("companyCopyright", validation.validate_optional),
    ("companyWebsite", validation.validate_optional),
    ("companyEmail", validation.validate_optional),
)
_PATH_CHECKS = (
    ("preprocessorDefinitions", validation.validate_optional),
    ("headerSearchPaths", validation.validate_optional),
    ("artefactsDirWindows", validation.validate_optional_path),
    ("artefactsDirMacos", validation.validate_optional_path),
    ("artefactsDirLinux", validation.validate_optional_path),
)

LOAD_WARNING_MESSAGE = "Preferences file was corrupt and has been reset to defaults."

BOOTSTRAP_WARNING_MESSAGE = (
    "Preferences could not be loaded from disk; using defaults for this session."
)

_LEGACY_WORKSPACE_KEYS = frozenset({"destination", "destinationDir", "juceDir"})


def _parse_preferences_file(path: Path) -> dict | None:
    """Return the JSON object from path, or None when the file is corrupt."""
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except (json.JSONDecodeError, OSError):
        return None
    if not isinstance(raw, dict):
        return None
    return raw


def _prepare_loaded_raw(raw: dict) -> dict:
    """Drop null strings and legacy workspace keys from a loaded payload."""
    prepared = _normalize_null_strings(raw)
    for key in _LEGACY_WORKSPACE_KEYS:
        prepared.pop(key, None)
    return prepared


def _fill_empty_host_destination(data: dict) -> None:
    host_dest = host_workspace_field_key("destination")
    if not str(data.get(host_dest, "") or "").strip():
        data[host_dest] = factory_defaults()[host_dest]


def _profile_after_failed_validation(profile: dict) -> dict:
    """Keep loaded profile keys on top of factory defaults after a failed validate."""
    data = factory_defaults()
    for key in _PROFILE_KEYS:
        if key in profile:
            data[key] = profile[key]
    _fill_empty_host_destination(data)
    return data


def _loaded_accent_warning(raw_accent: object) -> str | None:
    if raw_accent is None or not str(raw_accent).strip():
        return None
    if validate_accent_color(raw_accent)[0]:
        return None
    return ACCENT_COLOR_CORRECTED_MESSAGE


def factory_defaults(desktop: str | None = None) -> dict:
    """Return a fresh profile dict with factory values (Desktop on host OS)."""
    data = dict(_DEFAULTS)
    if desktop is None:
        desktop = QStandardPaths.writableLocation(QStandardPaths.StandardLocation.DesktopLocation)
    if not str(desktop).strip():
        desktop = str(Path.home())
    host_dest = host_workspace_field_key("destination")
    data[host_dest] = normalize_portable_path(desktop)
    return data


def _normalize_null_strings(data: dict) -> dict:
    return {k: ("" if v is None else v) for k, v in data.items()}


def _complete_profile(data: dict) -> dict:
    """Fill missing profile keys from code defaults (import full-replace semantics)."""
    migrated = normalize_path_dict_values(data)
    merged = {key: migrated.get(key, _DEFAULTS.get(key)) for key in _PROFILE_KEYS}
    return _normalize_null_strings(merged)


def _validate_host_destination(value: str, *, required: bool) -> tuple[bool, str]:
    if not value.strip():
        return (False, "Destination is required.") if required else (True, "")
    return validation.validate_destination(value)


def _first_validator_error(profile: dict, checks: tuple) -> tuple[bool, str] | None:
    for key, validator in checks:
        ok, message = validator(str(profile.get(key, "")))
        if not ok:
            return False, message
    return None


def _validate_workspace_fields(
    profile: dict, *, require_host_destination: bool
) -> tuple[bool, str] | None:
    host_dest = host_workspace_field_key("destination")
    host_juce = host_workspace_field_key("juce")
    ok, message = _validate_host_destination(
        str(profile.get(host_dest, "")),
        required=require_host_destination,
    )
    if not ok:
        return False, message
    ok, message = validation.validate_optional_path(str(profile.get(host_juce, "")))
    if not ok:
        return False, message
    for key in WORKSPACE_KEYS:
        if key in (host_dest, host_juce):
            continue
        value = str(profile.get(key, ""))
        if not value.strip():
            continue
        ok, message = validation.validate_optional_path(value)
        if not ok:
            return False, message
    return None


def _validate_plugin_shape(profile: dict) -> tuple[bool, str] | None:
    plugin_type = str(profile.get("pluginType", ""))
    if plugin_type not in _VALID_PLUGIN_TYPES:
        return False, "Plugin type must be instrument, audio-effect, or midi-effect."
    formats = str(profile.get("pluginFormats", "")).split()
    if not formats:
        return False, "Select at least one plugin format."
    if not all(fmt in _VALID_PLUGIN_FORMATS for fmt in formats):
        return False, "Plugin formats must be AU, VST3, and/or Standalone."
    cxx = str(profile.get("cxxStandard", ""))
    if cxx not in _VALID_CXX:
        return False, "C++ standard must be C++17, C++20, or C++23."
    for flag in ("copyToSystemFolders", "copyToArtefactsDir"):
        if flag in profile and not isinstance(profile[flag], bool):
            return False, f"{flag} must be a boolean."
    return None


def validate_profile(
    data: dict,
    *,
    require_host_destination: bool = True,
) -> tuple[bool, str]:
    """Validate an imported or in-memory profile dict; return (ok, first error)."""
    profile = _complete_profile(data)
    identity_error = _first_validator_error(profile, _IDENTITY_CHECKS)
    if identity_error:
        return identity_error
    workspace_error = _validate_workspace_fields(
        profile, require_host_destination=require_host_destination
    )
    if workspace_error:
        return workspace_error
    path_error = _first_validator_error(profile, _PATH_CHECKS)
    if path_error:
        return path_error
    shape_error = _validate_plugin_shape(profile)
    if shape_error:
        return shape_error
    if "accentColor" in data:
        ok, message = validate_accent_color(data["accentColor"])
        if not ok:
            return False, message
    return True, ""


class Preferences:
    """Loads, holds and saves the persisted default values."""

    def __init__(self, path: Path):
        self._path = path
        self._data = dict(_DEFAULTS)
        self._accent_color_warning: str | None = None
        self._load_warning: str | None = None
        self._initialized = False

    @staticmethod
    def default_path() -> Path:
        location = QStandardPaths.StandardLocation.AppConfigLocation
        base = QStandardPaths.writableLocation(location)
        return Path(base) / "preferences.json"

    def ensure_initialized(self) -> None:
        if self._initialized:
            return
        if self._path.exists():
            self.load()
        else:
            self._data = factory_defaults()
            self._data["accentColor"] = DEFAULT_ACCENT_COLOR
            try:
                self.save()
            except OSError as error:
                raise OSError(f"Could not create preferences at {self._path}: {error}") from error
        self._initialized = True

    def bootstrap(self) -> None:
        """Load or create preferences; fall back to in-memory defaults on failure."""
        try:
            self.ensure_initialized()
        except OSError:
            if self._initialized:
                return
            self._data = factory_defaults()
            self._data["accentColor"] = DEFAULT_ACCENT_COLOR
            if self._load_warning is None:
                self._load_warning = BOOTSTRAP_WARNING_MESSAGE
            self._initialized = True

    @property
    def accent_color_warning(self) -> str | None:
        return self._accent_color_warning

    @property
    def load_warning(self) -> str | None:
        return self._load_warning

    def load(self) -> None:
        self._accent_color_warning = None
        self._load_warning = None
        if not self._path.exists():
            return
        raw = _parse_preferences_file(self._path)
        if raw is None:
            self._reset_corrupt_file()
            return
        raw = _prepare_loaded_raw(raw)
        raw_accent = raw.get("accentColor")
        profile = _complete_profile(raw)
        self._apply_loaded_profile(profile)
        ok, _message = validate_profile(self.to_dict())
        if not ok:
            self._data = _profile_after_failed_validation(profile)
        self._data["accentColor"] = normalize_accent_color(raw_accent)
        self._accent_color_warning = _loaded_accent_warning(raw_accent)
        if not ok or accent_color_file_value_differs(raw_accent):
            self.save()

    def _apply_loaded_profile(self, profile: dict) -> None:
        self._data.update({key: profile[key] for key in _PROFILE_KEYS})
        _fill_empty_host_destination(self._data)

    def save(self) -> None:
        payload = {key: self.get(key) for key in _PROFILE_KEYS}
        payload["accentColor"] = self.accent_color
        atomic_write_text(self._path, json.dumps(payload, indent=2))

    def _reset_corrupt_file(self) -> None:
        self._load_warning = LOAD_WARNING_MESSAGE
        self._data = factory_defaults()
        self._data["accentColor"] = DEFAULT_ACCENT_COLOR
        with contextlib.suppress(OSError):
            self.save()

    def get(self, key: str) -> object:
        return self._data.get(key, _DEFAULTS.get(key))

    @property
    def accent_color(self) -> str:
        return normalize_accent_color(self._data.get("accentColor"))

    def set_accent_color(self, value: str) -> None:
        self._data["accentColor"] = normalize_accent_color(value)

    @property
    def host_juce_dir(self) -> str:
        return str(self.get(host_workspace_field_key("juce")) or "").strip()

    def to_dict(self) -> dict:
        return {key: self.get(key) for key in _PROFILE_KEYS}

    def apply_profile(
        self,
        data: dict,
        *,
        require_host_destination: bool = True,
    ) -> None:
        profile = _complete_profile(normalize_path_dict_values(data))
        ok, message = validate_profile(
            profile,
            require_host_destination=require_host_destination,
        )
        if not ok:
            raise ValueError(message)
        if "accentColor" in data:
            ok, message = validate_accent_color(data["accentColor"])
            if not ok:
                raise ValueError(message)
        for key in _PROFILE_KEYS:
            self._data[key] = profile[key]
        if "accentColor" in data:
            self.set_accent_color(data["accentColor"])

    def seed_dict(self) -> dict:
        """Project-form seed snapshot (camelCase keys for ProjectPage.load/reset)."""
        seed = {
            "manufacturerName": self.get("manufacturer"),
            "manufacturerCode": self.get("manufacturerCode"),
            "pluginCode": self.get("pluginCode"),
            "companyCopyright": self.get("companyCopyright"),
            "companyWebsite": self.get("companyWebsite"),
            "companyEmail": self.get("companyEmail"),
            "pluginType": self.get("pluginType"),
            "pluginFormats": self.get("pluginFormats"),
            "cxxStandard": self.get("cxxStandard"),
            "preprocessorDefinitions": self.get("preprocessorDefinitions"),
            "headerSearchPaths": self.get("headerSearchPaths"),
            "copyToSystemFolders": self.get("copyToSystemFolders"),
            "copyToArtefactsDir": self.get("copyToArtefactsDir"),
            "artefactsDirWindows": self.get("artefactsDirWindows"),
            "artefactsDirMacos": self.get("artefactsDirMacos"),
            "artefactsDirLinux": self.get("artefactsDirLinux"),
        }
        for key in WORKSPACE_KEYS:
            seed[key] = self.get(key)
        seed["manufacturer"] = seed["manufacturerName"]
        return seed

    def apply_form(self, identity: dict, workspace: dict, artefacts: dict) -> None:
        profile = dict(self.to_dict())
        for key in _IDENTITY_KEYS:
            if key in identity:
                profile[key] = identity[key]
        for key in _WORKSPACE_KEYS:
            if key in workspace:
                profile[key] = workspace[key]
        for key in _ARTEFACT_KEYS:
            if key in artefacts:
                profile[key] = artefacts[key]
        for key in _PLUGIN_KEYS + _COMPILATION_KEYS:
            if key in identity:
                profile[key] = identity[key]
        self.apply_profile(profile)
