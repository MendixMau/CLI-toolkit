1 of 2 interactive elements swept across 1 of 1 pages (1 PASS, 1 NOT SWEPT by rule; text input + 4 checkboxes are monkey-test scope)

wiring · Dossier · 2026-12-09
Read as: these elements are wired to something. Not that the something is correct.
Method: Playwright via tests/lib.js (one session at a time, logout confirmed each run), real navigation (top menu / buttons), effect = page title, DOM text length or modal count changed. 2026-12-09, model commit 521e0de, app http://localhost:8080.
Rule for this pass: no data-changing buttons were clicked (Verstuur, Accepteer, Kies, Terugdraaien, Publiceren, Opslaan, Bewaar, Gelezen, Akkoord, Goedkeuren/Afkeuren, Volledige synchronisatie, Bied aan, Bekijk voorstel, Nieuw bericht). Those rows are NOT SWEPT (rule), counted in the denominator, never read as PASS. They need a sweep on a disposable database.

| Page | Element | Verdict | Effect |
|---|---|---|---|
| Dossier_Mine | mx-name-dossierBackButton Terug | PASS | -> Profiel |
| Dossier_Mine | mx-name-dossierSaveButton Opslaan | NOT SWEPT | data-changing |
