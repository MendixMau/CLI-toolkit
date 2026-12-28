# repoint.sh — find and rewrite a project's references to a DIFFERENT toolkit clone (port of upstream #1005, item 1).
# Source, do not execute. Needs portable.sh (native_path; $PY only when it rewrites).
#
# WHY. Init writes the absolute toolkit path into the project. Run again from another clone it kept every one of them
# ("skip CLAUDE.local.md (exists)"), so the session read skills from, and ran hooks out of, a clone nobody updates.
#
# CONTRACT. The OLD root is read from the CLAUDE.local.md "| Toolkit root | `<path>` |" row, never guessed from hook text.
# Only that exact path is replaced, at a path boundary (/a/tk touches neither /a/tk2 nor /mnt/a/tk), and only in the files
# init and the installers write it into. PROJECT.md is the project's own record: its `Toolkit:` line only.
#
#   mxtk_repoint_check <project> <new-root>    -> prints the old root and returns 0 when it is another folder; else 1
#   mxtk_repoint_apply <project> <old> <new>   -> rewrites, prints one "Repointed:" line per file

mxtk_repoint_check() {
  local old
  [ -f "$1/CLAUDE.local.md" ] || return 1
  old="$(tr -d '\r' < "$1/CLAUDE.local.md" | sed -n 's/^|[[:space:]]*Toolkit root[[:space:]]*|[[:space:]]*`\([^`]*\)`.*/\1/p' | head -1)"
  [ -n "$old" ] && [ "$old" != "$2" ] || return 1
  # The same folder under two names (a symlink, macOS /tmp) is not another toolkit.
  [ ! -d "$old" ] || [ "$(cd "$old" && pwd -P)" != "$(cd "$2" && pwd -P)" ] || return 1
  printf '%s\n' "$old"
}

_RP_PYSRC=""
IFS= read -r -d '' _RP_PYSRC <<'PY' || true
import re, sys
f, line = sys.argv[1], sys.argv[2]
pairs = []
for o, w in zip(sys.argv[3::2], sys.argv[4::2]):
    # A JSON file may hold a Windows path with escaped backslashes: match the raw and the escaped form.
    for p in ((o, w), (o.replace('\\', '\\\\'), w.replace('\\', '\\\\'))):
        if p not in pairs: pairs.append(p)
data, n = open(f, 'rb').read().decode('utf-8'), 0
def swap(s):
    global n
    for o, w in pairs:
        s, k = re.subn(r'(?<![A-Za-z0-9_.-])' + re.escape(o) + r'(?![A-Za-z0-9_-]|\.[A-Za-z0-9])', lambda m: w, s)
        n += k
    return s
data = ''.join(swap(l) if l.startswith(line) else l for l in data.splitlines(True)) if line else swap(data)
if n: open(f, 'wb').write(data.encode('utf-8'))
print(n)
PY

mxtk_repoint_apply() {
  local proj="$1" f only n own
  for f in "$proj/CLAUDE.local.md" "$proj/PROJECT.md" "$proj/docs/progress/RESUME.md" "$proj"/.claude/agents/*.md \
           "$proj/.claude/settings.json" "$proj/.claude/settings.local.json" "$proj"/.claude/.mxtk-permissions-added*.json; do
    [ -f "$f" ] || continue
    only=""; [ "$f" = "$proj/PROJECT.md" ] && only="Toolkit:"
    # An agent file nobody edited stays "unedited" for sync after this rewrite (install-manifest.sh, .toolkit-owned).
    own=""; case "$f" in */.claude/agents/*) mxtk_own_unchanged "${f%/*}" "${f##*/}" 2>/dev/null && own=1 ;; esac
    n="$("$PY" -c "$_RP_PYSRC" "$(native_path "$f")" "$only" "$2" "$3" "$(native_path "$2")" "$(native_path "$3")")" \
      || { echo "Repoint: could not rewrite ${f#"$proj"/}; edit the path in it by hand." >&2; continue; }
    [ -z "$own" ] || mxtk_own_record "${f%/*}" "${f##*/}"
    [ "$n" -gt 0 ] && echo "Repointed: ${f#"$proj"/} ($n reference(s): $2 -> $3)"
  done
  return 0
}
