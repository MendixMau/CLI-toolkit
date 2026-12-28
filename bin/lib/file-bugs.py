"""file-bugs.py: engine behind bin/file-bugs.sh (see that file for the contract).

Reads <project>/docs/bugs.jsonl, redacts, and DRAFTS. It posts nothing and makes no network call: there is no
GitHub client in this file. A person reads the draft, searches the tracker, and sends it. Two trackers: see TARGETS.
"""
import argparse, collections, datetime, ipaddress, json, os, re, subprocess, sys, tempfile, unicodedata, urllib.parse

TARGETS = {"mendixcli": "mendix/mendix-cli", "toolkit": "MendixMau/ham-toolkit"}
TOOLKIT_ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ALLOWED_REPOS = tuple(v.lower() for v in TARGETS.values())
URL_MAX = 6000
TITLE_URL_MAX = 1200
LOCAL_PREFIX = "PBUG"
LOG_LINES = 40
LOG_CHARS = 8000
FENCE = "`" * 3
STOP_NAMES = {"system", "administration", "atlas_core", "atlas_web_content", "marketplace",
              "mxmodelreflection", "root", "user", "admin", "test", "mendix", "mxcli", "module",
              "entity", "app", "main"}
TOKEN_WORDS = "module entity doc attr app host user path ip url email token key redacted commit phone"
GENERIC_ATTRS = {"name", "description", "title", "status", "type", "value", "date", "code", "email", "amount",
                 "number", "count", "active", "created", "changed", "owner", "text", "comment", "notes", "price",
                 "quantity", "address", "phone", "state", "category", "label", "order", "result", "message"}
FILE_EXT = set("mpr mdl scm md json jsonl sh py js ts tsx jsx css scss html htm xml yaml yml txt log sql zip mpk jar java "
               "exe dll png jpg jpeg gif svg pdf csv toml ini cfg conf lock tsv properties tmp bak swp map gz tar "
               "mjs cjs rb go rs c h cpp class so dylib bat ps1 cmd env pem key crt".split())
# Names that are ordinary words, short, or mxcli/MDL/Mendix words: matched as whole words or identifier
# segments only, never inside other words. KW_NAMES are verbs/keywords: matched only in their exact
# spelling, so `mxcli create` or `check` in prose survive an entity called Create or Check.
KW_NAMES = set("""create check describe build show list edit view new test run init add drop alter select insert update delete
exec execute lint format validate search install uninstall marketplace catalog open save close start stop import export diff
apply rename move set get use help version doctor sync serve tunnel domain page microflow nanoflow entity module enumeration
association attribute workflow snippet layout widget security project report input output index status error warning""".split())
COMMON_NAMES = set("""order orders home admin account accounts user users customer customers product products item items sales
shop store invoice invoices payment payments person people employee employees task tasks ticket tickets message messages
document documents request requests setting settings person address data file files group groups role roles event events
booking bookings contact contacts company department project projects client clients supplier vendor article articles
category categories price offer offers cart basket delivery shipment""".split())
CONF_SKIP = {"package.json", "package-lock.json", "bugs.jsonl", "tsconfig.json"}

_CONF = {"\u0430": "a", "\u0435": "e", "\u043e": "o", "\u0440": "p", "\u0441": "c", "\u0445": "x", "\u0443": "y",
         "\u0456": "i", "\u0458": "j", "\u0455": "s", "\u0501": "d", "\u04bb": "h", "\u0410": "A", "\u0412": "B",
         "\u0415": "E", "\u041a": "K", "\u041c": "M", "\u041d": "H", "\u041e": "O", "\u0420": "P", "\u0421": "C",
         "\u0422": "T", "\u0425": "X", "\u0405": "S", "\u0406": "I", "\u0408": "J", "\u0391": "A", "\u0392": "B",
         "\u0395": "E", "\u0396": "Z", "\u0397": "H", "\u0399": "I", "\u039a": "K", "\u039c": "M", "\u039d": "N",
         "\u039f": "O", "\u03a1": "P", "\u03a4": "T", "\u03a5": "Y", "\u03a7": "X", "\u03bf": "o", "\u03bd": "v",
         "\u03b1": "a", "\u03b9": "i", "\u0131": "i"}
_CONF = {ord(k): v for k, v in _CONF.items()}
LB = r"(?:-?[ \t]*\r?\n[ \t]*)?"          # a name may be split by a line break (optionally hyphenated)

KEYW = r"(?:password|passwd|pwd|secret|token|api[_-]?key|apikey|credential|private[_-]?key)"
RE_PRIVKEY = re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----.*?(?:-----END [A-Z ]*PRIVATE KEY-----|$)", re.S)
RE_TOKENS = re.compile(
    r"\b(?:gh[pousr]_[A-Za-z0-9_]{16,}|github_pat_[A-Za-z0-9_]{16,}|sk-[A-Za-z0-9_-]{16,}|(?:AKIA|ASIA|AGPA|AIDA|AROA|ANPA)[0-9A-Z]{16}"
    r"|xox[baprs]-[A-Za-z0-9-]{10,}|eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+)\b"
    r"|\bBearer\s+[A-Za-z0-9._~+/=-]{8,}")
RE_AUTH = re.compile(r"(?i)\b((?:proxy-)?authorization)(\s*[:=]\s*)[\"']?(?:basic|bearer|digest|token|negotiate|ntlm|aws4-hmac-sha256|apikey)\s+[^\s\"',;]+")
RE_HDR = re.compile(r"(?im)^([ \t]*(?:set-cookie|cookie|www-authenticate|x-[\w-]*(?:auth|token|key|secret)[\w-]*)[ \t]*:(?![ \t]*<redacted>[ \t]*$)[ \t]*)(.+)$")
RE_KV = re.compile(r"(?i)([\"']?)\b((?:[a-z0-9_.-]*" + KEYW + r"[a-z0-9_.-]*|authorization))\1(\s*[:=]\s*)(\"[^\"]*\"|'[^']*'|[^\s,;}\]]+)")
RE_FLAG = re.compile(r"(?i)(--?[a-z0-9_-]*" + KEYW + r"[a-z0-9_-]*)([ \t]+|=)(\"[^\"]*\"|'[^']*'|[^\s,;]+)")
# Short password words (DEMO_PW=, pass:, dbPass=, passphrase:). Apart from KEYW because "pass" is also a test result: a value of at
# most three digits stays (PASS=26, pass: 4), and so does what follows PASS in capitals alone (PASS: nothing owed), unless it looks
# like a password itself: letters and digits, six or more (PASS=Zomer12x). A phrase runs to the end of its line.
SHORTW = r"(?:pw|pass|passcode|pass[ _-]?phrase|passwort|wachtwoord)"
RE_KVS = re.compile(r"(?i)([\"']?)(?<![a-z0-9])((?:[a-z0-9_.-]*)" + SHORTW + r"(?:\d+|[_.-][a-z0-9_.-]*)?)\1([ \t]*[:=][ \t]*)(?!\d{1,3}(?![^\s,;)]))"
                    r"(\"[^\"\n]*\"|'[^'\n]*'|[^\s,;}\]]+)")
RE_PHRASE = re.compile(r"(?i)\b([a-z0-9_.-]*pass[ _-]?phrase)([ \t]*(?:[:=]|\bis\b)[ \t]*)([^\n]+)")
RE_FLAGS = re.compile(r"(?i)(?<![\w-])(--?(?:[a-z0-9_-]*[_-])?" + SHORTW + r")([ \t]+|=)(\"[^\"\n]*\"|'[^'\n]*'|[^\s,;]+)")
RE_USERPW = re.compile(r"(?<!\S)(-u(?!ser:)|--user)([ \t]+|=|)([^\s:]+:\S+)")   # curl -u name:password, -uname:password; not -user:x
RE_MYSQL = re.compile(r"(?i)\b((?:mysql|mariadb)[\w-]*[ \t](?:[^\n|;]*?[ \t])?-p)(?!\d{1,5}:\d{1,5}(?!\S))([^\s]+)")   # mysql -pSecret; not docker's -p3306:3306
# "the password is Zomer12", "wachtwoord was x", "password Zomer12": prose. A word of PW_PROSE is not a password.
RE_PWIS = re.compile(r"(?i)\b((?:password|passwd|pwd|wachtwoord|passcode|pass|pw)[ \t]+(?:(?:(?:is|was|has been)[ \t]+)?(?:changed|set|reset)[ \t]+to[ \t]+|(?:is|was|=|:)[ \t]+(?:(?:still|now|just|always|simply)[ \t]+)?|(?=[^\s]*\d)(?=\S{6})))"
                     r"(\"[^\"\n]*\"|'[^'\n]*'|`[^`\n]*`|[^\s,;)]+)")
