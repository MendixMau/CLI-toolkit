# mx-metadata-note.py: the engine of bin/mx-metadata-note.sh. What it does, what it was tried on and what it does not see:
# the header there. Reads git objects only, never the working tree; writes nothing but refs/notes/mx_metadata.
import functools, json, os, re, sqlite3, struct, subprocess, sys, tempfile, urllib.parse

REF = "mx_metadata"
STATUS = {"A": "Added", "M": "Modified", "D": "Deleted"}
UNIT_RE = re.compile(r"([0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})\.mxunit$")
# Every key the Mendix page asks for. Missing one, "Studio Pro can fail to read the metadata".
EMPTY = {"BranchName": "", "ModelerVersion": "", "ModelChanges": [], "RelatedStories": [], "SolutionVersion": "",
         "MPRFormatVersion": ""}


def mask(text):
    """A remote may be a URL with a token in it; no message of ours repeats that."""
    return re.sub(r"://[^/\s]*@", "://***@", text)


def git(*args, binary=False, check=True, stdin=None):
    r = subprocess.run(["git", *args], capture_output=True, input=stdin)
    if check and r.returncode:
        raise SystemExit(mask("mx-metadata-note: git %s: %s" % (args[0], r.stderr.decode("utf-8", "replace").strip())))
    return r.stdout if binary else r.stdout.decode("utf-8", "replace")


def top_level_strings(b, keys=("$Type", "Name")):
    """Read top-level string fields of a BSON document, skipping every other value by length.
    Handles every BSON element type, so no unit can make it raise on an unexpected value."""
    out, i, end = {}, 4, struct.unpack_from("<i", b, 0)[0] - 1
    fixed = {0x01: 8, 0x06: 0, 0x07: 12, 0x08: 1, 0x09: 8, 0x0A: 0, 0x10: 4, 0x11: 8, 0x12: 8,
             0x13: 16, 0x7F: 0, 0xFF: 0}
    while i < end:
        t = b[i]; i += 1
        j = b.index(b"\x00", i); k = b[i:j].decode("utf-8", "replace"); i = j + 1
        if t in (0x02, 0x0D, 0x0E):                      # string, JS code, symbol
            n = struct.unpack_from("<i", b, i)[0]
            if k in keys and t == 0x02:
                out[k] = b[i + 4:i + 3 + n].decode("utf-8", "replace")
            i += 4 + n
        elif t in (0x03, 0x04, 0x0F):                    # document, array, code-with-scope
            i += struct.unpack_from("<i", b, i)[0]
        elif t == 0x05:                                  # binary
            i += 5 + struct.unpack_from("<i", b, i)[0]
        elif t == 0x0B:                                  # regex: two cstrings
            i = b.index(b"\x00", b.index(b"\x00", i) + 1) + 1
        elif t == 0x0C:                                  # DBPointer
            i += 4 + struct.unpack_from("<i", b, i)[0] + 12
        elif t in fixed:
            i += fixed[t]
        else:
            raise ValueError(f"unknown BSON type 0x{t:02x} at key {k!r}")
    return out


def guid(blob):
    """SQLite Unit table GUIDs are .NET byte order (first three groups little-endian)."""
    b = bytes(blob)
    h = (b[3::-1] + b[5:3:-1] + b[7:5:-1] + b[8:]).hex()
    return f"{h[:8]}-{h[8:12]}-{h[12:16]}-{h[16:20]}-{h[20:]}"


class Rev:
    """The model as it stood at one commit: the .mpr's Unit table and the unit files."""

    def __init__(self, rev, mpr):
        self.rev, self.mpr = rev, mpr
        self._units, self._parent = {}, {}
        if self.mpr is None:
            return
        self.contents = (os.path.dirname(self.mpr) + "/mprcontents").lstrip("/")
        fd, path = tempfile.mkstemp(suffix=".mpr")
        try:
            with os.fdopen(fd, "wb") as f:
                f.write(git("cat-file", "blob", f"{rev}:{self.mpr}", binary=True))
            uri = "file:" + urllib.parse.quote(path.replace(os.sep, "/"), safe="/:") + "?mode=ro"
            db = sqlite3.connect(uri, uri=True)
            try:
                self.format, self.version = db.execute("select _FormatVersion, _ProductVersion from _MetaData").fetchone()
                self._parent = {guid(u): guid(c) if c else None for u, c in db.execute("select UnitID, ContainerID from Unit")}
            except sqlite3.DatabaseError as e:
                raise SystemExit(f"mx-metadata-note: {rev[:7]}:{self.mpr} cannot be read as an .mpr ({e}). No note written")
            finally:
                db.close()
        finally:
            os.unlink(path)

    def unit(self, uid):
        if uid not in self._units:
            r = subprocess.run(["git", "cat-file", "blob", f"{self.rev}:{self.contents}/{uid[:2]}/{uid[2:4]}/{uid}.mxunit"],
                               capture_output=True)
            self._units[uid] = top_level_strings(r.stdout) if r.returncode == 0 and r.stdout else {}
        return self._units[uid]

    def module_of(self, uid):
        seen, cur = set(), uid
        while cur and cur not in seen:
            seen.add(cur)
            d = self.unit(cur)
            if d.get("$Type") == "Projects$ModuleImpl":
                return d.get("Name", "")
            cur = self._parent.get(cur)
        return ""


