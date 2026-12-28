#!/usr/bin/env bash
# acceptance-check.sh — is every acceptance criterion claimed one by one, each with a named test?
#
# WHY. A counted wildcard (`useCases/0/* (16)`) is a valid claim of a use case and says nothing about its acceptance
# criteria. Field, a build with three parallel module builds: the ledger said "built", two shell criteria were missing,
# and nobody saw it until the first bar was reported. plan-render.sh printed the warning; no gate read it.
#
# THE RULE. Every leaf under an `acceptanceCriteria` or `postconditions` key of a BRD (brd-validation.md takes either as a
# use case's acceptance criteria) owes BOTH, by its exact pointer:
#   claim  its own line in a build-plan `claims:` block, or its own BUILDABLE row in a coverage ledger (all four shapes)
#   test   a test that names the pointer: a row of docs/progress/TEST-PLAN.md (not plan-render's generated stubs), or a
#          line of code under tests/ (a comment does not count). Whoever wrote it: this check writes no mark of its own.
# or a register line with a reason: `Waived obligation acceptance/F001/useCases/0/acceptanceCriteria/2: <reason>`
# (`gate-check.sh <project> --waive acceptance/<pointer> --reason "..."`; also /<Module>, /F001/useCases/0, or nothing).
# Wildcards stay valid for every other leaf, and next to the exact lines (bin/coverage-check.sh: the exact claim wins).
#
# GUARDS (a NOTE, never a verdict). A criterion that says never, only, once, final or per user is a rule somebody can break,
# and the page that hides the button is not what stops them. The row that claims it says what does, on the claim line:
#   F002/useCases/3/acceptanceCriteria/1 (guard: Shop.ACT_Order_Submit refuses a second submit; refused by: T-14)
# Criteria of that kind without `guard:` on their claim line are listed. "at once" (= immediately) is not counted.
# A name proves nothing: a guard can be missing, never called, or let the second attempt through. So a line that names a guard
# also names the test that tries the breach, and the id must stand in TEST-PLAN.md or under tests/; the ones that do not are
# listed in a second NOTE. `(guard: none, wording)` owes no test.
#
# WHEN. FAIL for a module this build has written (scripts/*.scm, built pages, a verify run or a --module journeys run);
# PENDING before that. A criterion belongs to the module whose ledger or plan row claims it, else to its BRD's `modules`.
# Existing projects, two register lines each written once by sync-project.sh, one per key:
#   Acceptance claims: bound                                        every module owes it (no line = the same, except at a
#                                                                   gate-derived Current stage of 6 or 7: advisory)
#   Acceptance claims: bound — closed before this rule: A, B        A and B are counted apart, never owed
#   Acceptance claims: advisory — <reason>                          shown, never owed; without a reason it is `bound`
#   Postcondition claims: <the same three forms>                    for `postconditions` (no line = what the line above says,
#                                                                   and advisory at a Current stage of 6 or 7)
#
# INPUTS, each from a mandatory step: *.brd.json (Stage 2), architecture/build-plan.md and the ledgers (Stage 4),
# docs/progress/TEST-PLAN.md or an old path of it, test-plan.sh (Stage 5 start). The project root and <root>/app are both read.
#
# Sourced by obligation-check.sh (row `acceptance`). Run directly to list every open criterion with its text, uncapped:
#   bash bin/lib/acceptance-check.sh <project>
# Cost: one jq over all BRDs and one awk over the rest, whatever the plan's size. Bash 3.2, jq, awk; read-only.

_AC_LIB="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
type discover_brds >/dev/null 2>&1 || . "$_AC_LIB/discover-brds.sh"
type mxtk_extract_claims_tsv >/dev/null 2>&1 || . "$_AC_LIB/../../project-bin/_claims.sh"
type mxtk_test_plan_file >/dev/null 2>&1 || . "$_AC_LIB/test-plan.sh"
. "$_AC_LIB/jq-lf.sh"

