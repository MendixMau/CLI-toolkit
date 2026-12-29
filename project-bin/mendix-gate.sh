#!/bin/sh
# bin/mendix-gate.sh check|build|all [<row>] [--keep] — the mechanical gates of a build row, on the SAVED project.
#
#   check  `mendix app check <mpr> --gnu --fail-on error` (`mendix check` before 0.0.11-beta): must report 0 errors. ~2 s.
#          After EVERY row. The command words come from mendix_cmds (bin/mendix-bin.sh), so 0.0.7 and 0.0.11 both work.
#   build  `mendix app build <mpr> -o <fresh dir>/app.zip` (create-portable-package before 0.0.11): MxBuild, the final check (Mendix CLI's
#          own checks do not cover every platform rule: CE0117, CE2729, CE0495 were seen only by MxBuild).
#          ~90 s on a blank app. After each module's last row, before every app start for a test, and at
#          Stage 6/7 close. The output dir is a NEW mktemp dir outside the project: a build whose output sat next to
#          the project once deleted the whole project folder. The ~370 MB zip is deleted afterwards unless --keep.
#          Exit 0 with a zip is not enough: a non-zero exit (0.9 says 9 for "MxBuild failed", its help says 64) or
#          MxBuild's <out>.errors.json listing an error is FAIL. "Component Host failed to start" (MxBuild 11.18.0's
#          web-extension host, seen on a first build) is retried once.
#          Not a release and no --run: bin/warm-build.py first, a kept MxBuild that skips the ~30 s each new MxBuild
#          idles. It can only PASS; whatever else it meets, this gate builds cold and that decides. MXTK_WARM_BUILD=0: off.
#   all    check, then build.
#   lint <Module>...  the CLI's warnings, notes and best-practice findings (MXP, MXS), which `check` counts but never shows.
#          At module close. Advisory: prints the count per code, writes every finding to docs/progress/lint-<Module>.txt,
#          exit 0 with findings, no GATE-LOG row (a newer row would make the Stage 6 proofs stale). Never with --gnu: 0.9.0-beta
#          then drops the best-practice findings without a word. A module name the project does not hold is exit 2, because the
#          CLI answers "no errors" for it, exit 0. Exit 1: an error-level finding. A CLI without --best-practice: SKIP.
#          Then five rules `app check` has no equal of, through mxcli if it is installed (MXCLI=<path>, else PATH; else SKIP), on a
#          temp copy, one mxcli run per module (~4 s each), exit code unchanged: CONV020 created, never saved · ERR001 error swallowed · MPR018 model name typed as
#          text (in a decision or call) · SEC008 personal data readable without a row filter · SEC011 page filter over an association
#          the role may not read (the page fails at Production).
#   model-checks  bin/model-checks.scm: how many attributes a flow or page filters or sorts on have no index (N of M, app
#          rule 9), and each commit, delete, retrieve or call to a flow that commits or deletes inside a loop. ~4 s, reads only: --dry-run
#          takes no write lock, so it also runs while bin/mendix-serve.sh holds the project (the saved model is read). Runs by
#          itself at the end of `lint` and of a passing release build. Writes docs/progress/model-checks.txt (apps/<App>/:
#          model-checks-<App>.txt), which bin/gate-check.sh <root> 6 reads in place of a handwritten app-rule 9 line. A run
#          that could not read the model writes BLIND, never a PASS, over a result of an older model; one of this model stays. Report only: findings are
#          exit 0, BLIND is exit 2, lint and build keep their own exit code, no GATE-LOG row (as lint).
#   risk-checks  bin/risk-checks.scm: what an anonymous or outside user role may write or delete on whole entities, and which
#          buttons delete without a question. Its header says what each finding means and what it cannot see. Runs where
#          model-checks runs, the same way (--dry-run, report only: findings exit 0, BLIND exit 2, no GATE-LOG row). Writes
#          docs/progress/risk-checks.txt (apps/<App>/: risk-checks-<App>.txt). `Outside roles: <names>` or `none` in PROJECT.md
#          says which roles are outside; without it that is a guess, printed as one. A finding a person accepts: a line
#          `ACCEPTED-RISK:` in docs/progress/DECISIONS.md. No tool reads that line, and the finding stays in the list.
#   test [<Module>|<Module.TEST_x>]... [--configuration <name>]  the unit rung: `mendix app test <mpr> ... --json`
#          (native testflows, Mendix 11.18+; builds and starts the app, ~55 s a call, so name a module, not each test).
#          PASS only on exit 0 AND passed >= 1 with 0 failed/errors. No testflows ("No testflows found", exit 0) is
#          PENDING (exit 3), never green. Exit 1: FAIL with each failed/errored test and its assertion message. Exit 3
#          (a named testflow does not exist) or any other code: COULD NOT RUN (exit 2). One runtime at a time: the run
#          uses the configuration's ports (MXTK_TEST_CONFIGURATION names one), so stop the warm app first if they clash.
#          --row <id> | --module <Module> say what the run is for, --why "<reason>" overrules bin/test-guard.js (header
#          there; `Test guard: on` in PROJECT.md makes it refuse). A refusal is exit 2 and writes no GATE-LOG row.
#   upgrade <version>  `mendix app convert --target-version <version> -p` (0.0.11: --to) on the app folder, then deletes
#          .mendix-cache/cli/cache (after an in-place convert 0.9.0-beta refused writes to the app's own modules as
#          "imported", MML5008, until it was gone), then the check gate. A WRITE: refused while a server or another
#          writer holds the app.
#   layout [--domain-models]  Studio Pro's auto layout (bin/layout-app.scm) on every microflow/nanoflow/rule of the app's own
#          modules, parameter labels and empty branches made readable, then (save!) and check. A WRITE: the lead only, on a new app (it moves flows a person arranged too); refused on check
#          errors and while bin/mendix-serve.sh holds the project (then: layout --body through apply, (save!), check).
#          No change: no GATE-LOG row (Stage 6 proofs stay fresh). No layout-microflow! in this CLI, or no own module to
#          lay out (all marked imported): SKIP, exit 0.
#   layout <Module>|all --changed  the same, only for the microflows, nanoflows and rules that are new or have other steps or lines than
#          at the start of the module (`all`: than at the last layout, else the newest brief; `release`: than at the last layout, none known: nothing); no other flow is touched. Nobody has to run it: bin/journeys-run.js
#          --module does before it tests, and `build release` before it builds. Also with the MCP server up (through it). Nothing to
#          move: nothing is written but docs/progress/LAYOUT-LOG.tsv (what is in place, by commit and steps). Else save, check, and a
#          running app reloaded. What cannot run is a NOTE, exit 0. Off: `Auto layout: off` in PROJECT.md, or a pre-judge line in STAGE6-CLOSE.md.
#   build release | build <App>:release | build ... --run   also START the package once, the way production would
#          (unzipped in the same temp dir, its own free ports, no CONSTANTS_*/RUNTIME_* from the shell, a generated
#          compliant RUNTIME_ADMINUSER_PASSWORD), one PASS/FAIL line each: started and / answers 200 with every constant
#          resolved; /debugger/ 404; no demo/seed constant true and no seed line in the log; the generated MxAdmin
#          password signs in (200, positive control) and the model's dev one gets 401. Then it is stopped. No Java or no
#          Python: "package start NOT RUN: <why>" and the gate result stands on the build alone; a package that does not
#          unzip cleanly is a FAIL. MXTK_PKG_WAIT (240) s.
#          MXTK_PKG_ENV=<file>: the production CONSTANTS_<MODULE>_<NAME>=value lines, as a deployment would set them.
#
# RELEASE STRIP. A build with --keep or --run (so `build release`) makes the package production-clean
# (`mendix-gate.sh release-strip <app.zip|dir>` runs it alone), then re-reads it and FAILs the gate if it is not:
#   etc/configurations/*.conf  the dev MicroflowConstants custom setting removed (B-2: it replaced the constants of
#                              etc/constants/defaults.conf -> "Could not find value for constant", field round 3); the
#                              runtime.params.MicroflowConstants { } block of dev overrides emptied, so constants fall
#                              back to the model defaults and CONSTANTS_* env; DTAPMode D -> P; run-settings.scm's dev
#                              SessionTimeout 60000 / ClusterManagerActionInterval 10000 removed (other values stay).
#   etc/StudioPro.conf         DTAPMode D -> P (the package template always writes D); the model's MxAdmin and debugger
#                              passwords removed: the deployment sets RUNTIME_ADMINUSER_PASSWORD, and P mode refuses to
#                              start without a compliant one.
#   demo sign-in tiles         never in a package (bin/demo-login-tiles.sh): refused before the build when they are in the
#                              app, and FAIL (exit 3, package deleted) when the finished package holds them.
# Why: 3 of 4 builds (2026-12-15) shipped DTAPMode D packages with DemoSeedOnStart = "true" overrides; a judge signed
# in as MxAdmin with the 1-character dev password. The dev runtime keeps them (run-settings.scm, B-3): only the
# package is stripped. Shared with SampleAppD's strip (3fc404f) and KYB's leak check (a removed value still in etc/ WARNs).
#
# Both read the saved files, so they work while bin/mendix-serve.sh holds the project. (save!) first: an unsaved
# change is not gated. Every run appends one line to docs/progress/GATE-LOG.tsv (time, row, gate, result, seconds).
# Exit: 0 pass · 1 gate failed (errors listed) · 2 could not run · 3 test: PENDING (no testflows).
# ONE WRITER (layout, upgrade): <App>.mpr.lock held by another process (Studio Pro, an MCP server this kit did not start)
# refuses the write before it starts (mendix_lock_check in bin/mendix-bin.sh); a CLI exit 7 reads the same way.
# A script run's exit 0 is never "clean": a saved transaction that adds errors exits 0, and a security gap showed only as
# a warning in its report (CW8437) while app check and MxBuild found 21 CE2729 errors. The check gate is the full
# `app check`, after every row (SPIKE-118, 0.9.0-beta).
# MERGE MARKER: check and build FAIL, before the CLI runs, while a `modeler-merge-marker` file sits beside the .mpr
# the gate resolved (find_project_mpr: ./, app/, apps/<App>/ or MENDIX_PROJECT). `mendix legacy merge` (0.0.7: `merge`) writes that 0-byte
# file on a conflict it cannot resolve (exit 2, "1 conflict left in MINE, which keeps mine's side"); `mendix check`
# still says 0 errors and a CLI (save!) keeps the file, so without this a PASS was recorded on an unfinished merge
# (PR #47 probe 3 on 11.16.1; re-run on 0.0.7-beta, 2026-12-11: same). Only the PASS is refused: resolve in Studio
# Pro (marker removal there UNVERIFIED), or restore the .mpr from git AND delete the untracked marker, then re-run.
# `all` stops at the check FAIL. STOP row: skills/mendixcli-existing-app.md.
root=$(cd "$(dirname "$0")/.." && pwd)
find_py() {  # a Python 3, probed by running it (the Store alias stub on Windows answers `command -v` too)
  for _c in "${PYTHON:-}" python3 python py; do  # portability-ok: this IS the interpreter probe
    [ -n "$_c" ] || continue
    case "$(command -v "$_c" 2>/dev/null)" in *WindowsApps*|*windowsapps*) continue ;; esac
    "$_c" -c 'import sys; sys.exit(0 if sys.version_info[0] == 3 else 1)' >/dev/null 2>&1 && { echo "$_c"; return 0; }
  done; return 1
}

