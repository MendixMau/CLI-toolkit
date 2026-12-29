"""app-map.py — the engine behind bin/app-map.sh. Read that file's header first.

Every fact is one row of one CLI run: (row <part> <module> ...). The first run asks everything; a run that stops half way (its
memory limit, a refused module) has shown the rows before it, and the next run asks for the rest. A part that stops a run on
its own is written down as not read. No verdicts here.
"""
import datetime
import hashlib
import html
import importlib.util
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))

SCHEME = r"""
(import (scheme base) (mendix))
(define (row . x) (show (cons 'row x)))
(define (tally l)
  (let loop ((l l) (t (make-table)))
    (if (null? l) (table->alist t) (loop (cdr l) (table-set t (car l) (+ 1 (table-ref t (car l) 0)))))))
(define (name-of m) (string->symbol (property m 'name)))
(define reviewed (review-modules))
(define added '(ADDED))
(define ours (append reviewed (filter (lambda (m) (and (memq m added) (not (memq m reviewed)))) (map name-of (modules)))))
(define (ask part m)
  (cond
    ((eq? part 'inventory)
     (let* ((r (car (filter (lambda (x) (eq? (name-of x) m)) (modules)))) (s (unit 'ModuleSettings m)) (d (documents #f m 'excluded)))
       (row part m (list 'version (property r 'appStoreVersion "")) (list 'import (property s 'importState #f)) (list 'export (property s 'exportLevel #f))
            (list 'entities (length (descendants (unit 'DomainModel m) 'Entity))) (list 'persistable (length (persistable-entities m)))
            (cons 'documents (tally (map element-type d)))
            (cons 'excluded (tally (map element-type (filter (lambda (x) (property x 'excluded #f)) d))))
            (cons 'events (map (lambda (e) (list (qualified-name e) (property e 'microflow #f) (property e 'enabled #f))) (documents 'ScheduledEvent m))))))
    ((eq? part 'edges) (row part m (module-edges (list m))))
    ((eq? part 'kinds)
     (row part m (map (lambda (b) (cons b (tally (map (lambda (r) (string-append (symbol->string (element-type (car r))) " " (symbol->string (cadr r)))) (module-references m b)))))
                      (filter (lambda (b) (not (eq? b m))) ours))))
    ((eq? part 'used-by)
     (row part m (tally (map (lambda (e) (let ((x (module-of e))) (if x (name-of x) (string-append "app:" (symbol->string (element-type (document-of e))))))) (usages (ref m 'Module) 'beneath)))))
    ((eq? part 'unused) (row part m (map (lambda (d) (list (qualified-name d) (element-type d))) (unused-documents m))))
    ((eq? part 'cycles) (row part m (module-cycles)))))
"""
FIRST = r"""
(row 'app (cadr (assq 'version (filter pair? (cdr (car (apps)))))) (map name-of (modules)) ours (map name-of (marketplace-modules)))
(for-each (lambda (m) (ask 'inventory m)) (map name-of (modules)))
(for-each (lambda (m) (ask 'edges m)) (map name-of (modules)))
(for-each (lambda (p) (for-each (lambda (m) (ask p m)) ours)) '(kinds used-by unused))
(ask 'cycles 'all)
"""

TYPES = {"microflows": "Microflow", "nanoflows": "Nanoflow", "workflows": "Workflow", "pages": "Page", "snippets": "Snippet", "rules": "Rule"}
# kinds of document whose name holds a counted one and that are something else
OTHER_TYPES = ("PageTemplate",)
FORM_ERRORS = (KeyError, ValueError, IndexError, TypeError, AttributeError)


def die(msg):
    sys.stderr.write("app-map: %s\n" % msg)
    sys.exit(2)


def reader():
    """sexpr() and Str of contract-check.py: one reader of the CLI's answers"""
    spec = importlib.util.spec_from_file_location("contract_check", os.path.join(HERE, "contract-check.py"))
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.sexpr


# --- the CLI --------------------------------------------------------------------------------

