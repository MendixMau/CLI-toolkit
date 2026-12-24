;; Fix: the import failed at run time, the proxy class of System.FileDocument does not exist there
(remove-element! 'Weblogs.ParseOpml)
(create-java-action! 'Weblogs '(java-action Weblogs.ParseOpml (parameters (File (Object Weblogs.OpmlFile))) (returns (List Weblogs.OpmlLink))))
(transform! 'Weblogs.ParseOpml (lambda (a) (with a 'documentation "Flattens the outlines of an OPML file of any depth; an import mapping has a fixed depth.")))
(errors 'Weblogs)
