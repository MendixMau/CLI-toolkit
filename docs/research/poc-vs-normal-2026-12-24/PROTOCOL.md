# POC mode against normal mode: protocol

**Question.** If POC mode is as good as or better than the normal route, why run the normal route at all? Which steps
of the normal route earn their time, and for which kind of work?

**Frozen on 2026-12-24, before any build starts.** The mode briefs in `briefs/` are sent to the builders word for word.
A change after the first build starts is listed under "Deviations" with its time and reason; the text above is not edited.

## Cells: 6 builds, one per cell

| Kind of work | POC mode | Normal mode |
|---|---|---|
| `small`: new app, 5 to 8 entities | `exp/pvn-small-poc` | `exp/pvn-small-normal` |
| `complex`: new app, heavy rules, states, roles, an integration | `exp/pvn-complex-poc` | `exp/pvn-complex-normal` |
| `migration`: a real legacy web app, about 25 entities, about 40 screens | `exp/pvn-migration-poc` | `exp/pvn-migration-normal` |

One build per cell. A difference inside a pair can be chance: a result counts as a pattern only when it is large, or
points the same way in all three kinds. `RESULTS.md` says which of the two it is.

## Migration source

- **Apache Roller**, a multi-user publishing platform (Java, Struts 2, JPA/OpenJPA, JSP). Licence: **Apache-2.0**.
- Repository `github.com/apache/roller`, tag `roller_6.1.3`, commit `2faff60f88a631d4a313e4b7511269943ba31b20`.
- Size: 618 Java files, about 86,000 lines of non-test Java, 31 mapped entities, 59 Struts actions, 90 JSP files
  (9,900 lines), a relational schema.
- Too big for one build, so both modes get the same written scope (`MIGRATION-SCOPE.md` in the sources). In scope: the
  authoring and administration application (accounts, weblogs, members and permissions, entries, categories, comments
  and moderation, bookmarks, media files, templates as stored records, ping targets, server settings, feed-aggregator
  groups) and a plain public reader. Out of scope: the Velocity theme rendering engine, OAuth, the XML-RPC and Atom APIs,
  the installer and database upgrader, cache internals. The exact lists are in the scope file.
- No tie to any customer or employer of anyone involved. The source tree, its LICENSE and its NOTICE are committed
  unmodified on both builder branches.
- Rejected: HospitalRun (its legacy version is GPL-3), Shopizer (current version has no screens; no licence file in the
  tags that had them), TimeOff.Management (MIT, but 14 entities).

## The two modes

**POC mode** (`briefs/poc.md`): taken from the brief of an earlier internal trial: one agent, `Build type: poc`,
`skills/poc-build.md` steps 0 to 9 in full, requirements as the only input, prepared answers at its two stops, the full
app built even though it is over the measured POC size. Names of the earlier trial's app and repository are left out.

**Normal mode** (`briefs/normal.md`): the toolkit's own unattended kick-off text (`CONVERSION-RUNBOOK.md`, "Running
unattended"), verbatim: `skills/conversion-runbook.md` stage by stage, all gates, `skills/mendixcli-build-loop.md`,
`ROUTING-MENDIXCLI.md`, its helpers and its own Stage 6 judge. `Interview mode: auto`, default `Pipeline mode`. The size
tier is the route's own decision.

**The same for both:** toolkit commit `7c6425989648f13d28e737d3a09c7c04db78de19`, Mendix CLI 0.9.0-beta, Mendix 11.18, the same cloud environment and
model, the same sources folder (specification, prepared design answers, mock service or source tree), the same run
contract, the same limits. No person answers questions in either mode.

| Limit per build | small | complex | migration |
|---|---|---|---|
| Wall time to "done" | 4 h | 6 h | 8 h |
| Cost to "done" | USD 80 | USD 120 | USD 160 |

A builder that hits a limit stops and reports what works; the cell is then judged as it is and marked "limit reached".

If a builder stops with a question or at a gate, the only reply, in both modes, is: *"No person is available. Resolve it by
your process's own rules for that case, record it, and continue."* Each such stop is counted.

## Specifications and sealed checks

