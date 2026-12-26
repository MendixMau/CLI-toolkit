# Laboratory

**Purpose.** Samples, the LabLink calls, the synchronisation and the laboratory log.

**Why a module.** The only module that talks to the outside; a failing laboratory stays in here.

**BRDs.** F006. **Uses.** Core, Establishments, Inspections.

## Entities

| Entity | Stored | Attributes |
|---|---|---|
| Sample | yes | SampleNumber, ProductName, TestType, TakenAt, State, RequestId, LabReference, Attempts, HandedInAt, Result, MeasuredValue, LimitValue, Unit, LastError, CancellationReason, CallStartedAt |
| LabLogLine | yes | LoggedAt, CallName, Attempt, Outcome, HttpStatus, Detail |
| LabEvent | yes | EventId |
| LabState | yes | LastSequence |

## Associations

- `Laboratory.Sample` to `Inspections.Inspection` (n:1): A sample follows the visibility of its inspection.
- `Laboratory.LabLogLine` to `Laboratory.Sample` (n:1): Empty for a fetch and for an unknown request id.

## Pages

| Page | Purpose |
|---|---|
| Sample_Detail | One sample |
| Sample_Edit | Take or correct a sample |
| Sample_Cancel | Cancel a sample |
| LabLog_Overview | Laboratory log and synchronisation |

## Microflows

- `ACT_Sample_Save`: Take or change a sample
- `ACT_Sample_HandIn`: Hand in
- `ACT_Sample_Cancel`: Cancel with a reason
- `ACT_Lab_Synchronise`: Synchronise by hand
- `SUB_Lab_Synchronise`: Retries, then results
- `SUB_Lab_ProcessResult`: One result event
- `SCE_Lab_AutoSync`: Every 10 minutes
