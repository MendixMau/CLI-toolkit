(import (scheme base) (mendix))
; Row 09: checklist versions and their questions.
(add-domain! '(domain Checklists
 (entities
  (ChecklistVersion (attributes (VersionNumber Integer) (State Enumeration Checklists.VersionState) (ActivatedOn DateTime (localize #f))))
  (Question (attributes (Code String 200) (QuestionText String 200) (Severity Enumeration Core.Severity) (Points Integer) (SortOrder Integer) (Revision Integer (default "0"))))
  (QuestionForm (persistable #f) (attributes (Code String 200) (QuestionText String 200) (Severity Enumeration Core.Severity) (Points Integer) (SortOrder Integer) (Revision Integer (default "0")) (IsNew Boolean (default "true")))))
 (associations
  (ChecklistVersion_LastEditedBy Checklists.ChecklistVersion Core.Profile one-to-many)
  (ChecklistVersion_ActivatedBy Checklists.ChecklistVersion Core.Profile one-to-many)
  (Question_ChecklistVersion Checklists.Question Checklists.ChecklistVersion one-to-many)
  (QuestionForm_Question Checklists.QuestionForm Checklists.Question one-to-many)
  (QuestionForm_ChecklistVersion Checklists.QuestionForm Checklists.ChecklistVersion one-to-many))
 (enumerations (VersionState Draft Active Retired))))
(change-association! 'Checklists.Question_ChecklistVersion '(child-delete-behavior delete-me-and-references))
(add-index! 'Checklists.ChecklistVersion 'State)
(add-index! 'Checklists.ChecklistVersion '(VersionNumber descending))
(add-index! 'Checklists.Question 'SortOrder)
(add-validation-rule! 'Checklists.ChecklistVersion 'VersionNumber 'unique "This version exists.")
(define readers '(Checklists.Auditor Checklists.Administrator))
(grant! 'Checklists.ChecklistVersion readers 'read-only)
(grant! 'Checklists.Question readers 'read-only)
(grant! 'Checklists.QuestionForm 'Checklists.Administrator 'read-write '(members (Revision read-only) (IsNew read-only) (QuestionForm_Question read-only) (QuestionForm_ChecklistVersion read-only)))
(layout-domain-model! 'Checklists)
