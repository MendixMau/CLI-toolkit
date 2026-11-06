# A second language: the four decisions that decide whether a user ever sees the translations

**Applies to:** Mendix CLI 11.16.
**Purpose:** adding a language to a Mendix app built with Mendix CLI: which language is the source, which
are enabled, which one a user starts in, and a language switch that works for a non-admin role.
Read it before the first translation script, and the moment a language picker errors, shows a blank
label, or changes nothing.
**Source:** field run 2026-10-09, a regulatory-QA demo app (Mendix 11.15.0) authored
in Spanish, with Spanish and Portuguese added as a change request. Writing the strings went cleanly
(418 per language). Everything around them failed. These were four separate failures, each green on the
gate (`bin/mendix-gate.sh check`, 0 errors). Writing the strings themselves: no Mendix CLI equivalent is
known here, so ask `(apropos "translation")` and `(apropos "language")` first; if nothing comes back,
the string import is a step for the person at the keyboard. This file is the rest.

---

## The one-line finding

> The translations were correct the whole time. What the user saw was decided by the source
> language, the user's language and the switch, and a gate looks at none of them.

| What the user saw | What was actually wrong | § |
|---|---|---|
| Picking a language raised an error and nothing changed | The Marketplace LanguageSelector writes `System.User_Language` from the browser; a normal role could not | 4 |
| The picker showed no text at all | The demo users were on `en_US`, which this project's picker configuration left out of its list | 3 |
| There is no English to offer | Captions were authored in Spanish under the default `en_US` | 1 |
| The login page stayed Spanish | `theme/web/login.html` is outside the translation system | 5 |

---

## 1. Decide the source language before the first caption

Every caption is stored under the project's **default language**, whatever language it is written
in. This app's captions were authored in Spanish under the default `en_US`, so `en_US` *is* Spanish.
A user on `en_US` sees Spanish, and there is no English to offer without retranslating.

Changing the default later moves no text and nothing warns (the gate is at 0 errors either way).
The fix for a wrong source is to change the default language and re-write the captions. So, at Stage 3,
ask the user one question and record the answer in `PROJECT.md`: *which language are captions written
in, and is that the language users get, or a hidden source?*

When the authored language is not the default (the common case on a project that started from
a blank template): keep the default as a hidden source, enable the real languages, and give the authored
language a translation that **copies its strings verbatim**. That same file is where Mendix's own
English platform texts (validation messages, paging, confirmation buttons) are translated;
otherwise they stay English in the Spanish UI.

Method, whatever the writing tool: enable each real language with completeness checking off, and give
the authored language a translation that copies its strings verbatim (`Guardar` as `Guardar`), next to
the translated platform texts (`Go to first page` as `Ir a la primera página`).

No Mendix CLI equivalent known for the settings write and the translation write: look for them with
`(apropos "language")` and `(apropos "translation")`, then `(describe 'name)` a returned name, and never guess a
form. Keep the dictionary in one generator (a small script that writes one file per language), not in
hand edits: a renamed caption has to change in one place, and the files are re-applied after every
caption change.

**Probe:** read the project settings for the default language and the enabled list (MCP `read`, find the
view with `(apropos "settings")`). No Mendix CLI equivalent for the old per-language `N translated, K to go`
count: judge completeness in the running app (step 6).

## 2. Agree what is not translated

Captions are model text; **data is not**. Product names, imported documents, generated rule
explanations, certificate and CSV contents stay in the language they were stored in. Ask the user
before translating (this project: *data stays Spanish*, recommended in chat, not contested) and
record it, or the first review reports a half-translated app.

## 3. Start users in a language they can see

A user's language is `System.User_Language`. A user on no language or on the hidden source gets
source text, and a picker whose list leaves that language out has nothing to show as the current
one. That was this project's blank label, observed with this widget configuration: the list was
`System.Language` filtered `[Code != 'en_US']`, so the demo users' own language was not in it.

Set it where accounts are created; for seeded demo accounts, in after-startup, leaving a choice the
user already made alone:

The after-startup microflow (or the account-creation flow) retrieves the System.Language with the
wanted code, retrieves the demo account that has no language other than the hidden source, and, when
both exist, changes the account's `System.User_Language` to it and commits without events. Build it
from server skill `mendix-microflows`; a user who already chose a language is left alone.