PW_PROSE = set("not set empty missing wrong required invalid refused rejected accepted shown stored visible hidden in on too never a an the "
               "printed correct incorrect valid unset ignored lost kept removed redacted there gone short long weak expired blank "
               "changed read sent asked written used needed known unknown".split())
RE_HOSTKV = re.compile(r"(?i)(?<![\w.-])((?:[\w.-]*(?:host|hostname|server|endpoint)|data source)[ \t]*=[ \t]*|host(?:name)?:[ \t]*)(\"[^\"\n]*\"|'[^'\n]*'|[^\s,;)\"']+)")
RE_PHONE = re.compile(r"(?<![\w.+-])(?:\+\d{1,3}[ .-]?(?:\(0?\d*\)[ .-]?)?\d(?:[ .-]?\d){6,12}|0[1-9]\d{0,2}[ -]\d(?:[ -]?\d){5,8}|0[1-9]\d{8}"
                      r"|00[1-9](?:[ .-]?\d){8,13}|\(0\d{1,4}\)[ ]?\d(?:[ -]?\d){5,7}|\(\d{3}\)[ ]?\d{3}-\d{4}|\d{3}-\d{3}-\d{4})(?![\w-])")
# 0031612345678 is a phone number and an ID can look the same: a number without separators stays only right after one of these words.
RE_IDWORD = re.compile(r"(?i)(?<![a-z])(?:id|ean|gtin|barcode|sku)[\"']?[ \t]*[:=#]?[ \t]*[\"']?$")
RE_EMAIL = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+")
RE_URL = re.compile(r"\b[a-z][a-z0-9+.-]*://[^\s)>\]\"',;]*[^\s)>\]\"',;.]")
# any dotted name whose last label is lowercase letters and not a file extension (all TLDs, no fixed list)
RE_BARE = re.compile(r"(?<![\w.@/\\-])(?:[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?\.)+(?P<tld>[a-z]{2,24}|[A-Z]{2,24})\b(?::\d+)?"
                     r"(?:/[^\s)>\]\"',;]*[^\s)>\]\"',;.])?")
# Dotted names that are code, not hosts (#646). Only these shapes, each kept only when no deny
# pattern matches it (deny and name matching still run over the kept text afterwards):
#   os.path.join( / path.join(   2-3 identifier labels directly followed by "(" whose FIRST label is a
#                                known runtime object or module (CALL_ROOTS); acme.sap( or
#                                erp.acme.dmz( stay hosts, since an unlisted first label may be a client;
#                                a middle label outside CALL_SUBMODULES becomes <name>
#   org.<org>.common.service.lib a reversed-domain package of 3+ lowercase identifier labels: the
#                                organisation label (2nd) is replaced unless it is a public one
#                                (PKG_PUBLIC_ORGS), the rest of the shape kept
#   java.util.concurrent         a JDK/platform root with a known stdlib 2nd label: kept whole
#                                (java.acme.orders becomes java.<org>.orders)
RE_CALL = re.compile(r"^[A-Za-z_$][\w$]*(?:\.[A-Za-z_$][\w$]*){1,2}$")
RE_PKG = re.compile(r"^[a-z_][a-z0-9_]*(?:\.[a-z_][a-z0-9_]*){2,}$")
PKG_ORG_ROOTS = set("com org net io nl de be fr uk ch at dk se no fi es it eu edu gov".split())
PKG_PLATFORM_ROOTS = set("java javax jakarta android androidx kotlin kotlinx scala jdk sun".split())
CALL_ROOTS = set("""os fs path json JSON Math Object Array String Number Boolean Promise Date RegExp Buffer console
process require module exports child_process util crypto window document sys re shutil subprocess pathlib glob
System Arrays Collections List Map Set Optional Objects Files Paths Path Integer Long Thread
this self super""".split())
# a 3-label call keeps its middle label only when it is one of these (os.path.join, fs.promises.readFile,
# System.out.println); path.acme.dmz( becomes path.<name>.dmz(
CALL_SUBMODULES = set("path posix win32 promises out err in prototype props state constructor".split())
# java.util.concurrent stays whole; java.acme.orders becomes java.<org>.orders
PKG_STD_SUBPKGS = set("""util io nio net lang time text sql math security beans awt rmi xml swing crypto annotation
servlet inject ws persistence validation transaction json collections coroutines serialization jvm reflect concurrent
app os view widget content internal misc""".split())
PKG_PUBLIC_ORGS = set("springframework apache junit slf4j mendix google fasterxml hibernate eclipse jetbrains".split())
CALL_TLD_NOT = set("com org net io dev app co uk de nl be fr eu ch at us info biz cloud local lan corp internal intra "
                   "int edu gov mil".split())
_SEG = r"[^\\/\s\"',;)]+(?: [\w.-]+){0,2}"
# Absolute folders where people keep work. /usr, /etc and /bin stay: they name no project. A route such as /p/orders stays too.
# In quotes a path runs to the closing quote, so that a folder name with a space goes whole.
_ROOTS = (r"(?:(?i:/(?:users|home)/)|(?<![\w.~>/-])/(?i:root|opt|srv|tmp|var|private|mnt|media|data|workspaces?|work|projects?|repos?|clients?|"
          r"customers?|builds?|code|git|storage|export|volumes|[c-h])/|(?<![A-Za-z0-9])[A-Za-z]:[\\/]+(?=[^\s\"',;)])|(?<![\\\w])\\{2,8}(?=[\w.-]+\\)|(?<![\w.])~/)")
RE_PATH = re.compile(r"(?<=[\"'`])" + _ROOTS + r"[^\"'`\n]*|" + _ROOTS + r"(?:" + _SEG + r"[\\/]+)*[^\s\"',;)]*")
RE_IP4 = re.compile(r"(?<![\w.])(?<!v)(?:(?:25[0-5]|2[0-4]\d|1?\d?\d)\.){3}(?:25[0-5]|2[0-4]\d|1?\d?\d)(?![\w.])")
RE_IP6 = re.compile(r"(?<![\w:])(?:(?:[0-9A-Fa-f]{1,4}:){7}[0-9A-Fa-f]{1,4}|[0-9A-Fa-f:]*::[0-9A-Fa-f:]*)(?:%\w+)?(?![\w:])")
RE_OPAQUE = re.compile(r"(?<![A-Za-z0-9+/=_-])[A-Za-z0-9+/=_-]{32,}(?![A-Za-z0-9+/=_-])")
RE_HEXTOK = re.compile(r"(?<![A-Za-z0-9])[0-9a-fA-F]{32,}(?![A-Za-z0-9])")
HOST_WORD = r"(?:host|server|endpoint|address|domain|url|uri)"
# Ordinary English words that spell a host word without naming a server: secu-URI-ty (#916, #937).
HOST_WORD_WORDS = ("insecurity", "securities", "security", "insecure", "curiosity", "curious", "during",
                   "obscurity", "maturity", "impurity", "purity", "furious", "luxurious", "injurious")


# Words that start prose and are never a server name: the only values the exemption below lets through.
PROSE_STARTERS = set("the a an each every this that these those all any some no our your its their".split())


def not_host_key(k, v):
    """The one exemption from master's config-key match: every host word in the key sits inside one of
    HOST_WORD_WORDS AND the value is one of PROSE_STARTERS. "security": "The admin role ..." made 'The'
    a host everywhere (#916). Any other key or value is matched exactly as before, so 'security: secgw01',
    'security: ldapprod' and 'security.ldap.url: ...' are still hosts."""
    masked = k.lower()
    for w in HOST_WORD_WORDS:
        masked = masked.replace(w, "#" * len(w))
    return re.search(HOST_WORD, masked) is None and v.lower() in PROSE_STARTERS