# release_strip <app.zip | unzipped package dir> [<dev-admin-pw file>] → makes the package production-clean (header,
# "RELEASE STRIP"), then re-reads it: prints one line per file and `release strip: production-clean` or a FAIL line.
# Return 0 clean · 1 not clean · 2 could not run (no Python 3). The removed MxAdmin password goes to <file> (0600)
# only when one is named (the package start check signs in with it and must be refused); it is never printed.
release_strip() {
  py=$(find_py) || { echo "release strip NOT RUN (no Python 3): the package still runs as DTAPMode D with the model's admin password"; return 2; }
  "$py" - "$@" <<'PYEOF'
import io, json, os, re, shutil, sys, zipfile
src = sys.argv[1]; pwout = sys.argv[2] if len(sys.argv) > 2 else ''
DTAP = re.compile(r'^([ \t]*(?:runtime\.params\.)?)"?DTAPMode"?[ \t]*[=:][ \t]*"?([A-Za-z]*)"?[ \t]*((?:#|//).*)?$')
VDTAP = re.compile(r'\bDTAPMode"?[ \t]*[=:][ \t]*"?([A-Za-z]+)')  # verify: any form, inline ones the strip cannot rewrite
CCP = re.compile(r'^[ \t]*(?:runtime\.params\.)?ClientCertificatePasswords[ \t]*=[ \t]*(.*?)[ \t]*$')
PW = re.compile(r'^[ \t]*(?:runtime\.)?(adminUser|debugger)\.password[ \t]*=[ \t]*(.*?)[ \t]*$')
MFC = re.compile(r'^[ \t]*MicroflowConstants[ \t]*=[ \t]*"')
BLOCK = re.compile(r'^[ \t]*runtime\.params\.MicroflowConstants[ \t]*\{[ \t]*$')
KEY = re.compile(r'^[ \t]*"?([^"=]+?)"?[ \t]*=')
# run-settings.scm's dev session values (a dead browser frees its seat in ~66 s): stripped only at these exact values,
# so a project's own production SessionTimeout stays. Captured form: `SessionTimeout = "60000"` in runtime.params.
DEVSESS = re.compile(r'^[ \t]*(?:runtime\.params\.)?"?(SessionTimeout|ClusterManagerActionInterval)"?[ \t]*[=:][ \t]*"?([0-9]+)"?[ \t]*((?:#|//).*)?$')
DEVVAL = {'SessionTimeout': '60000', 'ClusterManagerActionInterval': '10000'}
def devsess(ln):
    m = DEVSESS.match(ln)
    return m.group(1) + ' ' + m.group(2) if m and DEVVAL[m.group(1)] == m.group(2) else ''
NONE = '  # no overrides specified, using default values'
def unq(v):
    v = v.strip()
    if len(v) >= 2 and v[0] == v[-1] == '"':
        try: return json.loads(v)
        except ValueError: return v[1:-1]
    return v
def target(name):
    n = name.replace('\\', '/')
    return n.endswith('etc/StudioPro.conf') or ('etc/configurations/' in n and n.endswith('.conf'))
secrets = []; dev_admin = [None]
def strip(name, text):
    nl = '\r\n' if '\r\n' in text else '\n'
    out, notes, body, inb, mfc, over, pw, ccp, dses = [], [], [], False, 0, [], [], 0, []
    for ln in text.splitlines():
        s = ln.strip()
        if inb:
            if s != '}': body.append(ln); continue
            inb = False
            keys = [KEY.match(b).group(1) for b in body if b.strip() and not b.strip().startswith('#') and KEY.match(b)]
            if keys:
                over += keys; out.append(NONE)
                for b in body:
                    m = KEY.match(b)
                    if m and re.search(r'pass|secret|key|token|pwd', m.group(1), re.I):
                        v = unq(b.split('=', 1)[1])
                        if len(v) >= 6: secrets.append(v)
            else: out.extend(body)
            out.append(ln); continue
        if BLOCK.match(ln): inb = True; body = []; out.append(ln); continue
        if MFC.match(ln): mfc += 1; continue
        if devsess(ln): dses.append(devsess(ln)); continue
        m = PW.match(ln)
        if m:
            v = unq(m.group(2)); pw.append(m.group(1))
            if v:
                if len(v) >= 6: secrets.append(v)
                if m.group(1) == 'adminUser': dev_admin[0] = v
            continue
        m = CCP.match(ln)
        if m and unq(m.group(1)):  # an empty "" carries nothing and stays, as the vendor writes it
            ccp += 1; v = unq(m.group(1))
            if len(v) >= 6: secrets.append(v)
            continue
        m = DTAP.match(ln)
        if m and m.group(2).upper() != 'P':
            notes.append('DTAPMode %s -> P' % m.group(2))
            out.append(m.group(1) + 'DTAPMode = P' + (' ' + m.group(3) if m.group(3) else '')); continue
        out.append(ln)
    if mfc: notes.insert(0, 'dev MicroflowConstants setting removed')
    if over: notes.append('%d dev constant override(s) removed (%s)' % (len(over), ', '.join(over)))
    for w in pw: notes.append('%s password removed' % ('admin' if w == 'adminUser' else 'debugger'))
    if ccp: notes.append('client certificate passwords removed')
    if dses: notes.append('dev session setting(s) removed (%s)' % ', '.join(dses))
    new = nl.join(out) + (nl if text.endswith(('\n', '\r')) else '')
    return new, notes
def verify(name, text):
    bad = []; inb = False
    for ln in text.splitlines():
        s = ln.strip()
        if inb:
            if s == '}': inb = False
            elif s and not s.startswith('#'): bad.append('constant override')
            continue
        if BLOCK.match(ln): inb = True
        elif MFC.match(ln): bad.append('MicroflowConstants setting')
        elif devsess(ln): bad.append('dev session setting ' + devsess(ln))
        elif PW.match(ln): bad.append('password line')
        elif CCP.match(ln) and unq(CCP.match(ln).group(1)): bad.append('ClientCertificatePasswords')
        elif not s.startswith('#'):
            bad += ['DTAPMode ' + v for v in VDTAP.findall(ln.split('#')[0]) if v.upper() != 'P']
    return bad
# Demo sign-in tiles (bin/demo-login-tiles.sh): a password file and a changed sign-in page. Never in a package: read here from
# the package itself, whatever the project folder says. Exit 3, and nothing is stripped or rewritten.
def tiles(names, read):
    names = [n.replace('\\', '/') for n in names if not n.endswith('/')]; pages = [n for n in names if n.lower().endswith(('.html', '.htm'))]
    hit = [n for n in names if n.rsplit('/', 1)[-1].lower() == 'demo-login.local.js']
    for n in pages:
        t = read(n).decode('utf-8', 'replace')
        a, z = t.find('DEMO-LOGIN-BEGIN -->'), t.rfind('<!-- DEMO-LOGIN-END')
        if 'demo-login.local.js' in t or (a >= 0 and (z < a or t[a + 20:z].strip())): hit.append(n)
    if hit:
        print('release strip FAIL: demo sign-in tiles are in the package: %s. Run bin/demo-login-tiles.sh --remove and build again' % ', '.join(sorted(hit))); sys.exit(3)
    print('demo sign-in tiles: none in the package (%d file names, %d HTML page(s) read)%s' % (len(names), len(pages), '' if pages else '; it holds no page to read'))
if os.path.isdir(src):
    _all = [os.path.relpath(os.path.join(dp, f), src).replace(os.sep, '/') for dp, _, fs in os.walk(src) for f in fs]
    tiles(_all, lambda n: open(os.path.join(src, n), 'rb').read())
elif zipfile.is_zipfile(src):
    with zipfile.ZipFile(src) as _z:
        _by = {i.filename.replace('\\', '/'): i for i in _z.infolist()}; tiles(list(_by), lambda n: _z.read(_by[n]))
files = {}; etc = {}  # etc: every other etc/ file, for the leak check
if os.path.isdir(src):
    for dp, _, fs in os.walk(os.path.join(src, 'etc')):
        for f in fs:
            full = os.path.join(dp, f); rel = os.path.relpath(full, src).replace(os.sep, '/')
            if target(rel): files[rel] = open(full, encoding='utf-8', newline='').read()
            else: etc[rel] = open(full, 'rb').read().decode('utf-8', 'replace')
    results = {}
    for rel in sorted(files):
        new, notes = strip(rel, files[rel]); results[rel] = (new, notes)
        if new != files[rel]:
            with open(os.path.join(src, rel), 'w', encoding='utf-8', newline='') as fh: fh.write(new)
elif zipfile.is_zipfile(src):
    # Every entry the strip does not rewrite is copied as its compressed bytes. Inflating and deflating the whole
    # package again (400 MB, nearly all of it the Mendix runtime) cost about 18 s of CPU on every kept build.
    tmp = src + '.tmp'; results = {}
    with zipfile.ZipFile(src) as zin, open(src, 'rb') as raw, zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as zout:
        infos = sorted(zin.infolist(), key=lambda i: i.header_offset)
        ends = [i.header_offset for i in infos[1:]] + [zin.start_dir]  # up to the next entry: takes a data descriptor along
        for info, end in zip(infos, ends):
            start = info.header_offset; hit = target(info.filename)
            if hit or info.filename.replace('\\', '/').startswith('etc/'):
                data = zin.read(info.filename)
                if hit:
                    text = data.decode('utf-8'); new, notes = strip(info.filename, text)
                    results[info.filename] = (new, notes); data = new.encode('utf-8')
                else: etc[info.filename] = data.decode('utf-8', 'replace')
                zout.writestr(info, data); continue
            if not info.filename.isascii() and not info.flag_bits & 0x800:  # its name is re-encoded: the header must follow
                zout.writestr(info, zin.read(info.filename)); continue
            raw.seek(start); left = end - start; info.header_offset = zout.start_dir; zout.fp.seek(zout.start_dir)
            while left:
                buf = raw.read(min(left, 1 << 20))
                if not buf: raise zipfile.BadZipFile('package ends inside ' + info.filename)
                zout.fp.write(buf); left -= len(buf)
            zout.start_dir = zout.fp.tell(); zout.filelist.append(info); zout.NameToInfo[info.filename] = info
    # MxBuild flags every name as UTF-8 (bit 11), zipfile only the non-ASCII ones in the directory it writes: the copied
    # headers follow the directory, else unzip exits 1. Then every entry is read once: a damaged one must fail here.
    try:
        with open(tmp, 'r+b') as fh, zipfile.ZipFile(fh) as z:
            for i in z.infolist():
                fh.seek(i.header_offset + 7); b = fh.read(1)[0]; w = b & ~8 | i.flag_bits >> 8 & 8
                if w != b: fh.seek(i.header_offset + 7); fh.write(bytes([w]))
            broken = z.testzip()
    except Exception as e: broken = '%s: %s' % (type(e).__name__, e)
    if broken:
        os.remove(tmp); print('release strip FAIL: the package is damaged (%s); it is left as it was built' % broken); sys.exit(1)
    shutil.move(tmp, src)
else:
    print('release strip FAIL: %s is neither a package zip nor an unzipped package dir' % src); sys.exit(1)
bad = []
for rel in sorted(results):
    new, notes = results[rel]
    print('release strip: %s: %s' % (rel, '; '.join(notes) if notes else 'unchanged (already production-clean)'))
    bad += ['%s: %s' % (rel, b) for b in verify(rel, new)]
if pwout and dev_admin[0] and not bad:  # only a clean package goes on to the start check that reads it
    fd = os.open(pwout, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, 'w') as fh: fh.write(dev_admin[0])
left = [v for v in set(secrets) if any(v in t for t in [results[r][0] for r in results] + list(etc.values()))]
if left:
    print('release strip WARN: %d removed dev value(s) still in the package etc/ (a model default holds it: '
          'skills/mendixcli-gotchas.md "Model secrets")' % len(left))
if not results: bad.append('no etc/StudioPro.conf or etc/configurations/*.conf in the package')
if bad:
    print('release strip FAIL: not production-clean: ' + ', '.join(bad)); sys.exit(1)
print('release strip: production-clean (DTAPMode P, no dev constant overrides, no dev session timeout, no admin or debugger password from the model)')
PYEOF
}

