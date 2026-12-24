# Brief for the source readers (Stage 1 digest, Stage 2 BRD)

You read one area of Apache Roller 6.1.3 so that a builder who never opens the source can rebuild its behaviour exactly.
Repo root: `/home/user/ham-toolkit`. Source: `sources/roller/` (read only). FIRST read `sources/MIGRATION-SCOPE.md` whole (sections 2, 5, 6, 7 decide what
counts: scope beats README beats source), then the parts of `sources/README.md` you need, then the code of your area, following calls into
`java/business/jpa`, `java/pojos`, `java/util`, `res/**/*-validation.xml`, the JSP conditions, `ApplicationResources.properties`, the `*.orm.xml` cascades.
The build is a new Mendix app; do not read any other branch, git history or any other build. Write only the files named here.

## Step 1 output: `analysis/roller/knowledge-base/share/KB_<area>.md` (1500 to 3000 words; dense, no filler)

For each screen/action of the area: who may open and run it (weblog permission + global permission, menus, server check), fields with type, max
length, required, default, trimming, allowed values and their labels; every validation in the ORDER it is checked and the message (short, English);
what is stored, field by field (state, dates, who, derived values, counts); effects on other records (cascades, tags, pings, hit counts, mail);
what a refused action leaves unchanged; list contents: filter, default filter, sort order, page size, which buttons show when; odd or surprising
behaviour (mark it `ODD:`), JSP-only limits (mark `JSP:`), and where scope section 5 or 7 overrides the source (mark `SCOPE:`).
Give exact algorithms where results are stored or shown (anchor making, tag parsing, spam matching, paging, date rules, size limits, ordering, ties).
Cite `File.java:line` for each rule. State the exact text of mail subjects and bodies when your area has mail. Check a doubtful rule in the code
instead of guessing; dead code or an unreachable check: say so. End with a list `## Files read` (path relative to `sources/`, one line each with the
one finding taken from it) and `## Open points` (only true ambiguities, with your recommended answer).

## Step 2 output (only when asked): `analysis/roller/knowledge-base/brd/<file>.brd.json`

You get the shape then.
Final reply after each step: at most 8 lines (file written, odd rules worth the lead's attention, open points).
