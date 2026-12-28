"""contract-check.py — the engine behind bin/contract-check.sh. Read that file's header first.

One read-only CLI run per app (`script run --dry-run`, on the SAVED model, so a running MCP server does not block it).
Shapes are compared as {path: type}, in the notation the mappings use: (Object)|lines|(Object)|qty.
"""
import base64
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request

READ = ("(list (map service-view (documents 'PublishedRestService)) (map service-view (documents 'JsonStructure)) "
        "(map service-view (documents 'ImportMapping)) (map service-view (documents 'ExportMapping)) "
        "(map constant-view (documents 'Constant)) (map qualified-name (documents 'PublishedODataService2)) "
        "(map qualified-name (documents 'BusinessEventService)))")
METHODS = ("get", "post", "put", "patch", "delete", "head", "options")
DATE = re.compile(r"^\d{4}-\d\d-\d\d(T\d\d:\d\d(:\d\d(\.\d+)?)?(Z|[+-]\d\d:?\d\d)?)?$")


def die(msg):
    sys.stderr.write("contract-check: %s\n" % msg)
    sys.exit(2)


# --- Scheme data ----------------------------------------------------------------------------

TOK = re.compile(r'\s*(?:(\()|(\))|"((?:[^"\\]|\\.)*)"|([^\s()"]+))', re.S)
ESC = {"n": "\n", "r": "\r", "t": "\t"}


class Str(str):
    """a Scheme string, told apart from a symbol"""


def unescape(s):
    return re.sub(r"\\(x([0-9a-fA-F]+);|.)", lambda m: chr(int(m.group(2), 16)) if m.group(2) else ESC.get(m.group(1), m.group(1)), s, flags=re.S)


def sexpr(text):
    stack, i = [[]], 0
    while True:
        m = TOK.match(text, i)
        if not m:
            break
        i = m.end()
        if m.group(1):
            stack.append([])
        elif m.group(2):
            if len(stack) < 2:
                raise ValueError("unbalanced )")
            done = stack.pop()
            stack[-1].append(done)
        elif m.group(3) is not None:
            stack[-1].append(Str(unescape(m.group(3))))
        else:
            stack[-1].append(m.group(4))
    if len(stack) != 1 or text[i:].strip():
        raise ValueError("cut or unbalanced answer")
    return stack[0]


def clause(form, name):
    for x in form:
        if isinstance(x, list) and x and x[0] == name:
            return x
    return None


# --- shapes ---------------------------------------------------------------------------------

def shape(v, path="(Object)", out=None):
    out = {} if out is None else out
    if isinstance(v, dict):
        for k, x in v.items():
            p = path + "|" + k
            if isinstance(x, dict):
                out[p] = "Object"
                shape(x, p, out)
            elif isinstance(x, list):
                out[p] = "Array"
                for item in x:
                    if isinstance(item, (dict, list)):
                        shape(item, p + "|(Object)", out)
                    else:
                        out[p + "|(Object)"] = kind(item)
            else:
                out[p] = kind(x)
    elif isinstance(v, list):
        for item in v:
            shape(item, path + "|(Object)", out)
    return out


def kind(x):
    if x is None:
        return "Null"
    if isinstance(x, bool):
        return "Boolean"
    if isinstance(x, int):
        return "Integer"
    if isinstance(x, float):
        return "Decimal"
    return "DateTime" if DATE.match(x) else "String"


def nice(path):
    return path.replace("(Object)|", "").replace("|", ".")


def template(path):  # /orders/{Id} and /orders/{Number} are one route
    return re.sub(r"\{[^}]*\}", "{}", "/" + path.strip("/"))


# --- contract files -------------------------------------------------------------------------