# _ac_brds <root> → every BRD, in discover-brds.sh's places and in analysis/*/brd/ (coverage-preflight.sh reads both).
_ac_brds() {
  local f
  { discover_brds "$1"; for f in "$1"/analysis/*/brd/*.brd.json; do [ -f "$f" ] && printf '%s\n' "$f"; done; } | LC_ALL=C sort -u
}
# _ac_ledgers <root> → "<Module or ->TAB<file>", all four shapes (skills/coverage-ledger.md).
_ac_ledgers() {
  local b f m
  for b in "$1" "$1/app"; do
    [ -f "$b/architecture/coverage-ledger.md" ] && printf -- '-\t%s\n' "$b/architecture/coverage-ledger.md"
    for f in "$b"/architecture/modules/*/coverage-ledger/*.md "$b"/architecture/modules/*/coverage-ledger.md \
             "$b"/architecture/modules/*-coverage-ledger.md; do
      [ -f "$f" ] || continue
      m="${f#"$b"/architecture/modules/}"; m="${m%%/*}"; m="${m%-coverage-ledger.md}"
      printf '%s\t%s\n' "$m" "$f"
    done
  done
}
# _ac_test_lines <root> → "<name>TAB<line>" for each line that names a criterion: TEST-PLAN rows outside the generated
# block, and code lines under tests/. Results, reports and node_modules are not tests.
_ac_test_lines() {
  local b f
  for b in "$1" "$1/app"; do
    f="$(mxtk_test_plan_file "$b")" && awk '
      /plan-render:test-stubs BEGIN/ { s = 1 } /plan-render:test-stubs END/ { s = 0; next }
      !s && /^[ \t]*\|/ && /acceptanceCriteria|postconditions/ { split($0, c, "|"); id = c[2]; gsub(/[`* \t]/, "", id); if (id != "") print id "\t" $0 }
    ' "$b/$f"
    [ -d "$b/tests" ] && find "$b/tests" -name node_modules -prune -o -type f \
        \( -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name '*.ts' -o -name '*.scm' -o -name '*.sh' -o -name '*.py' \) \
        -exec grep -HE 'acceptanceCriteria|postconditions' {} + 2>/dev/null \
      | awk -v pre="$1/" '{ i = index(substr($0, length(pre) + 1), ":") + length(pre); f = substr($0, length(pre) + 1, i - length(pre) - 1)
          t = substr($0, i + 1); if (t ~ /^[ \t]*(\/\/|\/?\*|#|;)/) next
          id = f; if (match(t, /T-[A-Za-z0-9][A-Za-z0-9._-]*/)) id = substr(t, RSTART, RLENGTH); print id "\t" t }'
  done
  return 0
}

