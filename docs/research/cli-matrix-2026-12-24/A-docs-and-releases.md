# A. Vendor Mendix CLI: official docs, releases, licence

Research date: **2026-12-24**. Every source below was seen on that date unless a line says otherwise. Scope: the vendor
CLI (`mendix`), not the open-source `mxcli`.

## Short answers

- **Newest version: 0.9.0-beta** (built 2026-12-16). It is what the beta channel serves, and it is the toolkit's pin. Nothing newer was found.
- **Public.** Docs, install script and archives all opened without a login. The status is Public Beta, with no invite.
- **Link for a colleague:** <https://docs.mendix.com/refguide/mendix-cli/install/>.
- **Licence:** the Studio Pro agreement (Siemens Universal Customer Agreement plus Mendix terms). It is not open source, and it is as-is while in beta.
- **No changelog exists** in any place we could read. The version history in section 2 is our own comparison of the archives.

## How to read the evidence

| Tag | Meaning |
|---|---|
| **[D]** | Official docs page, or the README in the vendor's GitHub repository |
| **[S]** | Text the vendor ships in 0.9.0-beta: `mendix help`, `mendix skills show`, the README and LICENSE in the archive |
| **[P]** | Our own probe on 2026-12-24, Linux x64 |
| **[W]** | Search-result summary of a press page we could not open. Weak evidence |

A Yes with [D] or [S] is a **vendor claim**. We did not build or run each capability for this document.

## 1. Where Mendix publishes it

| What | URL | Page date | Access |
|---|---|---|---|
| Overview, supported versions, limitations | <https://docs.mendix.com/refguide/mendix-cli/> | 2026-12-22 | public |
| Get started | <https://docs.mendix.com/refguide/mendix-cli/get-started/> | 2026-12-18 | public |
| Install | <https://docs.mendix.com/refguide/mendix-cli/install/> | 2026-12-18 | public |
| Command reference | <https://docs.mendix.com/refguide/mendix-cli/command-reference/> | 2026-12-18 | public |
| External AI agents (MCP) | <https://docs.mendix.com/refguide/mendix-cli/ai-agents/> | 2026-12-18 | public |
| CI/CD | <https://docs.mendix.com/refguide/mendix-cli/ci-cd/> | 2026-12-18 | public |
| Vendor repository: README, agent install guide, issue templates. No source code, no tags | <https://github.com/mendix/mendix-cli> | last commit 2026-12-18 | public |
| Issue tracker | <https://github.com/mendix/mendix-cli/issues> | issues up to #30 seen in search | public; seen only through search results |
| Studio Pro 11.18 release notes (the installer can install the CLI) | <https://docs.mendix.com/releasenotes/studio-pro/11.18/> | 2026-12-23 (release 2026-12-18) | public |
| Announcement | <https://www.mendix.com/blog/mendix-release-11-18/> | 2026-12-18 | public |
| What Public Beta means | <https://docs.mendix.com/releasenotes/release-status/> | 2026-09-15 | public |

**Install scripts:** `https://artifacts.rnd.mendix.com/mendix-cli/channels/install.sh` and `install.ps1`. Both returned 200 without
a token [P]. The Studio Pro 11.18 installer (macOS, Windows) also installs the CLI, with the option on by default [D: install, 11.18 notes].

**403 has two causes.** The host returns 403 for a version that does not exist and also blocks some countries. If
`https://artifacts.rnd.mendix.com/mendix-cli/channels/beta.json` opens, the version is wrong; if not, the country is blocked [D: install].