def parse_contract(text, name):
    try:
        d = json.loads(text)
    except ValueError as e:
        die("%s: not JSON: %s" % (name, e))
    info = d.get("info", {})
    servers = d.get("servers") or [{}]
    c = {"name": name, "version": str(info.get("version", "")), "publisher": info.get("x-publisher"),
         "consumers": info.get("x-consumers") or [], "said": isinstance(info.get("x-consumers"), list), "ops": {},
         "location": re.sub(r"^https?://[^/]+", "", servers[0].get("url", "")).strip("/")}
    for path, item in d.get("paths", {}).items():
        for m, o in item.items():
            if m not in METHODS:
                continue
            body = ((o.get("responses", {}).get("200") or {}).get("content", {}).get("application/json") or {})
            c["ops"][(m, template(path))] = {
                "id": o.get("operationId", ""), "path": path, "structure": o.get("x-json-structure", ""),
                "example": body.get("example"), "request": "requestBody" in o,
                "required": sorted(p.get("name", "") for p in item.get("parameters", []) + o.get("parameters", [])
                                   if p.get("required") and p.get("in") != "path")}
    return c


def validate(c):
    miss = [k for k in ("version", "publisher", "location") if not c[k]]
    if miss:
        die("%s: no %s (info.version, info.x-publisher, servers[0].url)" % (c["name"], ", ".join(miss)))
    if not c["ops"]:
        die("%s: no operation under paths" % c["name"])
    for o in c["ops"].values():
        if o["example"] is not None:
            nulls = [nice(p) for p, t in shape(o["example"]).items() if t == "Null"]
            if nulls:
                die("%s %s: null in the example (%s): give a typed sample" % (c["name"], o["id"], ", ".join(nulls)))
            if not o["structure"]:
                die("%s %s: no x-json-structure" % (c["name"], o["id"]))


def load_contract(path):
    try:
        with open(path, encoding="utf-8") as f:
            c = parse_contract(f.read(), os.path.basename(path))
    except OSError as e:
        die("cannot read %s: %s" % (path, e))
    validate(c)
    return c


def find_op(c, op_id):
    for o in c["ops"].values():
        if o["id"] == op_id:
            if o["example"] is None:
                die("%s %s: no 200 application/json example" % (c["name"], op_id))
            return o
    die("%s: no operation %s (it has: %s)" % (c["name"], op_id, ", ".join(o["id"] for o in c["ops"].values())))


# --- form, live -----------------------------------------------------------------------------

def cmd_form(args):
    renew = "--set" in args
    args = [a for a in args if a != "--set"]
    if len(args) != 3:
        die("usage: form <contract> <operationId> <Module> [--set]")
    o = find_op(load_contract(args[0]), args[1])
    text = json.dumps(o["example"], indent=2, ensure_ascii=False).replace("\\", "\\\\").replace('"', '\\"')
    print(";; from %s, %s: change the contract file, not this text" % (os.path.basename(args[0]), args[1]))
    if renew:
        print("(set-json-snippet! '%s.%s \"%s\")" % (args[2], o["structure"], text))
    else:
        print("(create-json-structure! '%s '%s \"%s\")" % (args[2], o["structure"], text))
    return 0


def compare(want, have):
    """-> missing, differing, extra (lists of text)"""
    miss = [nice(p) for p in want if p not in have]
    diff = ["%s is %s, contract says %s" % (nice(p), have[p], t) for p, t in want.items() if p in have and have[p] != t]
    return miss, diff, [nice(p) for p in have if p not in want]


def cmd_live(args):
    if len(args) != 3:
        die("usage: live <contract> <operationId> <url>")
    want = shape(find_op(load_contract(args[0]), args[1])["example"])
    req = urllib.request.Request(args[2], headers={"Accept": "application/json"})
    user = os.environ.get("CONTRACT_USER")
    if user:
        raw = "%s:%s" % (user, os.environ.get("CONTRACT_PASSWORD", ""))
        req.add_header("Authorization", "Basic " + base64.b64encode(raw.encode("utf-8")).decode("ascii"))
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            status, body = r.status, r.read().decode("utf-8")
    except urllib.error.HTTPError as e:
        die("%s answered %d%s" % (args[2], e.code, " (sign-in: CONTRACT_USER, CONTRACT_PASSWORD)" if e.code == 401 else ""))
    except (OSError, ValueError) as e:
        die("%s: %s" % (args[2], e))
    try:
        have = shape(json.loads(body))
    except ValueError:
        print("BROKEN     the answer (%d) is not JSON" % status)
        return 1
    miss, diff, extra = compare(want, have)
    for m in miss:
        print("BROKEN     %s is not in the answer (never set, or empty on this record: an export mapping leaves it out)" % m)
    for d in diff:
        print("BROKEN     %s" % d)
    for x in extra:
        print("UNLISTED   %s is sent and not in the contract" % x)
    print("live: %d of %d fields as the contract says" % (len(want) - len(miss) - len(diff), len(want)))
    return 1 if miss or diff else 0


