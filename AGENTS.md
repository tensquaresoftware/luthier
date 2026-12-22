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
- `chantier-on-branch.mdc`
- `repo-language.mdc`
- `comments.mdc`
- `clean-code-principles.mdc`
- `solid.mdc`
- `quality-review.mdc`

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

Depuis la racine, venv installé depuis le lock :

```bash
bash scripts/quality/run_quality_gate.sh
```

Le dossier portes est `scripts/quality/` (minuscules). Ne pas créer `Scripts/`. UI et PyInstaller restent manuels ou smoke.

Fin de tâche : portes, puis revue courte `quality-review.mdc`.

## Environnement

- `.venv/` hors Git
- Install : `python -m pip install -r requirements.lock`
- `.python-version` = `3.14` ; `pyproject.toml` : `requires-python = ">=3.11"`
- Plancher public : Python 3.11. Machine mainteneur : 3.14
- `requirements.txt` / `requirements-dev.txt` restent des contraintes humaines ; le clone reproductible passe par le lock
- Pas de chemin machine commité
- Qt / PySide6 / PyInstaller : notes produit, pas le défaut du scaffold pack

## Changelog

Un changement produit visible se date dans CHANGELOG.md sous Unreleased.

## Licence

La licence du dépôt est `LICENSE` (PolyForm Noncommercial 1.0.0, plus les grants des binaires officiels et des projets générés). Ne pas réintroduire MIT. Ne pas recopier PolyForm dans les templates des projets générés.

## Git

Un chantier se fait sur une branche (`chantier-on-branch.mdc`). Commit, push, PR, merge : seulement sur demande explicite.
