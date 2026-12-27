;; model-checks.scm: two counts an agent used to write down by hand, read from the model. Run by `bin/mendix-gate.sh
;; model-checks` (its header says when, and what docs/progress/model-checks.txt holds). Reads only, about 4 s.
;;
;; 1. index: the stored attributes of the app's own modules that a flow's or a page's XPath filters on, or that a retrieve
;;    or a page source sorts by, and which of them stand in no index of their entity. The CLI's own findings (CI8516 sort bar,
;;    CI8517 XPath, the MXP003/MXP007 of `app check -b`) name the same attributes but no denominator, and `app check -b`
;;    says nothing at all while the app has an error. Left out, and listed, as the CLI leaves them out: Boolean and
;;    enumeration attributes (few values), text of 200+ characters or unlimited, and an attribute used only inside
;;    contains(). Not read at all: a sort by a click on a grid header (every column has one, so most lines were noise),
;;    filter boxes, access rules, Java. An attribute that no index has first, only second or later, has an index here but is
;;    listed: such an index helps only a query that also filters on what stands before it.
;; 2. loops: `loop-pitfalls` (commit, delete, database retrieve per iteration) over every microflow, nanoflow and rule, plus
;;    what it does not follow: a call inside a loop to a flow that commits or deletes, itself or through what it calls. Not
;;    seen: a commit or delete in a Java action, or in a flow of a Marketplace or imported module (those are not read).
;; `not read:` names the modules marked imported that are not from the Marketplace: they may be your own.
;; Proof (0.9.0-beta, 2026-12): six models of four builds of one app. See CHANGELOG-HAM.md.
(import (scheme base) (mendix))
(define (mc-own? m)  ; as layout-app.scm: not System, Marketplace, imported or protected
  (let ((s (property m 'moduleSettings #f)))
    (and s (not (eq? (qualified-name m) 'System)) (not (property m 'fromAppStore)) (not (eq? (property s 'importState #f) 'Imported)))))
(define mc-not-read (map qualified-name (filter (lambda (m) (not (or (mc-own? m) (eq? (qualified-name m) 'System) (property m 'fromAppStore)))) (modules))))
(define mc-modules (map qualified-name (filter mc-own? (modules))))
(define (mc-any? f l) (and (pair? l) (or (f (car l)) (mc-any? f (cdr l)))))
(define (mc-flat f l) (apply append (map f l)))
(define (mc-uniq l) (let loop ((l l) (out '())) (if (null? l) (reverse out) (loop (cdr l) (if (member (car l) out) out (cons (car l) out))))))
(define (mc-text x) (if (string? x) x (datum->string x 'display)))
(define (mc-say . parts) (show (apply string-append (map mc-text parts))))
(define (mc-list l) (string-join (map mc-text l) ", "))
(define (mc-up e n) (if (or (not e) (= n 0)) e (mc-up (parent e) (- n 1))))
(define (mc-type e) (if e (element-type e) #f))

;; --- 1. index
;; filter, search (only inside contains()), or #f: the name is only read from a variable ($Order/State) or a text.
(define (mc-in-xpath name text)
  (let* ((word (string-append "(^|[^A-Za-z0-9_.$])" name "($|[^A-Za-z0-9_.])"))
         (own (regexp-replace "\\$[A-Za-z_][A-Za-z0-9_]*(/[A-Za-z0-9_.]+)*" (regexp-replace "'[^']*'" text "''") "$"))
         (rest (regexp-replace "contains\\(\\s*[A-Za-z0-9_./]+" own "contains(")))
    (cond ((regexp-match? word rest) "filter") ((regexp-match? word own) "search") (else #f))))
(define (mc-use name u)
  (let ((type (mc-type u)))
    (cond ((memq type '(DatabaseRetrieveSource CustomWidgetXPathSource ListViewXPathSource GridXPathSource SelectorXPathSource))
           (mc-in-xpath name (property u 'xPathConstraint)))
          ((not (eq? type 'AttributeRef)) #f)
          ((eq? (mc-type (parent u)) 'SortItem) (and (eq? (mc-type (mc-up u 3)) 'DatabaseRetrieveSource) "sort"))  ; not the sort of a list in memory
          ((string-suffix? "GridSortItem" (mc-text (mc-type (parent u)))) "sort")
          (else #f))))
(define (mc-uses a)  ; ((how document) ...), excluded documents left out
  (mc-uniq (mc-flat (lambda (u) (let ((k (mc-use (mc-text (property a 'name)) u)))
    (if (and k (not (property (document-of u) 'excluded #f))) (list (list k (qualified-name (document-of u)))) '()))) (usages a))))
(define (mc-left-out a uses)
  (let ((t (property a 'type)))
    (cond ((memq (mc-type t) '(BooleanAttributeType EnumerationAttributeType)) 'few-values)
          ((and (eq? (mc-type t) 'StringAttributeType) (or (= (property t 'length) 0) (>= (property t 'length) 200))) 'long-text)
          ((not (mc-any? (lambda (u) (not (equal? (car u) "search"))) uses)) 'contains-only)
          (else #f))))
(define (mc-indexed e)
  (mc-flat (lambda (i) (mc-flat (lambda (x) (let ((a (property x 'attribute #f))) (if a (list (qualified-name a)) '()))) (part i 'attributes))) (part e 'indexes)))
(define (mc-first e)  ; the first attribute of each index
  (mc-flat (lambda (i) (let ((l (part i 'attributes))) (if (null? l) '() (let ((a (property (car l) 'attribute #f))) (if a (list (qualified-name a)) '()))))) (part e 'indexes)))
(define mc-attributes  ; (name uses indexed? left-out first?)
  (mc-flat (lambda (m) (mc-flat (lambda (e) (let ((ix (mc-indexed e)) (fx (mc-first e)))
      (mc-flat (lambda (a) (let ((u (mc-uses a)))
        (if (null? u) '() (list (list (qualified-name a) u (and (memq (qualified-name a) ix) #t) (mc-left-out a u) (and (memq (qualified-name a) fx) #t))))))
        (part e 'attributes)))) (persistable-entities m))) mc-modules))
(define mc-counted (filter (lambda (r) (not (list-ref r 3))) mc-attributes))
(define mc-bare (filter (lambda (r) (not (list-ref r 2))) mc-counted))
(define (mc-names why) (map car (filter (lambda (r) (and (eq? (list-ref r 3) why) (not (list-ref r 2)))) mc-attributes)))
(mc-say "app-rule 9: COMPUTED " (length mc-bare) " of " (length mc-counted) " attributes that a flow or page filters or sorts on have no index")
(for-each (lambda (r) (mc-say "  NO INDEX " (car r) ": " (mc-list (map (lambda (u) (string-append (car u) " in " (mc-text (cadr u)))) (cadr r))))) mc-bare)
(for-each (lambda (p) (let ((n (mc-names (car p)))) (if (pair? n) (mc-say "  left out, " (cadr p) ": " (length n) ": " (mc-list n)))))
  '((few-values "yes/no or enumeration") (long-text "text of 200+ characters") (contains-only "only searched with contains()")))
(define mc-later (map car (filter (lambda (r) (and (list-ref r 2) (not (list-ref r 4)))) mc-counted)))
(if (pair? mc-later) (mc-say "  not first in any index, so only useful after a filter on what stands before it: " (length mc-later) ": " (mc-list mc-later)))

;; --- 2. loops
(define (mc-rows x)  ; every numbered step of a microflow-view, at any depth
  (cond ((not (pair? x)) '())
        ((and (integer? (car x)) (pair? (cdr x)) (symbol? (cadr x))) (cons x (mc-flat mc-rows (cddr x))))
        ((list? x) (mc-flat mc-rows x))
        (else '())))
(define (mc-has? row key) (mc-any? (lambda (x) (and (pair? x) (eq? (car x) key))) (cddr row)))
(define mc-flows  ; (name rows)
  (mc-flat (lambda (m) (mc-flat (lambda (kind) (map (lambda (f) (list (qualified-name f) (mc-rows (cddr (microflow-view f))) f)) (documents kind m)))
    '(Microflows$Microflow Microflows$Nanoflow Microflows$Rule))) mc-modules))
(define (mc-commits? row) (or (eq? (cadr row) 'commit) (and (memq (cadr row) '(change create)) (mc-has? row 'commit))))
(define (mc-callee row) (and (eq? (cadr row) 'call) (pair? (cddr row)) (symbol? (caddr row)) (caddr row)))
(define (mc-reaching does?)  ; flows with such a step, themselves or through a call
  (let loop ((known (map car (filter (lambda (f) (mc-any? does? (cadr f))) mc-flows))))
    (let ((more (filter (lambda (f) (and (not (memq (car f) known)) (mc-any? (lambda (r) (memq (mc-callee r) known)) (cadr f)))) mc-flows)))
      (if (null? more) known (loop (append known (map car more)))))))
(define mc-committing (mc-reaching mc-commits?))
(define mc-deleting (mc-reaching (lambda (row) (eq? (cadr row) 'delete))))
(define (mc-writes flow)  ; "commits", "deletes", both, or #f
  (cond ((and (memq flow mc-committing) (memq flow mc-deleting)) "commits and deletes") ((memq flow mc-committing) "commits") ((memq flow mc-deleting) "deletes") (else #f)))
(define (mc-label row) (string-join (map mc-text (filter (lambda (x) (not (pair? x))) (if (pair? (cddr row)) (list (cadr row) (caddr row)) (list (cadr row))))) " "))
(define mc-loops 0)
(define mc-hits  ; (kind flow step what)
  (mc-flat (lambda (f)
    (let ((inner (mc-uniq (mc-flat (lambda (r) (mc-flat mc-rows (cddr r))) (filter (lambda (r) (eq? (cadr r) 'loop)) (cadr f))))))
      (if (mc-any? (lambda (r) (eq? (cadr r) 'loop)) (cadr f)) (set! mc-loops (+ mc-loops 1)))
      (append (map (lambda (p) (let ((row (assv (car p) (cadr f)))) (list (cadr p) (car f) (car p) (if row (mc-label row) "?")))) (loop-pitfalls (caddr f)))
              (mc-flat (lambda (r) (if (mc-writes (mc-callee r)) (list (list 'call (car f) (car r) (string-append (mc-text (mc-callee r)) ", which " (mc-writes (mc-callee r))))) '())) inner))))
    mc-flows))
(define (mc-count k) (length (filter (lambda (h) (eq? (car h) k)) mc-hits)))
(mc-say "loops: COMPUTED " (length (mc-uniq (map cadr mc-hits))) " of " mc-loops " flows with a loop (" (length mc-flows) " flows read) write or query per iteration: "
  (mc-count 'commit) " commit, " (mc-count 'delete) " delete, " (mc-count 'retrieve) " retrieve, " (mc-count 'call) " call to a flow that commits or deletes")
(for-each (lambda (h) (mc-say "  IN LOOP " (car h) " " (cadr h) " step " (caddr h) ": " (list-ref h 3))) mc-hits)
(mc-say "modules: " (mc-list mc-modules))
(mc-say "not read: " (if (null? mc-not-read) "none" (string-append (mc-list mc-not-read) " (marked Imported, not from the Marketplace)")))
