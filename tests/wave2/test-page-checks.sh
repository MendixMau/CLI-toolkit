#!/usr/bin/env bash
# Usage: bash tests/wave2/test-page-checks.sh [path-to-project-bin]
#
# The page checks of bin/fast-look.sh: accessibility, page title and H1, demo data. Captured field input
# (fixtures/page-checks/CAPTURE.md): a trial app with planted defects on two pages. No app; part D needs a browser.
#   P  the packet names the planted pages and not the clean ones, over all pages asked for
#   U  axe-core missing, --changed, an old capture, a failed role, an unfinished or a wrong page read UNMEASURED, never a pass
#   R  the report is written with the findings in it (they never hold a module), one-tree and two-tree
#   X  axeSource() and axe(): not installed, 0 rules evaluated and a crash all give a reason instead of a result
#   D  look-dom-check.js on the captured HTML of a planted and a clean page (SKIP without Playwright and Chromium)
set -uo pipefail
PB="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/project-bin}"; PB="$(cd "$PB" && pwd)"
FX="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fixtures"
PY=""; for c in python3 python; do command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' 2>/dev/null && { PY="$c"; break; }; done  # portability-ok: interpreter probe
[ -n "$PY" ] || { echo "SKIP: no Python 3"; exit 0; }
WORK="$(mktemp -d "${TMPDIR:-/tmp}/page checks.XXXXXX")"; trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
ok()  { PASS=$((PASS+1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL+1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '         got: %s\n' "$2"; }
has() { if grep -qF -- "$2" "$3"; then ok "$1"; else bad "$1" "$(cat "$3" 2>&1 | head -30)"; fi; }
no()  { if grep -qE -- "$2" "$3"; then bad "$1" "$(grep -E -- "$2" "$3" | head -3)"; else ok "$1"; fi; }
tally() { local l; while IFS= read -r l; do case "$l" in ok*) ok "${l#ok }" ;; bad*) bad "${l#bad }" ;; *) printf '  %s\n' "$l" ;; esac; done; }
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t MXTK_NO_FETCH=1

echo "== P: the planted pages are named, the clean ones are not =="
mkdir "$WORK/run"; cp "$FX/page-checks/results.jsonl" "$FX/page-checks/inventory.json" "$FX/page-checks/meta.json" "$WORK/run/"
"$PY" "$PB/fast-look-packet.py" packet "$WORK/run" --module FoodSafety --inventory "$WORK/run/inventory.json" >/dev/null || bad "P0 packet ran"
T="$WORK/run/FoodSafety/page-checks.txt"; K="$WORK/run/FoodSafety/PACKET.md"
has "P1 accessibility: 8 of 9 pages measured, 1 with a problem" "serious or critical): 8 of 9 pages measured, 1 with a problem" "$T"
has "P2 the button without a name (axe) and the field without a label (dom-check: axe passes an empty label)" "FoodSafety.Holiday_Overview: button-name (critical) x1: mx-name-plantedIcon; field without a label: mx-name-plantedField" "$T"
has "P3 the page without an H1" "FoodSafety.Holiday_Overview: H1: no visible H1; title: \"Safe Plate - Contact links\" is also the title of FoodSafety.ContactLink_Overview" "$T"
has "P4 the page without a title of its own" "FoodSafety.LabLog_Overview: title: only the app's name" "$T"
has "P5 filler text in the demo data" "FoodSafety.Holiday_Overview: reads as filler: Test 1 / Test 2 / lorem ipsum" "$T"
has "P6 a list with no row for any role shot" "FoodSafety.Conflict_Overview: no rows: gridOwnConflicts" "$T"
no  "P7 the clean pages and the popup are on no line" "^  - FoodSafety\.(Checklist_Overview|Dashboard|Holiday_New)" "$T"
has "P8 a page that was not shot is not a pass" "UNMEASURED FoodSafety.Penalty_Edit: the visit as legal failed (locator.click: Timeout" "$T"
has "P8b row counts read \"to check\"" "filler text): 8 of 9 pages measured, 3 to check" "$T"
has "P9 Mendix's own empty Data grid 2 is counted apart" "left out, Mendix's own" "$T"
has "P10 the packet has the section" "## Page checks (report only" "$K"
has "P11 the axe finding is a flag group the reviewer confirms or dismisses" "| axe | FoodSafety.Holiday_Overview |" "$K"