@functools.lru_cache(maxsize=4)
def mpr_files(rev):
    """{path: blob} of the .mpr files in that commit. A symlink (mode 120000) is not a model."""
    out = {}
    for e in git("ls-tree", "-r", "-z", rev).split("\0"):
        meta, _, path = e.partition("\t")
        if path.endswith(".mpr") and meta.startswith("100"):
            out[path] = meta.split()[2]
    return out


def find_mpr(rev, arg=None):
    """The .mpr in that commit: at the top, else in app/. A Team Server commit has it at the top while this project keeps it
    in app/, so the commit is asked and not the folder."""
    every = mpr_files(rev)
    if arg:
        return arg if arg in every else None
    for d in ("", "app"):
        found = [p for p in every if os.path.dirname(p) == d]
        if len(found) > 1:
            raise SystemExit(f"mx-metadata-note: {rev[:7]} holds {len(found)} .mpr files ({', '.join(found)}): name one with --mpr <path>")
        if found:
            return found[0]
    return None


def model_of(commit, mpr_arg):
    """(the model at that commit or None, its changed documents, why there is no list or "", did this commit touch the model)"""
    mpr = find_mpr(commit, mpr_arg)
    if mpr is None:
        return None, [], "", False
    new = Rev(commit, mpr)
    parents = git("rev-list", "--parents", "-n1", commit).split()[1:]
    if not parents and git("rev-parse", "--is-shallow-repository").strip() == "true":
        raise SystemExit(f"mx-metadata-note: {commit[:7]} is where this shallow clone ends, so its parent is not here: "
                         "git fetch --unshallow first. No note written")
    here, before = mpr_files(commit), mpr_files(parents[0]) if parents else {}
    touched = before.get(mpr) != here[mpr]
    if str(new.format) == "1":
        return new, [], "storage format 1 keeps the model in one file", touched
    # Renamed or moved: the parent has the model under another path. One that is still in this commit is another app.
    was = [mpr] if mpr in before else [p for p in before if p not in here]
    if len(was) > 1:
        return new, [], f"the parent has no {mpr} and more than one .mpr it can come from: {', '.join(was)}", touched
    old = Rev(parents[0], was[0]) if was else None
    if old and str(old.format) == "1":
        return new, [], "the parent has storage format 1, one file for the whole model", touched
    changes = model_changes(new, old)
    return new, changes, "", bool(changes)


def model_changes(new, old):
    """One entry per .mxunit file that differs from the first parent. `old` None: nothing came before."""
    # the empty tree, by the hash this repository uses
    base = old.rev if old else git("hash-object", "-t", "tree", "--stdin", stdin=b"").strip()
    dirs = sorted({r.contents for r in (new, old) if r})
    was, now = {}, {}                                    # unit -> blob, on each side
    raw = git("--literal-pathspecs", "diff-tree", "-r", "-z", "--no-renames", base, new.rev, "--", *dirs).split("\0")
    for meta, path in zip(raw[::2], raw[1::2]):          # -z: without it git quotes a path with an accent in it
        m = UNIT_RE.search(path)
        if m:
            _, _, a, b, st = meta.split()
            if st != "A": was[m.group(1)] = a
            if st != "D": now[m.group(1)] = b
    out = []
    for uid in sorted(set(was) | set(now)):
        if was.get(uid) == now.get(uid):                 # only the model folder moved
            continue
        st = "A" if uid not in was else "D" if uid not in now else "M"
        side = old if st == "D" else new                 # a deleted unit is named from where it last lived
        d = side.unit(uid)
        out.append({"Status": STATUS[st], "UnitID": uid, "UnitType": d.get("$Type", ""),
                    "UnitName": d.get("Name", ""), "Module": side.module_of(uid)})
    return out


