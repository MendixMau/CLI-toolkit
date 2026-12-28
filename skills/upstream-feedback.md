# Reporting a fault in the Mendix CLI or in this toolkit

**Applies to:** any project that finds a tool wrong
**Purpose:** a report that the maintainer can repeat and that gives away nothing about the project. **You draft it. A person reads it and sends it. No script and no agent posts anything.**

**When:** a command gave a wrong answer, refused something that is right, or passed something that fails later; or a guide, a gate or a script of this toolkit led you wrong.

Status: `bin/file-bugs.sh` ran on a copy of a finished trial project (2026-12-28), as far as the draft. No report was sent.

## 1. Whose fault is it

**Would it still be wrong if this toolkit were not installed?**

| Answer | Send to | In the log |
|---|---|---|
| Yes: the `mendix` command, its Scheme forms, its checks, its texts | <https://github.com/mendix/mendix-cli/issues> | `--target mendixcli` |
| No: a guide, a gate, a script in `bin/` | <https://github.com/MendixMau/ham-toolkit/issues> | `--target toolkit` |
| Both (the CLI accepts it, and our guide says it is fine) | two reports | two rows |

Studio Pro, the runtime and Marketplace modules have their own support. First repeat the fault with the plain command, without a script of ours around it: *a fault of our wrapper sent to Mendix costs them a day.*

## 2. Is it known

- `skills/mendixcli-gotchas.md`, `skills/mendixcli-traps.md` and, in the toolkit, `ham/VENDOR-ISSUES.md`. If a guide already says it and you did not follow it, there is nothing to report: ask why the guide did not reach you.
- The tracker itself, closed ones too: `bin/file-bugs.sh --links` prints a search for each row. A tracker that you cannot reach is not an empty one: say "not searched".
- **Read the change before you write "already fixed".** A version that no longer shows the fault, or a change that you read, proves it; a title in a list does not.

## 3. Prove it

1. **Versions:** `mendix --version`, the Mendix version of the app, the system. Every claim is about that version; the same fault can be harmless in one and serious in the next.
2. **The smallest repeat**, on a new blank app (`mendix app create`) and not on the project. That also keeps the customer out.
3. **Can the check fail?** Before you say "the check does not see it", give the same check a fault that it does see. *Failure: six wrong variants all got "0 errors" from a check that never looked at that place.*
4. **Not written, or only not shown?** A command that reads back can miss what is there. Look at a second place: `mendix legacy dump-mpr`, the build, the running app. "Data is lost" is a claim about the model, not about one listing.
5. **One fault per report.** If the repair of the one would leave the other, they are two. If you write "the fix has two parts", stop and split.

Seriousness comes from what you saw happen: nothing visible, a wrong result without a word, a crash, a model that no longer opens.

## 4. Log it and draft it

```bash
bin/file-bugs.sh --project <project> --add --target mendixcli --title "..." --repro "..." --expected "..." --actual "..." --workaround "..."
bin/file-bugs.sh --project <project>            # what the public text would be
bin/file-bugs.sh --project <project> --draft    # submissions/<id>-<title>.md
```

(from the toolkit's folder). Add the row when it happens: later nobody can repeat it. The draft has two parts: the text to send, and what stays here.

- **The names that may never go out** stand in `.leakguard-deny` in the project, one per line: customer, people, products, systems, the app. Without it there is no draft. **The file itself is a list of secrets: keep it out of git**, the script says so when git could take it.
- The script takes out the forms it knows: common folder paths, mail and network addresses, phone numbers, tokens, passwords written as `pw=`, `pass:` or "password is", and the model's names that it finds in `scripts/`. It says so when it found no names. What stays: a value of up to three digits after `pw` or `pass`, words, commit ids, file names and IDs such as UC-0012 after `PASS` in capitals, a 13-digit number right after a word such as `id` or `EAN`, a folder under a root it does not know, and any secret in another form. It scans the result and keeps a row back when it still looks private. That is a filter, not a promise. Read the text once from top to bottom as somebody who has never heard of the project. A picture is
  not filtered at all.

**Ready to send, 8 of 8:** a title that says what is wrong and where · versions · the repeat in numbered steps from a blank app · what you expected and why · what happened, copied and not told · what it costs the user · the way around, or "none known" · how to test a repair.

## 5. A person sends it

Give the person the draft and say in plain words what it is, that the tracker is public, and what happens if it is not sent (nothing breaks; the way around stays needed). They open the link of `--links`, or paste the first part, and press the button themselves.

Afterwards: `bin/file-bugs.sh --project <project> --sent <id> --url <address of the report>`.

## 6. Later

- Look at the tracker, not at your note: a note that says "open" is as old as the day it was written.
- Closed as repaired: run your repeat on the new version **before** you take the way around out. A closed report is what the maintainer believes; the repeat is what you know.
- Tried something that did not work, or a fault that did not repeat: write that down too, labelled as such, with the version. It saves the next person the same try.
- You were wrong: say so at the top of the report, with the date. Do not rewrite the text below it.
- For this toolkit a change is better than a report when there is one obvious repair: one subject per change. For a guide that did not stop you, propose the check that would have, not another paragraph.

**Done when** each fault that you met has a row, each open row has a draft or a reason why not, and nothing was sent by a script.
