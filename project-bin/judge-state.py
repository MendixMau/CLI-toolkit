#!/usr/bin/env python3
"""judge-state.py - what the build judge's report says about this project. Reads files and git, writes nothing.

  judge-state.py open <docs-dir> <STAGE6-CLOSE.md> <PROJECT.md>
      Normal mode, Stage 6 (bin/gate-check.sh stage6_judge_check): "FAIL|..." for an open serious finding, or nothing.
  judge-state.py handover <project-root> [--small-app] [--must-haves open|ok|unmeasured] [--register <PROJECT.md>]
      Small-app mode (`Build type: poc`), the hand-over: one line "<PENDING|PASS|WAIVED>|<what is owed>|<text>", or nothing
      when the project is not in small-app mode (--small-app: the caller knows) or has no model work yet. Exit 0 always.

WHY handover (2026-12-28). Two small-app builds were handed over without the independent judge that skills/poc-build.md
step 9 asks for, and without the must-haves mark. Stage 5 read MANUAL, all else WAIVED: nothing said so. A judge run
afterwards found a medium fault the builder had missed.
CALLERS: the toolkit's bin/gate-check.sh (both modes); in a project bin/mendix-gate.sh and bin/commit-guard.sh, which
only print the line: it never refuses anything. PRODUCER of judge.json: the judge agent (skills/build-judge.md), a
mandatory step in both modes. Of docs/judge*/judge.json the newest `judged` one is read.

HANDOVER, the judge: a report that states its commit and its aspects; no open P1, no open P2 under `security`; no app change
since that commit. No second round is owed for a fix (poc-build.md step 9), so a line in PROJECT.md accounts for it:
  judge J-01 (1a2b3c4): fixed in 5d6e7f8, proof journey step 12        closes J-01 and covers commit 5d6e7f8
  judge hand-over (1a2b3c4): 5d6e7f8 demo users removed                covers a commit that fixes no finding
or a person's CONFIRMED row naming J-01 and 1a2b3c4. Waiver, a person's: `Waived artifact judge-report: <reason>`. It covers a report that is not there,
never an open finding, a stale report or one that cannot be read.
The must-haves: gate-check passes what its must-haves obligation said. Without that (a project's own bin/) only a missing
mark is seen, and only where the register says `Must-haves: bound`.
LIMIT: reports under apps/<App>/docs/ are not read. A line in PROJECT.md is a claim: this checks that its commit exists.
"""
import glob, json, os, re, subprocess, sys

def rd(p):
    return open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""

def say(s):
    return re.sub(r"[|\s]+", " ", str(s)).encode("ascii", "replace").decode("ascii")

def newest(docs):
    """(path, name, report, why): the newest judge report, or why it is not known. (None, None, None, "") without any."""
    def order(p):
        m = re.search(r"judge\D*(\d*)$", os.path.basename(os.path.dirname(p)))
        try:
            j = json.loads(rd(p))
        except ValueError:
            j = None
        judged = str(j.get("judged") or "") if isinstance(j, dict) else ""
        return (judged[:10], int(m.group(1) or 0) if m else 0, judged), p, j
    def short(p):
        return "docs/" + os.path.relpath(p, docs).replace(os.sep, "/")
    reports = [order(p) for p in sorted(glob.glob(os.path.join(docs, "judge*", "judge.json")))]
    if not reports:
        return None, None, None, ""
    for _, p, j in reports:
        why = ("no findings list" if not isinstance(j, dict) or not isinstance(j.get("findings"), list)
               else "" if re.match(r"\d{4}-\d\d-\d\d", str(j.get("judged") or "")) else "no 'judged' date (YYYY-MM-DD)")
        if why:
            return p, short(p), None, ("%s cannot be read as a judge report (%s), so the newest report is not known: repair it, or remove it "
                                       "if a later round replaced it" % (short(p), why))
    _, path, j = max(reports, key=lambda x: x[0])
    return path, short(path), j, ""

def serious(j, sha, register, fixed):
    """The open P1s, and P2s under security: not fixed(id), and not accepted by a person's CONFIRMED row naming id and commit."""
    def named(fid, line):
        return re.search(r"\b%s\b" % re.escape(fid), line) and (not sha or sha in line)
    def closed(fid):
        return fixed(fid, named) or any(named(fid, l) and "CONFIRMED" in l and not re.search(r"consentBy:\s*auto-mode", l) for l in register.splitlines())
    return [f for f in j["findings"] if isinstance(f, dict) and (f.get("severity") == "P1" or (f.get("severity") == "P2" and f.get("aspect") == "security"))
            and not closed(str(f.get("id")))]

