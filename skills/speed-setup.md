# The toolkit is slow here: measure, change one thing, measure again

**Applies to:** any project that uses this toolkit, on any machine
**Purpose:** find out whether the machine is slower than it should be, and if so do the one thing that helps here, with the person's yes.

**When:** "the toolkit is slow", "can this be faster on my machine", a gate or a row that takes minutes, or a request to update the toolkit and run doctor. Not when one
test or one page is slow: that is the app (`load-test.md`).

## Steps

1. **Update first.** `git -C <toolkit> status -sb` after a fetch: is it behind? Ask before you pull. Then `<toolkit>/bin/sync-project.sh <project>`. Say what it changed, and which scripts it kept because somebody
   edited them here.
2. **Measure:** `<toolkit>/bin/doctor.sh --bench <project>`. About a minute, and it changes nothing in the project but one result file under `.claude/`. On the Mendix CLI route two of its seven rows, `mxcli check` and `mx check`,
   say "not measured": that is normal.
3. **Is there a problem at all?** Read the verdict, "Machine health" and "Recommended fix" together. All three fine: say in one line that this machine is fast enough, and stop. *Failure: a fix is proposed for a
   machine that needs none.* The verdict alone is not enough: on a fast cloud container it said "3 times slower", and the only cause was a gate-check of a large
   project (8.7 s against 3.2 s); process starts were faster than the reference and the block said "None needed".
4. **Where does the time go?** `docs/progress/GATE-LOG.tsv` has the seconds of each check and build. A slow build of a large model is not a slow machine.
5. **One fix**, the one that the block names. Tell the person in ordinary words what it is and what it costs, and ask. Wrong: "47 orphaned deno helpers, run --cleanup?" Right: "Parts of earlier builds
   are still running and hold 3 GB of memory. A restart of the computer clears them, or I stop only those now. Shall I?"
6. **Measure again** and show both verdict lines, before and after.

What the block can name, in its order: older copies of the scripts in this project; a project folder that OneDrive, Dropbox or iCloud synchronises (move it; every other fix is slowed down by it); leftover build processes; git's own file cache; on Windows, WSL
or a dev container; a cloud session. It can also print `Gate mode: full`: that was a setting of the older engine and does nothing here.

## Never

- Install, move or stop something without a yes to exactly that.
- Suggest to switch off the virus scanner or to exclude a folder from it. That is not yours to ask, and the fixes above do not need it.
- Say that it is faster when the second measurement does not show it. Say that it did not help, and take the next one.

**Done when** the person has two verdict lines, or one line that nothing was needed.
