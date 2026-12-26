(import (scheme base) (mendix))
; Row 45: the Java action that writes the CSV file (BR-46, BR-47). Applied once.
(create-java-action! 'Oversight '(java-action Oversight.WriteInspectionCsv (parameters (Export (Object Oversight.CsvExport)) (Inspections (List Inspections.Inspection)) (FileName String)) (returns Boolean)))