**Support.** Public beta is open to all customers, not for production apps, without production support or SLA, and may
bring breaking changes [D: release status]. General availability is planned for Q1 2027 according to press only [W:
<https://www.cio.com/article/4260812/siemens-mendix-goes-headless.html>]; no Mendix docs page we read gives a date.

## 2. Versions

**No official release notes were found**: not in the docs, not in the repository, not in the archives. The metamodel notes
for 11.18 (<https://docs.mendix.com/releasenotes/sdk/metamodel-11.18/>) cover the model, not the CLI.

Method [P]: we requested `https://artifacts.rnd.mendix.com/mendix-cli/<v>/mendix-cli-<v>-linux-x64.zip` for each version, then
compared `--version`, `help` and `skills list` of the archives that exist. Behaviour changes that help does not show are not in this table.

| Version | Upload (UTC) | Engines | What changed that matters |
|---|---|---|---|
| 0.0.4-beta | 2026-12-03 | 11.12, 11.16, 11.17 | Oldest archive on the host. Runs the latest engine by default |
| 0.0.5-beta | 2026-12-04 | same | Opens an app in its **nearest engine**, so it can keep its version. Adds `apply-mpr-format-v1/-v2` and `metamodels` |
| 0.0.6-beta | 2026-12-07 | same | No visible change in help |
| 0.0.7-beta | 2026-12-08 | same | Command list unchanged; help documents shared exit codes |
| 0.0.11-beta | 2026-12-15 | adds **11.18** | Commands move into groups (`app`, `script`, `mcp`, `skills`, `legacy`). Adds `app test`, `features`, `skills list/search`. `MENDIX_METAMODEL` becomes `MENDIX_ENGINE` |
| **0.9.0-beta** | 2026-12-16 | 11.12.9, 11.16.1, 11.17.1, 11.18.0 | Adds `update` and `agents export-skill`. Removes `engines` and `--engine`; `--target-version` on `app convert` and `app create` replaces them. Adds skills `mendix-choosing-documents` and `mendix-conventions` |

0.0.1–0.0.3, 0.0.8–0.0.10, 0.0.12, 0.1.0, 0.8.0, 0.9.1, 0.9.2, 0.10.0 and 1.0.0 (each `-beta`) returned 403, as did 0.9.0, 0.9.1
and 1.0.0 without the suffix. `mendix update --check` on 0.9.0-beta says "up to date (latest on beta is 0.9.0-beta)" [P].
Only the `beta` channel answered; `stable`, `latest`, `preview` and nine other guesses returned 403.

## 3. Licence and terms

**This is a reading of the text, not legal advice.** Source: `LICENSE` in the 0.9.0-beta archive [S], identical in 0.0.4, 0.0.7 and 0.0.11 [P].

- **Same agreement as Studio Pro**; the file says it is the text the Studio Pro 11.16.0 installer shows.
- **Use is for the customer's internal business purposes.** Section 3.3 forbids redistribution, reverse engineering, use for a
  third party's benefit without written consent, and use to develop a competing product.
- **No-charge offerings are as-is** (3.6). Ones an order labels beta are for internal test and evaluation only.
- **Benchmarks (12.1).** "Any information Customer derives from benchmarking any Offering" is listed as Siemens Confidential
  Information. This public repository publishes gate timings (`docs/HAM-VS-MXCLI.md`, `README.md`, `ham/CLI-0.9-DIFF.md`).
  **Open question for a person with authority over the agreement:** is that publication allowed?
- **No click-through.** The install script can print a licence URL, but the channel file holds none today [P]. The vendor's own
  agent guide says the script prints one, so do not expect it.

**Runtime started by the CLI, unlicensed** [D: <https://docs.mendix.com/developerportal/deploy/licensing-apps-outside-mxcloud/>, page date 2026-12-11]:

| Limit | Value |
|---|---|
| Concurrent users | 6 |
| Uptime | the runtime stops after 2 to 4 hours, at random, whatever the activity |
| Named users | no limit |

The page covers unlicensed apps outside Mendix Cloud and does not name `app run`. The shipped run skill confirms the session cap for local runs (further
sign-ins fail with HTTP 560) but not the time limit [S: `mendix-app-run`].

## 4. Capabilities: what the vendor claims

Docs pages are short on model detail. Most Yes answers come from the skills shipped in the CLI, so they hold for 0.9.0-beta only.

| Capability | Claim | Detail and source |
|---|---|---|
| Read model | **Yes** | [D: overview] |
| Write pages | **Yes** | [D: overview]; layouts, snippets, building blocks [S: `mendix-pages`] |
| Write microflows, nanoflows, rules | **Yes** | [D: overview] for microflows; [S: `mendix-microflows`] for the rest |
| Write domain model | **Yes** | [D: overview]; [S: `mendix-domain-model`] |
| Write security | **Yes** | access rules, module and user roles, demo users [S: `mendix-security`]. Not detailed in the docs |
| Write navigation | **Yes** | menus, home pages, profiles [S: `mendix-pages`, navigation] |
| Workflows | **Yes** | user tasks, decisions, parallel paths, timers [S: `mendix-workflows`]. Ad hoc sub-processes depend on a Studio Pro beta switch |
| Consumed REST | **Yes, partly** | builds the service; **cannot** generate operations from an OpenAPI contract [S: `mendix-integrations`] |
| Published REST | **Yes, partly** | extra mappings and header parameters are left to Studio Pro [S: `mendix-integrations`, published-rest] |
| Consumed OData | **Yes, partly** | needs the `$metadata` text; it cannot fetch it [S: `mendix-integrations`, odata] |
| Published OData | **Yes** | `create-published-odata-service!` [S] |
| Scheduled events | **Yes** | enabled events run locally; deployed ones are switched in the portal [S: `mendix-resources`, `mendix-app-run`] |
| Java actions | **Declaration only** | the CLI writes the model half; the `.java` file is written separately and no model check reads it [S: `mendix-java-actions`] |
| JavaScript actions | **Declaration only** | same, with `(platform web)` or `(platform native)` [S: `mendix-java-actions`] |
| Pluggable widgets | **Yes** for installed ones | adds, configures and updates them from `widgets/` [S: `mendix-pages`, widgets]. Authoring a widget: not documented |
| Marketplace search and download | **No** | [D: overview, limitations] |
| Marketplace install and update from an `.mpk` | **Yes** | `legacy module-import` [D: command reference]; update merges need the original package |
| Constants | **Yes** | [S: `mendix-resources`] |
| Module and user roles | **Yes** | [S: `mendix-security`] |
| Navigation profiles, web | **Yes** | responsive, tablet, phone [S: navigation] |
| Navigation profiles, offline | **Yes** | offline must be tested on a built package; local runs disable the service worker cache [S: navigation] |
| Navigation profile, native | **Partly** | shown incompletely, changed only through generic `transform!` [S: navigation] |
| Native mobile build or run | **Not documented** | only fragments: native JavaScript actions, `legacy collect-native-deps` |
| Consistency check | **Yes, incomplete** | "A clean result does not prove your app is valid" [D: overview]. SARIF, JSON and one-line output |
| Build | **Yes** | needs MxBuild and a JDK [D: install] |
| Unit tests | **Yes, 11.18+** | native testflows through `app test` [D: command reference] |
| Run locally | **Yes** | uses the database of the chosen run configuration [D: install] |
| Data reset | **Yes** | `app run --fresh-data`; save, restore and remove snapshots through MCP [S: help, `mendix-app-run`]. Not in the docs pages |
| Version upgrade | **Yes** | `app convert`, with backup and `--dry-run` [D: CI/CD] |
| Merge | **Yes, with limits** | `legacy merge` for three `.mpr` files [D]. Conflicts must be cleared in Studio Pro [S: `mendix-app`, git-merge]. `git-merge` is not supported [D] |
| Several writers | **One process, several agents** | several sessions on one server [S: README], each on its own branch. A second process gets exit 7 [D]. Do not edit in Studio Pro at the same time [D: get started] |
| Undo | **Yes, before the server stops** | `(undo!)`, `(undo! n)`, `redo!` in memory [S: `mendix-app`]. Not in the docs pages |
| Studio Pro opens the result | **Yes** | Studio Pro of the saved version or above [D: overview]. The vendor asks you to review there |
| Studio Pro extensions | **No** | [D: overview, limitations] |

### App versions it opens

| App version | Open | Save |
|---|---|---|
| Below 9.0 | No | No |
| 9.x, 10.x, 11.0–11.11 | Yes, converted and read-only | first save upgrades to **11.12.9** |
| 11.12 | Yes | keeps the version |
| 11.13–11.15 | Yes, converted and read-only | first save upgrades to **11.16.1** |
| 11.16, 11.17, 11.18 | Yes | keeps the version |
| Above 11.18 | Read-only with `--force-newer` | No |

The rule is from the overview page [D]; the rows apply it to the engine list `mendix --version` prints [P]. **So convert on save
is real:** a 10.x app cannot be saved as 10.x.

### Operating systems

- macOS, Linux and Windows [D: CI/CD], each for x64 and arm64, plus musl Linux, going by the archives in the channel file [P].
- Linux needs OpenSSL 3 [D: install]; the glibc archive needs glibc 2.34 or newer [S: README].
- **There is no MxBuild download for macOS**: install Studio Pro there to build or run [D: install].

## 5. What our repository has wrong or stale

Checked against `main` at `7c64259`. Nothing here was changed; these are proposals.

**Wrong for 0.9.0-beta**

| Where | Says | Should say |
|---|---|---|
| `skills/mendixcli-gotchas.md:69`, `project-bin/mendix-serve.sh:4`, `skills/iterative-build-loop.md:84` | The MCP server serves ONE client; a second gets 409 | Several sessions work. Three clients initialised one after the other, none closing, all got 200 and their own session [P]. The vendor README says the same. Concurrent writes were not tested |
| `skills/mendixcli-gotchas.md:17-18` | Never use `~/.local/share/mendix-cli` | That is the official install folder, and the one `ham/INSTALL-CLI.md` uses |
| `skills/mendixcli-gotchas.md:270`, `README.md:383`, `docs/HAM-VS-MXCLI.md:147` | `app run` is HSQLDB only | The docs say it uses the database of the run configuration, and it takes `--configuration`. Seen as HSQLDB-only on 11.16.1; re-test on 0.9 with a PostgreSQL configuration before rewriting |
| `docs/HAM-VS-MXCLI.md:144` | No unit tests | `app test` exists for 11.18+ |

**Stale**

| Where | Fix |
|---|---|
| `docs/HAM-VS-MXCLI.md:7, 130, 153, 179` | Names 0.0.11-beta as the pin, `engines` and `--engine` as current, and 11.18 as having no MxBuild download. All three are outdated |
| `ham/VENDOR-ISSUES.md:25, 36` and `docs/HAM-VS-MXCLI.md:151` | V-2 and V-13 look **resolved**: 0.9.0-beta has `(claims)` and `(remove-app-data! ...)`. Both names are present [P]; behaviour not run |
| `ham/VENDOR-ISSUES.md:39` | V-16 is now documented behaviour: the shipped git-merge skill says `app check` can pass after exit 2 |
| `ham/VENDOR-ISSUES.md` (whole file) | Says nothing about the public issue tracker. Re-run the open items on 0.9.0-beta, then a person decides which to file |
| `ham/INSTALL-CLI.md:28` | Add `mendix update` and `mendix update --check`. For a pinned project use `mendix update --version` |
| `ham/INSTALL-CLI.md:37` | Gemini is not on the supported-agent list; Cursor, Google Antigravity, Mistral Vibe, OpenCode and Pi are |
| `ham/INSTALL-CLI.md:92`, `skills/mendixcli-gotchas.md:53` | "11.16+ needs Java 25" is too strict: the docs say 21 or 25, following the app's setting. A blank 11.18 app is set to 25 [P] |

**Worth adding**

- **Keep an app out of the system temp folder.** The shipped README says MxBuild treats an app there as temporary and
  **removes it after a build**. This may explain the deleted project folder in B-8 (`skills/mendixcli-gotchas.md`, Building); not proven.
- The vendor's own limitations list, and the 2 to 4 hour runtime stop, which our notes on the trial licence do not mention.

**Confirmed correct:** the 0.9.0-beta pin, install URLs, folder, `--version` flag, `--target-version`, removal of `--engine`, and no Marketplace download.

## 6. Not verified

- Press pages (eWeek, Techzine, CIO, C# Corner, Siemens blog) were blocked by this environment's network policy; only search summaries were read.
- The GitHub issues list was not read directly. Search showed nine issues, among them #2: `app check` reports CE0456 and CE6209 that Studio Pro 11.18.0 does not (<https://github.com/mendix/mendix-cli/issues/2>).
- No page in this document needed a login. The Mendix Support portal and community Slack were not opened.
- Capability claims were read, not exercised. macOS and Windows were not tried.
