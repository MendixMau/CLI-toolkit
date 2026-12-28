# Working in a cloud session: set it up once, and lose nothing

**Applies to:** a project whose work runs in a container that does not last: Claude Code on the web or on a phone, a Codespace, a CI runner
**Purpose:** from an empty repository to a workspace that works, and a habit that keeps the work when the container is gone.

**When:** a project is started in the cloud; a session starts and the files or tools of yesterday are not there; before a cloud session ends.

> **The remote is the workspace. The container is not.** What is not committed *and pushed* when the container is taken away did not happen.

Status: on 2026-12-28 this was read against a running Claude Code cloud container (Linux x64, Mendix CLI 0.9.0-beta, doctor lane `cloud`); the order of the steps comes from a
field run on an earlier toolkit. The kit does not test Codespaces.

## Once, for a new project

1. Two folders side by side: the project's repository and this toolkit. Write the toolkit's commit into `PROJECT.md`.
2. `<toolkit>/bin/init-project.sh <project>`, which also shows what this machine lacks (`bin/doctor.sh`). Stages P to 4 need none of the Mendix tools: note what is missing and go on.
3. **Say where the source lives.** `init-project.sh` keeps `sources/` out of git, because it often belongs to a customer. In the cloud that means that it is gone tomorrow. Ask
   the owner: may it be in this repository? If yes, run `init-project.sh` with `--track-sources` (or take the line out of `.gitignore`) and write down who said so and when. If no, write in `intake.md` where the lasting copy is and how
   the next session gets it.
4. Commit with explicit paths and push.

**Done when** four of four hold: `mendix --version` answers, or the project is before Stage 5; `bin/gate-check.sh <project>` runs (PENDING is fine, that is a gate that works);
`git status --porcelain` is empty; the remote shows your commit (`git ls-remote origin <branch>`).

## Every session

1. Fetch, and look at the remote before you believe an earlier note about where the project is.
2. `bin/gate-check.sh <project>`: that says where it is.
3. Work. **Push at every gate, every closed row, and before every question that ends your turn:** the container may be gone before the answer comes.
4. What git does not take is gone at the end: `deployment/`, the app's database, films, `tests/results.jsonl` when it is ignored. Copy what matters into a document that git holds, or make it
   again: demo data comes from a seed, not from the database of yesterday.

## From Stage 5 on

- `bin/doctor.sh --install <project> --yes` puts in place what the build needs (Mendix CLI, JDK 25, MxBuild of about 800 MB). Do this before the first row. The environment's setup script can do the same for
  each new session: `ham/INSTALL-CLI.md`.
- **A check that did not run is not green.** Without the tools a gate says so; write NOT RUN and check those rows again when the tools are there.
- **A download that is refused** (403, or no connection) names one address. Ask the owner to allow that address, and say what stops without it. One address that works says nothing about another:
  *in the field GitHub's release files were refused while the Mendix download server was open.*
- The app runs in the container, so the owner cannot open `localhost`. Show pictures, or put it on a sandbox (`deploy-to-sandbox.md`). The kit has no tunnel.
- Secrets come from the settings of the environment, never from a file in the repository.
- Nobody can open Studio Pro here: `handoff-to-studio-pro.md` when somebody will.
