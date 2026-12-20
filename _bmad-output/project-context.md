---
project_name: 'Luthier'
user_name: 'Guillaume'
date: '2026-06-22'
sections_completed: ['technology_stack', 'architecture', 'patterns', 'critical_rules', 'backward_compatibility', 'known_issues', 'goals']
---

# Project Context for AI Agents

_Critical rules and patterns for Luthier. Focus on non-obvious details that prevent mistakes._

---

## Technology Stack & Versions

- **Python floor 3.11**, maintainer interpreter **3.14** (`.python-version`). `cp310-abi3` ABI wheel
- **PySide6 ≥ 6.7** — Qt bindings; never PyQt6 (licence incompatibility)
- **PyInstaller ≥ 6.0** — packaging only (dev dependency)
- **No external runtime deps** beyond PySide6; stdlib + PySide6 everywhere
- **Qt style**: `Fusion` + full custom QSS from `app/theme.py`
- **Install**: `python -m pip install -r requirements.lock` (clone reproductible). `requirements.txt` / `requirements-dev.txt` restent des contraintes humaines
- **Run**: `.venv/bin/python main.py` — never `python main.py`
- **Build**: `.venv/bin/python publish/build-dist.py`
- **Headless check**: `.venv/bin/python main.py --check`
- **End of task**: `bash scripts/quality/run_quality_gate.sh` from the repo root
- **CI**: `.github/workflows/build-and-test.yml` (quality-gate, then 3 OS × 3.11 / 3.14, `ci-success`)

---

## Repository Layout

```
Luthier/
├── main.py                        # Entry point: QApplication + MainWindow
├── app/
│   ├── main_window.py             # QMainWindow: tab bar, page stack, bottom bar
│   ├── theme.py                   # Palette + build_stylesheet() — single source of truth for all QSS
│   ├── qss.py                     # repolish() helper
│   ├── resources.py               # Resource helpers
│   ├── pages/
│   │   ├── project.py             # ProjectPage (QScrollArea) — composes all sections
│   │   ├── project_info.py        # ProjectInfoPage — identity fields + bundle ID
│   │   ├── plugin_type.py         # PluginTypePage — radio buttons (synth/effect/midi)
│   │   ├── formats.py             # FormatsPage — checkboxes (AU/VST3/Standalone)
│   │   ├── compilation.py         # CompilationSection — C++ std, defs, include paths
│   │   ├── artefacts.py           # ArtefactsSection — copy settings, per-OS paths
│   │   ├── preferences.py         # PreferencesPage — identity defaults + artefact defaults
│   │   ├── templates.py           # TemplatesPage — C++ source template editor
│   │   └── about.py               # AboutPage — static info
│   └── widgets/
│       ├── validated_field.py     # ValidatedField + FieldSpec + make_field_label()
│       ├── validated_form.py      # ValidatedForm — stacks ValidatedField rows
│       ├── section.py             # Section — titled group with divider
│       ├── combo_field.py         # ComboField — label + QComboBox row
│       ├── text_area_field.py     # TextAreaField — label + QPlainTextEdit
│       ├── save_bar.py            # SaveBar — save/reset button row
│       └── cpp_highlighter.py     # C++ syntax highlighter (regex-based)
├── core/
│   ├── project_generator.py       # ProjectGenerator — orchestrates generation
│   ├── project_writer.py          # ProjectWriter — writes files from templates
│   ├── render_context.py          # build_context() + build_tokens() — data for templates
│   ├── rendering.py               # render() [str.format] + render_tokens() [@KEY@]
│   ├── plugin_settings.py         # Pure functions: flags_for_type, bundle_id, categories
│   ├── validation.py              # Pure field validators → (bool, str) tuples
│   ├── preferences.py             # Preferences — JSON persistence in OS config dir
│   ├── app_state.py               # AppState — last-used parent dir (separate from prefs)
│   └── templates_store.py         # Read/write/reset C++ source template overrides
├── Templates/                     # Bundled project templates (versioned in repo)
│   ├── CMakeLists.txt             # str.format template ({{ }} for CMake literal braces); USER OPTIONS at top
│   ├── CMakeUserPresets.json      # verbatim copy
│   ├── README.md
│   ├── .gitignore / .cursorrules  # verbatim copies
│   ├── .vscode/                   # settings/tasks/launch: str.format; extensions: verbatim
│   ├── CMake/CopyVst3Elevated.ps1 # verbatim copy
│   └── Source/                    # @KEY@ token templates (valid C++ when unrendered)
│       ├── PluginProcessor.{h,cpp}
│       └── PluginEditor.{h,cpp}
├── resources/
│   ├── luthier-logo.png           # README / branding
│   └── icons/                     # App icon (icns, ico, png)
├── build/
│   └── luthier.spec               # PyInstaller spec
├── docs/
│   ├── user/                      # End-user manuals (EN/FR)
│   └── tests/                     # QA checklists
├── luthier.png                    # Logo (README)
├── _bmad-output/
│   ├── architecture.md            # Contributor architecture reference
│   ├── project-context.md
│   └── planning-artifacts/
├── AGENTS.md                      # Agent instructions (French)
├── .cursor/rules/                 # Versioned agent rules
└── rules/                         # Local copies (gitignored)
    └── ...
```

