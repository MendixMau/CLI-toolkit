39 of 39 design tokens arrived in the built stylesheet; 4 of 6 framework knobs bound; 1 warning explained

Instrument: `bin/check-design-reaches-app.sh`, 2026-12-24.

```
WARN  16 of 51 design-system classes exist in app/deployment/web/theme.compiled.css
      Absent: .actions .approved .bind .brand .cols .dialog — dormant until a widget carries one, then silently inert.

design system   design/ds.css
built stylesheet app/deployment/web/theme.compiled.css
knob file       app/theme/web/custom-variables.scss
knobs bound     4 of 6 framework knobs point at a design-system token
tokens arrived  39 of 39
tokens valued   39 of 39 carry the design value in a bare :root (0 themed-only, compared block for block)
classes arrived 16 of 51
model classes   0 of 0 asked for by the model are undefined
css-vars mode   $use-css-variables: true

check-design-reaches-app: clean, 1 warning(s) — read them.
```

The warning: the class names of design/ds.css are those of the wireframes; the app uses the same rules under the prefix `fw-` (app/theme/web/_fernwater.scss), because Mendix puts its own classes on the elements. The two unbound knobs are not used by any page.