class Cli(object):
    def __init__(self, mpr, added):
        self.mpr, self.runs, self.sexpr = mpr, 0, reader()
        self.scheme = SCHEME.replace("ADDED", " ".join(added))
        try:
            self.minutes = float(os.environ.get("MXTK_APPMAP_MINUTES") or 30)
        except ValueError:
            die("MXTK_APPMAP_MINUTES must be a number of minutes")
        self.end = time.time() + 60 * self.minutes

    def run(self, script):
        """-> the whole rows it showed, why it stopped ("" when it ended)"""
        self.runs += 1
        script, secs = self.scheme + script, max(30, int(self.end - time.time()))
        replay = os.environ.get("MXTK_APPMAP_REPLAY")
        if replay:
            p = os.path.join(replay, "%d.out" % self.runs)
            if not os.path.exists(p):
                return [], "no answer recorded for run %d" % self.runs
            with open(p, encoding="utf-8") as f:
                out, err = f.read(), ""
            if "\nerror " in "\n" + out:
                i = ("\n" + out).index("\nerror ")
                out, err = out[:i], out[i:]
        else:
            argv = [os.environ["MXTK_APPMAP_CLI"]] + os.environ["MXTK_APPMAP_RUN"].split() + [
                self.mpr, "-", "--dry-run", "--lines-only", "--time", str(secs), "--fuel", "2000000000", "--output-limit", "200000000"]
            try:
                r = subprocess.run(argv, input=script.encode("utf-8"), stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=secs + 60,
                                   env=dict(os.environ, NO_COLOR="1"))
                out, err, rc = r.stdout, r.stderr, r.returncode
            except subprocess.TimeoutExpired as e:
                out, err, rc = e.stdout or b"", b"error no answer within the time limit", 1
            except OSError as e:
                die("the CLI did not start: %s" % e)
            out, err = out.decode("utf-8", "replace"), err.decode("utf-8", "replace")
            err = "" if rc == 0 else err.strip() or "exit %d" % rc
            keep = os.environ.get("MXTK_APPMAP_KEEP")  # to make a new fixture
            if keep:
                with open(os.path.join(keep, "%d.out" % self.runs), "w", encoding="utf-8", newline="\n") as f:
                    f.write(out + ("\n" + err + "\n" if err else ""))
        rows = []
        for line in out.splitlines():
            if line.startswith("(row "):
                try:
                    rows.append(self.sexpr(line)[0][1:])
                except (ValueError, IndexError):
                    pass  # a line cut off: that part counts as missing and is asked again
        why = [x for x in err.splitlines() if x.startswith("error")] or err.splitlines()[:1]
        return rows, why[0].replace(self.mpr, os.path.basename(self.mpr))[:300] if why else ""


def collect(cli):
    rows, why = cli.run(FIRST)
    if not rows or rows[0][0] != "app":
        die("the CLI could not read this model: %s" % (why or "no answer it could be recognised by"))
    _, version, mods, ours, market = rows[0]
    if not mods:  # every app has System
        die("the CLI listed no modules at all, and every app has some")
    got, failed, stuck = {(r[0], r[1]): r[2:] for r in rows[1:]}, {}, 0
    want = [(p, m) for p in ("inventory", "edges") for m in mods] + [(p, m) for p in ("kinds", "used-by", "unused") for m in ours] + [("cycles", "all")]
    while True:
        todo = [t for t in want if t not in got and t not in failed]
        if not todo:
            break
        if time.time() > cli.end:
            failed.update((t, "not tried: the time limit of %g minutes was used up (MXTK_APPMAP_MINUTES)" % cli.minutes) for t in todo)
            break
        if stuck == 3:  # three modules in a row gave nothing: leave this part, go on with the next one
            failed.update((t, "not tried, after three in a row stopped with: " + why) for t in todo if t[0] == todo[0][0])
            stuck = 0
            continue
        rows, why = cli.run("\n".join("(ask '%s '%s)" % t for t in todo))
        fresh = {(r[0], r[1]): r[2:] for r in rows if (r[0], r[1]) in todo}
        got.update(fresh)
        stuck = 0 if fresh else stuck + 1
        if not fresh:
            failed[todo[0]] = why or "no answer"
    return version, mods, ours, market, got, failed