def path_shaped(s):
    """A slash path made only of lowercase segments (tests/wave2/some-name) is words, not an
    opaque secret (#932). Random base64 is mixed-case and may carry + or =, so it stays refused; a segment of
    32+ characters, or an unbroken letter/digit run of 9+ that holds a digit (abc123def456ghi7/jkl890...,
    0123456789abcdef/...), is never exempt: words like wave2 or x2 are short."""
    segs = s.split("/")
    return (len(segs) > 1 and "+" not in s and "=" not in s and
            all(len(x) < 32 and re.fullmatch(r"[a-z0-9._-]*", x) and
                not any(re.search(r"\d", r) for r in re.findall(r"[a-z0-9]{9,}", x))
                for x in segs))
RE_VERCTX = re.compile(r"(?i)\b(?:mendix|studio\s*pro|mxbuild|mxcli|toolkit|runtime|version|v)\W{0,3}$")
RE_COMMITCTX = re.compile(r"(?i)\b(?:commit|sha)\W{0,3}$")
RE_VER = re.compile(r"\bv?\d+(?:\.\d+){1,3}(?:[-+][A-Za-z0-9.]+)?")


def sh(cmd, **kw):
    try:
        return subprocess.run(cmd, capture_output=True, text=True, **kw)
    except OSError as e:
        return subprocess.CompletedProcess(cmd, 127, "", str(e))


def norm(t):
    """NFKC, drop format/zero-width characters, fold common Cyrillic/Greek lookalikes."""
    t = unicodedata.normalize("NFKC", t or "")
    t = "".join(c for c in t if unicodedata.category(c) != "Cf")
    return t.translate(_CONF)


def join_lb(t):
    return re.sub(r"-?[ \t]*\r?\n[ \t]*", "", t)


_ALLOWED = re.compile(r"(?i)^((?:https?://)?github\.com/(?:" + "|".join(re.escape(r) for r in ALLOWED_REPOS) +
                      r"))((?:/(?:issues|pull)/\d+)?)(?![\w.-])(.*)$", re.S)


def split_allowed(s):
    """(kept, rest) for a URL under one of the two target repos, else None. Kept is the repo prefix
    plus /issues/N or /pull/N; rest (any other path, query, fragment) is never kept."""
    m = _ALLOWED.match(s)
    return (m.group(1) + m.group(2), m.group(3)) if m else None


def url_ok(s):
    """Exactly the repo prefix, optionally /issues/N or /pull/N; nothing after it."""
    a = split_allowed(s)
    return bool(a) and a[1] == ""


SCHEMES = ("http", "https", "jdbc", "postgres", "postgresql", "mysql", "mongodb", "redis", "amqp", "ftp", "file", "ssh", "git")


def url_clean(s):
    """What a URL becomes: the allowed prefix, a non-web scheme with its host redacted, or <url>."""
    a = split_allowed(s)
    if a:
        return a[0]
    m = re.match(r"(?i)^([a-z][a-z0-9+.-]*)://", s)
    if m and m.group(1).lower() not in ("http", "https", "ftp") and m.group(1).lower() in SCHEMES:
        return m.group(1) + "://<host>"
    return "<url>"


def url_safe(s):
    m = re.match(r"(?i)^([a-z][a-z0-9+.-]*)://<host>?$", s)
    return url_ok(s) or bool(m and m.group(1).lower() in SCHEMES)


def mask_ok(t):
    """Replace allowed repo URLs with a marker so name checks do not see them."""
    t = RE_URL.sub(lambda m: "\x01" if url_safe(m.group(0)) else m.group(0), t)
    return RE_BARE.sub(lambda m: "\x01" if url_ok(m.group(0)) else m.group(0), t)


def is_weak(n):
    ln = n.lower()
    return len(n) < 5 or ln in COMMON_NAMES or ln in KW_NAMES


def name_pat(name, sub=None):
    """Case-insensitive pattern for a name, line-break tolerant. Distinctive names (5+ chars, not an
    English, MDL or Mendix word) match anywhere, also inside identifiers. Weak names match only as a
    whole word or identifier segment (ACT_Order_Save, OrderOverview, myOrder; not ordering). Keyword
    names (Create, Check) match only in their exact spelling."""
    n = norm(name)
    core = LB.join(re.escape(c) for c in n)
    if sub is None:
        sub = not is_weak(n)
    if sub:
        return "(?i:" + core + ")"
    if n.lower() in KW_NAMES:
        return r"(?<![A-Za-z0-9])" + core + r"(?![a-z0-9])"
    cap = LB.join(re.escape(c) for c in n[:1].upper() + n[1:])
    return r"(?:(?<![A-Za-z0-9])(?i:" + core + r")|(?<=[a-z0-9])" + cap + r")(?![a-z0-9])"


def attr_pat(name):
    """Attribute names (#759). They come from the model, and many are plain English (Round, Used), so
    the rule is tighter than name_pat's. A distinctive one still matches in any case and with anything
    after it (Kundennummer2, kundennummerold, KundennummerCheck), but only where an identifier segment
    starts: the attribute Round no longer turns "Workaround" into "WorkaAttr1", and ACT_Round_Save,
    $w/Round and myRound are still caught (so is a whole word "round": case-insensitive, as before). A weak one (short or a common word: Used) matches as a whole
    word or segment in its model spelling only, so "used" in prose survives and $w/Used does not.
    Known limits, accepted for readable reports (were redacted before #759): a distinctive attribute
    inside a lowercase compound (`prekundennummer`) and a weak one in all caps (`USED`) are left in
    clear. Module and entity names still go through name_pat; hosts, emails and paths are unaffected."""
    n = norm(name)
    core = LB.join(re.escape(c) for c in n)
    seg = r"(?<=[a-z0-9])" + LB.join(re.escape(c) for c in n[:1].upper() + n[1:])
    if not is_weak(n):
        return r"(?:(?<![A-Za-z0-9])(?i:" + core + r")|" + seg + r")"
    return r"(?:(?<![A-Za-z0-9])" + core + r"|" + seg + r")(?![a-z0-9])"


# A deny pattern that matches this is not a name: it matches ordinary text (#759). `\b.\b`, written by
# `init-project.sh .` before the fix, turned every space and hyphen into <redacted>.
DENY_PROBES = ("", " ", "a-b c")


def _toolkit_names():
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.normpath(os.path.join(here, "..", ".."))
    names = set()
    for d in ("bin", "bin/lib", "project-bin", "skills", "agents"):
        try:
            for f in os.listdir(os.path.join(root, d)):
                if os.path.isfile(os.path.join(root, d, f)):
                    names.add(f)
                    stem = f.rsplit(".", 1)[0]
                    if "-" in stem and len(stem) >= 6:
                        names.add(stem)
        except OSError:
            pass
    # the toolkit's and a scaffolded project's own top-level files: public names, never a client's
    # (a fixed list, not a directory listing: an untracked scratch file in the clone root is not public)
    names.update("CLAUDE.md CLAUDE.local.md AGENTS.md README.md CONTRIBUTING.md CHANGELOG.md CONVERSION-RUNBOOK.md "  # two of them upstream's (cut in this fork)
                 "ROUTING.md PROJECT.md intake.md toolkit-guide.html".split())  # (cut in this fork)
    return names


_TK = _toolkit_names()
RE_TKFILE = re.compile(r"(?<![\w.-])(?:" + "|".join(re.escape(x) for x in sorted(_TK, key=lambda x: -len(x))) + r")(?![\w-])") if _TK else None
RE_MXCLI = re.compile(r"(?i)\b(?:mxcli|mendix)(?:\.exe)?(?:[ \t]+--?[\w-]+)*[ \t]+[a-z][a-z-]*(?:[ \t]+[a-z][a-z-]*)?")


