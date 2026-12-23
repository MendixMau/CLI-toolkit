"""ask-check.py stop | notify | asks — run by ask-check.sh (see there). Hook JSON on stdin, hook JSON on stdout.

`asks` reads plain text and prints the question it found, or nothing: for measuring the rule on real messages.
"""
import json, os, re, sys, time

PAUSE = "\u23f8 Waiting for you"
CLAUDE = ("You asked the user in prose \u2014 ask it with AskUserQuestion (skills/interview-protocol.md \u00a73). "
          "If it needs free text or more than four options, or the tool is not offered here: repeat it as numbered options, "
          "end with \"" + PAUSE + " \u2014 <the question in one line>\", and stop.")
OTHER = ("You asked the user in prose \u2014 ask it with your question picker, or as numbered markdown options with \"Something "
         "else \u2014 tell me\" last (skills/interview-protocol.md \u00a73). End with \"" + PAUSE +
         " \u2014 <the question in one line>\", and stop.")

ITEM = re.compile(r"^\s*(?:[-*+]|\(?\d{1,2}[.)]|\(?[a-zA-Z][.)])\s+")
OPTION = re.compile(r"\s*(?:[-*+]\s+)?(?:\*\*)?\(?(?:\d{1,2}|[a-dA-D])[.)](?:\*\*)?\s+\S")
# A question put to the reader, as against one a report asks itself ("Why did it fail? The cache was stale.").
TO_USER = re.compile(r"\b(you|your|yours|should (i|we)|shall (i|we)|(do|can|may|could) (i|we)|want me|ok(ay)? to|go ahead)\b", re.I)
TELL_ME = re.compile(r"\b((let me know|tell me|say) (which|whether|what|how)\b|tell me:|once you (answer|tell|confirm|decide|pick|choose)\b|(please )?(pick|choose) (one|an? option|between)\b"
                     r"|please (confirm|choose|decide|pick)\b|reply with\b|you can answer\b"
                     r"|waiting (for|on) your (answer|decision|choice|go-ahead|confirmation|reply)\b)", re.I)


def blocks(text):
    """Paragraphs without what is not the agent's own running text: code, quotes, tables, headings, comments."""
    text = re.sub(r"(?ms)^[ \t]*(```+|~~~+).*?(^[ \t]*\1[`~]*[ \t]*$|\Z)", "\n\n", text.replace("\r\n", "\n"))
    text = re.sub(r"(?s)<!--.*?-->", "", text)
    text = re.sub(r"`[^`\n]*`", "x", text)
    text = re.sub(r"[\"\u201c][^\"\u201c\u201d\n]*[\"\u201d]", "x", text)
    text = re.sub(r"https?://\S+", "x", text)
    lines = ["" if re.match(r"\s*(>|\||#{1,6}\s|(-{3,}|\*{3,}|_{3,})\s*$)", l) else l for l in text.split("\n")]
    return [b for b in re.split(r"\n\s*\n", "\n".join(lines)) if b.strip()]


def sentences(block):
    out = []
    for line in block.split("\n"):  # a wrapped sentence loses its head, never its question mark
        line = re.sub(r"[*_]{1,3}", "", ITEM.sub("", line, 1)).strip()
        out += [s.strip() for s in re.split(r"(?<=[.!?\uff1f])[\")\]]*\s+", line) if s.strip()]
    return out


def waiting(bs):
    """What follows a line that starts with the waiting mark, or None. A report that quotes the mark is not waiting."""
    m = re.search(r"(?m)^[ \t]*[*_]{0,3}" + PAUSE + r"[*_]{0,3}[ \t\u2014:-]*([^\n]*)", "\n".join(bs))
    return re.sub(r"[*_`]", "", m.group(1)).strip() if m else None


def is_q(s): return bool(re.search(r"[?\uff1f][\s)\]\"'.\u2019\u201d]*$", s))


def asks(text):
    """The question the message leaves with the user, or ''."""
    bs = blocks(text)
    if not bs: return ""
    w = waiting(bs)
    if w is not None: return w or "a question"
    # The options and the line above or below them are one ask, however many blank lines are between them.
    first_opt = len(bs)
    while first_opt > 0 and len(bs) - first_opt < 12 and (OPTION.match(bs[first_opt - 1]) or (
            first_opt == len(bs) and len(bs) > 1 and OPTION.match(bs[-2]))):
        first_opt -= 1
    tail = bs[max(0, min(first_opt - 1, len(bs) - 2)):]
    tail_s = [s for b in tail for s in sentences(b)]
    last = sentences(bs[-1])
    if last and is_q(last[-1]): return last[-1]
    if numbered(text):
        # A question inside an option ("1. A: fast. Is it safe? Yes.") belongs to the option.
        for s in reversed([s for b in tail for l in b.split("\n") if not OPTION.match(l) for s in sentences(l)]):
            if is_q(s): return s
    # "If you want X, tell me which" is an offer, not a question. Further back than three
    # sentences, a question is one the text itself went on to answer.
    for i, s in enumerate(reversed(tail_s)):
        if (i < 3 and is_q(s) and TO_USER.search(s)) or (TELL_ME.search(s) and not re.match(r"if\b", s, re.I)): return s
    return ""


