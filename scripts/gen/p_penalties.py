from pg import *
import pg
ST='LegalOfficer TeamLead Auditor'
O='$currentObject/'
def opt(e,none='none yet'): return "=if %s = empty or %s = '' then '%s' else %s"%(e,e,none,e)
def optd(e,none='none yet'): return "=if %s = empty then '%s' else formatDateTime(%s,'dd MMM yyyy')"%(e,none,e)
def optn(label,a,cls=''): # a number that may be empty: two facts, one is visible
    return FACT(label,'{1}','Penalty.%s:n0'%a,vis='%s%s != empty'%(O,a)),FACT(label,'none yet',vis='%s%s = empty'%(O,a))
def who(a): return opt(O+'@Penalty_%s/Core.Profile/FullName'%a)
p=PAGE('Penalties.Penalty_Overview','Penalties',ST,url='penalties',nav='penalties')
p(HEAD('Penalties'),GRID('penaltyGrid','Penalty','sort PenaltyNumber desc',[('number','Number',[LINK('Penalty.PenaltyNumber','page:Penalties.Penalty_Detail',n='openPenalty')],'fit'),('estab','Establishment','Penalty_Inspection>Inspection_Establishment>Name'),
  ('state','State','State:badge','fit'),('duedate','Due date','DueDate:date','nowrap'),
  ('amountdue','Amount due (EUR)',[T('{1}','Penalty.Amount:n0',vis=O+'AmountDue = empty'),T('{1}','Penalty.AmountDue:n0',vis=O+'AmountDue != empty')],'right')],
  'No penalties match this filter.',filters=[('text','PenaltyNumber','Search number'),('drop','State','State: any')]))
p=PAGE('Penalties.Penalty_Detail','Penalty',ST,params={'Penalty':'Penalty'},nav='penalties')
F=lambda t,n,*f: CARD(t,DV('Penalty','Penalty',FACTS(*f),n='dv'+n),n=n)
M=lambda c,x: 'mf:Penalties.ACT_Penalty_%s(Penalty=$Penalty)'%x
p(DV('Penalty','Penalty',DVM('Penalties.SUB_Penalty_Rights(Penalty=$Penalty)',
  HEAD(B(DV('Penalty','Penalty',B(H1('{1} {2}','Penalty.PenaltyNumber','Penalty|Penalty_Inspection>Inspection_Establishment>Name'),BADGE('Penalty.State'),cls='sp-title'),n='dvHead'),cls='sp-headwrap'),
    ACTS(BTN('Cancel draft',M(0,'Cancel'),'danger',n='cancelDraft',vis=O+'CanCancel'))),
  CARD('',T('Next step',cls='sp-label'),H2('{1}','PenaltyRights.NextTitle',n='nextTitle'),T('{1}','PenaltyRights.NextText',cls='sp-prewrap',n='nextText'),
    ACTS(BTN('Change draft',M(0,'EditOpen'),n='changeDraft',vis=O+'CanEdit'),BTN('Propose',M(0,'Propose'),'primary',n='propose',vis=O+'CanPropose'),
      BTN('Approve',M(0,'FirstApprove'),'primary',n='firstApprove',vis=O+'CanFirstApprove'),BTN('Approve',M(0,'SecondApprove'),'primary',n='secondApprove',vis=O+'CanSecondApprove'),
      BTN('Return',M(0,'ReturnOpen'),n='returnPenalty',vis=O+'CanReturn'),BTN('Withdraw',M(0,'WithdrawOpen'),n='withdraw',vis=O+'CanWithdraw'),
      BTN('Settle',M(0,'SettleOpen'),'primary',n='settle',vis=O+'CanSettle')),n='nextCard',cls='sp-next'),
  B(B(F('Calculation','calculationCard',FACT('Amount (EUR)','{1}','Penalty.Amount:n0'),FACT('Base for the overdue actions (EUR)','{1}','Penalty.BaseAmount:n0'),FACT('Size factor','{1}','Penalty.SizeFactor:n2'),
      FACT('Repeat factor','{1}',"=if $currentObject/RepeatSurcharge then '1.25, the establishment had a penalty in the last 24 months' else '1.00, not a repeat'"),
      FACT('Working days overdue','{1}',"=toString($currentObject/WorkingDaysOverdue) + ', factor ' + (if $currentObject/WorkingDaysOverdue >= 15 then '1.30' else '1.' + (if $currentObject/WorkingDaysOverdue < 5 then '0' else '') + toString(2 * $currentObject/WorkingDaysOverdue))"),
      FACT('Adjustment (%)','{1}','Penalty.AdjustmentPercentage'),FACT('Adjustment reason','{1}',opt(O+'AdjustmentReason','none')),FACT('Motivation','{1}',opt(O+'Motivation')),FACT('Last return reason','{1}',opt(O+'LastReturnReason','none'))),cls='sp-stack'),
    B(F('Payment','paymentCard',FACT('Final approval date','{1}',optd(O+'FinalApprovalDate')),FACT('Due date','{1}',optd(O+'DueDate')),*optn('Late surcharge (EUR)','LateSurcharge'),*optn('Amount due (EUR)','AmountDue'),FACT('Settled on','{1}',optd(O+'SettledOn'))),
      CARD('People',DV('Penalty','Penalty',FACTS(FACT('Created and proposed by','{1}',who('Creator')),FACT('First approval by','{1}',who('FirstApprover')),FACT('Second approval by','{1}',who('SecondApprover')),FACT('Inspection','{1}','Penalty|Penalty_Inspection>InspectionNumber')),n='dvpeople'),
        ACTS(BTN('Open inspection','mf:Penalties.ACT_Penalty_Inspection(Penalty=$Penalty)',n='openInspection')),n='peopleCard'),cls='sp-stack'),cls='sp-two'),n='dvRights')))
