(import (scheme base) (mendix))
; Row 13: the figures, the export and the form of the daily run.
(add-domain! '(domain Oversight
 (entities
  (CsvExport (attributes (CreatedFor String 100)))
  (DashboardData (persistable #f) (attributes (Planned Integer (default "0")) (InProgress Integer (default "0")) (Submitted Integer (default "0")) (Approved Integer (default "0")) (Closed Integer (default "0")) (Cancelled Integer (default "0")) (OverdueActions Integer (default "0")) (AverageScore String 20) (RatingA Integer (default "0")) (RatingB Integer (default "0")) (RatingC Integer (default "0")) (RatingD Integer (default "0")) (NotRated Integer (default "0")) (PastDue Integer (default "0")) (WaitingSamples Integer (default "0")) (OutstandingAmount Integer (default "0")) (IsAuditor Boolean (default "false"))))
  (ExportForm (persistable #f) (attributes (FromDate DateTime (localize #f)) (ToDate DateTime (localize #f))))
  (DailyRunForm (persistable #f) (attributes (ProcessingDate DateTime (localize #f)) (Done Boolean (default "false")) (DoneFor String 20) (ActionsOverdue Integer (default "0")) (RequestsLapsed Integer (default "0")) (PenaltiesLate Integer (default "0")) (InspectionsPlanned Integer (default "0")))))
 (associations (DashboardData_District Oversight.DashboardData Core.District one-to-many))))
(generalize! 'Oversight.CsvExport 'System.FileDocument)
(grant! 'Oversight.CsvExport '(Oversight.TeamLead Oversight.Auditor) 'read-only '(xpath "[System.owner = '[%CurrentUser%]']"))
(grant! 'Oversight.DashboardData '(Oversight.TeamLead Oversight.Auditor) 'read-only '(members (DashboardData_District read-write)))
(grant! 'Oversight.ExportForm '(Oversight.TeamLead Oversight.Auditor) 'read-write)
(grant! 'Oversight.DailyRunForm 'Oversight.Administrator 'read-only '(members (ProcessingDate read-write)))
(layout-domain-model! 'Oversight)
