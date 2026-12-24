;; Row 10: every date and time is shown and entered in UTC, whatever the time zone of the browser (run contract).
(for-each (lambda (a) (change-attribute! (car a) (cdr a)))
  '((Food.Sample.TakenAt TakenAt DateTime (localize #f)) (Food.Sample.HandedInAt HandedInAt DateTime (localize #f)) (Food.SampleForm.TakenAt TakenAt DateTime (localize #f))
    (Food.Inspection.SubmittedAt SubmittedAt DateTime (localize #f)) (Food.LabLogLine.LoggedAt LoggedAt DateTime (localize #f)) (Food.AuditLine.LoggedAt LoggedAt DateTime (localize #f))))
(list (entity-view 'Food.Sample) (diagnostics 'Food 'error))