# --- facts ----------------------------------------------------------------------------------

def fields(form):
    return {x[0]: x[1:] for x in form if isinstance(x, list) and x}


def pairs(alist):
    """((k . v) ...) as {k: int}"""
    return {str(x[0]): int(x[2]) for x in alist}


def kind(what):
    """'ElementType property' -> what sort of dependency it is, in the words of skills/module-dependencies.md"""
    typ, prop = what.split(" ")
    typ = typ.split("$")[-1]
    if typ.endswith("Generalization"):
        return "inherit"
    if typ in ("Association", "CrossAssociation"):
        return "associate"
    if typ in ("AccessRule", "MemberAccess") or prop.endswith("Roles"):
        return "access"
    if prop in ("layout", "page", "snippet") or (prop == "parameter" and typ.startswith(("Layout", "Page", "Snippet"))):
        return "page"
    if prop in ("microflow", "nanoflow", "javaAction", "javaScriptAction", "workflow", "rule") or (prop == "parameter" and typ.endswith("ParameterMapping")):
        return "call"
    if prop in ("entity", "attribute", "association", "destinationEntity"):
        return "data"
    return "enumeration" if prop == "enumeration" else "other"


def tangles_of(nodes, edges):
    """groups of modules that can all reach each other"""
    to = {n: set() for n in nodes}
    for a, b in edges:
        if a in to and b in to:
            to[a].add(b)

    def reach(n):
        seen, stack = set(), [n]
        while stack:
            for x in to[stack.pop()]:
                if x not in seen:
                    seen.add(x)
                    stack.append(x)
        return seen
    far, out, done = {n: reach(n) for n in nodes}, [], set()
    for n in sorted(nodes):
        if n not in done:
            g = sorted(x for x in far[n] if n in far[x])
            done.update(g)
            if len(g) > 1:
                out.append(g)
    return sorted(out, key=lambda g: (-len(g), g))