def titles(left):
    return "; ".join("%s %s %s: %s" % (say(f.get("id")), say(f.get("severity")), say(f.get("aspect")), say(f.get("title"))[:120]) for f in left[:4])

def cmd_open(docs, close, register):
    _, name, j, why = newest(docs)
    if why:
        print("FAIL|" + why)
    if not j:
        return
    sha = str(j.get("commit") or "")[:7]
    lines = rd(close).splitlines()
    left = serious(j, sha, rd(register), lambda fid, named: any(
        re.match(r"\s*(?:[-*]\s*)?judge\s", l) and named(fid, l) and re.search(r"\bfixed\b.*\bT-\d+\b", l) for l in lines))
    if left:
        print("FAIL|%d serious judge finding(s) open in %s (judged commit %s): %s. Fix, then judge again with a new agent, or write 'judge %s (%s): fixed, T-<nn>' "
              "in docs/progress/STAGE6-CLOSE.md; or a person accepts it: a CONFIRMED row in PROJECT.md naming %s and %s (skills/build-judge.md)"
              % (len(left), name, sha or "not stated", titles(left), say(left[0].get("id")), sha, say(left[0].get("id")), sha))

# ---- hand-over, small-app mode
def field(register, key):
    """The value of a `Key: value` line (list marks and bold allowed), or ''."""
    m = re.search(r"(?im)^[ \t>*_-]*%s[ \t*_]*:[ \t*_`]*([^\r\n]*?)[ \t*_`]*$" % re.escape(key), register)
    return m.group(1) if m else ""

def small_app(register):
    bt, em = field(register, "build type").lower(), field(register, "entry mode").lower()
    return not re.search(r"\bfull\b", bt) and bool(re.match(r"poc(?![a-z])", bt) or re.match(r"poc(?![a-z])", em))

def model_work(root):
    """A row script, or a second gate run: the first one is the commit of the empty app."""
    if glob.glob(os.path.join(root, "scripts", "**", "*.scm"), recursive=True) or glob.glob(os.path.join(root, "mdlsource", "**", "*.mdl"), recursive=True):
        return True
    return len(re.findall(r"(?m)^\d{4}-", rd(os.path.join(root, "docs", "progress", "GATE-LOG.tsv")))) > 1

def is_app(f):   # the same rule as app_moved in bin/gate-check.sh and bin/judge-video.js
    return (not re.match(r"(docs|design|tests|architecture|analysis)/", f)
            and re.search(r"\.mpr$|(^|/)(mprcontents|theme|themesource|javasource|javascriptsource|widgets|userlib|resources)/", f))

