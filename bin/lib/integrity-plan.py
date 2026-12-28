#!/usr/bin/env python3
"""integrity-plan.py — the denominator of the Stage 6 integrity pack (skills/data-integrity-pack.md).

Called by bin/integrity-plan.sh, which finds the BRDs (bin/lib/discover-brds.sh) and the package.

Two inputs, both generic:
  1. the BRDs' `businessInvariants` (skills/brd-generation.md) — the rules the business relies on;
  2. the built app's client operations: `model/operations.json` + `web/dist/pages/*.js` of a
     Mendix 10/11 deployment or release package. Every microflow a page can call is listed there
     with its parameter entities and allowed roles, and the page bundle names the widget
     (button) that calls it. That is "the microflows behind buttons", read without the MPR.

Output: plan.json — write actions found (each with the cases it owes), invariants listed, and
the conflicting-rule decisions still open. Exit 0 ok, 1 a BRD needs a fix or a decision
(printed as `BRD:` / `DECISION NEEDED:` lines), 2 usage / unreadable input.
"""
import json, os, re, sys, zipfile

KINDS = {"bound", "unique", "conservation", "ownership", "final-state", "custom"}
RACE_KINDS = {"bound", "unique", "conservation"}
# Marketplace / platform modules whose operations are not the app's own write actions.
SKIP_MODULES = {"System", "Administration", "FeedbackModule", "Atlas_Core", "Atlas_Web_Content",
                "DataWidgets", "NanoflowCommons", "WebActions", "Encryption", "CommunityCommons"}
SET_RX = re.compile(r"\bsets?\s+(?:each\s+|the\s+|every\s+)?([a-z][a-z ]{1,30}?)\s+to\b", re.I)
MOVE_RX = re.compile(r"\b(add|adds|subtract|signed|deduct|move|moves|increase|decrease|ship|ships|receive|posts?)\b", re.I)


def die(msg):
    print("integrity-plan: " + msg, file=sys.stderr)
    sys.exit(2)


class Package:
    """Reads operations.json and the page bundles from a deployment dir or a release zip."""

    def __init__(self, path):
        self.path = path
        self.zip = None
        self.prefix = None
        if os.path.isfile(path) and zipfile.is_zipfile(path):
            self.zip = zipfile.ZipFile(path)
            names = self.zip.namelist()
            hit = [n for n in names if n.endswith("model/operations.json")]
            if not hit:
                die("%s has no model/operations.json (not a Mendix 10/11 package?)" % path)
            self.prefix = hit[0][: -len("model/operations.json")]
        else:
            for p in ("", "app/", "deployment/", "app/deployment/"):
                if os.path.isfile(os.path.join(path, p, "model/operations.json")):
                    self.prefix = os.path.join(path, p)
                    break
            if self.prefix is None:
                die("no model/operations.json under %s (build the app first: mendix-gate.sh build)" % path)

    def read(self, rel):
        if self.zip:
            return self.zip.read(self.prefix + rel).decode("utf-8", "replace")
        with open(os.path.join(self.prefix, rel), encoding="utf-8", errors="replace") as f:
            return f.read()

    def pages(self):
        if self.zip:
            pre = self.prefix + "web/dist/pages/"
            return [n[len(self.prefix):] for n in self.zip.namelist() if n.startswith(pre) and n.endswith(".js")]
        d = os.path.join(self.prefix, "web/dist/pages")
        return ["web/dist/pages/" + f for f in sorted(os.listdir(d)) if f.endswith(".js")] if os.path.isdir(d) else []


def widget_map(pkg):
    """operationId -> ["Module.Page.widget", ...] from the page bundles."""
    out = {}
    wid = re.compile(r'"p\.([A-Za-z0-9_]+\.[A-Za-z0-9_]+)\.([A-Za-z0-9_]+)"')
    for rel in pkg.pages():
        txt = pkg.read(rel)
        for m in re.finditer(r'operationId:"([^"]+)"', txt):
            a = wid.search(txt, m.end(), m.end() + 4000)
            if a:
                out.setdefault(m.group(1), set()).add(a.group(1) + "." + a.group(2))
    return out