# handover_note: small-app mode (`Build type: poc`): one line when the hand-over still owes its independent judge or its
# must-haves mark (skills/poc-build.md step 9; bin/judge-state.py). Printed after check and build once docs/trace.md, the last
# hand-over document, exists, and after every release build. Why here: two builds were called done on a green check,
# without the judge, and one of them never ran gate-check. A note: the gate's exit code and GATE-LOG stay as they are.
handover_note() {
  grep -qiE '(build type|entry mode)[^a-z]*poc' "$root/PROJECT.md" 2>/dev/null && [ -f "$root/bin/judge-state.py" ] || return 0
  _hp=$(find_py) || return 0
  _hr=$root; command -v cygpath >/dev/null 2>&1 && _hr=$(cygpath -m "$root")  # portability-ok: Git Bash only, probed
  _hl=$("$_hp" -I "$_hr/bin/judge-state.py" handover "$_hr" 2>/dev/null | tr -d '\r')
  case "$_hl" in "PENDING|"*) _hl=${_hl#*|}; echo "HAND-OVER NOT DONE (small-app mode): do not say finished yet. ${_hl#*|}. (You are the judge, in your own copy? Then this line is for the lead: go on with your round.)" ;; esac
}
if [ "${1:-}" = handover ]; then handover_note; exit 0; fi

