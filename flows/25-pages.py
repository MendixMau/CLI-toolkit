import sys; sys.path.insert(0,'tools'); from pg import *
o=''; I='Inspections.'; IE=I+'Inspection'; X='Enforcement.'; P_=I+'Penalty'
IN=(I+'Penalty_Inspection',IE,I+'Inspection_Establishment','Core.Establishment','Core.Establishment.Name')
R=['Lead','Legal','Contact','Auditor']
p=Page(X+'Penalty_Overview','Penalties','Penalties',roles=R,url='penalties')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Penalties',mode='h1',name='heading'),p.t('Newest number first. The amount is the amount due once a penalty is approved.',cls='sp-sub'))),
 p.c('sp-card',p.grid(P_,[('Number','Number'),('Establishment',IN,'w2'),('State','State','badge'),('Amount (EUR)','AmountShown','right'),('Due date','DueDate','date')],sort=['Number desc'],click=click(X+'Penalty_View',Penalty='@ROW'),empty='No penalty matches.',search=('Search number or establishment',['Number',IN]),drops=[('State','State')],name='penaltyGrid')))
p=Page(X+'Penalty_View','Penalties','Penalty',[('Penalty',P_)],R); A=PP('Penalty')
def b(cap,flow,v,style='default',to=['Legal']): return p.btn(cap,mf(X+flow,Penalty=A),style,vis='$currentObject/'+v,to=to)
nxt=p.c('sp-next',p.c('sp-nexttext',p.t('{1}',"if $currentObject/NextTitle = empty then '' else $currentObject/NextTitle",cls='sp-nexttitle',name='nextTitle'),p.t('{1}',"if $currentObject/NextDetail = empty then '' else $currentObject/NextDetail",cls='sp-sub',name='nextDetail')),
 p.c('sp-bar',b('Approve','ACT_Penalty_Approve','CanApprove','primary',['Lead','Legal']),b('Return','ACT_Penalty_ReturnForm','CanReturn',to=['Lead','Legal']),b('Propose','ACT_Penalty_Propose','CanPropose','primary'),b('Change','ACT_Penalty_ChangeForm','CanChange'),b('Withdraw','ACT_Penalty_WithdrawForm','CanWithdraw'),b('Settle','ACT_Penalty_SettleForm','CanSettle','primary'),b('Cancel penalty','ACT_Penalty_Cancel','CanCancel','danger')),name='nextStep')
o+=p.out(p.dv(mfs(X+'DS_Penalty_Now',Penalty=PP('Penalty')),
 p.c('sp-head',p.c('sp-titles',p.btn('Back',CLOSE,cls='sp-back'),p.t('Penalty {1}',TX('Number'),mode='h1',name='heading'),p.t('Inspection {1}, {2}',f'$currentObject/{I}Penalty_Inspection/{IE}/Number',f'$currentObject/{I}Penalty_Inspection/{IE}/{I}Inspection_Establishment/Core.Establishment/Name',cls='sp-sub')),p.badge('State')),
 p.dv(mfs(X+'DS_PenaltyView',Penalty=A),nxt,name='penaltyView'),
 p.c('sp-card',p.kv(('Amount (EUR)',N('Amount')),('Due date',D('DueDate')),('Late surcharge (EUR)',N('LateSurcharge')),('Amount due (EUR)',N('AmountDue')))),
 p.c('',p.c('sp-card',p.t('Calculation',mode='h2'),p.dv(mfs(X+'DS_PenaltyView',Penalty=A),p.t('{1}',TX('Formula'),cls='sp-formula',name='formula'),name='formulaView'),
   p.kv(('Base B (EUR)',N('BaseAmount')),('Size factor F','toString($currentObject/SizeFactor)'),('Repeat surcharge R',"if $currentObject/RepeatSurcharge then 'Yes, 1.25' else 'No'"),('Working days overdue n',N('WorkingDaysOverdue')),('Adjustment p (%)',N('AdjustmentPct')),('Reason for the adjustment',TX('AdjustmentReason')))),
  p.c('sp-card',p.t('People and dates',mode='h2'),p.kv(('Proposed by',TX('ProposedByName')),('First approval by',TX('FirstApproverName')),('Second approval by',TX('SecondApproverName')),('Final approval',D('FinalApprovalDate')),('Settled on',D('SettledOn'))),p.kv(('Motivation',TX('Motivation')),('Last return reason',TX('LastReturnReason'),'$currentObject/LastReturnReason != empty'),cls='sp-kvwide')),to=['Lead','Legal','Auditor'],name='staffPart'),name='penaltyData'))
F=X+'PenaltyForm.'
p=Page(X+'Penalty_Edit','Penalties','Change penalty',[('Form',X+'PenaltyForm')],['Legal'],popup=True)
o+=p.out(p.dv(pp(('Form',X+'PenaltyForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),f'(text-box pctBox {F}AdjustmentPct "Adjustment (%), from -20 to 20")',f'(text-box reasonBox {F}AdjustmentReason "Reason for the adjustment")',f'(text-area motivationBox {F}Motivation "Motivation")',foot=[p.btn('Save',mf(X+'ACT_Penalty_Save',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
p=Page(X+'Penalty_Settle','Penalties','Settle penalty',[('Form',X+'PenaltyForm')],['Legal'],popup=True)
o+=p.out(p.dv(pp(('Form',X+'PenaltyForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),f'(date-picker settledBox {F}SettledOn "Settlement date")',foot=[p.btn('Settle',mf(X+'ACT_Penalty_Settle',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
# on the inspection and the reason pop-up
v=Page(I+'Inspection_View','x','x')
v.c('',v.grid(P_,[('Number','Number'),('State','State','badge'),('Amount (EUR)','AmountShown','right'),('Due date','DueDate','date')],xpath=f'[{I}Penalty_Inspection = $Inspection]',sort=['Number desc'],click=click(X+'Penalty_View',Penalty='@ROW'),empty='No penalty.',name='penalty'))
o+=f"(for-each remove-element! (select (widget '{I}Inspection_View 'penaltyHolder) (selector Pages$DivContainer (part widgets))))\n"+'\n'.join(v.post)+'\n'
o+=f'''(if (not (widget-named? '{I}Inspection_View 'createPenalty)) (add-widget! (widget '{I}Inspection_View 'createPenaltyHolder) (action-button 'createPenalty "Create penalty" (microflow-action '{X}ACT_Penalty_Create '(Inspection (page-parameter Inspection))) 'primary)))
(if (not (widget-named? '{I}Reason_Popup 'confirmPenalty)) (add-widget! (widget '{I}Reason_Popup (string->symbol (property (car (select '{I}Reason_Popup (selector Pages$Page (descendant Pages$DataView)))) 'name))) (action-button 'confirmPenalty "Confirm" (microflow-action '{X}ACT_PenaltyReason_Confirm '(Form (page-parameter Form))) 'primary) 'footer))
(set-widget! (widget '{I}Reason_Popup 'confirmPenalty) '(visible "$currentObject/ForPenalty") '(visible-to {I}Lead {I}Legal))
(set-widget! (widget '{I}Inspection_View 'createPenaltyHolder) '(visible-to {I}Legal))
'''
print(o)
