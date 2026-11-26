;; run-settings.scm — makes a Mendix CLI 11.16 project startable by `mendix run-app` and (start-app!).
;;
;; WHY (verified 2026-11-05 on Mendix CLI 11.16.0 + Studio Pro 11.16.0 Beta, blank app; NOT yet re-verified on 11.16.1: no MxBuild 11.16.1 on this Mac, see CLI-11.16.1-DIFF.md; keep running it):
;;   - the runtime exits 104 "Missing microflow constant definitions" for any app with a constant (the blank app
;;     has two, from FeedbackModule): the launcher's dotted Application.Constants block is not read.
;;   - with constants fixed, it exits 101 "No database type defined": the dotted Database.* keys are not read either.
;; The runtime does read the classic m2ee custom settings of the Default configuration. This script writes them:
;;   MicroflowConstants  JSON of every constant: the Default configuration's value, else the constant's default
;;   DatabaseType        HSQLDB (the built-in database), unless the setting is already there
;;   DatabaseName        default, unless already there
;;   DTAPMode            D, unless already there
;; Re-run it (through MCP apply, then (save!) in its own apply) after ANY constant is added or changed, and
;; after a Marketplace import (modules bring constants). Returns the constant NAMES, never values.
;;
;; Through MCP: send the whole file as the apply script. Through the shell (no server holding the project):
;;   mendix run-lisp App.mpr project-bin/run-settings.scm   (the file starts with its import, as a
;;   file script must; the MCP server ignores nothing here, so the import line is stripped by bin/row.sh for MCP)
(import (scheme base) (mendix))
(define rs-c (locate (ref (settings-part 'ConfigurationSettings))
                     (selector ConfigurationSettings (part configurations) (where (= name 'Default)))))
(define (rs-escape s)
  (let loop ((cs (string->list s)) (acc '()))
    (cond ((null? cs) (list->string (reverse acc)))
          ((memv (car cs) '(#\" #\\)) (loop (cdr cs) (cons (car cs) (cons #\\ acc))))
          (else (loop (cdr cs) (cons (car cs) acc))))))
;; A stored value reads (Settings$ConstantValue (constant N) (sharedOrPrivateValue (SharedValue (value "x")))).
;; An EMPTY value is stored as a bare (SharedValue) with no (value ...): that is "" (F-12: the old
;; (cadr (cadr (cadr (caddr d)))) died there with MML2002 cadr ... (SharedValue)). Anything but a SharedValue
;; (a private value lives outside the model) is #f, so the constant's own default is used.
(define (rs-stored d)
  (let* ((sov (assq 'sharedOrPrivateValue (cdr d)))
         (inner (and sov (pair? (cdr sov)) (cadr sov))))
    (if (and (pair? inner) (eq? (car inner) 'SharedValue))
        (let ((v (assq 'value (cdr inner)))) (if (and v (pair? (cdr v))) (cadr v) ""))
        #f)))
(define (rs-config-value n)
  (let loop ((vs (part rs-c 'constantValues)))
    (cond ((null? vs) #f)
          ((eq? (property (car vs) 'constant) n) (rs-stored (element (car vs) 'all)))
          (else (loop (cdr vs))))))
(define (rs-value n) (or (rs-config-value n) (list-ref (constant-view n) 3)))
(define rs-names (map qualified-name (documents 'Constant)))
(define rs-json
  (let loop ((ns rs-names) (acc ""))
    (if (null? ns) (string-append "{" acc "}")
        (loop (cdr ns) (string-append acc (if (string=? acc "") "" ",") "\"" (symbol->string (car ns)) "\":\""
                                      (rs-escape (rs-value (car ns))) "\"")))))
(define rs-old (part rs-c 'customSettings))
(define (rs-has? nm) (let loop ((s rs-old)) (cond ((null? s) #f) ((equal? (property (car s) 'name) nm) #t) (else (loop (cdr s))))))
(define (rs-setting nm v) (list 'Settings$CustomSetting (list 'name nm) (list 'value v)))
(transform! rs-c (lambda (root)
  (with root 'customSettings
    (append (filter (lambda (s) (not (equal? (property s 'name) "MicroflowConstants"))) (part root 'customSettings))
            (list (rs-setting "MicroflowConstants" rs-json))
            (if (rs-has? "DatabaseType") '() (list (rs-setting "DatabaseType" "HSQLDB")))
            (if (rs-has? "DatabaseName") '() (list (rs-setting "DatabaseName" "default")))
            (if (rs-has? "DTAPMode") '() (list (rs-setting "DTAPMode" "D")))))))
(list 'run-settings 'constants rs-names)