def facts(answer, not_ours, added):
    version, mods, ours, market, got, failed = answer
    for option, names in (("--not-ours", not_ours), ("--ours", added)):
        unknown = sorted(set(names) - set(mods))
        if unknown:
            die("%s: the app has no module %s" % (option, ", ".join(unknown)))
    checks = []
    ours = [m for m in ours if m not in not_ours]
    kinds = {m: "own" if m in ours else "framework" if m == "System" else "marketplace" for m in mods}
    not_read = [{"part": p, "module": m, "why": why} for (p, m), why in failed.items() if p in ("inventory", "edges", "cycles") or m in ours]
    modules, events = [], []
    for m in mods:
        r = {"name": m, "kind": kinds[m]}
        inv = fields(got[("inventory", m)]) if ("inventory", m) in got else None
        docs, exc = (pairs(inv["documents"]), pairs(inv["excluded"])) if inv else ({}, {})
        if inv and not ("DomainModel" in docs and "ModuleSettings" in docs):  # every module has both
            not_read.append({"part": "inventory", "module": m, "why": "the list of its documents lacks the domain model or the settings, which every module has"})
            inv = None
        strange = sorted(t for t in docs if inv and t not in OTHER_TYPES and (
            "$" in t or any(t != x and (t.startswith(x) or t.endswith(x)) for x in TYPES.values())))
        if strange:
            checks.append("%s has documents of a type this script does not know (%s), so a count can be too low" % (m, ", ".join(strange)))
        if inv and int(inv["persistable"][0]) > int(inv["entities"][0]):
            checks.append("%s: more persistable entities (%s) than entities (%s)" % (m, inv["persistable"][0], inv["entities"][0]))
        for key, typ in TYPES.items():
            r[key] = docs.get(typ, 0) if inv else None
        r["entities_total"] = int(inv["entities"][0]) if inv else None
        r["entities_persistable"] = int(inv["persistable"][0]) if inv else None
        r["documents"] = docs if inv else None
        r["excluded"] = exc if inv else None
        r["marketplace_version"] = str(inv["version"][0]) if inv else None
        r["imported"] = inv["import"][0] == "Imported" if inv else None
        r["protected"] = inv["export"][0] == "Protected" if inv else None
        if r["protected"] and m in ours:
            not_read.append({"part": "protected", "module": m, "why": "a protected module hides its inside: its counts and edges can be too low"})
        for e in inv["events"] if inv else []:
            events.append({"QualifiedName": e[0], "ModuleName": m, "Microflow": None if e[1] == "#f" else e[1], "Enabled": e[2] == "#t"})
        r["unused"] = sorted(str(x[0]) for x in got[("unused", m)][0]) if ("unused", m) in got else None
        used = pairs(got[("used-by", m)][0]) if ("used-by", m) in got else None
        r["used_by_app"] = None if used is None else {k[4:]: n for k, n in sorted(used.items()) if k.startswith("app:")}
        modules.append(r)

    stored, inside = {}, {}
    for m in mods:
        for a, b, n in got[("edges", m)][0] if ("edges", m) in got else []:
            if a == b:
                inside[a] = int(n)
            else:
                stored[(a, b)] = int(n)
    edges = []
    for (a, b), n in stored.items():
        if a in ours and b in ours:
            sorts = {}
            for x in got[("kinds", a)][0] if ("kinds", a) in got else []:
                if x[0] == b:
                    for what, k in pairs(x[1:]).items():
                        sorts[kind(what)] = sorts.get(kind(what), 0) + k
            if ("kinds", a) in got and sum(sorts.values()) != n:
                checks.append("%s -> %s: %d references, but %d when listed one by one" % (a, b, n, sum(sorts.values())))
            edges.append({"from": a, "to": b, "edges": n, "kinds": sorts})
    for b in ours:
        used = pairs(got[("used-by", b)][0]) if ("used-by", b) in got else {}
        for a in mods if ("used-by", b) in got else []:  # (usages) counts elements: one path step is two references and one use
            n = inside.get(b, 0) if a == b else stored.get((a, b), 0)
            if n and not used.get(a):
                checks.append("%s -> %s: %d references, but 0 uses" % (a, b, n))
        for a, n in used.items():
            if a in ours and a != b and (a, b) not in stored:
                edges.append({"from": a, "to": b, "edges": n, "kinds": {"expression" if ("edges", a) in got else "not told apart": n}})
    edges.sort(key=lambda e: (-e["edges"], e["from"], e["to"]))
    by = {(e["from"], e["to"]): e for e in edges}
    both = [{"a": a, "b": b, "a_to_b": e["edges"], "b_to_a": by[(b, a)]["edges"], "a_to_b_kinds": e["kinds"], "b_to_a_kinds": by[(b, a)]["kinds"]}
            for (a, b), e in by.items() if a < b and (b, a) in by]
    both.sort(key=lambda p: (-p["a_to_b"] - p["b_to_a"], p["a"], p["b"]))
    tangles = tangles_of(ours, by)
    # the CLI's own view of the rings (stored references, a ring through a module that is not ours included)
    if ("cycles", "all") in got and not not_ours and not added and not any(p == "edges" for p, _ in failed):
        mine = sorted(x for x in (sorted(set(g) & set(ours)) for g in tangles_of(mods, stored)) if len(x) > 1)
        theirs = sorted(x for x in (sorted(set(map(str, g)) & set(ours)) for g in got[("cycles", "all")][0]) if len(x) > 1)
        if mine != theirs:
            checks.append("rings: the edges give %s, (module-cycles) says %s" % (mine, theirs))
    cohesion = []
    for m in ours:
        read = ("edges", m) in got
        out = sum(n for (a, b), n in stored.items() if a == m)
        inn = sum(n for (a, b), n in stored.items() if b == m)
        total = inside.get(m, 0) + out
        cohesion.append({"module": m, "intra_edges": inside.get(m, 0) if read else None, "outbound_edges": out if read else None, "inbound_edges": inn,
                         "cohesion_pct": round(100.0 * inside.get(m, 0) / total, 1) if read and total else None})
    totals = {"modules": len(mods), "modules_own": len(ours), "scheduled_events": len(events)}
    for key in list(TYPES) + ["entities_total"]:
        vals = [r[key] for r in modules if r["kind"] == "own"]
        totals[key.replace("_total", "") + "_own"] = None if None in vals else sum(vals)
    inventory = {"project": {"mendix_version": str(version)}, "totals": totals, "modules": modules, "scheduled_events": sorted(events, key=lambda e: e["QualifiedName"])}
    others = [{"from": a, "to": b, "edges": n} for (a, b), n in sorted(stored.items(), key=lambda x: (-x[1], x[0]))]
    deps = {"scope": {"own_modules": sorted(ours), "rule": "own = (review-modules), without the names given with --not-ours, with those of --ours"},
            "edges": edges, "edges_to_others": [e for e in others if e["from"] in ours and e["to"] not in ours],
            "edges_from_others": [e for e in others if e["from"] not in ours and e["to"] in ours],
            "bidirectional_pairs": both, "tangles": {"count": len(tangles), "list": tangles}, "cohesion": cohesion,
            "not_read": not_read, "checks": checks,
            "counts": {"own_edges": len(edges), "own_edge_weight": sum(e["edges"] for e in edges), "bidirectional_pairs": len(both),
                       "expression_only_edges": sum("expression" in e["kinds"] for e in edges),
                       "tangles": len(tangles), "largest_tangle": len(tangles[0]) if tangles else 0}}
    return inventory, deps