def page_list(pkg, own, ops):
    """The app's own pages, for the `page` case (opening a page changes no data): name, the parameters it needs
    (`parameters` export of the bundle: $Booking:{kind:"object"}), some of its widgets (did it render), and the
    microflows it runs as a data source."""
    srcs = {}
    for o in ops:
        c = o.get("constants") or {}
        if o.get("operationType") == "retrieveByMicroflow" and c.get("PageName"):
            srcs.setdefault(c["PageName"], set()).add(c.get("MicroflowName") or "?")
    out = []
    for rel in pkg.pages():
        name = rel.rsplit("/", 1)[-1][:-3]
        if name.count(".") != 1 or not own(name.split(".")[0]):
            continue
        txt = pkg.read(rel)
        out.append({"page": name, "params": sorted(set(re.findall(r'\$([A-Za-z_]\w*):\{kind:"', txt))),
                    "widgets": sorted(set(re.findall(r'\$widgetId:"p\.%s\.(\w+)"' % re.escape(name), txt)))[:40],
                    "sources": sorted(srcs.get(name, ()))})
    return out


def norm_action(a):
    if isinstance(a, str):
        return {"action": a, "effect": "change"}
    if isinstance(a, dict) and a.get("action"):
        return {"action": a["action"], "effect": a.get("effect", "change")}
    return None