# `release-strip <app.zip|dir>`: the strip alone (a package made by hand; tests/wave2/test-release-strip.sh). No CLI needed.
if [ "${1:-}" = release-strip ]; then [ -n "${2:-}" ] || { echo "usage: $0 release-strip <app.zip|unzipped package dir> [<dev-admin-pw file>]" >&2; exit 2; }; release_strip "$2" ${3:+"$3"}; exit $?; fi
. "$(dirname "$0")/mendix-bin.sh"; resolve_mendix_bin || true
[ -x "$MENDIX" ] && { mendix_cmds 2>/dev/null || true; command -v mendix_engine_note >/dev/null 2>&1 && mendix_engine_note; }  # MX_CHECK...; absent in an edited older mendix-bin.sh: ${MX_CHECK:-check}
case "$MENDIX" in *mendix-linux) ;; *) . "$(dirname "$0")/mendix-java.sh"; resolve_java25 || exit 2 ;; esac  # container mode never uses the host JDK
if command -v find_project_mpr >/dev/null 2>&1; then mpr=$(find_project_mpr "$root"); else mpr=${MENDIX_PROJECT:-$(ls "$root"/*.mpr "$root"/app/*.mpr 2>/dev/null | head -1)}; fi  # an older, project-edited mendix-bin.sh lacks find_project_mpr
if [ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ]; then
  # macOS: the installed Studio Pro of the app's version (mendix-bin.sh); none: the CLI looks itself.
  # MENDIX_TOOLCHAIN (a toolchain folder) wins over this and is never overridden here.
  if [ -z "${MENDIX_TOOLCHAIN:-}" ] && command -v mendix_studio_pro_root >/dev/null 2>&1; then  # absent in an edited older mendix-bin.sh
    MENDIX_STUDIO_PRO_ROOT=$(mendix_studio_pro_root "$mpr")
  fi
fi
[ -z "${MENDIX_STUDIO_PRO_ROOT:-}" ] || export MENDIX_STUDIO_PRO_ROOT
what=${1:-}; shift 2>/dev/null
row="-"; keep=0; run=0; dms="#f"; flows="#f"; changed=0; body=0; tests=""; tcfg=${MXTK_TEST_CONFIGURATION:-}; nextcfg=0; trow=""; tmod=""; twhy=""; val=""
for a in "$@"; do
  if [ $nextcfg = 1 ]; then tcfg=$a; nextcfg=0; continue; fi
  case "$val" in row) trow=$a; val=""; continue ;; module) tmod=$a; val=""; continue ;; why) twhy=$a; val=""; continue ;; esac
  case "$a" in --keep) keep=1 ;; --run) run=1 ;; --domain-models) dms="#t" ;; --body) body=1 ;; --changed) changed=1 ;; --configuration) nextcfg=1 ;;
    --row|--module|--why) val=${a#--} ;;
    *) row=$a; tests="$tests $a" ;; esac
done
[ -z "$val" ] || { echo "mendix-gate: --$val needs a value" >&2; exit 2; }
command -v mendix_scm >/dev/null 2>&1 || mendix_scm() { sed 's/(diagnostics /(diagnostics-of /g'; }  # an older mendix-bin.sh: 0.0.7
layout_scm() { sed -e "s|@@DOMAIN_MODELS@@|$dms|" -e "s|@@FLOWS@@|$flows|" "$(dirname "$0")/layout-app.scm" | mendix_scm; }
if [ "$what" = layout ] && [ $body = 1 ]; then layout_scm | grep -v '^(import'; exit $?; fi  # the script for MCP apply
# Any row ending in "release" starts the package: a multi-app GATE-LOG names `Hub:release` (field round 4, sampleappe
# build: the start silently did not run and "GATE build PASS" read like a full release gate).
case "$row" in *release) run=1 ;; esac
[ -x "$MENDIX" ] || { echo "mendix-gate: no mendix at $MENDIX (the CLI is expected at \${MENDIX_ENGINE_DIR:-~/Mendix/engine}/mendix-cli/mendix; move it there or set MENDIX_BIN)" >&2; exit 2; }
[ -n "$mpr" ] && [ -f "$mpr" ] || { echo "mendix-gate: no .mpr in $root" >&2; exit 2; }
mkdir -p "$root/docs/progress"; glog="$root/docs/progress/GATE-LOG.tsv"
[ -s "$glog" ] || printf 'time\trow\tgate\tresult\tseconds\n' > "$glog"
note() { printf '%s\t%s\t%s\t%s\t%s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$row" "$1" "$2" "$3" >> "$glog"; }

merge_marker() {  # merge_marker <gate>: FAIL (one line + a GATE-LOG note) while the .mpr's dir holds the marker
  # mendix-merge-pending: bin/mendix-merge.sh (the only writer) found a loss or did not finish; the CLI's own marker is gitignored
  if [ -e "$(dirname "$mpr")/mendix-merge-pending" ]; then
    echo "GATE $1 FAIL: unresolved merge: $(dirname "$mpr")/mendix-merge-pending exists. Its 'verify:' line is the command to run (exit 0 clears it), or put MINE's copy back and delete the file: skills/mendixcli-existing-app.md"
    note "$1" FAIL 0; return 1
  fi
  [ -e "$(dirname "$mpr")/modeler-merge-marker" ] || return 0
  echo "GATE $1 FAIL: unresolved merge: $(dirname "$mpr")/modeler-merge-marker exists (mendix merge left a conflict that mendix check cannot see). Resolve it in Studio Pro, or restore the .mpr from git and delete modeler-merge-marker, then re-run: skills/mendixcli-existing-app.md"
  note "$1" FAIL 0; return 1
}

do_check() {
  merge_marker check || return 1
  t0=$(date +%s); out=$("$MENDIX" ${MX_CHECK:-check} "$mpr" --gnu --fail-on error 2>&1); rc=$?; t=$(( $(date +%s) - t0 ))
  sum=$(echo "$out" | grep -E 'mendix (app )?check: diagnostics|The app contains' | tail -1)
  if [ $rc -eq 0 ]; then echo "GATE check PASS: $sum"; note check PASS "$t"; return 0; fi
  if [ $rc -eq 1 ]; then echo "GATE check FAIL: $sum"; echo "$out" | grep -E ': error: ' | head -40; note check FAIL "$t"; return 1; fi
  echo "GATE check COULD NOT RUN (exit $rc):"; echo "$out" | tail -20; note check FAULT "$t"; return 2
}

# model_sum: one checksum over the saved model. bin/gate-check.sh (s6_model_sum) computes the same one to see a stale result.
model_sum() {
  _mc=$(dirname "$mpr")/mprcontents
  if [ -d "$_mc" ]; then (cd "$_mc" && find . -type f -name '*.mxunit' | LC_ALL=C sort | tr '\n' '\0' | xargs -0 cat | cksum); else cksum < "$mpr"; fi | awk '{print $1 "-" $2}'
}
# mc_body <file>: the checksum of everything below the first line, which holds it: an edit by accident is then seen.
mc_body() { sed 1d "$1" | tr -d '\r' | cksum | awk '{print $1 "-" $2}'; }
do_model_checks() {  # $1 brief: the two counts only (after lint and a release build)
  rel=${mpr#"$root"/}; mcf=model-checks.txt; blind=""; scm="$(cd "$(dirname "$0")" && pwd)/model-checks.scm"
  case "$rel" in apps/*/*) _a=${rel#apps/}; mcf="model-checks-${_a%%/*}.txt" ;; esac
  mcf="$root/docs/progress/$mcf"; mce="$mcf.err"; t0=$(date +%s); sum=$(model_sum); res=""
  if [ ! -f "$scm" ]; then blind="no bin/model-checks.scm (run the toolkit's sync-project.sh)"
  else
    # shellcheck disable=SC2086
    res=$("$MENDIX" ${MX_RUN:-run-$(mendix_lang)} "$mpr" "$scm" --dry-run --lines-only --fuel 4000000000 --time-limit 300 --output-limit 1000000 2>"$mce"); rc=$?
    res=$(printf '%s\n' "$res" | tr -d '\r' | sed -e 's/^"//' -e 's/"$//')
    if [ $rc -ne 0 ]; then blind="the script run ended with exit $rc: $({ grep -v '^Picked up' "$mce"; printf '%s\n' "$res"; } | grep . | head -1 | ROOT="$root/" awk '{ while (i = index($0, ENVIRON["ROOT"])) $0 = substr($0, 1, i-1) substr($0, i + length(ENVIRON["ROOT"])); print }' | cut -c1-200)"
    elif ! echo "$res" | grep -qE '^app-rule 9: COMPUTED [0-9]+ of [0-9]+ ' || ! echo "$res" | grep -qE '^loops: COMPUTED [0-9]+ of [0-9]+ ' || ! echo "$res" | grep -q '^modules:' || ! echo "$res" | grep -qE '^not read: [^ ]'; then blind="the script run printed no complete result"
    elif ! echo "$res" | grep -qE '^modules: *[^ ]'; then blind="the app has no module of its own (all marked imported?), so nothing was read; $(echo "$res" | grep '^not read: ')"
    elif echo "$res" | grep -q '(0 flows read)'; then blind="no flow found in the app's own modules, so nothing was read"
    fi
    rm -f "$mce"
  fi
  t=$(( $(date +%s) - t0 ))
  { echo "model-checks"  # the real first line needs the checksum of the rest
    if [ -n "$blind" ]; then printf 'app-rule 9: BLIND %s\nloops: BLIND %s\n' "$blind" "$blind"; else printf '%s\n' "$res"; fi
  } > "$mcf.new"
  if [ "${1:-}" = brief ]; then grep -E '^(app-rule 9|loops|not read): ' "$mcf.new" | grep -vx 'not read: none' | sed 's/^/model-checks: /'; else sed 1d "$mcf.new"; fi
  if [ -n "$blind" ] && [ -f "$mcf" ] && grep -q '^app-rule 9: COMPUTED ' "$mcf" && head -1 "$mcf" | grep -qF " model $sum body $(mc_body "$mcf") "; then
    rm -f "$mcf.new"; echo "model-checks: this run was BLIND; ${mcf#"$root"/} keeps its older result, which is of the model as it is now (${t}s)"; return 2
  fi
  { echo "model-checks $(date '+%Y-%m-%d %H:%M:%S') model $sum body $(mc_body "$mcf.new") $rel"; sed 1d "$mcf.new"; } > "$mcf"; rm -f "$mcf.new"
  echo "model-checks: ${mcf#"$root"/} (${t}s)"
  [ -z "$blind" ] || return 2
}
do_risk_checks() {  # $1 brief: the counts and the findings a person must judge (after lint and a release build)
  rel=${mpr#"$root"/}; rkf=risk-checks.txt; blind=""; roles=""; scm="$(cd "$(dirname "$0")" && pwd)/risk-checks.scm"
  case "$rel" in apps/*/*) _a=${rel#apps/}; rkf="risk-checks-${_a%%/*}.txt" ;; esac
  rkf="$root/docs/progress/$rkf"; t0=$(date +%s); res=""
  if [ ! -f "$scm" ]; then blind="no bin/risk-checks.scm (run the toolkit's sync-project.sh)"
  else  # the filled-in copy stands beside the result: bin/mendix-container.sh sees the project folder only
    said=$(sed -nE 's/^[-*| ]*Outside roles:[* ]*//p' "$root/PROJECT.md" 2>/dev/null | tail -1 | tr -d '\r"\\`|*' | sed 's/[. ]*$//')
    SAID="$said" awk '/^\(define rk-said ""\)/ { print "(define rk-said \"" ENVIRON["SAID"] "\")"; next } { print }' "$scm" > "$rkf.scm"
    # shellcheck disable=SC2086
    res=$("$MENDIX" ${MX_RUN:-run-$(mendix_lang)} "$mpr" "$rkf.scm" --dry-run --lines-only --fuel 4000000000 --time-limit 300 --output-limit 1000000 2>"$rkf.err"); rc=$?
    res=$(printf '%s\n' "$res" | tr -d '\r' | sed -e 's/^"//' -e 's/"$//')
    if [ $rc -ne 0 ]; then
      blind="the script run ended with exit $rc: $(grep -v '^Picked up' "$rkf.err" | grep . | head -1 | ROOT="$root/" awk '{ while (i = index($0, ENVIRON["ROOT"])) $0 = substr($0, 1, i-1) substr($0, i + length(ENVIRON["ROOT"])); print }' | sed 's#docs/progress/risk-checks[^ :]*\.scm#bin/risk-checks.scm#' | cut -c1-200)"
      # the pages are read last and cost the most: what was printed about the roles before that is complete
      echo "$res" | grep -q '^delete buttons: ' || roles=$(printf '%s\n' "$res" | grep -E '^(outside roles: |  )')
    elif ! echo "$res" | grep -qE '^outside roles: (COMPUTED [0-9]+ of [0-9]+|NOT JUDGED) ' || ! echo "$res" | grep -qE '^delete buttons: (COMPUTED [0-9]+ of [0-9]+|NOT JUDGED) ' || ! echo "$res" | grep -q '^modules:' || ! echo "$res" | grep -qE '^not read: [^ ]'; then blind="the script run printed no complete result"
    elif ! echo "$res" | grep -qE '^modules: *[^ ]'; then blind="the app has no module of its own (all marked imported?), so nothing was read; $(echo "$res" | grep '^not read: ')"
    fi
    rm -f "$rkf.scm" "$rkf.err"
  fi
  t=$(( $(date +%s) - t0 ))
  { echo "risk-checks $(date '+%Y-%m-%d %H:%M:%S') model $(model_sum) $rel"
    if [ -z "$blind" ]; then printf '%s\n' "$res"; else printf '%s\ndelete buttons: BLIND %s\n' "${roles:-outside roles: BLIND $blind}" "$blind"; fi
  } > "$rkf"
  if [ "${1:-}" = brief ]; then grep -E '^(outside roles|delete buttons|not read): |^  (OUTSIDE WRITE|NO QUESTION) |^  (outside: .*\(a guess|taken as inside, nobody|not a user role|the security level|by the page itself)' "$rkf" | grep -vE '^not read: System and [0-9]+ Marketplace modules$' | sed 's/^/risk-checks: /'; else sed 1d "$rkf"; fi
  echo "risk-checks: ${rkf#"$root"/} (${t}s); what a line means and how to accept it: top of bin/risk-checks.scm"
  [ -z "$blind" ] || return 2
}
XRULES="CONV020 ERR001 MPR018 SEC008 SEC011"
# do_extra_rules <report>: five mxcli rules that `app check` has no equal of, on the modules in $tests. Advice: never changes
# lint's exit code. One mxcli call per module, so a list it ignores or reads as one name cannot pass for clean, on one copy
# of the model (mxcli writes a .mxcli catalog beside it). A subshell: the copy is also gone after Ctrl-C or a stop.
do_extra_rules() (
  mx=${MXCLI:-$(command -v mxcli 2>/dev/null)}; here="$(cd "$(dirname "$0")" && pwd)"
  { [ -n "$mx" ] && [ -x "$mx" ]; } || { echo "extra rules: SKIP (optional: mxcli is not on PATH; $XRULES did not run)"; return 0; }
  for f in lint-err001.star lint-sec008.star; do [ -f "$here/$f" ] || { echo "extra rules: SKIP (no bin/$f: run the toolkit's sync-project.sh)"; return 0; }; done
  xd=; trap '[ -z "$xd" ] || rm -rf "$xd"' EXIT; trap 'exit 129' HUP; trap 'exit 130' INT; trap 'exit 143' TERM
  xd=$(mktemp -d "${TMPDIR:-/tmp}/lintx.XXXXXX") || { echo "extra rules: COULD NOT RUN, no temporary folder"; return 0; }
  t0=$(date +%s); mkdir -p "$xd/.claude/lint-rules"; cp "$here"/lint-err001.star "$here"/lint-sec008.star "$xd/.claude/lint-rules/"
  { cp "$mpr" "$xd/" && { [ ! -d "$(dirname "$mpr")/mprcontents" ] || cp -R "$(dirname "$mpr")/mprcontents" "$xd/"; }; } || { echo "extra rules: COULD NOT RUN, the model could not be copied"; return 0; }
  : > "$xd/all"; : > "$xd/sums"; ran=""; not=""
  for m in $tests; do
    "$mx" lint -q -p "$xd/$(basename "$mpr")" -m "$m" $(printf -- '-r %s ' $XRULES) > "$xd/out" 2> "$xd/err"
    xs=$(grep -E '^([0-9]+ issues?: |No issues found)' "$xd/out" | tail -1)
    if [ -z "$xs" ]; then not="$not $m"; echo "extra rules: COULD NOT RUN for $m, nothing was checked there:"; cat "$xd/err" "$xd/out" | sed "s#$xd/##g" | tail -4; continue; fi
    ran="$ran $m"; echo "$xs" >> "$xd/sums"; { echo; echo "== $m"; sed 's/ (e\.g\. GRANT .*)\(, or \)/\1/' "$xd/out"; } >> "$xd/all"  # GRANT: a statement of mxcli's language
  done
  if [ -n "$ran" ]; then
    awk -v t=$(( $(date +%s) - t0 )) -v ran="${ran# }" '/^[0-9]/ { for (i = 1; i < NF; i++) { if ($(i+1) ~ /^issue/) n += $i; if ($(i+1) ~ /^error/) e += $i; if ($(i+1) ~ /^warning/) w += $i; if ($(i+1) ~ /^info/) f += $i } }
      END { printf "extra rules (mxcli): %d issues: %d errors, %d warnings, %d info in %s (%ds)\n", n, e, w, f, ran, t }' "$xd/sums"
    for r in $XRULES; do n=$(grep "\[$r\]" "$xd/all" | grep -vc 'inspected NOTHING'); [ "$n" = 0 ] || printf '%4d %s\n' "$n" "$r"; done
    grep 'inspected NOTHING' "$xd/all" | sort -u | sed 's/^[^A-Z]*/extra rules: BLIND, not clean: /'
  fi
  { echo; echo "Extra rules (mxcli): $XRULES"; [ -z "$not" ] || echo "COULD NOT RUN for:$not"; cat "$xd/all"; } >> "$1"
)

do_lint() {  # the module names are in $tests
  [ -n "$tests" ] || { echo "usage: $0 lint <Module>...  (your own modules, not the Marketplace ones)" >&2; return 2; }
  for m in $tests; do  # the whole name: strings in the model end in NUL, so `Order` is not found in `Orders`
    { cat "$mpr"; find "$(dirname "$mpr")/mprcontents" -type f -exec cat {} + 2>/dev/null; } | LC_ALL=C tr '\0' '\n' | LC_ALL=C grep -qxaF -- "$m" \
      || { echo "GATE lint COULD NOT RUN: no module named $m in $(basename "$mpr") (the CLI would report it as clean)"; return 2; }
  done
  help=$("$MENDIX" ${MX_CHECK:-check} --help 2>&1); sec=""
  case "$help" in *--best-practice*) ;; *) echo "lint: SKIP (this Mendix CLI has no --best-practice)"; return 0 ;; esac
  case "$help" in *--enable-security-recommendations*) sec=--enable-security-recommendations ;; esac  # MXS001/MXS002 are off without it
  names=$(echo $tests | tr ' ' ','); rep="$root/docs/progress/lint-$(echo $tests | tr ' ' '+').txt"
  t0=$(date +%s); "$MENDIX" ${MX_CHECK:-check} "$mpr" -b -w --info $sec --fail-on error --module-names "$names" > "$rep" 2>&1; rc=$?; t=$(( $(date +%s) - t0 ))
  [ $rc -le 1 ] || { echo "GATE lint COULD NOT RUN (exit $rc):"; tail -20 "$rep"; return 2; }
  # an entity or variable can carry the name too: the CLI's own answer decides (mx lines, below, do not give it)
  if grep -q 'the project has no module of that name' "$rep"; then echo "GATE lint COULD NOT RUN:"; grep 'the project has no module of that name' "$rep"; return 2; fi
  # 0.9 and the 0.0.7 report end in "(only --module-names ...)"; 0.0.7 with MENDIX_OUTPUT=legacy writes mx's two lines
  sum=$(grep -E -- "--module-names" "$rep" | tail -1 | sed 's/  (only.*//')
  [ -n "$sum" ] || sum=$(grep -E '^(The app contains:|Found [0-9]+ recommendations)' "$rep" | tr -d '\r' | tr '\n' ' ')
  [ -n "$sum" ] || { cat "$rep"; echo "GATE lint $names: SKIP the counts, no summary line this script reads (needs CLI 0.9+); the report is above and in ${rep#"$root"/}"; return $rc; }
  echo "GATE lint $names: $sum (${t}s)"
  LC_ALL=C sed -nE -e 's/^([^ -~]+ )?(error|warning|deprecation|info) +([A-Z]+[0-9]+).*/\2 \3/p' \
    -e 's/^\[(error|warning|deprecation|info)[a-z]*\] \[([A-Z]+[0-9]+)\].*/\1 \2/p' -e 's/^Best Practice ([A-Z]+[0-9]+) at .*/info \1/p' "$rep" | sort | uniq -c | sort -rn
  do_extra_rules "$rep"
  echo "every finding: ${rep#"$root"/}"
  lrc=$rc; do_model_checks brief; do_risk_checks brief
  return $lrc
}

