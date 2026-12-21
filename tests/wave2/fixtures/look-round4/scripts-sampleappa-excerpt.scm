(import (scheme base) (mendix))
(create-module! 'Dashboard)
(add-user-role! 'Operator '(System.User Administration.User Core.Operator Packing.Operator OperatorCheck.Operator Approval.Operator Maintenance.Operator Dashboard.User))
(add-domain! '(domain Dashboard
  ))
