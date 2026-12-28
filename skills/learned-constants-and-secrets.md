# Constants and secrets — decide the channel before you write the value

**Applies to:** any Mendix CLI project.
**Purpose:** for any value that differs between environments — an encryption key, an API base
URL, an integration username and password, a batch size, a feature toggle — decide **which
channel supplies it** before it is written anywhere, and make a value that is missing in a
deployed environment fail loudly instead of surfacing as a bug in an unrelated subsystem.

Instruments: `bin/mendix-constants.sh list` prints every constant with a verdict of Step 5, never a value, and reads the
decisions in `docs/constants-register.md`. `bin/mendix-constants.sh body` writes the Default configuration values into the
runtime (11.16 and 11.17 apps; below).

---

## The failure this exists to prevent

A Mendix build project on a free-node sandbox, 2026-09-16. The coaching agent on the deployed sandbox sat loading forever. The model
looked right, the three Mendix Cloud GenAI keys were valid, the app started clean. Pasting a
key by hand into the connector's own **Import key** dialog was refused with:

> For the key import to work, the Encryption module must be configured correctly. Contact your
> system administrator to make sure the Encryption key constant is set and has the right number
> of characters (32).

The cause was one constant: `Encryption.EncryptionKey`, shipped by its marketplace module as
`default ''`. MxGenAIConnector encrypts a key's access token while storing it, so the empty
constant blocked **every** route at once — Import key, Create key, and the startup microflow
that registers the keys. The error names *Encryption*; the symptom is in *GenAI*; half a day
went into "the Cloud GenAI resource pack must be missing".

Locally it had always worked, because the value came from a machine-local constant store —
gitignored, invisible to a deployed environment and to every other clone.

**The whole defect is one sentence: nobody decided where that value comes from in a deployed
environment, so the answer was "nowhere", and the app said so in the wrong language.**

---

## Step 1 — The rule

> **No value that varies by environment is ever a literal in a microflow, a page, a Java action
> or a theme file. It is a constant, and the constant's channel is decided at the same moment
> the constant is created.**

What varies by environment, in practice (this is the list to sweep for, not a taxonomy):

| Kind | Examples | Almost always |
|---|---|---|
| Crypto material | `Encryption.EncryptionKey`, signing keys | **secret**, 32 chars exactly for Encryption |
| Integration credentials | API username, password, bearer token, client secret, API key | **secret** |
| Endpoints | REST base URL, OData service root, SMTP host, database of record | not secret, but always differs |
| Identity | mail-from address, environment name shown in the header, support URL | not secret |
| Behaviour | batch size, page size, timeouts, retry counts, feature toggles | not secret |