def protect(t, hold):
    """Keep toolkit file names (anything in bin/, project-bin/, skills/) and CLI verbs out of name matching."""
    if RE_TKFILE:
        t = RE_TKFILE.sub(lambda m: hold(m.group(0)), t)

    def verbs(m):
        return re.sub(r"(?<=[ \t])[a-z][a-z-]*", lambda w: hold(w.group(0)) if w.group(0) in KW_NAMES else w.group(0),
                      m.group(0))
    return RE_MXCLI.sub(verbs, t)


def ip4_hits(t):
    out = []
    for m in RE_IP4.finditer(t):
        if not RE_VERCTX.search(t[max(0, m.start() - 24):m.start()]):
            out.append(m)
    return out


def ip6_ok(s):
    try:
        ipaddress.IPv6Address(s.split("%")[0])
        return bool(re.search(r"[0-9A-Fa-f]", s))
    except ValueError:
        return False


def code_form(m, deny):
    """What a RE_BARE match that is code becomes (see RE_CALL / RE_PKG), or None when it is a host."""
    s, txt = m.group(0), m.string
    if any(rx.search(s) for rx in deny):
        return None
    labels = s.split(".")
    # the call may end in a camelCase method RE_BARE stops before: fs.promises + .readFile(
    tail = re.match(r"(\.[A-Za-z_$][\w$]*)?\(", txt[m.end():m.end() + 80])
    chain = labels + ([tail.group(1)[1:]] if tail and tail.group(1) else [])
    if RE_CALL.match(s) and tail and len(chain) <= 3 and labels[0] in CALL_ROOTS:
        if len(chain) == 3 and chain[1] not in CALL_SUBMODULES:
            return ".".join([labels[0], "<name>"] + labels[2:])
        return s
    if RE_PKG.match(s):
        if labels[0] in PKG_PLATFORM_ROOTS:
            return s if labels[1] in PKG_STD_SUBPKGS else ".".join([labels[0], "<org>"] + labels[2:])
        if labels[0] in PKG_ORG_ROOTS:
            return ".".join([labels[0], labels[1] if labels[1] in PKG_PUBLIC_ORGS else "<org>"] + labels[2:])
    return None


def hex_ok(t, m):
    s = m.group(0)
    return len(s) in (40, 64) and bool(RE_COMMITCTX.search(t[max(0, m.start() - 12):m.start()]))


# After PASS in capitals (a test result) these are no password: a commit, a file name (with a line number), an ID such as UC-0012.
RE_PASSREF = re.compile(r"(?:[0-9a-f]{7,40}|[\w./-]+\.(?:" + "|".join(sorted(FILE_EXT)) + r")(?::\d+)*|[A-Z]{1,4}-\d{1,6})")


def is_phone(m):
    return not (m.group(0).isdigit() and len(m.group(0)) == 13 and RE_IDWORD.search(m.string[max(0, m.start() - 16):m.start()]))


def looks_pw(v, ref_ok=True):
    """ref_ok: `PASS 3f2a91c` and `PASS: x.scm`. Not after PASS=, which is how a password is set in a shell."""
    v = v.strip("\"'`().")
    if ref_ok and RE_PASSREF.fullmatch(v):
        return False
    return len(v) >= 6 and bool(re.search(r"\d", v)) and bool(re.search(r"[A-Za-z]", v))


def secrets_out(t):
    """The short password forms. Run again over its own output it changes nothing: scan() relies on that."""
    def isval(m):
        v = m.group(2).strip("\"'`").rstrip(".:!?")
        if re.match(r"PASS\s", m.group(1)) and not looks_pw(v, "=" not in m.group(1)):
            return m.group(0)
        return m.group(0) if v.lower() in PW_PROSE or v.startswith("<redacted>") else m.group(1) + "<redacted>"
    t = RE_PHRASE.sub(lambda m: m.group(1) + m.group(2) + "<redacted>", t)
    t = RE_KVS.sub(lambda m: m.group(0) if m.group(2) == "PASS" and not looks_pw(m.group(4), "=" not in m.group(3)) else
                   m.group(1) + m.group(2) + m.group(1) + m.group(3) + "<redacted>", t)
    t = RE_FLAGS.sub(lambda m: m.group(1) + m.group(2) + "<redacted>", t)
    t = RE_MYSQL.sub(lambda m: m.group(1) + "<redacted>", t)
    t = RE_USERPW.sub(lambda m: m.group(1) + m.group(2) + "<redacted>", t)
    return RE_PWIS.sub(isval, t)


def host_kv_out(t):
    """host=dbsrv01 is a server name although it has no dot. A value that is already a placeholder or no name stays."""
    def one(m):
        v = m.group(2).strip("\"'")
        if v[:1] in ("\x00", "\x01") or re.match(r"(?i)^(?:<(?:host|url|ip|path|redacted|email|token|user)>|localhost|127\.0\.0\.1|\[?::1\]?|0\.0\.0\.0|true|false|null|none)(?![\w.])", v) \
                or v.lower() in PROSE_STARTERS:
            return m.group(0)
        return m.group(1) + "<host>"
    return RE_HOSTKV.sub(one, t)


