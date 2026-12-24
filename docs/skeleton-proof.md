7 of 7 skeleton steps proven

The walking skeleton of this build was the first slice through rows 02 to 05b (settings, sign-in, public entry page) before the module rows.

1. Entity and access: `Platform.SiteSettings`, readable by the site administrator only: `(security-view 'Platform)`; row 02-domain, GATE check PASS.
2. Microflow of the app: `Platform.SUB_Settings_Get`, row 03-shared, GATE check PASS.
3. Page: `Reader.EntryView` at `/p/entry/{Handle}/{Anchor}` answered for a visitor (row 05).
4. Navigation: the bar `Platform.SNIP_TopBar` on `Platform.AppLayout`, home page per role set in row 04-shell.
5. A demo user signed in: `timo` through `login.html` (row 05b).
6. `bin/mendix-gate.sh check` PASS for rows 02 to 05b in docs/progress/GATE-LOG.tsv; the release build and package start PASS on 2026-12-24 20:27 UTC.
7. Journey T-02 (sign in and out) PASS, with its fail control in the same run: a wrong password, an unknown name and a disabled account are refused.

The slice was proven while the first modules were built and written down here afterwards.
