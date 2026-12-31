# Contributing to Luthier

Thank you for contributing to Luthier — a **one-shot JUCE/CMake starter project generator** (generate once, then develop in your IDE — no Open/reload workflow). This guide walks you through environment setup, running the test suite, launching the app, and building a standalone bundle.

For architecture and module contracts, see [docs/dev/architecture.md](docs/dev/architecture.md). For end-user documentation (including JUCE/CMake context and Luthier usage), see [docs/user/PDF/Luthier-User-Manual.pdf](docs/user/PDF/Luthier-User-Manual.pdf) (English) or [docs/user/PDF/Luthier-Manuel-Utilisateur.pdf](docs/user/PDF/Luthier-Manuel-Utilisateur.pdf) (French).

## Contributing Code

By submitting a contribution, you agree that your work is licensed under the same
terms as the project ([`LICENSE`](LICENSE) — PolyForm Noncommercial 1.0.0 plus the
additional end-user grant for official binaries and the additional grant for
generated projects), and that Ten Square Software may relicense or dual-license
that contribution as part of Luthier.

## Prerequisites

| Requirement | Notes |
|-------------|-------|
| **Python 3.11+** | Public floor. Maintainer interpreter: 3.14 (`.python-version`). CI tests both. |
| **Git** | Clone the repository and work on a feature branch. |
| **Platform** | macOS, Windows, or Linux. PyInstaller bundles are built on the target OS only (no cross-compilation). |

No JUCE installation is required to develop Luthier itself — only to build the *generated* plugin projects.

## Quick start (core dev loop)

These steps should complete in **under 15 minutes** on a typical machine (verified on macOS, 2026-06-26).

```bash
# 1. Clone and enter the repo
git clone https://github.com/tensquaresoftware/luthier.git && cd luthier

# 2. Virtual environment
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate

# 3. Reproducible install from the hashed lock
python -m pip install -r requirements.lock

# 4. Quality gate (ruff, pyright, pytest, comments, layers, machine paths)
bash scripts/quality/run_quality_gate.sh   # Windows: Git Bash, same command
# pytest alone: .venv/bin/python -m pytest     # Windows: .venv\Scripts\python -m pytest

# 5. Headless template check (exit 0, error: None)
.venv/bin/python main.py --check     # Windows: .venv\Scripts\python main.py --check

# 6. Launch GUI
.venv/bin/python main.py
```

On **macOS**, `main.py` sets the Dock icon from `resources/icons/luthier.png` during development. The squircle mask comes from `luthier.icns` in `dist/Luthier.app` only after a PyInstaller build. If you see the generic Python icon, you are likely running the interpreter directly without an app icon — relaunch after pulling assets, or open `dist/Luthier.app`.

### App icons

Source artwork: `resources/icons/luthier-icon.png` (**1024×1024**, square, background included — export from Figma at 1x) and `resources/luthier-logo.png` / `luthier-logo@2x.png` (About tab). Generated assets (committed):

| File | Use |
|------|-----|
| `resources/icons/luthier.png` | Qt window/Dock icon in dev; Linux PyInstaller executable |
| `resources/icons/luthier.icns` | macOS `Luthier.app` bundle |
| `resources/icons/luthier.ico` | Windows `Luthier.exe` |

Regenerate after editing `luthier-icon.png`:

```bash
.venv/bin/python build/generate_icons.py
```

PyInstaller **fails fast** if the platform icon file is missing (`build/luthier.spec`). `publish/build-dist.py` regenerates icons before each build; on macOS the generator also produces `.ico` for Windows commits. Run `build/generate_icons.py` manually only when you changed `luthier-icon.png` and are not doing a full bundle build.

**Observed timings (macOS, maintainer machine, 2026-06-26):**

| Step | Duration |
|------|----------|
| `python -m pip install -r requirements.lock` | ~1–2 min (first install; depends on network) |
| `python -m pytest` | ~18 s (frozen-bundle tests skip when `dist/` is absent) |
| `main.py --check` | <1 s |

Steps 2–5 (venv → pip → pytest → `--check`) fit comfortably within the 15-minute onboarding goal.

## Build a standalone bundle (optional, extended step)

PyInstaller bundles templates and resources into a self-contained app. Build on each target OS — there is no cross-compilation. Use **`publish/build-dist.py`** (icons, PyInstaller, and a headless `--check` smoke test):