**From Mendix 11.18 (beta): the Authentication document.** It defines once how the app authenticates to
an external service (Basic or OAuth 2.0); microflows use it through the Get Authentication Data activity,
and Java actions and connectors can use it too. On 11.18+, prefer it to credentials assembled in each
integration, and keep its secret values in the channels below, never in a committed file. The activity's
result holds the password or access token: do not log, show or store it. Not tried on the Mendix CLI:
check that it has a form for the document before you plan a row on it. Sources:
[release notes](https://docs.mendix.com/releasenotes/studio-pro/11.18/),
[Get Authentication Data](https://docs.mendix.com/refguide/get-authentication-data/).

---

## Step 2 — The five channels, and which one wins

| # | Channel | Where it lives | Reaches a deployed cloud environment? |
|---|---|---|---|
| 1 | **Model default** | the constant itself, in the `.mpr`, in git and Team Server | **yes — and it is the only channel a free node has** |
| 2 | Default configuration value | the `.mpr`'s Default configuration: `(set-configuration-value! c 'Mod.Const "1")` (idioms table), read at the next start on 11.18 with CLI 0.9; on 11.16 and 11.17 `bin/mendix-constants.sh body` through `apply` must first write it into the `MicroflowConstants` custom setting (mendixcli-gotchas.md B-2) | no, local runs only |
| 3 | Local secret channel | `app/.mendix-cache/cli/constants.json` (keys `"<Module>.<Constant>"`), or `MX_<Module>_<Constant>` in the environment of the MCP server (for `start-app!`) or of `mendix app run`: VERIFIED on Mendix CLI 0.0.7-beta, Linux x64, 2026-12-11 (blank app, Boolean constant read by a microflow). Read at a start from stopped, not by a reload (the data-keeping start (`mendixcli-gotchas.md`) on a running app keeps the old value). The env var beats constants.json and a Default-configuration value; constants.json against a configuration value was not tested. The model keeps an empty default; the runtime logs `Constants from outside the model: <names>` (names only). Keep `.mendix-cache/` out of git | no, local runs only |
| 4 | Runtime environment variable | `CONSTANTS_<MODULE>_<NAME>` | yes, wherever you control the container |
| 5 | Developer Portal constant | Environments → *env* → Constants | yes — **licensed nodes only** |

Later numbers win at runtime where they exist. Read that table as a hierarchy of *reach*, not
of preference: 1 reaches everywhere and is the least private; 5 is the most private and reaches
the fewest environments you will actually be standing in.

### The free-node rule — measured, not assumed

A Mendix **free / sandbox** environment has **no Constants tab at all**, and the Deploy API
does not offer a way in either: with a Personal Access Token, v4 returns **404** for both
`/api/v4/apps/{app}/environments/{env}/settings/constants` and `…/constants`, and v1 rejects a
PAT outright (`INVALID_CREDENTIALS`, HTTP 400). Verified 2026-09-16 against a live free node. The documentation now says that
v1 takes a PAT (`platform-link.md` trap 2); not measured again, and a free node still has no Constants tab to write to.

> **On a free node, channel 1 is the only channel. A constant with no model default is empty
> there, permanently, and no browser session, API call or agent can change that.**

So a demo or sandbox that must simply work is a deliberate decision to put working values in
the model — and to treat them as burned. Say so on the constant and in the register; do not
discover it later.

**Ask the platform which tier it is, at architecture time.** One `GET /apps/{id}` on the Deploy
API returns `licenseType` and `planName`; `free` means channel 1 only, so decide the defaults then,
not at the first deploy (2026-09-16: the answer had been in hand for days). Hiding a credential is
entity access, not a constant property: the model has **no** "mark as password" setting on a constant. (On a licensed node the
Portal can **Mask** a constant's value: Environments, Details, Model Options, Constants.)

---

## The Mendix PAT — resolve it before you report it missing

The Personal Access Token is the one secret the *agent* needs rather than the app: the Deploy API
and Team Server push take it. No Mendix CLI equivalent for the old marketplace login: load server skill `mendix-project` for module import. It is not a
constant and it has no channel table — it has a resolution ladder, and the ladder starts one rung
lower than most sessions start it.

> **Rung 0 — look in the environment:
> `env | grep -iE '^(MX_PAT|PAT|MENDIX_PAT)='`. Never tell the user a token is unavailable
> without having run that.**

`MX_PAT` is first because it is the name this toolkit's own convention stores the token under —
`platform-link.md` §"Create the token" says to keep it in `~/Mendix/.env` as `MX_PAT=…`. A ladder
that only knew `PAT`/`MENDIX_PAT` would miss a token stored exactly the way the toolkit told the
user to store it, and then report it missing — which is the failure this whole rung exists to
prevent, one level up.

Only if rung 0 comes back empty, ask — one batch, per `interview-protocol.md`, then stop:

| Rung | Ask the user to | Then |
|---|---|---|
| 1 | export it into the session environment (`MX_PAT=…`, the name `platform-link.md` prescribes) | nothing further — scripts that read `$MX_PAT` now work |
| 2 | configure it in Studio Pro | Studio Pro keeps it for itself; platform scripts still need rung 1 or 3 |
| 3 | point at the file that already holds it | **wire it in** — see below |

**Rung 3 is only half done when they point.** A path named in chat is gone by the next session, so
the pointing is followed immediately by wiring: record the path in the project's gitignored env
file (`~/Mendix/.env` as `MX_PAT=`, or `.ts-sync.env` / `.docker/.env` — whatever that project
already sources), have the project's
platform wrapper source it, and say in the constants register which file holds it — the *path*,
never the value. A session that has to ask again has not finished this step.

**The failure this rung 0 exists to prevent (same project, 2026-09-17).** Mid-task, a session needed to
push a fix to Team Server, grepped `.docker/.env`, `.docker/.env.example` and `stack.env`, found
nothing, and told the user the token was gone and would have to be re-provided. It never ran
`env`, and it never tried `MX_PAT`. The token was in
the session environment the whole time; one `env | grep` would have returned it. The user's
correction was four words long. **Absence from the files you happened to grep is not absence.**

### Feeding it to git — `pat` is the username, the token is the password

Team Server (`https://git.api.mendix.com/<appId>.git`) authenticates with the **literal string
`pat` as the username** and the token as the password. An askpass helper that echoes `$PAT` for
every prompt sends the token as the *username* and fails with `Invalid username or password` —
which reads exactly like an expired token, and sends the next hour into re-issuing a perfectly
good one. The working helper answers the two prompts differently:

```bash
#!/usr/bin/env bash
case "$1" in
  *[Uu]sername*) echo "pat" ;;
  *[Pp]assword*) echo "$PAT" ;;
esac
```

Three rules hold wherever the token is used, and they are why a project keeps **one** wrapper
script (that project's `mx-platform.sh`) rather than an ad-hoc helper per session:

1. **Never in argv** — `ps` shows it to every process on the machine.
2. **Never in the remote URL** — git writes that verbatim into `.git/config` and every reflog entry.
3. **Never in a credential helper or any committed file** — that is the token on disk, permanently.

Do not print, echo or truncate the token to "check it" either: a permission classifier will refuse
it, and it should. Verify by *using* it; debug by reading the wrapper.

---

## Step 3 — Give every constant a default that tells the truth

Three defaults, three meanings. Pick on purpose:

| Default | Means | Use when |
|---|---|---|
| a real working value | "this is the value everywhere unless overridden" | non-secret config; **and** secrets on a demo whose only channel is the model (say it is burned) |
| `__SET_ME__` (or any obviously-wrong sentinel) | "every environment must override this" | a secret that must never ship — the app fails fast, naming *your* constant |
| `''` empty | "empty is a valid value here" | genuinely optional values, and nothing else |

**Never leave a required secret at `''`.** That is precisely how the free-node incident read as a
GenAI problem: an empty string is a legal value that downstream code accepts and then fails on,
several layers away, in someone else's error message. A sentinel fails at the first use, with
your constant's name in the message.

**An app-to-app password: `__SET_ME__`, or empty?** `__SET_ME__`, unless the code itself tests for empty before it uses
the value, keeps the account closed and logs the constant's name; then empty is fine and the app still starts
(`multi-app-example.md` does this). Test for the default you chose: a guard on `''` lets `__SET_ME__` through and makes an
account whose password everyone can read.

**A sentinel needs a guard wherever code acts on it** — e.g. create the API account at startup
only when the password constant is not `__SET_ME__`. **One integration secret, two stores:** an
app-to-app service password lives in both apps' machine-local stores; rotate both together.
**API account passwords must satisfy the Mendix password policy** — a policy failure inside the
after-startup account create aborts the boot (`M2EE: Starting Mendix Runtime failed.`;
`mendix-service-seam.md` P11).

For `Encryption.EncryptionKey` specifically: **exactly 32 characters**. 31 or 33 fails at
runtime inside the same misleading error family.

**Validate a secret's shape at ingest, never by whether a tool accepted it.** Node's base64 decoder
ignores a stray trailing `=` that Mendix's strict decoder rejects with a "copy the correct key from
the Portal" message (a 1345-character key, `1345 % 4 == 1`). Check length, `length % 4`, a strict
round trip, and stray whitespace or newline, and print the length and a verdict, never the value.

---

## Secret-bearing files and commands — never print them, never stage them

Six leak events in one five-app lab run reached agent transcripts, and a
rendered login page with the demo password reached git. Every one started with a reasonable
request: "check how the app was started", "see the constant", "list the run state". A transcript is
a place a secret cannot be taken back from, so the rule is about what an agent **prints**, not what
it stores.

| Never print or paste | Why it holds a secret | Read this instead |
|---|---|---|
| Any run record or boot configuration file the shell run writes | It holds the database password and every constant passed at start, in clear | One named field (port, pid), or print only a length or an equality result |
| The command line of the app run: `ps -o args=`, a start script | Flags such as `--constant Module.Name=<value>` carry the values | The `mendix app run` URL line; never `ps` |
| A view or dump of a secret constant | It prints the stored default, which is the secret on a demo | The register verdict and `[ -n "$VAR" ]`, not the value |
| `.env`, `.env.*` | The values themselves | `grep -c KEY .env`, or test presence with `[ -n "$VAR" ]` |
| Rendered files that interpolate a secret (a login page with the demo password filled in) | Tracked by accident, it puts the value in HEAD | Track only the `*.template.*` file; git-ignore the rendered one |

A real secret never travels through an MCP `apply` either (routing: values reach the model only through the
project secrets route, PROJECT.md). The script text lands in the transcript.

Three habits that make it hold:

1. **Read a secret by testing it, not showing it.** `[ "${#VAR}" -ge 12 ]`, `[ "$A" = "$B" ] && echo same`, an HTTP status from `curl -u "$USER:$PASS"` with output discarded. Never `echo`, never `set -x`.
2. **Put the ban in the lane rules** of any multi-agent build: one line naming these files. An agent that was not told will `cat` them to be helpful.
3. **Scan what git will store.** `bin/check-staged-secrets.sh` (staged blobs) and `--tree` (everything tracked at HEAD) compare your real `.env`, `.docker/.env` and `bootConfig` values against the blobs and print only the file and the key name. It skips values under 8 characters, well-known defaults such as `mendix`, a value equal to the same key in `.env.example`, and a `bootConfig.MicroflowConstants` value that is already in the committed model (`run --local` writes every constant's model default there; a credential in a model default is the register's job), so a weak demo password like `mendix` is NOT protected by it (the default sits in thousands of tracked files, and a check that fails every commit gets turned off). Init and sync install it as the pre-commit hook unless the project has its own; then add the line they print. `git commit -- <path>` re-adds an ignored tracked file at commit time, so a `.gitignore` entry is not a guard.

A value that reached a transcript or a remote is spent: **rotate it.** Deleting the commit or the
transcript does not un-leak it. The demo password on a free-node sandbox is the lowest stakes; a
shared database or API credential is not.

---

**A view of a constant prints the stored default verbatim, with no masking.** Never read one on a project whose constants may hold a credential: the value lands in the transcript. Keep secret constants empty or at a sentinel in the model and let the person who owns the secret set the value in the Default configuration or the Portal.

## Step 4 — Write the decision down where the next session will read it

One file per project: `docs/constants-register.md`. It carries two things.

1. **A channel table** — which of the five channels this project actually uses, for what, with
   the local paths and env var names spelled out. Write what this project does; do not copy
   another project's table, which goes stale the day it scaffolds differently.
2. **One waiver line per accepted finding**, in exactly this form, anywhere in the file:

   ```
   Waived constant <Module.Name>: <reason>
   ```

   A line in the register gives the constant the verdict `WAIVED`, with the reason attached. A waiver is a
   decision on the record, not a mute button — if you cannot write the reason, you have not
   made the decision.

Record it on the constant's documentation too (load server skill `mendix-project` for the form), so a
developer sees it in Studio Pro without leaving the model.

---

## Step 5 — Read the verdicts, all six

`bin/mendix-constants.sh list` assigns them. It never prints a value, only the verdict, the type and the flags, and it
reads the model without stopping the server. Exit 2 is BLIND: the model was not read, so nothing is known.

| Verdict | What it means | What to do |
|---|---|---|
| `CLIENT-SECRET` | a secret-named constant marked *exposed to client*: the value is served to every browser session | **fix; never waive.** No environment setting can hide it |
| `EMPTY` | no model default | fine on a licensed node whose Portal sets it; on a free node, in a Docker run, or in a fresh clone it is blank at runtime. Give it a value or a sentinel |
| `MODEL-SECRET` | a secret-named constant that does carry a model default | deliberate on a demo (the value is in git, Team Server and every clone — say "burned"); never right for anything holding real data |
| `LOCAL-URL` | the default points at `localhost` or `127.0.0.1` | right on one machine, dead everywhere else: every deployed environment needs its own value, and a free node cannot have one |
| `WAIVED` | a finding with a register line | nothing — but re-read the reason at each stage gate |
| `SENTINEL` | the default is a `__NAME__` placeholder (`__SET_ME__`, Step 3) — not a finding, and no value of that shape is a secret | make sure every environment you run in overrides it; the app fails fast where one does not |

**Completion criterion, with the denominator:** the register states the total (`N constants`) and
ends at **0 unwaived findings**. `WAIVED` is legal; silence is not — an audit nobody ran is not
a clean audit, and `EMPTY` is never green-by-absence.

The list also says whether a configuration of the model carries a value: `yes, in git` (shared: every clone has it) or `this machine only`
(private: nobody else has it).

**The secret test is a name heuristic, and it is a floor.** It is the CLI's own `credential-name?`: `WidgetApiKey` and
`PartnerToken` match, `FeedbackModule.LocalStorageKey` (a browser bucket name) does not, and it will miss a secret named `Foo`.
A value with `user:password@` or `password=` (`token=`, `key=`) in it counts as a secret under any name. It is a guess on the safe
side: an address like `http://host:8080/@name` is flagged too, and a waiver line settles that. The register, not the regex, is what makes
a classification real.

---

## When to run it

| Moment | Why |
|---|---|
| When adding any constant | the channel decision belongs at creation time, not at deploy time |
| After importing or updating any marketplace module | modules ship their own constants, usually as `default ''` — that is where the free-node defect came from |
| **Before any first deploy to a new environment**, and always before a free-node deploy | the one moment the free-node rule bites |
| At the build gate / module review | cheap, mechanical, and the register line is the artifact |

## Editing a marketplace module's constant

Setting a default on a constant owned by a marketplace module (as that project did to
`Encryption.EncryptionKey`, content 1011) is a **local modification**. A module update will discard it,
which is the prompt to re-decide the trade rather than carry it forward silently. No Mendix CLI
equivalent for a marketplace diff: note the modification in the register and re-check the constant after every module update.