def write_note(commit, mpr_arg, branch, dry=False, force=False, only_model=False):
    """The line to print, or None when there is nothing to do."""
    commit = git("rev-parse", "--verify", f"{commit}^{{commit}}").strip()
    raw, note = _show(REF, commit), {}
    if raw is not None:
        try:
            note = json.loads(raw)
            assert isinstance(note, dict)
        except (ValueError, AssertionError):
            return f"{commit[:7]} has a note that is not a JSON object: left alone"
        if note.get("ModelChanges") and not force:
            # An empty branch name is filled in, in a note with exactly the list this script makes. Anything else is a person's.
            if branch and not note.get("BranchName") and _is_computed(commit, note, mpr_arg):
                if not dry:
                    _put(commit, dict(note, BranchName=branch))
                return f"{commit[:7]} branch name set to {branch}, the rest as it was" + (" (not written, --dry-run)" if dry else "")
            return None if only_model else f"{commit[:7]} has a note that lists changes: left alone (--force replaces it)"
    new, changes, no_list, touched = model_of(commit, mpr_arg)
    if new is None:
        if only_model:
            return None
        raise SystemExit(f"mx-metadata-note: {commit[:7]} holds no .mpr at its top or in app/ (--mpr <path>). No note written")
    if not re.match(r"\d+\.\d+", new.version or ""):
        raise SystemExit(f"mx-metadata-note: no Mendix version in {commit[:7]}:{new.mpr}. No note written")
    if only_model and raw is None and not touched:
        return None
    full = dict(EMPTY, BranchName=branch, ModelerVersion=new.version, MPRFormatVersion=f"Version{new.format}")
    full.update(note)                                    # what a note already says stays; missing keys are added
    if branch and (force or not note.get("BranchName")):
        full["BranchName"] = branch
    full["ModelChanges"] = changes
    if full == note:
        return None if only_model else f"{commit[:7]} has this note already"
    if not dry:
        _put(commit, full)
    what = f"list of changed documents not available ({no_list}), left empty" if no_list else f"{len(changes)} changed document(s)"
    return f"{commit[:7]} {full['ModelerVersion']}, {what}" + (" (not written, --dry-run)" if dry else "")


def _put(commit, note):
    # on stdin: a large commit does not fit in an argument
    git("notes", f"--ref={REF}", "add", "-f", "-F", "-", commit,
        stdin=json.dumps(note, ensure_ascii=False, separators=(",", ":")).encode("utf-8"))


def _show(ref, commit):
    r = subprocess.run(["git", "notes", f"--ref={ref}", "show", commit], capture_output=True)
    return r.stdout if r.returncode == 0 else None


def _object(blob):
    """The note in that blob, or None when it is no JSON object."""
    try:
        n = json.loads(git("cat-file", "blob", blob, binary=True))
        return n if isinstance(n, dict) else None
    except ValueError:
        return None


def _notes(rev):
    """{commit: blob} of a notes commit; git may spread the names over folders."""
    out = {}
    for e in git("ls-tree", "-r", "-z", rev).split("\0") if rev else ():
        meta, _, path = e.partition("\t")
        if re.fullmatch(r"[0-9a-f]{40,64}", path.replace("/", "")):
            out[path.replace("/", "")] = meta.split()[2]
    return out


def _is_computed(commit, note, mpr_arg=None):
    """Is this list exactly what this script makes of the commit?"""
    key = lambda c: json.dumps(c, sort_keys=True)
    try:
        new, changes, no_list, _ = model_of(commit, mpr_arg)
        return bool(new) and not no_list and sorted(map(key, changes)) == sorted(map(key, note["ModelChanges"]))
    except (SystemExit, TypeError, ValueError):
        return False


def _both(commit, ours, theirs):
    """Both sides wrote this note: theirs stays, and ours only fills a missing or empty key. Two different lists: the
    remote's stays too, unless that one is what this script computes and ours is not, so ours came from somewhere better.
    No branch name and no story is lost, on either side."""
    o, t = _object(ours), _object(theirs)
    if o is None or t is None:
        return theirs
    better = bool(o.get("ModelChanges") and t.get("ModelChanges") and o["ModelChanges"] != t["ModelChanges"]
                  and _is_computed(commit, t) and not _is_computed(commit, o))
    full = {**o, **{k: v for k, v in t.items() if v or k not in o}}
    if better or not t.get("ModelChanges") and o.get("ModelChanges"):
        full["ModelChanges"] = o["ModelChanges"]
    if full in (t, o):
        return theirs if full == t else ours
    return git("hash-object", "-w", "--stdin",
               stdin=(json.dumps(full, ensure_ascii=False, separators=(",", ":")) + "\n").encode("utf-8")).strip()


