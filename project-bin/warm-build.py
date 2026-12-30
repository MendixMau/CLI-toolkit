#!/usr/bin/env python3
"""bin/warm-build.py <App.mpr> <out.zip> | stop <App.mpr>: a package from a kept MxBuild. Called by mendix-gate.sh build.

A cold `mendix app build` starts MxBuild anew, and every new MxBuild 11.18.0 waits about 30 s, idle, for two editor
interfaces that only Studio Pro has. A kept `mxbuild --serve` waits once. It reads the project from disk on every
request.

Exit 0: <out.zip> is there and MxBuild said Success. ANYTHING else (no toolchain, not enough memory, another build on
this server, a problem in the model, a crash): exit 3, one line why, no <out.zip>. The gate then builds cold, so only a cold build
ever FAILs a row, and a release package is always built cold.
Busy (a killed gate left its build running), or no answer in MXTK_WARM_BUILD_TIMEOUT (240) s: the server is stopped, and
gone, BEFORE that exit 3. The cold build never shares deployment/ with it, and the next build gets a new server.

One server per app, on 127.0.0.1. Its keeper (`_keep`) holds an open lock on .mendix-serve/mxbuild.lock while it lives, and stops
the server after MXTK_WARM_BUILD_IDLE (1800) s without a build, on `stop`, or when the app folder is gone. No process is
ever looked up by name or by a stored pid.
Linux and macOS. MXTK_WARM_BUILD=0 turns it off (the gate reads it). MXTK_WARM_BUILD_MB (2500): free memory a NEW
server needs, Linux only."""
import http.client, json, os, shutil, signal, socket, sqlite3, subprocess, sys, time, urllib.error, urllib.request

class Cold(Exception): pass

def paths(mpr):
    d = os.path.join(os.path.dirname(mpr), '.mendix-serve')
    return {k: os.path.join(d, 'mxbuild.' + k) for k in ('lock', 'json', 'stop', 'used', 'log', 'busy')}

def held(path):
    """The open file when we got the lock, None when another process has it."""
    import fcntl
    f = open(path, 'a')
    try: fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB); return f
    except OSError: f.close(); return None

def mendix_cli():
    """The CLI the gate resolved ($MENDIX, else `mendix` on PATH), as the full path of a program that exists: never a string from the
    environment handed to a process as it is."""
    found = shutil.which(os.environ.get('MENDIX', 'mendix'))
    if not found: raise Cold('no program at $MENDIX, and no `mendix` on PATH')
    return os.path.abspath(found)

def java_home():
    """$JAVA_HOME as a full path, checked: it holds a bin/java that can run."""
    home = os.path.abspath(os.environ.get('JAVA_HOME') or os.devnull)
    if not os.access(os.path.join(home, 'bin', 'java'), os.X_OK): raise Cold('no JAVA_HOME')
    return home

def modeler(mpr):
    c = sqlite3.connect(mpr)
    try: v = c.execute('select _ProductVersion from _MetaData').fetchone()[0]
    finally: c.close()
    listed = subprocess.run([mendix_cli(), 'toolchain', 'list'], stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=30).stdout
    for line in listed.splitlines():
        if line.startswith('ok') and ' at ' in line and ('Mendix %s ' % v) in line:
            m = os.path.join(line.split(' at ', 1)[1].split(', from ')[0].strip(), 'modeler', 'mxbuild')
            if os.access(m, os.X_OK): return m
    raise Cold('no MxBuild %s in `mendix toolchain list`' % v)

def post(port, body, timeout):
    op = urllib.request.build_opener(urllib.request.ProxyHandler({}))  # never through HTTPS_PROXY
    r = urllib.request.Request('http://127.0.0.1:%d/build' % port, json.dumps(body).encode(), {'Content-Type': 'application/json'})
    try:
        with op.open(r, timeout=timeout) as a: return a.read().decode('utf-8', 'replace')
    except urllib.error.HTTPError as e: return e.read().decode('utf-8', 'replace')

def group(srv, sig):
    try: os.killpg(srv.pid, sig)
    except (ProcessLookupError, PermissionError): pass  # all gone (macOS says the second for a group of zombies)