# _ac_test_ids <root> → every test id (T-...) in the first cell of a TEST-PLAN row outside the generated block, or in a test file.
_ac_test_ids() {
  local b f
  for b in "$1" "$1/app"; do
    f="$(mxtk_test_plan_file "$b")" && awk -F'|' '
      /plan-render:test-stubs BEGIN/ { s = 1 } /plan-render:test-stubs END/ { s = 0; next }
      !s && /^[ \t]*\|/ { id = $2; gsub(/[`* \t\r]/, "", id); if (id ~ /^T-[A-Za-z0-9]/) print id }' "$b/$f"
    [ -d "$b/tests" ] && find "$b/tests" -name node_modules -prune -o -type f \
        \( -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name '*.ts' -o -name '*.scm' -o -name '*.sh' -o -name '*.py' \) \
        -exec grep -hoE 'T-[A-Za-z0-9]([A-Za-z0-9_-]|\.[A-Za-z0-9])*' {} + 2>/dev/null \
      | sed -E 's/-+$//;h;s/\.[a-z].*$//;x;G'   # an id may hold a dot (T-F001.2); a file named T-14 plus an extension names T-14 as well
  done | LC_ALL=C sort -u
  return 0
}

# _ac_modes <register lines> <current stage> → per key, "a" (acceptanceCriteria) and "p" (postconditions):
#   key  BOUND|ADVISORY  why it is advisory  modules closed before the rule  a note to print  a note for a FAIL
_ac_modes() {
  printf '%s\n' "$1" | LC_ALL=C awk -F'\t' -v stage="${2:-}" '
    function out(k, name,    s, from, r, c, note, new) {
      s = "bound"; from = name; c = note = new = ""
      if (k in v) s = v[k]
      else if (k == "p" && ("a" in v) && (tolower(v["a"]) ~ /^advisory/ || stage !~ /^[67]$/)) { s = v["a"]; from = "Acceptance claims" }
      else if (stage ~ /^[67]$/) { print k "\tADVISORY\tno " name ": line and Current stage is " stage "; write `" name ": bound` in PROJECT.md to owe it\t\t"; return }
      if (tolower(s) ~ /^advisory/) {
        r = substr(s, 9); gsub(/—|–/, "", r); gsub(/[ \t\r.,:;()_*`-]/, "", r)     # a dash is no reason
        if (r != "") { print k "\tADVISORY\tregister: " from ": " s "\t\t"; return }
        note = "`" from ": advisory` has no reason, so it does not count; write `" from ": advisory — <reason>`" }
      if (tolower(s) ~ /closed before this rule:/) { c = s; sub(/^.*[Rr]ule:/, "", c) }
      if (k == "p" && !(k in v)) new = "postconditions are owed since 2026-12-24 (#179) and PROJECT.md has no `" name ":` line yet; run bin/sync-project.sh <project>: it writes the line and exempts the modules already closed"
      print k "\tBOUND\t\t" c "\t" note "\t" new }
    $1 == "acceptance claims" && !("a" in v) { v["a"] = $2 }
    $1 == "postcondition claims" && !("p" in v) { v["p"] = $2 }
    END { out("a", "Acceptance claims"); out("p", "Postcondition claims") }'
}

