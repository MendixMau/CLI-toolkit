# Findings

## Lint at module close (2026-12-25)

- **MXS001, 182 before, 182 after, no other security finding.** Each says that a role may see a member that no page of that role
  shows. 181 are read rights on rows the role may see anyway (78 on nine stored entities, the rest on not-stored form and
  view objects); 1 is a write right on `ProcessingRun.HasRun`, a not-stored form object the server checks. Left as they are: the
  stored members are district, role, login and link fields that XPath rules, grids and form sources use. The one stored attribute with
  no use at all in the client is `Sample.BusySince`, a time stamp.
- **CW8437, 3 entities without an access rule** (Core.Counter, Inspections.LabEvent, Inspections.LabState): on purpose. Only
  server logic reads them; no role may.
- **CW0094, 7 unused result variables:** the called flow returns a value that this caller does not need. Harmless.
- **CW0040, Oversight.SUB_Dashboard_Fill:** the change is on the not-stored helper object the same data source returns.
- **CI8436, two scheduled events enabled in the model:** `run/start.sh` runs a package whose configuration lists both events
  (`ScheduledEventExecution = SPECIFIED`); the runtime log shows both as scheduled.
- **CI8377, a path read twice in access rules:** speed advice; volumes are small (NFR sheet).
- **MXP006, page-opening microflows that could be nanoflows:** left; each creates its form object on the server.

## Known limits

- One laboratory event with a value of the wrong JSON type (text where a number belongs) makes the whole answer unreadable, so
  that fetch counts as failed and is tried again. The supplied mock cannot send this. Values that are too long, too large or
  unknown are ignored per event.
- An empty fact on a detail page shows nothing under its label.

## Mendix CLI

- `(create-import-mapping! …)` always types JSON numbers as decimals: one text value fails the whole import.
- A leftover `MicroflowConstants` custom setting in the Default configuration hides the app's constants from a package:
  "Missing microflow constant definitions" at start. Remove the setting.
- A project constant for a demo password must stay empty in the model; `MX_<Module>_<Constant>` sets it for the warm app and
  `CONSTANTS_<MODULE>_<CONSTANT>` for a package.
