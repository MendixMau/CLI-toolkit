#!/usr/bin/env bash
# test-file-bugs-hosts.sh: what bin/lib/file-bugs.py takes for a server name or a secret in a bug text.
# Ported from upstream PR #981 (their #916, #932, #937): those cases only, run on the Redactor itself, because the
# full upstream fixture drives the posting options, which this kit does not have (test-file-bugs-draft.sh covers the rest).
#   H1 prose under a "security" key does not turn The / the / Each into <host>
#   H2 real server names in config keys are still redacted, also under a security key
#   H3 a long lowercase slash path is not an opaque secret, and is kept
#   H4 base64-like and hex-like tokens with a slash are still refused
# The prose values are the ones the upstream reports quote from real .mx-brd.json files; server names are invented.
#
# Usage: bash tests/wave2/test-file-bugs-hosts.sh [path-to-file-bugs.py]
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SUT="${1:-$ROOT/bin/lib/file-bugs.py}"
W="$(mktemp -d "${TMPDIR:-/tmp}/fb-hosts.XXXXXX")"; trap 'rm -rf "$W"' EXIT
export MXTK_LEAKGUARD_DENYFILE="$W/none" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset LEAKGUARD_DENY
. "$ROOT/bin/lib/portable.sh"; require_py
mkdir -p "$W/p/config"
cat > "$W/p/.mx-brd.json" <<'J'
{"security": "The admin role can see everything", "securitySegregation": "Each user sees own rows", "notes": "the level that applies"}
J
cat > "$W/p/config/extra.yaml" <<'Y'
database:
  DatabaseHost: build-srv-01.corp.zonkco
security: the level that applies
dbhostname: dbprodbox
smtp_host: smtpbox
serverUrl: https://api.zonkco.sg/x
zookeeperhostlist: zk01prod zk02prod
mysqlhostname: mysqlprod4 primary
dbhost: db01x replica
api_url: internal-gw1.corp
backendhostname: backendbox primary
dbhostalt: altbox spare
security: secgw01
apiURLs: urlbox1
DBHOSTs: hostsbox2
backendURIs: uribox3
SERVERs: srvbox4
security: ldapprod
securityProvider: keycloakprod
Y
"$PY" -I - "$SUT" "$W/p" <<'PY'
import importlib.util, sys
s = importlib.util.spec_from_file_location("fb", sys.argv[1]); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
r = m.Redactor(sys.argv[2], [])
n = {True: 0, False: 0}
def chk(name, ok, got=""):
    n[bool(ok)] += 1; print("  %s %s%s" % ("ok  " if ok else "FAIL", name, "" if ok else "\n     got: %s" % (got,)))
prose = "Open the page. The page opens. Each user sees it. The page stays shut. TheBox and Theme stay."
g = r.redact(prose); chk("H1 ordinary words survive, also inside identifiers", prose in g, g)
names = "build-srv-01 dbprodbox smtpbox api.zonkco.sg zk01prod mysqlprod4 db01x internal-gw1 backendbox altbox secgw01 urlbox1 hostsbox2 uribox3 srvbox4 ldapprod keycloakprod".split()
g = r.redact("hosts " + ", ".join(names) + " are down"); left = [x for x in names if x in g]
chk("H2 all %d real server names from config keys are redacted" % len(names), not left and "<host>" in g, left)
path = "tests/wave2/test-journey-preflight.sh"
g = r.redact("see " + path); chk("H3 a lowercase slash path is kept and passes the scan", path in g and not r.scan(path), (g, r.scan(path)))
toks = ["A8f3K2m9Qz7Lp4Xw1Vb6Nc5Rd0Ty8Ue3Ig/Kq9", "abcd/EFGH1234ijkl5678MNOP9012qrst3456", "dGhpcyBpcyBhIHNlY3JldA+/dGhpcyBpcyBhIHNlY3JldA==",
        "a8f3k2m9qz7lp4xw1vb6nc5rd0ty8ue3ig/kq9", "x/ab8f3k2m9qz7lp4xw1vb6/abcdefghij", "abc123def456ghi7/jkl890mno123pqr4", "0123456789abcdef/0123456789abcdef01"]
miss = [t for t in toks if not r.scan(t)]; chk("H4 all %d secret-like tokens with a slash are still refused" % len(toks), not miss, miss)
print("passed %d, failed %d" % (n[True], n[False])); sys.exit(1 if n[False] else 0)
PY