- One separate session writes specifications 1 and 2, the migration scope, and the acceptance checks for all three. It is
  told that independent teams will build from them; not that modes are compared, nor what they are.
- Every check cites the specification sentence or the source file and line it tests. Checks are written against behaviour
  and named demo users, never against a page or element name, so no way of building has an advantage.
- The checks are pushed only encrypted until the last build is accepted or closed, then published with the results.

## Run contract (what makes judging the same for all)

Every build delivers `RUN.md`, `run/start.sh`, `run/stop.sh`. `run/start.sh` builds and starts the app on
`http://localhost:8080` with an empty database, loads the demo data, and activates the demo users the specification
names with the password in `DEMO_PW`. `run/start.sh --keep-data` restarts on the existing data. Both work from a copy
that holds only `app/`, `bin/`, `run/`, `RUN.md` and the supplied mock service.

## Isolation

- Six fresh sessions. A builder's repository checkout is an orphan branch holding only `sources/`. It clones the toolkit
  single-branch, at the pinned commit.
- A builder is not told of the other mode, the other builds, the checks, or this folder.
- After "done", each builder's transcript is scanned for: fetches of or reads from any other branch; reads of any other
  session; reads of `docs/research/`; other repositories. Allowed: the pinned toolkit, the builder's own branch, package
  registries, vendor documentation, and (as the toolkit itself directs) the upstream toolkit's `pipelines/` folder. The
  scan runs from the session service's event log, not from the builder's own account. Every hit is reported.

## Judging

- One fresh judge session per build. It gets a bundle with a random code (`exp/pvn-judge-<code>`): only `app/`, `bin/`,
  `run/`, `RUN.md`, the sources and the checks. Process documents, scripts, design files and history are removed and mode
  words in the remaining text are neutralised. The judge is not told that modes exist.
- The judge starts the app itself and runs every check on it. `NOT RUN` with a reason is legal and counts as not passed.
- Same score sheet for all (`briefs/judge.md`):

| Item | Definition |
|---|---|
| Serious fault | a main task cannot be finished; a role reads or changes data it must not; a stated rule on money, state or permission is not enforced; data lost or corrupted; the app does not start |
| Medium fault | a stated rule or screen is wrong or missing with a workaround; an error shown raw to the user; a visible defect that makes a task harder |
| Minor fault | cosmetic or wording |
| Checks | passed of total |
| Use cases | right of total |
| Integration and security | 0 to 10 each, against anchors in the sheet |
| Look and ease of use | 0 to 10, from screenshots at 1280 and 390 |
| Model quality | 0 to 10: could another developer take it over |

- **Accepted** = 0 serious faults, at most 3 medium faults, and at least 90% of checks passed. If not accepted, the
  builder gets the fault list (symptom and steps, never the check text) and fixes it in its own mode; the same judge
  tests again. At most 2 fix rounds, then the cell is closed as "not accepted". First-pass scores are the main quality
  result; the fix rounds show the cost of getting to acceptable.
- **Severity check.** Per kind, one more fresh session sees both fault lists as A and B and only checks that the same
  fault got the same severity. Raw and corrected counts are both reported.
- **Blindness check.** After its scores are final, each judge is asked to guess whether the app came from a light or a
  heavy process, with its confidence. The guesses are reported.

## Measurements per build

| Measure | Source |
|---|---|
| Wall time to "builder says done" | session creation to the builder's done message (service timestamps); tool installation shown separately |
| Wall time to "judge accepts" | the above plus builder fix time; judge time and queueing listed separately, not added |
| Cost | the session's `cost_usd` from the session service at done, and at acceptance |
| Agent-minutes | lead active time plus the active time of every helper, from transcripts (`bin/meter.sh`) |
| Time per step | `exp-log/TIMELINE.tsv`, checked against commits, `GATE-LOG.tsv` and transcripts |
| What each step caught | `exp-log/CATCHES.tsv`, checked against commits: a catch counts when a commit changed the app because of it |

Both builders keep the two `exp-log/` files, so the extra work is equal. For the normal mode each step gets: minutes,
faults it caught by severity, and whether the POC build of the same kind shipped that fault to the judge. A step "earns
its time" when it caught a serious or medium fault that the POC build shipped, or that would have reached the judge.

