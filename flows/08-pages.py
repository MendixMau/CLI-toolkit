import sys; sys.path.insert(0,'tools'); from pg import *
o=''
EST=('Core.Conflict_Establishment','Core.Establishment','Core.Establishment.Label')
p=Page('Core.Conflict_Overview','Conflicts','Conflicts of interest',roles=['Inspector','Lead','Legal','Auditor','Admin'],url='conflicts')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Conflicts of interest',mode='h1',name='heading'),p.t('While a conflict is active, its user sees no inspections, samples, actions or penalties of that establishment.',cls='sp-sub')),p.c('sp-bar',p.btn('Declare a conflict',mf('Core.ACT_Conflict_New'),'primary',to=['Inspector','Lead','Legal']))),
 p.c('sp-card',p.grid('Core.Conflict',[('Establishment',EST,'w2'),('User','UserFullName'),('Reason','Reason','w2'),('Since','StartDate','date'),('Ended','EndDate','date'),('Reason for the end','EndReason'),('State',"=if $currentObject/IsActive then 'Active' else 'Ended'")],sort=['IsActive desc','StartDate desc'],empty='No conflict of interest is declared.',search=('Search user',['UserFullName']),buttons=["(action-button 'endConflict \"End\" (microflow-action 'Core.ACT_Conflict_EndForm '(Conflict (list-row conflictGrid))))"],name='conflictGrid')))
o+="(set-widget! (widget 'Core.Conflict_Overview 'endConflict) '(visible-to Core.Admin) '(visible \"$currentObject/IsActive\"))\n"
F='Core.ConflictForm.'
p=Page('Core.Conflict_Declare','Conflicts','Declare a conflict of interest',[('Form','Core.ConflictForm')],['Inspector','Lead','Legal'],popup=True)
o+=p.out(p.dv(pp(('Form','Core.ConflictForm')),p.t('Declare a conflict of interest',mode='h2',name='heading'),p.t('It starts today. Only an administrator can end it.',cls='sp-sub'),'(combo-box establishmentBox Core.ConflictForm_Establishment Core.Establishment.Label (label "Establishment"))',f'(text-area reasonBox {F}Reason "Reason")',foot=[p.btn('Declare',mf('Core.ACT_Conflict_Declare',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
p=Page('Core.Conflict_End','Conflicts','End a conflict of interest',[('Form','Core.ConflictForm')],['Admin'],popup=True)
o+=p.out(p.dv(pp(('Form','Core.ConflictForm')),p.t('End conflict',mode='h2',name='heading'),p.t('{1}',TX('EstablishmentLabel'),cls='sp-sub'),f'(text-area reasonBox {F}Reason "Reason")',foot=[p.btn('End conflict',mf('Core.ACT_Conflict_End',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
print(o)