# --- check ----------------------------------------------------------------------------------

def read_registry(path):
    if not os.path.isfile(path):
        die("no system registry at %s (--registry FILE or MXTK_SYSTEM_REGISTRY)" % path)
    base, apps = os.path.dirname(os.path.abspath(path)), {}
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            line = line.rstrip("\r\n")
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            cols = [c.strip() for c in line.split("\t")]
            if len(cols) < 3 or cols[2] not in ("publisher", "consumer", "both"):
                die("%s:%d: want name<TAB>path<TAB>publisher|consumer|both[<TAB>url]" % (path, n))
            if cols[0] in apps:
                die("%s:%d: app %s listed twice" % (path, n, cols[0]))
            apps[cols[0]] = os.path.normpath(os.path.join(base, cols[1]))
    if not apps:
        die("registry %s lists no app" % path)
    return base, apps


def find_mpr(p):
    if os.path.isfile(p) and p.lower().endswith(".mpr"):
        return p
    for d in (p, os.path.join(p, "app")):
        if os.path.isdir(d):
            found = sorted(x for x in os.listdir(d) if x.lower().endswith(".mpr"))
            if len(found) == 1:
                return os.path.join(d, found[0])
            if found:
                die("%s holds %d models: name the .mpr in the registry" % (d, len(found)))
    return None


def read_app(name, path):
    replay = os.environ.get("MXTK_CONTRACT_REPLAY")
    if replay:
        try:
            with open(os.path.join(replay, name + ".out"), encoding="utf-8") as f:
                out = f.read()
        except OSError as e:
            die("%s" % e)
    else:
        mpr = find_mpr(path)
        if not mpr:
            die("app %s: no .mpr in %s or its app/ folder" % (name, path))
        argv = [os.environ["MXTK_CONTRACT_CLI"]] + os.environ["MXTK_CONTRACT_RUN"].split() + [
            mpr, "--dry-run", "--value", "--output-limit", "20000000", "-e", READ]
        try:
            r = subprocess.run(argv, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=600,
                               env=dict(os.environ, NO_COLOR="1"))
        except (OSError, subprocess.TimeoutExpired) as e:
            die("app %s: %s" % (name, e))
        out = r.stdout.decode("utf-8", "replace")
        if r.returncode != 0:
            die("app %s: the CLI answered exit %d: %s" % (name, r.returncode, r.stderr.decode("utf-8", "replace").strip()[-600:]))
    try:
        v = sexpr(out)
        rest, structs, imps, exps, consts, odata, events = v[0]
    except (ValueError, IndexError) as e:
        die("app %s: answer not understood (%s): another CLI version, or cut" % (name, e))
    app = {"services": {}, "structures": {}, "constants": [], "other": len(odata) + len(events)}
    for s in rest:
        ops = {}
        for res in s:
            if isinstance(res, list) and res and res[0] == "resource":
                for o in res:
                    if isinstance(o, list) and o and o[0] == "operation":
                        ops[(o[1].lower(), template(res[1] + "/" + o[2]))] = o[3]
        loc = (clause(s, "location") or ["", ""])[1].strip("/")
        app["services"][loc] = {"name": s[1], "version": (clause(s, "version") or ["", "?"])[1], "ops": ops}
    for s in structs:
        snip = clause(s, "snippet")
        try:
            sh = shape(json.loads(snip[1])) if snip else {}
        except ValueError:
            sh = None
        app["structures"].setdefault(s[1].split(".")[-1], []).append({"name": s[1], "shape": sh, "maps": []})
    for m in imps + exps:
        st = clause(m, "structure")
        for lst in app["structures"].values():
            for s in lst:
                if st and s["name"] == st[1]:
                    s["maps"].append({"name": m[1], "kind": m[0], "paths": paths_of(m), "callers": (clause(m, "called-by") or [""])[1:]})
    for c in consts:
        app["constants"].append(" ".join(x for x in flat(c) if isinstance(x, Str)))
    return app


