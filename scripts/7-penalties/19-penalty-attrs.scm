(import (scheme base) (mendix))
; Rows 40-42: what the pages need to know. Applied once.
(add-attributes! 'Penalties.PenaltyRights '((NextTitle String 200) (NextText String 500)))
(for-each (lambda (r) (for-each (lambda (a) (change-member-access! 'Penalties.PenaltyRights r a 'read-only)) '(NextTitle NextText))) '(Penalties.TeamLead Penalties.LegalOfficer Penalties.Auditor))
(add-attributes! 'Inspections.InspectionRights '((HasPenalty Boolean (default "false"))))
(for-each (lambda (r) (change-member-access! 'Inspections.InspectionRights r 'HasPenalty 'read-only)) '(Inspections.Inspector Inspections.TeamLead Inspections.LegalOfficer Inspections.Auditor))