echo "== U: not measured is said, never passed =="
u() { mkdir -p "$WORK/$1"; cp "$2" "$WORK/$1/results.jsonl"; "$PY" "$PB/fast-look-packet.py" packet "$WORK/$1" --module "$3" --inventory "$4" >/dev/null; }
"$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); d["pages"]=[p for p in d["pages"] if p["name"] in ("Holiday_Overview","Dashboard")]; json.dump(d,open(sys.argv[2],"w"))' "$FX/page-checks/inventory.json" "$WORK/two.json"
u noaxe "$FX/page-checks/results-no-axe.jsonl" FoodSafety "$WORK/two.json"; T="$WORK/noaxe/FoodSafety/page-checks.txt"
has "U1 axe-core not installed: UNMEASURED with the install command" "UNMEASURED on all 2 pages: axe-core is not installed: npm i --prefix .mendix-serve axe-core" "$T"
no  "U2 and no accessibility count" "Accessibility.*pages measured" "$T"
has "U3 the label test does not need axe" "FoodSafety.Holiday_Overview: field without a label: mx-name-plantedField" "$T"
u old "$FX/fast-look/run-inventory/results.jsonl" Inventory "$FX/fast-look/run-inventory/inventory.json"; T="$WORK/old/Inventory/page-checks.txt"
[ "$(grep -c '^[A-Z].*: UNMEASURED on all 13 pages: this capture ' "$T")" = 3 ] && ok "U4 a capture from before the checks: all three UNMEASURED" || bad "U4" "$(cat "$T")"

"$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); d["pages"]=[p for p in d["pages"] if p["name"] in ("Conflict_Overview","Dashboard")]+[dict(d["pages"][0],qname="FoodSafety.Audit_Overview",name="Audit_Overview")]; json.dump(d,open(sys.argv[2],"w"))' "$FX/page-checks/inventory.json" "$WORK/three.json"
u lost "$FX/page-checks/results-lost.jsonl" FoodSafety "$WORK/three.json"; T="$WORK/lost/FoodSafety/page-checks.txt"
[ "$(grep -c ': 1 of 3 pages measured, 0 ' "$T")" = 3 ] && ok "U5 one role failed, one visit landed elsewhere: 1 of 3 pages measured, on all three lines" || bad "U5" "$(cat "$T")"
has "U6 the failed role is named although admin's visit worked" "UNMEASURED FoodSafety.Conflict_Overview: the visit as lead failed (locator.waitFor: Timeout" "$T"
has "U7 a visit that ended on a message box says so" "UNMEASURED FoodSafety.Audit_Overview: the visit as auditor landed on a message box: \"The page you requested was not found." "$T"
has "U8 and its only flag group is wrongPage" "| wrongPage | FoodSafety.Audit_Overview |" "$WORK/lost/FoodSafety/PACKET.md"
# Derived: look-capture.js's readyTimeout on one captured Dashboard visit (no capture of a page that never finishes loading)
sed '/Dashboard.*"role":"lead","w":1280/s/"check":/"readyTimeout":1,"check":/' "$FX/page-checks/results-lost.jsonl" > "$WORK/slow.jsonl"
u slow "$WORK/slow.jsonl" FoodSafety "$WORK/three.json"
has "U9 a page that was not done loading is not clean" "FoodSafety.Dashboard: the visit as lead was not done loading" "$WORK/slow/FoodSafety/page-checks.txt"
# Derived: one captured visit replaced by the row look-capture.js writes when a role is refused
refused() { "$PY" -c 'import json,sys
for l in open(sys.argv[1]):
    r=json.loads(l)
    if r["page"].endswith("Dashboard") and r["role"]=="lead":
        if r["w"]!=1280: continue
        r={k:r[k] for k in ("page","module","role","w","popup","worker")}; r["refused"]=sys.argv[2]
    print(json.dumps(r))' "$FX/page-checks/results-lost.jsonl" "$1" > "$WORK/ref.jsonl"; u ref "$WORK/ref.jsonl" FoodSafety "$WORK/three.json"; }
refused "REFUSED: dashboard landed on sign-in"
has "U9b a role sent to sign-in makes the page UNMEASURED" "UNMEASURED FoodSafety.Dashboard: the visit as lead landed on the sign-in page" "$WORK/ref/FoodSafety/page-checks.txt"
refused "REFUSED: btnOpen not offered"
[ "$(grep -c ': 1 of 3 pages measured' "$WORK/ref/FoodSafety/page-checks.txt")" = 3 ] && ok "U9c a role that is not offered the page does not" || bad "U9c" "$(cat "$WORK/ref/FoodSafety/page-checks.txt")"
# Derived: titles only. "Orders" beside "Orders - archive" is a title of its own, not the app's name
titles() { "$PY" -c 'import json,sys; [print(json.dumps(dict(page="M.P%d" % i, module="M", role="r", w=1280, ok=1, check=dict(flags={}, dialog=False, title=t, lists=[])))) for i, t in enumerate(sys.argv[1:])]' "$@" > "$WORK/t.jsonl"
  "$PY" -c 'import json,sys; json.dump(dict(pages=[dict(qname="M.P%d" % i, module="M", params=[]) for i in range(int(sys.argv[1]))]), open(sys.argv[2], "w"))' $# "$WORK/t.json"; u t "$WORK/t.jsonl" M "$WORK/t.json"; }
titles "Orders" "Orders - archive" "Orders - open" "Clients" "Clients - new" "Stock"; no "U10 a title that starts two others is not the app's name" "only the app" "$WORK/t/M/page-checks.txt"
titles "Orders" "Orders - archive" "Orders - open"; no "U10b nor in an app with just these three titles" "only the app" "$WORK/t/M/page-checks.txt"
titles "Shop" "Shop - Orders" "Shop - Clients" "Shop - Stock"; has "U11 the app's name on its own still is" "M.P0: title: only the app's name" "$WORK/t/M/page-checks.txt"

echo "== R: in the report, never a refusal =="
for layout in one two; do
  P="$WORK/r-$layout"; a="$P"; [ $layout = two ] && a="$P/app"; mkdir -p "$a/theme" "$P/design/ui-reviews/fast-look"; echo model > "$a/App.mpr"
  printf 'Waived obligation look/FoodSafety.Penalty_Edit: its recipe needs a fresh penalty\n' > "$P/PROJECT.md"
  git -C "$P" init -q; git -C "$P" add -A; git -C "$P" commit -qm model
  run="$P/design/ui-reviews/fast-look/r1"; cp -R "$WORK/run" "$run"
  sed -E "s/\"commit\": \"[0-9a-f]+\"/\"commit\": \"$(git -C "$P" rev-parse --short HEAD)\"/" "$FX/page-checks/meta.json" > "$run/meta.json"
  sed -E 's/^Reviewer: .*/Reviewer: review-agent/; s/^(WIREFRAME-MATCH: [^ ]+ =).*/\1 no wireframe/' "$WORK/run/FoodSafety/VERDICTS.md" > "$run/FoodSafety/VERDICTS.md"
  out="$("$PY" "$PB/fast-look-packet.py" report "$run" --module FoodSafety --root "$P" --date 2026-12-28 2>&1)"; f="$P/design/ui-reviews/ui-review-FoodSafety-fast-2026-12-28.html"
  case "$out" in *'"P1": 0, "P2": 0'*) ok "R1 ($layout-tree) written; a page check is no finding by itself" ;; *) bad "R1 ($layout)" "$out" ;; esac
  has "R2 ($layout-tree) the report names the page" "button-name (critical) x1: mx-name-plantedIcon" "$f"