class Redactor:
    def __init__(self, project, extra_names):
        self.project = project
        self.warnings = []
        self.bad_deny = []
        self.own_deny = 0
        self.deny = self._load_deny()
        self.users = self._users()
        self.hosts = self._hosts() | self._config_hosts()
        self.hosts = {h for h in self.hosts if not self._generic(h)}
        self.mods, self.ents, self.attrs, self.docs, self.app = {}, {}, {}, {}, None
        self._names(extra_names)
        self.names_found = len(self.mods) + len(self.ents) + len(self.docs) + len(self.attrs)
        if not self.names_found:
            self.warnings.append("no module, entity or document name was found in scripts/*.scm, mdlsource/ or PROJECT.md, so none is "
                                 "taken out: read each text for them, or name them with --name")
        self.own_paths = self._own_paths()
        self._compile()

    # --- identity sources -------------------------------------------------------------
    def _load_deny(self):
        """$LEAKGUARD_DENY is a regex value like check-no-client-data.sh reads it ('Foo|Bar'); a value
        that names an existing file is read as a file of one pattern per line. The project's
        .leakguard-deny is read as well, and so is the toolkit clone's own .leakguard-deny
        ($MXTK_LEAKGUARD_DENYFILE overrides it, as in init-project.sh), where init-project.sh registers
        every scaffolded project's name (#645). That list redacts but does not count as this project's
        deny list (own_deny): it holds other projects' names, not this client's. An invalid pattern is
        recorded in bad_deny."""
        pats = []

        def add(pat, src):
            try:
                rx = re.compile(pat, re.I)
            except re.error:
                rx = None
            if rx is not None:
                if not any(rx.search(p) for p in DENY_PROBES):
                    pats.append(rx)
                elif not re.search(r"[^\W_]{3,}", pat):
                    # holds no name at all (`\b.\b`, `\b\b`): dropping it loses nothing. Unicode-aware, so
                    # `Öko|` counts as a name (review of #815)
                    self.warnings.append("deny pattern `%s` matches ordinary text (empty, a space, a hyphen or a "
                                         "one-letter word), so it is ignored. Remove that line from %s"
                                         % (pat[:60], src))
                else:
                    # holds a name but also matches everything (`Acme|Initrode|`, `(Acme)?`): fail closed,
                    # since dropping it would post those names in clear (review of #815)
                    self.bad_deny.append("%s: %r matches ordinary text" % (src, pat[:60]))
                return
            # invalid as a whole: nothing is kept, --draft/--links/--json are refused until it is fixed
            self.bad_deny.append("%s: %r" % (src, pat[:60]))

        env = os.environ.get("LEAKGUARD_DENY", "")
        files = [os.path.join(self.project, ".leakguard-deny")]
        if env and os.path.isfile(env):
            files.insert(0, env)
        elif env:
            add(env, "$LEAKGUARD_DENY")
        own = files[-1]
        if os.path.isfile(own) and sh(["git", "-C", self.project, "rev-parse", "--git-dir"]).returncode == 0 \
                and sh(["git", "-C", self.project, "check-ignore", "-q", ".leakguard-deny"]).returncode != 0:
            # tracked files are never "ignored" for check-ignore, so a committed list is named too
            self.warnings.append(".leakguard-deny lists the names that must not get out, and git may take it: add the line "
                                 "`.leakguard-deny` to .gitignore (already committed: `git rm --cached .leakguard-deny`)")
        tk = os.environ.get("MXTK_LEAKGUARD_DENYFILE") or os.path.join(TOOLKIT_ROOT, ".leakguard-deny")
        for f in files + [None, tk]:
            if f is None:
                self.own_deny = len(pats)
                continue
            if not os.path.isfile(f):
                continue
            for ln in open(f, errors="replace"):
                ln = ln.strip()
                if ln and not ln.startswith("#"):
                    add(norm(ln), f if f != tk else
                        "%s (the toolkit clone's denylist: bin/init-project.sh appends each new project's name to "
                        "it; fix or remove that line there)" % f)
        return pats

    def _own_paths(self):
        """This project's folder and the home folder, as they are written, wherever they lie."""
        own = set()
        for d in (self.project, os.path.expanduser("~")):
            for x in (d, os.path.realpath(d)):
                x = x.rstrip("/\\")
                if len(x) >= 4:
                    own.update((x, x.replace("\\", "/")))
        alts = "|".join(re.escape(x) for x in sorted(own, key=lambda x: -len(x)))
        return re.compile(r"(?:" + alts + r")(?![\w-])[^\s\"'`,;)]*", re.I if os.name == "nt" else 0) if own else None

    def _generic(self, w):
        lw = w.lower()
        return len(w) < 3 or lw in STOP_NAMES or lw in ("localhost", "true", "false", "none", "null", "example") \
            or lw in TOKEN_WORDS.split()

    def _users(self):
        out = set()
        for v in (os.environ.get("USER"), os.environ.get("LOGNAME"), sh(["id", "-un"]).stdout.strip(),
                  os.path.basename(os.path.expanduser("~"))):
            if v:
                out.add(v)
        gn = sh(["git", "config", "user.name"]).stdout.strip()
        out.update(w for w in re.split(r"[\s._-]+", gn) if w)
        for u in list(out):
            out.update(w for w in re.split(r"[._-]+", u) if w)   # first.last: the whole and each part
        return {u for u in out if len(u) >= 3 and u.lower() not in STOP_NAMES}

    def _hosts(self):
        out = set()
        for c in (["hostname"], ["hostname", "-s"]):
            v = sh(c).stdout.strip()
            if v:
                out.add(v)
                out.add(v.split(".")[0])
        return {h for h in out if len(h) >= 3 and h.lower() not in STOP_NAMES}

    def _config_hosts(self):
        """Server names from the project's config files (host/server/url/endpoint values, ://host)."""
        out, seen = set(), 0
        p = self.project
        dirs = [p] + [os.path.join(p, d) for d in ("config", "configs", "deployment", "settings", "docker", "env", "conf")]
        kv = re.compile(r"(?i)\b([\w.-]*(?:host|server|endpoint|address|domain|url|uri)[\w.-]*)[\"']?\s*[:=]\s*[\"']?([^\s\"',;#}]+)")
        for d in dirs:
            if not os.path.isdir(d):
                continue
            for f in sorted(os.listdir(d)):
                fp = os.path.join(d, f)
                if (not os.path.isfile(fp) or f in CONF_SKIP or seen > 60 or
                        not re.search(r"(?i)(\.(ya?ml|properties|conf|cfg|ini|env|json|toml|xml)$|^dockerfile|docker-compose|^\.env)", f)):
                    continue
                seen += 1
                try:
                    txt = norm(open(fp, errors="replace").read(200000))
                except OSError:
                    continue
                vals = [v for k, v in kv.findall(txt) if not not_host_key(k, v)] + re.findall(r"://(?:[^/\s@\"']*@)?([^/\s:\"'?#]+)", txt)
                for v in vals:
                    v = re.sub(r"^(?:[a-z][a-z0-9+.-]*:)+//", "", v, flags=re.I)
                    v = re.sub(r"^[^/@]*@", "", v).split("/")[0].split(":")[0].strip("[]")
                    if re.match(r"(?i)^(?:jdbc|postgres(?:ql)?|mysql|mariadb|sqlserver|oracle|mongodb|redis|amqp|https?|ftp|ldaps?)$", v):
                        continue
                    if (re.match(r"^[A-Za-z0-9][A-Za-z0-9._-]{2,}$", v) and not re.match(r"^[\d.]+$", v)):
                        out.add(v)
                        if "." in v and len(v.split(".")[0]) >= 4:
                            out.add(v.split(".")[0])
        return out

    def _names(self, extra):
        p = self.project
        mods, ents, attrs, docs = set(), set(), set(), set()
        apps = os.path.join(p, "apps")
        for d in [p, os.path.join(p, "app")] + ([os.path.join(apps, x) for x in sorted(os.listdir(apps))] if os.path.isdir(apps) else []):
            for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
                if f.lower().endswith(".mpr"):
                    if self.app:
                        mods.add(f[:-4])
                    else:
                        self.app = f[:-4]
        pm = os.path.join(p, "PROJECT.md")
        if os.path.isfile(pm):
            for ln in open(pm, errors="replace"):
                m = re.match(r"(?i)^[\s*|>-]*(?:app|project)(?:\s+name)?\s*\**\s*[:|]\s*\**\s*([^|\n]+)", ln)
                if m and not self.app:
                    self.app = m.group(1).strip(" *`")
                m = re.match(r"(?i)^[\s*|>-]*modules?\s*\**\s*[:|]\s*\**\s*([^|\n]+)", ln)
                if m:
                    mods.update(x.strip(" *`") for x in re.split(r"[,;]", m.group(1)) if x.strip(" *`"))
        md = os.path.join(p, "mdlsource")
        for root, _d, files in os.walk(md):
            for f in files:
                if not f.lower().endswith((".mdl", ".md", ".txt", ".sql")):
                    continue
                try:
                    txt = open(os.path.join(root, f), errors="replace").read(400000)
                except OSError:
                    continue
                mods.update(re.findall(r"(?i)\bCREATE\s+MODULE\s+(\w+)", txt))
                for m, e in re.findall(r"(?i)\bCREATE\s+(?:OR\s+\w+\s+)?(?:(?:NON-)?PERSISTENT\s+|VIEW\s+|EXTERNAL\s+)?ENTITY\s+(\w+)\.(\w+)", txt):
                    mods.add(m)
                    ents.add(e)
                for body in re.findall(r"(?is)\bENTITY\s+\w+\.\w+\s*\((.*?)\)\s*(?:;|/|$)", txt):
                    attrs.update(re.findall(r"(?m)(?:^|[(,])\s*(\w+)\s*:\s*[A-Za-z]", body))
                attrs.update(re.findall(r"(?i)\bADD\s+ATTRIBUTE\s+(\w+)", txt))
                for m, n in re.findall(r"(?i)\bCREATE\s+(?:OR\s+(?:MODIFY|REPLACE)\s+)?(?!MODULE\b)(?:[A-Za-z-]+\s+){0,3}?(\w+)\.(\w+)", txt):
                    mods.add(m)
                    docs.add(n)
        # Mendix CLI row scripts: every Module.Name(.Member) they mention, and the attribute lists `((Name String) ...)`
        for root, _d, files in os.walk(os.path.join(p, "scripts")):
            for f in files:
                if not f.lower().endswith(".scm"):
                    continue
                try:
                    txt = open(os.path.join(root, f), errors="replace").read(400000)
                except OSError:
                    continue
                mods.update(re.findall(r"\((?:create|add)-module!\s+'?\"?(\w+)", txt))
                for m, n, a in re.findall(r"(?<![\w.])([A-Z]\w*)\.([A-Z]\w*)(?:\.([A-Z]\w*))?", txt):
                    if m.lower() in STOP_NAMES:
                        continue
                    mods.add(m)
                    docs.add(n)
                    attrs.add(a) if a else None
                attrs.update(re.findall(r"\((\w+) (?:String|Integer|Long|Decimal|Boolean|DateTime|AutoNumber|HashString|Binary|\(enum)\b", txt))
        for x in extra:
            (mods if "." not in x else ents).add(x.split(".")[-1] if "." in x else x)
        ok = lambda s: not self._generic(s)
        mods, ents, docs = {m for m in mods if ok(m)}, {e for e in ents if ok(e)}, {d for d in docs if ok(d)}
        attrs = {a for a in attrs if len(a) >= 4 and a.lower() not in GENERIC_ATTRS and ok(a)}
        docs -= ents | mods
        for i, m in enumerate(sorted(mods), 1):
            self.mods[m] = "Module%d" % i
        for i, e in enumerate(sorted(ents)):
            self.ents[e] = "Entity" + (chr(65 + i) if i < 26 else chr(65 + i // 26 - 1) + chr(65 + i % 26))
        for i, a in enumerate(sorted(attrs), 1):
            self.attrs[a] = "Attr%d" % i
        for i, d in enumerate(sorted(docs), 1):
            self.docs[d] = "Doc%d" % i
        if self.app and (len(self.app) < 3 or self.app.lower() in STOP_NAMES):
            self.app = None

    def _compile(self):
        """One matcher list shared by redact() and scan(): (token, regex, kind)."""
        self.matchers = []
        if self.app:
            self.matchers.append((self.app, "App1", name_pat(self.app)))
        for table in (self.mods, self.ents, self.docs):
            for n, tok in table.items():
                self.matchers.append((n, tok, name_pat(n)))
        for n, tok in self.attrs.items():
            self.matchers.append((n, tok, attr_pat(n)))
        for u in self.users:
            self.matchers.append((u, "<user>", name_pat(u)))
        for h in self.hosts:
            self.matchers.append((h, "<host>", name_pat(h)))
        self.matchers.sort(key=lambda x: -len(x[0]))
        self.mrx = [(re.compile(rx), tok) for _n, tok, rx in self.matchers]

    # --- redaction ----------------------------------------------------------------------
    def redact(self, text):
        keep = []

        def hold(s):
            keep.append(s)
            return "\x00%d\x00" % (len(keep) - 1)

        t = norm(text)
        t = RE_PRIVKEY.sub("<key>", t)
        t = RE_TOKENS.sub("<token>", t)
        t = RE_AUTH.sub(lambda m: m.group(1) + m.group(2) + "<redacted>", t)
        t = RE_HDR.sub(lambda m: m.group(1) + "<redacted>", t)
        t = RE_KV.sub(lambda m: m.group(1) + m.group(2) + m.group(1) + m.group(3) + "<redacted>", t)
        t = RE_FLAG.sub(lambda m: m.group(1) + m.group(2) + "<redacted>", t)
        t = secrets_out(t)
        t = RE_HEXTOK.sub(lambda m: hold(m.group(0)) if hex_ok(t, m) else "<token>", t)
        t = RE_EMAIL.sub("<email>", t)
        t = RE_URL.sub(lambda m: hold(url_clean(m.group(0))) if url_clean(m.group(0)) != "<url>" else "<url>", t)
        if self.own_paths:
            t = self.own_paths.sub("<path>", t)
        t = RE_PATH.sub("<path>", t)
        t = host_kv_out(t)
        t = RE_PHONE.sub(lambda m: "<phone>" if is_phone(m) else m.group(0), t)
        def bare(m):
            if split_allowed(m.group(0)):
                return hold(split_allowed(m.group(0))[0])
            if m.group("tld").lower() in FILE_EXT:
                return m.group(0)
            c = code_form(m, self.deny)
            return "<host>" if c is None else c
        t = RE_BARE.sub(bare, t)
        t = RE_IP6.sub(lambda m: "<ip>" if ip6_ok(m.group(0)) else m.group(0), t)
        t = RE_IP4.sub(lambda m: m.group(0) if RE_VERCTX.search(t[max(0, m.start() - 24):m.start()]) else "<ip>", t)
        for rx in self.deny:
            t = rx.sub("<redacted>", t)
        t = protect(t, hold)
        for m, pm in sorted(self.mods.items(), key=lambda x: -len(x[0])):
            def qual(mm, pm=pm):
                low = mm.group(1).lower()
                for tbl in (self.ents, self.docs):
                    for k, v in tbl.items():
                        if k.lower() == low:
                            return pm + "." + v
                self.docs[mm.group(1)] = "Doc%d" % (len(self.docs) + 1)
                return pm + "." + self.docs[mm.group(1)]
            t = re.sub(r"(?<![A-Za-z0-9])" + name_pat(m) + r"\.(\w+)", qual, t)
        for rx, tok in self.mrx:
            t = rx.sub(tok, t)
        return re.sub(r"\x00(\d+)\x00", lambda m: keep[int(m.group(1))], t)

    def scan(self, text):
        """Return a list of reasons text still looks unsafe (empty = clean)."""
        t0 = norm(text)
        bad = []
        for m in RE_URL.finditer(t0):
            if not url_safe(m.group(0)):
                bad.append("URL " + m.group(0)[:40])
        tm = mask_ok(t0)
        t = tm
        for m in RE_AUTH.finditer(t):
            bad.append("authorization header")
        for m in RE_HDR.finditer(t):
            bad.append("secret header " + m.group(1).strip()[:20])
        for label, rx in (("path", RE_PATH), ("email", RE_EMAIL), ("token", RE_TOKENS), ("private key", RE_PRIVKEY)):
            if rx.search(t):
                bad.append(label)
        if ip4_hits(t):
            bad.append("IP address")
        if any(ip6_ok(m.group(0)) for m in RE_IP6.finditer(t)):
            bad.append("IPv6 address")
        for m in RE_BARE.finditer(t):
            if m.group("tld").lower() not in FILE_EXT and not url_ok(m.group(0)) and code_form(m, self.deny) is None:
                bad.append("hostname " + m.group(0)[:40])
        for m in RE_KV.finditer(t):
            if m.group(4).strip("\"'") != "<redacted>":
                bad.append("secret assignment " + m.group(2))
        if secrets_out(t) != t:
            bad.append("password in short form")
        if host_kv_out(t) != t:
            bad.append("host value")
        if any(is_phone(m) for m in RE_PHONE.finditer(t)):
            bad.append("phone number")
        if self.own_paths and self.own_paths.search(t):
            bad.append("path")
        for m in RE_FLAG.finditer(t):
            if m.group(3).strip("\"'") != "<redacted>":
                bad.append("secret flag " + m.group(1))
        for m in RE_OPAQUE.finditer(t):
            s = m.group(0)
            if path_shaped(s):
                continue
            if RE_HEXTOK.fullmatch(s):
                if not hex_ok(t, m):
                    bad.append("opaque string " + s[:12] + "...")
            elif re.search(r"\d", s) and re.search(r"[A-Za-z]", s):
                bad.append("opaque string " + s[:12] + "...")
        for t in (tm, join_lb(tm)):
            t = protect(t, lambda s: "\x01")
            for rx, tok in self.mrx:
                if rx.search(t):
                    bad.append("name survives")
            for rx in self.deny:
                if rx.search(t):
                    bad.append("deny-list match")
        return sorted(set(bad))


# --- bug rows -----------------------------------------------------------------------------
def load(path):
    rows, raw = [], []
    if not os.path.isfile(path):
        return rows, raw
    for n, ln in enumerate(open(path, errors="replace"), 1):
        raw.append(ln.rstrip("\n"))
        s = ln.strip()
        if not s:
            continue
        try:
            d = json.loads(s)
            if isinstance(d, dict):
                rows.append((n - 1, d))
        except ValueError:
            sys.stderr.write("file-bugs: %s line %d is not JSON, left untouched\n" % (path, n))
    return rows, raw


def text_of(v):
    if isinstance(v, list):
        return "\n".join("%d. %s" % (i, x) for i, x in enumerate(v, 1))
    return str(v or "")


RE_DESCRIBE = re.compile(r"\bv?\d+(?:\.\d+){1,3}-\d+-g[0-9a-f]{7,12}\b")
RE_SHA = re.compile(r"(?<![0-9A-Za-z])[0-9a-f]{7,40}(?![0-9A-Za-z])")


def toolkit_version(project):
    """The toolkit a bug was seen on, when the row has none (#646): PROJECT.md's `Toolkit commit:`
    line (the session-start ritual keeps it fresh), else git describe of this toolkit clone, marked
    (at filing). A sha is cut to 12 characters: a full 40-hex one reads as an opaque token to the scan."""
    pm = os.path.join(project, "PROJECT.md")
    if os.path.isfile(pm):
        for ln in open(pm, errors="replace"):
            m = re.match(r"(?i)^[\s*>-]*toolkit commit\s*\**\s*:\s*\**\s*`?([0-9a-f]{7,40})\b", ln)
            if m:
                return m.group(1)[:12]
    d = sh(["git", "-C", TOOLKIT_ROOT, "describe", "--tags", "--always"]).stdout.strip()
    return (d + " (at filing)") if d else ""


def versions_line(vers, project=None):
    """Only version-shaped strings, taken from the row and never run through redact(). A toolkit
    value may also be git-describe output or a commit sha; a row without one gets toolkit_version()."""
    vers = dict(vers) if isinstance(vers, dict) else ({"version": vers} if vers else {})
    out, has_tk = [], False
    for k, v in vers.items():
        v = str(v or "")
        m = RE_DESCRIBE.search(v) or RE_VER.search(v)
        if not m and str(k) == "toolkit":
            m = RE_SHA.search(v)
        k = re.sub(r"[^A-Za-z0-9 _-]", "", str(k))[:16]
        if m and k:
            val = m.group(0)[:12] if RE_SHA.fullmatch(m.group(0)) else m.group(0)
            out.append("%s %s" % (k, val))
            has_tk = has_tk or k == "toolkit"
    if not has_tk and project is not None:
        tv = toolkit_version(project)
        m = tv and (RE_DESCRIBE.match(tv) or RE_VER.match(tv) or RE_SHA.match(tv))
        if m:
            val = m.group(0)[:12] if RE_SHA.fullmatch(m.group(0)) else m.group(0)
            out.append("toolkit " + val + (" (at filing)" if tv.endswith("(at filing)") else ""))
    return ", ".join(out) or "not recorded"


def build(r, b):
    """Return (title, body, problems) for one bug, redacted and scanned."""
    parts = ["### Steps to reproduce\n" + (text_of(b.get("repro")) or "-"),
             "### Expected\n" + (text_of(b.get("expected")) or "-"), "### Actual\n" + (text_of(b.get("actual")) or "-")]
    if b.get("workaround"):
        parts.append("### Workaround\n" + text_of(b["workaround"]))
    title = re.sub(r"\s+", " ", r.redact(str(b.get("title", ""))))
    body = "**Versions:** " + versions_line(b.get("versions"), r.project) + "\n\n" + r.redact("\n\n".join(parts))
    if b.get("log"):
        # redacted and scanned on its own: a log that fails is left out, and never
        # sinks the rest of the report
        lg = r.redact(str(b["log"]))[-LOG_CHARS:]
        if r.scan(lg):
            body += "\n\n### Log\n(left out: it did not pass the redaction scan)"
        else:
            body += "\n\n### Log (last lines, redacted)\n" + FENCE + "\n" + lg.replace(FENCE, "'" * 3) + "\n" + FENCE
    return title, body, r.scan(title + "\n" + body)


def new_issue_url(repo, title, body):
    q = lambda s: urllib.parse.quote(s, safe="")
    trunc = False
    if len(q(title)) > TITLE_URL_MAX:
        lo, hi = 0, len(title)
        while lo < hi:
            mid = (lo + hi + 1) // 2
            if len(q(title[:mid] + "...")) <= TITLE_URL_MAX:
                lo = mid
            else:
                hi = mid - 1
        title, trunc = title[:lo] + "...", True
    base = "https://github.com/%s/issues/new?title=%s&body=" % (repo, q(title))
    note = "\n\n(truncated to fit a URL; full text is in the project bug log)"
    if len(base) + len(q(body)) <= URL_MAX:
        return base + q(body), trunc
    lo, hi = 0, len(body)
    while lo < hi:
        mid = (lo + hi + 1) // 2
        if len(base) + len(q(body[:mid] + note)) <= URL_MAX:
            lo = mid
        else:
            hi = mid - 1
    return base + q(body[:lo] + note), True


def write_back(path, bid, upd):
    rows, raw = load(path)
    for idx, d in rows:
        if str(d.get("id")) == bid:
            d.update(upd)
            raw[idx] = json.dumps(d, ensure_ascii=False)
    mode = os.stat(path).st_mode & 0o7777
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path) or ".", prefix=".bugs.")
    with os.fdopen(fd, "w") as f:
        f.write("\n".join(raw) + "\n")
        f.flush()
        os.fsync(f.fileno())
    os.chmod(tmp, mode)
    os.replace(tmp, path)