## 4. The language switch: do not use the Marketplace LanguageSelector for a normal role

**What failed.** LanguageSelector v1.1.3 reads `System.User_Language` from the session user and
commits a new value **from the browser**. For this project's non-admin role the pick raised an
error and changed nothing, and **on this project no grant route was found**:

- **Model script**: a grant of `User_Language` on the Account specialization passed the old check and
  was refused on apply: the entity "has no member User_Language", because the member belongs to
  `System.User`. Not re-measured on Mendix CLI 11.16: before trying it, load server skill `mendix-security`; if it
  fails the same way, stop and use the microflow route below.
- **Studio Pro**: the hand step (Account, access rule, tick `User_Language`) was tried by the user:
  **Studio Pro does not offer that member.** The hand step was impossible, and a script had already
  shipped describing it.

What is **not** established is that a normal user can never write their own `User_Language`: that
member is governed by the System module's own access rules, which a user role receives through the
`System.User` module role. So before replacing the widget, run one probe:

- `(security-view)` shows whether the role's module roles include `System.User`.
  (On this project it did, for both roles, and the pick still failed.)
- Is the picker reading the session user (`System.User`) rather than a specialization such as
  `Administration.Account`? This widget takes no user binding; it uses the session user.

If both hold and the pick still fails, do not write the Account hand step and do not spend a session
on the access rule. Replace the widget. The recipe below works either way.

**What works.** A microflow applies no entity access, so it may set the signed-in user's own
language; Mendix applies a language when the client loads, so the button reloads afterwards.

Build three documents from server skills `mendix-microflows` and `mendix-security`:

- `SUB_SetLanguage ($Code: String)`: retrieve the System.Language with that code (first), and when it
  and `$currentUser` are not empty, change `$currentUser`'s `System.User_Language` to it and commit.
  Document it as "Only touches the current user; ignores an unknown code."
- One nanoflow per language, `ACT_LanguageES` and so on: call the microflow with the code, then the
  NanoflowCommons `Reload` JavaScript action.
- Execute rights on the microflow and the nanoflows for the module's user role, in the same apply
  (`security-is-not-a-later-script.md`). Make sure the module role exists first; check with
  `(role-matrix 'MyModule)`.

Two buttons in the layout's top bar replace the picker (place them with server skill `mendix-pages`). Needs
NanoflowCommons for `Reload`. Label the buttons in their own words (`ES`, `PT`), not with
`System.Language.Description`, which is whatever the runtime stored and is usually English.
The old lint convention complained about a JavaScript call in an `ACT_` document. Run
`(naming-review 'MyModule)` and, if it flags the name, accept it with that reason or drop the prefix.

Highlight the active language from **`<html lang>`**, which Mendix writes from the user's language.
There is no data read, so no access question at all:

```scss
html[lang^="es"] .lang-switch-es,
html[lang^="pt"] .lang-switch-pt { background: var(--color-primary); color: var(--color-on-primary); }
```

**Probe:** in the running app (Playwright or lib.js), after switching, `document.documentElement.lang` starts with the new
code. Measured here: `pt` after switching to `pt_PT`, with the menu reading *Histórico*.

## 5. The login page is yours to translate

`theme/web/login.html` is a static file: no Mendix translation reaches it and there is no user
language before sign-in. This project gave it `data-i18n` keys, a small inline script swapping them
and an `ES | PT` toggle remembered in `localStorage`. It does not set the user's language after
sign-in; §3 and §4 do.

## 6. Verify in the running app, per language and per role

A green gate proves none of §1 to §5. **Sign in as a non-admin user**, because the §4 failure does not
reproduce as an administrator, and for each enabled language:

1. Switch; the page reloads in that language: menu, page titles, buttons, grid headers, and one
   Mendix platform text (a validation message or the paging bar).
2. The active button is highlighted (`<html lang>` changed).
3. Sign out and in again: the choice persisted.
4. A page with data shows the data in its stored language (§2).

**Done means** 4 of 4 checks, for every enabled language × every user role, written down with a
screenshot each (this project: 2 languages × 2 roles, the screenshots in its demo guides). A
language showing source text everywhere is an enabled-language question first
(read the settings view), before anything is re-translated.
