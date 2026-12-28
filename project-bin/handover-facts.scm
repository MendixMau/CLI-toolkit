;; handover-facts.scm: what a person who takes the app over has to know and the model can tell: every constant with a
;; verdict, the demo users, the start-up flow and the scheduled events. Run by `bin/mendix-constants.sh list` (its header: exit codes, waivers). Reads only.
;; Never prints a constant's value, a configuration's value or a password: EMPTY or SET, the type and the flags.
;; Verdicts, worst first (what to do: skills/learned-constants-and-secrets.md, Step 5):
;;   CLIENT-SECRET a credential (the CLI's own credential-name?, a default it hides as (secret),
;;                 or a default with user:password@ or password= in it) exposed to the browser
;;   EMPTY         no model default: blank wherever the environment cannot set constants (a Free App)
;;   LOCAL-URL     the default names localhost or 127.0.0.1: right on this machine, wrong in every deployed environment
;;   MODEL-SECRET  a credential whose value is the model default: in git, in Team Server, in every copy
;;   SENTINEL      the default is a __NAME__ placeholder: every environment must set it
;;   SET           a default, and no sign of a credential
;; credential-name? is a floor: it knows Key, Secret, Password, Token and the like, and misses a secret called Foo.
;; Producer: this file, through `list`. Consumer: docs/handover.md, read at checkpoint-cutover.md.
;; Field runs (0.9.0-beta, 11.18 models, 2026-12-28): CHANGELOG-HAM.md.
(import (scheme base) (mendix))
(define (hf-text x) (if (string? x) x (datum->string x 'display)))
(define (hf-say . parts) (show (apply string-append (map hf-text parts))))
;; Every configuration counts, whatever its name (Default can be renamed or gone).
(define hf-values
  (apply append (map (lambda (c) (part c 'constantValues))
    (select (settings-part 'ConfigurationSettings) (selector ConfigurationSettings (part configurations))))))
;; "shared": a configuration in the model sets it (that value is in git too); "private": set on one machine only.
(define (hf-local n)
  (let loop ((l hf-values) (found "-"))
    (cond ((null? l) found)
          ((not (eq? (property (car l) 'constant) n)) (loop (cdr l) found))
          ((eq? (car (cadr (caddr (element (car l) 'all)))) 'PrivateValue) (loop (cdr l) "private"))
          (else "shared"))))
;; user:password@ with or without a scheme, any character in the password, and password=, token= and the like. Rather one
;; too many (http://host:8080/@name) than one missed: a waiver line in the register settles that.
(define (hf-credential? d)
  (or (and (regexp-match? "[^ ]:(/[^/ ]|[^/ ])[^ ]*@" d) (not (regexp-match? "^mailto:" d)))
      (regexp-match? "([Pp][Aa][Ss][Ss]([Ww][Oo][Rr]?[Dd])?|[Pp][Ww][Dd]|[Ss][Ee][Cc][Rr][Ee][Tt]|[Tt][Oo][Kk][Ee][Nn]|[Kk][Ee][Yy]|[Ss][Ii][Gg]) *= *[^&; ]" d)))
(define (hf-verdict secret exposed d)  ; d: the default, only tested here, never shown
  (cond ((and exposed secret) "CLIENT-SECRET")
        ((string=? d "") "EMPTY")
        ((regexp-match? "^__[A-Za-z0-9_]+__$" d) "SENTINEL")
        (secret "MODEL-SECRET")
        ((regexp-match? "localhost|127\\.0\\.0\\.1" d) "LOCAL-URL")
        (else "SET")))
(define hf-constants (documents 'Constant))
(hf-say "constants: " (length hf-constants))
(for-each
  (lambda (c)
    (let* ((n (qualified-name c)) (v (constant-view n)) (exposed (property c 'exposedToClient #f)) (d (property c 'defaultValue #f))
           (secret (or (credential-name? (hf-text (property c 'name))) (not (string? (list-ref v 3)))
                       (and (string? d) (hf-credential? d)))))
      (hf-say "constant " n " " (hf-verdict secret exposed (if (string? d) d ""))
              " " (list-ref v 2) " " (if exposed "exposed" "server") " " (hf-local n))))
  hf-constants)
(define hf-s (unit 'ProjectSecurity))
(define hf-users (select hf-s (selector ProjectSecurity (part demoUsers))))
(hf-say "demo-users: " (length hf-users) " " (if (property hf-s 'enableDemoUsers #f) "on" "off"))
(for-each (lambda (u) (hf-say "demo-user " (string-join (map hf-text (property u 'userRoles '())) ",") " " (property u 'userName))) hf-users)
(hf-say "security: " (property hf-s 'securityLevel))
(hf-say "admin: " (property hf-s 'adminUserName))
(define (hf-field k l) (let loop ((l l)) (cond ((null? l) #f) ((and (pair? (car l)) (eq? (caar l) k) (pair? (cdar l))) (cadar l)) (else (loop (cdr l))))))
(hf-say "version: " (or (hf-field 'version (car (apps))) "unknown"))
(hf-say "startup: " (or (hf-field 'afterStartupMicroflow (app-view)) "none"))
(define hf-events (documents 'ScheduledEvent))
(hf-say "events: " (length hf-events) " " (string-join (map (lambda (e) (string-append (hf-text (qualified-name e)) (if (property e 'enabled #f) "" " (off)"))) hf-events) ", "))
(hf-say "end")
