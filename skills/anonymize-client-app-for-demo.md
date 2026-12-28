# Turning a customer's app into one you may show

**Applies to:** a Mendix app that was made for or from one customer and will be shown to others
**Purpose:** no name, screen text, data, widget or document in it that leads back to the customer.

**When:** before a demo, film, screenshot or public repository uses such an app. First ask the owner whether the contract allows it at all; making it unrecognisable does not
answer that question.

Status: the method is from an earlier toolkit. On 2026-12-28 the renames of step 2 were run on a copy of a trial app with the Mendix CLI (a module, an entity, an attribute),
and the model still passed the check. The rest was not run here.

## Steps

1. **A new project with a new history.** Copy the app folder (`.mpr`, `mprcontents/`, `theme/`, `themesource/`, `widgets/`, `javasource/`, `userlib/`) into an empty folder and make a new git
   repository there. Never a clone: the old names stay in its history. Never work on the original.
2. **Rename in the model.** `(rename! 'Client.Invoice.Amount 'Fee)`, `(rename! 'Client.Invoice 'Surcharge)`, `(rename! 'Client 'Checks)`: from the inside out, then `(save!)` and
   `bin/mendix-gate.sh check`. It follows references, XPaths and expressions. **It leaves:** the names of flows, pages, associations and enumeration values that contain the
   old word, every caption and message, texts in Java, the old `javasource/<module>/` folder, and the generated files in `theme-cache/` and `deployment/`.
   *Measured: after the three renames the old entity's name was still in 44 other names of the model, among them 4 associations and 3 pages.*
3. **Widgets.** `ls widgets/`: a package of the customer's own (`com.<customer>...`) is replaced by a neutral one, and each page that used it is changed.
4. **Data.** Never renamed, always made again. Delete the customer's files, exports and database; seed invented rows.
5. **Look and texts.** Logo, colours, fonts, name in the browser tab, mail sender, sign-in page.
6. **Documents.** Write the ones you will show again, from the renamed app: requirements, wireframes, diagrams. Replacing words in the old ones misses one. Leave the rest out.

## Prove it

Make a word list with the owner: the customer, its people, products, systems, codes, module names, in every language used. Keep the list outside the new project.

```bash
mendix legacy dump-mpr app/<App>.mpr > /tmp/model.json; wc -c /tmp/model.json     # millions of bytes, or the next line proves nothing
grep -oiE '.{0,30}(word1|word2|word3).{0,30}' /tmp/model.json | sort | uniq -c
grep -rniE 'word1|word2|word3' . --exclude-dir=.git --exclude-dir=mprcontents --exclude-dir=deployment --exclude-dir=node_modules
for f in widgets/*.mpk; do unzip -l "$f" | grep -iE 'word1|word2|word3' && echo "$f"; done
```

First search the **original** for the same words. If a word is not found there either, it is misspelled and "0 found" in the copy says nothing. Then look at every page and every picture yourself: a logo
or a scanned form is not text.

**Done when** each word was found in the original and 0 times in the copy, the check gate has 0 errors, N of N pages were looked at, and the owner has seen the result before anybody else does.