done

echo "== X: axe answers with a reason when it did not measure =="
mkdir -p "$WORK/p/tests/node_modules/axe-core" "$WORK/none"; for f in axe.js axe.min.js; do echo '/* stand-in */' > "$WORK/p/tests/node_modules/axe-core/$f"; done; echo '{"name":"axe-core","version":"4.14.1","main":"axe.js"}' > "$WORK/p/tests/node_modules/axe-core/package.json"
mkdir -p "$WORK/pin/tests/node_modules/playwright" "$WORK/serve/.mendix-serve"; cp -R "$WORK/p/tests/node_modules" "$WORK/serve/.mendix-serve/"
cat > "$WORK/x.js" <<'EOF'
const [, , dc, work] = process.argv, D = require(dc), c = (n, x, got) => console.log((x ? 'ok ' : 'bad ') + n + (x ? '' : ' -> ' + JSON.stringify(got)));
(async () => {
  let s = D.axeSource(work + '/none'); c('X1 not installed, Playwright not in tests/: the command leaves tests/ alone', /not installed: npm i --prefix \.mendix-serve axe-core$/.test(s.why) && !s.src, s);
  let q = D.axeSource(work + '/pin'); c('X1b Playwright installed in tests/: install it there', /not installed: \(cd tests && npm i -D axe-core\)$/.test(q.why), q);
  q = D.axeSource(work + '/serve'); c('X1c found in .mendix-serve/', q.version === '4.14.1', q);
  let r = await D.axe({}, s); c('X2 and the page row carries it', r.why === s.why && r.rules === undefined, r);
  s = D.axeSource(work + '/p'); c('X3 found in the project tests/, with its version', s.version === '4.14.1' && !!s.src, s);
  r = await D.axe({ evaluate: async f => typeof f === 'string' ? null : { rules: 0, bad: [], minor: 0, widget: 0 } }, s); c('X4 0 rules evaluated is not a pass', r.why === 'axe evaluated 0 rules', r);
  r = await D.axe({ evaluate: async () => { throw new Error('page closed'); } }, s); c('X5 a crash is not a pass', /axe failed: page closed/.test(r.why), r);
})();
EOF
tally < <(env -u AXE_PATH -u NODE_PATH node "$WORK/x.js" "$PB/look-dom-check.js" "$WORK" 2>&1)

