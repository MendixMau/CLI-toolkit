# fixtures/judge-tools — captured, not hand-written

Captured 2026-12-11 from the two calibration runs of the build judge (`skills/build-judge.md`): each a fresh
`claude -p` agent (Opus) given only the app URL, the role users and the password source, judging a copy of a field
build against its running preview.

| File | Source |
|---|---|
| packtrack.judge.json | PackTrack judge, `docs/judge/judge.json` |
| packtrack.video-script.json, packtrack.video.json | PackTrack judge, `docs/judge/video/script.json` and the `video.json` judge-video.js wrote from it (4 takes, 57 steps) |
| rooster.judge.json | Roostercommissie judge, self-contained re-run at commit 7caa860 on its own runtime (`bin/judge-app.sh`, package sha256 a8d0e08c…), `docs/judge/judge.json`; replaces the first capture, which judged a shared preview |
| *.expected | line 1: judge-report.js exit code; line 2: the start of the verdict line it printed on the capture |

Only edit: machine paths replaced by `<previews>`, `<toolkit>`, `<scratch>`, `~/`. No password is in any file (the
script names a password file; the fixture never reads it).

| rooster-package-Default.conf | `etc/configurations/Default.conf` of the Roostercommissie release package, unzipped from the `app.zip` that `bin/mendix-gate.sh build release --keep` built at commit 7caa860 (2026-12-11). `bin/judge-app.sh start` on that zip (with `CONSTANTS_CORE_DEMOSEEDONSTART=true`) started it on free ports and the log showed `Demo seed done`; a foreign run-dir was refused |
