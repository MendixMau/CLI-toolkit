#!/usr/bin/env python3
"""empty-compare.py — decisions that compare a number attribute which can be EMPTY: no default value and no
`!= empty` guard in the same expression. Run at module close (skills/mendixcli-lead-card.md "The loop", step 5).

WHY (third field build, F4-3): `Customers.Customer.CreditLimit` (Decimal) had no default, so every customer a user
created had an empty limit, and the decision `$Total <= $Customer/CreditLimit` crashed Submit at run time:
"Failed to evaluate expression ... Left and right hand side of binary expression should not be empty". `mendix check`
(0 errors, also with -b), the lint gate, MxBuild and both helpers' diagnostics passed it; only a journey found it.
`(best-practice-check 'M)` answered () on the same shape (scratch r7a, 11.16.1). No HAM query reports it, so this
reads the model itself, in ONE read that writes nothing:
  every ExpressionSplitCondition expression of the own modules' microflows   (select ... (descendant ...))
  every stored Decimal/Integer/Long attribute of those modules and its defaultValue
and flags each `$Var/Attr` used with <, >, <= or >= whose attribute (matched by its name) has no default, unless a
guard to the LEFT of that compare protects it: `$Var/Attr != empty` joined to it by `and` (or `if ... then`), or
`$Var/Attr = empty` joined by `or` (or `then ... else`). Evaluation runs left to right and stops early, so a guard
after the compare, or `!= empty or`, does not protect it (independent review of r7: `$P/Price != empty or $P/Price
> 10` and `$P/Price > 10 and $P/Price != empty` both passed). A heuristic: it reads decisions only (not change or create expressions,
not nanoflows), and matches an attribute by name, so two entities with one attribute name can give a false
finding; a finding is read and fixed (default + guard, skills/mendixcli-app-rules.md rule 11) or written down.

Usage:  bin/empty-compare.py [<Module> ...] [--agent NAME] [--branch B]
        (no module: HAM's (review-modules), every module except System and Marketplace ones)
        --agent defaults to `lead`, --branch to `main`, as bin/branch-diff.py: a read without them runs on whatever
        branch the server has current for that agent (bin/mcp-call.py refuses that once OWNERSHIP.md exists).
        bin/empty-compare.py --parse <answer-file>      (fixture entry: a captured answer)
Prints one line per finding, then `empty-compare: N of M decision(s) compare a number that can be empty`.
Exit: 0 none · 1 findings · 2 the call failed.
Field run: scratch r7a (11.16.1, 2026-11-27): ACT_Product_Expensive ("$Product/Price > 10", Price Decimal with no
default) flagged, ACT_Product_Guarded ("$Product/Price != empty and ...") not; tests/wave2/test-branch-tools.sh.
"""
import importlib.util, os, re, sys

LISP = r'''(let* ((mods MODULES)
       (num? (lambda (a) (and (memq (element-type (property a 'type)) '(DecimalAttributeType IntegerAttributeType LongAttributeType))
                              (eq? (element-type (property a 'value)) 'StoredValue))))
       (keep (lambda (p xs) (let loop ((xs xs) (acc '())) (if (null? xs) (reverse acc) (loop (cdr xs) (if (p (car xs)) (cons (car xs) acc) acc))))))
       (dm (lambda (m) (let ((d (documents 'DomainModel m))) (if (null? d) '() (select (car d) (selector DomainModel (descendant Attribute))))))))
  (list 'empty-compare
    (apply append (map (lambda (m) (map (lambda (f) (list (symbol->string (qualified-name f))
                                                          (map (lambda (c) (property c 'expression))
                                                               (select f (selector Microflow (descendant ExpressionSplitCondition))))))
                                        (documents 'Microflow m))) mods))
    (apply append (map (lambda (m) (map (lambda (a) (list (symbol->string (qualified-name a))
                                                          (symbol->string (element-type (property a 'type)))
                                                          (property (property a 'value) 'defaultValue)))
                                        (keep num? (dm m)))) mods))))'''

STR = r'"((?:[^"\\]|\\.)*)"'