```bash
.venv/bin/python publish/build-dist.py
```

On Windows: `.venv\Scripts\python.exe publish/build-dist.py`

| OS | Output | Headless check |
|----|--------|----------------|
| macOS | `dist/Luthier.app` | included in `publish/build-dist.py` |
| Windows | `dist/Luthier/Luthier.exe` + `_internal/` | included in `publish/build-dist.py` |
| Linux | `dist/Luthier/Luthier` + `_internal/` | included in `publish/build-dist.py` |

Options: `--skip-icons`, `--skip-check`. There is no separate debug bundle — use `.venv/bin/python main.py` for day-to-day development.

PyInstaller 6+ uses an onedir layout on Windows and Linux (`_internal/` subdirectory). A full bundle build may take several minutes — treat it as an optional extended step after the core dev loop. Windows x64 and Linux x86_64 bundles were validated manually in Story 4.2 (2026-06-26).

## Test suite

```bash
.venv/bin/python -m pytest
```

- **No display required** — default suite runs headless; most tests exercise `core/` directly (a few unit tests import lightweight `app/` field-spec helpers).
- **`tests/unit/`** — primarily pure `core/` logic; some modules use `tmp_path` for file I/O.
- **`tests/integration/`** — round-trip generation with pytest's `tmp_path` fixture.
- **`tests/integration/test_frozen_bundle.py`** — validates the PyInstaller bundle when `dist/` exists; **skipped automatically** when no bundle is present. Do not be alarmed by these skips during normal development.
- Configuration: `pyproject.toml` (`[tool.pytest.ini_options]`) is the only pytest config; it sets `testpaths = tests`, `pythonpath = .`, and `python_files = test_*.py`.
- End-of-task gate: `bash scripts/quality/run_quality_gate.sh` (ruff check/format, pyright standard, pytest, comment / layer / machine-path gates).

