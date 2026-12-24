## Rules for this build

- First step, before anything else: set `"autoCompactWindow": 250000` in `~/.claude/settings.json` (merge the key).
- Your checkout is the project root. It holds only `sources/`. Read `sources/README.md` first.
- Toolkit: `git clone --single-branch --branch main https://github.com/MendixMau/ham-toolkit.git ~/Mendix/ham-toolkit`, then
  `git -C ~/Mendix/ham-toolkit checkout -q 7c6425989648f13d28e737d3a09c7c04db78de19`. Do not update it. Install the tools with its `bin/doctor.sh --install --yes`
  (Mendix CLI 0.9.0-beta, JDK 25, MxBuild 11.18). If the CLI cannot run here, stop and tell me; do not fake anything.
- Inputs: `sources/`, the toolkit, vendor documentation, package registries. Do not fetch or read any other branch of this
  repository, any other session, or any earlier build. If you see such material by accident, say so in your report.
- Nobody answers questions during the build. Do not wait for a person.
- Work only on the branch `@@BRANCH@@` and push it at every phase end. Commit with explicit paths, never `git add -A`. No pull
  request. The repository is public: no secrets, passwords, tokens, or names of real customers or companies in a commit or in chat.
- **Run contract** (`sources/README.md`): `RUN.md`, `run/start.sh`, `run/stop.sh`. An independent reviewer will start your
  app that way, from a copy with only `app/`, `bin/`, `run/`, `RUN.md` and the supplied mock service, and test it against the
  sources. Prove it once from such a copy before you say done.
- **Log** (append one line at the moment it happens, tab-separated, UTC ISO times):
  `exp-log/TIMELINE.tsv`: `start  end  step  note`, one line per step of your process (install, each stage or skill step, each
  module, each gate, each test run, each review, each fix). `exp-log/CATCHES.tsv`: `time  step  fault  severity(serious|medium|minor)
  commit-that-fixed-it`, one line per fault that a check, test, gate, review or look of yours found in the app.
- Limits: @@HOURS@@ hours of wall time or USD @@USD@@, whichever comes first. At the limit, stop, push, and report what works and
  what does not.
- Report to me with `send_message` to `@parent`: one line when the toolkit is installed and the build starts, one message when
  you are done (branch head, what is built, what is not built, what you did not run), or at once when you are blocked. "Done"
  means your process says it is done, not that time is up. After "done", change nothing until I write to you: I may send a
  list of faults to fix.
- Claim no pass you did not run. `NOT RUN` with a reason is fine.
