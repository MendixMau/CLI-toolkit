7 of 14 brand tokens seen in the running app (computed styles, 5 of 5 apps, 2026-12-09 15:20 UTC) — sidebar PASS, body background PASS, primary button FAIL (darkened)

# Does the design reach the app — card dispute orchestration (5 apps)

Yardstick: `design/brand.md` (palette 11 tokens + typography: font family, body size + radius = 14). The brand is written
into each app's `theme/web/custom-variables.scss` by `bin/apply-theme.sh` (block appended at line ~606, `:root` CSS custom
properties, `$use-css-variables: true`). Measured with Playwright `getComputedStyle` on live elements, signed in as each
app's demo role at 1280 and 390 (`/tmp/.../look/look2.js`, `look3.js`; values identical in all five apps and both widths).
`getComputedStyle(document.documentElement)` confirms every brand variable is set to the brand value in all five apps
(`--brand-primary #1F3A5F`, `--bg-color #F4F6F8`, ... `--border-radius-default 4px`): the tokens arrived in the sheet; the
question below is whether an element wears them.

## The three elements the brief names

| Element | brand.md | Computed (all 5 apps) | Verdict |
|---|---|---|---|
| Sidebar `.region-sidebar` background | `--brand-primary` #1F3A5F | rgb(31, 58, 95) = #1F3A5F | PASS (via `--navsidebar-bg`) |
| Primary button `.btn-primary` (`mx-name-newButton`, `serviceButton`, `refreshButton`) background | `--brand-primary` #1F3A5F | color(srgb 0.0973 0.1820 0.2980) = #192E4C | **FAIL** — Atlas paints buttons with the brand colour darkened 20 % (`0x1F*0.8 = 0x19`); the button reads as the hover shade. Text #FFFFFF, radius 4px OK |
| Body background | `--background` #F4F6F8 | rgb(244, 246, 248) = #F4F6F8 | PASS |

## All 14 tokens

| # | Token | brand.md | Seen on (computed) | Seen? |
|---|---|---|---|---|
| 1 | `--brand-primary` | #1F3A5F | sidebar + top bar background #1F3A5F | yes |
| 2 | `--brand-primary-hover` | #16304F | not measured (hover state); the resting primary button is #192E4C, neither value | no |
| 3 | `--surface` | #FFFFFF | default buttons (Back, Cancel) #FFFFFF; grid rows white in every screenshot | yes |
| 4 | `--background` | #F4F6F8 | body #F4F6F8 | yes |
| 5 | `--text` | #1C2430 | body text and form labels #1C2430 | yes |
| 6 | `--text-muted` | #5B6675 | labels render #1C2430 at 14px (brand: muted, 12px); no element found wearing #5B6675 | no |
| 7 | `--border` | #D5DBE2 | Data grid cell border #D5DBE2 | yes |
| 8 | `--success` | #1E7A46 | `.btn-success` (Uphold, Merchant accepts) #18623A — darkened 20 %; no status badge exists | no |
| 9 | `--warning` | #9A6200 | `.btn-warning` (Send representment) #7B4E00 — darkened 20 % | no |
| 10 | `--danger` | #B3261E | `.btn-danger` (Fraud: block card, Reject, Decline) #8F1E18 — darkened 20 % | no |
| 11 | `--info` | #2B5F9E | nothing on any of the 22 pages uses it (no status badges) | no |
| 12 | font family | "Open Sans", -apple-system, ... | `font-family: Poppins, sans-serif` (`--font-family-base` still the Atlas default) | no |
| 13 | body size | 14px | 14px | yes |
| 14 | `--radius` | 4px | primary button border-radius 4px | yes |

## What it means

- The palette reached the chrome (sidebar, top bar, page background, text, grid lines). The app reads as navy/grey, one
  product across five apps — the brand's main intent holds.
- Not reached: the font (Open Sans was mapped to `--font-family-base` in brand.md's table but the theme block does not set
  it), muted text for labels, and the exact button fills: Atlas Core derives button backgrounds from the brand variables
  with a 20 % darkening, so every coloured button is one shade darker than brand.md. Either accept (record it in brand.md)
  or set the button variables (`--btn-primary-bg` and siblings) explicitly in the theme block.
- Status colours are used on buttons, not on status badges (brand.md: "status only ... never decoration"); `--info` has no
  carrier at all. See final-look-2026-12-09.html S12.
- The toolkit's static `bin/check-design-reaches-app.sh` (run per app with `MPR_FILE=apps/<App>/<App>.mpr`) printed
  "tokens arrived 2 of 28 ... clean": it matches ds.css token *names* against the built sheet, so brand tokens mapped onto
  Atlas names (`--background` -> `--bg-color`) count as absent, and a 2-of-28 result still reads "clean". Logged in
  TOOLKIT-FINDINGS.md.
