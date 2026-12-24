;; Row 09: access corrections found by the first look.
(for-each (lambda (m) (change-member-access! 'Food.UserProfile 'Food.BusinessContact m 'read-only)) '(UserProfile_User))
(for-each (lambda (e)
   (for-each (lambda (r) (revoke! e r)) '(Food.Inspector Food.TeamLead Food.LegalOfficer))
   (grant! e '(Food.Inspector Food.TeamLead Food.LegalOfficer) 'read-only (list 'xpath (if (eq? e 'Food.ChecklistVersion) "[State != 'Draft']" "[Food.ChecklistQuestion_Version/Food.ChecklistVersion/State != 'Draft']"))))
  '(Food.ChecklistVersion Food.ChecklistQuestion))
(diagnostics 'Food 'error)