# --- is the map still the model -------------------------------------------------------------

def units(mpr):
    """{unit: hash} of the saved model. MPR v2 has a file per unit; an older .mpr is one unit"""
    out, root = {}, os.path.join(os.path.dirname(os.path.abspath(mpr)), "mprcontents")
    if os.path.isdir(root):
        for d, _, files in os.walk(root):
            for f in files:
                if f.endswith(".mxunit"):
                    with open(os.path.join(d, f), "rb") as h:
                        out[f[:-7]] = hashlib.sha256(h.read()).hexdigest()[:16]
    if not out:
        with open(mpr, "rb") as h:
            out["the .mpr"] = hashlib.sha256(h.read()).hexdigest()[:16]
    return out


def freshness(mpr, facts_dir):
    try:
        with open(os.path.join(facts_dir, "manifest.json"), encoding="utf-8") as f:
            man = json.load(f)
        when, was, of = man["generated"][:16].replace("T", " "), man["units"], man["mpr"]
    except (OSError, ValueError, KeyError, TypeError):
        print("app map: made by another tool or damaged; make it again: bin/app-map.sh")
        return 0
    if of != os.path.basename(mpr):
        print("app map: of %s, not of %s; make it again: bin/app-map.sh" % (of, os.path.basename(mpr)))
        return 0
    try:
        now = units(mpr)
    except OSError as e:
        print("app map: of %s; the model could not be read, so its age is not known (%s)" % (when, type(e).__name__))
        return 0
    n = sum(was.get(k) != v for k, v in now.items()) + sum(k not in now for k in was)
    part = "" if man.get("complete") else ", with parts not read"
    print("app map: of %s, %s%s" % (when, "still the saved model" if not n else "%d of %d parts of the model changed since: bin/app-map.sh" % (n, len(now)), part))
    return 0


# --- the page -------------------------------------------------------------------------------