def main(argv):
    out, pkg_path, brds, brd_only, root = None, None, [], False, None
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--out":
            out = argv[i + 1]; i += 2
        elif a == "--package":
            pkg_path = argv[i + 1]; i += 2
        elif a == "--root":
            root = argv[i + 1]; i += 2
        elif a == "--brd-only":
            brd_only = True; i += 1
        else:
            brds.append(a); i += 1

    problems, decisions, advisories = [], [], []
    invariants, modules, brd_mfs = [], set(), []
    for f in brds:
        try:
            d = json.load(open(f, encoding="utf-8"))
        except Exception as e:  # a broken BRD is a BRD problem, not a crash
            problems.append("%s: unreadable JSON (%s)" % (os.path.basename(f), e)); continue
        if not isinstance(d, dict):
            continue
        for m in d.get("modules") or []:
            if isinstance(m, str):
                modules.add(m)
        for mf in d.get("microflows") or []:
            if isinstance(mf, dict) and mf.get("name"):
                brd_mfs.append((os.path.basename(f), mf))
        for inv in d.get("businessInvariants") or []:
            if not isinstance(inv, dict):
                problems.append("%s: businessInvariants entry is not an object" % os.path.basename(f)); continue
            iid = inv.get("id") or "?"
            where = "%s %s" % (os.path.basename(f), iid)
            kind = inv.get("kind")
            acts = [x for x in (norm_action(a) for a in inv.get("writeActions") or []) if x]
            if not inv.get("id") or not inv.get("rule"):
                problems.append("%s: an invariant needs id and rule" % where)
            if kind not in KINDS:
                problems.append("%s: kind %r is not one of %s" % (where, kind, ", ".join(sorted(KINDS))))
            if not inv.get("entity"):
                problems.append("%s: names no entity (Module.Entity)" % where)
            if not acts:
                problems.append("%s: names no write action that can break it (writeActions)" % where)
            if kind == "ownership" and not inv.get("ownerAttribute"):
                problems.append("%s: ownership rule names no ownerAttribute (the association or attribute that says who owns the record)" % where)
            if kind == "final-state" and not inv.get("finalStates"):
                problems.append("%s: final-state rule names no finalStates" % where)
            if kind == "bound" and not inv.get("attribute"):
                problems.append("%s: bound rule names no attribute" % where)
            effects = {a["effect"] for a in acts}
            if "set" in effects and effects - {"set"} and not inv.get("decision"):
                setters = [a["action"] for a in acts if a["effect"] == "set"]
                movers = [a["action"] for a in acts if a["effect"] != "set"]
                decisions.append("%s: %s SETS %s absolutely while %s move it: decide what happens to a movement made between the read and the set (apply the difference counted − system-at-count, or block movement while open), record it in PROJECT.md and cite it as \"decision\""
                                 % (where, ", ".join(setters), inv.get("attribute") or inv.get("entity"), ", ".join(movers)))
            invariants.append({"id": iid, "rule": inv.get("rule"), "kind": kind, "entity": inv.get("entity"),
                               "attribute": inv.get("attribute"), "min": inv.get("min"), "max": inv.get("max"),
                               "where": inv.get("where"), "per": inv.get("per"),
                               "ownerAttribute": inv.get("ownerAttribute"), "ownerRoles": inv.get("ownerRoles") or [],
                               "finalStates": inv.get("finalStates") or [], "writeActions": acts,
                               "decision": inv.get("decision"), "brd": os.path.basename(f)})

    # The conflicting-rule prompt, also when nobody wrote an invariant yet: a microflow that SETS a
    # value ("set stock to counted") while another microflow MOVES the same noun. Advisory: the
    # wording is the BRD author's, so this asks, it never decides.
    covered_setters = {a["action"].split(".")[-1] for inv in invariants for a in inv["writeActions"] if a["effect"] == "set"}
    for bf, mf in brd_mfs:
        text = " ".join(str(mf.get(k) or "") for k in ("purpose", "pattern")) + " " + " ".join(map(str, mf.get("validations") or []))
        m = SET_RX.search(text)
        if not m or mf["name"] in covered_setters:
            continue
        noun = m.group(1).strip().split()[0].lower()
        if len(noun) < 3:
            continue
        movers = []
        for bf2, mf2 in brd_mfs:
            if mf2 is mf:
                continue
            t2 = " ".join(str(mf2.get(k) or "") for k in ("purpose", "pattern"))
            if noun in t2.lower() and MOVE_RX.search(t2) and not SET_RX.search(t2):
                movers.append(mf2["name"])
        if movers:
            advisories.append("%s %s: \"%s\" sets %s absolutely while %s move it — write a businessInvariants rule with effect \"set\" and \"delta\" and record the decision"
                              % (bf, mf["name"], m.group(0).strip(), noun, ", ".join(sorted(set(movers))[:4])))

    actions, opindex, page_rows = [], {}, []
    if not brd_only:
        if not pkg_path:
            die("no package: pass --package <app.zip|deployment dir> (bin/mendix-gate.sh build release --keep prints one)")
        pkg = Package(pkg_path)
        try:
            ops = json.loads(pkg.read("model/operations.json"))
        except Exception as e:
            die("operations.json unreadable: %s" % e)
        wmap = widget_map(pkg)
        # Every client operation, so the runner can name a captured request and read the lists
        # (parameterless retrieves) that make its data snapshot.
        for o in ops:
            c = o.get("constants") or {}
            opindex[o.get("operationId")] = {"t": o.get("operationType"),
                "name": c.get("MicroflowName") or ("%s:%s" % (o.get("operationType"), ((o.get("parameters") or {}).get("Objects") or [""])[0].strip("[]"))),
                "params": {k: (v[0] if isinstance(v, list) and v else str(v)) for k, v in (o.get("parameters") or {}).items()},
                "widget": c.get("WidgetName") or ",".join(sorted(wmap.get(o.get("operationId"), ()))),
                "roles": sorted({r for rs in o.get("allowedUserRoleSets") or [] for r in rs})}
        own = lambda mod: (mod in modules) if modules else (mod not in SKIP_MODULES)
        page_rows = page_list(pkg, own, ops)
        by_name = {}
        for o in ops:
            t = o.get("operationType")
            if t == "callMicroflow":
                name = (o.get("constants") or {}).get("MicroflowName") or ""
                params = {k: (v[0] if isinstance(v, list) and v else str(v)) for k, v in (o.get("parameters") or {}).items()}
            elif t in ("commit", "delete"):
                objs = (o.get("parameters") or {}).get("Objects") or []
                ent = (objs[0] if objs else "").strip("[]")
                name = "%s:%s" % (t, ent)
                params = {"Objects": ent}
            else:
                continue
            mod = name.split(":")[-1].split(".")[0]
            if not name or not own(mod):
                continue
            a = by_name.setdefault(name, {"action": name, "type": t, "params": params, "opIds": [], "roles": set(), "widgets": set()})
            a["opIds"].append(o.get("operationId"))
            for rs in o.get("allowedUserRoleSets") or []:
                a["roles"].update(rs)
            a["widgets"].update(wmap.get(o.get("operationId"), ()))
        race_acts = {x["action"] for inv in invariants if inv["kind"] in RACE_KINDS for x in inv["writeActions"]}
        own_roles = {}
        for inv in invariants:
            if inv["kind"] == "ownership":
                own_roles.setdefault(inv["entity"], set()).update(inv["ownerRoles"] or ["*"])
        for name in sorted(by_name):
            a = by_name[name]
            ents = set(a["params"].values())
            cases = ["replay"] if a["params"] else ["open"]
            if name in race_acts:
                cases.append("race")
            # owner: another user of the owner role replays it; owed where an owner role can call it.
            if any(e in own_roles and ("*" in own_roles[e] or own_roles[e] & a["roles"]) for e in ents):
                cases.append("owner")
            a["cases"] = cases
            a["roles"] = sorted(a["roles"]); a["widgets"] = sorted(a["widgets"])
            actions.append(a)
        known = set(by_name)
        for inv in invariants:
            for x in inv["writeActions"]:
                if x["action"] not in known:
                    problems.append("%s %s: write action %s is not a microflow any page calls in this package (renamed? or not built yet)" % (inv["brd"], inv["id"], x["action"]))

    # Never an absolute path in a file a project may commit: project-relative, or the bare name for a package
    # outside the project (mendix-gate.sh leaves it in a temp dir).
    pkg_rel = None
    if pkg_path:
        ap = os.path.abspath(pkg_path); rp = os.path.abspath(root) if root else None
        pkg_rel = os.path.relpath(ap, rp) if rp and (ap + os.sep).startswith(rp + os.sep) else os.path.basename(ap)
    plan = {"generated_by": "bin/integrity-plan.sh", "package": pkg_rel,
            "brds": [os.path.basename(b) for b in brds], "modules": sorted(modules),
            "writeActions": actions, "pages": page_rows, "invariants": invariants,
            "decisionsNeeded": decisions, "advisories": advisories, "brdProblems": problems,
            "skipModules": sorted(SKIP_MODULES), "operations": opindex}
    if out:
        os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
        with open(out, "w", encoding="utf-8") as f:
            json.dump(plan, f, indent=1)
    owed = sum(len(a["cases"]) for a in actions)
    print("integrity-plan: %d write action(s) found, %d case(s) owed; %d invariant(s) listed from %d BRD(s)%s"
          % (len(actions), owed, len(invariants), len(brds), (" -> " + out) if out else ""))
    if page_rows:
        print("integrity-plan: %d page(s) to open per role, %d of them need an object, %d run a microflow as a data source"
              % (len(page_rows), len([p for p in page_rows if p["params"]]), len([p for p in page_rows if p["sources"]])))
    if not invariants:
        print("BRD: no businessInvariants in any BRD — Stage 2 owes the rules the business relies on (skills/brd-generation.md)")
    for p in problems:
        print("BRD: " + p)
    for d in decisions:
        print("DECISION NEEDED: " + d)
    for a in advisories:
        print("CONFLICTING RULE?: " + a)
    return 1 if (problems or decisions or not invariants) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