# Windows (Git Bash): the package is started with its own bin/start.bat, so the pid is cmd.exe's and the runtime is a
# native java.exe under it, which `kill` does not reach. taskkill /T takes the whole tree by its Windows pid.
is_win() { case "$(uname -s 2>/dev/null)" in MINGW*|MSYS*|CYGWIN*) return 0 ;; esac; return 1; }
port_open() { curl -s -m 3 -o /dev/null "http://127.0.0.1:$1/" 2>/dev/null; }  # anything answers HTTP on the port
# pkg_unzip <zip> <dir>: `unzip`, else Python's zipfile (Git for Windows ships no unzip), with the Unix modes the zip
# carries (bin/start is 0755); \\?\ lifts Windows' 260-character path limit.
pkg_unzip() {
  if command -v unzip >/dev/null 2>&1; then unzip -q "$1" -d "$2"; return; fi
  "$py" - "$1" "$2" <<'PYEOF'
import os, sys, zipfile
src, dst = sys.argv[1], os.path.abspath(sys.argv[2])
if os.name == 'nt': dst = '\\\\?\\' + dst
with zipfile.ZipFile(src) as z:
    for i in z.infolist():
        out = z.extract(i, dst); mode = (i.external_attr >> 16) & 0o777
        if mode and not i.is_dir() and os.name != 'nt': os.chmod(out, mode)
PYEOF
}
# rm_tree <path>...: rm -rf, retried for 10 s: Windows refuses to delete a file a stopping process still holds.
rm_tree() {
  _k=0
  while ! rm -rf "$@" 2>/dev/null && [ $_k -lt 10 ]; do sleep 1; _k=$((_k+1)); done
  for _r in "$@"; do [ ! -e "$_r" ] || echo "mendix-gate: WARN could not delete $_r (a program still holds a file in it); delete it by hand" >&2; done
}

# pkg_stop: stop the package runtime started by run_package (TERM, then KILL after 20 s). Safe to call twice.
pkg_stop() {
  [ -n "${pid:-}" ] || pid=$(cat "${out_dir:-/nonexistent}/package.pid" 2>/dev/null)
  [ -n "${pid:-}" ] || return 0
  if is_win; then
    _wp=$(cat "/proc/$pid/winpid" 2>/dev/null); [ -z "$_wp" ] || taskkill //F //T //PID "$_wp" >/dev/null 2>&1
    # Never by port: another program may have taken it. A runtime that outlives the tree is the caller's WARN.
  fi
  kill "$pid" 2>/dev/null; j=0; while kill -0 "$pid" 2>/dev/null && [ $j -lt 20 ]; do sleep 1; j=$((j+1)); done
  kill -9 "$pid" 2>/dev/null; pid=""
}
# pkg_abort: the gate was interrupted (or died) while a package was unzipped or running: stop the runtime, remove the
# unzipped package, and the whole temp dir unless --keep. A JVM left with its admin port open is the failure this
# prevents (review of field round 3: SIGTERM during the wait loop left both behind).
pkg_abort() {
  pkg_stop
  [ -n "${out_dir:-}" ] && case "$out_dir" in "${TMPDIR:-/tmp}"/mendix-gate.*)
    rm_tree "$out_dir/run" "$out_dir/.dev-admin-pw"; [ "$keep" = 1 ] || rm_tree "$out_dir" ;; esac
}

