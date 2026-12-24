import sys; sys.path.insert(0,'tools'); from pg import *
p=Page('Core.Audit_Overview','Audit','Audit trail',roles=['Auditor','Admin'],url='audit-trail')
print(p.out(p.c('sp-head',p.c('sp-titles',p.t('Audit trail',mode='h1',name='heading'),p.t('Newest first. All times are UTC.',cls='sp-sub'))),
 p.c('sp-card',p.grid('Core.AuditLine',[('Time (UTC)','At','datetime w3'),('User','UserName','w3'),('Record','RecordKind','w2'),('Number','RecordNumber','w2'),('Event','EventName','w2'),('Old state','OldState','w2'),('New state','NewState','w2'),('Detail','Detail','w4')],sort=['Seq desc'],empty='No line matches.',search=('Record number',['RecordNumber']),drops=[('Record kind','RecordKind')],name='auditGrid'))))
print('''(define auf (add-pluggable-widget! (widget-value (widget 'Core.Audit_Overview 'auditGrid) "filtersPlaceholder") "com.mendix.widget.web.datagridtextfilter.DatagridTextFilter" 'auditUserFilter))
(set-widget-value! auf "attrChoice" "linked")
(set-widget-value! auf "placeholder" "User")
(set-widget-value! (add-widget-object! (widget-value auf "attributes")) "attribute" 'Core.AuditLine.UserName)
(for-each (lambda (t) (if (equal? (property t 'text) "Safe Plate") (transform! t (lambda (d) (with d 'text "SafePlate"))))) (descendants 'AppShell.App_Layout 'Texts$Translation))''')
