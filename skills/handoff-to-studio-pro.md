# Handing the app over: to Studio Pro, a colleague, the next team

**Applies to:** any full build that leaves the session it was built in. A small app keeps the shorter list of `poc-build.md` step 9.
**Purpose:** the person who takes over opens, runs and changes the app without asking the builder. One page, `docs/handover.md`,
says what the model cannot.

> **The model travels. The data and the settings of a running app do not.**

| What | Lives in | Travels with git? |
|---|---|---|
| Entities, flows, pages, security, constants with their defaults | the `.mpr` and `mprcontents/` | yes |
| Demo records, accounts made at run time, uploaded files | the app's database and file store | no |
| Keys typed into an admin page, an AI agent's chosen model | database rows | no |
| Values from `constants.json`, `MX_*` or `CONSTANTS_*`, private configuration values | one machine | no |

**What goes wrong without it.** The app opens, builds and runs, and is empty, or silent, or nobody can sign in. Nothing gives an
error, so there is nothing to search for. In the field an agent with 2 versions and 9 available models had no model bound; the
only sign was a red line on a page that nobody opens.

Status: the page below was made for a finished trial app and compared with a separate read of its model (2026-12-28).
**Not run: opening the result in Studio Pro on another person's machine.**

## 1. The hand-over page

Write `docs/handover.md` when the build closes: after the last judge round, before the cutover questions or before somebody else
starts. The gate lists it at Stage 7 as a report; it blocks nothing. Facts come from a command or a file, never from memory.

```markdown
# Hand-over: <app>, commit <sha>, <date>

## Open and run it
Mendix <version> exactly (Studio Pro of that version) · model: <path to the .mpr> · Java <major>
Start: <the command of RUN.md or README> · first start takes <minutes> · address: <URL> · sandbox: <URL, build>, or none

## Constants
<output of: bin/mendix-constants.sh list, every `?` replaced by who sets it, per environment>

## Who can sign in
| Account | Role | Made by | Password comes from | Exists in |
|---|---|---|---|---|

## What does not travel
| What | Where it lives now | How to make it again |
|---|---|---|

## Known gaps
| Gap | What a user sees | Source |
|---|---|---|

## Not tested
<what, and why>

## Check it yourself in ten minutes
1. sign in as each role · 2. the main list has rows · 3. finish <the main process> · 4. <the one integration> gives <a known answer>
```

| Section | Take it from |
|---|---|
| Version, Java | the first line of `bin/mendix-constants.sh list`; `mendix legacy show-java-version <mpr>`; the toolkit commit is in `PROJECT.md` |
| Constants, demo users | `bin/mendix-constants.sh list`: the total in its first line is the number of rows. Exit 2: write NOT READ, never "none" |
| Accounts from a seed | the list cannot see these. Find the flow that makes them, and what switches it on: `git grep -n -e Account -e System.User.Name scripts/`, `tests/users.json` |
| Does not travel | every page where an admin types a key or picks a model; files on disk; the scheduled events and the start-up flow at the end of the list (a Free App runs no scheduled events) |
| Known gaps | the `known limit` and `cut` rows of `docs/trace.md`; the open findings of the **newest** `docs/judge*/judge.json` and `docs/improvement-register.md`; "known not to work" in the README or `RUN.md`, which can be older than the judge report; `ASSUMED` rows of `PROJECT.md` that nobody confirmed |
| Not tested | `NOT RUN` and `SKIPPED` in `docs/progress/STAGE6-CLOSE.md`; for a sandbox, `deploy-to-sandbox.md` step 5 |

Passwords and keys are never on the page: name where the value is kept. "None" under Known gaps needs its denominator:
`none: 41 of 41 trace rows built, judge backlog empty`.

**Done when** no `?` is left, the number of constants and demo users equals the list, and somebody who did not build the app has
followed "Open and run it" from a fresh clone. Not done by a second person: say so on the page.

## 2. Their machine first

**Before the project leaves:** `bin/demo-login-tiles.sh --check --strict` must say that the sign-in page has no demo buttons; `--remove` takes them out. Their password file is
not in git, but Studio Pro packs what is in the theme folder, so a publish or an export from this folder would carry it.

`bash <toolkit>/bin/doctor.sh <project>` names what is missing before anybody blames the app. Studio Pro has to be **the exact version**
of the model: a newer one offers to convert, which nobody on an older one can undo; an older one refuses. Studio Pro has to have a
private value for each constant that the list shows as "this machine only".
Studio Pro that crashes while opening, with Git in the stack trace, is a known fault of Studio Pro (seen on 11.12.1), not a broken model:
open a copy of the folder without `.git` to tell the two apart (that check is not tried here).

## 3. Demo data is a button, not a start-up event

Data that a start-up flow makes cannot be cleared or made again without a restart. For an app that others will show:

- **After startup** keeps only what the app cannot work without. **Seed** and **Wipe** are buttons on an admin page. Seed creates or
  finds, so pressing it twice changes nothing.
- **Show the result as state:** a live count on the same card that goes from 0 to 5, not a message that claims it.
- **Wipe never deletes accounts.** Where the account entity is the sign-in, a wipe that takes it locks everyone out. Keep accounts,
  reference data and connection settings, and say so in the button's caption. Delete children before parents.
- **A value from an environment variable needs a second way in:** an admin page where a person can type it, and a line that says
  whether it is set. In Studio Pro and on a Free App the variable does not exist.
- **An AI agent's model is a database row.** Show it live on that page, `model bound: yes / no`, so that somebody sees it before the demo.
- Demo records that people will edit are easier to keep as Excel files in git, with one import per file.

More about which data to make: `fixture-seeding.md`.

## 4. Or hand over the database

Quickest when somebody has to demo today. Three conditions:

- **The dump and the encryption key travel together.** Stored credentials are encrypted with the constant `Encryption.EncryptionKey`
  (32 characters; values start with `{AES3}`). With another key the page shows a key that is there, and each call fails.
- **The dump is a secret:** it holds password hashes and tokens. Hand it over directly, never in git or in an issue.
- The receiver needs PostgreSQL and a configuration that points at it. Files are apart from the database
  ([restore a backup locally](https://docs.mendix.com/developerportal/operate/restore-backup-locally/)). The built-in database
  stays behind: it is in `deployment/`, which git ignores.

## 5. Working on it together afterwards

- **One writer of the model at a time**, also between commits. While somebody works in Studio Pro, the agent writes documents and tests
  only; it stops its server first (`bin/mendix-serve.sh stop`). Parts of a model do not merge as text.
- Take a colleague's commit in, then run `bin/mendix-gate.sh check` before building on it. Changed on both sides:
  `bin/mendix-merge.sh` (`mendixcli-existing-app.md`).
- **One history, two addresses.** Create the app on the platform first and mirror it to the code host. Already built without it:
  `platform-link.md` §3 brings the existing model in without rewriting history. Each session after that: `teamserver-alignment.md`.
- The colleague opens the app from Team Server in Studio Pro; Mendix does not support a clone made on the command line there.
- For a one-time hand-over without git, `(export-package! "dir")` writes an `.mpk`. It has no history, no documents and no tests.
