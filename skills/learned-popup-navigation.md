# Microflow popup navigation — always close before you show

**Applies to:** any microflow that can run a Show page activity on a popup while another popup
from the same flow (or the flow that triggered it) is still open.

## The rule

**Before every Show page activity that targets a popup, ask: is a popup already open on this
client? If yes, put a Close page activity first.** Never assume the previous Show page in the
same microflow, or the page that triggered this microflow, has already been dismissed.

- Wrong — stacks a second dialog: decision `$NextAvailable != empty`, true
  branch → Show page `Module.SomePopup`.
- Right — swap, don't stack: same branch → Close page → Show page `Module.SomePopup`.

Step forms: server skill `mendix-microflows`; do not guess them.

## Why

Show page and Close page are client-side navigation-stack operations. A microflow has
no idea whether it's "inside" the page that invoked it — it's just told to push or pop.
A microflow triggered by popup A is free to show page A again (e.g. a retry/validation-
failure branch), and Mendix stacks a second instance of A on the
first instead of replacing it, unless a Close page activity runs first.

Confirmed on a module's claim microflow: the happy path did Close page, then Show page of the
overview (correct), but the race-condition retry branch did only the Show page of the claim
popup — so a second collision would have stacked a third dialog. One Close page activity fixed it.

## How to catch this in review

Read `(microflow-view 'M.MF)` of each microflow a popup calls: every Show page step has a Close
page step immediately before it (or is provably the first popup in the flow, e.g. invoked
from a non-popup page). Don't just check the "success" branch; retry/error/race-condition
branches are the ones most likely missed: they get less testing attention.