pg.OUT.append("(ask! (widget 'Penalties.Penalty_Detail 'cancelDraft) \"Cancel this draft penalty? This cannot be undone.\" \"Cancel draft\")")
p=PAGE('Penalties.Penalty_Edit','Change draft','LegalOfficer',params={'Form':'PenaltyForm'},popup=True)
p(DV('Form','PenaltyForm',FORM(T('{1}','PenaltyForm.Subject',cls='sp-label'),IN('text','PenaltyForm.AdjustmentPercentage','Adjustment (%) *','A whole number from -20 to 20.'),IN('area','PenaltyForm.AdjustmentReason','Reason for the adjustment','Mandatory when the adjustment is not 0.'),IN('area','PenaltyForm.Motivation','Motivation','Mandatory before you propose.'),
  ACTS(BTN('Save','mf:Penalties.ACT_Penalty_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
p=PAGE('Penalties.Penalty_Reason','Reason','LegalOfficer TeamLead',params={'Form':'PenaltyForm'},popup=True)
p(DV('Form','PenaltyForm',FORM(T('{1}','PenaltyForm.Subject',cls='sp-prewrap'),IN('area','PenaltyForm.Reason','Reason *'),
  ACTS(BTN('Return','mf:Penalties.ACT_Penalty_BackToDraft','primary',n='confirmReturn',vis=O+'Purpose = #PenaltyPurpose.ReturnPenalty'),BTN('Withdraw','mf:Penalties.ACT_Penalty_BackToDraft','primary',n='confirmWithdraw',vis=O+'Purpose = #PenaltyPurpose.Withdraw'),BTN('Cancel','cancel',n='cancelButton')))))
p=PAGE('Penalties.Penalty_Settle','Settle penalty','LegalOfficer',params={'Form':'PenaltyForm'},popup=True)
p(DV('Form','PenaltyForm',FORM(T('{1}','PenaltyForm.Subject',cls='sp-label'),IN('date','PenaltyForm.SettledOn','Settled on *'),
  ACTS(BTN('Settle','mf:Penalties.ACT_Penalty_Settle','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
write('scripts/gen/p_penalties.py',pg.ROOT+'/7-penalties/21-penalties-pages.scm')
