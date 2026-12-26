(import (scheme base) (mendix))
(add-attributes! 'Establishments.EstablishmentForm '((Subject String 400)))
(change-member-access! 'Establishments.EstablishmentForm 'Establishments.TeamLead 'Subject 'read-only)
