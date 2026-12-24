# Findings: lint dispositions and Mendix CLI traps

## Lint (Core, Inspections, Enforcement): 0 errors, 17 warnings

| Code | Where | Disposition |
|---|---|---|
| CW0040 x 2 | SUB_SettingsToForm, SUB_Dashboard_Fill refresh a form object from a data source | Kept: the object is new and not persistent; the filter button uses the same flow |
| CW0094 x 6 | the result of a called flow is not used | Kept: the call is made for its effect |
| CW8437 x 3 | Mutex, Counter, LabEvent have no access rule | Kept on purpose: no user reads or writes them |
| CW8448 x 2 | ACT_Export retrieves actions and answers per inspection | Kept: one export at a time, thousands of inspections at most; measured in T-35 |
| CW8448 x 4 | SUB_Dashboard_Fill retrieves per district | Kept: two districts, one page view |

MXS001 (a role may read a member that no page of that role shows): 329 before row 31, 270 after. All 270 are read-only
grants. Every form object is writable on its input fields only; of the persistent entities only the remark of an answer is
writable, for its inspector, while the inspection is In progress. The row rules (district, own, linked, state, conflict)
are proven per role by T-01, T-02 and T-36.
MXP003/MXP007 (an attribute without index is sorted or filtered): kept, thousands of rows at most.

## Mendix CLI 0.9.0-beta traps met here

- `add-attributes!` on a non-persistent entity adds the member without rights, which gives CE0073: grant it in the same script.
- A page script applied again drops the parts that later rows added to that page: re-apply those rows after it (`tools/all` holds the order).
- `(list-row <data view>)` is the way to pass the object of a data view to a microflow action.
- `New` is a reserved name for an enumeration value: use another name with the caption "New".
- A date picker follows the browser language unless its format is set; a helper that sets it must be run again for pages made before it.