Cross-platform CMake validation (`cmake -B build` on generated projects) is covered by `tests/integration/test_cmake_cross_platform.py` — Windows x64 and Linux x86_64 configure tests run on matching hosts only (`@pytest.mark.skipif` by platform). Validated on all three OS families (2026-06-26). See [docs/dev/architecture.md](docs/dev/architecture.md#testing).

## Code style and contribution norms

Luthier follows a mandatory **3-phase process** (Design → Implementation → Auto-review) with workshop ceilings. These are project settings, not Martin quotations. Do not return to the former 15-line / 3-parameter / complexity < 5 / indent 2 / class 200 regime.

| Metric | Ceiling |
|--------|---------|
| Logic function | ~40 useful lines |
| UI / glue function | ~50 useful lines |
| Parameters (our code) | 4 (`self` / `cls` excluded) |
| Cyclomatic complexity | 10 (12 if UI / glue justified) |
| Nesting | 4 |
| Useful `.py` file | ~400 lines |

200 lines is a reading target. Boy Scout stays limited to the ticket diff.

Principles: KISS, YAGNI, ETC, DRY/WET, CQS, Boy Scout (ticket diff only). Priority when conflicts arise: **correctness > KISS/YAGNI > SOLID > premature DRY**.

Follow [`.cursor/rules/process-clean-code.md`](.cursor/rules/process-clean-code.md) and [`.cursor/rules/clean-code.mdc`](.cursor/rules/clean-code.mdc). Comments document **non-obvious why** only — never restate what the code does.

### Language conventions

- **Commit messages:** English.
- **UI strings and documentation:** English (NFR5).
- **Python identifiers:** `snake_case` for functions/variables; `PascalCase` for classes.
- **CMake template keys:** `camelCase` (`{projectName}`, `{cxxStandard}`, …).
- **File I/O:** always `encoding="utf-8"`.

### Layer boundaries

- `core/` must **never** import from `app/` (AD-8).
- `app/` must **never** import from `templates/` directly — all generation goes through `core/`.
- See [docs/dev/architecture.md](docs/dev/architecture.md) for the full architecture.

## Folder casing

| Path | Casing | Contents |
|------|--------|----------|
| `docs/` | lowercase | End-user docs and QA procedures (`user/`, `dev/`, `qa/`) |
| `templates/` | lowercase | Bundled JUCE project templates (`Source/`, `CMake/` stay PascalCase) |
| `resources/` | lowercase | Logos and static assets (`icons/` for app icon files) |
| `build/` | lowercase | `luthier.spec`, PyInstaller workpath |
| `dist/` | lowercase | PyInstaller output (`Luthier.app`, `Luthier/` onedir) |
| `.cursor/rules/` | lowercase | Versioned agent rules |
| `rules/` | lowercase | Local copies (gitignored); not the source of truth |
| `app/`, `core/` | lowercase | Python packages |

Do not use a separate `Docs/` folder — keep documentation assets in lowercase `docs/` to avoid case collisions on macOS.

## Product reference (`_bmad-output/`)

The `_bmad-output/` folder is the BMad planning and implementation artifact store — **authoritative for product intent**. Contributor architecture lives in [`docs/dev/architecture.md`](docs/dev/architecture.md). End-user and QA docs live in `docs/`; do not duplicate PRD or epics content into either tree.

| Document | Path |
|----------|------|
| PRD | [`_bmad-output/planning-artifacts/prds/prd-Luthier-2026-06-22/prd.md`](_bmad-output/planning-artifacts/prds/prd-Luthier-2026-06-22/prd.md) |
| Architecture Spine (canonical) | [`_bmad-output/planning-artifacts/architecture/architecture-Luthier-2026-06-22/architecture-spine.md`](_bmad-output/planning-artifacts/architecture/architecture-Luthier-2026-06-22/architecture-spine.md) |
| Architecture Explained (companion) | [`_bmad-output/planning-artifacts/architecture/architecture-Luthier-2026-06-22/architecture-explained.md`](_bmad-output/planning-artifacts/architecture/architecture-Luthier-2026-06-22/architecture-explained.md) |
| Epics & stories | [`_bmad-output/planning-artifacts/epics.md`](_bmad-output/planning-artifacts/epics.md) |
| Architecture (contributor reference) | [`docs/dev/architecture.md`](docs/dev/architecture.md) |
| Project context (AI/dev quick reference) | [`_bmad-output/project-context.md`](_bmad-output/project-context.md) |

> **Note:** For the narrative companion, see [`architecture-explained.md`](_bmad-output/planning-artifacts/architecture/architecture-Luthier-2026-06-22/architecture-explained.md) (Decisions 5–7 include superseded Epic 1 history). AD-5 and AD-7: use **architecture-spine** and [docs/dev/architecture.md](docs/dev/architecture.md).

## Further reading

- [docs/dev/architecture.md](docs/dev/architecture.md) — three-layer design, module contracts, two-pass rendering
- [docs/README.md](docs/README.md) — documentation index
- [docs/user/PDF/Luthier-User-Manual.pdf](docs/user/PDF/Luthier-User-Manual.pdf) — end-user manual (English)
- [docs/user/PDF/Luthier-Manuel-Utilisateur.pdf](docs/user/PDF/Luthier-Manuel-Utilisateur.pdf) — manuel utilisateur (français)
- [docs/user/README.md](docs/user/README.md) — Typst user-manual sources and PDF compile commands
- [README.md](README.md) — project overview and quick start

## Versioning and backward compatibility

Luthier **1.0.0** is the first public release (July 2026). The repository is **public**; users install tagged PyInstaller bundles and persist `preferences.json`, `app_state.json`, and `.luthier.json` sidecars on disk.

**From 1.0.0 onward, treat backward compatibility as a release requirement** for every change merged to `main`:

- **Patch / minor** (`1.0.1`, `1.1.0`): no breaking changes — existing preference keys, app state, sidecar fields, and generated project layouts must keep working; prefer additive schema changes with safe defaults on read.
- **Major** (`2.0.0` only): breaking changes are allowed; document them clearly in `CHANGELOG.md` and the GitHub Release notes, and bump `VERSION` accordingly.

Pre-1.0 development deliberately removed legacy code paths (scaffold-only pivot). That one-time clean break does **not** apply to post-1.0 maintenance.

When you change persisted JSON, the sidecar format, or `templates/`, add or update regression tests under `tests/`. See also [`_bmad-output/project-context.md`](_bmad-output/project-context.md) (AI/dev quick reference).

## CI

[![Build and Test](https://github.com/tensquaresoftware/luthier/actions/workflows/build-and-test.yml/badge.svg)](https://github.com/tensquaresoftware/luthier/actions/workflows/build-and-test.yml)

Every push and pull request to `main` runs [`.github/workflows/build-and-test.yml`](.github/workflows/build-and-test.yml):

1. **`quality-gate`** on `ubuntu-latest` with the maintainer interpreter (3.14): lock install, then `bash scripts/quality/run_quality_gate.sh`
2. **`test`** matrix: `ubuntu-latest`, `windows-latest`, `macos-latest` × Python **3.11** (floor) and **3.14** (maintainer). Each leg installs the lock, then runs ruff, pyright, and pytest
3. **`ci-success`** succeeds only when `quality-gate` and every test leg succeeded. A skipped check is not a success

**Qt runtime per OS:**

- **Linux (`ubuntu-latest`):** apt packages for headless PySide6 — `libegl1`, `libgl1`, `libxkbcommon0`, `libdbus-1-3`. `QT_QPA_PLATFORM=offscreen` on quality-gate and every test leg
- **Windows / macOS:** PySide6 wheels bundle Qt; no extra system packages required in CI

**macOS CI note:** GitHub-hosted `macos-latest` runners are **Apple Silicon** (ARM64). This matches **ARM64-only** `Luthier.app` distribution — CI does not cover Intel Mac standalone app builds.

No CMake, JUCE, or PyInstaller build runs in the test workflow. Tests that need those tools skip automatically (`test_cmake_cross_platform.py` without cmake/JUCE; `test_frozen_bundle.py` without a `dist/` bundle). Platform-specific CMake configure tests run only on the matching matrix leg.

On Linux, match CI when running tests locally: install the same Qt runtime packages and set `export QT_QPA_PLATFORM=offscreen` before the quality gate.

Local checks beyond CI: `main.py --check` and optional `publish/build-dist.py`.

## Publishing a release (maintainers)

`CHANGELOG.md` is the living source of notable product changes (Keep a Changelog, section Unreleased). A visible product change is recorded there. `RELEASE_NOTES.md` is not versioned at the repository root: staging generates `_local/releases/X.Y.Z/RELEASE_NOTES.md` from `publish/templates/RELEASE_NOTES.template.md`. That staged file remains the public GitHub Release body.

Releases are **semver tags without a `v` prefix** (`1.0.0`, `1.0.0-rc1`, …). Pushing a tag triggers [`.github/workflows/release.yml`](.github/workflows/release.yml), which requires a green `ci-success` on the tagged commit, replays ruff / pyright / pytest on Python 3.11 from the lock, then builds PyInstaller bundles on macOS, Windows, and Linux, packages four zips (`Luthier-X.Y.Z-{macos,windows,linux,docs}.zip`), writes `RELEASE_NOTES.md` and `SHA256SUMS.txt`, and creates a GitHub Release with assets attached. Publish runs only if those required jobs succeeded.

**There is no `workflow_dispatch` trigger** — publishing is always `git tag` + `git push origin <tag>` after the version bump is committed.

### Recommended flow (RC → smoke → final)

1. **Bump version** in `app/version.py` (`VERSION` and `REVISION_DATE` as needed). Commit on `main`.
2. **Pre-release (smoke test):**
   ```bash
   git tag 1.0.0-rc1
   git push origin 1.0.0-rc1
   ```
   CI marks the GitHub Release as **pre-release** when the tag contains a prerelease suffix (e.g. `-rc1`).
3. **Manual smoke test** on the GitHub Release artefacts using [docs/qa/smoke-test-three-os.md](docs/qa/smoke-test-three-os.md).
4. **Final release** (after smoke passes): bump to `1.0.0` if needed, commit, then:
   ```bash
   git tag 1.0.0
   git push origin 1.0.0
   ```

The tag name **must match** `VERSION` in `app/version.py` at the tagged commit; the workflow fails fast on mismatch.

### Local release tooling (optional)

For manual assembly without CI, use the same scripts the workflow calls:

```bash
.venv/bin/python publish/build-dist.py          # current OS only
.venv/bin/python publish/prepare-release.py pack
# repeat build/pack on other OS machines, or use import for external zips
.venv/bin/python publish/prepare-release.py finalize
.venv/bin/python publish/prepare-release.py publish   # creates tag + pushes + gh release
```

CI uses `publish-ci` instead of `publish` — the tag already exists when the workflow runs.

**Out of scope:** code signing/notarization, `.msi`/`.pkg` installers, Mac Intel `Luthier.app`.
