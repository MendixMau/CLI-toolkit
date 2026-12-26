from pg import *
import pg
ALL='Inspector TeamLead LegalOfficer Auditor Administrator'
def lab(a): return "=if $currentObject/%s = empty then 'Not rated' else getCaption($currentObject/%s)"%(a,a)
p=PAGE('Establishments.Establishment_Overview','Establishments',ALL,url='establishments',nav='establishments')
p(HEAD('Establishments',BTN('Add establishment','mf:Establishments.ACT_Establishment_New','primary',n='addEstablishment',roles='Establishments.TeamLead')),
  GRID('establishmentGrid','Establishment','sort Code',[('code','Code',[LINK('Establishment.Code','page:Establishments.Establishment_Detail',n='openEstablishment')],'fit'),('name','Name','Name'),
   ('district','District','Establishment_District>Name'),('risk','Risk class','RiskClass'),('rating','Rating','CurrentRating:badge'),('nextdue','Next due','NextDueDate:date','nowrap')],
   'No establishments match these filters.',filters=[('text','Code','Search code'),('text','Name','Search name'),('ref','Establishment_District>Name','District: any'),('drop','RiskClass','Risk class: any'),('drop','CurrentRating','Rating: any')]))
CS='[@ContactLink_Establishment = $Establishment] sort LinkedOn'; CC=[('name','Contact','ContactLink_Profile>FullName'),('linked','Linked on','LinkedOn:date','nowrap')]
p=PAGE('Establishments.Establishment_Detail','Establishment',ALL,params={'Establishment':'Establishment'},nav='establishments')
R='$currentObject/'
def lb(t): return T(t,cls='sp-label')
p(DV('Establishment','Establishment',
  DVM('Establishments.SUB_Establishment_Rights(Establishment=$Establishment)',
   HEAD(B(DV('Establishment','Establishment',B(H1('{1} {2}','Establishment.Code','Establishment.Name'),BADGE('Establishment.CurrentRating'),cls='sp-title'),n='dvHead'),cls='sp-headwrap'),
    ACTS(BTN('Plan inspection','mf:Inspections.ACT_Inspection_PlanOpen(Establishment=$Establishment)','primary',n='planInspection',vis='$currentObject/CanPlan'),BTN('Edit','mf:Establishments.ACT_Establishment_Open(Establishment=$Establishment)',n='editEstablishment',vis='$currentObject/CanEdit'),
     BTN('Declare conflict','mf:Establishments.ACT_Conflict_NewFor(Establishment=$Establishment)',n='declareConflict',vis='$currentObject/CanDeclare'))),
   T('{1}','EstablishmentRights.Hint',cls='sp-warnbox',vis="$currentObject/Hint != ''",n='conflictHint'),n='dvRights'),
  CARD('Data',FACTS(FACT('Next due date','{1}',"=formatDateTime($currentObject/NextDueDate,'dd MMM yyyy') + (if $currentObject/NextDueDate < [%BeginOfCurrentDayUTC%] then ', overdue' else '')"),FACT('Current rating','',badge='Establishment.CurrentRating'),FACT('Risk class','{1}','Establishment.RiskClass'),
    FACT('Size','{1}','Establishment.SizeClass'),FACT('Type','{1}','Establishment.Kind'),FACT('District','{1}','Establishment|Establishment_District>Name'),FACT('Address','{1}','Establishment.Address'))),
  CARD('Inspections',GRID('inspectionGrid','Inspection','[@Inspection_Establishment = $Establishment] sort InspectionNumber desc',[('number','Number',[LINK('Inspection.InspectionNumber','page:Inspections.Inspection_Detail',n='openInspection')],'fit'),('type','Inspection type','InspectionType'),
    ('state','State','State:badge'),('planned','Planned','PlannedDate:date','nowrap'),('score','Final score','FinalScore:n1','right'),('rating','Inspection rating','Rating:badge')],'No inspections to show for this establishment.'),roles='Establishments.Inspector Establishments.TeamLead Establishments.LegalOfficer Establishments.Auditor',n='inspectionCard'),
  CARD('Business contacts',GRID('contactGrid','ContactLink',CS,CC,'No business contact is linked yet.'),roles='Establishments.TeamLead Establishments.Auditor',n='contactCard'),
  CARD('Business contacts',GRID('contactAdminGrid','ContactLink',CS,CC+[('action','Action',[BTN('Remove','mf:Establishments.ACT_ContactLink_Remove','danger',n='removeLink')],'fit')],'No business contact is linked yet.'),
    ACTS(BTN('Add contact','mf:Establishments.ACT_ContactLink_Open(Establishment=$Establishment)',n='addContact')),roles='Establishments.Administrator',n='contactAdminCard')))