CSS = """:root{--bg:#fbfbfd;--fg:#16181d;--mut:#606878;--line:#e2e5ec;--card:#fff;--bad:#b3261e;--badbg:#fdecea;--hot:#fbe3c8;--acc:#2b5bd7}
@media(prefers-color-scheme:dark){:root{--bg:#131519;--fg:#e8eaee;--mut:#98a0b0;--line:#2b2f38;--card:#191c21;--bad:#ff9b8f;--badbg:#33191a;--hot:#4a3520;--acc:#8fa9f0}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--fg);font:14px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif}
main{max-width:1200px;margin:0 auto;padding:22px 16px 60px}h1{font-size:23px;margin:0}h2{font-size:16px;margin:0 0 8px}.sub,small{color:var(--mut)}
section{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:16px;margin:16px 0}.tw{overflow-x:auto}
table{border-collapse:collapse;font-size:13px}th,td{padding:4px 10px;border-bottom:1px solid var(--line);text-align:right;white-space:nowrap}
th:first-child,td:first-child,.l td,.l th{text-align:left}th{color:var(--mut);font-weight:600}.bad{background:var(--badbg);border-color:var(--bad)}.nr{color:var(--bad);font-weight:600}
.hot{background:var(--hot)}.self{color:var(--mut)}a{color:var(--acc)}.up{writing-mode:vertical-rl;transform:rotate(180deg);text-align:left}"""