# mxtk_acceptance_scan <root> <register-lines "key<TAB>value", key lowercased> <built modules, one per line> [current stage]
# Prints one TSV line per criterion:  STATE  modules  pointer  why  tests  text
# and an 8th column for a never/only/once/final/per user criterion: "rule" when its exact claim lines name no guard,
# "untested" when they name a guard and no test id that a plan or test file has; else "-".
#   STATE  OK | WAIVED | CLOSED (module closed before the rule) | FAIL (owed now) | LATER (its module is not built yet) |
#          ADVISORY (its key's register line says so)
# rc 0 scanned (no lines = neither key anywhere) · 2 could not read (reason on stdout)
mxtk_acceptance_scan() {
  local root="$1" reg="$2" built="$3" brds t rc b m f
  brds="$(_ac_brds "$root")"; [ -n "$brds" ] || return 0
  # A project whose BRDs never use either key stops here, before jq.
  ( set -f; IFS=$'\n'; grep -lE '"(acceptanceCriteria|postconditions)"' $brds ) >/dev/null 2>&1 || return 0
  command -v jq >/dev/null 2>&1 || { echo "jq not found"; return 2; }
  t="$(mktemp -d "${TMPDIR:-/tmp}/acceptance.XXXXXX")" || { echo "no temp dir"; return 2; }
  ( set -f; IFS=$'\n'
    # shellcheck disable=SC2086
    jq -r '(input_filename | sub(".*[/\\\\]"; "") | sub("\\.brd\\.json$"; "")) as $stem | . as $d
      | def s: tostring | gsub("[\t\r\n]"; " ");
        ([$stem, ($stem | split("-")[0]), ($d.id? // empty | strings)] | unique | join(",")) as $ids
      | ([$d.modules?, $d.module?] | flatten | map(if type == "object" then .name else . end | strings) | unique | join(",")) as $mods
      | paths as $p | select(any($p[]; . == "acceptanceCriteria" or . == "postconditions"))
      | select(getpath($p) | type | IN("object", "array") | not)
      | [$stem, $ids, $mods, "/" + ($p | map(tostring) | join("/")), (getpath($p) | s)[0:90],
         (if (getpath($p) | s | gsub("\\bat once\\b"; ""; "i") | test("\\b(never|only|once|final|per user)\\b"; "i")) then "rule" else "-" end)] | join("\t")' $brds > "$t/leaves" 2> "$t/err" )
  rc=$?
  if [ "$rc" -ne 0 ]; then echo "a BRD could not be read ($(head -1 "$t/err" | cut -c1-160))"; rm -rf "$t"; return 2; fi
  {
    for b in "$root" "$root/app"; do
      [ -f "$b/architecture/build-plan.md" ] || continue
      tr -d '\r' < "$b/architecture/build-plan.md" > "$t/plan"   # _claims.sh does not read a bare pointer that ends in CR
      mxtk_extract_claims_tsv "$t/plan" 2>/dev/null \
        | awk -F'\t' -v plan="$t/plan" 'BEGIN { while ((getline l < plan) > 0) if (++n && match(tolower(l), /guard[ \t]*:[ \t]*[^ \t;)]/)) { r = substr(l, RSTART)
              g[n] = tolower(r) ~ /^guard[ \t]*:[ \t]*none([^a-z0-9_]|$)/ ? "none" : "guard"
              # a dot belongs to the id only between two of its characters: "T-14..T-16" is two ids; "T-14.The" is T-14 and a new sentence
              while (match(r, /T-[A-Za-z0-9]([A-Za-z0-9_-]|\.[A-Za-z0-9])*/)) { id = substr(r, RSTART, RLENGTH); r = substr(r, RSTART + RLENGTH)
                sub(/-+$/, "", id); g[n] = g[n] " " id; if (sub(/\.[A-Za-z][a-z].*$/, "", id)) g[n] = g[n] " " id } } }
            { print "P\t-\t-\t" $5 "\t" $4 "\t" g[$2] }'
    done
    _ac_ledgers "$root" | while IFS=$'\t' read -r m f; do
      b="${f##*/}"
      # The tables of coverage-check.sh: a header whose first cell is "pointer", 7 columns BUILDABLE, 3 NON-BUILDABLE.
      awk -v m="$m" -v s="${b%.md}" '
        { t = $0; sub(/\r$/, "", t); gsub(/^[ \t]+|[ \t]+$/, "", t) }
        t !~ /^\|.*\|$/ { k = ""; next }
        { gsub(/\\\|/, "/", t); sub(/^\|/, "", t); sub(/\|$/, "", t); n = split(t, c, "|"); p = c[1]; gsub(/[`]/, "", p); gsub(/^[ \t]+|[ \t]+$/, "", p) }
        tolower(p) == "pointer" { k = (n == 7 ? "L" : (n == 3 ? "N" : "")); next }
        k != "" && p !~ /^:?-+:?$/ { sub(/[ \t]*\([0-9]+\)$/, "", p); q = split(p, a, ","); for (i = 1; i <= q; i++) { sub(/[ \t]*\([0-9]+\)[ \t]*$/, "", a[i]); print k "\t" m "\t" s "\t" a[i] "\t" } }
      ' "$f"
    done
  } > "$t/claims"
  _ac_test_lines "$root" > "$t/tests"
  # The ids a claim line's refusal test may name: the plan's own rows, and whatever a file under tests/ mentions. Read only
  # when a claim line names a guard.
  : > "$t/ids"
  ! awk -F'\t' '$6 ~ /^guard/ { f = 1; exit } END { exit !f }' "$t/claims" || _ac_test_ids "$root" > "$t/ids"
  printf '%s\n' "$reg" | grep -E '^waived obligation acceptance' > "$t/reg"
  _ac_modes "$reg" "${4:-}" > "$t/modes"
  printf '%s\n' "$built" > "$t/built"
  LC_ALL=C awk -F'\t' '
    function trim(x) { gsub(/^[ \t]+|[ \t]+$/, "", x); return x }
    # brd(<id>, <path>, <module>, <ledger file stem>) → the one BRD a pointer means, "" when none or not one.
    # A bare /pointer means the BRD its ledger file is named after, else the only BRD holding that path (of its module).
    function brd(id, path, mod, stem,    i, hit, n, mh, mn) {
      if (id != "") return (id in byid) ? byid[id] : ""
      if (stem in byid) return byid[stem]
      for (i = 1; i <= nb; i++) if ((B[i], path) in node) { hit = B[i]; n++; if ((B[i], tolower(mod)) in inmod) { mh = B[i]; mn++ } }
      return n == 1 ? hit : (mn == 1 ? mh : "")
    }
    function split_ptr(p) { ID = ""; if (p !~ /^\//) { ID = p; sub(/\/.*/, "", ID); p = substr(p, length(ID) + 1) } return p }
    function words(s, b,    i, n, a, o) {   # the modules of BRD b that a plan row names as a word
      n = split(mods[b], a, ","); for (i = 1; i <= n; i++) if (s ~ ("(^|[^A-Za-z0-9_])" a[i] "([^A-Za-z0-9_]|$)")) o = o (o == "" ? "" : ",") a[i]
      return o }
    # waiver(<leaf>, <modules>, <BRD>) → the reason: for the pointer, any element above it, its BRD, all its modules, or all
    function up(p) { while (p != "") { if (p in W) return W[p]; if (!sub(/\/[^\/]*$/, "", p)) return "" } return "" }
    function waiver(leaf, own, b,    i, n, a, r) {
      if ("" in W) return W[""]
      n = split(ids[b], a, ","); for (i = 1; i <= n; i++) if ((r = up(tolower(a[i] leaf))) != "") return r
      if (nb == 1 && (r = up(substr(tolower(leaf), 2))) != "") return r
      n = split(own, a, ","); r = ""
      for (i = 1; i <= n; i++) { if (!(tolower(a[i]) in W)) return ""; r = W[tolower(a[i])] }
      return r }
    pass == 1 { b = $1; if (!(b in ids)) { B[++nb] = b; ids[b] = $2; mods[b] = $3
                  n = split($2, a, ","); for (i = 1; i <= n; i++) { if (!(a[i] in byid)) byid[a[i]] = b; else if (byid[a[i]] != b) byid[a[i]] = "" }
                  pid[b] = b; for (i = 1; i <= n; i++) if (a[i] ~ /^F[0-9]+$/) pid[b] = a[i]
                  n = split($3, a, ","); for (i = 1; i <= n; i++) inmod[b, tolower(a[i])] = 1 }
                L[++nl] = b; P[nl] = $4; T[nl] = $5; R[nl] = $6; p = $4; while (p != "") { node[b, p] = 1; sub(/\/[^\/]*$/, "", p) } next }
    pass == 2 { gsub(/\r/, ""); p = split_ptr(trim($4)); w = sub(/\/\*$/, "", p); if (p ~ /\*/) next
                b = brd(ID, p, $2, $3); if (b == "") { if (p ~ /acceptanceCriteria|postconditions/) vague[p] = 1; next }
                own = $2 == "-" ? words($5, b) : $2
                if ($1 == "N") { led[b, p] = 1; next }
                if (!w) exact[b, p] = 1; else wild[b, p] = 1
                if ($6 != "") { guarded[b, p] = 1; n = split($6, a, " "); if (a[1] == "none") refused[b, p] = 1
                                for (i = 2; i <= n; i++) if (a[i] in tid) refused[b, p] = 1 }
                if (own != "" && ($2 != "-" || !((b, p) in owner))) owner[b, p] = own
                next }
    pass == 3 { s = $0; sub(/^[^\t]*\t/, "", s)          # every whole pointer token on the line, with or without a BRD id
                while (match(s, /[A-Za-z0-9_.-]*\/[A-Za-z0-9_.\/-]*(acceptanceCriteria|postconditions)[A-Za-z0-9_.\/-]*/)) {
                  p = substr(s, RSTART, RLENGTH); nx = substr(s, RSTART + RLENGTH, 1); s = substr(s, RSTART + RLENGTH)
                  if (nx == "*") continue
                  sub(/[.\/-]+$/, "", p); p = split_ptr(p); b = brd(ID, p, "", "")
                  if (b != "" && !((b, p, $1) in tseen)) { tseen[b, p, $1] = 1; test[b, p] = test[b, p] (test[b, p] == "" ? "" : ", ") $1 } }
                next }
    pass == 7 { tid[$1] = 1; next }
    pass == 6 { if ($2 == "ADVISORY") adv[$1] = 1
                n = split($4, a, /[ \t]*[,;][ \t]*/); for (i = 1; i <= n; i++) closed[$1, tolower(trim(a[i]))] = 1; next }
    pass == 4 { k = $1; sub(/^waived obligation acceptance/, "", k); if (k != "" && k !~ /^\//) next
                gsub(/^\/+|\/+$/, "", k); W[k] = $2; next }
    { if ($0 != "") { built[tolower($0)] = 1; anybuilt = 1 } }
    END {
      for (i = 1; i <= nl; i++) {
        b = L[i]; p = P[i]; key = p ~ /\/acceptanceCriteria(\/|$)/ ? "a" : "p"; own = via = ledg = why = ""
        for (q = p; q != ""; ) {                          # the pointer itself, then every element above it
          if (own == "" && (b, q) in owner) own = owner[b, q]
          if (via == "" && (b, q) in wild) via = pid[b] q "/*"
          if ((b, q) in led) ledg = 1
          if (!sub(/\/[^\/]*$/, "", q)) q = "" }
        if (own == "") own = mods[b]
        ex = (b, p) in exact; ts = test[b, p]
        if (!ex) why = via != "" ? "only through " via : (ledg ? "NON-BUILDABLE in the ledger, no register waiver" : \
                       (p in vague ? "a pointer without a BRD id, and several BRDs have it" : "claimed by no row"))
        if (ts == "") why = why (why == "" ? "" : "; ") "no test names it"
        n = split(own, a, ","); due = n ? ("all" in built) : anybuilt; cl = n
        for (j = 1; j <= n; j++) { if (tolower(a[j]) in built) due = 1; if (!((key, tolower(a[j])) in closed)) cl = 0 }
        w = waiver(p, own, b)
        st = key in adv ? "ADVISORY" : w != "" ? "WAIVED" : (cl ? "CLOSED" : (why == "" ? "OK" : (due ? "FAIL" : "LATER")))
        print st "\t" (own == "" ? "-" : own) "\t" pid[b] p "\t" (w != "" ? w : why) "\t" (ex ? 1 : 0) "\t" (ts == "" ? "-" : ts) "\t" T[i] "\t" (R[i] != "rule" ? "-" : (!((b, p) in guarded) ? "rule" : ((b, p) in refused ? "-" : "untested")))
      } }
  ' pass=1 "$t/leaves" pass=7 "$t/ids" pass=2 "$t/claims" pass=3 "$t/tests" pass=4 "$t/reg" pass=6 "$t/modes" pass=5 "$t/built"
  rm -rf "$t"
}

# mxtk_acceptance_row <root> <register lines> <built modules> <skill> [current stage] — the obligation line. Sets MXTK_AC_VERDICT
# (PASS|PENDING|FAIL|FAULT|"") and MXTK_AC_FAIL (one phrase for gate-check's Stage 5) for the caller.
mxtk_acceptance_row() {
  local root="$1" reg="$2" built="$3" skill="$4" stage="${5:-}" out rc modes notes adv plan="" b sum v
  MXTK_AC_VERDICT=""; MXTK_AC_FAIL=""
  out="$(mxtk_acceptance_scan "$root" "$reg" "$built" "$stage")"; rc=$?
  if [ "$rc" -ne 0 ]; then
    printf 'Obligation %-10s FAULT — cannot evaluate, which is not a pass: %s (%s)\n' acceptance "$out" "$skill"; MXTK_AC_VERDICT=FAULT; return 0
  fi
  if [ -z "$out" ]; then
    printf 'Obligation %-10s N/A — 0 acceptance criteria: no BRD has an acceptanceCriteria or postconditions list (%s)\n' acceptance "$skill"; return 0
  fi
  for b in "$root" "$root/app"; do [ -f "$b/architecture/build-plan.md" ] && plan=1; done
  sum="$(printf '%s\n' "$out" | awk -F'\t' '{ n[$1]++; if ($5) e++; if ($6 != "-") t++; if ($5 && $6 != "-") k++; if ($3 !~ /\/acceptanceCriteria(\/|$)/) p++ } END {
    printf "acceptance criteria claimed exactly: %d of %d%s; named by a test: %d of %d; both: %d", e, NR, (p ? " (" p " of them postconditions)" : ""), t, NR, k
    if (n["WAIVED"]) printf "; %d waived in the register", n["WAIVED"]; if (n["CLOSED"]) printf "; %d in modules closed before this rule", n["CLOSED"] }')"
  # Why the criteria that are not owed are not owed: only for keys the BRDs have. An `advisory` without a reason is always said.
  modes="$(_ac_modes "$reg" "$stage")"
  notes="$(printf '%s\n' "$modes" | cut -f5)"
  modes="$(printf '%s\n' "$modes" | awk -F'\t' -v has="$(printf '%s\n' "$out" | awk -F'\t' '{ print ($3 ~ /\/acceptanceCriteria(\/|$)/ ? "a" : "p") }' | sort -u | tr -d '\n')" 'index(has, $1)')"
  adv="$(printf '%s\n' "$modes" | awk -F'\t' '$3 != "" && !($3 in s) { s[$3] = 1; o = o (o == "" ? "" : "; ") $3 } END { print o }')"
  v="$(printf '%s\n' "$out" | awk -F'\t' '{ s[$1] = 1 } END { print ("FAIL" in s) ? "FAIL" : (("LATER" in s) ? "PENDING" : (("OK" in s) ? "PASS" : (("WAIVED" in s) ? "WAIVED" : (("ADVISORY" in s) ? "ADVISORY" : "ADOPTED")))) }')"
  [ -z "$adv" ] || case "$v" in
    ADVISORY) sum="$sum — $adv" ;;
    *) sum="$sum; $(printf '%s\n' "$out" | grep -c '^ADVISORY') advisory, not owed ($adv)" ;;
  esac
  if [ "$v" = PENDING ] && [ -z "$plan" ]; then
    printf 'Obligation %-10s NOT YET DUE — no architecture/build-plan.md yet; %s (%s)\n' acceptance "$sum" "$skill"; return 0
  fi
  printf 'Obligation %-10s %s — %s (%s)\n' acceptance "$v" "$sum" "$skill"
  # The postconditions rule is new to a project that has not synced since: say so where it turns Stage 5 red.
  [ "$v" != FAIL ] || notes="$notes
$(printf '%s\n' "$modes" | cut -f6)"
  printf '%s\n' "$notes" | awk '$0 != "" && !($0 in s) { s[$0] = 1; printf "Obligation %-10s   NOTE: %s\n", "acceptance", $0 }'
  printf '%s\n' "$out" | awk -F'\t' -v key=acceptance '$1 ~ /^(OK|FAIL|LATER)$/ && $8 == "rule" { if (++n <= 6) l = l (n > 1 ? ", " : "") $3 }
    END { if (n) printf "Obligation %-10s   NOTE: %d criteria say never, only, once, final or per user and their claim line names no guard: %s%s. The row that claims one builds what stops the breach too, and says so there: <pointer> (guard: <flow, access rule or index>) (brd-to-build-plan.md Step 5b)\n", key, n, l, (n > 6 ? ", +" n - 6 " more" : "") }'
  printf '%s\n' "$out" | awk -F'\t' -v key=acceptance '$1 ~ /^(OK|FAIL|LATER)$/ && $8 == "untested" { if (++n <= 6) l = l (n > 1 ? ", " : "") $3 }
    END { if (n) printf "Obligation %-10s   NOTE: %d guard(s) named with no refusal test: %s%s. A named guard can be missing, never called, or let a second attempt through: plan one test that tries the breach and is refused, and name it on the claim line: (guard: <flow, access rule or index>; refused by: T-14)\n", key, n, l, (n > 6 ? ", +" n - 6 " more" : "") }'
  case "$v" in PASS) MXTK_AC_VERDICT=PASS; return 0 ;; FAIL|PENDING) MXTK_AC_VERDICT="$v" ;; *) return 0 ;; esac
  printf '%s\n' "$out" | awk -F'\t' -v cap="${COVERAGE_CHECK_CAP:-40}" '
    $1 != "FAIL" && $1 != "LATER" { next }
    { k = ($1 == "FAIL" ? "OPEN" : "OPEN, module not built yet") " in " $2; if (!(k in n)) o[++m] = k; n[k]++; if (++all <= cap) l[k] = l[k] "\n      " $3 " (" $4 ")" }
    END { for (i = 1; i <= m; i++) printf "Obligation %-10s   %s, %d:%s\n", "acceptance", o[i], n[o[i]], l[o[i]]
          if (all > cap) printf "      ... %d more, capped at %d\n", all - cap, cap }'
  printf 'Obligation %-10s   FIX: give each its own line under its plan row'"'"'s claims: (the wildcard may stay), then name it in the TEST-PLAN.md row that proves it; or --waive acceptance/<pointer> --reason "...". Full list with the text: bash bin/lib/acceptance-check.sh <project>\n' acceptance
  [ "$v" = FAIL ] && MXTK_AC_FAIL="$(printf '%s\n' "$out" | awk -F'\t' '$1 == "FAIL" { n++; if (n <= 4) l = l (n > 1 ? ", " : "") $3 } END { printf "%d of %d acceptance criteria not claimed one by one with a named test: %s%s", n, NR, l, (n > 4 ? ", +" n - 4 " more" : "") }')"
  return 0
}

if [ "${BASH_SOURCE[0]:-$0}" = "$0" ]; then
  set -uo pipefail
  [ -d "${1:-}" ] || { echo "usage: bash bin/lib/acceptance-check.sh <project>" >&2; exit 2; }
  . "$_AC_LIB/obligation-check.sh"
  _ob_register_norm "$1/PROJECT.md"; _ob_scm_pages "$1"
  _ac_out="$(mxtk_acceptance_scan "$1" "$_OB_REG_NORM" "$(_ob_written_modules "$1")" "$(_ob_current_stage "$1/PROJECT.md")")" || { echo "FAULT: $_ac_out" >&2; exit 2; }
  [ -n "$_ac_out" ] || { echo "0 acceptance criteria: no BRD has an acceptanceCriteria or postconditions list"; exit 0; }
  printf '%s\n' "$_ac_out" | awk -F'\t' '$1 == "FAIL" || $1 == "LATER" { print $3 "\t" $2 "\t" $4 "\t" $7; n++ } $5 { e++ }
    END { printf "acceptance criteria claimed exactly: %d of %d; open: %d\n", e, NR, n }'
fi
