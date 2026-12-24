import sys; sys.path.insert(0,'tools'); from pg import *
o=''; I='Inspections.'
IE=I+'Inspection'
EN_=(I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name')
EC=(I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Code')
ALLI=['Inspector','Lead','Legal','Contact','Auditor']; NOC=['Inspector','Lead','Legal','Auditor']
def reason_note(): pass
def nextbox(p,*btns): return p.c('sp-next',p.c('sp-nexttext',p.t('{1}',"if $currentObject/NextTitle = empty then '' else $currentObject/NextTitle",cls='sp-nexttitle',name='nextTitle'),p.t('{1}',"if $currentObject/NextDetail = empty then '' else $currentObject/NextDetail",cls='sp-sub',name='nextDetail')),p.c('sp-bar',*btns),name='nextStep')
# --- inspections list
p=Page(I+'Inspection_Overview','Planning','Inspections',roles=NOC,url='inspections')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Inspections',mode='h1',name='heading'),p.t('Every inspection you may see, newest number first',cls='sp-sub')),p.c('sp-bar',p.btn('Plan inspection',mf(I+'ACT_Plan_New'),'primary',to=['Lead']),p.c('sp-export',name='exportHolder'))),
 p.c('sp-card',p.grid(IE,[('Number','Number'),('Establishment',EN_,'w2'),('Type','InspectionType'),('State','State','badge'),('Planned','PlannedDate','date'),('Inspector','InspectorName'),('Final score','ScoreText','right'),('Rating','Rating','badge')],sort=['Number desc'],click=click(I+'Inspection_View',Inspection='@ROW'),empty='No inspection matches.',search=('Number or establishment',['Number',EN_]),drops=[('State','State')],name='inspectionGrid')))
o+=f'''(define inspf (add-pluggable-widget! (widget-value (widget '{I}Inspection_Overview 'inspectionGrid) "filtersPlaceholder") "com.mendix.widget.web.datagridtextfilter.DatagridTextFilter" 'inspectorFilter))
(set-widget-value! inspf "attrChoice" "linked")
(set-widget-value! inspf "placeholder" "Inspector")
(set-widget-value! (add-widget-object! (widget-value inspf "attributes")) "attribute" '{IE}.InspectorName)
'''
# --- plan
F=I+'PlanForm.'
p=Page(I+'Inspection_Plan','Planning','Plan inspection',[('Form',I+'PlanForm')],['Lead'],popup=True)
o+=p.out(p.dv(pp(('Form',I+'PlanForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),
 p.c('',f'(combo-box establishmentBox {I}PlanForm_Establishment Core.Establishment.Label (label "Establishment"))',vis='$currentObject/IsNew',name='newPart'),
 p.t('{1}',TX('EstablishmentLabel'),cls='sp-sub',vis='not($currentObject/IsNew)'),
 f'(date-picker plannedBox {F}PlannedDate "Planned date")',f'(combo-box inspectorBox {I}PlanForm_Inspector Core.UserProfile.FullName (label "Inspector (may stay empty)"))',
 foot=[p.btn('Save',mf(I+'ACT_Plan_Save',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
o+=f'''(set-widget-value! (widget '{I}Inspection_Plan 'inspectorBox) "optionsSourceAssociationDataSource" (database-source 'Core.UserProfile "[Role = 'Inspector']" '(sort Core.UserProfile.FullName)))
(set-widget-value! (widget 'Core.ContactLink_Edit 'contactBox) "optionsSourceAssociationDataSource" (database-source 'Core.UserProfile "[Role = 'Contact']" '(sort Core.UserProfile.FullName)))
'''
# --- reason
p=Page(I+'Reason_Popup','Approval','Reason',[('Form',I+'ReasonForm')],['Inspector','Lead','Legal','Contact'],popup=True)
o+=p.out(p.dv(pp(('Form',I+'ReasonForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),p.t('{1}',TX('Prompt'),cls='sp-sub'),f'(text-area reasonBox {I}ReasonForm.Reason "Reason")',
 foot=[p.btn('Confirm',mf(I+'ACT_Reason_Confirm',Form=PP('Form')),'primary',vis='not($currentObject/ForPenalty)',to=['Inspector','Lead','Contact']),p.btn('Cancel',CLOSE)]))
o+=f"(set-widget! (widget '{I}Reason_Popup 'reasonBox) '(label \"Reason or note\"))\n"
# --- the inspection
p=Page(I+'Inspection_View','Inspecting','Inspection',[('Inspection',IE)],ALLI)
IP=PP('Inspection')
def seg(cap,flow,val,cls): return p.btn(cap,mf(I+flow,Answer='(list-row answerList)'),name='ans'+val,cls='')
def qtext(px): return p.c('sp-qtext',p.c('sp-qmeta',p.badge('Severity'),p.t('{1} · {2} points',TX('Code'),'toString($currentObject/Points)',cls='sp-sub',mode='text')),p.t('{1}',TX('QuestionText')))
answers=f"(list-view answerList (database-source '{I}Answer \"[{I}Answer_Inspection = $Inspection]\" '(sort {I}Answer.SortOrder))".replace("(database-source '","(database-source ").replace("' (sort","(sort").replace("\" '(sort","\" (sort")
ans_edit=answers+' (class "sp-list") (page-size 200) '+p.c('sp-q',qtext('e'),p.c('sp-seg',seg('Compliant','ACT_Answer_Compliant','Ok','sp-ok'),seg('Non-compliant','ACT_Answer_NonCompliant','No','sp-no'),seg('N/A','ACT_Answer_NotApplicable','Na','sp-na')),
  p.c('sp-remark',f'(text-area remarkBox {I}Answer.Remark "Remark")',vis="$currentObject/Value = #AnswerValue.NonCompliant or ($currentObject/Remark != empty and $currentObject/Remark != '')"))+')'
ans_read=answers.replace('answerList','answerReadList')+' (class "sp-list") (page-size 200) '+p.c('sp-q',qtext('r'),p.t('{1}',"if $currentObject/Value = empty then 'Not answered' else getCaption($currentObject/Value)",mode='text',cls='ham-badge',dyn="if $currentObject/Value = empty then '' else if $currentObject/Value = #AnswerValue.Compliant then 'ham-status-Approved' else if $currentObject/Value = #AnswerValue.NonCompliant then 'ham-status-NonCompliant' else ''",name='answerBadge'),
  p.t('Remark: {1}',TX('Remark'),cls='sp-remark sp-sub',vis="$currentObject/Remark != empty and $currentObject/Remark != ''"))+')'
o+=p.out(p.dv(mfs(I+'DS_InspectionView',Inspection=IP),
 p.c('sp-head',p.c('sp-titles',p.btn('Back',CLOSE,cls='sp-back'),p.t('{1}',TX('Title'),mode='h1',name='heading'),p.t('{1}',TX('Subtitle'),cls='sp-sub')),p.dv(mfs(I+'DS_Inspection_Now',Inspection=PP('Inspection')),p.badge('State'),name='stateView',cls='sp-inline')),
 nextbox(p,p.btn('Start inspection',mf(I+'ACT_Inspection_Start',Inspection=IP),'primary',vis='$currentObject/CanStart',to=['Inspector']),p.btn('Submit',mf(I+'ACT_Inspection_Submit',Inspection=IP),'primary',vis='$currentObject/CanSubmit',to=['Inspector']),
  p.btn('Approve',mf(I+'ACT_Inspection_Approve',Inspection=IP),'primary',vis='$currentObject/CanApprove',to=['Lead']),p.btn('Return',mf(I+'ACT_Inspection_ReturnForm',Inspection=IP),vis='$currentObject/CanReturn',to=['Lead']),
  p.btn('Reschedule or assign',mf(I+'ACT_Plan_Change',Inspection=IP),vis='$currentObject/CanPlan',to=['Lead']),p.btn('Cancel inspection',mf(I+'ACT_Inspection_CancelForm',Inspection=IP),'danger',vis='$currentObject/CanCancel',to=['Lead']),p.c('',vis='$currentObject/CanPenalty',name='createPenaltyHolder')),
 p.c('sp-card',p.c('sp-scorebox',p.c('',p.t('{1}',TX('ScoreLabel'),cls='sp-lab'),p.t('{1}',TX('ScoreText'),cls='sp-score',name='scoreValue'),name='scoreCol'),p.c('',p.t('Rating',cls='sp-lab'),p.t('{1}',TX('RatingText'),cls='sp-score',name='ratingValue'),name='ratingCol'),p.t('{1}',"if $currentObject/ScoreNote = empty then '' else $currentObject/ScoreNote",cls='sp-sub')),vis='$currentObject/ShowScore'),
 p.c('sp-card',p.t('Checklist',mode='h2',vis='not($currentObject/ForContact)'),p.t('Non-compliant answers',mode='h2',vis='$currentObject/ForContact'),p.c('',ans_edit,vis='$currentObject/CanAnswer',to=['Inspector'],name='answersEdit'),p.c('',ans_read,vis='not($currentObject/CanAnswer)',name='answersRead'),vis='$currentObject/ShowChecklist'),
 p.c('sp-card',p.c('sp-head',p.t('Samples',mode='h2'),p.btn('Add sample',mf(I+'ACT_Sample_New',Inspection=IP),vis='$currentObject/CanSample',to=['Inspector'])),
  p.grid(I+'Sample',[('Number','Number'),('Product','ProductName','w2'),('Test','TestType'),('State','State','badge'),('Result','Result','badge')],xpath=f'[{I}Sample_Inspection = $Inspection]',sort=['Number'],click=click(I+'Sample_View',Sample='@ROW'),empty='No sample was taken.',name='sampleGrid'),vis='$currentObject/ShowSamples',to=NOC),
 p.c('sp-card',p.t('Corrective actions',mode='h2'),p.grid(I+'CorrectiveAction',[('Number','Number'),('Description','Description','w2'),('Severity','Severity','badge'),('Deadline','Deadline','date'),('State','State','badge')],xpath=f'[{I}CorrectiveAction_Inspection = $Inspection]',sort=['Number'],click=click(I+'Action_View',CorrectiveAction='@ROW'),empty='This inspection has no corrective action.',name='actionGrid'),vis='$currentObject/ShowActions'),
 p.c('sp-card',p.t('Penalty',mode='h2'),p.c('sp-grid',name='penaltyHolder'),vis='$currentObject/ShowPenalty and $currentObject/ShowActions',to=['Lead','Legal','Contact','Auditor'],name='penaltyCard'),
 p.c('sp-card',p.t('Details',mode='h2'),p.dv(mfs(I+'DS_Inspection_Now',Inspection=PP('Inspection')),p.kv(('Inspection date',D('InspectionDate')),('Checklist version',N('VersionNo')),('Approved on',D('ApprovalDate'))),
   p.c('',p.kv(('Planned date',D('PlannedDate')),('Inspector',"if $currentObject/InspectorName = empty then 'Not assigned' else $currentObject/InspectorName"),('Submitted at (UTC)',DT('SubmittedAt')),('Approved by',TX('ApprovedByName'))),p.kv(('Last return reason',TX('LastReturnReason'),'$currentObject/LastReturnReason != empty'),('Cancellation reason',TX('CancelReason'),'$currentObject/CancelReason != empty'),cls='sp-kvwide'),to=NOC,name='staffDetails'),name='detailView')),
 name='inspectionView'))
o+=f'''(set-widget! (widget '{I}Inspection_View 'remarkBox) (list 'onChangeAction (microflow-action '{I}ACT_Answer_SaveRemark '(Answer (list-row answerList)))))
(for-each (lambda (x) (set-widget! (widget '{I}Inspection_View (car x)) (list 'dynamic-classes (string-append "if $currentObject/Value = Inspections.ENUM_AnswerValue." (cadr x) " then '" (caddr x) "' else ''"))))
  '((ansOk "Compliant" "sp-ok") (ansNo "NonCompliant" "sp-no") (ansNa "NotApplicable" "sp-na")))
'''
# --- samples
S=I+'SampleForm.'
p=Page(I+'Sample_Edit','Laboratory','Sample',[('Form',I+'SampleForm')],['Inspector'],popup=True)
o+=p.out(p.dv(pp(('Form',I+'SampleForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),f'(text-box productBox {S}ProductName "Product")',f'(radio-buttons testBox {S}TestType "Test")',f'(date-picker takenAtTimeBox {S}TakenAt "Taken at (UTC)" (format date-time))',foot=[p.btn('Save',mf(I+'ACT_Sample_Save',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
p=Page(I+'Sample_View','Laboratory','Sample',[('Sample',I+'Sample')],NOC); SP=PP('Sample')
o+=p.out(p.dv(mfs(I+'DS_Sample_Now',Sample=PP('Sample')),
 p.c('sp-head',p.c('sp-titles',p.btn('Back',CLOSE,cls='sp-back'),p.t('{1} {2}',TX('Number'),TX('ProductName'),mode='h1',name='heading'),p.t('Inspection {1}, {2}',f'$currentObject/{I}Sample_Inspection/{IE}/Number',f'$currentObject/{I}Sample_Inspection/{IE}/{I}Inspection_Establishment/Core.Establishment/Name',cls='sp-sub')),p.badge('State')),
 p.dv(mfs(I+'DS_SampleView',Sample=SP),nextbox(p,p.btn('Hand in',mf(I+'ACT_Sample_HandIn',Sample=SP,View='(list-row sampleView)'),'primary',vis="$currentObject/CanHandIn and $currentObject/HandInCaption = 'Hand in'",to=['Inspector','Lead']),p.btn('Hand in again',mf(I+'ACT_Sample_HandIn',Sample=SP,View='(list-row sampleView)'),'primary',vis="$currentObject/CanHandIn and $currentObject/HandInCaption != 'Hand in'",to=['Inspector','Lead']),p.btn('Correct',mf(I+'ACT_Sample_Correct',Sample=SP),vis='$currentObject/CanCorrect',to=['Inspector']),p.btn('Synchronise with laboratory',mf(I+'ACT_Sync'),to=['Inspector','Lead']),p.btn('Cancel sample',mf(I+'ACT_Sample_CancelForm',Sample=SP),'danger',vis='$currentObject/CanCancel',to=['Inspector','Lead'])),name='sampleView'),
 p.c('sp-card',p.kv(('Test',EN('TestType')),('Taken at (UTC)',DT('TakenAt')),('Attempts',N('Attempts')),('Handed in at (UTC)',DT('HandedInAt')),('Laboratory reference',TX('LabReference')),('Request id',TX('RequestId')),('Result',"if $currentObject/Result = empty then '–' else getKey($currentObject/Result)"),('Measured value',"if $currentObject/MeasuredValue = empty then '–' else toString($currentObject/MeasuredValue) + ' ' + (if $currentObject/Unit = empty then '' else $currentObject/Unit)"),('Limit',"if $currentObject/LimitValue = empty then '–' else toString($currentObject/LimitValue) + ' ' + (if $currentObject/Unit = empty then '' else $currentObject/Unit)")),
  p.kv(('Last error',TX('LastError'),'$currentObject/LastError != empty'),('Cancellation reason',TX('CancelReason'),'$currentObject/CancelReason != empty'),cls='sp-kvwide')),
 p.c('sp-card',p.t('Laboratory log',mode='h2'),p.grid(I+'LabLogLine',[('Time (UTC)','At','datetime'),('Call','Call'),('Attempt','Attempt','right'),('Outcome','Outcome','badge'),('HTTP status','HttpStatus','right'),('Detail','Detail','w2')],xpath=f'[{I}LabLogLine_Sample = $Sample]',sort=['Seq desc'],empty='No call was made for this sample.',name='logGrid')),name='sampleData'))
p=Page(I+'LabLog_Overview','Laboratory','Laboratory',roles=['Inspector','Lead','Auditor','Admin'],url='laboratory')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Laboratory',mode='h1',name='heading'),p.t('Synchronising tries the waiting samples again, then fetches results.',cls='sp-sub')),p.c('sp-bar',p.btn('Synchronise with laboratory',mf(I+'ACT_Sync'),'primary',to=['Inspector','Lead','Admin']))),
 p.c('sp-card',p.t('Laboratory log',mode='h2'),p.grid(I+'LabLogLine',[('Time (UTC)','At','datetime'),('Call','Call'),('Sample','SampleNumber'),('Attempt','Attempt','right'),('Outcome','Outcome','badge'),('HTTP status','HttpStatus','right'),('Detail','Detail','w2')],sort=['Seq desc'],empty='No call was made yet.',search=('Sample number',['SampleNumber']),drops=[('Outcome','Outcome')],name='logGrid')))
# --- actions
IN=(I+'CorrectiveAction_Inspection',IE,I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name')
p=Page(I+'Action_Overview','Actions','Corrective actions',roles=ALLI,url='actions')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Corrective actions',mode='h1',name='heading'),p.t('Earliest deadline first',cls='sp-sub'))),
 p.c('sp-card',p.grid(I+'CorrectiveAction',[('Number','Number'),('Establishment',IN,'w2'),('Description','Description','w2'),('Severity','Severity','badge'),('Deadline','Deadline','date'),('State','State','badge')],sort=['Deadline','Number'],click=click(I+'Action_View',CorrectiveAction='@ROW'),empty='No corrective action matches.',search=('Number or establishment',['Number',IN]),drops=[('State','State'),('Severity','Severity')],name='actionGrid')))
p=Page(I+'Action_View','Actions','Corrective action',[('CorrectiveAction',I+'CorrectiveAction')],ALLI); AP=PP('CorrectiveAction')
o+=p.out(p.dv(mfs(I+'DS_CorrectiveAction_Now',CorrectiveAction=PP('CorrectiveAction')),
 p.c('sp-head',p.c('sp-titles',p.btn('Back',CLOSE,cls='sp-back'),p.t('{1} {2}',TX('Number'),TX('Description'),mode='h1',name='heading'),p.t('Inspection {1}, {2}',f'$currentObject/{I}CorrectiveAction_Inspection/{IE}/Number',f'$currentObject/{I}CorrectiveAction_Inspection/{IE}/{I}Inspection_Establishment/Core.Establishment/Name',cls='sp-sub')),p.badge('State')),
 p.dv(mfs(I+'DS_ActionView',CorrectiveAction=AP),nextbox(p,p.btn('Report done',mf(I+'ACT_Action_ReportForm',CorrectiveAction=AP),'primary',vis='$currentObject/CanReport',to=['Contact']),p.btn('Ask for an extension',mf(I+'ACT_Extension_New',CorrectiveAction=AP),vis='$currentObject/CanAsk',to=['Contact']),p.btn('Verify',mf(I+'ACT_Action_Verify',CorrectiveAction=AP),'primary',vis='$currentObject/CanVerify',to=['Inspector','Lead']),p.btn('Reject',mf(I+'ACT_Action_RejectForm',CorrectiveAction=AP),'danger',vis='$currentObject/CanVerify',to=['Inspector','Lead'])),
  p.c('sp-card',p.c('sp-head',p.t('Extension request',mode='h2'),p.c('sp-bar',p.btn('Grant',mf(I+'ACT_Extension_Grant',CorrectiveAction=AP),'primary',vis='$currentObject/CanDecide'),p.btn('Refuse',mf(I+'ACT_Extension_RefuseForm',CorrectiveAction=AP),'danger',vis='$currentObject/CanDecide'),to=['Lead'],name='decideBar')),
   p.dv(f'(association-source {I}ActionView_ExtensionRequest {I}ExtensionRequest)',p.kv(('State','@State'),('Requested deadline',D('RequestedDeadline'))),p.kv(('Reason',TX('Reason')),('Reason of the decision',TX('DecisionReason'),"$currentObject/DecisionReason != empty"),cls='sp-kvwide'),p.t('Decided by {1}',TX('DecidedByName'),cls='sp-sub',vis='$currentObject/DecidedByName != empty',to=NOC),name='requestView'),vis='$currentObject/HasRequest'),name='actionView'),
 p.c('sp-card',p.kv(('Severity','@Severity'),('Deadline',D('Deadline'))),p.kv(('Completion note',TX('CompletionNote'),'$currentObject/CompletionNote != empty'),('Last rejection reason',TX('LastRejectionReason'),'$currentObject/LastRejectionReason != empty'),cls='sp-kvwide')),name='actionData'))
X=I+'ExtensionForm.'
p=Page(I+'Extension_Ask','Extensions','Ask for an extension',[('Form',I+'ExtensionForm')],['Contact'],popup=True)
o+=p.out(p.dv(pp(('Form',I+'ExtensionForm')),p.t('Ask for an extension',mode='h2',name='heading'),p.t('{1}',TX('Hint'),cls='sp-sub'),f'(date-picker deadlineBox {X}RequestedDeadline "New deadline")',f'(text-area reasonBox {X}Reason "Reason")',foot=[p.btn('Send request',mf(I+'ACT_Extension_Send',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
# --- checklists
p=Page(I+'Checklist_Overview','Checklists','Checklists',roles=['Auditor','Admin'],url='checklists')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Checklist versions',mode='h1',name='heading'),p.t('One version is active; at most one is a draft.',cls='sp-sub'))),
 p.dv(mfs(I+'DS_ChecklistList'),nextbox(p,p.btn('Start a draft',mf(I+'ACT_Checklist_StartDraft'),'primary',vis='$currentObject/CanStartDraft',to=['Admin'])),name='listView'),
 p.c('sp-card',p.grid(I+'ChecklistVersion',[('Version','VersionNo'),('State','State','badge'),('Last edited by','LastEditedBy'),('Activated by','ActivatedBy'),('Activated on','ActivatedOn','date')],sort=['VersionNo desc'],click=click(I+'Checklist_View',ChecklistVersion='@ROW'),name='versionGrid')))
p=Page(I+'Checklist_View','Checklists','Checklist version',[('ChecklistVersion',I+'ChecklistVersion')],['Auditor','Admin']); CP=PP('ChecklistVersion')
o+=p.out(p.dv(mfs(I+'DS_ChecklistVersion_Now',ChecklistVersion=PP('ChecklistVersion')),p.c('sp-head',p.c('sp-titles',p.btn('Back',CLOSE,cls='sp-back'),p.t('Checklist version {1}',N('VersionNo'),mode='h1',name='heading'),p.t('Last edited by {1}',TX('LastEditedBy'),cls='sp-sub')),p.badge('State')),name='versionData'),
 p.dv(mfs(I+'DS_ChecklistView',ChecklistVersion=CP),nextbox(p,p.btn('Activate',mf(I+'ACT_Checklist_Activate',ChecklistVersion=CP),'primary',vis='$currentObject/CanActivate',to=['Admin'])),
 p.c('sp-card',p.c('sp-head',p.t('Questions',mode='h2'),p.btn('Add question',mf(I+'ACT_Question_New',ChecklistVersion=CP),vis='$currentObject/CanEdit',to=['Admin'])),
  p.c('',p.grid(I+'Question',[('Order','SortOrder'),('Code','Code'),('Question','QuestionText','w3'),('Severity','Severity','badge'),('Points','Points','right')],xpath=f'[{I}Question_ChecklistVersion = $ChecklistVersion]',sort=['SortOrder','Code'],empty='No question yet.',size=100,name='editGrid',buttons=[f"(action-button 'changeQuestion \"Change\" (microflow-action '{I}ACT_Question_Change '(Question (list-row editGrid))))"]),vis='$currentObject/CanEdit',to=['Admin'],name='editPart'),
  p.c('',p.grid(I+'Question',[('Order','SortOrder'),('Code','Code'),('Question','QuestionText','w3'),('Severity','Severity','badge'),('Points','Points','right')],xpath=f'[{I}Question_ChecklistVersion = $ChecklistVersion]',sort=['SortOrder','Code'],empty='No question yet.',size=100,name='readGrid'),vis='not($currentObject/CanEdit)',name='readPart')),name='versionView'))
Q=I+'QuestionForm.'
p=Page(I+'Question_Edit','Checklists','Question',[('Form',I+'QuestionForm')],['Admin'],popup=True)
o+=p.out(p.dv(pp(('Form',I+'QuestionForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),f'(text-box codeBox {Q}Code "Code")',f'(text-area textBox {Q}QuestionText "Question")',f'(radio-buttons severityBox {Q}Severity "Severity")',f'(text-box pointsBox {Q}Points "Points (1 to 25)")',f'(text-box orderBox {Q}SortOrder "Order")',foot=[p.btn('Save',mf(I+'ACT_Question_Save',Form=PP('Form')),'primary'),p.btn('Remove question',mf(I+'ACT_Question_Remove',Form=PP('Form')),'danger',vis="$currentObject/Title = 'Change question'"),p.btn('Cancel',CLOSE)]))
print(o)
