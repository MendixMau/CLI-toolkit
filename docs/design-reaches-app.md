1 of 6 framework knobs bound, 12 of 30 classes arrived, 29 of 29 tokens arrived with the design's value.

Measured with `bin/check-design-reaches-app.sh` on the built stylesheet of commit b542db4: clean, 1 warning.

- **Knobs:** the theme sets component rules with the design tokens directly (`app/theme/web/_safeplate.scss`), so five
  framework knobs stay at their defaults. Judged on the screenshots: buttons, links, focus ring, menu, badges and inputs carry the
  design colours.
- **Classes that did not arrive (18):** names used only by the wireframes' own HTML (`.bind`, `.sp-btn`, `.sp-badge`,
  `.sp-active`, `.sp-bad`, `.sp-danger` and others). The app uses the Mendix button and badge classes with the same tokens. No
  class that the model asks for is undefined (0 of 0).
