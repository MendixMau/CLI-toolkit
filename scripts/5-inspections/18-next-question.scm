(import (scheme base) (mendix))
; The checklist is long on a phone: this button brings the first open question into view.
(create-javascript-action! 'Inspections '(javascript-action JS_NextQuestion (returns Boolean) (platform web)))
(create-microflow! 'Inspections '(nanoflow Inspections.NF_NextQuestion (1 javascript-action Inspections.JS_NextQuestion) (2 end)))
(allow! 'Inspections.NF_NextQuestion '(Inspections.Inspector))
