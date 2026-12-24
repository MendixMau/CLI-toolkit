;; run-settings.scm — makes a Mendix CLI 11.16 project startable by `mendix app run` (run-app before 0.0.11) and (start-app!).
;;
;; WHY (verified 2026-11-05 on Mendix CLI 11.16.0 + Studio Pro 11.16.0 Beta, blank app; re-verified 2026-12-09/10 on
;; CLI 0.0.7-beta with an 11.12 app (sampleappb) and 11.17 apps (sampleappa, scratch app incl. an empty value)):
;;   - the runtime exits 104 "Missing microflow constant definitions" for any app with a constant (the blank app
;;     has two, from FeedbackModule): the launcher's dotted Application.Constants block is not read.
;;   - with constants fixed, it exits 101 "No database type defined": the dotted Database.* keys are not read either.
;; The runtime does read the classic m2ee custom settings of the Default configuration. This script writes them:
;;   MicroflowConstants  JSON of every constant: the Default configuration's value, else the constant's default
;;   DatabaseType        HSQLDB (the built-in database), unless the setting is already there
;;   DatabaseName        default, unless already there
;;   DTAPMode            D, unless already there
;;   SessionTimeout 60000 and ClusterManagerActionInterval 10000, unless already there: a session whose browser died
;;                       (a killed journey run) gives its licence seat back in ~66 s, not 10-15 min (trial cap: 6
;;                       sessions; skills/parallel-journeys.md). An open tab keeps its session alive; an idle one is
;;                       signed out after a minute.
;; These are for the dev runtime only. create-portable-package copies them into the package, and bin/mendix-gate.sh
;; build release strips them there (DTAPMode P, no overrides, no model admin password, the two dev session values
;; above): never hand-edit a package.
;; Re-run it (through MCP apply, then (save!) in its own apply) after ANY constant is added or changed, and
;; after a Marketplace import (modules bring constants). Returns the constant NAMES, never values; the names after
;; secrets-left-empty are secret or private constants whose value this script did not write.
;;
;; Through MCP: send the whole file as the apply script. Through the shell (no server holding the project):
;;   mendix script run App.mpr project-bin/run-settings.scm   (run-scheme before 0.0.11; the file starts with its import, as a
;;   file script must; the MCP server ignores nothing here, so the import line is stripped by bin/row.sh for MCP)
(import (scheme base) (mendix))
(define rs-c (locate (ref (settings-part 'ConfigurationSettings))
                     (selector ConfigurationSettings (part configurations) (where (= name 'Default)))))
(define (rs-escape s)
  (let loop ((cs (string->list s)) (acc '()))
    (cond ((null? cs) (list->string (reverse acc)))
          ((memv (car cs) '(#\" #\\)) (loop (cdr cs) (cons (car cs) (cons #\\ acc))))
          (else (loop (cdr cs) (cons (car cs) acc))))))
(define (rs-config-value n)
  (let loop ((vs (part rs-c 'constantValues)))
    (cond ((null? vs) #f)
          ((eq? (property (car vs) 'constant) n)
           ;; (SharedValue (value "x")); an empty configured value is a bare (SharedValue), which crashed
           ;; the old (cadr (cadr …)) with MML2002 (field round 4, sampleappa). It means "", not the default.
           (let ((sv (cadr (caddr (element (car vs) 'all)))))
             (if (and (pair? (cdr sv)) (pair? (cadr sv))) (cadr (cadr sv)) "")))
          (else (loop (cdr vs))))))
;; A secret's default: constant-view prints (secret), a list, for a constant named or used like a credential (V 0.9.0-beta /
;; 11.18: string->list stopped the whole script on it). A private value reads as a bare (PrivateValue). Neither is copied
;; into this plain-text setting: the key stays, empty, and the result names it. On 0.9 the launcher still gives the app
;; the real value; on an older CLI the person sets it (set-configuration-value!, or in Studio Pro) and re-runs this.
(define (rs-secret? v) (not (string? v)))
(define (rs-private? n)
  (let loop ((vs (part rs-c 'constantValues)))
    (cond ((null? vs) #f)
          ((eq? (property (car vs) 'constant) n) (eq? (car (cadr (caddr (element (car vs) 'all)))) 'PrivateValue))
          (else (loop (cdr vs))))))
(define (rs-default n) (list-ref (constant-view n) 3))
(define (rs-blank? n) (or (rs-private? n) (and (not (rs-config-value n)) (rs-secret? (rs-default n)))))
(define (rs-value n) (if (rs-blank? n) "" (or (rs-config-value n) (rs-default n))))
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
            (if (rs-has? "DTAPMode") '() (list (rs-setting "DTAPMode" "D")))
            (if (rs-has? "SessionTimeout") '() (list (rs-setting "SessionTimeout" "60000")))
            (if (rs-has? "ClusterManagerActionInterval") '() (list (rs-setting "ClusterManagerActionInterval" "10000")))))))
(list 'run-settings 'constants rs-names 'secrets-left-empty (filter rs-blank? rs-names))
