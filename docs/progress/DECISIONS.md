# Decisions of the build

Decisions of the stages are in `PROJECT.md`; the answers to the open questions Q1 to Q9 are in the BRDs and in `RUN.md`.

| Date | Decision | Why |
|---|---|---|
| 2026-12-26 | Java action `JA_Lab_HandIn` and `JA_Lab_Fetch` | A hard limit of 5 seconds for the whole call (BR-29) and one typed answer for every failure; the CLI has no form for an import mapping |
| 2026-12-26 | Java action `JA_Lab_ReadResults` | One result that cannot be read may not stop the others (BR-33); an import mapping stops at the first one |
| 2026-12-26 | Java action `JA_Transaction_Release` | The lock may not be held while the app waits for the laboratory |
| 2026-12-26 | Java action `JA_File_WriteText` | The CSV must be UTF-8 text in a file, there is no activity for that |
| 2026-12-26 | One lock row (`AppState`) for every change | Numbers without gaps and BR-51 with one simple rule; changes are short, tens of users |
| 2026-12-26 | The object `Guidance` gives each page its next step and the allowed buttons | Buttons and texts come from the same check as the action |
| 2026-12-26 | One window `Reason_Edit` for every action that needs a reason | Same behaviour in eight places |
| 2026-12-26 | The remark is a field under the Non-compliant answer and is saved when the inspector leaves it | As in the wireframe; the first version used a window and was replaced after the look |
| 2026-12-26 | No page for an account without a role | Every role has its own home page, so nobody can reach such a page |
| 2026-12-26 | Detail pages read their record again from the database and have an address | A colleague's change was not visible, and a refresh lost the page |
| 2026-12-26 | Contacts are shown with full name and user name; `Profile.LoginName` is a copy of the account name | As in the wireframe; the account name of someone else is not readable through the platform's own user record |
| 2026-12-26 | Two small scripts in the theme: a new page starts at its top, the menu marks the open page | The platform does neither with this layout |
| 2026-12-26 | Walking skeleton was UC-02, so plan row 7 came before rows 5 and 6 | It touches rights, lock, audit, form and list with the least data |
| 2026-12-26 | Submitting asks "Submit this inspection?" | It cannot be undone by the inspector, and a remark that is still being typed is saved first |
| 2026-12-26 | The auditor has the Administration page with the settings, holidays and contact links, read only | BR-03: the auditor reads everything |
| 2026-12-26 | Synchronise with laboratory is also on the Inspections page, for inspectors and team leads | BR-32 gives it to them without a condition |
