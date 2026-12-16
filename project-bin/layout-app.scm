;; layout-app.scm — Studio Pro's "Auto layout" for the app's own modules, so a HAM-built app looks tidy when a person
;; opens it in Studio Pro. Mendix CLI 0.0.7-beta procedures (check with (describe 'layout-microflow!)):
;;   layout-microflow!     every microflow, nanoflow and rule: main path left to right, branches and error handlers on
;;                         lines below, loops sized to their body. Idempotent: always run.
;;   layout-domain-model!  entities on a grid, associated ones side by side. NOT idempotent and it moves entities a
;;                         person may have placed: only when @@DOMAIN_MODELS@@ is #t (bin/mendix-gate.sh layout --domain-models).
;; The app's own modules only (not fromAppStore, not System), as in ui-starter.scm: a Marketplace module refuses the
;; write (MML5002 on FeedbackModule, field run pr-lean2 2026-12-16) and its next update would undo it anyway.
;;
;; Run (the lead only, on a SAVED model; it is a write, one-writer rule of mendixcli-build-loop.md):
;;   no server holds the project: bin/mendix-gate.sh layout <row> [--domain-models]   (refuses on errors, saves, checks)
;;   MCP: (save!) first, then apply  bin/mendix-gate.sh layout --body [--domain-models]  then, only when its (errors)
;;   list is empty, (save!) in its own apply, then bin/mendix-gate.sh check <row>.
;; Returns (layout-app (modules ...) (flows N) (domain-models N) (errors ((Module n) ...))).
(import (scheme base) (mendix))
(define la-domain-models @@DOMAIN_MODELS@@)
(define la-own-modules
  (map qualified-name (filter (lambda (m) (and (not (property m 'fromAppStore)) (not (eq? (qualified-name m) 'System)))) (modules))))
(define la-flows 0)
(define la-dms 0)
(for-each
  (lambda (m)
    (for-each
      (lambda (kind)
        (for-each (lambda (f) (layout-microflow! f) (set! la-flows (+ la-flows 1))) (documents kind m)))
      '(Microflows$Microflow Microflows$Nanoflow Microflows$Rule))
    (if la-domain-models
        (begin (layout-domain-model! (unit 'DomainModel m)) (set! la-dms (+ la-dms 1)))))
  la-own-modules)
(define la-errors
  (apply append (map (lambda (m) (let ((n (length (diagnostics-of m 'error)))) (if (> n 0) (list (list m n)) '()))) la-own-modules)))
(define la-result (list 'layout-app (cons 'modules la-own-modules) (list 'flows la-flows) (list 'domain-models la-dms) (list 'errors la-errors)))
la-result