echo "== D: look-dom-check.js on captured pages =="
cat > "$WORK/d.js" <<'EOF'
const [, , dc, dir] = process.argv, D = require(dc), fs = require('fs');
let pw; try { pw = require(process.env.PLAYWRIGHT_PATH || 'playwright'); } catch (e) { console.log('SKIP D: no Playwright'); process.exit(0); }
const c = (n, x, got) => console.log((x ? 'ok ' : 'bad ') + n + (x ? '' : ' -> ' + JSON.stringify(got)));
(async () => {
  let b; try { b = await pw.chromium.launch(); } catch (e) { console.log('SKIP D: no Chromium'); return; }
  const p = await b.newPage(); D.attach(p); D.begin(p);
  const on = async (f, edit) => { let h = fs.readFileSync(dir + '/' + f, 'utf8'); if (edit) h = edit(h); await p.setContent(h); return D.run(p, 1280); };
  let r = await on('Holiday_Overview.html'), f = r.flags;
  c('D1 the planted page: no H1, a field without a label, filler rows', /no visible H1/.test(f.h1) && /plantedField/.test(f.unlabeled) && /Test 1.*lorem ipsum/.test(f.fakeData), f);
  r = await on('Checklist_Overview.html'); f = r.flags;
  c('D2 the clean page: none of them', !f.h1 && !f.unlabeled && !f.fakeData && !f.pageTitle, f);
  c('D3 its list has 3 rows', r.lists.length === 1 && r.lists[0].items === 3, r.lists);
  f = (await on('Checklist_Overview.html', h => h.replace(/<title>.*?<\/title>/, '<title>Safe Plate - Checklist_Overview</title>'))).flags; c('D4 a document name as title', /Checklist_Overview/.test(f.pageTitle), f);
  f = (await on('Checklist_Overview.html', h => h.replace(/<title>.*?<\/title>/, '<title></title>'))).flags; c('D5 no title', /none/.test(f.pageTitle), f);
  f = (await on('Checklist_Overview.html', h => h.replace('</body>', '<h1>Second</h1></body>'))).flags; c('D6 two H1s', /2 H1s/.test(f.h1), f);
  f = (await on('Checklist_Overview.html', h => h.replace(/<h1([^>]*)>/, '<h1$1 style="position:absolute;width:1px;height:1px;overflow:hidden">'))).flags; c('D7 an H1 for screen readers only is named as that', /^for screen readers only: "Checklist versions"/.test(f.h1), f);
  f = (await on('Checklist_Overview.html', h => h.replace(/<h1([^>]*)>/, '<h1$1 style="display:none">'))).flags; c('D8 an H1 nobody gets is no H1', /no visible H1/.test(f.h1), f);
  const at = async f => { await p.setContent(fs.readFileSync(dir + '/' + f, 'utf8')); return p.evaluate(D.elsewhere); };
  let w = await at('login.html'); c('D9 the sign-in page is not the page asked for', w === 'the sign-in page', w);
  w = await at('Message_Box.html'); c('D10 nor is the home page under "The page you requested was not found."', /^a message box: "The page you requested was not found/.test(w), w);
  w = [await at('Holiday_Overview.html'), await at('Checklist_Overview.html')]; c('D11 the real pages are', w.every(x => x === null), w);
  await p.setContent('<title>404 - Not found</title><h1>Not found</h1>'); w = await p.evaluate(D.elsewhere); c('D12 a "Not found" page', /404/.test(w), w);
  for (const h of ['404 Elm Street', 'Not found items']) { await p.setContent(`<title>x</title><h1>${h}</h1>`); w = await p.evaluate(D.elsewhere); c(`D13 "${h}" is a normal heading`, w === null, w); }
  // Derived: another text in the captured box
  await p.setContent(fs.readFileSync(dir + '/Message_Box.html', 'utf8').replace('The page you requested was not found.', 'Your order is sent.'));
  w = [await p.evaluate(D.elsewhere, false), await p.evaluate(D.elsewhere, true)]; c('D14 a box a click opened on purpose is fine, the same box after a URL is not', w[0] === null && /^a message box/.test(w[1]), w);
  await b.close();
})();
EOF
tally < <(node "$WORK/d.js" "$PB/look-dom-check.js" "$FX/page-checks" 2>&1)
echo "== $PASS passed, $FAIL failed =="
[ "$FAIL" -eq 0 ]
