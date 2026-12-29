;; layout-app.scm — Studio Pro's "Auto layout" for the app's own modules (or the flows of one module, the gate's --changed), so a HAM-built app looks tidy when a person
;; opens it in Studio Pro. Mendix CLI 0.0.7-beta procedures (check with (describe 'layout-microflow!)):
;;   layout-microflow!     every microflow, nanoflow and rule: main path left to right, branches and error handlers on
;;                         lines below, loops sized to their body. Idempotent: always run.
;;   layout-domain-model!  entities on a grid, associated ones side by side. NOT idempotent and it moves entities a
;;                         person may have placed: only when @@DOMAIN_MODELS@@ is #t (bin/mendix-gate.sh layout --domain-models).
;; The app's own modules only. One refused write ends the whole run (the CLI has no exception handling), so what is not the
;; app's own or refuses is left out beforehand, and every module left out is NAMED in (skipped (<reason> <module> ...) ...):
;;   system       System
;;   marketplace  fromAppStore: the write is refused, or its next update would undo it
;;   imported     "Imported module" is on in its settings and it has no Marketplace mark: an .mpk imported from the command
;;                line (MML5008). Your own module in this list? Turn the toggle off, after asking the person
;;   protected    no settings in the app: a .mxmodule archive, always refused (MML5008)
;; (define la-only ...): #f lays out every flow; a list of names only those (the gate's --changed).
;; An imported .mpk with no Marketplace mark AND the toggle off cannot be told from an own module: it is laid out and stands
;; in (modules ...), which comes last so the gate prints it.
;;
;; Run (the lead only, on a SAVED model; it is a write, one-writer rule of mendixcli-build-loop.md):
;;   no server holds the project: bin/mendix-gate.sh layout <row> [--domain-models]   (refuses on errors, saves, checks)
;;   MCP: (save!) first, then apply  bin/mendix-gate.sh layout --body [--domain-models]  then, only when its (errors)
;;   list is empty, (save!) in its own apply, then bin/mendix-gate.sh check <row>.
;;   MCP: an app of more than some 700 flows needs a higher fuel limit on that apply (the gate sets its own).
;; The CLI's layout leaves two faults, and la-tidy! takes them out right after it, in positions and lines only:
;;   the parameter row   parameters stand 60 units apart whatever their names, so one label runs over the next, or into a
;;                       note. What touches its left neighbour moves right, just far enough
;;   an empty branch     a decision with steps on one side and nothing on the other: both lines are drawn straight, one over
;;                       the other and through the steps. The empty one goes over the top, higher when it spans another
;; Not solved: an empty branch past a loop or close under a parameter's label, a branch from a lower row through a step or
;; label, two or more empty branches of one decision (they share one line), a long return expression beside its end event. Label widths are estimates (5.5 units a character, measured in
;; Studio Pro 10.24 by the old toolkit). A re-run gives the same places, so it is still "no change".
;; Returns (layout-app (flows N) (domain-models N) (errors ((Module n) ...)) (skipped (<reason> <module> ...) ...) (modules ...)).
(import (scheme base) (mendix))
(define la-domain-models @@DOMAIN_MODELS@@)
(define la-only '@@FLOWS@@)
(define (la-skip-reason m)
  (let ((settings (property m 'moduleSettings #f)))
    (cond ((eq? (qualified-name m) 'System) 'system)
          ((property m 'fromAppStore) 'marketplace)
          ((not settings) 'protected)
          ((eq? (property settings 'importState #f) 'Imported) 'imported)
          (else #f))))
(define la-own-modules (map qualified-name (filter (lambda (m) (not (la-skip-reason m))) (modules))))
(define la-skipped
  (filter (lambda (group) (pair? (cdr group)))
    (map (lambda (reason) (cons reason (map qualified-name (filter (lambda (m) (eq? (la-skip-reason m) reason)) (modules)))))
      '(imported protected marketplace system))))
;; la-tidy!: an object is (ref . type); its box is (ref type x y w h label-width), read when it is needed, since all flows
;; together may take 1,000,000 steps. A loop's own objects count from the loop's top left corner.
(define (la-objects refs) (map (lambda (ref) (cons ref (car (element ref)))) refs))
(define (la-of objects types) (filter (lambda (o) (memq (cdr o) types)) objects))
(define (la-label-width param)   ; the longer of the two lines under a parameter: its name, its type
  (let* ((t (car (part param 'variableType))) (entity (lambda () (property (ref (property t 'entity) 'Entity) 'name)))
         (type (case (car (element t))
                 ((ObjectType DataTypes$ObjectType) (entity))
                 ((ListType DataTypes$ListType) (string-append "List of " (entity)))
                 ((EnumerationType DataTypes$EnumerationType) (property (ref (property t 'enumeration) 'Enumeration) 'name))
                 ((DateTimeType DataTypes$DateTimeType) "Date and time")
                 (else "Decimal"))))   ; the other type names are as short
    (+ 4 (exact (ceiling (* 11/2 (max (string-length (property param 'name)) (string-length type))))))))
(define (la-box o)
  (let* ((data (cdr (element (car o)))) (at (assq 'relativeMiddlePoint data)) (size (assq 'size data)))
    (list (car o) (cdr o) (cadr at) (caddr at) (cadr size) (caddr size) (if (eq? (cdr o) 'MicroflowParameterObject) (la-label-width (car o)) 0))))
(define (la-x b) (list-ref b 2))
(define (la-y b) (list-ref b 3))
(define (la-half b) (quotient (+ 1 (max (list-ref b 4) (list-ref b 6))) 2))
(define (la-top b) (- (la-y b) (quotient (list-ref b 5) 2)))
(define (la-bottom b) (+ (la-y b) (quotient (list-ref b 5) 2) (if (memq (cadr b) '(MicroflowParameterObject ActionActivity)) 42 0)))
(define (la-insert b l) (if (or (null? l) (< (la-x b) (la-x (car l)))) (cons b l) (cons (car l) (la-insert b (cdr l)))))
(define (la-sort l) (let loop ((l l) (done '())) (if (null? l) done (loop (cdr l) (la-insert (car l) done)))))
(define (la-tidy-row! objects)
  (let* ((row (la-of objects '(MicroflowParameterObject Annotation Microflows$Annotation))) (params (map la-box (la-of row '(MicroflowParameterObject))))
         (notes (if (null? params) '() (filter (lambda (b) (< (abs (- (la-y b) (la-y (car params)))) 60)) (map la-box (la-of row '(Annotation Microflows$Annotation)))))))
    (let loop ((row (la-sort (append params notes))) (right #f))
      (if (pair? row)
        (let* ((b (car row)) (x (if right (max (la-x b) (+ right 10 (la-half b))) (la-x b))))
          (if (> x (la-x b)) (set-properties! (car b) (list (list 'relativeMiddlePoint x (la-y b)))))
          (loop (cdr row) (+ x (la-half b))))))))
(define (la-tidy-lines! objects flows top)   ; top: the upper edge of the loop the objects are in, or #f
  (let* ((marks (la-of objects '(ExclusiveSplit InheritanceSplit ExclusiveMerge LoopedActivity)))
         (splits (la-of marks '(ExclusiveSplit InheritanceSplit))) (merges (if (null? splits) '() (la-of marks '(ExclusiveMerge))))
         (straight (lambda (f)   ; (flow split merge) of a line from a split's right side to a merge's left side on one height
           (let ((a (assoc (property f 'origin) splits)))
             (and a (eqv? (property f 'originConnectionIndex) 1) (eqv? (property f 'destinationConnectionIndex) 3)
                  (let ((b (assoc (property f 'destination) merges)))
                    (and b (let ((a (la-box a)) (b (la-box b))) (and (= (la-y a) (la-y b)) (list f a b)))))))))
         (lines (if (null? merges) '() (filter-map straight flows)))
         (boxes (if (null? lines) '() (map la-box objects)))
         (between? (lambda (b l) (and (= (la-y b) (la-y (cadr l))) (< (la-x (cadr l)) (la-x b) (la-x (caddr l))))))
         (over (filter (lambda (l) (any (lambda (b) (between? b l)) boxes)) lines))
         (spans? (lambda (l m) (and (not (eq? l m)) (= (la-y (cadr l)) (la-y (cadr m))) (<= (la-x (cadr l)) (la-x (cadr m))) (<= (la-x (caddr m)) (la-x (caddr l)))))))
    (for-each
      (lambda (l)   ; the curve's highest point is 3/4 of the pull; it must stay clear of what stands above, or reaches higher (a loop), and inside its own loop
        (let* ((a (cadr l)) (b (caddr l)) (pull (+ 36 (* 20 (length (filter (lambda (m) (spans? l m)) over))))) (peak (- (la-top a) (* 3/4 pull)))
               (in-the-way? (lambda (o) (and (< (la-top o) (la-top a)) (> (la-bottom o) peak) (< (- (la-x o) (la-half o)) (la-x b)) (> (+ (la-x o) (la-half o)) (la-x a))))))
          (if (and (or (not top) (> peak top)) (not (any in-the-way? boxes)))
              (begin (set-properties! (car l) '((originConnectionIndex 0) (destinationConnectionIndex 0)))
                     (set-properties! (car (part (car l) 'line)) (list (list 'originControlVector 0 (- pull)) (list 'destinationControlVector 0 (- pull))))))))
      over)
    (for-each
      (lambda (loop) (la-tidy-lines! (la-objects (part (car (part (car loop) 'objectCollection)) 'objects)) flows 0))
      (la-of marks '(LoopedActivity)))))
(define (la-tidy! flow)
  (let ((objects (la-objects (microflow-objects flow))))
    (la-tidy-row! objects)
    (la-tidy-lines! objects (part flow 'flows) #f)))
(define la-flows 0)
(define la-dms 0)
(for-each
  (lambda (m)
    (for-each
      (lambda (kind)
        (for-each (lambda (f) (layout-microflow! f) (la-tidy! f) (set! la-flows (+ la-flows 1)))
          (if la-only (filter (lambda (f) (memq (qualified-name f) la-only)) (documents kind m)) (documents kind m))))
      '(Microflows$Microflow Microflows$Nanoflow Microflows$Rule))
    (if la-domain-models
        (begin (layout-domain-model! (unit 'DomainModel m)) (set! la-dms (+ la-dms 1)))))
  la-own-modules)
(define la-errors
  (apply append (map (lambda (m) (let ((n (length (diagnostics (ref m 'Module) 'error)))) (if (> n 0) (list (list m n)) '()))) la-own-modules)))
(define la-result (list 'layout-app (list 'flows la-flows) (list 'domain-models la-dms) (list 'errors la-errors) (cons 'skipped la-skipped) (cons 'modules la-own-modules)))
la-result