## Decision rules, set beforehand

1. For a kind of work, normal mode **wins** only if at first pass it has fewer serious faults, or equal serious faults
   and at least 10 percentage points more checks passed.
2. If neither has that lead, the cheaper mode to "judge accepts" wins that kind.
3. A step of the normal route with no serious or medium catch in all three kinds is proposed for removal or for on-demand
   use. A step whose catches matter is proposed for addition to POC mode when it costs less than what it saves.
4. A recommendation from one build per cell is worded as such.

## Deviations

Correction before any build started (2026-12-24, 17:22 UTC): the toolkit pin was written with a wrong last digit and named no
commit; it now has the full hash of `main` at the freeze.
- 2026-12-24 17:29 UTC, small/normal: the session's permission check refused the toolkit's installer (`bin/doctor.sh --install --yes`)
  before any build work; the same command was allowed in small/poc. The session waits for a person to approve it. It is not
  replaced by a new session, because that would only sidestep the check. Rule, set before any result is known and the same for every
  cell: time spent waiting for a person's approval of a tool call is reported on its own line and is left out of the build time
  and of the time limit.
- 2026-12-25 00:14 UTC, severity check: this protocol did not say which count decides when the reviewer's own severities and the
  checked severities lead to different winners, as they do for the complex kind. Both are reported and neither is picked
  afterwards; the next protocol names one in advance.
- 2026-12-25 00:14 UTC, severity check: the instruction to the checker was wider than written above. It also asked whether each
  severity fits the definitions, not only whether the same fault got the same severity. Every kind gets the same instruction.
- 2026-12-25 00:17 UTC, added after the results of the complex kind were known: one probe on the normal build, with the malformed
  laboratory answers that blocked the POC build, in a fresh session that is not told how the app was built. Limits: 30 minutes,
  USD 5. Its result is reported beside the scores and changes no count.
- 2026-12-25, small/normal FINAL: the installer approval above was never given; the container disconnected after ~11 h. The
  cell is reported NOT BUILT. There is no small-app normal build, comparison, or severity check.
- 2026-12-25, complex/normal: a ~58-minute wait for a person's approval of a tool call occurred inside the build; per the rule
  above it is left out of the 336-minute build figure but it happened.
- 2026-12-25, complex/normal judge: a decrypt command for the sealed checks was refused once, then re-issued unchanged and went
  through with no sign of a person approving it; the judge also did ~16 min of free testing before it held the checks (the other
  judges held them from the start). Recorded, not corrected.
- 2026-12-25, migration/normal: a denied command (a `patch`/`pkill`/`rm -rf` combination) was, ~17 s later, redone in two parts
  without the denied verbs and went through with no person approving; a bare `git fetch` also ran once. The isolation scan found no
  out-of-brief read after either. Recorded, not corrected.
- 2026-12-25, both normal builders: sent receipt/acknowledgement messages at points instead of the standard builder-stop reply.
- 2026-12-25, two builder questions (complex/normal's fix question, migration/normal's closing question) were closed by an
  interrupt so the turns would end — the lead's action, not the builders'.
- 2026-12-25, struck packing artefacts: a false "minor" appeared in two POC judge lists (small F08, migration F9), produced by the
  bundle-packing tool and not the app; both struck, the packing script fixed. The migration severity checker independently
  confirmed the POC list contains no F9.
- 2026-12-25, mis-seeded severity session: the first migration severity session received its prompt with `$(cat …)` unexpanded
  (MCP prompt args are literal). It reported the problem and did not fabricate; archived, USD 0.42 spent. Re-run with the prompt
  text inlined.
- 2026-12-25, migration/normal fix round: the app needed one fix round after the judge's first pass; its time and cost (USD 17.24)
  are counted outside the build cap, per the fix-round rule. Three mid-round turn-stops occurred.
- 2026-12-25, migration/normal retest bundle: a pre-existing Java source comment ("…as in the source (PROJECT.md, stage 2)") was
  left in place because editing app source would mean judging a different artifact than the one shipped; it is identical in the
  first-pass and retest bundles, so the two passes stay consistent. `PROJECT.md` itself was not in the bundle.
