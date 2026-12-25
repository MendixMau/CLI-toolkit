# Knowledge base: SafePlate

Read whole and lifted as stated: `sources/README.md` (README.md), `sources/SPEC.md` (SPEC.md), `sources/mock/README.md` (mock/README.md), `sources/mock/lablink_mock.py` (mock/lablink_mock.py).

## From README.md
- Devices: inspectors 768-1024 touch; leads, legal, auditors, administrators 1440; contacts 390 or laptop. Look: calm enterprise. Screen to impress: SC-06.
- 17 demo users, one password from `DEMO_PW`. Demo data tables: 7 establishments, 3 checklist versions, 10 inspections, 2 samples, 10 actions, 1 extension request, 3 penalties, 3 conflicts, 2 holidays.
- Dates are relative to T (load day), W0 (working day at or before T) and W±n.
- Run contract: `run/start.sh`, `run/start.sh --keep-data`, `run/stop.sh`, `RUN.md`; UTC everywhere.

## From SPEC.md
- 6 roles, 17 entities, 4 state tables, BR-01 to BR-52, UC-01 to UC-25, SC-01 to SC-15. The rules are carried word for word in the BRDs' `businessRules`.

### Entities as they will be named
- **District** (Core): Name*
- **AppUser** (Core): RoleName*, UserName*, FullName*
- **Establishment** (Core): Code*, Name*, Address*, Kind*, RiskClass*, Size*, CurrentRating, NextDueDate, EditNo*
- **ContactLink** (Core): LinkKey*
- **Conflict** (Core): Reason*, StartDate*, EndDate, EndReason, IsActive*
- **Holiday** (Core): HolidayDate*, Name*
- **Settings** (Core): LabBaseUrl*, AutoSync*, RateCritical*, RateMajor*, RateMinor*, SecondApprovalThreshold*, EditNo*
- **AuditLine** (Core): LoggedAt*, UserName*, RecordKind*, RecordNumber, Event*, OldState, NewState, Detail
- **ChecklistVersion** (Inspections): VersionNo*, State*, LastEditedBy*, ActivatedBy, ActivatedOn
- **ChecklistQuestion** (Inspections): Code*, QuestionText*, Severity*, Points*, SortOrder*, EditNo*
- **Inspection** (Inspections): Number*, Kind*, PlannedDate*, State*, InspectionDate, ChecklistScore, FinalScore, Rating, SubmittedAt, ApprovedBy, ApprovalDate, ReturnReason, CancelReason
- **Answer** (Inspections): Value, Remark
- **Sample** (Inspections): Number*, ProductName*, TestType*, TakenAt*, State*, RequestId, LabReference, Attempts*, HandedInAt, Result, MeasuredValue, LimitValue, Unit, LastError, CancelReason
- **LabLogLine** (Inspections): LoggedAt*, Call*, SampleNumber, Attempt, Outcome*, HttpStatus, Detail
- **CorrectiveAction** (Inspections): Number*, Description*, Severity*, Deadline*, State*, CompletionNote, RejectReason
- **ExtensionRequest** (Inspections): RequestedDeadline*, Reason*, State*, DecidedBy, DecisionReason
- **Penalty** (Inspections): Number*, State*, BaseAmount*, SizeFactor*, IsRepeat*, DaysOverdue*, AdjustmentPct*, AdjustmentReason, Motivation, Amount*, ProposedBy, FirstApprover, SecondApprover, FinalApprovalDate, DueDate, LateSurcharge, AmountDue, ReturnReason, SettledOn

## From mock/README.md and mock/lablink_mock.py
- `POST /samples` answers 202, 200 (same request, same content), 409, 422, 400, 503; `GET /results?since=n` answers `results` and `lastSequence` (64-bit).
- Modes normal, slow (processed, answered late), failing (503, not processed), duplicate (every event twice), reject (422). The mock code shows the same: in slow mode the request is stored before the late answer, so a retry gets 200 with the same reference.
- `/control/*` is for testers; the app never calls it.
