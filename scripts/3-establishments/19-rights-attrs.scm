(import (scheme base) (mendix))
; What the page may offer; every action checks again itself.
(add-domain! '(domain Establishments (entities (EstablishmentRights (persistable #f) (attributes (CanEdit Boolean) (CanPlan Boolean) (CanDeclare Boolean) (CanLink Boolean) (Overdue Boolean) (Hint String 300))))))
(grant! 'Establishments.EstablishmentRights '(Establishments.Inspector Establishments.TeamLead Establishments.LegalOfficer Establishments.Auditor Establishments.Administrator) 'read-only)