def page(inv, deps, man):
    e = lambda x: html.escape(str(x))
    n = lambda x: '<span class="nr">not read</span>' if x is None else e(x)

    def table(head, rows, cls=""):
        return '<div class="tw"><table class="%s"><tr>%s</tr>%s</table></div>' % (
            cls, "".join("<th>%s</th>" % h for h in head), "".join("<tr>%s</tr>" % "".join("<td>%s</td>" % c for c in r) for r in rows))

    def count(m, key):
        off = (m["excluded"] or {}).get(TYPES[key], 0)
        return n(m[key]) + (" <small>(%d excluded)</small>" % off if off else "")

    def mods(which):
        coh = {c["module"]: c for c in deps["cohesion"]}
        head = ["Module", "Entities", "Microflows", "Nanoflows", "Workflows", "Pages"] + (["Uses", "Used by", "Inside", "Unused"] if which == "own" else ["Version"])
        rows = []
        for m in sorted((m for m in inv["modules"] if (m["kind"] == "own") == (which == "own")), key=lambda m: m["name"]):
            r = [e(m["name"]) + (" <small>imported</small>" if which == "own" and m["imported"] else ""), n(m["entities_total"])] + [
                count(m, k) for k in ("microflows", "nanoflows", "workflows", "pages")]
            if which == "own":
                c = coh[m["name"]]
                lost = c["outbound_edges"] is None
                r += [n(None) if lost else sum(x["from"] == m["name"] for x in deps["edges"]), sum(x["to"] == m["name"] for x in deps["edges"]),
                      n(None) if lost else "-" if c["cohesion_pct"] is None else "%d%%" % c["cohesion_pct"], n(None if m["unused"] is None else len(m["unused"]))]
            else:
                r += [(n(m["marketplace_version"]) or "-") + (" <small>protected: its inside is hidden, the counts can be too low</small>" if m["protected"] else "")]
            rows.append(r)
        return table(head, rows)

    own, by = deps["scope"]["own_modules"], {(x["from"], x["to"]): x for x in deps["edges"]}
    lost = {x["module"] for x in deps["not_read"] if x["part"] == "edges"}
    t = inv["totals"]
    p = ["<header><h1>App map: %s</h1><p class='sub'>Mendix %s, read %s with %s</p></header>" % (
        e(man["mpr"]), e(inv["project"]["mendix_version"]), e(man["generated"][:16].replace("T", " ")), e(man["cli"]))]
    if deps["not_read"] or deps["checks"]:
        p.append("<section class='bad'><h2>This map is not complete</h2>%s%s</section>" % (
            "<p>These parts could not be read, or not in full. What the page says about them is unknown, not zero.</p>" + table(
                ["Part", "Module", "Why"], [[e(x["part"]), e(x["module"]), e(x["why"])] for x in deps["not_read"]], "l") if deps["not_read"] else "",
            "".join("<p>A check failed: %s</p>" % e(x) for x in deps["checks"])))
    p.append("<section><h2>Our modules</h2><p>%d of the %d modules are ours. Together: entities %s, microflows %s, nanoflows %s, workflows %s, pages %s.</p>%s"
             "<p><small>Uses / used by: how many of our other modules. Inside: the share of this module's references that stay in it. Unused: "
             "nothing in the model uses it, Java and page URLs not looked at; the names are in inventory.json.</small></p></section>" % (
                 len(own), t["modules"], n(t["entities_own"]), n(t["microflows_own"]), n(t["nanoflows_own"]), n(t["workflows_own"]), n(t["pages_own"]), mods("own")))
    p.append("<section><h2>Which module depends on which</h2>")
    if not own:
        p.append("<p>The app has no module of its own.</p>")
    else:
        dim = sorted(x["module"] for x in deps["not_read"] if x["part"] == "used-by")
        sure = "" if not lost else " <span class='nr'>At least: what %s depends on could not be read.</span>" % e(", ".join(sorted(lost)))
        sure += "" if not dim else " <span class='nr'>At least: uses of %s that stand only in expressions could not be read.</span>" % e(", ".join(dim))
        p.append("<p>%d dependencies between our modules, %d pairs that depend on each other both ways.%s</p>" % (len(by), len(deps["bidirectional_pairs"]), sure))
        for g in deps["tangles"]["list"]:
            p.append("<p><b>Tangle of %d of %d modules:</b> %s. Each of them reaches all the others, so none can be moved, tested or replaced alone.</p>" % (
                len(g), len(own), e(", ".join(g))))
        if not deps["tangles"]["list"] and by and not lost and not dim:
            p.append("<p>No tangles: the modules have an order.</p>")
        if len(own) <= 30:
            rows = []
            for a in own:
                r = [e(a)]
                for b in own:
                    x = by.get((a, b))
                    r.append("<span class='self'>·</span>" if a == b else "<span class='nr'>?</span>" if a in lost and not x else "" if not x else
                             "<span title='%s'%s>%s%d</span>" % (e(", ".join("%s %d" % k for k in sorted(x["kinds"].items())) or "kinds not read"),
                                                                 " class='hot'" if (b, a) in by else "", "~" if "expression" in x["kinds"] else "", x["edges"]))
                rows.append(r)
            p.append(table(["from the row to the column"] + ["<span class='up'>%s</span>" % e(b) for b in own], rows))
            p.append("<p><small>References from the row's module to the column's. Coloured: the other one points back. ~: only in expressions or XPath. Point at a number for the kinds.</small></p>")
        p.append("<details><summary>All dependencies with their kinds</summary>%s</details>" % table(["From", "To", "References", "Kinds"], [
            [e(x["from"]), e(x["to"]), x["edges"], e(", ".join("%s %d" % k for k in sorted(x["kinds"].items(), key=lambda k: -k[1])) or "not read")] for x in deps["edges"]], "l"))
        p.append("<p><a href='app-layer-map.html'>The order the modules stack in</a>, and the dependencies that break it.</p>")
    p.append("</section><section><h2>Modules that are not ours</h2><p>Marketplace modules and the platform's own System. Counted, not judged.</p>%s" % mods("other"))
    if deps["edges_from_others"]:
        p.append("<p>These point into our modules. A module from elsewhere does not do that by itself: somebody changed it, or it is ours after all (<code>--ours</code>). %s</p>" % e(
            "; ".join("%s to %s, %d" % (x["from"], x["to"], x["edges"]) for x in deps["edges_from_others"])))
    p.append("</section>")
    if inv["scheduled_events"]:
        p.append("<section><h2>Scheduled events</h2>%s</section>" % table(["Event", "Microflow", ""], [
            [e(s["QualifiedName"]), e(s["Microflow"] or "none"), "on" if s["Enabled"] else "off"] for s in inv["scheduled_events"]], "l"))
    p.append("<section><h2>What this map cannot see</h2><p>Java and JavaScript code, names built at run time, OQL text, pages opened by their URL, and other apps that call "
             "this one. For the uses inside expressions only our own modules were asked. How to read it: <code>skills/module-dependencies.md</code> in the toolkit.</p></section>")
    return "<!doctype html><html lang='en'><head><meta charset='utf-8'><meta name='viewport' content='width=device-width,initial-scale=1'><title>App map: %s</title><style>%s</style></head><body><main>%s</main></body></html>\n" % (
        e(man["mpr"]), CSS, "\n".join(p))


