from pg import *
import pg
ST='Inspector TeamLead LegalOfficer Auditor'
O='$currentObject/'
def opt(e,none='none yet'): return "=if %s = empty or %s = '' then '%s' else %s"%(e,e,none,e)
p=PAGE('Laboratory.Sample_Detail','Sample',ST,params={'Sample':'Sample'},nav='inspections')
LG=lambda n,src,empty,withs,flt=None: GRID(n,'LabLogLine',src,[('time','Time (UTC)','LoggedAt:dt','nowrap'),('call','Call','CallName')]+([('sample','Sample','SampleNumber')] if withs else [])+[('attempt','Attempt','Attempt','right'),('outcome','Outcome','Outcome:badge'),('http','HTTP status','HttpStatus','right'),('detail','Detail','Detail')],empty,**({'filters':flt} if flt else {}))
p(DV('Sample','Sample',DVM('Laboratory.SUB_Sample_Rights(Sample=$Sample)',
  HEAD(B(DV('Sample','Sample',B(H1('{1} {2}','Sample.SampleNumber','Sample.ProductName'),BADGE('Sample.State'),cls='sp-title'),n='dvHead'),cls='sp-headwrap'),
    ACTS(BTN('Cancel sample','mf:Laboratory.ACT_Sample_CancelOpen(Sample=$Sample)','danger',n='cancelSample',vis='$currentObject/CanCancel'))),
  CARD('',T('Next step',cls='sp-label'),H2('{1}','SampleRights.NextTitle',n='nextTitle'),T('{1}','SampleRights.NextText',cls='sp-prewrap',n='nextText'),
    ACTS(BTN('Edit sample','mf:Laboratory.ACT_Sample_Open(Sample=$Sample)',n='editSample',vis='$currentObject/CanEdit'),
      BTN('Hand in','mf:Laboratory.ACT_Sample_HandIn(Sample=$Sample)','primary',n='handInSample',vis='$currentObject/CanHandIn'),
      BTN('Synchronise with laboratory','mf:Laboratory.ACT_Lab_Synchronise()',n='synchronise',vis='$currentObject/CanSynchronise')),n='nextCard',cls='sp-next'),
  B(B(CARD('Data',DV('Sample','Sample',FACTS(FACT('Inspection','{1}','Sample|Sample_Inspection>InspectionNumber'),FACT('Test','{1}','Sample.TestType'),FACT('Taken at (UTC)','{1}','Sample.TakenAt:dt'),FACT('Attempts','{1}','Sample.Attempts'),
      FACT('Laboratory reference','{1}',opt(O+'LabReference','none')),FACT('Handed in at (UTC)','{1}',"=if $currentObject/HandedInAt = empty then 'not accepted yet' else formatDateTime($currentObject/HandedInAt,'dd MMM yyyy HH:mm')"),FACT('Last error','{1}',opt(O+'LastError','none'),vis='$currentObject/State != #SampleState.Cancelled'),FACT('Reason of cancelling','{1}','Sample.CancellationReason',vis='$currentObject/State = #SampleState.Cancelled')),n='dvData'),
      ACTS(BTN('Open inspection','mf:Laboratory.ACT_Sample_Inspection(Sample=$Sample)',n='openInspection')),n='dataCard'),cls='sp-stack'),
    B(CARD('Result',DV('Sample','Sample',FACTS(FACT('Result','',badge='Sample.Result',vis='$currentObject/Result != empty'),FACT('Result','none yet',vis='$currentObject/Result = empty'),FACT('Measured value','{1}',opt(O+'MeasuredValue')),FACT('Limit','{1}',opt(O+'LimitValue')),FACT('Unit','{1}',opt(O+'Unit'))),n='dvResult'),n='resultCard'),cls='sp-stack'),cls='sp-two'),
  CARD('Laboratory log',LG('sampleLog','[@LabLogLine_Sample = $Sample] sort LoggedAt desc','There are no laboratory calls for this sample.',False),n='logCard'),n='dvRights')))
p=PAGE('Laboratory.Sample_Edit','Sample','Inspector',params={'Form':'SampleForm'},popup=True)
p(DV('Form','SampleForm',FORM(T('{1}','SampleForm.Subject',cls='sp-label'),IN('text','SampleForm.ProductName','Product name *','At most 100 characters.'),IN('radio','SampleForm.TestType','Test type *'),IN('datetime','SampleForm.TakenAt','Taken at (UTC) *'),
  ACTS(BTN('Save','mf:Laboratory.ACT_Sample_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
p=PAGE('Laboratory.Sample_Cancel','Cancel sample','Inspector TeamLead',params={'Form':'SampleForm'},popup=True)
p(DV('Form','SampleForm',FORM(T('{1}','SampleForm.Subject',cls='sp-prewrap'),IN('area','SampleForm.Reason','Reason *'),
  ACTS(BTN('Cancel sample','mf:Laboratory.ACT_Sample_Cancel','danger',n='confirmCancel'),BTN('Back','cancel',n='cancelButton')))))
p=PAGE('Laboratory.LabLog_Overview','Laboratory log','Auditor Administrator',url='laboratory-log',nav='lablog')
p(HEAD('Laboratory log',ACTS(BTN('Synchronise with laboratory','mf:Laboratory.ACT_Lab_Synchronise()','primary',n='synchronise',roles='Laboratory.Administrator'))),
  LG('labLogGrid','sort LoggedAt desc','No calls to the laboratory yet, or none match these filters.',True,[('text','SampleNumber','Search sample'),('drop','CallName','Call: any'),('drop','Outcome','Outcome: any')]))
write('scripts/gen/p_laboratory.py',pg.ROOT+'/6-laboratory/21-laboratory-pages.scm')
