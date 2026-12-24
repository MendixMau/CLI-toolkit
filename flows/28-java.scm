(define jw '(java-action Enforcement.JA_WriteCsv (parameters (File (Object Enforcement.CsvFile)) (Content String) (FileName String)) (returns Boolean)))
(if (exists? 'Enforcement.JA_WriteCsv) (set-java-action! 'Enforcement.JA_WriteCsv jw) (create-java-action! (fld 'Enforcement "Oversight") jw))
