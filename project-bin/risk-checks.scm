;; risk-checks.scm: two risks the CLI's own checks say nothing about, read from the saved model. Run by `bin/mendix-gate.sh
;; risk-checks` (its header says when, and what docs/progress/risk-checks.txt holds). Reads only. Rules SEC014 and UX001 of the
;; older toolkit, written new for the Mendix CLI. Report only: a finding is a question for a person, never a red gate.
;;
;; 1. outside roles (SEC014): what a user role of people outside the organisation may change. Its rights are the rules of all its
;;    module roles on the stored entities of the app's own modules. OUTSIDE WRITE is one of:
;;      every row       write on a member, or delete, in a rule without an XPath: the client API then changes any row
;;      its own rows    write inside an XPath, on a member that a microflow should own: a state enumeration (Status, State,
;;                      Result, Stage, Phase), who or when (...By, ...At), or the association the XPath itself filters on.
;;                      The field case: a partner role with write on its own records could approve itself.
;;    Who is outside: the anonymous role, read from the project security, is certain. Any other role: the line `Outside roles:`
;;    in PROJECT.md decides. Without that line it is a guess, printed as one: the role sees only its own rows (an XPath with
;;    CurrentUser) on 85% or more of the entities it reads, where another role sees every row; or its name says so. No role
;;    found is NOT JUDGED, never "none".
;;    Not seen: what a flow or a published service does for the role (a flow skips these rules); whether an XPath is a good one;
;;    a state kept as Boolean or String; a date named like ApprovalDate; a second association to a user that the XPath leaves out.
;; 2. delete buttons (UX001): every button, clickable container and widget action on a page, snippet or layout of an own module
;;    that deletes a stored object, itself or through its flow and the flows that one calls, and asks nothing. Asked counts as:
;;    the question setting of the button; a nanoflow that asks and reads the answer before it deletes (a JavaScript action with
;;    Confirm in its name); a page that exists for the question, or a part of one that only shows then (a way out, no list, at
;;    most one input, and a text that asks or a title like the button). The last one is a guess: listed, and
;;    its pages are named in the short output of lint and build too.
;;    A flow counts when it deletes the object the click handed over (followed into called flows and loops), when it creates,
;;    changes and commits nothing, so deleting is all it does, or when a name, caption or red button says delete. LOOK AT is
;;    weaker: the flow deletes as part of something else (a Save that replaces lines; an import that deletes the file uploaded
;;    on that page), or only its name says final (Approve, Reject, Submit ...).
;;    Left out: objects that live in memory only, and objects the same flow made.
;;    Not seen: a delete in Java, a called service, a workflow or an entity event handler; which answer deletes; menu items.
;; A finding: an XPath on the rule, or the member read-only and a microflow that sets it; a question on the button (row "a
;; confirmation on a button" of mendixcli-traps.md) or a nanoflow that asks. Or a person accepts it: `YYYY-MM-DD ACCEPTED-RISK:
;; SEC014 <role> on <entity> <why>` (UX001 <Page.button>) in docs/progress/DECISIONS.md. The finding stays in the list.
;; CI never runs this script: it has no Mendix CLI, and the tests read captured output. After a change here, run it on an app made
;; with tests/wave2/fixtures/risk-checks/sample.scm of the toolkit and capture again (CAPTURE.md beside it says how).
;; Field runs (0.9.0-beta, 2026-12-28): CHANGELOG-HAM.md.
(import (scheme base) (mendix))
(define rk-said "")  ; bin/mendix-gate.sh fills in the names after `Outside roles:` of PROJECT.md
(define (rk-own? m)  ; as model-checks.scm: not System, Marketplace, imported or protected
  (let ((s (property m 'moduleSettings #f)))
    (and s (not (eq? (qualified-name m) 'System)) (not (property m 'fromAppStore)) (not (eq? (property s 'importState #f) 'Imported)))))
(define rk-modules (filter rk-own? (modules)))
(define rk-not-read (map qualified-name (filter (lambda (m) (not (or (rk-own? m) (eq? (qualified-name m) 'System) (property m 'fromAppStore)))) (modules))))
(define (rk-any? f l) (and (pair? l) (or (f (car l)) (rk-any? f (cdr l)))))
(define (rk-flat f l) (apply append (map f l)))
(define (rk-uniq l) (let loop ((l l) (out '())) (if (null? l) (reverse out) (loop (cdr l) (if (member (car l) out) out (cons (car l) out))))))
(define (rk-text x) (if (string? x) x (datum->string x 'display)))
(define (rk-say . parts) (show (regexp-replace "[\r\n]+" (apply string-append (map rk-text parts)) " ")))
(define (rk-list l) (string-join (map rk-text l) ", "))
(define (rk-bare x) (regexp-replace "^.*\\." (rk-text x) ""))
(define (rk-has? re x) (regexp-match? re (rk-text x)))

;; --- 1. outside roles
(define rk-sec (car (documents 'ProjectSecurity)))
(define rk-users (map (lambda (u) (list (rk-text (property u 'name)) (property u 'moduleRoles '()) (property u 'manageAllRoles #f))) (part rk-sec 'userRoles)))
(define rk-guest (and (property rk-sec 'enableGuestAccess #f) (rk-text (property rk-sec 'guestUserRoleName ""))))
(define (rk-members r right) (rk-flat (lambda (a) (if (memq (property a 'accessRights 'None) right) (list (or (property a 'attribute #f) (property a 'association #f))) '())) (part r 'memberAccesses)))
(define rk-entities  ; (entity ((module-roles xpath delete readable? written members) ...)); external and view entities have a source
  (rk-flat (lambda (m) (rk-flat (lambda (e) (if (pair? (part e 'source)) '() (list (list e (map (lambda (r)
      (list (property r 'moduleRoles '()) (property r 'xPathConstraint "") (property r 'allowDelete #f)
            (pair? (rk-members r '(ReadOnly ReadWrite))) (filter (lambda (x) x) (rk-members r '(ReadWrite))) (length (part r 'memberAccesses)))) (part e 'accessRules))))))
    (persistable-entities m))) rk-modules))
(define (rk-rules u e) (filter (lambda (r) (rk-any? (lambda (x) (memq x (cadr u))) (car r))) (cadr e)))
(define (rk-sees u e)  ; all, own, some (an XPath without the user) or #f
  (let ((l (filter (lambda (r) (list-ref r 3)) (rk-rules u e))))
    (cond ((null? l) #f) ((rk-any? (lambda (r) (string=? (cadr r) "")) l) 'all) ((rk-any? (lambda (r) (rk-has? "CurrentUser" (cadr r))) l) 'own) (else 'some))))
(define rk-names  ; the names after `Outside roles:`; "none" is an answer too
  (filter (lambda (s) (not (string=? s ""))) (map (lambda (s) (regexp-replace "^ +| +$" s "")) (string-split rk-said ","))))
(define rk-none? (and (= (length rk-names) 1) (rk-has? "^[Nn]one$" (car rk-names))))
(define (rk-by-name? n) (and (rk-has? "(Anonymous|Guest|Visitor|Public|External|Customer|Client|Partner|Supplier|Vendor|Dealer|Portal|Citizen|Applicant|Patient|Student|Tenant|Subscriber|Contact)($|[^a-z])" n) (not (rk-has? "(Manager|Admin|Administrator|Officer|Agent|Clerk|Lead|Api|API)" n))))
(define (rk-by-rows u)  ; "sees only its own rows on 9 of 12 entities it reads", or #f
  (let* ((seen (filter (lambda (p) (cdr p)) (map (lambda (e) (cons e (rk-sees u e))) rk-entities)))
         (own (filter (lambda (p) (and (eq? (cdr p) 'own) (rk-any? (lambda (o) (eq? (rk-sees o (car p)) 'all)) rk-users))) seen)))
    (and (pair? own) (>= (* 100 (length own)) (* 85 (length seen)))
         (string-append "sees only its own rows on " (rk-text (length own)) " of the " (rk-text (length seen)) " entities it reads, where another role sees all"))))
(define (rk-why u)
  (cond ((and rk-guest (string=? (car u) rk-guest)) "anonymous visitors, from the project security")
        ((pair? rk-names) (and (not rk-none?) (member (car u) rk-names) "named in PROJECT.md"))
        ((caddr u) #f)
        ((rk-by-rows u) => (lambda (t) (string-append "a guess: it " t)))
        ((rk-by-name? (car u)) "a guess, by its name")
        (else #f)))
(define rk-outside (rk-flat (lambda (u) (let ((w (rk-why u))) (if w (list (list u w)) '()))) rk-users))
(define (rk-controlled e m xpath)  ; why a microflow should own this member, or #f
  (let* ((n (rk-bare m)) (a (filter (lambda (a) (eq? (qualified-name a) m)) (rk-flat (lambda (g) (part g 'attributes)) (cons (car e) (generalizations (car e)))))))
    (cond ((and (pair? a) (rk-has? "(Status|State|Result|Stage|Phase)$" n) (eq? (element-type (property (car a) 'type)) 'EnumerationAttributeType)) "state")
          ((and (pair? a) (rk-has? "[a-z0-9_](At|By)$" n)) "who or when")
          ((and (null? a) (rk-has? (string-append "(^|[^A-Za-z0-9_])" n "($|[^A-Za-z0-9_])") xpath)) "whose it is")
          (else #f))))
(define (rk-short l) (if (> (length l) 6) (string-append (rk-list (map rk-bare (take l 6))) " and " (rk-text (- (length l) 6)) " more") (rk-list (map rk-bare l))))
(define (rk-write-findings o e)
  (let* ((rules (rk-rules (car o) e)) (open (filter (lambda (r) (string=? (cadr r) "")) rules)) (shut (filter (lambda (r) (not (string=? (cadr r) ""))) rules))
         (all (rk-uniq (rk-flat (lambda (r) (list-ref r 4)) open)))
         (total (if (null? rules) 0 (list-ref (car rules) 5)))
         (own (rk-uniq (rk-flat (lambda (r) (rk-flat (lambda (m) (let ((w (and (not (memq m all)) (rk-controlled e m (cadr r))))) (if w (list (string-append (rk-bare m) " (" w ")")) '()))) (list-ref r 4))) shut)))
         (parts (append (if (null? all) '() (list (string-append "write on every row, no XPath: " (rk-text (length all)) " of " (rk-text total) " members (" (rk-short all) ")")))
                        (if (rk-any? caddr open) '("delete on every row, no XPath") '())
                        (if (null? own) '() (list (string-append "write on the rows its XPath allows, on what a microflow should own: " (rk-list own)))))))
    (if (null? parts) '() (list (list (car (car o)) (qualified-name (car e)) (string-join parts "; "))))))
(define rk-writes (rk-flat (lambda (o) (rk-flat (lambda (e) (rk-write-findings o e)) rk-entities)) rk-outside))
(define rk-rest (filter (lambda (n) (not (assoc n (map car rk-outside)))) (map car rk-users)))
(cond ((null? rk-entities) (rk-say "outside roles: NOT JUDGED no stored entity in the app's own modules"))
      ((and (null? rk-outside) rk-none?) (rk-say "outside roles: COMPUTED 0 of 0 outside user roles: PROJECT.md says none, and anonymous access is off"))
      ((null? rk-outside) (rk-say "outside roles: NOT JUDGED no anonymous access" (if (pair? rk-names) ", and no user role with a name from PROJECT.md" ", and no role that looks like an outsider") ". Ask, then write in PROJECT.md: Outside roles: <names>, or none"))
      (else (rk-say "outside roles: COMPUTED " (length (rk-uniq (map car rk-writes))) " of " (length rk-outside) " outside user roles may change what they should not: " (length rk-writes) " findings on " (length rk-entities) " stored entities")))
(for-each (lambda (w) (rk-say "  OUTSIDE WRITE " (car w) " on " (cadr w) ": " (caddr w))) rk-writes)
(for-each (lambda (o) (rk-say "  outside: " (car (car o)) " (" (cadr o) ")")) rk-outside)
(for-each (lambda (n) (if (not (or rk-none? (assoc n rk-users))) (rk-say "  not a user role of this app: " n " (PROJECT.md, Outside roles)"))) rk-names)
(if (pair? rk-rest) (rk-say "  taken as inside" (if (null? rk-names) ", nobody confirmed it" "") ": " (rk-list rk-rest)))
(if (not (eq? (property rk-sec 'securityLevel) 'CheckEverything)) (rk-say "  the security level is not Production: the running app applies none of these rules, so every user may change everything"))

;; --- 2. delete buttons
(define rk-stored (rk-flat (lambda (m) (map qualified-name (persistable-entities m))) (modules)))
(define rk-flow-refs (map (lambda (f) (cons (qualified-name f) f)) (append (documents 'Microflow) (documents 'Nanoflow))))
(define (rk-type-of a var)  ; the entity of a variable at an action, or #f
  (let ((v (filter (lambda (v) (string=? (rk-text (cadr v)) var)) (variables-in-scope (parent a)))))
    (if (null? v) #f (let ((t (cadr (caddr (car v))))) (if (pair? t) (cadr t) t)))))
(define (rk-asking? name) (rk-has? "Confirm" (rk-bare name)))
(define (rk-var x) (let ((t (rk-text x))) (if (rk-has? "^ *\\$[A-Za-z0-9_]+ *$" t) (regexp-replace "[ $]" t "") #f)))
(define (rk-call c key)  ; (callee (parameter . variable) ...): which variable goes into which parameter
  (cons (property c key #f) (rk-flat (lambda (p) (let ((v (rk-var (property p 'argument "")))) (if v (list (cons (rk-bare (property p 'parameter)) v)) '()))) (part c 'parameterMappings))))
(define (rk-read-flow name)  ; (deletes calls asks? parameters changes? loops); a delete is (variable entity)
  (let* ((f (cdr (assq name rk-flow-refs))) (acts (descendants f 'Microflows$MicroflowAction)) (params (descendants f 'Microflows$MicroflowParameterObject))
         (of (lambda (t) (filter (lambda (a) (eq? (element-type a) t)) acts)))
         (made (map (lambda (a) (rk-text (property a 'outputVariableName ""))) (of 'CreateObjectAction)))
         (calls (append (map (lambda (a) (rk-call (property a 'microflowCall) 'microflow)) (of 'MicroflowCallAction)) (map (lambda (a) (rk-call (property a 'nanoflowCall) 'nanoflow)) (of 'NanoflowCallAction)))))
    (list (rk-flat (lambda (a) (let* ((v (rk-text (property a 'deleteVariableName ""))) (t (rk-type-of a v)))
              (if (or (member v made) (and t (not (eq? t 'Unknown)) (not (memq t rk-stored)))) '() (list (list v (or t 'Unknown)))))) (of 'DeleteAction))
          (rk-uniq (filter (lambda (c) (and (car c) (assq (car c) rk-flow-refs))) calls))
          (rk-any? (lambda (a) (let ((j (property a 'javaScriptAction #f))) (and j (rk-asking? j)))) (of 'JavaScriptActionCallAction))
          (map (lambda (p) (rk-text (property p 'name))) params)
          (rk-any? (lambda (a) (memq (element-type a) '(CreateObjectAction ChangeObjectAction CommitAction))) acts)
          (map (lambda (l) (cons (rk-text (property l 'variableName "")) (rk-text (property l 'listVariableName "")))) (descendants f 'Microflows$IterableList)))))
(define rk-memo '())
(define (rk-flow name)
  (let ((hit (assq name rk-memo)))
    (if hit (cdr hit) (let ((v (rk-read-flow name))) (set! rk-memo (cons (cons name v) rk-memo)) v))))
(define (rk-asks? name) (or (caddr (rk-flow name)) (rk-any? (lambda (c) (caddr (rk-flow (car c)))) (cadr (rk-flow name)))))
;; The steps of an asking flow that run without an answer: walk the numbered steps from the first one, and stop at a question
;; whose result a later step reads.
(define (rk-step? x) (and (pair? x) (integer? (car x)) (pair? (cdr x)) (symbol? (cadr x))))
(define (rk-table steps)  ; ((number row next) ...) at any depth
  (let loop ((l steps) (out '()))
    (if (null? l) out
        (loop (cdr l) (append out (list (list (car (car l)) (car l) (and (pair? (cdr l)) (car (cadr l))))) (rk-table (rk-nested (cddr (car l)))))))))
(define (rk-nested x) (cond ((not (pair? x)) '()) ((rk-step? (car x)) (cons (car x) (rk-nested (cdr x)))) ((pair? (car x)) (append (rk-nested (car x)) (rk-nested (cdr x)))) (else (rk-nested (cdr x)))))
(define (rk-row-of key row) (let ((l (filter (lambda (x) (and (pair? x) (eq? (car x) key))) (cddr row)))) (if (null? l) #f (car l))))
(define (rk-question? row view)  ; asks, and the answer is read
  (and (memq (cadr row) '(javascript-action call call-nanoflow)) (pair? (cddr row)) (symbol? (caddr row))
       (if (not (eq? (cadr row) 'javascript-action)) (and (assq (caddr row) rk-flow-refs) (rk-asks? (caddr row))) (rk-asking? (caddr row)))
       (let ((r (rk-row-of 'result row))) (and r (rk-has? (string-append "\\$" (rk-text (cadr r)) "($|[^A-Za-z0-9_])") view)))))
(define (rk-free name)  ; (deletes calls) that run without an answer
  (let* ((i (rk-flow name)) (all (list (car i) (cadr i))))
    (if (not (rk-asks? name)) all
        (let* ((v (microflow-view (cdr (assq name rk-flow-refs)))) (steps (filter rk-step? (cddr v))) (table (rk-table steps)) (text (rk-text v)))
          (let loop ((todo (list (car (car steps)))) (seen '()))
            (cond ((null? todo)
                   (let ((rows (map (lambda (n) (cadr (assv n table))) seen)))
                     (list (filter (lambda (d) (rk-any? (lambda (r) (and (eq? (cadr r) 'delete) (string=? (rk-text (caddr r)) (car d)))) rows)) (car i))
                           (filter (lambda (c) (rk-any? (lambda (r) (and (memq (cadr r) '(call call-nanoflow)) (eq? (caddr r) (car c)))) rows)) (cadr i)))))
                  ((or (memv (car todo) seen) (not (assv (car todo) table))) (loop (cdr todo) seen))
                  (else (let* ((t (assv (car todo) table)) (row (cadr t)) (inner (rk-nested (cddr row)))
                               (jumps (rk-flat (lambda (x) (if (and (pair? x) (symbol? (car x)) (pair? (cdr x)) (null? (cddr x)) (integer? (cadr x))) (list (cadr x)) '())) (cddr row)))
                               (stops (or (memq (cadr row) '(end continue break)) (rk-row-of 'goto row) (rk-has? "decision" (cadr row)))))
                          (loop (append (if (rk-question? row text) '()
                                            (append jumps (if (pair? inner) (list (car (car inner))) '()) (if (and (not stops) (caddr t)) (list (caddr t)) '()))) (cdr todo))
                                (cons (car todo) seen))))))))))
(define (rk-with-loops vars loops)  ; the row of a loop over a clicked list is clicked too
  (let ((new (filter (lambda (l) (and (member (cdr l) vars) (not (member (car l) vars)))) loops))) (if (null? new) vars (rk-with-loops (append (map car new) vars) loops))))
(define (rk-reach name step)  ; every delete below a flow: ((entity clicked?) ...), clicked: the object the click handed over,
  (let loop ((todo (list (cons name (list-ref (rk-flow name) 3)))) (seen '()) (out '()))  ; followed by name into each called flow. step: rk-flow (all) or rk-free (unasked)
    (cond ((null? todo) (rk-uniq (reverse out)))
          ((member (car todo) seen) (loop (cdr todo) seen out))
          (else (let* ((i (step (car (car todo)))) (vars (rk-with-loops (cdr (car todo)) (list-ref (rk-flow (car (car todo))) 5))))
                  (loop (append (cdr todo) (map (lambda (c) (cons (car c) (map car (filter (lambda (m) (member (cdr m) vars)) (cdr c))))) (cadr i))) (cons (car todo) seen)
                        (append (reverse (map (lambda (d) (list (cadr d) (and (member (car d) vars) #t))) (car i))) out)))))))
(define (rk-only-deletes? name)  ; neither it nor a called flow creates, changes or commits an object
  (let loop ((todo (list name)) (seen '()))
    (cond ((null? todo) #t) ((memq (car todo) seen) (loop (cdr todo) seen)) ((list-ref (rk-flow (car todo)) 4) #f)
          (else (loop (append (cdr todo) (map car (cadr (rk-flow (car todo))))) (cons (car todo) seen))))))
(define (rk-texts x) (rk-flat (lambda (t) (map (lambda (v) (rk-text (property v 'text ""))) (part t 'translations))) (descendants x 'Texts$Text)))
(define (rk-widget a) (let loop ((p (parent a))) (cond ((not p) #f) ((and (property p 'name #f) (property p 'appearance #f)) p) (else (loop (parent p))))))
(define (rk-target a)  ; (flow asked?) of a click, or #f
  (cond ((eq? (element-type a) 'MicroflowClientAction) (let ((s (property a 'microflowSettings))) (list (property s 'microflow #f) (and (property s 'confirmationInfo #f) #t))))
        ((eq? (element-type a) 'CallNanoflowClientAction) (list (property a 'nanoflow #f) (and (property a 'confirmationInfo #f) #t)))
        (else #f)))
(define (rk-captions w) (if (eq? (element-type w) 'ActionButton) (rk-flat rk-texts (part w 'caption)) '()))
(define (rk-picker? x) (and (eq? (element-type x) 'CustomWidget) (rk-has? "(?i)combobox|input|editor|file" (property (property x 'type) 'widgetId ""))))
(define (rk-list? x) (or (memq (element-type x) '(ListView DataGrid TemplateGrid)) (and (eq? (element-type x) 'CustomWidget) (not (rk-picker? x)))))
(define (rk-runs? a) (memq (element-type a) '(MicroflowClientAction CallNanoflowClientAction DeleteClientAction)))
(define (rk-asks-before? box w title)  ; box, a page or a part of one, is there to ask before w
  (let* ((acts (filter (lambda (a) (not (eq? (element-type a) 'NoClientAction))) (descendants box 'Pages$ClientAction))) (runs (length (filter rk-runs? acts))) (widgets (descendants box 'Pages$Widget)))
    (and (>= (length acts) 2) (<= runs 2) (not (rk-any? rk-list? widgets))
         (<= (+ (length (descendants box 'Pages$InputWidget)) (length (filter rk-picker? widgets))) 1)
         (or (let ((labels (rk-flat rk-texts (append (descendants box 'Pages$InputWidget) (filter rk-picker? widgets)))))  ; a checkbox labelled "Paid?" asks nothing
               (rk-any? (lambda (t) (and (not (member t labels)) (rk-question-text? t))) (rk-texts box)))
             (and (= runs 1) (rk-any? (lambda (c) (and (> (string-length c) 2) (rk-any? (lambda (t) (string-prefix? c t)) title))) (rk-captions w)))))))
(define (rk-question-text? t)  ; has a question that is no offer of help; any language, so a few words are a guess
  (or (rk-has? "(?i)undone|are you sure|(^|[.!] *)(do you (really )?want to |really )?(delete|remove|discard|erase|verwijder)[^?.!]*\\?" t)
      (and (rk-has? "[^ ?] *\\?( |$)" t) (not (rk-has? "(?i)help|hulp|forgot|vergeten|(^|[^a-z])(no|have|got|geen|heb|hebt) ([^?.!]* )?account|^ *(any |more |meer |other )?(questions?|vragen|vraag) *\\?|(^|[.!] *)(how|what|why|where|who|when|hoe|wat|waarom|waar|wie|wanneer) [^?]*\\?" t)))))
(define (rk-shown-box w) (let loop ((p (parent w))) (cond ((not p) #f) ((property p 'conditionalVisibilitySettings #f) p) (else (loop (parent p))))))
(define (rk-question-page? d w)
  (or (and (eq? (element-type d) 'Page) (rk-asks-before? d w (rk-flat (lambda (t) (map (lambda (v) (rk-text (property v 'text ""))) (part t 'translations))) (part d 'title))))
      (let ((box (rk-shown-box w))) (and box (rk-asks-before? box w '())))))
(define rk-delete-word "(Delete|Remove|Purge|Erase|Wipe|Destroy|Discard|Trash)($|[^a-z])")
(define rk-final-word "(Approve|Reject|Submit|Archive|Finalize|Finalise|Publish|Withdraw|Revoke)($|[^a-z])")
(define (rk-upload? d entity)  ; a file the user hands over on this page: an import that deletes it after reading is no loss
  (and (rk-any? (lambda (g) (eq? (qualified-name g) 'System.FileDocument)) (generalizations entity))
       (rk-any? (lambda (x) (or (memq (element-type x) '(FileManager ImageUploader)) (and (eq? (element-type x) 'CustomWidget) (rk-has? "(?i)file|image.*upload" (property (property x 'type) 'widgetId ""))))) (descendants d 'Pages$Widget))))
(define (rk-clicked? d w flow hits)  ; the delete is what the button is for: it deletes the clicked object, the flow does nothing else, or a name, caption or colour says so
  (or (rk-any? (lambda (h) (and (cadr h) (not (rk-upload? d (car h))))) hits) (rk-only-deletes? flow)
      (rk-has? rk-delete-word (rk-bare flow)) (rk-has? "^([Dd]elete|[Rr]emove)" (or (property w 'name #f) "")) (rk-any? (lambda (c) (rk-has? rk-delete-word c)) (rk-captions w))
      (eq? (property w 'buttonStyle #f) 'Danger)))
(define (rk-unasked flow) (let ((free (rk-reach flow rk-free))) (if (rk-any? cadr free) (filter cadr free) free)))
(define (rk-what hits) (rk-list (rk-uniq (map car hits))))
(define rk-read 0)
;; A page is large: its widgets are only read for an action that deletes or whose flow has a final name.
(define (rk-click d a)  ; ((verdict place text)) or ()
  (let ((t (rk-target a)) (direct (eq? (element-type a) 'DeleteClientAction)))
    (if (not (or direct (and t (car t) (assq (car t) rk-flow-refs)))) '()
        (let* ((hits (if direct '() (rk-reach (car t) rk-flow))) (flow (if direct "the delete action" (rk-text (car t)))) (final (and (not direct) (rk-has? rk-final-word (rk-bare flow)))))
          (if (not (or direct final (pair? hits))) '()
              (let* ((w (or (rk-widget a) d)) (row (lambda (verdict text) (list (list verdict (string-append (rk-text (qualified-name d)) "." (rk-text (property w 'name ""))) text)))))
                (cond (direct (if (rk-question-page? d w) (row 'page flow) (row 'none "the delete action of the button, which has no question setting: call a microflow that deletes")))
                      ((and (pair? hits) (rk-clicked? d w (car t) hits))
                       (let ((free (if (cadr t) '() (rk-unasked (car t)))))
                         (cond ((cadr t) (row 'button flow))
                               ((null? free) (row 'nanoflow flow))
                               ((rk-question-page? d w) (row 'page flow))
                               (else (row 'none (string-append flow " deletes " (rk-what free)))))))
                      ((cadr t) '())
                      ((and (pair? hits) (pair? (rk-reach (car t) rk-free))) (row 'side (string-append flow " (" (rk-what hits) ")")))
                      ((and final (not (rk-question-page? d w))) (row 'name flow))
                      (else '()))))))))
(define rk-clicks  ; by place: a new build of the same model stores its pages in another order
  (sort (rk-flat (lambda (m) (rk-flat (lambda (kind) (rk-flat (lambda (d)
      (let ((actions (if (property d 'excluded #f) '() (filter (lambda (a) (not (eq? (element-type a) 'NoClientAction))) (descendants d 'Pages$ClientAction)))))
        (set! rk-read (+ rk-read (length actions)))
        (rk-flat (lambda (a) (rk-click d a)) actions)))
    (documents kind m))) '(Page Snippet Layout))) rk-modules) (lambda (a b) (string<? (cadr a) (cadr b)))))
(define (rk-with v) (filter (lambda (c) (eq? (car c) v)) rk-clicks))
(if (= rk-read 0) (rk-say "delete buttons: NOT JUDGED no action found on a page of the app's own modules")
  (rk-say "delete buttons: COMPUTED " (length (rk-with 'none)) " of " (length (rk-flat rk-with '(none button nanoflow page))) " delete without a question (" rk-read " buttons and other actions read): "
    (length (rk-with 'button)) " ask on the button, " (length (rk-with 'nanoflow)) " in the nanoflow, " (length (rk-with 'page)) " by the page itself (a guess); "
    "flows that delete as part of something else, with no question: " (length (rk-uniq (map caddr (rk-with 'side))))))
(for-each (lambda (c) (rk-say "  NO QUESTION " (cadr c) ": " (caddr c))) (rk-with 'none))
(define (rk-look text v) (let ((l (rk-uniq (map caddr (rk-with v))))) (if (pair? l) (rk-say "  LOOK AT " text ": " (length l) ": " (rk-list l)))))
(rk-look "flows that delete as part of something else, with no question" 'side)
(rk-look "flows whose name says final, with no question" 'name)
(define rk-pages (rk-uniq (map (lambda (c) (regexp-replace "[.][^.]*$" (cadr c) "")) (rk-with 'page))))
(define (rk-first n l) (if (or (= n 0) (null? l)) '() (cons (car l) (rk-first (- n 1) (cdr l)))))
(if (pair? rk-pages)  ; lint and build show this line, so a wrong guess never reads as clean
  (rk-say "  by the page itself (a guess, look at these): " (rk-list (rk-first 5 rk-pages)) (if (> (length rk-pages) 5) (string-append " and " (rk-text (- (length rk-pages) 5)) " more") "")))
(for-each (lambda (c) (rk-say "  asked by the page itself, a guess: " (cadr c) ": " (caddr c))) (rk-with 'page))
(rk-say "not seen: whether an XPath is a good one; a state kept as Boolean or String; a date named like ApprovalDate; a second association to a user; what a flow or service changes for an outside role; a delete in Java, a service, a workflow or an entity event handler; menu items; which answer deletes")
(rk-say "modules: " (rk-list (map qualified-name rk-modules)))
(rk-say "not read: System and " (length (filter (lambda (m) (property m 'fromAppStore)) (modules))) " Marketplace modules" (if (null? rk-not-read) "" (string-append "; " (rk-list rk-not-read) " (marked Imported, not from the Marketplace)")))
