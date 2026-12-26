from pg import *
import pg
AD='Auditor Administrator'
p=PAGE('Checklists.Checklist_Overview','Checklists',AD,url='checklists',nav='checklists')
p(HEAD('Checklists',BTN('Start a draft','mf:Checklists.ACT_Draft_Start','primary',n='startDraft',roles='Checklists.Administrator')),
  GRID('versionGrid','ChecklistVersion','sort VersionNumber desc',[('version','Version',[LINK('ChecklistVersion.VersionNumber','page:Checklists.Checklist_Detail',n='openVersion')],'fit'),('state','Version state','State:badge'),
   ('activated','Activated on','ActivatedOn:date','nowrap'),('activatedby','Activated by','ChecklistVersion_ActivatedBy>FullName'),('edited','Last changed by','ChecklistVersion_LastEditedBy>FullName')],'There is no checklist yet. An administrator starts a draft.'))
QC=[('order','Order','SortOrder','fit'),('code','Question code','Code','nowrap'),('text','Text','QuestionText'),('severity','Severity','Severity:badge'),('points','Points','Points','right')]
QS='[@Question_ChecklistVersion = $ChecklistVersion] sort SortOrder, Code'
p=PAGE('Checklists.Checklist_Detail','Checklist version',AD,params={'ChecklistVersion':'ChecklistVersion'},nav='checklists')
p(DV('ChecklistVersion','ChecklistVersion',
  DVM('Checklists.SUB_Version_Rights(ChecklistVersion=$ChecklistVersion)',
   HEAD(B(DV('ChecklistVersion','ChecklistVersion',B(H1('Checklist version {1}','ChecklistVersion.VersionNumber'),BADGE('ChecklistVersion.State'),cls='sp-title'),n='dvHead'),cls='sp-headwrap'),
    ACTS(BTN('Add question','mf:Checklists.ACT_Question_New(ChecklistVersion=$ChecklistVersion)','primary',n='addQuestion',vis='$currentObject/CanEdit'))),
   CARD('Next step',H2('Another administrator activates this draft'),T('{1}','VersionRights.Hint',n='nextHint'),
     ACTS(BTN('Activate','mf:Checklists.ACT_Version_Activate(ChecklistVersion=$ChecklistVersion)','primary',n='activateVersion',vis='$currentObject/CanActivate')),n='nextCard',vis='$currentObject/ShowNext'),
   B(GRID('questionEditGrid','Question',QS,QC+[('action','Action',[BTN('Edit','mf:Checklists.ACT_Question_Open',n='editQuestion'),BTN('Remove','mf:Checklists.ACT_Question_Remove','danger',n='removeQuestion')],'fit')],'This draft has no questions yet. Add the first one.',size=50),n='editBox',vis='$currentObject/CanEdit'),
   B(GRID('questionGrid','Question',QS,QC,'This version has no questions.',size=50),n='readBox',vis='not($currentObject/CanEdit)'),n='dvRights')))
pg.OUT.append("(ask! (widget 'Checklists.Checklist_Detail 'removeQuestion) \"Remove this question from the draft?\" \"Remove\")")
pg.OUT.append("(ask! (widget 'Checklists.Checklist_Detail 'activateVersion) \"Activate this version? New inspections use it from now on, and the active version becomes Retired.\" \"Activate\")")
p=PAGE('Checklists.Question_Edit','Question','Administrator',params={'Form':'QuestionForm'},popup=True)
p(DV('Form','QuestionForm',FORM(IN('text','QuestionForm.Code','Code *'),IN('area','QuestionForm.QuestionText','Text *'),IN('radio','QuestionForm.Severity','Severity *'),
  IN('text','QuestionForm.Points','Points *','A whole number from 1 to 25.'),IN('text','QuestionForm.SortOrder','Order *'),
  ACTS(BTN('Save','mf:Checklists.ACT_Question_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
write('scripts/gen/p_checklists.py',ROOT+'/4-checklists/21-checklists-pages.scm')