def numbered(text):
    """Two or more options the user can answer with a number or a letter."""
    return sum(1 for b in blocks(text)[-12:] for l in b.split("\n") if OPTION.match(l)) >= 2


def rows(path, *needles):
    try: f = open(os.path.expanduser(path), encoding="utf-8", errors="replace")
    except (OSError, TypeError): return
    with f:
        for line in f:
            if any(n in line for n in needles):  # skip the bulk of a long transcript unparsed
                try: d = json.loads(line)
                except ValueError: continue
                if isinstance(d, dict) and not d.get("isSidechain") and isinstance(d.get("message"), dict): yield d


def turn_picker(path):
    """Claude Code transcript: was AskUserQuestion called in the last turn?"""
    used = False
    for d in rows(path, '"user"', "AskUserQuestion"):
        c = d["message"].get("content")
        parts = [p for p in c if isinstance(p, dict)] if isinstance(c, list) else []
        if d.get("type") == "user":
            # A prompt starts a turn; a tool result does not, nor a skill's text or hook feedback (isMeta).
            if not d.get("isMeta") and not any(p.get("type") == "tool_result" for p in parts): used = False
        elif any(p.get("type") == "tool_use" and p.get("name") == "AskUserQuestion" for p in parts): used = True
    return used


def copilot_last(path, stamp):
    """Copilot CLI sends no message text. Its events.jsonl has it, written up to a second after the hook starts: wait for
    this very hook's own line, so a message of an earlier turn is never taken for this one. Not there in 3 s: ''."""
    for _ in range(15):
        text = ""
        try:
            with open(os.path.expanduser(path), encoding="utf-8", errors="replace") as f:
                for line in f:
                    if not any(n in line for n in ('"assistant.message"', '"user.message"', '"agentStop"')): continue
                    try: d = json.loads(line)
                    except ValueError: continue
                    data = d.get("data") or {}
                    if d.get("type") == "user.message": text = ""
                    elif d.get("type") == "assistant.message": text = data.get("content") or ""
                    elif d.get("type") == "hook.start" and iso((data.get("input") or {}).get("timestamp")) == stamp: return text
        except (OSError, TypeError): pass
        time.sleep(0.2)
    return ""


def iso(ms):
    if not isinstance(ms, int): return None
    return time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime(ms // 1000)) + ".%03dZ" % (ms % 1000)


def banner(q): return PAUSE + " \u2014 " + (q if len(q) <= 160 else q[:157] + "...")


def stop(d):
    ev, path = d.get("hook_event_name"), d.get("transcript_path") or ""
    claude = False
    if ev == "AfterAgent": text = d.get("prompt_response")                      # Gemini CLI
    elif ev == "Stop" and "turn_id" in d and "prompt_id" not in d: text = d.get("last_assistant_message")  # Codex
    elif ev == "Stop" and "last_assistant_message" in d: text, claude = d["last_assistant_message"], True
    elif ev == "Stop" and "stop_reason" in d: text = copilot_last(path, d.get("timestamp"))
    else: return None
    q = asks(text or "")
    if not q: return None
    said = waiting(blocks(text)) is not None
    if claude and os.environ.get("CLAUDE_CODE_ENTRYPOINT") == "sdk-cli": return None  # claude -p: no picker, nobody there
    if d.get("stop_hook_active"):  # held once already, by this hook or another one: never again in the same turn
        return None if said else {"systemMessage": banner(q)}
    if claude:
        return None if turn_picker(path) else {"decision": "block", "reason": CLAUDE}
    if numbered(text): return None if said else {"systemMessage": banner(q)}
    return {"decision": "deny" if ev == "AfterAgent" else "block", "reason": OTHER}


def last_text(path):
    text = ""
    for d in rows(path, '"assistant"'):
        c = d["message"].get("content")
        for p in c if d.get("type") == "assistant" and isinstance(c, list) else []:
            if isinstance(p, dict) and p.get("type") == "text": text = p.get("text") or text
    return text


def notify(d):
    # permission_prompt covers an open AskUserQuestion too; its text is not in the transcript yet at that moment.
    q = "answer the question or the approval on the screen"
    if d.get("notification_type") == "idle_prompt":
        q = asks(last_text(d.get("transcript_path")))
        if not q: return None  # finished and idle is not the same as waiting for an answer
    q = re.sub(r"[\x00-\x1f\x7f-\x9f]", " ", q)  # no control byte reaches the terminal
    return {"terminalSequence": "\x1b]2;" + banner(q) + "\x07"}


def main():
    mode, raw = sys.argv[1], sys.stdin.buffer.read().decode("utf-8", "replace")
    if mode == "asks": out = asks(raw); sys.stdout.buffer.write((out + "\n" if out else "").encode("utf-8")); return
    d = json.loads(raw)
    out = {"stop": stop, "notify": notify}[mode](d)
    print(json.dumps(out if out is not None else {}))  # ASCII, so no console code page can break it


main()
