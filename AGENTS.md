# AGENTS.md — Luthier

Réponds à Guillaume en français. Code, identifiants, chemins, commandes : anglais tels quels.

App Python / PySide6. Générateur **one-shot** de projets JUCE / CMake. Pas un projet C++. Ne pas coller le pack C++.

Couches : `app/` → `core/` → `templates/`. AD-8 : `core/` n’importe pas `app/`. Exception Qt produit : `core/` peut importer `QStandardPaths` seulement, dans `core/preferences.py`, `core/app_state.py`, `core/templates_store.py`. Pas de widgets dans `core/`.

BMad est déjà installé localement (`_bmad/`, `.agents/`, gitignorés). `_bmad-output/` est versionné. Ne pas coller l’overlay BMad pack.

## Règles

Produit, à conserver :

- `.cursor/rules/communication-fr.md` — règle de chat. Ne pas ajouter `communication-fr.mdc` pack
- `.cursor/rules/process-clean-code.md`
- `.cursor/rules/cpp-juce-standards.mdc` — templates C++ générés seulement, pas le Python Luthier

Socle commun, `.cursor/rules/` :

- `commits-on-request.mdc`
- `repo-language.mdc`
- `comments.mdc`
- `clean-code-principles.mdc`
- `solid.mdc`

Pack Python, `.cursor/rules/` :

- `python-standards.mdc`
- `clean-code.mdc`
- `tests.mdc`
- `layers.mdc`
- `python-clone.mdc`
- `merge-ready.mdc`
- `branch-pr-flow.mdc`

Le métier reste dans le dépôt. `rules/` local reste gitignoré ; la source versionnée est `.cursor/rules/`.

## Fin de tâche de code

Depuis la racine, venv actif ou `.venv` présent :

```bash
.venv/bin/pytest
```

Tests pytest déjà là (`tests/`). UI et PyInstaller restent manuels ou smoke.

Pas encore de porte pack. Pas de `Scripts/quality/run_quality_gate.sh`, pas de `quality-gate.json`, pas de ruff, pas de pyright. Ne pas inventer `Scripts/` : le dossier produit existant est `scripts/`.

## Environnement

- `.venv/` hors Git
- Install actuelle : `pip install -r requirements-dev.txt`
- Plancher public : Python 3.11. Machine mainteneur : 3.14
- Pas encore de lock, pas de `.python-version`, pas de `pyproject.toml` — cible pack, hors des règles
- Pas de chemin machine commité
- Qt / PySide6 / PyInstaller : notes produit, pas le défaut du scaffold pack

## Git

Commit, push, PR, merge : seulement sur demande explicite.
