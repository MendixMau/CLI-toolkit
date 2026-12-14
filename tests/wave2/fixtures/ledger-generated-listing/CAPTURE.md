# ledger-generated-listing: captured, not hand-written

Both files are real `documents-index.md` files from two Mendix CLI field builds (2026-12-09), cut to a few rows:

- `generated.documents-index.md`: written by `bin/html-to-md.sh` (bin/lib/html-to-md.py) in one build: its header
  (lines 1-11, with the generator's "Written by `bin/html-to-md.sh`" line, in the wording before field round 2) and
  2 of its 77 rows. Only the project folder in paths was renamed to `app`.
- `hand-written.documents-index.md`: written by an agent in another build, one specific finding per row: the title,
  the intro line cut to its first sentence, the table header and 3 of its 176 rows. The project folder name was
  replaced by `app`.

Read by tests/wave2/test-source-ledger-generated-listing.sh: the generated one is refused as a ledger artifact
(mark and check), the hand-written one is accepted. The test also runs the current generator on a two-file HTML
input and checks its output is refused too.