def judge_owed(root, register, waiver):
    """(why it is owed or '', what to say when it is not)"""
    _, name, j, why = newest(os.path.join(root, "docs"))
    if why:
        return why, ""
    if not j and waiver:
        return "", "judge waived: " + say(waiver)
    if not j:
        return ("no judge report (docs/judge/judge.json): commit, then start one fresh judge-agent that did not build the app "
                "(skills/build-judge.md, \"Small-app mode\"); the builder's own checks do not count"), ""
    full = str(j.get("commit") or "")
    if not re.match(r"[0-9a-f]{7,40}$", full) or not j.get("aspects"):
        return "%s does not state %s, so it proves no judge round of this app" % (name, "its aspects" if j.get("aspects") in (None, []) else "the commit it judged"), ""
    sha = full[:7]
    def git(*args):
        env = dict(os.environ, GIT_OPTIONAL_LOCKS="0")
        try:
            g = subprocess.run(["git", "-c", "core.quotePath=false", "-C", root] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE, env=env)
        except OSError:
            return None
        return None if g.returncode else g.stdout.decode("utf-8", "replace").splitlines()
    changed = git("diff", "--no-renames", "--name-only", "--relative", full, "--")
    if changed is None and git("rev-parse", "--git-dir") is None:
        return "git cannot read this project (not a git repository, or git is not here), so what changed after %s is not known: judge a committed state" % name, ""
    if changed is None:
        return "the commit %s that %s judged is not in this repository, so the report cannot be dated (a shallow clone? 'git fetch --unshallow')" % (sha, name), ""
    commits, cur = {}, ""   # every commit since: its app files
    # git ignores --relative for a merge, so the names are read from the top of the repository and the project's folder is taken off here.
    prefix = (git("rev-parse", "--show-prefix") or [""])[0]
    for l in git("log", "-c", "--format=@%H", "--no-renames", "--name-only", full + "..HEAD") or []:
        if l.startswith("@"):
            cur = l[1:]
            commits[cur] = []
        elif l.startswith(prefix) and is_app(l[len(prefix):]):
            commits[cur].append(l[len(prefix):])
    lines = [l for l in register.splitlines() if re.search(r"\bjudge\s+[\w-]+\s*\(%s[0-9a-f]*\)\s*:" % sha, l)]
    named = lambda l: [c for x in re.findall(r"\b[0-9a-f]{7,40}\b", l.split("):", 1)[-1]) for c in commits if c.startswith(x)]
    left = serious(j, sha, register, lambda fid, _: any(
        re.search(r"\bjudge\s+%s\s*\([0-9a-f]+\)\s*:\s*fixed in\b.*\bproof\b\W*\w" % re.escape(fid), l) and named(l) for l in lines))
    if left:
        i = say(left[0].get("id"))
        return ("%d serious finding(s) open in %s (judged commit %s): %s. Fix it, run its proof as a journey step and write in PROJECT.md "
                "'judge %s (%s): fixed in <commit>, proof <journey step>'; or a person's CONFIRMED row names %s and %s"
                % (len(left), name, sha, titles(left), i, sha, i, sha)), ""
    if any(is_app(f) for f in changed):
        covered = set(c for l in lines for c in named(l))
        # Differences no commit after the judged one made: an older checkout, or a branch without the judged work.
        made = set(f for files in commits.values() for f in files)
        behind = [f for f in git("diff", "--no-renames", "--name-only", "--relative", full, "HEAD", "--") or [] if is_app(f) and f not in made]
        if behind:
            return ("the app here is not the judged one: %s differs from commit %s and no later commit changed it (an older checkout, or a branch or merge "
                    "without the judged work): check out or merge the judged commit, or judge this one" % (say(behind[0]), sha)), ""
        loose = [c for c, files in commits.items() if files and c not in covered]
        dirty = [f for f in git("diff", "--no-renames", "--name-only", "--relative", "HEAD", "--") or [] if is_app(f)]
        out = []
        if loose:
            out.append("the app changed after the judged commit %s (%d commit(s): %s). A fix of a finding: write in PROJECT.md 'judge J-<nn> (%s): fixed in <commit>, "
                       "proof <journey step>'; a hand-over step: 'judge hand-over (%s): <commit> <what>'; any other change: a new judge round"
                       % (sha, len(loose), ", ".join(c[:7] for c in loose[:4]), sha, sha))
        if dirty:
            out.append("the app has uncommitted changes since the judge (%s): demo tiles or demo users: take them out (bin/demo-login-tiles.sh --remove; "
                       "skills/poc-build.md step 9); anything else: commit it" % say(", ".join(dirty[:2])))
        if out:
            return ". Also: ".join(out), ""
    return "", "judge report %s of commit %s, 0 serious findings open" % (name, sha)

def cmd_handover(root, args):
    arg = lambda k: args[args.index(k) + 1] if k in args[:-1] else ""
    register = rd(arg("--register") or os.path.join(root, "PROJECT.md"))
    if not ("--small-app" in args or small_app(register)) or not model_work(root):
        return
    must = arg("--must-haves")
    if not must:
        marks = [p for p in glob.glob(os.path.join(root, "docs", "progress", "must-haves", "*.md")) if os.path.getsize(p)]
        waived = re.search(r"(?im)^[ \t>*_-]*waived obligation must-haves(/\S+)?[ \t*_]*:[ \t*_]*\S", register)
        must = "open" if field(register, "must-haves").lower().startswith("bound") and not marks and not waived else "ok"
    waiver = field(register, "waived artifact judge-report")
    why, fine = judge_owed(root, register, waiver)
    todo = "tick the list of skills/must-haves.md into docs/progress/must-haves/<Module>.md, per module with pages"
    owed = [("judge", why)] if why else []
    if must == "open":
        owed.append(("must-haves", "no complete mark: " + todo))
    elif must == "unmeasured":
        owed.append(("must-haves", "not measured: gate-check could not count the built pages (its 'Obligation must-haves' line says what makes them countable), "
                                   "so no mark is proven: do that, and " + todo))
    if owed:
        print("PENDING|%s|%s" % (", ".join(k for k, _ in owed), "; ".join("(%d) %s: %s" % (n, k, say(t)) for n, (k, t) in enumerate(owed, 1))))
    else:
        print("%s||%s; must-haves: nothing owed" % ("WAIVED" if fine.startswith("judge waived") else "PASS", fine))

if __name__ == "__main__":
    if len(sys.argv) >= 5 and sys.argv[1] == "open":
        cmd_open(*sys.argv[2:5])
    elif len(sys.argv) >= 3 and sys.argv[1] == "handover":
        cmd_handover(sys.argv[2], sys.argv[3:])
    else:
        sys.exit("usage: judge-state.py open <docs> <close> <register> | handover <project-root> [--small-app] [--must-haves open|ok|unmeasured] [--register <PROJECT.md>]")
