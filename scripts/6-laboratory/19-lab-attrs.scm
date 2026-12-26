(import (scheme base) (mendix))
; Rows 35-37: page rights, the answer of the laboratory in memory, and the Java actions.
(add-attributes! 'Laboratory.SampleRights '((NextTitle String 200) (NextText String 500) (CanSynchronise Boolean (default "false")) (IsBusy Boolean (default "false"))))
(for-each (lambda (r) (for-each (lambda (a) (change-member-access! 'Laboratory.SampleRights r a 'read-only)) '(NextTitle NextText CanSynchronise IsBusy))) '(Laboratory.Inspector Laboratory.TeamLead Laboratory.LegalOfficer Laboratory.Auditor))
(add-domain! '(domain Laboratory (entities
  (LabAnswer (persistable #f) (attributes (HttpStatus Integer) (Body String unlimited) (Readable Boolean (default "false")) (Reference String 100) (Message String 500) (LastSequence Long)))
  (LabItem (persistable #f) (attributes (EventId String unlimited) (RequestId String unlimited) (Result String unlimited) (MeasuredValue String unlimited) (LimitValue String unlimited) (Unit String unlimited) (Problem String unlimited)))
  (SyncResult (persistable #f) (attributes (Failed Boolean (default "false")) (Message String 1000))))))
(create-java-action! 'Laboratory '(java-action Laboratory.LabRequest (parameters (Method String) (Url String) (Body String) (Answer (Object Laboratory.LabAnswer))) (returns Boolean)))
(create-java-action! 'Laboratory '(java-action Laboratory.JsonText (parameters (Value String)) (returns String)))
(create-java-action! 'Laboratory '(java-action Laboratory.NewRequestId (returns String)))
(create-java-action! 'Laboratory '(java-action Laboratory.ReadSampleAnswer (parameters (Answer (Object Laboratory.LabAnswer))) (returns Boolean)))
(create-java-action! 'Laboratory '(java-action Laboratory.ReadResults (parameters (Answer (Object Laboratory.LabAnswer))) (returns (List Laboratory.LabItem))))
(create-java-action! 'Core '(java-action Core.CommitNow (returns Boolean)))
