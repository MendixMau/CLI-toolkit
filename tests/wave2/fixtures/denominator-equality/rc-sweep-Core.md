10 of 30 interactive elements swept across 5 of 5 pages (10 PASS, 0 FAIL, 0 error, 0 N/A, 20 NOT SWEPT by rule/unreached)

wiring · Core · 2026-12-09
Read as: these elements are wired to something. Not that the something is correct.
Method: Playwright via tests/lib.js (one session at a time, logout confirmed each run), real navigation (top menu / buttons), effect = page title, DOM text length or modal count changed. 2026-12-09, model commit 521e0de, app http://localhost:8080.
Rule for this pass: no data-changing buttons were clicked (Verstuur, Accepteer, Kies, Terugdraaien, Publiceren, Opslaan, Bewaar, Gelezen, Akkoord, Goedkeuren/Afkeuren, Volledige synchronisatie, Bied aan, Bekijk voorstel, Nieuw bericht). Those rows are NOT SWEPT (rule), counted in the denominator, never read as PASS. They need a sweep on a disposable database.

| Page | Element | Verdict | Effect |
|---|---|---|---|
| shell | mx-name-menuBar1-0 Profiel | PASS | title -> Profiel |
| shell | mx-name-menuBar1-1 Overig | PASS | title -> Overig |
| shell | mx-name-menuBar1-2 Rooster | PASS | title -> Rooster |
| shell | mx-name-sidebarToggle3 (390) | PASS | navigation tree shown (Profiel/Overig/Rooster) |
| Profiel_Menu | mx-name-dossierLink | PASS | -> Persoonlijk dossier |
| Profiel_Menu | mx-name-alertsLink | PASS | -> Meldingen |
| Profiel_Menu | mx-name-signOutButton Afmelden | NOT SWEPT | would end the harness session; logout is proven by lib.js logout() |
| Profiel_Menu | Beheer · Dienstindeling (indeler_lc) | NOT SWEPT | seen, not clicked (target reached as role home) |
| Profiel_Menu | mx-name-committeeLink (commissie_lc) | NOT SWEPT | seen, not clicked |
| Profiel_Menu | Beheer · Koppelingen (beheerder) | NOT SWEPT | seen, not clicked |
| Overig_Menu | mx-name-alertsButton | PASS | -> Meldingen |
| Overig_Menu | mx-name-swapLink | PASS | -> Ruildiensten |
| Overig_Menu | mx-name-newsLink | PASS | -> Nieuws |
| Overig_Menu | mx-name-questionLink | PASS | -> Vraag aan de commissie |
| Alert_List | mx-name-markAllButton | NOT SWEPT | data-changing |
| Alert_List | mx-name-markReadButton x10 | NOT SWEPT | data-changing (note: offered on already-read alert — LOOK P2) |
| Admin_Home | mx-name-syncButton | NOT SWEPT | data-changing (full sync) |
| Offline_Info | phone bottom nav Home / Layouts / Templates / Widgets (4) | NOT SWEPT | Atlas template items — LOOK P1, should not exist |
