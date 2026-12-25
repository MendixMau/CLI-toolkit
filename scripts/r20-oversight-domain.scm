(import (scheme base) (mendix))
;; row r20-oversight-domain: helper objects, export file, demo constants, creator of a penalty
(define (fold-to m f)
  (let walk ((parts (string-split f "/")) (path "") (at m))
    (if (null? parts) at
        (let ((next (if (string=? path "") (car parts) (string-append path "/" (car parts)))))
          (walk (cdr parts) next
                (if (member next (folders m)) (folder m next) (create-folder! at (car parts))))))))
(add-domain! '(domain Oversight (entities
 (CsvFile (generalization System.FileDocument))
 (ExportForm (attributes (DateFrom DateTime (localize #f)) (DateTo DateTime (localize #f)) (ErrorText String unlimited)) (persistable #f))
 (ProcessingRun (attributes (ProcessingDate DateTime (localize #f)) (ErrorText String unlimited) (HasRun Boolean (default "false")) (ResultText String 200) (OverdueCount Integer (default "0")) (LapsedCount Integer (default "0")) (LateCount Integer (default "0")) (PlannedCount Integer (default "0"))) (persistable #f))
 (DashboardFigures (attributes (Planned Integer (default "0")) (InProgress Integer (default "0")) (Submitted Integer (default "0")) (Approved Integer (default "0")) (Closed Integer (default "0")) (Cancelled Integer (default "0")) (RatingA Integer (default "0")) (RatingB Integer (default "0")) (RatingC Integer (default "0")) (RatingD Integer (default "0")) (NotRated Integer (default "0")) (OverdueActions Integer (default "0")) (PastDue Integer (default "0")) (WaitingSamples Integer (default "0")) (TotalDue Integer (default "0")) (ScoreCount Integer (default "0")) (ScoreSum Decimal) (AverageText String 20) (IsAuditor Boolean (default "false")) (Scope String 200)) (persistable #f)))
 (associations (CsvFile_Owner Oversight.CsvFile System.User) (DashboardFigures_District Oversight.DashboardFigures Core.District))))
(grant! 'Oversight.CsvFile '(Oversight.TeamLead Oversight.Auditor) 'read-only '(xpath "[Oversight.CsvFile_Owner = '[%CurrentUser%]']"))
(grant! 'Oversight.ExportForm '(Oversight.TeamLead Oversight.Auditor) 'read-write)
(grant! 'Oversight.ProcessingRun 'Oversight.Administrator 'read-write)
(grant! 'Oversight.DashboardFigures '(Oversight.TeamLead Oversight.Auditor) 'read-only '(members (DashboardFigures_District read-write)))
(create-java-action! (fold-to 'Oversight "Export") '(java-action Oversight.WriteTextFile (parameters (target (Object System.FileDocument)) (fileName String) (content String)) (returns Boolean)))
(create-constant! (fold-to 'Oversight "DemoData") 'DemoMode 'Boolean "false")
(create-constant! (fold-to 'Oversight "DemoData") 'DemoPassword 'String "")
(add-association! 'Inspections.Penalty 'Core.AppUser 'Penalty_Creator)
(change-member-access! 'Inspections.Penalty 'Inspections.LegalOfficer 'Penalty_Creator 'read-only)