def write(path, text):
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def cmd_map(mpr, facts_dir, out, not_ours, added):
    not_ours, added = ([x.strip() for x in v.split(",") if x.strip()] for v in (not_ours, added))
    if any(not x.replace("_", "a").isalnum() for x in not_ours + added) or set(not_ours) & set(added):
        die("--ours and --not-ours take module names with commas between them, each name once")
    snap = units(mpr)  # before the reading: a save meanwhile shows up as a change
    cli = Cli(mpr, added)
    try:
        inv, deps = facts(collect(cli), not_ours, added)
    except FORM_ERRORS as e:
        die("the CLI answered in a form this script does not know (%s: %s); no map made. Another CLI version? Tell the toolkit: bin/file-bugs.sh" % (type(e).__name__, e))
    version = "a recorded answer"
    if not os.environ.get("MXTK_APPMAP_REPLAY"):
        r = subprocess.run([os.environ["MXTK_APPMAP_CLI"], "--version"], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
        version = ([x for x in r.stdout.decode("utf-8", "replace").splitlines() if "endix" in x] or ["Mendix CLI, version unknown"])[0].split(" (")[0]
    lost, asked = {}, {"inventory": len(inv["modules"]), "edges": len(inv["modules"]), "kinds": len(deps["scope"]["own_modules"])}
    asked["used-by"] = asked["unused"] = asked["kinds"]
    for x in deps["not_read"]:
        lost.setdefault(x["part"], []).append(x["module"])

    def part(*names):
        gone = {p: lost[p] for p in names if p in lost}
        return {"status": "fault" if any(len(v) == asked.get(p) for p, v in gone.items()) else "partial" if gone else "pass", "not_read": gone}
    man = {"schema": "app-map/1", "generated": datetime.datetime.now().astimezone().isoformat(timespec="seconds"), "mpr": os.path.basename(mpr), "cli": version,
           "cli_runs": cli.runs, "complete": not deps["not_read"] and not deps["checks"], "not_ours": not_ours, "ours": added,
           "sections": {"inventory": part("inventory", "unused", "protected"), "dependencies": part("edges", "kinds", "used-by", "cycles", "protected")}, "units": snap}
    if deps["checks"]:
        man["sections"]["dependencies"].update(status="fault", checks=deps["checks"])
    shown = page(inv, deps, man)
    for name, data in (("inventory", inv), ("dependencies", deps), ("manifest", man)):
        write(os.path.join(facts_dir, name + ".json"), json.dumps(data, indent=1, sort_keys=True, ensure_ascii=False) + "\n")
    write(out, shown)
    for x in deps["not_read"]:
        sys.stderr.write("NOT READ  %s of %s: %s\n" % (x["part"], x["module"], x["why"]))
    for x in deps["checks"]:
        sys.stderr.write("DISAGREES %s\n" % x)
    t, c = inv["totals"], deps["counts"]
    say = lambda x: "?" if x is None else x
    print("app-map: %d modules, %d ours: entities %s, microflows %s, nanoflows %s, workflows %s, pages %s; dependencies %s%d, pairs both ways %d, largest tangle %d%s" % (
        t["modules"], t["modules_own"], say(t["entities_own"]), say(t["microflows_own"]), say(t["nanoflows_own"]), say(t["workflows_own"]), say(t["pages_own"]),
        "at least " if "edges" in lost or "used-by" in lost else "", c["own_edges"], c["bidirectional_pairs"], c["largest_tangle"],
        "" if man["complete"] else "; NOT COMPLETE, see the page"))
    return 0 if man["complete"] else 3


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")
        sys.stderr.reconfigure(encoding="utf-8", newline="\n")
    if sys.argv[1:2] == ["freshness"]:
        sys.exit(freshness(sys.argv[2], sys.argv[3]))
    sys.exit(cmd_map(*sys.argv[2:7]))