# run_package <out_dir> → unzip <out_dir>/app.zip into <out_dir>/run, start it once, report, stop. 0 PASS, 1 FAIL, 3 NOT RUN.
run_package() {
  d="$1/run"; pid=""; py=$(find_py) || { echo "package start NOT RUN: no Python 3 (needed for free ports)"; return 3; }
  [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ] || { echo "package start NOT RUN: no JAVA_HOME for this project's Java (bin/mendix-java.sh)"; return 3; }
  case "$MENDIX" in *mendix-linux)  # container mode: the host JDK was never resolved; the package needs the PROJECT's major
    # (an 11.12 app runs on 21; comparing with a fixed 25 wrongly said NOT RUN, review of #56/#57).
    . "$(dirname "$0")/mendix-java.sh"; jmaj=$(_mxj_major)
    _mxj_is "$JAVA_HOME" "$jmaj" || { echo "package start NOT RUN: \$JAVA_HOME/bin/java is not Java $jmaj, the project's Java (container mode)"; return 3; } ;;
  esac
  command -v curl >/dev/null 2>&1 || { echo "package start NOT RUN: no curl"; return 3; }
  trap 'pkg_abort' EXIT; trap 'pkg_abort; trap - EXIT; exit 130' INT; trap 'pkg_abort; trap - EXIT; exit 143' TERM
  mkdir -p "$d" && pkg_unzip "$1/app.zip" "$d" || { echo "GATE package start FAIL: the built package does not unzip cleanly"; trap - EXIT INT TERM; return 1; }
  ports=$("$py" -c 'import socket
ss=[socket.socket() for _ in range(2)]
[s.bind(("127.0.0.1",0)) for s in ss]
print(" ".join(str(s.getsockname()[1]) for s in ss), end="")') || { echo "package start NOT RUN: no free port"; trap - EXIT INT TERM; return 3; }
  # end="" above: Python on Windows ends a print with CR LF, and a CR would end up inside the port and the passwords.
  hp=${ports% *}; ap=${ports#* }; pw="Gate-$("$py" -c 'import secrets; print(secrets.token_urlsafe(18), end="")')"
  # The production MxAdmin password, as a deployment sets it (RUNTIME_ADMINUSER_PASSWORD): P mode refuses to start
  # without a policy-compliant one (sampleappc 2026-12-15), so upper, lower, digit and symbol are all in it.
  mx="Mx-$("$py" -c 'import secrets; print(secrets.token_urlsafe(15), end="")')-1a"
  # Inline lines appended to the package's own Default.conf (an include of a separate file is ignored, L-20).
  printf '\n# >>> mendix-gate package start\nruntime.http.port = %s\nadmin.port = %s\nadmin.adminPassword = "%s"\nruntime.params.ApplicationRootUrl = "http://localhost:%s/"\n# <<< mendix-gate package start\n' \
    "$hp" "$ap" "$pw" "$hp" >> "$d/etc/configurations/Default.conf"
  log="$1/package-start.log"; : > "$log"
  # Started as production would be: no CONSTANTS_*/RUNTIME_* from this shell (a CONSTANTS_..._DEMOSEEDONSTART=true
  # left in the shell would seed), only the generated MxAdmin password and MXTK_PKG_ENV, a file of the production
  # CONSTANTS_<MODULE>_<NAME>=value lines (sourced, never printed): P mode enforces the password policy, so a service
  # account an after-startup flow creates from a CHANGE-ME default stops the start (sampleappe Hub, 2026-12-15).
  [ -z "${MXTK_PKG_ENV:-}" ] || [ -f "$MXTK_PKG_ENV" ] || { echo "package start NOT RUN: MXTK_PKG_ENV=$MXTK_PKG_ENV is not a file"; trap - EXIT INT TERM; return 3; }
  ( for v in $(env | sed -n -e 's/^\(CONSTANTS_[A-Za-z0-9_]*\)=.*/\1/p' -e 's/^\(RUNTIME_[A-Za-z0-9_]*\)=.*/\1/p'); do unset "$v"; done
    if [ -n "${MXTK_PKG_ENV:-}" ]; then set -a; . "$MXTK_PKG_ENV"; set +a; fi
    cd "$d" || exit 1; export M2EE_ADMIN_PASS="$pw" RUNTIME_ADMINUSER_PASSWORD="$mx"
    # exec: the pid is the runtime's own (bash 3.2 keeps a subshell in between, and stopping that leaves the JVM).
    if is_win; then export MX_LOG_LEVEL="${MX_LOG_LEVEL:-INFO}"; exec cmd.exe //c 'bin\start.bat'; fi  # start.bat has no default level
    exec nohup bin/start ) </dev/null >>"$log" 2>&1 &
  echo $! > "$1/package.pid"
  pid=$(cat "$1/package.pid"); i=0; verdict=""
  while [ $i -lt "${MXTK_PKG_WAIT:-240}" ]; do
    grep -q "successfully started" "$log" && { verdict=started; break; }
    grep -q "CRITICAL" "$log" && { verdict=critical; break; }
    kill -0 "$pid" 2>/dev/null || { verdict=exited; break; }
    sleep 2; i=$((i+2))
  done
  code=000; dbg=000; devc=-; genc=-
  if [ "$verdict" = started ]; then
    sleep 3; code=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$hp/" 2>/dev/null)
    dbg=$(curl -s -m 10 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$hp/debugger/" 2>/dev/null)
    login() { "$py" -c 'import json,sys; print(json.dumps({"action":"login","params":{"username":sys.argv[1],"password":sys.stdin.read()}}))' \
      "$adm" | curl -s -m 10 -o /dev/null -w '%{http_code}' -H 'Content-Type: application/json' --data-binary @- "http://127.0.0.1:$hp/xas/" 2>/dev/null; }
    # The admin's name is the model's (sampleappe Hub: sampleappe_admin, not MxAdmin); MXTK_ADMIN_USER wins.
    adm=${MXTK_ADMIN_USER:-$("$MENDIX" ${MX_RUN:-run-$(mendix_lang)} "$mpr" --dry-run --value -e "(property (car (documents 'ProjectSecurity)) 'adminUserName)" 2>/dev/null | tr -d '\r' | sed -n 's/^"\(.*\)"$/\1/p' | head -1)}
    adm=${adm:-MxAdmin}
    genc=$(printf %s "$mx" | login)
    # Defence in depth: RUNTIME_ADMINUSER_PASSWORD already overrides the admin password, so this 401 mostly proves the
    # override took. The real guard is the strip's re-read (no adminUser.password line left in the package).
    [ -s "$1/.dev-admin-pw" ] && devc=$(login < "$1/.dev-admin-pw")
  fi
  pkg_stop; trap - EXIT INT TERM; rm -f "$1/.dev-admin-pw"
  [ "$verdict" != started ] || ! port_open "$hp" || echo "package start WARN: the runtime still answers on port $hp after the stop; stop that java process by hand"
  miss=$(grep -o "Could not find value for constant '[^']*'" "$log" | sort -u | head -5 | tr '\n' ' ')
  # Demo seed: a demo/seed constant that is "true" in the package (defaults.conf; Default.conf holds no override after
  # the strip), or a seed line in the start log ("Demo seed done", "Seeded account ...": sampleappb, sampleappc).
  seedc=$(cat "$d/etc/constants/defaults.conf" "$d/etc/configurations/Default.conf" 2>/dev/null \
    | grep -iE '^[[:space:]]*"?[A-Za-z0-9_.]*(demo|seed)[A-Za-z0-9_.]*"?[[:space:]]*=[[:space:]]*"?true"?[[:space:]]*$' | sed -E 's/^[[:space:]]*"?([^"= ]+).*/\1/' | tr '\n' ' ')
  [ -z "${MXTK_PKG_ENV:-}" ] || seedc="$seedc$(grep -ioE '^(export[[:space:]]+)?CONSTANTS_[A-Z0-9_]*(DEMO|SEED)[A-Z0-9_]*=["'"'"']?true' "$MXTK_PKG_ENV" | sed -E 's/^(export[[:space:]]+)?//; s/=.*/ (MXTK_PKG_ENV)/' | tr '\n' ' ')"
  seedl=$(grep -iE '(demo|seed)[^.]*(done|complete|finished|created|loaded)|seeded' "$log" | grep -viE 'skip|unknown configuration' | head -1 | cut -c1-160)
  f=0
  if [ "$verdict" = started ] && [ "$code" = 200 ] && [ -z "$miss" ]; then
    echo "PASS package starts in production mode: runtime started on $hp, / answered 200, every constant resolved"
  else echo "FAIL package start: ${verdict:-no start line in ${MXTK_PKG_WAIT:-240}s}, / HTTP $code${miss:+, $miss}"; f=1; fi
  if [ "$verdict" = started ]; then
    if [ "$dbg" = 404 ]; then echo "PASS no debugger: /debugger/ answered 404"
    else echo "FAIL debugger handler present: /debugger/ answered $dbg (DTAPMode D or a debugger password shipped)"; f=1; fi
    if [ -z "$seedc$seedl" ]; then echo "PASS no demo seed: no demo/seed constant is true in the package, no seed line in the start log"
    else echo "FAIL demo seed: ${seedc:+demo/seed constant(s) true: $seedc}${seedl:+start log: $seedl}"; f=1; fi
    if [ "$genc" != 200 ]; then
      echo "FAIL admin $adm: the generated production password got HTTP $genc (positive control; set MXTK_ADMIN_USER if the admin is someone else)"; f=1
    elif [ "$devc" = - ]; then echo "PASS dev admin password: the package carried none; admin $adm signs in with the production password (200)"
    elif [ "$devc" = 401 ]; then echo "PASS dev admin password refused for $adm (401); the production password signs in (200)"
    else echo "FAIL dev admin password accepted: HTTP $devc for $adm with the model's admin password"; f=1; fi
  fi
  if [ $f = 0 ]; then echo "GATE package start PASS (production mode; stopped)"; return 0; fi
  echo "GATE package start FAIL"
  grep -E "CRITICAL|ERROR" "$log" | head -5 | cut -c1-240
  grep -q "does not meet password policy" "$log" && echo "hint: P mode enforces the password policy on accounts a startup flow creates: give the production constants in MXTK_PKG_ENV"
  echo "package log: $log"; return 1
}

do_build() {
  merge_marker build || return 1
  if [ $keep = 1 ] || [ $run = 1 ]; then  # a package that leaves the machine: refused before the long build, read again after it
    if [ -f "$root/bin/demo-login-tiles.sh" ]; then
      dt=$(bash "$root/bin/demo-login-tiles.sh" --check --strict --project "$root" 2>&1); dtrc=$?; printf '%s\n' "$dt"
      [ $dtrc -ne 1 ] || { echo "GATE build REFUSED: demo sign-in tiles are still in the app; no package was made"; note build FAIL 0; return 1; }
    else echo "demo-login-tiles: bin/demo-login-tiles.sh is not here; only the package itself is read"; fi
  fi
  case "$row" in *release) do_layout_changed ;; esac  # before the package and its tests, so neither is of an older model
  out_dir=$(mktemp -d "${TMPDIR:-/tmp}/mendix-gate.XXXXXX") || return 2
  case "$out_dir/" in "$root"/*|"$(dirname "$root")/") echo "mendix-gate: refusing an output dir in or next to the project" >&2; return 2 ;; esac
  t0=$(date +%s); rc=3; how=
  if [ "${MXTK_WARM_BUILD:-1}" != 0 ] && [ -f "$root/bin/warm-build.py" ] && [ "$(basename "$MENDIX")" != mendix-linux ]; then
    case "$(uname -s)" in Linux|Darwin) if _py=$(find_py); then
      if [ $run = 1 ]; then "$_py" "$root/bin/warm-build.py" stop "$mpr"  # a release package is built cold, with the memory free
      else MENDIX="$MENDIX" "$_py" "$root/bin/warm-build.py" "$mpr" "$out_dir/app.zip" > "$out_dir/build.log" 2>&1; rc=$?
        if [ $rc -eq 0 ]; then how=", kept MxBuild"; else sed -n 's/^warm-build: /mendix-gate: building cold: /p' "$out_dir/build.log" | cut -c1-400; fi
      fi; fi ;;
    esac
  fi
  [ $rc -eq 0 ] || { "$MENDIX" ${MX_BUILD:-create-portable-package} "$mpr" -o "$out_dir/app.zip" > "$out_dir/build.log" 2>&1; rc=$?; }
  if [ $rc -ne 0 ] && grep -q 'Component Host failed to start' "$out_dir/build.log"; then
    echo "mendix-gate: MxBuild's Component Host did not start (exit $rc); retrying once (first-build flake, MxBuild 11.18.0)"
    mv "$out_dir/build.log" "$out_dir/build-1.log"; rm -f "${out_dir:?}/app.zip" "${out_dir:?}"/*.errors.json
    "$MENDIX" ${MX_BUILD:-create-portable-package} "$mpr" -o "$out_dir/app.zip" > "$out_dir/build.log" 2>&1; rc=$?
  fi
  t=$(( $(date +%s) - t0 ))
  [ -d "$(dirname "$mpr")/mprcontents" ] && [ -f "$mpr" ] || { echo "mendix-gate: PROJECT FILES GONE after the build. Restore from git: git checkout -- ." >&2; note build PROJECT-LOST "$t"; return 2; }
  # MxBuild writes <out>.errors.json beside the package (app.errors.json); a listed Error fails the gate whatever the exit.
  ej=$(ls "$out_dir"/*.errors.json 2>/dev/null | head -1); nerr=0
  [ -n "$ej" ] && nerr=$(grep -cE '"severity"[[:space:]]*:[[:space:]]*"Error"' "$ej")
  if [ $rc -eq 0 ] && [ -s "$out_dir/app.zip" ] && [ "$nerr" -eq 0 ]; then
    echo "GATE build PASS (${t}s$how)"; note build PASS "$t"
    prc=0
    if [ $keep = 1 ] || [ $run = 1 ]; then
      if [ $run = 1 ]; then release_strip "$out_dir/app.zip" "$out_dir/.dev-admin-pw"; else release_strip "$out_dir/app.zip"; fi
      case $? in 0) note release-strip PASS 0 ;; 1) note release-strip FAIL 0; prc=1; run=0 ;;
        3) note release-strip FAIL 0; prc=1; run=0; keep=0; echo "GATE build REFUSED: the package is deleted, it holds a demo password" ;; *) note release-strip NOT-RUN 0 ;; esac
      [ $run = 1 ] || rm -f "$out_dir/.dev-admin-pw"  # read only by the start check
    fi
    if [ $run = 1 ]; then
      t0=$(date +%s); run_package "$out_dir"; prc=$?; t=$(( $(date +%s) - t0 ))
      case $prc in 0) note package-start PASS "$t" ;; 1) note package-start FAIL "$t" ;; *) note package-start NOT-RUN "$t"; prc=0 ;; esac
      rm_tree "$out_dir/run" "$out_dir/.dev-admin-pw"
    fi
    [ $run = 1 ] || [ $keep = 0 ] || [ $prc = 1 ] || echo "package start NOT RUN: row '$row' does not end in release (add --run to start it)"
    if [ $keep = 1 ]; then echo "package: $out_dir/app.zip"; elif [ $prc = 0 ]; then rm_tree "$out_dir"; else rm -f "$out_dir/app.zip"; fi
    case "$prc:$row" in 0:*release) do_model_checks brief; do_risk_checks brief ;; esac  # after the package is gone; its result never changes the gate's
    return $prc
  fi
  echo "GATE build FAIL (exit $rc, ${t}s${ej:+, $nerr error(s) in $(basename "$ej")}). Errors:"
  grep -E 'error|Error|CE[0-9]{4}|FAILED' "$out_dir/build.log" | grep -v WebExtensionsRunner | head -40
  if [ $rc -eq 12 ] || grep -qi 'No MxBuild toolchain' "$out_dir/build.log"; then
    if [ "${MX_FORM:-}" = groups ]; then  # 0.0.11/0.9: MxBuild per app version from the CDN; 11.18.0 is there since 2026-12-21
      echo "hint: no MxBuild yet. On Linux run \`$MENDIX toolchain download <the app's Mendix version>\` once (~820 MB, ~11 s): 11.18.0 for an 11.18 app (the kit's default), 11.17.1 for an 11.17 app (this CLI writes 11.17 apps as 11.17.1 and refuses an 11.17.0 MxBuild; \`$MENDIX toolchain list\` names each). On macOS there is none to download: install Studio Pro of the app's Mendix version (this gate looks for it in /Applications; elsewhere: \`$MENDIX toolchain set <path>\`)."
    else
      echo "hint: no MxBuild yet. On Linux run \`$MENDIX toolchain download\` once (~820 MB); on macOS install Studio Pro 11.16.1+ or use bin/mendix-container.sh."
    fi
  fi
  echo "full log: $out_dir/build.log"; note build FAIL "$t"; rm -f "$out_dir/app.zip"; return 1
}

# lock_ok: refuse a write while another writer holds <App>.mpr.lock (the pid of the server bin/mendix-serve.sh started is ours).
lock_ok() {
  command -v mendix_lock_check >/dev/null 2>&1 || return 0  # an edited older mendix-bin.sh: the CLI's own exit 7 still refuses
  mendix_lock_check "$mpr" "$(cat "$root/.mendix-serve/server.pid" 2>/dev/null)" && return 0
  echo "GATE $1 REFUSED: another writer holds the app; nothing written"; note "$1" REFUSED 0; return 1
}

# do_test: the testflow gate (header). The JSON goes to a temp dir; stdout's report and stderr's runtime log to test.log.
do_test() {
  merge_marker test || return 1
  [ -n "${MX_TEST:-}" ] || { echo "GATE test COULD NOT RUN: this Mendix CLI has no app test (0.0.11-beta or later runs native testflows)"; note test FAULT 0; return 2; }
  guard="$(dirname "$0")/test-guard.js"; gpid=$(cat "/proc/$$/winpid" 2>/dev/null || echo $$)  # winpid: Git Bash, where node sees the Windows pid
  if [ -f "$guard" ] && command -v node >/dev/null 2>&1; then
    # shellcheck disable=SC2086
    node "$guard" begin --runner testflow --root "$root" --app "$(dirname "$mpr")" --pid "$gpid" ${trow:+--row "$trow"} ${tmod:+--module "$tmod"} ${twhy:+--why "$twhy"} -- $tests
    [ $? -ne 3 ] || return 2
  else
    guard=""; grep -qiE '^[[:space:]>*-]*Test guard[[:space:]*]*:[[:space:]*`]*on' "$root/PROJECT.md" 2>/dev/null \
      && echo "test-guard: NOT RUN (no bin/test-guard.js or no node): the testflows run unguarded"  # said only to a project that asked for it
  fi
  out_dir=$(mktemp -d "${TMPDIR:-/tmp}/mendix-gate.XXXXXX") || return 2
  t0=$(date +%s); i=0
  while :; do
    # shellcheck disable=SC2086  # $tests: the names the person gave, one word each
    "$MENDIX" $MX_TEST "$mpr" $tests ${tcfg:+--configuration "$tcfg"} --json "$out_dir/tests.json" > "$out_dir/test.log" 2>&1; rc=$?
    [ $rc -ne 0 ] && [ $i = 0 ] && grep -q 'Component Host failed to start' "$out_dir/test.log" || break
    echo "mendix-gate: MxBuild's Component Host did not start (exit $rc); retrying once (first-build flake, MxBuild 11.18.0)"; i=1
  done
  t=$(( $(date +%s) - t0 ))
  j="$out_dir/tests.json"; num() { grep -oE "\"$1\"[[:space:]]*:[[:space:]]*[0-9]+" "$j" 2>/dev/null | head -1 | grep -oE '[0-9]+$'; }
  np=$(num passed); nf=$(num failed); ne=$(num errors); np=${np:-0}; nf=${nf:-0}; ne=${ne:-0}
  res=NONE; [ $rc = 1 ] && res=FAIL; [ $rc = 0 ] && [ "$np" -ge 1 ] && [ "$nf" -eq 0 ] && [ "$ne" -eq 0 ] && res=PASS
  [ -z "$guard" ] || node "$guard" end --root "$root" --pid "$gpid" --result "$res" --seconds "$t"
  what="${tests# }"; what=${what:-all testflows}
  case $rc in
    0) if [ "$np" -ge 1 ] && [ "$nf" -eq 0 ] && [ "$ne" -eq 0 ]; then
         echo "GATE test PASS: $np passed, 0 failed, 0 errors ($what, ${t}s)"; note test PASS "$t"; rm -rf "${out_dir:?}"; return 0
       fi
       echo "GATE test PENDING: no testflow ran ($what: $(grep -m1 -E 'No testflows' "$out_dir/test.log" || echo "$np passed")); a gate with nothing to run is not green. Write one with (testflow M.TEST_x ... (n assert \"expr\" \"msg\")) in create-microflow!, then re-run"
       note test PENDING "$t"; rm -rf "${out_dir:?}"; return 3 ;;
    1) echo "GATE test FAIL: $np passed, $nf failed, $ne errors ($what, ${t}s)"
       if py=$(find_py); then "$py" -c 'import json,sys
for x in json.load(open(sys.argv[1])).get("tests", []):
    if x.get("status") != "passed":
        print("  %s %s: %s" % (x.get("status"), x.get("id"), x.get("message") or ""))
        for a in x.get("assertions") or []:
            if not a.get("passed"): print("    assert: %s" % a.get("message"))' "$j" 2>/dev/null
       else grep -E 'failed|error' "$out_dir/test.log" | grep -v WebExtensionsRunner | head -20; fi
       echo "results: $j"; note test FAIL "$t"; return 1 ;;
    3) echo "GATE test COULD NOT RUN (exit 3): $(grep -m1 'error:' "$out_dir/test.log") (a named testflow or module does not exist: a fault, never a pass)"; note test FAULT "$t"; rm -rf "${out_dir:?}"; return 2 ;;
    7) echo "GATE test COULD NOT RUN (exit 7): another writer holds the app ($(basename "$mpr").lock)"; note test FAULT "$t"; rm -rf "${out_dir:?}"; return 2 ;;
    *) echo "GATE test COULD NOT RUN (exit $rc, ${t}s):"; grep -E 'error|ERROR|CRITICAL' "$out_dir/test.log" | grep -v WebExtensionsRunner | head -15
       echo "full log: $out_dir/test.log"; note test FAULT "$t"; return 2 ;;
  esac
}

# do_upgrade <version>: in-place convert, then the stale cache out, then the check gate (header).
do_upgrade() {
  v=$row; case "$v" in [0-9]*.[0-9]*) ;; *) echo "usage: $0 upgrade <Mendix version, e.g. 11.18>" >&2; return 2 ;; esac
  [ "${MX_FORM:-}" = groups ] && [ -n "${MX_TARGET:-}" ] || { echo "GATE upgrade COULD NOT RUN: needs Mendix CLI 0.0.11-beta or later (app convert)"; return 2; }
  merge_marker upgrade || return 1
  if "$(dirname "$0")/mendix-serve.sh" status >/dev/null 2>&1; then
    echo "mendix-gate: the MCP server holds the project; (save!), bin/mendix-serve.sh stop, then upgrade" >&2; return 2
  fi
  lock_ok upgrade || return 1
  app=$(cd "$(dirname "$mpr")" && pwd); ulog=$(mktemp "${TMPDIR:-/tmp}/mendix-gate-upgrade.XXXXXX") || return 2
  t0=$(date +%s); "$MENDIX" app convert "$MX_TARGET" "$v" -p "$app" > "$ulog" 2>&1; rc=$?; t=$(( $(date +%s) - t0 ))
  if [ $rc -ne 0 ]; then
    [ $rc = 7 ] && echo "another writer holds the app (exit 7)"
    echo "GATE upgrade FAIL (exit $rc, ${t}s):"; tail -15 "$ulog"; rm -f "$ulog"; note upgrade FAIL "$t"; return 1
  fi
  grep -E '^Saved |warnings, .*errors' "$ulog" | head -2; rm -f "$ulog"
  [ -d "$app/.mendix-cache/cli/cache" ] && rm -rf "${app:?}/.mendix-cache/cli/cache" \
    && echo "upgrade: removed .mendix-cache/cli/cache (after convert a stale cache read the app's own modules as imported, MML5008)"
  echo "GATE upgrade PASS: Mendix $v (${t}s)"; note upgrade PASS "$t"; do_check
}

# do_layout: bin/layout-app.scm through one script run (run-scheme before 0.0.11) with (save!) last, only from a 0-error check and only when the run
# left no error in the app's own modules; then the check gate. The script's own header says why Marketplace modules are left out.
# A run that moved nothing ((revisions 0 0): its (save!) writes no project file, V 0.0.7-beta) prints "layout: PASS (no
# change)" and writes NO GATE-LOG row and runs no check: gate-check.sh treats any newer GATE-LOG row as a model change
# that makes the Stage 6 proofs stale. A CLI without layout-microflow! (the 11.16 run-lisp builds): SKIP, exit 0.
layout_save() { layout_scm; printf '(list la-result (if (null? la-errors) (save!) (quote not-saved)))\n'; }
layout_run() {  # sets out and t
  t0=$(date +%s)
  out=$(layout_save | "$MENDIX" ${MX_RUN:-run-$(mendix_lang)} "$mpr" - --fuel 4000000000 --time-limit 300 2>&1 | grep -v '^Picked up'); t=$(( $(date +%s) - t0 ))
}
do_layout() {
  merge_marker layout || return 1
  [ -f "$(dirname "$0")/layout-app.scm" ] || { echo "mendix-gate: no bin/layout-app.scm (run the toolkit's sync-project.sh)" >&2; return 2; }
  if "$(dirname "$0")/mendix-serve.sh" status >/dev/null 2>&1; then
    echo "mendix-gate: the MCP server holds the project; (save!), then apply 'bin/mendix-gate.sh layout --body', then (save!) alone when its (errors) is (), then bin/mendix-gate.sh check $row" >&2; return 2
  fi
  lock_ok layout || return 1
  cout=$("$MENDIX" ${MX_CHECK:-check} "$mpr" --gnu --fail-on error 2>&1); crc=$?
  # exit 1 is "errors found" only with a diagnostics summary: an .mpr check cannot open also exits 1 (SqliteFailure, 0.0.7-beta)
  [ $crc = 1 ] && ! echo "$cout" | grep -qE 'mendix (app )?check: diagnostics: [1-9][0-9]* error' && crc=2
  case $crc in
    0) ;;
    1) echo "GATE layout REFUSED: mendix check is not at 0 errors before the layout; fix those first, nothing applied"; note layout REFUSED 0; return 1 ;;
    *) echo "GATE layout COULD NOT RUN: mendix check exit $crc; nothing applied"; echo "$cout" | tail -10; note layout FAULT 0; return 2 ;;
  esac
  layout_run
  if echo "$out" | grep -qE "'layout-(microflow|domain-model)[^' ]*' isn't bound|[Uu]nbound[^(]*layout-(microflow|domain-model)"; then
    echo "layout: SKIP (needs Mendix CLI 0.0.7-beta+: this CLI has no layout-microflow!)"; return 0
  fi
  # the result before the save's value: " #<unspecified>" on 0.0.7-beta, " (app-saved <App>)" on 0.0.11-beta
  res=$(echo "$out" | grep -oE '\(flows [0-9]*\) \(domain-models [0-9]*\) \(errors .*\)\) (#|\(app-saved)' | sed -E 's/\) (#|\(app-saved)$//' | tail -1)
  case "$out" in
    # no own module at all: every one is marked imported or protected, so nothing was laid out. Never a PASS; exit 0 like the
    # other SKIP, because an app that holds only imported modules has nothing to fix.
    *"(modules)) "*"(saved "*) echo "layout: SKIP (nothing laid out: the app has no own module to lay out. One of yours under (imported ...)? Turn its Imported module toggle off, after asking): ${res:-no result} (${t}s); no GATE-LOG row" ;;
    # the save trailer: (saved saved) on 0.0.7-beta, (saved #t) on 0.0.11-beta
    *"(revisions 0 0)"*"(saved saved)"*|*"(revisions 0 0)"*"(saved #t)"*) echo "layout: PASS (no change): ${res:-nothing moved} (${t}s); nothing written, no check, no GATE-LOG row" ;;
    *"(saved saved)"*|*"(saved #t)"*) echo "GATE layout PASS: ${res:-laid out} (${t}s); saved"; note layout PASS "$t"; do_check ;;
    *"already open in another process"*) echo "GATE layout REFUSED: another writer holds the app (exit 7); nothing saved"; note layout REFUSED "$t"; return 1 ;;
    *) echo "$out" | tail -20; echo "GATE layout FAIL: the run failed or left errors; nothing saved"; note layout FAIL "$t"; return 1 ;;
  esac
}

# do_layout_changed (header, layout --changed). One run, one transaction. Before it a copy of the .mpr and of those flows' files, the
# only ones it writes; with the server up (undo!) is the way back, because a file put back under a server is not seen by it.
lc_note() { echo "NOTE: auto layout skipped, the flows keep their places: $1"; }
lc_mcp() {  # one call; a call that outlives its request answers (in-progress ...) and goes on: ask until it ends (bin/warm-app.sh settled)
  _lm=$("$py" "$here/mcp-call.py" "$@" --app "$(basename "$mpr" .mpr)" 2>&1); _li=0
  while [ $_li -lt 20 ]; do
    case "$_lm" in *"(in-progress"*) ;; *) break ;; esac
    _lm=$("$py" "$here/mcp-call.py" read '(app-status)' --app "$(basename "$mpr" .mpr)" 2>&1); _li=$((_li+1))
  done; printf '%s\n' "$_lm"
}
lc_revs() { printf '%s\n' "$1" | sed -n 's/^[^"]*(revisions \([0-9][0-9]*\) \([0-9][0-9]*\)).*/\1 \2/p' | head -1; }  # "before after": the server counts on, a script run starts at 0
lc_check() {  # the warm server's check when it can answer, else the CLI's, which reads the saved files beside a server
  sleep 1  # the log keeps whole seconds: a check in the second of the save reads as older than the model
  if [ $served = 1 ] && [ -f "$here/warm-app.sh" ]; then bash "$here/warm-app.sh" check "$row"; _lr=$?; [ $_lr -gt 1 ] || return $_lr; fi
  do_check
}
lc_same() { while IFS= read -r f; do cmp -s "$keep/$f" "$app/$f" || return 1; done < "$keep/list"; }  # is the model still the copy?
lc_sums() { while IFS= read -r f; do cksum < "$app/$f"; done < "$keep/files"; }
lc_back() {  # the model as it was before the layout, only while the layout is its last change. 1: a newer change, nothing undone; 2: went wrong
  if [ $served = 1 ]; then  # one script, so that no other client gets in between
    [ "$r2" = $((r1+1)) ] || return 1
    _lv=; [ $saved = 0 ] || _lv='(save!)'
    case "$(lc_mcp apply "(if (= (revision) $r2) (list (undo!) $_lv) 'moved-on)")" in
      *"(value moved-on)"*) return 1 ;; *branch-undone*"(saved #t)"*|*branch-undone*"(saved saved)"*) return 0 ;; *branch-undone*) return $((saved*2)) ;; *) return 2 ;; esac
  fi
  [ ! -s "$keep/sums" ] || [ "$(lc_sums)" = "$(cat "$keep/sums")" ] || return 1  # no sums: stopped inside the layout run itself
  trap '' HUP INT TERM  # a second signal must not see it half put back; lc_end ends this
  _lb=0; while IFS= read -r f; do cmp -s "$keep/$f" "$app/$f" || cp -p "$keep/$f" "$app/$f" || _lb=2; done < "$keep/files"; return $_lb
}
lc_end() { trap - HUP INT TERM; rm -rf "${keep:?}"; }
lc_stop() {  # Ctrl-C
  _lb=0; [ $served = 1 ] || [ ! -s "$keep/files" ] || lc_back || _lb=$?
  [ $_lb != 2 ] || { echo "NOTE: auto layout stopped; the files from before it are in $keep"; exit 130; }
  [ $_lb != 1 ] || echo "NOTE: auto layout stopped; the model has a newer change, so nothing was undone: the flows stay laid out"
  lc_end; [ $served = 0 ] || echo "NOTE: auto layout stopped; $([ $saved = 1 ] && echo "the flows may be laid out and are not checked" || echo "the MCP server may still finish it: look at the model before the next (save!)")"; exit 130
}
lc_done() {  # what is in place now, so that the next run does not ask again
  _ll="$root/docs/progress/LAYOUT-LOG.tsv"; [ -s "$_ll" ] || printf 'time\trow\tcommit\tflow\tsteps\n' > "$_ll"
  _lt=$(date '+%Y-%m-%d %H:%M:%S'); _lh=$(git -C "$root" rev-parse HEAD)
  awk -F'\t' -v t="$_lt" -v r="$row" -v h="$_lh" 'BEGIN { OFS = "\t" } { print t, r, h, $1, $3 }' "$keep/flows" >> "$_ll"
}
lc_checked() {  # lc_checked PASS|FAIL: 0 when that is the newest check in the log and no model file is newer (bin/commit-guard.sh reads the log the same way)
  _lt=$(tr -d '\r' < "$glog" | awk -F'\t' -v w="$1" '$3 == "check" || $3 == "build" { r = $4 == w && (w == "PASS" || $3 == "check") ? $1 : "" } END { gsub(/[-: ]/, "", r); print r }')
  [ ${#_lt} = 14 ] && touch -t "${_lt%??}.${_lt#????????????}" "$keep/ref" 2>/dev/null && [ -z "$(find "$mpr" "$app/mprcontents" -type f -newer "$keep/ref" | head -1)" ]
}
do_layout_changed() {
  if grep -qiE '^[[:space:]>*-]*Auto layout[[:space:]*]*:[[:space:]*`]*off' "$root/PROJECT.md" 2>/dev/null; then return 0; fi
  if grep -qE '^[[:space:]]*([-*][[:space:]]*)?pre-judge[[:space:]]*:' "$root/docs/progress/STAGE6-CLOSE.md" 2>/dev/null; then lc_note "the pre-judge was done, so layouts have stopped"; return 0; fi
  here=$(cd "$(dirname "$0")" && pwd); app=$(dirname "$mpr"); served=0; saved=0; r1=""; r2=""; out=""; lwhy=""
  [ ! -e "$app/mendix-merge-pending" ] && [ ! -e "$app/modeler-merge-marker" ] || { lc_note "a merge is not finished"; return 0; }
  { grep -q "'flows-changed'" "$here/model-impact.py" && grep -q '@@FLOWS@@' "$here/layout-app.scm"; } 2>/dev/null \
    || { lc_note "bin/model-impact.py or bin/layout-app.scm is missing or older (the toolkit's sync-project.sh)"; return 0; }
  py=$(find_py) || { lc_note "no Python 3"; return 0; }
  keep=$(mktemp -d "${TMPDIR:-/tmp}/layout-before.XXXXXX") || { lc_note "no temporary folder"; return 0; }
  trap lc_stop HUP INT TERM
  case "$row" in *release) _lf=. ;; all|ALL|-) _lf=all ;; *) _lf=$row ;; esac
  "$py" "$here/model-impact.py" flows-changed "$app" "$root" "$_lf" > "$keep/list" 2> "$keep/err" || { lc_note "$(tail -1 "$keep/err")"; lc_end; return 0; }
  cat "$keep/err"; tr -d '\r' < "$keep/list" > "$keep/flows"; n=$(grep -c . "$keep/flows")
  [ "$n" -gt 0 ] || { lc_end; return 0; }  # nothing to say
  if lc_checked FAIL; then lc_note "the last check of this model failed; fix that first"; lc_end; return 0; fi
  # a model change nobody checked yet must stay visible to Stage 6: bin/gate-check.sh leaves out only a layout logged as PASS, with its check
  lres=PASS; lc_checked PASS || lres="PASS, with model changes not checked before"
  flows="($(cut -f1 "$keep/flows" | tr '\n' ' '))"; dms="#f"
  { basename "$mpr"; cut -f2 "$keep/flows"; } > "$keep/list"
  while IFS= read -r f; do mkdir -p "$keep/$(dirname "$f")" && cp -p "$app/$f" "$keep/$f" || { lwhy="the model could not be copied first"; break; }; done < "$keep/list"
  # the check would rebuild the pages of an app that is under test
  if [ -z "$lwhy" ] && command -v node >/dev/null 2>&1 && grep -q "'busy'" "$here/test-guard.js" 2>/dev/null; then
    lwhy=$(node "$here/test-guard.js" busy --pid "${MXTK_LAYOUT_FOR:-0}") && lwhy=""; fi
  if [ -n "$lwhy" ]; then :
  elif "$here/mendix-serve.sh" status >/dev/null 2>&1; then
    served=1; _la=$(lc_mcp read '(apps)')
    case "$_la" in
      *"(unsaved #f)"*) t0=$(date +%s); layout_save | grep -v '^(import' > "$keep/run.scm"; out=$(lc_mcp apply --file "$keep/run.scm"); t=$(( $(date +%s) - t0 )) ;;
      *"(unsaved #t)"*) lwhy="the MCP server holds changes that are not saved" ;;
      *) lwhy="the MCP server did not answer: $(printf '%s' "$_la" | head -1 | cut -c1-200)" ;;
    esac
  elif command -v mendix_lock_check >/dev/null 2>&1 && ! mendix_lock_check "$mpr" 2>/dev/null; then lwhy="another program has the app open (Studio Pro?)"
  elif ! lc_same; then lwhy="the model changed just now"
  else mv "$keep/list" "$keep/files"; layout_run; lc_sums > "$keep/sums.new"; mv "$keep/sums.new" "$keep/sums"; fi
  [ -z "$lwhy" ] || { lc_note "$lwhy"; lc_end; return 0; }
  case "$out" in *"(in-progress"*) lc_end; echo "NOTE: auto layout: the MCP server is still at it; it saves when it ends. Then: bin/warm-app.sh check $row"; return 0 ;; esac
  set -- $(lc_revs "$out"); r1=${1:-}; r2=${2:-}
  case "$out" in
    *"(saved saved)"*|*"(saved #t)"*)
      if [ -n "$r1" ] && [ "$r1" = "$r2" ]; then lc_done; lc_end; echo "layout: $n new or changed flow(s) already in place; nothing written, no check"; return 0; fi
      saved=1
      moved=$(while IFS="$(printf '\t')" read -r _lq f _lx; do cmp -s "$keep/$f" "$app/$f" || echo "$_lq"; done < "$keep/flows"); _lk=$(printf '%s\n' "$moved" | grep -c .)
      echo "GATE layout PASS: $_lk of $n new or changed flow(s) moved, no other flow touched (${t}s): $(printf '%s\n' "$moved" | head -8 | tr '\n' ' ')$([ "$_lk" -le 8 ] || echo "...")"
      note layout "$lres" "$t"
      if lc_check; then
        lc_done; lc_end
        # the check rebuilt the pages under a running app: serve them again. BASE may name another app (a release package)
        [ $served = 0 ] || [ ! -s "$root/.mendix-serve/served-model" ] || case "$(env -u BASE bash "$here/warm-app.sh" status 2>&1)" in *"warm-app: down"*) ;; *) env -u BASE bash "$here/warm-app.sh" up ;; esac
        return 0
      fi
      lwhy="the check did not pass after it" ;;
    *not-saved*) lwhy="it would have left errors" ;;
    *) lwhy="the run failed: $(printf '%s\n' "$out" | grep . | tail -1 | cut -c1-200)" ;;
  esac
  # with a server, a run that ended in an error changed nothing there, and one that was not saved holds its moves unsaved
  if [ $served = 1 ] && { [ -z "$r1" ] || [ "$r1" = "$r2" ]; }; then lc_note "$lwhy"; lc_end; return 0; fi
  _lb=0; lc_back || _lb=$?
  case $_lb$served in
    0*) lc_note "$lwhy" ;;
    1*) echo "NOTE: auto layout: $lwhy, and the model has a newer change, so nothing was undone: the flows stay laid out"; saved=0 ;;
    21) echo "NOTE: auto layout: $lwhy, and the MCP server did not confirm the undo: look at the model before the next (save!)"; saved=0 ;;
    *) trap - HUP INT TERM; echo "NOTE: auto layout: $lwhy, and the places could not be put back; the files from before it are in $keep"; return 0 ;;
  esac
  lc_end; [ $saved = 0 ] || lc_check
  return 0
}

case "$what" in
  check|build|all) if [ "$what" = all ]; then do_check && do_build; else "do_$what"; fi; grc=$?
    case "$what:$row" in build:*release|all:*release) handover_note ;; *) [ ! -f "$root/docs/trace.md" ] || handover_note ;; esac
    exit $grc ;;
  test) do_test ;;
  upgrade) do_upgrade ;;
  layout) if [ $changed = 1 ]; then do_layout_changed; else do_layout; fi ;;
  lint) do_lint ;;
  model-checks) do_model_checks ;;
  risk-checks) do_risk_checks ;;
  *) echo "usage: $0 check|build|all|layout|model-checks|risk-checks [<row>] [--keep] [--run] [--domain-models] [--body] [--changed] | test [<Module>|<Module.TEST_x>]... [--row <id>|--module <Module>] [--why <reason>] [--configuration <name>] | lint <Module>... | upgrade <version>" >&2; exit 2 ;;
esac
