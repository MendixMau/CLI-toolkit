35 of 35 design tokens arrived with the design value

`bin/check-design-reaches-app.sh` on 2026-12-26 against `app/deployment/web/theme.compiled.css`: clean, 1 warning.

- Tokens arrived 35 of 35, valued 35 of 35, all in a bare `:root`; `$use-css-variables: true`.
- Classes asked for by the model and undefined: 0.
- Warning: 29 of 55 classes of `design/ds.css` exist in the app. The absent ones are drawing helpers of the wireframes (`.bind`, `.num`, `.on`) and names replaced by Atlas classes (`.primary` is `.btn-primary`). Nothing in the model uses them.
- Seen in the browser at 1280, 900 and 390 px: `design/ui-reviews/fast-look/`.
