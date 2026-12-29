;; per flow: x and y of its parameters and notes, then every line that does not run straight from a right side to a left side
(import (scheme base) (mendix))
(map (lambda (f)
       (list f
         (filter-map (lambda (o) (and (memq (car (element o)) '(MicroflowParameterObject Microflows$Annotation)) (cdr (assq 'relativeMiddlePoint (cdr (element o))))))
                     (microflow-objects f))
         (filter-map (lambda (l) (and (eqv? (property l 'originConnectionIndex) 0)
                                      (list (property l 'originConnectionIndex) (property l 'destinationConnectionIndex) (cdr (element (car (part l 'line)))))))
                     (part (ref f) 'flows))))
     '(MyFirstModule.ACT_Order_Check MyFirstModule.SUB_Lines_Count MyFirstModule.SUB_Amount_Limit User.SUB_Sum))
