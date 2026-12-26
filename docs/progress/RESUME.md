# RESUME.md

**Overwritten, never appended. Hard cap ~60 lines.** The one file a session reads first, and for
a while the only one. Append-only history lives in `checkpoints.md` next to this file — read
that to audit a past claim, never to resume.

## Where we are

**No session has closed the loop in this project yet** — this file is the toolkit's starter
scaffold (`bin/init-project.sh`, or `bin/sync-project.sh` backfilling a project that predates
it). The first session to finish work overwrites it wholesale per
`/root/Mendix/ham-toolkit/skills/close-the-loop.md`.

**So the stage is not stated here, on purpose.** A scaffold that guessed "Stage P" would be
confidently wrong on any project that was already mid-flight when this file appeared, and a wrong
resume doc is worse than none. Step 1 below is how to find out.

**Write no READY line**, here or anywhere: a hand-written READY line FAILs Stage 6 and CI. Report
done through `docs/progress/STAGE6-CLOSE.md` and the gate results.

## Next actions, in order

1. Run `/root/Mendix/ham-toolkit/bin/gate-check.sh .` — it reports the current stage from the files on disk.
   That verdict, not this file, is the answer to "where are we".
2. **If it reports Stage P:** run the kickoff interview against `intake.md`. Ask Q16 (which kind of
   build) FIRST; on small-app mode follow `/root/Mendix/ham-toolkit/skills/poc-build.md` and do not ask the rest. Otherwise
   Q1 is the entry mode (migration / requirements-driven; an idea for a real
   app is requirements-driven, a small app or demo is small-app mode) and it decides everything after.
   Every question is asked in chat and the turn then ENDS and waits —
   `/root/Mendix/ham-toolkit/skills/interview-protocol.md` §3. Record each answer in `PROJECT.md` as
   `CONFIRMED` or `ASSUMED`.
   **If it reports anything later:** the stage's owning skill lists what that stage owes — find it
   in `CLAUDE.local.md`'s baseline routing, or in the runbook's stage matrix.
3. Overwrite this file before the session ends (write what is done, what is next, what is blocked), so
   the next one does not have to repeat step 1.

## Waiting changes

None recorded. A closing session lists the agreed change requests that are not built yet, as
`Waiting changes: CR-07, CR-09` (`none` when there are none), so the overwrite cannot drop them.

## Do not lose

Nothing recorded yet. This section is where a closing session puts the thing that would be
expensive to rediscover — not a summary, only what would otherwise be lost.

## Read this larger file only if you are doing that specific thing

| Doing | Read |
|---|---|
| Anything at all in the pipeline | `CLAUDE.local.md` — wiring, session-start ritual, baseline routing |
| Working out what stage anything is in | `/root/Mendix/ham-toolkit/skills/conversion-runbook.md` |
| The kickoff interview | `intake.md`, then `PROJECT.md` |
| Auditing why a past decision was made | `PROJECT.md` (decision register — not an orientation doc) |
| Rewriting this file at the end of a session | `/root/Mendix/ham-toolkit/skills/close-the-loop.md` |