def cli_version():
    """`mendix --version` from the PATH; "" when it is not there (pass --mendixcli)."""
    out = sh(["mendix", "--version"]).stdout.strip().splitlines()
    return out[0] if out else ""


def add(path, a):
    rows, _ = load(path)
    nums = [int(m.group(1)) for _, d in rows for m in [re.match(r"^%s-(\d+)$" % LOCAL_PREFIX, str(d.get("id", "")))] if m]
    bid = "%s-%02d" % (LOCAL_PREFIX, max(nums, default=0) + 1)
    here = os.path.dirname(os.path.abspath(__file__))
    tk = sh(["git", "-C", os.path.join(here, "..", ".."), "describe", "--tags", "--always"]).stdout.strip()
    mx = a.mendixcli or cli_version()
    row = {"id": bid, "date": datetime.date.today().isoformat(), "target": a.target, "title": a.title,
           "repro": a.repro, "expected": a.expected, "actual": a.actual,
           "versions": {"mendix-cli": mx, "mendix": a.mendix or "", "toolkit": a.toolkit_version or tk},
           "workaround": a.workaround or "", "status": "open", "issue_url": ""}
    if a.log:
        lg, why = log_tail(Redactor(os.path.dirname(os.path.dirname(path)), a.name), a.log, a.log_lines)
        if lg is None:
            print("file-bugs: the log was NOT attached: %s. Describe what it showed in --actual instead." % why)
        else:
            row["log"] = lg
            print("file-bugs: attached the last %d line(s) of the log, redacted" % len(lg.splitlines()))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "a") as f:
        f.write(json.dumps(row, ensure_ascii=False) + "\n")
    print("file-bugs: added %s to %s (local id, not a toolkit BUG-n; the public number comes from the issue)" % (bid, path))


