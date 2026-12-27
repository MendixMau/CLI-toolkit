"""The check behind stage-guard.sh, which holds the rules, the known misses and the way to switch it off.

Reads the hook's JSON on stdin; argv[1] is the project folder. Exit 2 = refused, reason on stderr. Standard library only."""
import json, os, re, subprocess, sys

root = os.path.realpath(sys.argv[1])
UNKNOWN = "\0"  # stands for a part of a word only the shell can work out


class Refused(Exception): pass


def git(where, *args):
    r = subprocess.run(["git", "-C", where, *args], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else None


def index_of(where):
    out = git(where, "rev-parse", "--absolute-git-dir")
    return out and os.path.realpath(out.strip())


def drop_heredocs(text):
    out, lines, i = [], text.split("\n"), 0
    while i < len(lines):
        out.append(lines[i]); here = i; i += 1
        for m in re.finditer(r"(?<!<)<<(-?)\s*\\?(['\"]?)([\w.-]+)\2", lines[here]):
            end = next((j for j in range(i, len(lines)) if (lines[j].lstrip("\t") if m.group(1) else lines[j]) == m.group(3)), None)
            if end is not None: i = end + 1
    return "\n".join(out)


def closing(s, i, close):
    """Index after the bracket or quote that ends the part starting at i."""
    while i < len(s):
        c = s[i]
        if c == "\\" and close != "'": i += 2; continue
        if c == close: return i + 1
        if close != "'":
            if c == "`": i = closing(s, i + 1, "`"); continue
            if s.startswith("$(", i): i = closing(s, i + 2, ")"); continue
            if close != '"' and c in "'\"": i = closing(s, i + 1, c); continue
            if close == ")" and c == "(": i = closing(s, i + 1, ")"); continue
        i += 1
    raise ValueError("no closing " + close)


def commands(s, var):
    """The simple commands of a script, each a list of words; "(" and ")" on their own for a subshell."""
    i, words, word, target = 0, [], None, False

    def dollar(i):
        m = re.compile(r"\$(?:\{(\w+)\}|(\w+))").match(s, i)
        if m: return var.get(m.group(1) or m.group(2), os.environ.get(m.group(1) or m.group(2), UNKNOWN)), m.end()
        if s.startswith("$(", i): return UNKNOWN, closing(s, i + 2, ")")
        if s.startswith("${", i): return UNKNOWN, closing(s, i + 2, "}")
        return UNKNOWN, i + 2

    def end_word():
        nonlocal word, target
        if word is not None:
            if target: target = False
            else: words.append(word)
        word = None

    while i < len(s):
        c = s[i]
        if c == "\\":
            if s[i + 1:i + 2] != "\n": word = (word or "") + s[i + 1:i + 2]
            i += 2
        elif c == "'":
            j = closing(s, i + 1, "'"); word = (word or "") + s[i + 1:j - 1]; i = j
        elif c == '"':
            end = closing(s, i + 1, '"'); i += 1; word = word or ""
            while i < end - 1:
                if s[i] == "\\": word += s[i + 1]; i += 2
                elif s[i] == "$" and i + 1 < end - 1: part, i = dollar(i); word += part
                elif s[i] == "`": word += UNKNOWN; i = closing(s, i + 1, "`")
                else: word += s[i]; i += 1
            i = end
        elif c == "$": part, i = dollar(i); word = (word or "") + part
        elif c == "`": word = (word or "") + UNKNOWN; i = closing(s, i + 1, "`")
        elif c == "#" and word is None:
            while i < len(s) and s[i] != "\n": i += 1
        elif c in " \t\r": end_word(); i += 1
        elif c in "<>" or s.startswith("&>", i):  # a redirection: its file name is not an argument
            if word is not None and word.isdigit(): word = None
            end_word(); i += 1
            while s[i:i + 1] and s[i] in "<>&|": i += 1
            target = True
        elif c in ";&|\n()":
            end_word(); target = False
            if words: yield words; words = []
            if c in "()": yield c
            i += 1
        else: word = (word or "") + c; i += 1
    end_word()
    if words: yield words


VALUE = {"--message", "--file", "--author", "--date", "--reuse-message", "--reedit-message", "--fixup", "--squash",
         "--template", "--cleanup", "--trailer", "--source", "--chmod"}


def options(args, takes=""):
    """(options, paths). Short options come apart; one in `takes` swallows its value."""
    opts, paths, i = set(), [], 0
    while i < len(args):
        a = args[i]; i += 1
        if a == "--": paths += args[i:]; break
        if a.startswith("--"):
            opts.add(a.split("=")[0])
            if a in VALUE: i += 1
        elif a.startswith("-") and len(a) > 1:
            for k, ch in enumerate(a[1:], 2):
                opts.add("-" + ch)
                if ch in "Su" and takes: break  # an optional value, always attached
                if ch in takes:
                    if k == len(a): i += 1
                    break
        else: paths.append(a)
    if "--pathspec-from-file" in opts: paths.append(UNKNOWN)
    return opts, paths


class Shell:
    def __init__(self, cwd):
        self.dir, self.var, self.stack = cwd, {"PWD": cwd}, []
        self.mine, self.clean = [], False  # what this command staged; clean: nothing older can be in the index any more
        self.index = index_of(root)
        self.top = os.path.realpath((git(root, "rev-parse", "--show-toplevel") or root).strip())

    def path(self, p, base):
        if base is None or UNKNOWN in p: return None
        if os.name == "nt": p = re.sub(r"^/([A-Za-z])(?=/|$)", r"\1:", p)  # Git Bash spelling
        return os.path.realpath(os.path.join(base, os.path.expanduser(p)))

    def everything(self, p, base):
        if p == ":": return True
        if p.startswith((":/", ":(top)")): p, base = re.sub(r"^:(/|\(top\))/*", "", p) or ".", self.top
        p = self.path(p, base)
        return p is not None and p in (root, self.top)

    def wide(self, paths, base):
        """The paths that take in the whole project. Exclusions with nothing else beside them do: git starts from every file."""
        if all(re.match(r":[/!^]*[!^]|:\([^)]*\bexclude\b", p) for p in paths): return paths
        return [p for p in paths if self.everything(p, base)]

    def staged(self, base, paths):
        out = git(base, "diff", "--cached", "--name-only", "--no-renames", "-z", *(["--", *paths] if paths else []))
        return None if out is None else set(filter(None, out.split("\0")))

    def run(self, words):
        while words and words[0] in ("if", "then", "do", "else", "elif", "while", "until", "!", "{", "time", "command", "env", "export"): words = words[1:]
        given = {}
        while words and re.match(r"\w+=", words[0]):
            k, v = words[0].split("=", 1); given[k] = v; words = words[1:]
        if not words: self.var.update(given); return
        if words[0] in ("cd", "pushd"):
            to = [w for w in words[1:] if w == "-" or not w.startswith("-")]
            self.dir = None if to[:1] == ["-"] else self.path(to[0] if to else "~", self.dir)
            self.var["PWD"] = self.dir or UNKNOWN
            return
        if re.sub(r"\.exe$", "", words[0].replace("\\", "/").split("/")[-1]) != "git": return
        if {"GIT_INDEX_FILE", "GIT_DIR", "GIT_WORK_TREE"} & (set(given) | set(self.var)): return
        base, i = self.dir, 1
        while i < len(words) and words[i].startswith("-"):
            if words[i] == "-C": base = self.path((words + [UNKNOWN])[i + 1], base); i += 2
            elif words[i] == "-c": i += 2
            elif words[i].startswith(("--git-dir", "--work-tree")): return
            else: i += 1
        if i < len(words) and base and os.path.isdir(base) and self.index and index_of(base) == self.index:
            getattr(self, "git_" + words[i].replace("-", "_"), lambda *a: None)(words[i + 1:], base)

    def took(self, paths, base):
        if any(UNKNOWN in p for p in paths): self.clean = True  # could be anything, so give it the benefit of the doubt
        else: self.mine.append((base, paths))

    def git_add(self, args, base):
        opts, paths = options(args)
        if opts & {"-n", "--dry-run"}: return
        wide = self.wide(paths, base)
        if (wide or (not paths and opts & {"-A", "--all", "--no-ignore-removal"})) and git(root, "rev-parse", "-q", "--verify", "HEAD"):
            raise Refused("`git add %s` stages every change in the project, another session's too.\n" % (wide[0] if wide else "-A") + ADD)
        if paths: self.took(paths, base)

    def git_rm(self, args, base):
        paths = options(args)[1]
        if paths: self.took(paths, base)
    git_mv = git_rm

    def git_reset(self, args, base):
        if "--soft" in args: return
        paths = args[args.index("--") + 1:] if "--" in args else [a for a in args if not a.startswith("-")]
        if paths and "--" not in args and (UNKNOWN in paths[0] or git(base, "rev-parse", "-q", "--verify", paths[0] + "^{commit}")): paths = paths[1:]
        if paths: self.took(paths, base)
        else: self.clean = True

    def git_restore(self, args, base):
        opts, paths = options(args, "s")
        if opts & {"--staged", "-S"} and paths: self.took(paths, base)

    def git_stash(self, args, base):
        if args[:1] in (["pop"], ["apply"]): self.clean = False; return  # brings new files back staged
        if args and args[0] not in ("push", "save") and not args[0].startswith("-"): return
        opts, paths = options(args[1:] if args and not args[0].startswith("-") else args, "m")
        if opts & {"-k", "--keep-index", "-p", "--patch"}: return  # the index stays as it was, or may
        if paths and args[0] != "save": self.took(paths, base)  # only these leave the index; after `save` it is a message
        else: self.clean = True

    def git_merge(self, args, base): self.clean = True  # git itself wants an index without other work here
    git_cherry_pick = git_revert = git_rebase = git_pull = git_merge

    def git_commit(self, args, base):
        opts, paths = options(args, "mFCct")
        if opts & {"--dry-run", "--short", "--porcelain", "--long", "--help", "-h"} or not git(root, "rev-parse", "-q", "--verify", "HEAD"): return
        ending = [n for n in ("MERGE_HEAD", "CHERRY_PICK_HEAD", "REVERT_HEAD", "rebase-merge", "rebase-apply") if os.path.exists(os.path.join(self.index, n))]
        if opts & {"-a", "--all"}:
            raise Refused("`git commit -a` takes every changed file in the project, another session's too.\n" +
                          (MERGE if ending else COMMIT))
        wide = self.wide(paths, base)
        if wide:
            raise Refused("`git commit -- %s` takes every changed file in the project, another session's too.\n" % wide[0] + (MERGE if ending else COMMIT))
        if (paths and not opts & {"-i", "--include"}) or ending or self.clean: return
        if "--amend" in opts and opts & {"-o", "--only"}: return  # changes the message only
        others = self.staged(root, [])
        for where, spec in self.mine:
            found = self.staged(where, spec)
            if others is None or found is None: return
            others -= found
        if others:
            names = sorted(others)
            raise Refused("this commit names no paths, and %d staged file(s) that this command did not stage would go in too: %s%s\n"
                          % (len(names), ", ".join(names[:5]), ", ..." if len(names) > 5 else "") + COMMIT)


MERGE = "To end this merge: git add -- <the files you resolved>, then git commit without -a or paths."
COMMIT = ('Name your files: git commit -m "..." -- <paths>   (a new file first needs: git add -- <path>)\n'
          "Leave what you did not stage as it is: another session may be working on it.")
ADD = ('Stage your own files and commit them in one go: git add -- <paths> && git commit -m "..." -- <paths>\n'
       "What changed: git status --short")

data = json.loads(sys.stdin.buffer.read().decode("utf-8"))
script = (data.get("tool_input") or {}).get("command") or ""
sh = Shell(os.path.realpath(data.get("cwd") or root))
try:
    for w in commands(drop_heredocs(script), sh.var):
        if w == "(": sh.stack.append(sh.dir)
        elif w == ")": sh.dir = sh.stack.pop() if sh.stack else sh.dir
        else: sh.run(w)
except Refused as e:
    sys.stderr.buffer.write(("stage-guard: refused, " + str(e) + "\n").encode("utf-8")); sys.exit(2)
except (ValueError, IndexError): pass  # quotes that do not add up: let the shell judge it