def _merge(ours, theirs, base):
    out = {}
    for c in set(ours) | set(theirs):
        o, t, b = ours.get(c), theirs.get(c), base.get(c)
        if o == t or o is None or o == b:                # only they have it or changed it (or took it away)
            pick = t
        elif t is None or t == b:                        # only we have it or changed it (write --force)
            pick = o
        else:
            pick = _both(c, o, t)
        if pick:
            out[c] = pick
    return out


def _tree(start, have, want, ref):
    """The notes tree `want`, made by git itself from the notes commit `start`, which holds `have`."""
    git("update-ref", ref, start)
    name = ref[len("refs/notes/"):]
    for c in want:
        if have.get(c) != want[c]:
            git("notes", f"--ref={name}", "add", "-f", "-C", want[c], c)
    gone = [c for c in have if c not in want]
    if gone:
        git("notes", f"--ref={name}", "remove", "--ignore-missing", "--stdin", stdin="\n".join(gone).encode())
    return git("rev-parse", ref + "^{tree}").strip()


def _commit(tree, *parents):
    return git("commit-tree", tree, *[a for p in parents if p for a in ("-p", p)], "-m", "mx-metadata-note: sync").strip()


def _reachable(tips):
    known = [l.split()[0] for l in git("cat-file", "--batch-check", stdin="\n".join(tips).encode()).splitlines()
             if not l.endswith("missing")] if tips else []
    return set(git("rev-list", "--ignore-missing", "--stdin", stdin="\n".join(known).encode()).split()) if known else set()


def _sync_once(remote, dry, tmp):
    """True when done, git's words when the push was refused. Only temporary refs until the push went through."""
    ls = subprocess.run(["git", "ls-remote", remote], capture_output=True)
    if ls.returncode:
        raise SystemExit(mask(f"mx-metadata-note: sync: cannot read {remote}: " + ls.stderr.decode("utf-8", "replace").strip()))
    there = {n: h for h, _, n in (l.partition("\t") for l in ls.stdout.decode("utf-8", "replace").splitlines())}
    fetch = lambda *specs: git("fetch", "-q", "--no-tags", "--refmap=", remote, *specs)   # --refmap=: no tracking branch moves
    ours = git("rev-parse", "-q", "--verify", f"refs/notes/{REF}", check=False).strip()
    theirs = ""
    if f"refs/notes/{REF}" in there:
        fetch(f"+refs/notes/{REF}:{tmp}/notes")
        theirs = git("rev-parse", tmp + "/notes").strip()
    if not ours and not theirs:
        say(mask(f"sync: no notes on either side, nothing to publish to {remote}"))
        return True
    base = git("merge-base", ours, theirs, check=False).strip() if ours and theirs else ""
    o, t = _notes(ours), _notes(theirs)
    full = _merge(o, t, _notes(base))
    new = [c for c in full if full[c] != t.get(c)]
    # A note tells what is in its commit. The remote gets it once it has the commit.
    pushed = _reachable([h for n, h in there.items() if n.startswith(("refs/heads/", "refs/tags/"))])
    if any(c not in pushed for c in new):                # perhaps under a branch that moved on there: ask for the branches
        fetch(f"+refs/heads/*:{tmp}/heads/*", f"+refs/tags/*:{tmp}/tags/*")
        pushed = set(git("rev-list", f"--glob={tmp}/heads/*", f"--glob={tmp}/tags/*").split())
    held = [c for c in new if c not in pushed]
    start, have, ref = (theirs, t, f"refs/notes/{REF}-{os.getpid()}") if theirs else (ours, o, f"refs/notes/{REF}-{os.getpid()}")
    try:
        tree = _tree(start, have, full, ref)
        public = {c: b for c, b in full.items() if c not in held}
        public.update({c: t[c] for c in held if c in t})
        public_tree = _tree(start, have, public, ref) if held else tree
    finally:
        git("update-ref", "-d", ref, check=False)
    same = lambda rev, tr: bool(rev) and git("rev-parse", rev + "^{tree}").strip() == tr
    if same(ours, tree) and base == theirs:              # also when the remote has none: both are ""
        local = ours
    elif same(theirs, tree) and base == ours:
        local = theirs
    else:
        local = _commit(tree, ours, theirs)
    push = "" if len(new) == len(held) and theirs else local
    if held:
        push = _commit(public_tree, theirs) if len(new) > len(held) else ""
        if push:                                         # what goes up does not carry the held notes in its history
            local = _commit(tree, ours, push)
    taken = sum(1 for c in full if full[c] != o.get(c))
    if push and not dry:
        r = subprocess.run(["git", "push", "-q", remote, f"{push}:refs/notes/{REF}"], capture_output=True)
        if r.returncode:
            return r.stderr.decode("utf-8", "replace").strip()
    if local != ours and not dry:
        git("update-ref", f"refs/notes/{REF}", local, ours or "0" * len(local))
    would = "would be " if dry else ""
    say(mask(f"sync: {len(new) - len(held)} note(s) {would}published to {remote}, {taken} {would}taken or completed from it"
               + (" (nothing changed, --dry-run)" if dry else "")))
    if held:
        say(mask(f"sync: {len(held)} note(s) left out, their commit is not on {remote}: push the branch, then sync again "
                 "(a commit you amended or dropped never gets there; its note stays here and does no harm)"))
    return True


