(import (scheme base) (mendix))
;; Row 06: the in-transit filter runs with entity access on and compares with the user's own desk link
(change-member-access! 'LostFound.Staff 'LostFound.Agent 'Staff_Desk 'read-only)
(list (entity-access-view 'LostFound.Staff) (diagnostics 'LostFound 'error))
