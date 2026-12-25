29 of 29 design tokens arrived in the built stylesheet with the design's value.

30 classes in the design file, 12 arrived and 18 did not (NOT DONE, listed below); 1 framework knob out of 6 is bound to a token.

Measured with `bin/check-design-reaches-app.sh` on the built stylesheet of commit b542db4: clean, 1 warning.

- **Knobs:** the theme sets component rules with the design tokens directly (`app/theme/web/_safeplate.scss`), so five
  framework knobs stay at their defaults. Judged on the screenshots: buttons, links, focus ring, menu, badges and inputs carry the
  design colours.
- **Classes that did not arrive (18):** names used only by the wireframes' own HTML (`.bind`, `.sp-btn`, `.sp-badge`,
  `.sp-active`, `.sp-bad`, `.sp-danger` and others). The app uses the Mendix button and badge classes with the same tokens. No
  class that the model asks for is undefined (0 of 0).
