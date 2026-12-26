(import (scheme base) (mendix))
(add-domain! '(domain Checklists (entities (VersionRights (persistable #f) (attributes (CanEdit Boolean) (CanActivate Boolean) (ShowNext Boolean) (Hint String 500))))))
(grant! 'Checklists.VersionRights '(Checklists.Administrator Checklists.Auditor) 'read-only)