def parse_answer(text):
    """(findings, decisions) from the server's answer, or None when the read failed. Pure: the fixture feeds it."""
    if "(errors" in text or "(empty-compare" not in text:
        return None
    body = text[text.index("(empty-compare"):]
    # attributes: ("M.E.Attr" "DecimalAttributeType" "default")
    attrs = {}
    for q, typ, dflt in re.findall(r'\(' + STR + r' "((?:Decimal|Integer|Long)AttributeType)" ' + STR + r'\)', body):
        short = q.rsplit(".", 1)[-1]
        attrs.setdefault(short, []).append((q, typ.replace("AttributeType", ""), dflt.strip()))
    flows = []
    for fm in re.finditer(r'\(' + STR + r' \(((?:' + STR + r'\s*)*)\)\)', body):
        exprs = [e.encode().decode("unicode_escape") for e in re.findall(STR, fm.group(2))]
        flows.append((fm.group(1), exprs))
    findings, ndec, nbad = [], 0, 0
    path = r"(\$[A-Za-z_][A-Za-z0-9_]*(?:/[A-Za-z_][A-Za-z0-9_.]*)*/([A-Za-z_][A-Za-z0-9_]*))"
    def guarded(e, full, at):
        # a guard on `full` LEFT of position `at`, joined to the compare the way that stops evaluation before it
        for g in re.finditer(re.escape(full) + r"\s*(!=|=)\s*empty\b", e[:at]):
            seg = " " + e[g.end():at] + " "
            if g.group(1) == "!=" and re.search(r"\b(and|then)\b", seg) and not re.search(r"\b(or|else)\b", seg):
                return True
            if g.group(1) == "=" and re.search(r"\b(or|else)\b", seg) and not re.search(r"\band\b", seg):
                return True
        return False
    for flow, exprs in flows:
        for e in exprs:
            ndec += 1
            hits = {}
            for m in re.finditer(path + r"\s*(<=|>=|<|>)(?!=)", e):
                k = (m.group(1), m.group(2), m.group(3)); hits.setdefault(k, []).append(m.start())
            for m in re.finditer(r"(<=|>=|<|>)\s*" + path, e):
                k = (m.group(2), m.group(3), m.group(1)); hits.setdefault(k, []).append(m.start())
            before = len(findings)
            for (full, short, op) in sorted(hits):
                cands = [a for a in attrs.get(short, []) if a[2] == ""]
                if not cands:
                    continue
                if all(guarded(e, full, at) for at in hits[(full, short, op)]):
                    continue
                findings.append('%s: "%s": %s (%s, no default: %s) compared with %s, and no "%s != empty and" before that compare'
                                % (flow, e, full, cands[0][1], ", ".join(a[0] for a in cands), op, full))
            nbad += len(findings) > before
    return findings, ndec, nbad


def main():
    a = sys.argv[1:]
    if a and a[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if a and a[0] == "--parse":
        got = parse_answer(open(a[1], encoding="utf-8").read())
    else:
        mods, agent, branch = [], "lead", "main"
        while a:
            x = a.pop(0)
            if x == "--agent" and a:
                agent = a.pop(0)
            elif x == "--branch" and a:
                branch = a.pop(0)
            elif re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", x):
                mods.append(x)
            else:
                sys.stderr.write("empty-compare: not a module name: %s\n" % x)
                return 2
        here = os.path.dirname(os.path.abspath(__file__))
        spec = importlib.util.spec_from_file_location("mc", os.path.join(here, "mcp-call.py"))
        mc = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mc)
        if not mc.TOKEN:
            sys.stderr.write("empty-compare: MENDIX_MCP_TOKEN not set: eval \"$(bin/mendix-serve.sh env)\"\n")
            return 2
        script = LISP.replace("MODULES", "'(%s)" % " ".join(mods) if mods else "(review-modules)")
        args = {"script": script, "agent": agent, "branch": branch,
                "limits": {"fuel": 20000000, "output": 72000, "time": 120}}
        sid, _ = mc.post({"jsonrpc": "2.0", "id": 1, "method": "initialize",
                          "params": {"protocolVersion": "2025-06-18", "capabilities": {},
                                     "clientInfo": {"name": "empty-compare", "version": "1"}}})
        try:
            mc.post({"jsonrpc": "2.0", "method": "notifications/initialized"}, sid)
            msg = mc.parse(mc.post({"jsonrpc": "2.0", "id": 2, "method": "tools/call",
                                    "params": {"name": "read", "arguments": args}}, sid)[1])
        finally:
            mc.post(None, sid, method="DELETE")
        text = " ".join(c.get("text", "") for c in (msg or {}).get("result", {}).get("content", []) if c.get("type") == "text")
        if "(cut " in text:
            sys.stderr.write("empty-compare: the answer was cut at 72000 characters: name fewer modules per run\n")
            return 2
        got = parse_answer(text)
        if got is None:
            sys.stderr.write("empty-compare: the read failed:\n%s\n" % text[:2000])
            return 2
    if got is None:
        sys.stderr.write("empty-compare: not an empty-compare answer\n")
        return 2
    findings, ndec, nbad = got
    for f in findings:
        print(f)
    print("empty-compare: %d of %d decision(s) compare a number that can be empty" % (nbad, ndec))
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