**Folder casing**: `templates/`, `resources/`, `build/`, `dist/`, `docs/`, `app/`, and `core/` are lowercase. `templates/Source/` and `templates/CMake/` use PascalCase for JUCE layout parity.

---

## Architecture

### Data Flow

```
User fills form (ProjectPage)
  → ProjectPage.spec() → ProjectSpec
  → MainWindow._on_generate()
      → (optional) destination folder picker
      → destination_blocks_generate(project_dir)?
          → if non-empty AND NOT session same-path carve-out → status error + QMessageBox.warning → STOP
          → if non-empty AND session same-path → confirm_yes_no (destructive regenerate) → cancel → STOP
      → ProjectGenerator.generate(spec [, allow_overwrite=True when confirmed])
          → guard: raise GenerateBlockedError if target non-empty and not allow_overwrite (defense-in-depth)
          → render_context.build_context(spec) → context dict (str.format keys)
          → render_context.build_tokens(spec) → tokens dict (@KEY@ keys)
          → ProjectWriter(templates_dir, project_dir, overrides).write(context, tokens)
              → files on disk + .luthier.json sidecar (write-only metadata); preserves `.git` on replace
      → record in-memory lastGeneratedProjectDir (session only, not persisted)
      → ProjectPage.load(spec)   ← baseline sync after successful Generate
      → AppState.remember_parent(spec.host_destination_dir()) + save()  [app_state.json only]
Preferences.accent_color → apply_accent_theme() on all tabs
```

### Two-Pass Template Rendering

**Critical distinction** — two separate rendering mechanisms:

