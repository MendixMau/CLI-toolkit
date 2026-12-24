# Does the design reach the app?

10 of 39 design classes and 37 of 37 tokens arrived; 48 of 50 theme knobs point at a design token. Checked 2026-12-24 with bin/check-design-reaches-app.sh, exit 0, clean with 1 warning.

The warning: the wireframe classes (.card, .grid, .field) are drawing aids. The app styles the Mendix widgets under its own sp- classes in app/theme/web/_safeplate.scss with the same tokens; no page uses a class that the stylesheet lacks.

```
WARN  10 of 39 design-system classes exist in app/deployment/web/theme.compiled.css
      Absent: .bar .bind .err .field .grid .head — dormant until a widget carries one, then silently inert.

design system   design/ds.css
built stylesheet app/deployment/web/theme.compiled.css
knob file       app/theme/web/custom-variables.scss
knobs bound     48 of 50 framework knobs point at a design-system token
tokens arrived  37 of 37
tokens valued   37 of 37 carry the design value in a bare :root (0 themed-only, compared block for block)
classes arrived 10 of 39
model classes   0 of 0 asked for by the model are undefined
css-vars mode   $use-css-variables: true

check-design-reaches-app: clean, 1 warning(s) — read them.
```
