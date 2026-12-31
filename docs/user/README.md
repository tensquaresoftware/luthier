# Luthier — User manuals (Typst)

## Layout

| Path | Role |
|------|------|
| `Source/theme.typ` | Shared layout / typography (`lang: "fr"` \| `"en"`) |
| `Source/Luthier-Manuel-Utilisateur.typ` | French entry point |
| `Source/fr.typ` | French body |
| `Source/Luthier-User-Manual.typ` | English entry point |
| `Source/en.typ` | English body (structure synced with `fr.typ`) |
| `Fonts/` | Font files (Lato, PT Sans, PT Sans Narrow, Source Code Pro, Orbitron) |
| `Screenshots/` | Manual screenshots |
| `PDF/` | Compiled manuals |
| `compile-fr.sh` / `compile-en.sh` | Typst → PDF (version from `app/version.py`) |

The Markdown editions (`user-manual.md`, `manuel-utilisateur.md`) remain the published manuals until the reviewed PDFs replace them.

## Compile

```bash
docs/user/compile-fr.sh
docs/user/compile-en.sh
```

Requires [Typst](https://typst.app/docs/) (`brew install typst`). Outputs:

- `PDF/Luthier-Manuel-Utilisateur.pdf`
- `PDF/Luthier-User-Manual.pdf`

## Notes

- No Pandoc in this path.
- French thin spaces before `; ! ? : »` apply only when `lang: "fr"`.
- Column widths live in the language body files (`fr.typ` / `en.typ`).
- Keep `en.typ` structurally aligned with `fr.typ` when editing content.
