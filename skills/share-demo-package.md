# Sending a demo to somebody outside the project

**Applies to:** a guide, pictures, a film or a quick start that leaves the project folder: to a customer, a prospect, a reviewer
**Purpose:** what works because the file lies in your folder is what breaks when it leaves. Check the package in the form in which it arrives.

**When:** before you hand such a file to the person who will send it. You prepare; a person sends.

**What went wrong (2026-09).** One package had two faults that nobody could see from inside the project. The guide had eight broken pictures, because
`<img src="beat3.png">` points at nothing when the page travels alone. And its table said "Anna, initiator" while the account was `demo.initiator`: the customer typed
`Anna`, then `Admin`, and stopped.

## 1. One file, nothing beside it

Put each picture, style sheet and logo inside the HTML (`data:image/png;base64,...`), or leave it out. Then count what still points outside:

```bash
grep -oiE "(src|href)=[\"'][^\"'#]+|url\([^)]+" guide.html | grep -viE "(=[\"']|url\([\"']?)(data:|https://|mailto:)"   # must print nothing
grep -oE 'src="data:image/' guide.html | wc -l                                            # must be the number of pictures in the guide
```

The first line alone proves nothing: it prints nothing either for a page without pictures. An `https://` link must be one that the reader can open without your account.

## 2. Names that sign in

- Take the accounts from the model, not from memory: `bin/mendix-constants.sh list` shows the demo users; accounts that a seed makes are in the seed flow.
- Sign in with each one, on the address that the guide gives. A name in the guide that you did not sign in with is a guess.
- The table has the sign-in name first, then the display name. Say above it: sign in with the name in the first column.
- **Never the password in the same file.** The person who sends it gives it by another way, and it is one made for this purpose. Which passwords may exist on a public
  address: `deploy-to-sandbox.md` §3.

## 3. Nothing of yours

- `grep -niE 'token|api[_-]?key|secret|bearer|password|localhost|/home/|/Users/' guide.html` and read each line it finds.
- Tokens and keys: made for this receiver, or a placeholder that nobody takes for a real one.
- Look at every picture for real names, mail addresses, a browser bar with an internal address, another customer's data.
- An app built for one customer and shown to another: `anonymize-client-app-for-demo.md` first.

## 4. Open it as the receiver

Copy only the files that will be sent to an empty folder outside the project. Open them there and follow the guide from the first line, on a phone too if the receiver may
use one. No "see above" to something that is not in it, and every file that the message promises is there.

**Done when** all of these are written down: 0 links to a local file; N of N pictures inside; N of N accounts signed in; 0 secrets; opened from an empty folder.
What you could not check is said in the message.
