;; ui-starter.scm — the HAM UI starter kit, the model half (the theme half is project-bin/ui-kit/, the test half
;; menu() and atWidth() in tests/lib.js). Re-runnable: each part is made only when missing.
;;
;; WHY (X3, 2026-12-16): the same shell defects came back in LOOK and judge rounds of 9 field builds (table in the PR,
;; ham-toolkit#72): sidebar open at phone width, no signed-in user / Sign out in the top bar, stock "mx" logo and
;; a language selector in a one-language app, sidebar items without icons (a collapsed rail clips their text).
;; Each build fixed them in LOOK round 2 or 3 (pr-lean2 rows 15a, 15d, 15g). This makes them right at scaffold time.
;;
;; Makes, in module AppShell:
;;   AppShell.App_Layout  copy of Atlas_Core.Atlas_Default (theme classes kept) without the stock image and the language
;;                        selector; sidebar ShrinkContentInitiallyOpen at 240 px (labels on desktop; the theme kit
;;                        closes it at phone width); the app title as H4 and the AppShell.SNIP_UserBar snippet in the top bar
;;   the Responsive profile's app title (the browser tab), while it is still the template's "Mendix"
;;   AppShell.SNIP_UserBar  signed-in user's name (System.User, readable by System.User / System.Administrator through
;;                          the System module's own rule: no microflow, no module role to grant) and a Sign out button
;; Then, every run:
;;   moves every page of the app's own modules on Atlas_Core.Atlas_Default or Atlas_TopBar (the blank Home_Web) to
;;   AppShell.App_Layout (pages made later by create-page! on an Atlas layout included); gives every Responsive menu
;;   item without an icon one from Atlas_Core.Atlas, by caption; gives every Data grid 2 column on a *Status / *State
;;   attribute the theme kit's badge class (step 6).
;;
;; Run: init-project.sh --blank applies it once. Re-run after rows that add pages or menu items (module close):
;;   no server holds the project: <toolkit>/bin/ui-kit.sh <project-root>   (theme files kept, this run, (save!))
;;   MCP: apply  sed "s|@@APP_TITLE@@|My App|; s|@@VIA_KIT@@|#f|" bin/ui-starter.scm | grep -v '^(import'  then, only when its (errors)
;;   list is empty, (save!) in its own apply. Never without the theme half (bin/ui-kit.sh installs it; see the result).
;; Returns (ui-starter (made ...) (moved-pages N) (icons-added N) (badge-columns N) (errors ...)).
(import (scheme base) (mendix))
;; bin/ui-kit.sh substitutes #t here: it checked the theme half itself, so the reminder below is left out
(define us-via-kit @@VIA_KIT@@)
;; Mendix CLI 0.0.11-beta changed two forms below with no alias; a script cannot test which is bound (no guard), so it
;; reads the version off create-snippet!'s parameters: 0.0.11 (place spec), 0.0.7 (place name (rest item)).
(define us-cli11? (= 2 (length (cdr (assq 'params (cddr (describe 'create-snippet!)))))))
(define us-made '())
(define (us-made! what) (set! us-made (cons what us-made)))
(define (us-has-doc? kind qn) (pair? (filter (lambda (d) (eq? (qualified-name d) qn)) (documents kind 'AppShell))))
(define (us-string-index hay needle)          ;; first index of needle in hay, or #f (case already folded)
  (let ((hn (string-length hay)) (nn (string-length needle)))
    (let loop ((i 0)) (cond ((> (+ i nn) hn) #f) ((string=? (substring hay i (+ i nn)) needle) i) (else (loop (+ i 1)))))))

;; 1. module
(if (not (memq 'AppShell (map qualified-name (modules))))
    (begin (create-module! 'AppShell) (us-made! 'module)))

;; 2. the user bar snippet
(if (not (us-has-doc? 'Snippet 'AppShell.SNIP_UserBar))
    (begin
      ;; 0.0.11-beta takes one spec, (snippet Name widget ...); 0.0.7 took the name and the widgets as arguments
      (let ((ws (list (list-view 'currentUserList (database-source 'System.User "[id = '[%CurrentUser%]']")
                        (dynamic-text 'currentUserName "{1}" 'System.User.Name))
                      (action-button 'signOutButton "Sign out" (sign-out-action)))))
        (if us-cli11?
            (create-snippet! 'AppShell (cons 'snippet (cons 'SNIP_UserBar ws)))
            (apply create-snippet! 'AppShell 'SNIP_UserBar ws)))
      (us-made! 'SNIP_UserBar)))

;; 3. the layout
(if (not (us-has-doc? 'Layout 'AppShell.App_Layout))
    (begin
      (copy-layout! 'Atlas_Core.Atlas_Default 'AppShell 'App_Layout
        (if us-cli11? '(without staticImage1 snippetCall2) '(without "staticImage1" "snippetCall2")))
      (for-each
        (lambda (r) (transform! r (lambda (d) (with (with (with d 'toggleMode 'ShrinkContentInitiallyOpen) 'sizeMode 'Pixels) 'size 240))))
        (select (ref 'AppShell.App_Layout) (selector Pages$Layout (descendant Pages$ScrollContainer) (part left))))
      (let ((brand-col (car (select (ref 'AppShell.App_Layout) (selector Pages$Layout (descendant Pages$LayoutGridColumn) (where (= weight -1))))))
            (user-col  (car (select (ref 'AppShell.App_Layout) (selector Pages$Layout (descendant Pages$LayoutGridColumn) (where (= weight -2)))))))
        (add-widget! brand-col (dynamic-text 'brandText "@@APP_TITLE@@" (if us-cli11? 'h4 'H4)))
        (add-widget! user-col (snippet-call 'userBarCall 'AppShell.SNIP_UserBar)))
      (us-made! 'App_Layout)))

;; 3b. the browser tab: the template's app title "Mendix" reads "Mendix - <page>" on every tab (pr-lean2 L-33)
(for-each
  (lambda (t) (if (equal? (property t 'text) "Mendix") (begin (transform! t (lambda (d) (with d 'text "@@APP_TITLE@@"))) (us-made! 'appTitle))))
  (select 'Responsive (selector Navigation$NavigationProfile (part appTitle) (part translations))))

;; the app's own modules only: a Marketplace module's pages (Administration's) are refused (MML5002), and an update
;; would undo the change anyway
(define us-own-modules
  (map qualified-name (filter (lambda (m) (and (not (property m 'fromAppStore)) (not (eq? (qualified-name m) 'System)))) (modules))))

;; 4. every page on Atlas_Default moves onto the app's own layout. Atlas_TopBar pages move only on the run that makes the
;;    layout (the blank app's Home_Web): a page a build later put on Atlas_TopBar on purpose stays there on a re-run.
(define us-layout-new (memq 'App_Layout us-made))
(define us-moved 0)
(for-each
  (lambda (m)
    (for-each
      (lambda (p)
        (let ((lc (select p (selector Pages$Page (part layoutCall)))))
          (if (and (pair? lc) (memq (property (car lc) 'layout)
                                       (if us-layout-new '(Atlas_Core.Atlas_Default Atlas_Core.Atlas_TopBar) '(Atlas_Core.Atlas_Default))))
              (begin (change-layout! (qualified-name p) 'AppShell.App_Layout) (set! us-moved (+ us-moved 1))))))
      (documents 'Page m)))
  us-own-modules)

;; 5. an icon for every Responsive menu item that has none: first keyword of the caption that matches, else "layout-list"
(define us-icon-table
  '(("dashboard" . dashboard) ("home" . home) ("overview" . dashboard) ("start" . home)
    ("approv" . checkmark-circle) ("task" . task-list-multiple) ("inbox" . email) ("review" . view)
    ("request" . notes-paper-edit) ("order" . shopping-cart) ("purchase" . shopping-cart) ("invoice" . paper-list)
    ("report" . analytics-bars) ("chart" . analytics-graph-bar) ("calendar" . calendar) ("schedule" . calendar)
    ("roster" . calendar) ("plan" . calendar)
    ("user" . user-neutral-group) ("account" . user-neutral-group) ("employee" . user-neutral-group) ("people" . user-neutral-group)
    ("team" . user-neutral-group) ("customer" . contacts) ("supplier" . handshake-business) ("vendor" . handshake-business)
    ("product" . cube) ("item" . cube) ("stock" . cube) ("shipment" . shipment-box) ("package" . shipment-box)
    ("document" . document) ("file" . folder-open) ("case" . briefcase) ("dispute" . conversation-question-warning)
    ("message" . message-bubble) ("notification" . alarm-bell) ("audit" . notes-checklist) ("log" . notes-checklist)
    ("check" . checkmark-square) ("maintenance" . wrench) ("machine" . cog) ("asset" . cube)
    ("finance" . cash-payment-bill) ("payment" . credit-card) ("budget" . piggy-bank) ("cost" . euro)
    ("admin" . settings-slider) ("setting" . settings-slider) ("master" . settings-slider) ("config" . cog)
    ("search" . search) ("help" . question-circle) ("sign out" . logout) ("logout" . logout)))
(define (us-icon-for caption)
  (let ((c (string-downcase caption)))
    (let loop ((t us-icon-table))
      (cond ((null? t) 'layout-list)
            ((us-string-index c (caar t)) (cdar t))
            (else (loop (cdr t)))))))
(define us-icons 0)
(define (us-icon-items! items)
  (for-each
    (lambda (item)
      (if (null? (select item (selector Menus$MenuItem (part icon))))
          (let ((cap (select item (selector Menus$MenuItem (part caption) (part translations)))))
            (if (pair? cap)
                (let ((icon (string->symbol (string-append "Atlas_Core.Atlas." (symbol->string (us-icon-for (property (car cap) 'text)))))))
                  (transform! item (lambda (d) (with d 'icon (list 'Pages$IconCollectionIcon (list 'image icon)))))
                  (set! us-icons (+ us-icons 1))))))
      (us-icon-items! (select item (selector Menus$MenuItem (part items)))))
    items))
(us-icon-items! (select 'Responsive (selector Navigation$NavigationProfile (part menuItemCollection) (part items))))

;; 6. status badges: every Data grid 2 column on an ENUMERATION attribute named *Status or *State whose column class is
;;    empty gets the theme kit's per-row badge class (the column keeps its attribute: sort and filter stay). Colours per key are one
;;    line each in the app's theme partial, @include ham-status(<Key>, <tone>); a key without one shows a neutral pill.
(define us-badges 0)
(define (us-attr-of col)
  (let ((r (select (widget-value col "attribute") (selector CustomWidgets$WidgetValue (part attributeRef)))))
    (if (null? r) #f (property (car r) 'attribute))))
(define (us-last-segment a)                      ;; MyModule.Entity.Status -> "Status"
  (let* ((s (symbol->string a)))
    (let loop ((i (- (string-length s) 1)))
      (cond ((< i 0) s) ((char=? (string-ref s i) #\.) (substring s (+ i 1) (string-length s))) (else (loop (- i 1)))))))
(define (us-enum-attr? a)                         ;; (Attribute ... (type (EnumerationAttributeType ...)) ...)
  (let ((t (assq 'type (cdr (element (ref a) 1)))))
    (and t (pair? (cdr t)) (pair? (cadr t)) (eq? (car (cadr t)) 'EnumerationAttributeType))))
(define (us-status-attr? a)
  (and (symbol? a) (us-enum-attr? a)
       (let* ((s (symbol->string a)) (n (string-length s)))
         (or (and (>= n 6) (string=? (substring s (- n 6) n) "Status")) (and (>= n 5) (string=? (substring s (- n 5) n) "State"))))))
(for-each
  (lambda (m)
    (for-each
      (lambda (p)
        (for-each
          (lambda (g)
            (if (equal? (map (lambda (t) (property t 'widgetId)) (select g (selector CustomWidgets$CustomWidget (part type))))
                        '("com.mendix.widget.web.datagrid.Datagrid"))
                (for-each
                  (lambda (c)
                    (let ((a (us-attr-of c)))
                      (if (and (us-status-attr? a) (equal? (property (widget-value c "columnClass") 'expression) ""))
                          (begin
                            (set-widget-value! c "columnClass" (string-append "'ham-badge-cell ham-status-' + getKey($currentObject/" (us-last-segment a) ")"))
                            (set! us-badges (+ us-badges 1))))))
                  (grid-columns g))))
          (select p (selector Pages$Page (descendant CustomWidgets$CustomWidget)))))
      (documents 'Page m)))
  us-own-modules)

;; errors of every module of the app's own (AppShell included); bin/ui-kit.sh saves only when this list is empty
(define us-errors (apply append (map (lambda (m) (diagnostics (ref m 'Module) 'error)) us-own-modules)))
(list 'ui-starter (list 'made (reverse us-made)) (list 'moved-pages us-moved) (list 'icons-added us-icons) (list 'badge-columns us-badges)
      ;; the layout starts its sidebar OPEN; only the theme half closes it at phone width. Nothing here can read files,
      ;; so a run not started by bin/ui-kit.sh (which checks the two files first) says so
      (if us-via-kit '(theme-half checked-by-ui-kit)
          (list 'theme-half-required "theme/web/_ham-ui-kit.scss and theme/web/js/ham-phone-nav.js (loaded by theme/web/index.html) must exist, else the sidebar is open at phone width: run <toolkit>/bin/ui-kit.sh <project-root>"))
      (list 'errors us-errors))