| Pass | Files | Method | Key Format | Purpose |
|------|-------|--------|-----------|---------|
| str.format | CMakeLists.txt, *.cmake, .vscode/*.json, README.md | `rendering.render()` | `{key}` | CMake/JSON templates |
| Token replace | Source/*.{h,cpp} | `rendering.render_tokens()` | `@KEY@` | C++ stays valid without substitution |

In str.format templates, literal CMake braces must be doubled: `${{VAR}}` renders as `${VAR}`.

Source file tokens: `@PROJECT_NAME@`, `@PROJECT_DISPLAY_NAME@`, and `@CREATE_BUSES_PROPERTIES_BODY@` (multi-line bus layout body for `PluginProcessor.cpp`).

### Write-only sidecar (AD-3, Epic 9)

`ProjectWriter._write_sidecar()` writes `.luthier.json` alongside CMake/sources at generation time. Key rules:
- Sidecar content is `ProjectSpec.to_dict()` — full project metadata **except** `accentColor`
- **No module reads `.luthier.json` at runtime** — reference metadata for humans and AI tools only
- Epic 2 (Reliable Project Reload) is **superseded by Epic 9** (scaffold-only generator)

### Template Overrides

Users can override the 4 Source files. Override path: `~/.../AppConfigLocation/Luthier/templates/Source/<filename>`.  
`templates_store` module manages read/write/reset. `ProjectWriter._override_for()` checks overrides only for `_TOKENIZED` files.

### Preferences Persistence

`core/preferences.py` — JSON at `~/.../AppConfigLocation/Luthier/preferences.json`.  
Keys: `manufacturer`, `manufacturerCode`, `pluginCode`, `companyCopyright`, `companyWebsite`, `companyEmail`, six workspace keys (`destinationDirWindows/Macos/Linux`, `juceDirWindows/Macos/Linux`), `artefactsDirWindows/Macos/Linux`, `copyToSystemFolders`, `copyToArtefactsDir`.

**AD-5 (revised):** `preferences.json` is written **only** by: (1) first-launch factory file creation, (2) Preferences tab auto-save on valid edit, (3) successful Import Preferences. `MainWindow` calls `prefs.save()` only after auto-save or import — **never** after Generate Project. Generate must not call `Preferences.update(ProjectSpec)`.

### App State

`core/app_state.py` — JSON at `~/.../AppConfigLocation/Luthier/app_state.json` (sibling of `preferences.json`, **not** part of Import/Export profile).  
Fields: `lastUsedParentDir`, `lastPrefsProfileDir`, `windowGeometry` (Qt bytes, macOS/Windows), `windowRect`, `windowMaximized`. Written after successful Generate (`remember_parent`), Import/Export path picks, and window resize/move (debounced). Used by Choose… dialog start dirs via `dialog_start_dir()` and by `MainWindow` to restore size, position (macOS/Windows), and maximized state. On Linux, size is restored from `windowRect`; position is best-effort and not guaranteed under Wayland.

---

## UI Patterns

### Tabs (not sidebar)

Navigation is a **`QTabBar`** at the top (not a sidebar). Tabs: `["Project", "Preferences", "Templates", "About"]`. Controlled by `MainWindow` via `QStackedWidget`.

### Section Composition

`ProjectPage` (QScrollArea) composes sections using `Section(title, body_widget)`. Each section widget is standalone and reusable. Sections: Project Info, Plugin Type, Formats, Compilation, Artefacts.

### Validated Fields

`ValidatedField(FieldSpec)` — label + QLineEdit + ✓/✗ mark + inline error. Validator signature: `(str) -> (bool, str)`. Mark is hidden when field is empty. Error label is visible only when field is non-empty and invalid.

`ValidatedForm` — vertical stack of `ValidatedField`s, emits `validityChanged` as aggregate.

`FieldSpec` dataclass: `key`, `label`, `validator`, `default=""`, `placeholder=""`.

`make_field_label(text)` — creates a fixed-width (150px) left-aligned `QLabel#FieldLabel`. Use it for all form row labels for consistent alignment.

### Signal Pattern

Pages emit `validityChanged = Signal(bool)`. `MainWindow` connects to `ProjectPage.validityChanged` to enable/disable "Generate Project" button.

### QSS Theming

All styling is in `app/theme.py:build_stylesheet()`. The `Palette` class defines all colours. `kMainColor_ = "#FF6633"` is the single accent source.

Orange action buttons use `objectName`: `#GenerateButton`, `#SaveButton`, `#ActionButton`.

Status labels: `#StatusOk` (green) / `#StatusErr` (red). Apply with `repolish()` after changing `objectName` property.

Dynamic property states (e.g., `#FieldMark[state="ok"]`) require `repolish(widget)` after `setProperty(...)`.

SVG icons (checkbox tick, combo caret) are written to the OS cache dir at startup using `_icon_url()`.

### PyInstaller Frozen Assets

When frozen, `sys._MEIPASS` is set. `templates_dir()` in `project_generator.py` resolves `sys._MEIPASS / "Templates"`. The spec bundles `Templates/` and `Resources/luthier.svg`. Qt SVG plugins are included for the logo.

---

## Critical Implementation Rules

### Python

- Public Python floor: **3.11**. Maintainer machine: **3.14**
- Annotations are **minimal in the tree today**. Do not annotate the whole tree in a rules ticket. A **new diff** follows [`.cursor/rules/python-standards.mdc`](../.cursor/rules/python-standards.mdc): public functions get parameter and return annotations
- Existing `Optional[X]` from `typing` may stay until a touched public signature is updated
- All file I/O: `encoding="utf-8"` explicitly
- No f-strings in QSS (already uses f-string in `build_stylesheet`; keep existing pattern)
- `QStandardPaths` for all OS-specific paths (config, cache) — never hardcode `~/Library` etc.

### Clean Code Rules (`.cursor/rules/process-clean-code.md` — MANDATORY)

3-phase process for every code change:
1. **DESIGN** — SRP, DRY/YAGNI/KISS/ETC, explicit names, dependencies
2. **IMPLEMENTATION** — follow design; if limit exceeded → stop and extract
3. **AUTO-REVIEW** — check all metrics; failure → back to phase 1

Workshop ceilings (same as `.cursor/rules/clean-code.mdc` and `CONTRIBUTING.md`). Project settings, not Martin quotations. Do not return to the former 15-line / 3-parameter / complexity < 5 / indent 2 / class 200 regime:

| Metric | Ceiling |
|--------|---------|
| Logic function | ~40 useful lines |
| UI / glue function | ~50 useful lines |
| Parameters (our code) | 4 (`self` / `cls` excluded) |
| Cyclomatic complexity | 10 (12 if UI / glue justified) |
| Nesting | 4 |
| Useful `.py` file | ~400 lines |

200 lines is a reading target. Files already longer than ~400 (`app/main_window.py`, `publish/prepare-release.py`, `tests/unit/test_preferences.py`) stay unsplit unless the diff grows them.

Priority when conflicts: **correctness > KISS/YAGNI > SOLID > premature DRY**

### Naming Conventions

- Python files: `snake_case.py`
- Python classes: `PascalCase`
- Python functions/variables: `snake_case`
- Qt object names (for QSS): `PascalCase` strings (`setObjectName`)
- Validators: `validate_<field_name>(value: str) -> ValidationResult`
- Form keys (dict keys from `.values()`): `camelCase` (matches CMake template placeholders)
- Git commits: English only
- Folder names at project root: `PascalCase` (except Python packages `app/`, `core/`)

### Backward Compatibility (post-1.0.0 — MANDATORY)

**Effective 2026-07-10:** Luthier **1.0.0** is published on GitHub (public repo). Pre-1.0 work intentionally dropped legacy paths (Epic 9 §2.3); **from 1.0.0 onward, preserve backward compatibility on every change** unless shipping an explicit **major** semver bump (`2.0.0`).

Apply on each PR / story:

| Surface | Rule |
|---------|------|
| **`preferences.json`** | Existing keys keep meaning and valid defaults; new keys optional; never rename/remove without migration |
| **`app_state.json`** | Same — tolerate missing keys on read; never break window restore or path memory |
| **`.luthier.json` sidecar** | `ProjectSpec.to_dict()` shape is a public contract for generated projects and external tools; additive fields only in minor/patch |
| **`Templates/` output** | Generated skeletons from 1.0.0 must still configure/build; template token/placeholder renames need compat shims or a major bump |
| **`core/` public API** | Validators, `ProjectSpec`, generation pipeline — no silent breaking signature or semantics in patch/minor |
| **Frozen bundles** | PyInstaller users on an older `X.Y.Z` must not break when upgrading within the same major |

**Semver:** tags without `v` prefix (`1.0.0`, `1.1.0`, `2.0.0`). Patch/minor = compatible; major = allowed breaking changes (document in release notes).

**Tests:** add or extend regression tests when touching persisted JSON, sidecar schema, or template contracts.

### No Comments Policy

Comments only for **non-obvious WHY** (hidden constraint, workaround, subtle invariant). Never document WHAT the code does. Never reference the current task/story in comments.

### PySide6 Specifics

- Always `QVBoxLayout(parent_widget)` — pass parent directly; do not call `setLayout()` separately
- `QScrollArea.setWidgetResizable(True)` required for content to fill width
- `QComboBox` with custom view needs `setView(QListView())` to fix truncation
- Dynamic QSS properties: call `repolish(widget)` (from `app/qss.py`) after `setProperty()`
- Never use `app.exec_()` (deprecated) — use `app.exec()`

### Template Authoring

When modifying `Templates/CMakeLists.txt` or `*.cmake`:
- All CMake variable references become `${{VAR}}` (double-brace to survive `str.format`)
- All project values use single braces: `{projectName}`, `{cxxStandard}`, etc.
- Optional blocks (headerSearchPaths, extraDefinitionsBlock) are injected as pre-formatted multiline strings or empty strings — never conditional in the template itself

When modifying Source templates:
- Use `@PROJECT_NAME@`, `@PROJECT_DISPLAY_NAME@`, and optionally `@CREATE_BUSES_PROPERTIES_BODY@` in `PluginProcessor.cpp`
- Templates must be valid C++ without substitution where possible (no `{` placeholders); `@CREATE_BUSES_PROPERTIES_BODY@` is replaced at generation time

---

## Known Issues / Areas for Improvement

These were identified during brownfield analysis and represent the main refactoring targets:

1. **Test coverage** — core validators, generation pipeline, and write-only sidecar covered by `tests/unit/` and `tests/integration/`; Qt widget tests remain manual (AD-6)
2. **`ProjectWriter._reset_project_dir()` is destructive** — replaces the project dir on generation, but users cannot trigger overwrite on non-empty dirs (Story 9.2 hard block); empty-dir replace remains for first-time scaffold into an empty folder
3. **Preferences auto-save** — `PreferencesPage` auto-saves on valid edit; Generate no longer writes `preferences.json` (Story 5.4)
4. **`MainWindow` orchestration is wide** — handles generation, status, prefs, templates: borderline single responsibility
5. **JUCE dir on Project tab** — exposed via `FolderField`; persisted on `ProjectSpec` / `.luthier.json` sidecar (write-only)
6. **`_field_specs` and `_pref_specs` are long data tables** — acceptable as pure data (complexity 1); current workshop ceilings, not the former 15-line regime
7. **`build_stylesheet()` is a long QSS string** — acceptable as pure data; matches pre-existing pattern
8. **No error boundary for template rendering** — `str.format` with a malformed template raises `KeyError`; not caught gracefully
9. **`ProjectPage.config()` returns artefact values only** — naming is misleading; `config` sounds like "all settings" but is only the copy/artefact half

---

## Feature Goals (Next Development Phase)

From user requirements stated at project init:

1. **One-shot scaffold generation** — Luthier generates JUCE/CMake skeletons only; no reload/reopen path (Epic 9)
2. **User-supplied source templates** — already implemented via `templates_store`; needs UX polish and documentation
3. **Test suite** — unit tests for `core/` (validators, render_context, plugin_settings) as baseline; no mocking needed (pure functions)
4. **JUCE version / path management** — expose JUCE location in Preferences for users who don't use the default `/Applications/JUCE`
5. **CLAP format support** — mentioned in CMakeLists.txt comment as future; Linux priority

---

## Reference Paths

| Resource | Path |
|----------|------|
| Prototype generator (reference only, do not modify) | `/opt/sdks/JUCE-8/Tools/Juce-Project-Generator/` |
| Projucer sources (UX/feature inspiration) | `/Applications/JUCE/extras/Projucer/` |
| JUCE installation | `/Applications/JUCE/` |
| GitHub repo | `https://github.com/tensquaresoftware/luthier` |
| Preferences JSON (runtime) | `~/Library/Preferences/Luthier/preferences.json` (macOS) |
| App state JSON (runtime) | `~/Library/Preferences/Luthier/app_state.json` (macOS) |
| Template overrides (runtime) | `~/Library/Preferences/Luthier/templates/Source/` (macOS) |
