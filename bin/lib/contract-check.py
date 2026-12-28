"""contract-check.py — the engine behind bin/contract-check.sh. Read that file's header first.

One read-only CLI run per app (`script run --dry-run`, on the SAVED model, so a running MCP server does not block it).
Shapes are compared as {path: type}, in the notation the structures and mappings use: (Object)|lines|(Object)|qty,
(Array)|(Object)|qty for a list at the top, tags|(Wrapper)|(Value) for a list of plain values.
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

def shape(v, path=None, out=None):
    """{path: type}. Items of a list share one path; a container at the top or in a list has no entry of its own, a list has"""
    out = {} if out is None else out
    if path is None:
        path = "(Array)" if isinstance(v, list) else "(Object)"
    if isinstance(v, dict):
        for k, x in v.items():
            p = path + "|" + k
            if isinstance(x, dict):
                out[p] = "Object"
            if isinstance(x, (dict, list)):
                shape(x, p, out)
            else:
                put(out, p, kind(x))
    elif isinstance(v, list):
        out[path] = "Array"
        for item in v:
            if isinstance(item, (dict, list)):
                shape(item, path + ("|(Object)" if isinstance(item, dict) else "|(Array)"), out)
            else:
                put(out, path + "|(Wrapper)|(Value)", kind(item))
    return out


def put(out, p, t):
    """a second item of the same list: 1 and 2.5 together are Decimal, a null says nothing"""
    was = out.get(p)
    if was in (None, "Null") or {was, t} == {"Integer", "Decimal"}:
        t = "Decimal" if was == "Integer" else t if was != "Decimal" else was
    elif t == "Null":
        t = was
    out[p] = t


def bare(shp):
    """the lists of a shape that hold no item"""
    return [p for p, t in shp.items() if t == "Array" and not any(q.startswith(p + "|") for q in shp)]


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
    if path == "(Array)":
        return "the list"
    path = path.replace("(Object)|", "").replace("(Array)|", "").replace("|(Array)", "[]").replace("|", ".")
    return path.replace(".(Wrapper).(Value)", "[]").replace("(Wrapper).(Value)", "each item")


def template(path):  # /orders/{Id} and /orders/{Number} are one route
    return re.sub(r"\{[^}]*\}", "{}", "/" + path.strip("/"))


# --- contract files -------------------------------------------------------------------------

def part(d, key, want, name, default):
    """d[key] when it has the right JSON type, default when it is absent; anything else is a malformed file"""
    v = d.get(key, default)
    if not isinstance(v, want):
        die("%s: %s must be %s" % (name, key, {dict: "an object", list: "a list", str: "a text"}[want]))
    return v


def follow(v, root, name):
    """the part a $ref of this file names, one step after another; anything else, and a $ref to another file, as it is"""
    seen = set()
    while isinstance(v, dict) and isinstance(v.get("$ref"), str) and v["$ref"].startswith("#/") and v["$ref"] not in seen:
        seen.add(v["$ref"])
        at = root
        for k in v["$ref"][2:].split("/"):
            k = k.replace("~1", "/").replace("~0", "~")
            if not isinstance(at, dict) or k not in at:
                die("%s: %s leads nowhere" % (name, v["$ref"]))
            at = at[k]
        v = at
    return v


def scan(v, root, name, far):
    """every $ref of the file, each looked at once: one that leads nowhere stops, one to another file is reported"""
    if isinstance(v, list):
        for x in v:
            scan(x, root, name, far)
    elif isinstance(v, dict):
        ref = v.get("$ref")
        if isinstance(ref, str):
            far.add(ref) if not ref.startswith("#/") else follow(v, root, name)
        else:
            for x in v.values():
                scan(x, root, name, far)


def filled(v, root, name, seen=()):
    """an example with its $ref parts filled in. Only for examples: schemas refer to each other, and filling those in
    grows with every way through them; body_diff follows them one at a time"""
    if isinstance(v, list):
        return [filled(x, root, name, seen) for x in v]
    if not isinstance(v, dict):
        return v
    ref = v.get("$ref")
    if isinstance(ref, str):
        return v if ref in seen or not ref.startswith("#/") else filled(follow(v, root, name), root, name, seen + (ref,))
    return {k: filled(x, root, name, seen) for k, x in v.items()}


def answers(o, root, name):
    """-> the 200 application/json example, the answers this check cannot compare (empty when there is nothing to compare)"""
    example, blind = None, []
    named = part(o, "responses", dict, name, {})
    good = {k: v for k, v in named.items() if k[:1] == "2"} or {k: v for k, v in named.items() if k == "default"}
    for code, resp in sorted(good.items()):
        resp = follow(resp, root, name)
        if not isinstance(resp, dict):
            die("%s: response %s must be an object" % (name, code))
        content = part(resp, "content", dict, name, {})
        media = follow(content.get("application/json"), root, name)
        if code == "200" and isinstance(media, dict) and media.get("example") is not None:
            example = filled(media["example"], root, name)
        elif content or code not in ("204", "205"):
            blind.append(code)
    return example, blind if good else ["none named"]


def parse_contract(text, name):
    try:
        d = json.loads(text)
    except ValueError as e:
        die("%s: not JSON: %s" % (name, e))
    if not isinstance(d, dict):
        die("%s: an OpenAPI file is a JSON object, this is %s" % (name, "a list" if isinstance(d, list) else "one value"))
    far = set()
    scan(d, d, name, far)
    info = part(d, "info", dict, name, {})
    servers = part(d, "servers", list, name, []) or [{}]
    readers = part(info, "x-consumers", list, name, [])
    if not all(isinstance(x, str) for x in readers) or not isinstance(servers[0], dict):
        die("%s: x-consumers is a list of app names, servers a list of objects" % name)
    c = {"name": name, "version": str(info.get("version", "")), "publisher": part(info, "x-publisher", str, name, ""),
         "consumers": readers, "said": "x-consumers" in info, "ops": {}, "far": sorted(far), "root": d,
         "location": re.sub(r"^https?://[^/]+", "", part(servers[0], "url", str, name, "")).strip("/")}
    paths = part(d, "paths", dict, name, {})
    for path in paths:
        item = follow(part(paths, path, dict, name, {}), d, name)
        for m in item:
            if m not in METHODS:
                continue
            o = part(item, m, dict, name, {})
            params = [follow(p, d, name) for p in part(item, "parameters", list, name, []) + part(o, "parameters", list, name, [])]
            if not all(isinstance(p, dict) for p in params):
                die("%s: a parameter of %s %s is not an object" % (name, m, path))
            example, blind = answers(o, d, name)
            c["ops"][(m, template(path))] = {
                "id": part(o, "operationId", str, name, "") or "%s %s" % (m, path), "path": path,
                "structure": part(o, "x-json-structure", str, name, ""), "example": example, "blind": blind,
                "body": follow(part(o, "requestBody", dict, name, {}), d, name) if "requestBody" in o else None,
                "required": sorted(p.get("name", "") for p in params if p.get("required") and p.get("in") != "path")}
    return c


def validate(c):
    miss = [k for k in ("version", "publisher", "location") if not c[k]]
    if miss:
        die("%s: no %s (info.version, info.x-publisher, servers[0].url)" % (c["name"], ", ".join(miss)))
    if not c["ops"]:
        die("%s: no operation under paths" % c["name"])
    for o in c["ops"].values():
        if o["example"] is not None:
            shp = shape(o["example"])
            if not shp:
                die("%s %s: the example must be an object or a list with something in it" % (c["name"], o["id"]))
            holes = [nice(p) for p, t in shp.items() if t == "Null"] + ["%s (empty)" % nice(p) for p in bare(shp)]
            if holes:
                die("%s %s: null or an empty list in the example (%s): give a typed sample" % (c["name"], o["id"], ", ".join(holes)))
            if not o["structure"]:
                die("%s %s: no x-json-structure" % (c["name"], o["id"]))


def load_contract(path):
    try:
        with open(path, encoding="utf-8") as f:
            c = parse_contract(f.read(), os.path.basename(path))
    except (OSError, UnicodeDecodeError) as e:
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
    none = [p for p in bare(have) if any(q.startswith(p + "|") for q in want)]  # no item in this answer: nothing to say
    unseen = [p for p in want if p not in have and any(p.startswith(q + "|") for q in none)]
    asked = {p: t for p, t in want.items() if p not in unseen}
    whole = {p: "Decimal" if t == "Integer" and want.get(p) == "Decimal" else t for p, t in have.items()}  # 12 is a Decimal too
    miss, diff, extra = compare(asked, whole)
    for p in none:
        print("NOT CHECKED %s has no item in this answer: ask for a record that has one" % nice(p))
    for m in miss:
        print("BROKEN     %s is not in the answer (never set, or empty on this record: an export mapping leaves it out)" % m)
    for d in diff:
        print("BROKEN     %s" % d)
    for x in extra:
        print("UNLISTED   %s is sent and not in the contract" % x)
    print("live: %d of %d fields as the contract says" % (len(asked) - len(miss) - len(diff), len(want)))
    return 1 if miss or diff else 3 if none else 0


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
    rows, n, olds = [], 0, []
    now = {c["name"]: c for c in contracts}
    for f in [x for x in listed.splitlines() if x.endswith(".openapi.json")]:
        old = parse_contract(git(d, "show", "%s:./%s" % (rev, f)) or "", f)
        old["file"] = f
        olds.append(old)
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
            if o["example"] is not None and w["example"] is None:
                brk.append("%s: the 200 example was taken out" % o["id"])
            if o["body"] is None and w["body"] is not None:
                gone, more = (["request body became required"], []) if w["body"].get("required") else ([], ["optional request body added"])
            elif w["body"] is None:
                gone, more = (["request body removed"], []) if o["body"] is not None else ([], [])
            else:
                gone, more = body_diff(o["body"], w["body"], (old["root"], new["root"], f))
            brk += ["%s: %s" % (o["id"], x) for x in gone]
            rows += [("ADDITIVE", "%s %s: %s" % (f, o["id"], x)) for x in more]
        rows += [("ADDITIVE", "%s: %s %s added" % (f, k[0], o["path"])) for k, o in new["ops"].items() if k not in old["ops"]]
        same = major(old["version"]) == major(new["version"])
        if not old["consumers"]:
            rows += [("ADDITIVE", "%s %s (no consumer yet, so free to change)" % (f, b)) for b in brk]
            continue
        for b in brk:
            rows.append(("VIOLATION", "%s %s, still version %s: publish it as a new major version beside this one" % (f, b, new["version"])
                         if same else "%s %s: this file was overwritten; keep the old version's file until it has 0 consumers" % (f, b)))
    for c in contracts:
        if c["name"] in [o["file"] for o in olds]:
            continue
        before = [o["file"] for o in olds if o["publisher"] == c["publisher"] and o["file"] in now and stem(o) == stem(c)
                  and o["location"] != c["location"] and older(o, c)]
        if before:
            rows.append(("ADDITIVE", "%s is a new major version (%s) beside %s, which stays" % (c["name"], c["version"], ", ".join(before))))
        else:
            rows.append(("NOT CHECKED", "%s is not in %s, so no change to it can be seen: commit it, or name the commit that has it" % (c["name"], rev)))
    return rows, n, ""


def stem(c):  # rest/orders/v1 and rest/orders/v2 are one API
    return re.sub(r"/v\d+$", "", c["location"])


def older(a, b):
    a, b = major(a["version"]), major(b["version"])
    return a.isdigit() and b.isdigit() and int(a) < int(b)


# words for people, not part of what is sent
PROSE = ("description", "summary", "title", "externalDocs")


def body_diff(old, new, files, at="request body", seen=None, neg=False):
    """-> what breaks a sender, what is only added. files: the two whole documents, for the $ref parts, and the file name.
    A pair of parts is compared once: schemas that refer to each other have no end, so a change in a shared part is
    named at the first place it is used. neg: inside a `not`, where allowing more forbids more; seen keeps the two apart"""
    seen = set() if seen is None else seen
    old, new = follow(old, files[0], files[2]), follow(new, files[1], files[2])
    brk, add = [], []
    if not (isinstance(old, dict) and isinstance(new, dict)):
        return ([], []) if old == new else (["%s changed" % at], [])
    if (id(old), id(new), neg) in seen:
        return [], []
    seen.add((id(old), id(new), neg))

    def deeper(a, b, where):
        x, y = body_diff(a, b, files, where, seen, neg)
        brk.extend(x)
        add.extend(y)

    for k in sorted((set(old) | set(new)) - set(PROSE)):
        a, b = old.get(k), new.get(k)
        if k in ("example", "examples"):
            a, b = filled(a, files[0], files[2]), filled(b, files[1], files[2])
        if a == b and (k in ("example", "examples") or not isinstance(a, (dict, list))):  # the same $ref can lead to another text
            continue
        if k == "not" and isinstance(a, dict) and isinstance(b, dict):
            if any(body_diff(a, b, files, at, seen, True)):
                brk.append("%s: the part under `not` changed" % at)
        elif k == "required" and not isinstance(a, list) and not isinstance(b, list):
            (brk if b else add).append("%s became %s" % (at, "required" if b else "optional"))
        elif k == "nullable" and all(x in (None, True, False) for x in (a, b)):
            if bool(a) != bool(b):
                (add if b else brk).append("%s %s" % (at, "may now be null" if b else "may no longer be null"))
        elif k == "type" and a and b and all(isinstance(x, (str, list)) for x in (a, b)):  # 3.1: ["string", "null"]
            a, b = [[x] if isinstance(x, str) else x for x in (a, b)]
            brk += ["%s: type %s no longer allowed" % (at, x) for x in a if x not in b]
            add += ["%s: type %s added" % (at, x) for x in b if x not in a]
        elif k == "required" and isinstance(a or [], list) and isinstance(b or [], list):
            brk += ["%s: %s became required" % (at, x) for x in b or [] if x not in (a or [])]
            add += ["%s: %s became optional" % (at, x) for x in a or [] if x not in (b or [])]
        elif (k == "properties" and isinstance(a or {}, dict) and isinstance(b or {}, dict)) or (
                k == "content" and isinstance(a, dict) and isinstance(b, dict)):
            for f in sorted(set(a or {}) | set(b or {})):
                if f not in (b or {}):
                    brk.append("%s: %s removed" % (at, f))
                elif f not in (a or {}):
                    add.append("%s: %s added" % (at, f))
                else:
                    deeper(a[f], b[f], at if k == "content" and f == "application/json" else "%s: %s" % (at, f))
        elif k == "enum" and isinstance(a, list) and isinstance(b, list):
            brk += ["%s: value %s no longer allowed" % (at, x) for x in a if x not in b]
            add += ["%s: value %s added" % (at, x) for x in b if x not in a]
        elif k == "examples" or (k == "example" and not isinstance(a, (dict, list)) and not isinstance(b, (dict, list))):
            add.append("%s: %s changed" % (at, k))
        elif k == "example" and isinstance(a, (dict, list)) and isinstance(b, (dict, list)):
            miss, diff, extra = compare(shape(a), shape(b))
            brk += ["%s: %s removed" % (at, m) for m in miss] + ["%s: %s" % (at, x.replace("contract says", "was")) for x in diff]
            add += ["%s: %s added" % (at, x) for x in extra]
        elif isinstance(a, dict) and isinstance(b, dict):
            deeper(a, b, at if k == "schema" else "%s: %s" % (at, k))
        elif isinstance(a, list) and isinstance(b, list) and len(a) == len(b) and all(isinstance(x, dict) for x in a + b):  # allOf, oneOf
            for n, (x, y) in enumerate(zip(a, b), 1):
                deeper(x, y, "%s: %s %d" % (at, k, n))
        elif a != b:
            brk.append("%s: %s changed" % (at, k))
    return brk, add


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
        if o["blind"] or o["body"] is not None or c["far"]:
            state = "open"  # blind_rows says which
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
        leaves = [p for p, t in want.items() if t not in ("Object", "Array") and p in s["shape"]]
        maps = [m for m in s["maps"] if m["kind"] == ("export-mapping" if publisher else "import-mapping")]
        used = [m for m in maps if m["callers"]]
        if not used:
            rows.append(("NOT BUILT", "%s: no flow of %s uses %s through a mapping" % (c["name"], name, s["name"])))
            state = "open"
        elif publisher:
            for m in used:
                rows += [("BROKEN", "%s: %s never sends %s" % (c["name"], m["name"], nice(p))) for p in leaves if p not in m["paths"]]
        else:
            rows += [("UNREAD", "%s: %s of %s does not take over %s (fine if meant)" % (
                c["name"], ", ".join(m["name"] for m in used), name, nice(p))) for p in leaves if not any(p in m["paths"] for m in used)]
            rows.append(("OK", "%s: %s is read by %s" % (c["name"], s["name"], ", ".join(x for m in used for x in m["callers"]))))
    if any(r[0] == "BROKEN" for r in rows):
        state = "bad"
    if publisher and state == "ok":
        rows.append(("OK", "%s: %s serves %d of %d operations" % (c["name"], svc["name"], len(c["ops"]), len(c["ops"]))))
    return rows, state


def blind_rows(c):
    rows = [("NOT CHECKED", "%s points to another file: %s" % (c["name"], x)) for x in c["far"]]
    for o in c["ops"].values():
        if o["blind"]:
            rows.append(("NOT CHECKED", "%s %s: answer %s: only an `example` under 200 application/json is read, so its fields are compared with nothing" % (
                c["name"], o["id"], ", ".join(o["blind"]))))
        if o["body"] is not None:
            rows.append(("NOT CHECKED", "%s %s: its request body is compared with the committed file only, not with the apps" % (c["name"], o["id"])))
    return rows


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
        rows += blind_rows(c)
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
    order = ["VIOLATION", "BROKEN", "NOT BUILT", "NOT CHECKED", "STALE", "UNREAD", "UNLISTED", "ADDITIVE", "OK"]
    for kind_, text in sorted(rows, key=lambda r: order.index(r[0])):
        print("%-11s %s" % (kind_, text))
    print("contract-check: %d of %d app sides keep to %d contract(s); %d contract(s) compared with %s; %d app(s) read%s" % (
        good, sides, len(contracts), compared, rev, len(models),
        "; in no contract: %s" % ", ".join(unknown) if unknown else ""))
    kinds = {r[0] for r in rows}
    return 1 if kinds & {"VIOLATION", "BROKEN"} else 3 if kinds & {"NOT BUILT", "NOT CHECKED"} else 0


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", newline="\n")
    cmds = {"form": cmd_form, "live": cmd_live, "check": cmd_check}
    if len(sys.argv) < 2 or sys.argv[1] not in cmds:
        die("usage: form | check | live (bin/contract-check.sh --help)")
    try:
        return cmds[sys.argv[1]](sys.argv[2:])
    except (AttributeError, KeyError, TypeError, ValueError, OSError) as e:  # never exit 1 (= "broken") for a file it cannot read
        die("a file or an answer has a form this check does not know (%s: %s)" % (type(e).__name__, e))


if __name__ == "__main__":  # app-map.py reads its Scheme answers with sexpr()
    sys.exit(main())