pg.OUT.append("(ask! (widget 'Establishments.Establishment_Detail 'removeLink) \"Remove this link? The contact no longer sees this establishment.\" \"Remove\")")
p=PAGE('Establishments.Establishment_Edit','Establishment','TeamLead',params={'Form':'EstablishmentForm'},popup=True)
p(DV('Form','EstablishmentForm',FORM(T('{1}','EstablishmentForm.Subject',cls='sp-label'),IN('text','EstablishmentForm.Name','Name *'),IN('text','EstablishmentForm.Address','Address *'),
  IN('combo','EstablishmentForm.Kind','Type *'),IN('combo','EstablishmentForm.RiskClass','Risk class *'),IN('combo','EstablishmentForm.SizeClass','Size *'),
  ACTS(BTN('Save','mf:Establishments.ACT_Establishment_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
p=PAGE('Establishments.ContactLink_New','Add contact','Administrator',params={'Form':'ContactLinkForm'},popup=True)
p(DV('Form','ContactLinkForm',FORM(T('{1}','ContactLinkForm.EstablishmentName',cls='sp-label'),
  PICK('ContactLinkForm_Profile','FullName','Business contact *',"[RoleName = 'BusinessContact'] sort FullName"),
  ACTS(BTN('Save','mf:Establishments.ACT_ContactLink_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
KC=lambda: [('estab','Establishment',"Conflict_Establishment>Code"),('name','Name','Conflict_Establishment>Name'),('person','Person','Conflict_Profile>FullName'),('active','Active',[T('{1}',"=if $currentObject/Active then 'Yes' else 'No'",cls='ham-badge',mode='text',dyn="if $currentObject/Active then 'ham-status-Overdue' else 'ham-status-Closed'")],'fit'),
   ('start','Since','StartDate:date','nowrap'),('end','Until','EndDate:date','nowrap'),('reason','Reason','Reason'),('endreason','End reason','EndReason')]
p=PAGE('Establishments.Conflict_Overview','Conflicts of interest',ALL,url='conflicts',nav='conflicts')
p(HEAD('Conflicts of interest',BTN('Declare conflict','mf:Establishments.ACT_Conflict_New','primary',n='declareConflict',roles='Establishments.Inspector Establishments.TeamLead Establishments.LegalOfficer')),
  B(GRID('conflictGrid','Conflict','sort StartDate desc',KC(),'No conflicts of interest declared.'),n='conflictBox',roles='Establishments.Inspector Establishments.TeamLead Establishments.LegalOfficer Establishments.Auditor'),
  B(GRID('conflictAdminGrid','Conflict','sort StartDate desc',KC()+[('action','Action',[BTN('End','mf:Establishments.ACT_Conflict_EndOpen','default',n='endConflict',vis='$currentObject/Active')],'fit')],'No conflicts of interest declared.'),n='conflictAdminBox',roles='Establishments.Administrator'))
p=PAGE('Establishments.Conflict_New','Declare a conflict of interest','Inspector TeamLead LegalOfficer',params={'Form':'ConflictForm'},popup=True)
p(DV('Form','ConflictForm',FORM(T('It starts today. You lose sight of inspections and penalties of this establishment, and planned inspections lose you as inspector. Only an administrator can end it.',cls='sp-label'),
  PICK('ConflictForm_Establishment','Name','Establishment *','sort Code'),IN('area','ConflictForm.Reason','Reason *'),
  ACTS(BTN('Declare','mf:Establishments.ACT_Conflict_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
pg.OUT.append("(caption-exp! (widget 'Establishments.Conflict_New 'pickEstablishment) \"$currentObject/Code + ' ' + $currentObject/Name\")")
p=PAGE('Establishments.Conflict_End','End conflict of interest','Administrator',params={'Form':'ConflictForm'},popup=True)
p(DV('Form','ConflictForm',FORM(T('{1}','ConflictForm.Subject'),IN('area','ConflictForm.Reason','Reason for ending *'),
  ACTS(BTN('End conflict','mf:Establishments.ACT_Conflict_End','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
write('scripts/gen/p_establishments.py',ROOT+'/3-establishments/21-establishments-pages.scm')
