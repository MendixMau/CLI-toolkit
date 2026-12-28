# Putting an app on a sandbox, and proving that it works there

**Applies to:** any Mendix CLI project with a target other than this machine: a Free App, a licensed cloud node, a container.
**Purpose:** find out what the target lacks, set what it needs, deploy, and test against that URL before anyone else opens it.
How to link the project to the platform and start a deployment is `platform-link.md`; the hand-over page is `handoff-to-studio-pro.md`.

> **A deployment is untested until a test has run against that URL.** "It runs great locally" is a condition for deploying
> and says nothing about the deployment.

**What went wrong (2026-09-16).** The first test run against a sandbox said "Approver 0/6 menu items" for three roles. All
six were there: the script slept 2.5 seconds, tuned to a warm local runtime. A guard refused to run because of a stale local
port, and journeys that read the local database called a healthy app broken. No fault was in the app; all were assumptions
about localhost.

Status: the steps come from field runs on an earlier toolkit and from the Mendix documentation (read 2026-12-28).
`bin/mendix-constants.sh list` was run on five models. **Not run on the Mendix CLI route: a deployment itself, and the journeys
against a remote URL.**

## 1. Write down what the target does not have

Per target, from its documentation, before the build. For a **Free App**
([limits](https://docs.mendix.com/developerportal/deploy/mendix-cloud-deploy/)):

| Not there | So |
|---|---|
| Constants per environment | the value in the model is the only one: step 2 |
| Runtime settings, log levels, metrics, manual start and stop | nothing that needs one of these can be shown there |
| Scheduled events | they do not run: say so on the hand-over page, or give an admin page a button that calls the same flow |
| Deployment by pipeline or package upload | a person publishes from Studio Pro. The Build API page says otherwise: `platform-link.md` §4 |
| A second environment, access restriction | tests and visitors share one public app |
| Always on | it sleeps after about an hour without use; the first request then takes long. Asleep for 3 months: it can be archived, with its data |
| Room | 0.5 GB database, 1 GB files, 1 GB memory |
| Backups on demand | daily ones, kept two weeks; you [cannot upload one made elsewhere](https://docs.mendix.com/developerportal/operate/restore-backup/), so demo data comes from a seed flow |

A licensed node has all of these. Any target: no database access for your tests, no debugger, no MCP server.

**Done when** each external thing the app or its tests touch (database, mock, mail catcher, file path) has a line: there, not
there, or replaced by what.

## 2. Constants: who sets each one, where

```bash
bin/mendix-constants.sh list        # one row per constant, a verdict, never a value; also the demo users
```

Fill the last column of every row that ends in `?`. What each verdict asks:

| Verdict | Free App | Licensed node |
|---|---|---|
| `EMPTY` | blank there for good: give it a default, or say which feature is off | set it before the first start |
| `LOCAL-URL` | the default points at your own machine: change it, or the integration is off | set the real address |
| `SENTINEL` | the placeholder is what the app gets: same as `EMPTY` | set it |
| `MODEL-SECRET` | works, and everyone with the model has it: a throwaway value only, waived with the reason | empty the default, set it masked |
| `CLIENT-SECRET` | fix it: every browser receives the value | the same |

- **Licensed node:** Environments, Details, **Model Options**, Constants, Edit; set **Mask** for a credential; restart to apply.
  [A constant that is new to the environment takes the value from the model's configuration; a later change in the model is not
  copied](https://docs.mendix.com/developerportal/deploy/environments-details/). So after each deploy compare the list with the page.
- **A container you run:** `CONSTANTS_<MODULE>_<NAME>=value` lines for the package (`MXTK_PKG_ENV`, `mendixcli-build-loop.md` Stage 7).
- "Local configuration sets it: yes" means the app here does not run on the default. What you tested is not what gets deployed.
- An address in a settings entity is not a constant and not in the list. `git grep -n "localhost" scripts/` finds the seed that
  writes it; on the target somebody has to change it on the settings page (found while proving this page on a trial app).

**Done when** no row ends in `?`. The rules behind the channels: `learned-constants-and-secrets.md`.

## 3. Accounts and passwords on a public address

- A Free App **does** create the model's demo users at its first start
  ([docs](https://docs.mendix.com/refguide/demo-users/)). After that they are ordinary accounts: turning the feature off, or
  removing them from the model, leaves them able to sign in. Remove or re-password them in the app itself.
- Check seeded accounts too: the list cannot see them. Read the seed flow and the switch that guards it (`mendixcli-app-rules.md` rule 8).
- Open the address without signing in: the sign-in page, never a home page with data.
- A token that only a script on somebody's machine can make cannot be made again after the hand-over. Commit that script, without
  its secrets, or name who issues the token.
- A secret that was ever committed is spent. Change it before the URL or the source leaves the team.

## 4. Deploy, then prove which build is running

1. `bin/demo-login-tiles.sh --remove`, if the sign-in page has demo buttons (`live-demo-autopilot.md` §2). The next command refuses while they are there: their file
   holds the password, and on a server anybody can open it. *A push to Team Server and a publish from Studio Pro do not run that command, so do this first.*
   Commit; `bin/mendix-gate.sh check` 0 errors; `bin/mendix-gate.sh build release`.
2. Push to Team Server and read the ref back (`teamserver-alignment.md`). Deploy from this project, never from a second copy.
3. Start the deployment (`platform-link.md` §4). A person does this on a Free App.
4. **Check that the running app is the new build.** A deployment that "succeeded" was one commit behind in the field. Before the
   push choose a text or style rule that is new in this build and one that it removed. On the URL the first must be there and
   the second gone.

## 5. Test against the URL

```bash
BASE=https://<the app's address> node bin/journeys-run.js --smoke --no-restore --why "first run against the sandbox"
```

`DEMO_PW` comes from the environment. Never point a run at an environment with real data: journeys write.

- **Wait for the page, never for a time.** `load` fires long before a Mendix page shows. Poll until widgets are there
  (`document.querySelectorAll('[class*="mx-name-"]').length > 5` and more than 200 characters of text; an error page has text
  too), and log how long it took. If a wait has to stay fixed, scale all of them in one place, three times for a remote address.
- **Wake the app first** with one request, so that the start of a sleeping app is not measured as a fault.
- **A guard that refuses a remote address:** look at what it protects. "Port 8080 may be another project" cannot be true of a named
  host, so teach the guard that case. Do not set its override flag for good: then it is off where it is needed.
- **A check that cannot run there is SKIPPED, never PASS and never FAIL.** A journey that reads the local database, restarts the
  runtime or needs a mock on localhost proves nothing remotely. Say the numbers: `4 passed, 0 failed, 8 skipped, of 12:
  8 of 12 say nothing about this deployment`. "4 passed" alone is a false report.

## 6. Each integration: proven by what it does

One row per setting the app depends on. A value that is present proves nothing, and an error card is also an answer.

| Setting | Set where on the target | Proven there by |
|---|---|---|
| partner API address and password | Model Options, masked | a call that returns a known record, read on the page |
| mail server and sender | constant | one mail sent and received; the recipient override is empty in production |
| AI model or agent binding | a row in the app's own database, not in the model | a question whose answer only the source can give |
| encryption key, exactly 32 characters | constant | a saved credential still works after a restart |

- Make one **real** outbound call before a demo, not the evening after. A proxy shows only then.
- **Behind a proxy:** the runtime reads `http.proxyHost` and `http.proxyPort` for HTTP **and** HTTPS calls, as custom runtime settings
  or JVM properties. `https.proxyHost` is [only for the licence server](https://docs.mendix.com/refguide/custom-settings/), so a
  JVM started with that alone sends REST calls around the proxy. Seen before as "it works in curl, not in the app".

**Done when** every row has its proof from the target, or says NOT RUN with the reason.

## 7. Before you send the address

Write the result into `docs/handover.md` (`handoff-to-studio-pro.md`): the address, the build, what works, what is known to be
broken in the words of the person who will meet it, and what was not tested there. A tester who meets a fault that you knew of
and did not mention reports the product as broken.
