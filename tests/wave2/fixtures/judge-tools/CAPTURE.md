# fixtures/judge-tools — captured, not hand-written

Captured 2026-12-11 from the two calibration runs of the build judge (`skills/build-judge.md`): each a fresh
`claude -p` agent (Opus) given only the app URL, the role users and the password source, judging a copy of a field
build against its running preview.

| File | Source |
|---|---|
| sampleappa.judge.json | SampleAppA judge, `docs/judge/judge.json` |
| sampleappa.video-script.json, sampleappa.video.json | SampleAppA judge, `docs/judge/video/script.json` and the `video.json` judge-video.js wrote from it (4 takes, 57 steps) |
| sampleappb.judge.json | SampleAppB judge, self-contained re-run at commit 7caa860 on its own runtime (`bin/judge-app.sh`, package sha256 a8d0e08c…), `docs/judge/judge.json`; replaces the first capture, which judged a shared preview |
| *.expected | line 1: judge-report.js exit code; line 2: the start of the verdict line it printed on the capture |

Only edit: machine paths replaced by `<previews>`, `<toolkit>`, `<scratch>`, `~/`. No password is in any file (the
script names a password file; the fixture never reads it).

| sampleappb-package-Default.conf | `etc/configurations/Default.conf` of the SampleAppB release package, unzipped from the `app.zip` that `bin/mendix-gate.sh build release --keep` built at commit 7caa860 (2026-12-11). `bin/judge-app.sh start` on that zip (with `CONSTANTS_CORE_DEMOSEEDONSTART=true`) started it on free ports and the log showed `Demo seed done`; a foreign run-dir was refused |
| prlean2-judge4.judge.json | pr-lean2 judge 4, `docs/judge4/judge.json` at dd0b9ac (own runtime, package sha present): the one P1 is J-01, the CFO's empty inbox, filed under `ui`. Paths replaced as above |
| prlean2-judge4.expected | as the other `.expected` files; line 2 was printed by the judge-report.js of origin/ui/starter-kit and by this one |
| pvn-migration.judge.json | the migration build in normal mode of the blind experiment of 2026-12-24, `docs/judge/judge.json` at 4becb91, unedited: 0 P1, J-01 is the security P2 the build shipped; its own verdict line was DEMO-READY |
| pvn-complex.judge.json | the complex build in normal mode of the same experiment, `docs/judge/judge.json` at b32f971, unedited: 0 P1, 6 P2 outside security, one security P3 |

The pairwise run counts in test-judge-tools.sh J12 are the three runs of `docs/experiments/X2-judge-reliability.md`
§3 in ham-build-pr-lean2 (lean-2 against lean@87146bf): 12-1-3, 11-3-2, 10-4-2 (this build - reference - tie). J14
swaps the two sides of those counts (a build that lost the same comparison); J15 is a constructed split.
