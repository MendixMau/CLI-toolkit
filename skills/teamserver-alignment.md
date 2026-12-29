# Keeping the project in line with Mendix Team Server

**Applies to:** any Mendix CLI project whose model also lives in a Team Server repository.
**Purpose:** the routine of every session that pushes: which remote counts, in what order, and what to check before you call a
push blocked. Creating the app, the token, the first push of an existing model, and a Team Server copy that moved on without the
project: `platform-link.md`.

**What went wrong (2026-09).** A push to Team Server was reported to the user as blocked three times in two sessions. It was
never blocked: the token was in the environment and the user name was wrong.

Status: the blocks here and in `platform-link.md` run in `tests/wave2/test-teamserver-recovery.sh` on local repositories in both layouts. **Not run
from this kit: a push to Team Server.**

## 1. Read which remote counts

`git remote -v`. A project often has two Team Server addresses, one of them of an earlier app, and a push to the wrong one succeeds
in silence. The one that counts is in `PROJECT.md`. Not there: ask once, naming both, then write it down. The app id is the last
part of `https://git.api.mendix.com/<app id>.git` and of the app's page in the portal.

## 2. Take in, then push

Close the app first: the MCP server and Studio Pro both hold the model.

**The model is under `app/`?** Then the `teamserver` rows below are not for you: the two histories are not related, so the log always lists
commits and both merges refuse. Do the `origin` rows, then use `platform-link.md` §3, "Recovering a split-off Team Server copy", for every sync.

```bash
git fetch origin; git fetch teamserver
git log --oneline HEAD..origin/main; git log --oneline HEAD..teamserver/main    # what others did
```

| They have | Do |
|---|---|
| nothing new | push |
| commits, and you have none | `git merge --ff-only <remote>/main`, then the gate |
| commits on both sides, model changed on one side only | `git merge --no-edit <remote>/main`, then the gate |
| **the model changed on both sides** | never a plain `git merge`: it can drop documents while the check stays at 0 errors. `bin/mendix-merge.sh` (`mendixcli-existing-app.md`) |
| Team Server moved on from a copy outside this project | `platform-link.md` §3, "Recovering a split-off Team Server copy" |

The gate: `bin/mendix-gate.sh check`. A commit made in Studio Pro is as unproven as a row until that says 0 errors.
A refused `--ff-only` is information, not an obstacle: do not answer it with `--rebase` or `--force`.

```bash
git push --dry-run teamserver main:main     # a..b, no `+` in front
git push teamserver main:main               # first Team Server, then the code host
git push origin main
```

## 3. Before you say "blocked": four checks

1. **The token.** `env | grep -oE '^(MX_PAT|MENDIX_PAT|PAT)='` prints names only. Nothing: the file that `PROJECT.md` or
   `~/Mendix/.env` names. Still nothing: ask which variable holds it.
2. **The user name.** The word `pat` in lower case, or the account's Mendix login. A wrong name and a wrong token give the same
   `Authentication failed`. The token needs the scopes `mx:modelrepository:repo:read` and `:write`.
3. **The connection.** `git ls-remote teamserver >/dev/null 2>&1 && echo OK || echo FAIL`. Print a fixed word, never a command
   line that holds the token: a loop that echoed what it tried leaked one.
4. **How git gets it.** Through `GIT_ASKPASS`, a script that answers `pat` and the variable (`learned-constants-and-secrets.md`,
   "Feeding it to git"). A sandbox can refuse an inline `credential.helper`, which then looks like a git fault.

`push negotiation failed; proceeding anyway` is a warning; the push goes on. A first push that dies with `Bad file descriptor`:
`platform-link.md` trap 5.

## 4. After the push

- Read it back: `git ls-remote teamserver refs/heads/main` equals the commit you pushed.
- **A commit made outside Studio Pro has no `mx_metadata` note**, and Mendix Cloud then builds no package from it
  ([docs](https://docs.mendix.com/refguide/version-control-external-tools/)). The supported way out: a person makes one small
  commit in Studio Pro on top, and that is the one to deploy. When nobody can: `bin/mx-metadata-note.sh` writes the notes
  (`platform-link.md` trap 6c says what was never tried).
- A colleague gets the app by opening it from Team Server in Studio Pro. Mendix does not support opening a clone that was made
  with plain git for this.

## 5. Work seems lost, or the model does not open

Look before you restore; nearly every step below was skipped once, and good work was overwritten.

1. **Is it lost?** `git hash-object <file>` against `git rev-parse <commit>:<file>`: equal means that the file is that version.
   `git reflog`, `git log --all --oneline -- <file>` and other branches before "it is gone".
2. **Is someone writing?** Read the process id in `<App>.mpr.lock`, then `ps -o pid,etime,ppid,comm -p <id>`. Stop only what you started.
3. **Is the model whole?** `find mprcontents -name '*.mxunit' | wc -l` against `git ls-tree -r --name-only HEAD mprcontents | grep -c 'mxunit$'`,
   and `git status --short` on both. A different count is a half-done checkout or merge.
4. **Is the search right?** Units are binary: `grep -a`, and first search a name that you know is there. No hit without that
   control says nothing.
5. **Then choose the point to go back to:** list the commits with time, author and gate result, and take the last one that
   passed. Then restore the `.mpr` and the **whole** `mprcontents/` from that one commit, on a side branch. The block refuses while there is
   uncommitted work. Commit that first, also when it looks broken: `git switch -c broken-model`, `git add -- <mpr> mprcontents`, `git commit`.

```bash
# restore-model: <commit> <mpr> <mprcontents folder>, as in: 1a2b3c4 app/App.mpr app/mprcontents
bash -euo pipefail -s -- <commit> App.mpr mprcontents <<'BLOCK'
{ C=$1; shift; stop() { echo "STOP: $*" >&2; exit 1; }
cd "$(git rev-parse --show-toplevel)"
[ -z "$(git status --porcelain)" ] || stop "there is uncommitted or untracked work: commit it first"
for p in "$@"; do git cat-file -e "$C:$p" 2>/dev/null || stop "$C has no $p"; done
HIT=$(git -c core.quotePath=false ls-files -o -i --exclude-standard -- "$@" | while IFS= read -r f; do if git cat-file -e "$C:$f" 2>/dev/null; then echo "$f"; fi; done)
[ -z "$HIT" ] || stop "git ignores these files now, and $C would overwrite them: copy them aside first: $HIT"
git switch -c restored-model
git restore --source="$C" --staged --worktree -- "$@"
git status --short; exit 0; }
BLOCK
```

   Then the gate, then commit. Back: after that commit, `git switch` to the branch you came from. It was not changed.

Never repair units by hand or with another tool: Mendix calls a model changed that way corrupt, and going back to an earlier
commit is the remedy.

## Done

Name three values: the remote, the commit you pushed, and the commit that `ls-remote` gives back. Not pushed: name the check of §3
that failed. Never `--force`; never a token in a URL, a file under git, a log or a commit.
