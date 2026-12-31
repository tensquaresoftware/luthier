# Changelog

All notable changes to this project will be documented in this file.

The format is based on Keep a Changelog.

## Unreleased

- Add Typst sources and compile scripts for the English and French user-manual PDFs, with UI screenshots.
- Replace the Markdown user manuals with the reviewed Typst PDFs, and point documentation and release packaging at those PDFs.
- Treat tracked PDF manuals as binary files so the quality gate can diff them.
- Drop the dedication from both Typst manuals, tighten repeated passages, and rebalance table column widths.
- Clarify product-type and §6 table headers, raise first-project steps to H2, replace Cursor mentions with Grok Build, and split the quick-reference table evenly.
- Narrow the product-type Type column and give Description and Typical formats equal width; set path-normalization and common-error tables to equal columns.
- Redistribute the OFL manual fonts (Lato, PT Sans, PT Sans Narrow, Source Code Pro, Orbitron) under `docs/user/Fonts/`.
- Require each chantier to land on a dedicated branch; keep `main` for green PR merges.
- Align contributor docs and the agent project context with the current tree (`templates/`, `docs/qa/`, pytest-only suite).
- Keep `MainWindow` as the shell: generate / create-new and preferences import-export now live in dedicated action modules.
- Expose `plugin_settings.bool_to_cmake` instead of importing a private helper from `render_context`.
- Seed the project form from `manufacturerName` only; drop the unused `manufacturer` alias on `Preferences.seed_dict()`.
- Split palette helpers (`app/theme.py`) from stylesheet fragments (`app/theme_styles.py`).

## [1.1.0] - 2026-12-22

- Level Python workshop quality across the tree: extract named responsibilities, name recopied bounds, annotate public functions, and drop stale long-file exceptions.
- Require the short quality review and refuse shared state across threads or workers without a safety contract.
- Relicense the repository under the PolyForm Noncommercial License 1.0.0, with additional grants for official Luthier binaries and generated projects. Copies already received under MIT, including the published Luthier 1.0.0 release, remain under MIT.