def log_tail(r, path, n):
    """The last n lines of a log, redacted: (text, None), or (None, why it was dropped)."""
    try:
        lines = open(path, errors="replace").read().splitlines()[-max(1, n):]
    except OSError as e:
        return None, "cannot read it (%s)" % e.strerror
    red = r.redact("\n".join(lines))[-LOG_CHARS:]
    bad = r.scan(red)
    return (None, "after redaction it still looks unsafe (%s)" % ", ".join(bad)) if bad else (red, None)


NODENY_MSG = ("no deny list, so client names outside the project files cannot be caught. Add one: one regex per line "
              "in <project>/.leakguard-deny (the names this project must never publish), or set LEAKGUARD_DENY='Foo|Bar'. "
              "Client names of 4 characters or fewer match as whole words only, so list them there too.")
REFUSED_NOTE = "held back: after redaction it still looks private; run bin/file-bugs.sh to see why, then fix the row"
OLD_TARGETS = {"mxcli": "an mxcli bug from an older kit: mxcli is not used here, so it is not drafted"}


def search_url(repo, title):
    """A search the person opens before sending. A link only: this script asks the tracker nothing."""
    words = [w for w in re.findall(r"[A-Za-z0-9_]{3,}", title) if not re.fullmatch(r"(?:App|Module|Entity|Doc|Attr)(?:\d+|[A-Z]{1,2})", w)]
    q = "is:issue " + " ".join(words[:8])
    return "https://github.com/%s/issues?q=%s" % (repo, urllib.parse.quote(q, safe=""))


