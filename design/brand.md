# Brand

Direction: calm enterprise. On every record the state, the date that counts and the next step come first. No brand assets were supplied, so the palette is the project's own (ASSUMED, auto-mode; PROJECT.md).

## Palette

| Token | Value | Use | Contrast |
|---|---|---|---|
| `--sp-brand` | #0f5c6e | primary button, links, next-step edge | white on it 7.6:1 |
| `--sp-brand-dark` | #0a4453 | sidebar | white on it 10.9:1 |
| `--sp-brand-soft` | #e3eff2 | next-step card | ink on it 12:1 |
| `--sp-ink` / `--sp-ink-soft` | #1c2b33 / #51626b | text / labels | above 5.5:1 on white |
| `--sp-line` / `--sp-line-strong` | #cfd8dc / #7b8d96 | dividers / control borders | strong line above 3:1 |
| `--sp-surface` / `--sp-ground` | #ffffff / #f4f7f8 | cards / page | |
| `--sp-info-*`, `--sp-warn-*`, `--sp-danger-*`, `--sp-good-*`, `--sp-neutral-*` | see ds.css | status chips, always with the state in words | at least 4.5:1 |

## Typography

Open Sans (ships with Atlas), then Segoe UI and system-ui. 13 / 15 / 18 / 24 / 32 px, line height 1.5 for text. Body 15 px, checklist question 18 px. Nothing under 13 px.

## Inversions

Light only. The sidebar is dark with white text; the chosen answer on the checklist is a filled button (green, red or grey) with white text and `aria-pressed`.

## Atlas mapping

| Token | Atlas 4 variable |
|---|---|
| `--sp-brand` | `--brand-primary` |
| `--sp-good-fg`, `--sp-warn-fg`, `--sp-danger-fg`, `--sp-info-fg` | `--brand-success`, `--brand-warning`, `--brand-danger`, `--brand-info` |
| `--sp-ink` | `--font-color-default` |
| `--sp-ground` / `--sp-surface` | `--bg-color` / `--bg-color-secondary` |
| `--sp-line-strong` | `--form-input-border-color` |
| `--sp-font` | `--font-family-base` |
