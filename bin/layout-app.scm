;; layout-app.scm — Studio Pro's "Auto layout" for the app's own modules, so a HAM-built app looks tidy when a person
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
;; An imported .mpk with no Marketplace mark AND the toggle off cannot be told from an own module: it is laid out and stands
;; in (modules ...), which comes last so the gate prints it.
;;
;; Run (the lead only, on a SAVED model; it is a write, one-writer rule of mendixcli-build-loop.md):
;;   no server holds the project: bin/mendix-gate.sh layout <row> [--domain-models]   (refuses on errors, saves, checks)
;;   MCP: (save!) first, then apply  bin/mendix-gate.sh layout --body [--domain-models]  then, only when its (errors)
;;   list is empty, (save!) in its own apply, then bin/mendix-gate.sh check <row>.
;; Returns (layout-app (flows N) (domain-models N) (errors ((Module n) ...)) (skipped (<reason> <module> ...) ...) (modules ...)).
(import (scheme base) (mendix))
(define la-domain-models @@DOMAIN_MODELS@@)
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
  (apply append (map (lambda (m) (let ((n (length (diagnostics m 'error)))) (if (> n 0) (list (list m n)) '()))) la-own-modules)))
(define la-result (list 'layout-app (list 'flows la-flows) (list 'domain-models la-dms) (list 'errors la-errors) (cons 'skipped la-skipped) (cons 'modules la-own-modules)))
la-result
