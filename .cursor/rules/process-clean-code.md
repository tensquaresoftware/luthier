---
description: Processus 3 phases, principes de design, plafonds d’atelier pack
alwaysApply: true
---

# Process & Clean Code

## Avant tout code — 3 phases obligatoires

1. **DESIGN** — SRP, duplication (DRY/WET), abstractions **YAGNI**, solution **KISS**, choix **ETC** (facile à modifier), noms explicites, dépendances, plafonds d’atelier ci-dessous.
2. **IMPLEMENTATION** — Suivre le design. Dépassement de limite → **STOP** et extraire.
3. **AUTO-REVIEW** — SOLID + principes ci-dessous + limites. Échec → retour phase 1.

**Exception :** prototype / POC / spike explicite → phase 1 skippable ; proposer refactor Clean + tests `core/` après validation.

## Principes de design (prioritaires)

| Principe | Consigne agent |
|---|---|
| **KISS** | Solution la plus simple qui fonctionne |
| **YAGNI** | Uniquement le besoin du story / FR en cours |
| **ETC** | Chaque choix facilite le prochain changement probable |
| **WET → DRY** | Dupliquer une fois OK ; factoriser quand duplication **stable** (≥ 2e occurrence confirmée) |
| **Boy Scout** | Limité au diff du ticket. Dette historique = chore séparée |
| **CQS** | Fonction = commande (mute) **ou** requête (lit) — pas les deux |

**En cas de conflit :** correctness > KISS/YAGNI > SOLID > DRY prématuré.

## Plafonds d’atelier (réglages projet, pas Martin)

Mêmes chiffres que `clean-code.mdc`, `CONTRIBUTING.md` et `_bmad-output/project-context.md`. Ne pas revenir au régime 15 lignes / 3 paramètres / complexité < 5 / indent 2 / classe 200.

| Métrique | Plafond |
|---|---|
| Fonction logique | ~40 lignes utiles |
| Fonction UI / colle | ~50 lignes utiles |
| Paramètres (notre code) | 4 (`self` / `cls` exclus) |
| Complexité cyclomatique | 10 (12 si UI / colle justifiée) |
| Imbrication | 4 |
| Fichier `.py` utile | ~400 lignes |

200 lignes = cible de lecture, pas une porte.

Fichiers déjà plus longs que ~400, à ne pas découper tant que le diff ne les fait pas grossir :

- `app/main_window.py` (~550)
- `publish/prepare-release.py` (~584)
- `tests/unit/test_preferences.py` (~489)

Fin de tâche de code : `bash scripts/quality/run_quality_gate.sh` depuis la racine, venv installé depuis le lock, puis revue courte `quality-review.mdc`. Dossier portes : `scripts/quality/`.

## Signaux d'alarme

- « C'est un peu long mais ça va » → refactor
- Abstraction « pour le futur » sans besoin actuel → YAGNI, simplifier
- Nom de fonction introuvable → trop de responsabilités
- Commentaire « Part 1 / Part 2 » → chaque partie = fonction séparée

## Règle d'or

Une limite ou un principe ci-dessus échoue → ne pas présenter le code ; refactorer d'abord.

Idéaux Martin : `clean-code-principles.mdc`. SOLID : `solid.mdc`. Atelier Python : `clean-code.mdc`.