def flat(x):
    for y in x:
        if isinstance(y, list):
            for z in flat(y):
                yield z
        else:
            yield y


def paths_of(form):
    out = set()
    for x in form:
        if isinstance(x, list):
            if len(x) == 2 and x[0] == "path" and isinstance(x[1], Str):
                out.add(str(x[1]))
            out |= paths_of(x)
    return out


def git(cwd, *args):
    r = subprocess.run(["git", "-C", cwd] + list(args), stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    return r.stdout.decode("utf-8", "replace") if r.returncode == 0 else None


def major(v):
    return v.lstrip("v").split(".")[0]


def baseline_rows(d, contracts, rev):
    """-> rows, number compared, reason when nothing could be compared"""
    listed = git(d, "ls-tree", "--name-only", rev, "./")
    if listed is None:
        return [], 0, "no git baseline %s" % rev
    rows, n = [], 0
    now = {c["name"]: c for c in contracts}
    for f in [x for x in listed.splitlines() if x.endswith(".openapi.json")]:
        old = parse_contract(git(d, "show", "%s:./%s" % (rev, f)) or "", f)
        n += 1
        new = now.get(f)
        if new is None:
            rows.append(("VIOLATION" if old["consumers"] else "ADDITIVE", "%s removed%s" % (
                f, "; it still named consumer(s) %s" % ", ".join(old["consumers"]) if old["consumers"] else ", it had no consumer")))
            continue
        brk = []
        if old["location"] != new["location"]:
            brk.append("location %s -> %s" % (old["location"], new["location"]))
        for k, o in old["ops"].items():
            if k not in new["ops"]:
                brk.append("%s %s removed" % (k[0], o["path"]))
                continue
            w = new["ops"][k]
            miss, diff, extra = compare(shape(o["example"]), shape(w["example"]))
            brk += ["%s: %s removed" % (o["id"], m) for m in miss]
            brk += ["%s: %s was another type: %s" % (o["id"], x.split(" is ")[0], x.split(" is ")[1].replace("contract says", "was")) for x in diff]
            brk += ["%s: parameter %s became required" % (o["id"], p) for p in w["required"] if p not in o["required"]]
            rows += [("ADDITIVE", "%s %s: %s added" % (f, o["id"], x)) for x in extra]
        rows += [("ADDITIVE", "%s: %s %s added" % (f, k[0], o["path"])) for k, o in new["ops"].items() if k not in old["ops"]]
        same = major(old["version"]) == major(new["version"])
        if not old["consumers"]:
            rows += [("ADDITIVE", "%s %s (no consumer yet, so free to change)" % (f, b)) for b in brk]
            continue
        for b in brk:
            rows.append(("VIOLATION", "%s %s, still version %s: publish it as a new major version beside this one" % (f, b, new["version"])
                         if same else "%s %s: this file was overwritten; keep the old version's file until it has 0 consumers" % (f, b)))
    return rows, n, ""


def holds(app, location):
    """does a constant default of this app hold the service's address? (v1 is not v10)"""
    return any(re.search(r"(?<![\w-])%s(?![\w-])" % re.escape(location), x) for x in app["constants"])


def check_side(c, app, name, publisher):
    """-> rows, 'ok' | 'bad' | 'open'"""
    rows, state = [], "ok"
    svc = app["services"].get(c["location"]) if publisher else None
    if publisher:
        if not svc:
            return [("NOT BUILT", "%s: %s serves nothing at %s" % (c["name"], name, c["location"]))], "open"
        if svc["version"] != c["version"]:
            rows.append(("BROKEN", "%s: %s says version %s, the contract %s" % (c["name"], svc["name"], svc["version"], c["version"])))
        for k, o in c["ops"].items():
            if k not in svc["ops"]:
                rows.append(("BROKEN", "%s: %s does not serve %s %s" % (c["name"], svc["name"], k[0], o["path"])))
        rows += [("UNLISTED", "%s: %s serves %s %s" % (c["name"], svc["name"], k[0], k[1])) for k in svc["ops"] if k not in c["ops"]]
    elif not holds(app, c["location"]):
        rows.append(("NOT CHECKED", "%s: no constant default of %s holds %s, so where it calls is not known" % (c["name"], name, c["location"])))
        state = "open"
    for o in c["ops"].values():
        if o["example"] is None:
            continue
        want = shape(o["example"])
        found = app["structures"].get(o["structure"], [])
        if not found:
            if publisher:
                rows.append(("BROKEN", "%s: %s has no JSON structure %s for %s" % (c["name"], name, o["structure"], o["id"])))
            else:
                rows.append(("NOT BUILT", "%s: %s has no JSON structure %s for %s" % (c["name"], name, o["structure"], o["id"])))
                state = "open"
            continue
        if len(found) > 1:
            rows.append(("BROKEN", "%s: %s has %d structures named %s: %s" % (c["name"], name, len(found), o["structure"], ", ".join(s["name"] for s in found))))
            continue
        s = found[0]
        if s["shape"] is None:
            rows.append(("BROKEN", "%s: the snippet of %s is not JSON" % (c["name"], s["name"])))
            continue
        miss, diff, extra = compare(want, s["shape"])
        rows += [("BROKEN", "%s: %s: %s" % (c["name"], s["name"], d)) for d in diff]
        if publisher:
            rows += [("BROKEN", "%s: %s lacks %s" % (c["name"], s["name"], m)) for m in miss]
            rows += [("UNLISTED", "%s: %s has %s" % (c["name"], s["name"], x)) for x in extra]
        else:
            rows += [("BROKEN", "%s: %s reads %s, which the contract does not have" % (c["name"], s["name"], x)) for x in extra]
            rows += [("STALE", "%s: %s does not know %s yet" % (c["name"], s["name"], m)) for m in miss]
        maps = [m for m in s["maps"] if m["kind"] == ("export-mapping" if publisher else "import-mapping")]
        used = [m for m in maps if m["callers"]]
        if not used:
            rows.append(("NOT BUILT", "%s: no flow of %s uses %s through a mapping" % (c["name"], name, s["name"])))
            state = "open"
        elif publisher:
            for m in used:
                gone = [nice(p) for p, t in want.items() if t not in ("Object", "Array") and p in s["shape"] and p not in m["paths"]]
                rows += [("BROKEN", "%s: %s never sends %s" % (c["name"], m["name"], g)) for g in gone]
        else:
            rows.append(("OK", "%s: %s is read by %s" % (c["name"], s["name"], ", ".join(x for m in used for x in m["callers"]))))
    if any(r[0] == "BROKEN" for r in rows):
        state = "bad"
    if publisher and state == "ok":
        rows.append(("OK", "%s: %s serves %d of %d operations" % (c["name"], svc["name"], len(c["ops"]), len(c["ops"]))))
    return rows, state


def cmd_check(args):
    registry, rev = os.environ.get("MXTK_SYSTEM_REGISTRY") or "system.tsv", "HEAD"
    while args:
        a = args.pop(0)
        if a in ("--registry", "--baseline") and args:
            if a == "--registry":
                registry = args.pop(0)
            else:
                rev = args.pop(0)
        else:
            die("unknown argument %s" % a)
    base, apps = read_registry(registry)
    d = os.path.join(base, "contracts")
    files = sorted(f for f in os.listdir(d) if f.endswith(".openapi.json")) if os.path.isdir(d) else []
    if not files:
        die("no contracts/*.openapi.json beside the registry: nothing to check")
    contracts = [load_contract(os.path.join(d, f)) for f in files]
    owner = {}
    for c in contracts:
        for o in c["ops"].values():
            for app in ([c["publisher"]] + c["consumers"]) if o["structure"] else []:
                first = owner.setdefault((app, o["structure"]), (c["name"], shape(o["example"])))
                if first[1] != shape(o["example"]):
                    die("%s and %s both name the structure %s in %s with different fields: give the new one its own x-json-structure"
                        % (first[0], c["name"], o["structure"], app))
    rows, compared, why = baseline_rows(d, contracts, rev)
    if why:
        rows.append(("NOT CHECKED", "breaking changes: %s" % why))
    models, sides, good, unknown = {}, 0, 0, []
    for c in contracts:
        for name, pub in [(c["publisher"], True)] + [(x, False) for x in c["consumers"]]:
            sides += 1
            if name not in apps:
                rows.append(("BROKEN", "%s names app %s, which the registry does not list" % (c["name"], name)))
                continue
            if name not in models:
                models[name] = read_app(name, apps[name])
            r, state = check_side(c, models[name], name, pub)
            rows += r
            good += state == "ok"
    for name in sorted(apps):
        if name not in models:
            unknown.append(name)
            models[name] = read_app(name, apps[name])
    for c in contracts:
        silent = [n for n in sorted(apps) if n != c["publisher"] and n not in c["consumers"] and holds(models[n], c["location"])]
        rows += [("NOT CHECKED", "%s: %s holds the address %s and is not named in info.x-consumers" % (c["name"], n, c["location"])) for n in silent]
        if not c["said"]:
            rows.append(("NOT CHECKED", "%s does not say who reads it (info.x-consumers)" % c["name"]))
        elif not c["consumers"] and not silent:
            rows.append(("OK", "%s: no reader named, no app holds its address" % c["name"]))
    for name in sorted(apps):
        locs = [c["location"] for c in contracts if c["publisher"] == name]
        rows += [("UNLISTED", "%s publishes %s at %s and no contract file names it" % (name, s["name"], loc))
                 for loc, s in sorted(models[name]["services"].items()) if loc not in locs]
        if models[name]["other"]:
            rows.append(("NOT CHECKED", "%s: %d OData or business event service(s), not read here" % (name, models[name]["other"])))
    order = ["VIOLATION", "BROKEN", "NOT BUILT", "NOT CHECKED", "STALE", "UNLISTED", "ADDITIVE", "OK"]
    for kind_, text in sorted(rows, key=lambda r: order.index(r[0])):
        print("%-11s %s" % (kind_, text))
    reqs = sum(o["request"] for c in contracts for o in c["ops"].values())
    bare = sum(o["example"] is None for c in contracts for o in c["ops"].values())
    print("contract-check: %d of %d app sides keep to %d contract(s); %d contract(s) compared with %s; %d app(s) read%s%s%s" % (
        good, sides, len(contracts), compared, rev, len(models),
        "; in no contract: %s" % ", ".join(unknown) if unknown else "",
        "; %d request bodies not compared" % reqs if reqs else "",
        "; %d operation(s) without a 200 example" % bare if bare else ""))
    kinds = {r[0] for r in rows}
    return 1 if kinds & {"VIOLATION", "BROKEN"} else 3 if kinds & {"NOT BUILT", "NOT CHECKED"} else 0


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")
    cmds = {"form": cmd_form, "live": cmd_live, "check": cmd_check}
    if len(sys.argv) < 2 or sys.argv[1] not in cmds:
        die("usage: form | check | live (bin/contract-check.sh --help)")
    return cmds[sys.argv[1]](sys.argv[2:])


sys.exit(main())