def keep(mpr, exe, java):
    """Detached: owns the server from start to stop."""
    p = paths(mpr); lock = held(p['lock'])
    if not lock: return
    for g in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP): signal.signal(g, lambda *_: sys.exit(0))  # runs `finally`
    for k in ('json', 'stop'):
        if os.path.exists(p[k]): os.remove(p[k])
    open(p['used'], 'w').close()
    s = socket.socket(); s.bind(('127.0.0.1', 0)); port = s.getsockname()[1]; s.close()
    idle = float(os.environ.get('MXTK_WARM_BUILD_IDLE') or 1800)
    with open(p['log'], 'w') as log:
        srv = subprocess.Popen([exe, '--serve', '--host=127.0.0.1', '--port=%d' % port, '--java-home=' + java,
                                '--java-exe-path=' + os.path.join(java, 'bin', 'java')], stdin=subprocess.DEVNULL, stdout=log, stderr=log,
                               start_new_session=True)  # a group of its own, so its helpers go with it
    try:
        with open(p['json'] + '.new', 'w') as f: json.dump({'port': port, 'exe': exe, 'java': java}, f)
        os.replace(p['json'] + '.new', p['json'])
        while srv.poll() is None and not os.path.exists(p['stop']) and os.path.exists(mpr):
            busy = held(p['busy'])  # a build under way is not idle, however long it takes
            if busy:
                over = time.time() - os.path.getmtime(p['used']) > idle
                if over: break  # still holding busy: no build can start on a server that is going away
                busy.close()
            time.sleep(1)
    except OSError: pass  # the app folder was deleted under us
    finally:
        group(srv, signal.SIGTERM)
        try: srv.wait(15)
        except subprocess.TimeoutExpired: pass
        group(srv, signal.SIGKILL); srv.wait()
        for k in ('json', 'stop'):
            if os.path.exists(p[k]): os.remove(p[k])

def alive(p):
    f = held(p['lock'])
    if f: f.close(); return False
    return True

def stop(p):
    if not os.path.exists(p['lock']) or not alive(p): return
    open(p['stop'], 'w').close()
    end = time.time() + 25
    while alive(p) and time.time() < end: time.sleep(0.2)

def answers(st):
    try: socket.create_connection(('127.0.0.1', st['port']), 2).close(); return True
    except OSError: return False

def state(p):
    try:
        with open(p['json']) as f: return json.load(f)
    except (OSError, ValueError): return None

def build(mpr, out):
    java = java_home()
    float(os.environ.get('MXTK_WARM_BUILD_IDLE') or 0)  # the keeper reads it: a bad value stops here, not there, unseen, after 60 s
    exe = modeler(mpr); p = paths(mpr); os.makedirs(os.path.dirname(p['lock']), exist_ok=True)
    busy = held(p['busy'])
    if not busy: raise Cold('another build uses the kept MxBuild')
    st = state(p) if alive(p) else None
    if st and ((st['exe'], st['java']) != (exe, java) or not answers(st)): stop(p); st = None
    if not st:
        try:
            with open('/proc/meminfo') as f: free = [int(x.split()[1]) // 1024 for x in f if x.startswith('MemAvailable')][0]
        except (OSError, IndexError): free = None
        need = int(os.environ.get('MXTK_WARM_BUILD_MB') or 2500)
        if free is not None and free < need: raise Cold('%d MB memory free, a kept MxBuild wants %d' % (free, need))
        if os.path.exists(p['json']): os.remove(p['json'])  # of a keeper that was killed
        subprocess.Popen([sys.executable, os.path.abspath(__file__), '_keep', mpr, exe, java], stdin=subprocess.DEVNULL,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    end = time.time() + 60
    while True:
        st = state(p)
        if st and answers(st): break
        if time.time() > end: raise Cold('the kept MxBuild did not start in 60 s, see ' + p['log'])
        time.sleep(0.2)
    # mdaFilePath is the output of every target; MxBuild's help text only calls it 'output'
    wait = float(os.environ.get('MXTK_WARM_BUILD_TIMEOUT') or 240)
    try: answer = post(st['port'], {'target': 'PortableAppPackage', 'projectFilePath': mpr, 'mdaFilePath': out}, wait)
    except (OSError, http.client.HTTPException) as e:  # timed out, or the connection was lost
        stop(p); raise Cold('no answer from the kept MxBuild (%s), stopped it' % (str(e) or type(e).__name__))
    open(p['used'], 'w').close()
    try: a = json.loads(answer)
    except ValueError: a = None
    if not isinstance(a, dict): raise Cold('MxBuild answered something else: ' + answer[:200])
    if a.get('status') == 'Busy': stop(p); raise Cold('the kept MxBuild was still busy with an earlier build, stopped it')
    if a.get('status') != 'Success' or not os.path.exists(out) or not os.path.getsize(out):
        raise Cold('the kept MxBuild said %s: %s' % (a.get('status'), ' '.join(str(a.get('message') or a.get('problems') or 'no package').split())[:300]))

def main(a):
    if len(a) == 4 and a[0] == '_keep': return keep(*a[1:])
    if len(a) != 2: print(__doc__); return 2
    if a[0] == 'stop': stop(paths(os.path.abspath(a[1]))); return 0
    mpr, out = map(os.path.abspath, a)
    try: build(mpr, out); return 0
    except Exception as e:  # whatever it is, the cold build decides
        if os.path.exists(out): os.remove(out)
        print('warm-build: %s' % (e if isinstance(e, Cold) else '%s: %s' % (type(e).__name__, e))); return 3

if __name__ == '__main__': sys.exit(main(sys.argv[1:]))