def sync(remote, dry):
    """Fetch, merge, push: never forced, and never what `git push` does by itself. A push that is refused because the remote
    moved on in between is tried once more after a new fetch. Refused twice: nothing changed here either."""
    tmp = f"refs/mx-metadata-note/{os.getpid()}"
    for attempt in (1, 2):
        try:
            done = _sync_once(remote, dry, tmp)
        finally:
            for ref in git("for-each-ref", "--format=%(refname)", tmp).split():
                git("update-ref", "-d", ref, check=False)
        if done is True:
            return 0
        if attempt == 1:
            say(mask(f"sync: notes push to {remote} rejected, fetching and merging once more"), file=sys.stderr)
    raise SystemExit(mask(f"mx-metadata-note: sync: notes push to {remote} rejected twice; the branch push is "
                          f"unaffected. Run sync again in a moment. git said:\n{done}"))


USAGE = """usage: mx-metadata-note.sh <project-dir> write [<commit>] [--force] [--dry-run]
       mx-metadata-note.sh <project-dir> backfill <range> [--force] [--dry-run]     as in origin/main..HEAD
       mx-metadata-note.sh <project-dir> sync <remote> [--dry-run]
       (write and backfill: --mpr <path in the commit>, --branch <name>; leave --branch out for the main line)"""

UNTRIED = ("not tried: notes of this version were never used on a real Team Server, in Mendix Cloud or in Studio Pro. "
           "The safe way: a small commit in Studio Pro on top, and deploy that one")


def branch_hint():
    """Without --branch a note says "main line". On another branch, say how to put that right."""
    b = git("symbolic-ref", "-q", "--short", "HEAD", check=False).strip()
    heads = git("for-each-ref", "--format=%(symref:lstrip=3)", "refs/remotes/*/HEAD", check=False).split()
    if b and b not in (heads or ["main", "master", "trunk"]):
        say(f"hint: you are on branch {b}, and without --branch a note says main line. "
              f"If this commit belongs to {b}: again with --branch {b}")


def usage():
    say(USAGE, file=sys.stderr)
    return 2


def main(args):
    opts = {"--mpr": None, "--branch": None}
    for o in opts:
        if o in args:
            i = args.index(o)
            if i + 1 >= len(args):
                return usage()
            opts[o] = args[i + 1]; del args[i:i + 2]
    dry, force = "--dry-run" in args, "--force" in args
    args = [a for a in args if a not in ("--dry-run", "--force")]
    cmd, rest = (args[0] if args else ""), args[1:]
    if any(a.startswith("-") for a in rest) or len(rest) > 1 or (cmd in ("backfill", "sync") and not rest) or cmd not in ("write", "backfill", "sync"):
        return usage()
    if cmd == "sync":
        if force or any(v is not None for v in opts.values()):
            say("mx-metadata-note: sync takes only --dry-run", file=sys.stderr)
            return usage()
        sync(rest[0], dry)
        say(UNTRIED)
        return 0
    write = lambda c, **kw: write_note(c, opts["--mpr"], opts["--branch"] or "", dry, force, **kw)
    before, n = git("rev-parse", "-q", "--verify", f"refs/notes/{REF}", check=False), 0
    if cmd == "write":
        say("note: " + write(rest[0] if rest else "HEAD"))
    else:
        revs = git("rev-list", "--reverse", rest[0]).split()
        for c in revs:
            msg = write(c, only_model=True)
            if msg:
                n += 1; say("note: " + msg)
        say(f"{'would write' if dry else 'written'}: {n} note(s) for {len(revs)} commit(s)")
    if opts["--branch"] is None and (dry or git("rev-parse", "-q", "--verify", f"refs/notes/{REF}", check=False) != before):
        branch_hint()
    say(UNTRIED)
    return 0


def say(text, file=None):
    """print, but a reader that stops early (`| head -1`, `| grep -q`) never stops the notes halfway."""
    try:
        print(text, file=file or sys.stdout, flush=True)
    except BrokenPipeError:
        os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
