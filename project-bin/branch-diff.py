#!/usr/bin/env python3
"""branch-diff.py — what each helper branch changed, against main, and whether any of it is outside the module the
helper owns. The lead runs it BEFORE merging a layer (skills/dispatching.md "Several agents", merge step 1).

WHY: Mendix CLI 11.16.1 has no form that lists what a branch changed ((apropos "branch") → branch! branches
use-branch drop-branch! in-branch view-branch; (apropos "diff") → list procedures only; scratch r7a and the third
field build, F3-12). `view-branch` + `diagnostics-of` cannot show a write outside ownership, `(merge! b 'check)`
says (mergeable b) for it, and `claim-document!` does not guard it (F3-2, F3-11, F3-13). This is the field build's
own check (docs/progress/evidence/branch-diff.scm there: 303 documents compared in one read), made reusable: it
compares `(element d)` of every module and project document on each branch with main, in ONE read (writes nothing).

Usage:
  bin/branch-diff.py <branch>=<Module>[,<Module>...] ... [--base BRANCH] [--agent NAME] [--project NAME]
    e.g. bin/branch-diff.py h-catalog=Catalog h-customers=Customers --base base-l1
  --base: compare each branch with that branch instead of main. HAM exposes no branch's fork point ((describe
    'branches): "the line each is below"; (describe 'revision): steps this session), so the lead makes an untouched
    branch beside the helpers' in the same apply, `(branch! 'base-l1)`, as main at fork time. Without it the diff is
    against the CURRENT main, and after the layer's first merge every later branch shows the merged module as
    changed OUTSIDE (independent review of r7: false exit 1). Without --base, diff every branch of a layer BEFORE the
    first merge. Drop the base after the layer: `(drop-branch! 'base-l1)` (it has no steps, nothing to refuse).
  --agent defaults to `lead`; the call runs on main (bin/mcp-call.py's session handling, token and URL).
Prints one line per changed, new or removed document: `<branch> <changed|new|removed> <document> in <module>
[OUTSIDE <owner>]`, then a verdict line per branch: `<branch>: N document(s) changed or new, R removed, K outside`.
Exit: 0 nothing outside any owner's modules · 1 a document outside (or removed): read it before any merge · 2 the
call failed or the arguments are wrong. A project document (navigation, project security, settings) is always
OUTSIDE a helper's module: those are the lead's.
Field run: scratch r7a (11.16.1, 2026-11-27), branch h-b wrote Customers.Customer and Catalog.TmpOutside:
`h-b changed DomainModel in Catalog OUTSIDE Customers`, exit 1; tests/wave2/test-branch-tools.sh parses that capture.
Scratch r8 (11.16.1, 2026-11-27): h-a merged, then h-b against main `h-b changed DomainModel in Catalog OUTSIDE
Customers` (false) and against --base base-l1 0 outside; an outside write added on h-b after the merge: caught against
the base (fixtures/field-build3/branch-diff-r8-*.txt).
"""
import importlib.util, os, re, sys

LISP = r'''(let* ((nm (lambda (x) (if x (let ((q (qualified-name x))) (if q (symbol->string q) #f)) #f)))
       (label (lambda (d) (or (nm d) (symbol->string (element-type d)))))
       (snap (lambda () (map (lambda (d) (list d (element d) (label d) (or (nm (module-of d)) "(project)")))
                             (append (documents 'Projects$ModuleDocument) (documents 'Projects$ProjectDocument)))))
       (main-s MAINSNAP)
       (cmp (lambda (b)
              (let ((bs (view-branch b (snap))))
                (list (symbol->string b)
                      (let loop ((xs bs) (acc '()))
                        (if (null? xs) (reverse acc)
                            (let ((m (assoc (car (car xs)) main-s)))
                              (loop (cdr xs)
                                    (if (and m (equal? (cadr m) (cadr (car xs)))) acc
                                        (cons (list (if m "changed" "new") (caddr (car xs)) (cadddr (car xs))) acc))))))
                      (let loop ((xs main-s) (acc '()))
                        (if (null? xs) (reverse acc)
                            (loop (cdr xs) (if (assoc (car (car xs)) bs) acc
                                               (cons (list "removed" (caddr (car xs)) (cadddr (car xs))) acc))))))))))
  (list (length main-s) BRANCHES))'''