def slug(bid, title):
    return (bid + "-" + re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")[:50]).strip("-")


def write_draft(project, bid, repo, title, body, url, trunc):
    """submissions/<id>-<slug>.md: part 1 is the text to publish, part 2 stays here. An existing draft is kept: a
    person may have edited it."""
    d = os.path.join(project, "submissions")
    os.makedirs(d, exist_ok=True)
    have = [f for f in sorted(os.listdir(d)) if f.startswith(bid + "-") and f.endswith(".md")]
    if have:
        return os.path.join(d, have[0]), False
    fp = os.path.join(d, slug(bid, title) + ".md")
    txt = ["# " + bid + " (draft, not sent)", "", "Status: DRAFT", "",
           "## Part 1: the text to publish (redacted by a script; a person reads every line)", "",
           "Title: " + title, "", body, "", "## Part 2: stays here", "",
           "- Tracker: https://github.com/%s/issues" % repo,
           "- Search first, nothing was searched: " + search_url(repo, title),
           "- Read before sending: is a customer, a colleague or a project recognisable? Can somebody else repeat it from the text?",
           "- Open the form with this text filled in%s. The page sends nothing until you press its button:" %
           (" (shortened to fit a link; copy part 1 instead)" if trunc else ""), "  " + url,
           "- After sending: `bin/file-bugs.sh --sent %s --url <the issue's address>`" % bid, ""]
    with open(fp, "w", encoding="utf-8") as f:
        f.write("\n".join(txt))
    return fp, True


GONE = {"--file": 1, "--all": 1, "--auto": 1, "--import": 1, "--to": 1, "--bundle": 1}


def main():
    for x in sys.argv[1:]:
        if x.split("=")[0] in GONE:
            sys.exit("file-bugs: %s is not in this kit. It drafts, a person sends: `bin/file-bugs.sh --draft` writes "
                     "submissions/<id>.md, `--links` prints the prefilled forms. Nothing was sent." % x.split("=")[0])
    ap = argparse.ArgumentParser(prog="file-bugs.sh", allow_abbrev=False,
        description="A project's log of tool bugs (docs/bugs.jsonl) and a redacted draft per bug. Nothing is ever sent from here.")
    ap.add_argument("--project", default=".")
    ap.add_argument("--draft", action="store_true", help="write submissions/<id>-<title>.md for each open bug that passes the scan")
    ap.add_argument("--links", action="store_true", help="print the prefilled new-issue address per open bug, for a person to open")
    ap.add_argument("--json", action="store_true", help="the same as JSON (the progress page reads this)")
    ap.add_argument("--sent", metavar="PBUG-NN", help="with --url: record that a person sent this bug")
    ap.add_argument("--url", help="the address of the issue the person opened")
    ap.add_argument("--name", action="append", default=[], help="extra project name to redact")
    ap.add_argument("--add", action="store_true")
    ap.add_argument("--log", metavar="FILE", help="with --add: keep the last --log-lines lines of FILE, redacted; a log that "
                    "still looks private is dropped")
    ap.add_argument("--log-lines", type=int, default=LOG_LINES, metavar="N")
    for k in ("target", "title", "repro", "expected", "actual", "workaround", "mendixcli", "mendix", "toolkit-version"):
        ap.add_argument("--" + k)
    a = ap.parse_args()
    if sum(map(bool, (a.add, a.draft, a.links, a.json, a.sent))) > 1:
        sys.exit("file-bugs: use one of --add, --draft, --links, --json, --sent")
    if a.log and not a.add:
        sys.exit("file-bugs: --log goes with --add")
    project = os.path.abspath(a.project)
    path = os.path.join(project, "docs", "bugs.jsonl")
    if a.add:
        if a.target not in TARGETS or not (a.title and a.repro and a.expected and a.actual):
            sys.exit("file-bugs: --add needs --target %s, --title, --repro, --expected, --actual" % "|".join(TARGETS))
        return add(path, a)
    if not os.path.isfile(path):
        sys.exit("file-bugs: no %s (add a bug with --add)" % path)
    rows, raw = load(path)
    unread = sum(1 for x in raw if x.strip()) - len(rows)
    if a.sent:
        if not any(str(d.get("id")) == a.sent for _, d in rows):
            sys.exit("file-bugs: %s is not in %s" % (a.sent, path))
        if not re.match(r"https://github\.com/(?:%s)/issues/\d+$" % "|".join(re.escape(x) for x in TARGETS.values()), a.url or "", re.I):
            sys.exit("file-bugs: --sent needs --url https://github.com/<%s>/issues/<number>" % " or ".join(TARGETS.values()))
        write_back(path, a.sent, {"status": "filed", "issue_url": a.url})
        print("file-bugs: %s recorded as sent: %s" % (a.sent, a.url))
        return
    todo = [d for _, d in rows if d.get("status", "open") in ("open", "bundled")]
    out_mode = a.draft or a.links or a.json
    r = Redactor(project, a.name)
    for w in r.warnings:
        sys.stderr.write("file-bugs: warning: %s\n" % w)
    msg = ("invalid deny pattern (%s): fix it in the deny list." % "; ".join(r.bad_deny)) if r.bad_deny else \
          (NODENY_MSG if not r.own_deny else "")
    if msg and out_mode:
        sys.exit("file-bugs: " + msg + " Until then only the preview works (run it without options); nothing was written.")
    if msg:
        print("NOTE: " + msg + " Until then --draft, --links and --json are refused.\n")
    out, n = [], collections.Counter()
    for d in todo:
        bid, target = str(d.get("id")), d.get("target")
        repo = TARGETS.get(target) if isinstance(target, str) else None
        if not repo:
            sys.stderr.write("file-bugs: %s skipped: %s\n" % (bid, OLD_TARGETS.get(target if isinstance(target, str) else "",
                             "target %s is not one of %s" % (json.dumps(target)[:40], "/".join(TARGETS)))))
            n["skipped"] += 1
            continue
        title, body, problems = build(r, d)
        if problems:
            n["held"] += 1
            out.append({"id": bid, "target": target, "repo": repo, "refused": True, "note": REFUSED_NOTE})
        else:
            n["ok"] += 1
            url, trunc = new_issue_url(repo, title, body)
            out.append({"id": bid, "target": target, "repo": repo, "title": title, "body": body, "url": url,
                        "search": search_url(repo, title), "truncated": trunc, "refused": False})
        if a.json:
            continue
        if not out_mode:
            print("=" * 72 + "\n%s -> %s   [preview, nothing is written or sent]\nTITLE: %s\n--- BODY ---\n%s\n--- END ---" % (bid, repo, title, body))
            if problems:
                print("HELD BACK: redaction left something that looks private (%s). Fix the row in docs/bugs.jsonl." % ", ".join(problems))
            else:
                print("Search first (a link, not opened): " + search_url(repo, title))
        elif problems:
            print("%s  %s" % (bid, REFUSED_NOTE))
        elif a.links:
            print("%s  %s\n  search first: %s\n  prefilled form: %s" % (bid, title, search_url(repo, title), url))
        elif not re.fullmatch(r"[A-Za-z0-9_-]+", bid):
            n["ok"] -= 1
            n["skipped"] += 1
            print("%s  skipped: the id is not a plain name" % json.dumps(bid)[:60])
        else:
            fp, new = write_draft(project, bid, repo, title, body, url, trunc)
            print("%s  %s %s" % (bid, "draft written:" if new else "kept, it exists already:", os.path.relpath(fp, project)))
    if a.json:
        print(json.dumps(out, indent=2, ensure_ascii=False))
        return
    print("\nfile-bugs: %d row(s) read, %d open: %d ready, %d held back, %d skipped%s. Nothing was sent: a person sends." % (
        len(rows), len(todo), n["ok"], n["held"], n["skipped"], ("; %d line(s) could not be read" % unread) if unread else ""))


if __name__ == "__main__":
    main()