def parse_answer(text, owners):
    """Turn the server's answer into (lines, verdicts, outside_count). Pure, so the fixture can feed a capture."""
    if "(errors" in text:
        return None
    lines, verdicts, bad = [], [], 0
    # each branch: ("b" (("changed" "Name" "Module") ...) (("removed" "Name" "Module") ...))
    for m in re.finditer(r'\("([^"()]+)" \(((?:\("[^"]*" "[^"]*" "[^"]*"\)\s*)*)\) \(((?:\("[^"]*" "[^"]*" "[^"]*"\)\s*)*)\)\)', text):
        b = m.group(1)
        own = owners.get(b, [])
        ch = re.findall(r'\("([^"]*)" "([^"]*)" "([^"]*)"\)', m.group(2))
        rm = re.findall(r'\("([^"]*)" "([^"]*)" "([^"]*)"\)', m.group(3))
        out = 0
        for st, doc, mod in ch + rm:
            outside = st == "removed" or mod not in own
            out += outside
            lines.append("%s %s %s in %s%s" % (b, st, doc, mod, "  OUTSIDE %s" % ",".join(own) if outside else ""))
        bad += out
        verdicts.append("%s: %d document(s) changed or new, %d removed, %d outside %s"
                        % (b, len(ch), len(rm), out, ",".join(own)))
    return lines, verdicts, bad


def main():
    a = sys.argv[1:]
    if not a or a[0] in ("-h", "--help"):
        print(__doc__)
        return 0 if a else 2
    if a[0] == "--parse":  # fixture entry: bin/branch-diff.py --parse <answer-file> b=M ...
        text = open(a[1], encoding="utf-8").read()
        pairs = a[2:]
    else:
        text, pairs = None, a
    owners, agent, project, base, rest = {}, "lead", None, None, list(pairs)
    while rest:
        x = rest.pop(0)
        if x == "--agent" and rest:
            agent = rest.pop(0)
        elif x == "--base" and rest and re.match(r"^[A-Za-z0-9_-]+$", rest[0]):
            base = rest.pop(0)
        elif x == "--project" and rest:
            project = rest.pop(0)
        elif re.match(r"^[A-Za-z0-9_-]+=[A-Za-z0-9_,]+$", x):
            b, mods = x.split("=", 1)
            owners[b] = mods.split(",")
        else:
            sys.stderr.write("branch-diff: not <branch>=<Module>[,<Module>]: %s\n" % x)
            return 2
    if not owners:
        sys.stderr.write("branch-diff: name at least one <branch>=<Module>\n")
        return 2
    if base in owners:
        sys.stderr.write("branch-diff: --base %s is also a branch to diff\n" % base)
        return 2
    if text is None:
        here = os.path.dirname(os.path.abspath(__file__))
        spec = importlib.util.spec_from_file_location("mc", os.path.join(here, "mcp-call.py"))
        mc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mc)
        if not mc.TOKEN:
            sys.stderr.write("branch-diff: MENDIX_MCP_TOKEN not set: eval \"$(bin/mendix-serve.sh env)\"\n")
            return 2
        script = LISP.replace("BRANCHES", " ".join("(cmp '%s)" % b for b in owners)).replace(
            "MAINSNAP", "(view-branch '%s (snap))" % base if base else "(snap)")
        args = {"script": script, "agent": agent, "branch": "main",
                "limits": {"fuel": 20000000, "output": 72000, "time": 120}}
        if project:
            args["project"] = project
        sid, _ = mc.post({"jsonrpc": "2.0", "id": 1, "method": "initialize",
                          "params": {"protocolVersion": "2025-06-18", "capabilities": {},
                                     "clientInfo": {"name": "branch-diff", "version": "1"}}})
        try:
            mc.post({"jsonrpc": "2.0", "method": "notifications/initialized"}, sid)
            msg = mc.parse(mc.post({"jsonrpc": "2.0", "id": 2, "method": "tools/call",
                                    "params": {"name": "read", "arguments": args}}, sid)[1])
        finally:
            mc.post(None, sid, method="DELETE")
        if not msg or "result" not in msg:
            sys.stderr.write("branch-diff: protocol error\n")
            return 2
        text = " ".join(c.get("text", "") for c in msg["result"].get("content", []) if c.get("type") == "text")
    got = parse_answer(text, owners)
    if got is None:
        sys.stderr.write("branch-diff: the read failed:\n%s\n" % text[:2000])
        return 2
    lines, verdicts, bad = got
    if len(verdicts) != len(owners):
        sys.stderr.write("branch-diff: answered %d of %d branches (a name that is not a branch fails the read):\n%s\n"
                         % (len(verdicts), len(owners), text[:2000]))
        return 2
    for ln in lines + verdicts:
        print(ln)
    print("compared with %s" % ("branch %s (main at fork time)" % base if base else
                                "the CURRENT main: after a merge of this layer, diff with --base (see --help)"))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
