import sys; sys.path.insert(0,'tools'); from pg import *
o=''; I='Inspections.'; IE=I+'Inspection'
CO="'[%CurrentObject%]'"
# the inspections of an establishment, on Core.Establishment_View
p=Page('Core.Establishment_View','x','x')
p.c('',p.grid(IE,[('Number','Number'),('Type','InspectionType'),('State','State','badge'),('Planned','PlannedDate','date'),('Inspection date','InspectionDate','date'),('Final score','ScoreText','right'),('Rating','Rating','badge')],xpath=f'[{I}Inspection_Establishment = $Establishment]',sort=['Number desc'],click=click(I+'Inspection_View',Inspection='@ROW'),empty='No inspection to show.',name='inspections'))
o+="(for-each remove-element! (select (widget 'Core.Establishment_View 'inspectionsHolder) (selector Pages$DivContainer (part widgets))))\n"+'\n'.join(p.post)+'\n'
o+="(if (not (widget-named? 'Core.Establishment_View 'planHere)) (add-widget! (widget 'Core.Establishment_View 'spBar) (action-button 'planHere \"Plan inspection\" (microflow-action 'Inspections.ACT_Plan_ForEstablishment '(Establishment (page-parameter Establishment))) 'primary)))\n(set-widget! (widget 'Core.Establishment_View 'planHere) '(visible-to Core.Lead) '(visible \"$currentObject/MayChange\"))\n"
p=Page(I+'MyEstablishments','Contacts','My establishments',roles=['Contact'],url='my-establishments')
CL=[]
def rows(name,ent,xp,sort,left,right,page,param,empty):
    CL.append(f"(set-widget! (widget 'Inspections.MyEstablishments '{name}) (list 'clickAction (show-page-action '{page} '({param} (list-row {name})))))")
    return f'(list-view {name} (database-source {ent} "{xp}" (sort {ent}.{sort})) (page-size 50) (class "sp-list")\n '+p.c('sp-row',p.c('',*left,name=p.nm(name+' left')),p.c('',*right,name=p.nm(name+' right')))+')'
est=f'(list-view establishmentList (database-source Core.Establishment (sort Core.Establishment.Code)) (page-size 50) (class "sp-list")\n '+p.c('sp-card',p.t('{1} {2}',TX('Code'),TX('Name'),mode='h2'),p.kv(('Rating',"if $currentObject/CurrentRating = empty then 'Not rated' else getCaption($currentObject/CurrentRating)"),('Next due date',D('NextDueDate'))),
 p.t('Actions to do',mode='h3'),rows('todoList',I+'CorrectiveAction',f"[{I}CorrectiveAction_Inspection/{IE}/{I}Inspection_Establishment = {CO}][State != 'Verified']",'Deadline',[p.t('{1} {2}',TX('Number'),TX('Description')),p.t('Deadline {1}',D('Deadline'),cls='sp-sub')],[p.badge('State')],I+'Action_View','CorrectiveAction',''),
 p.t('Results',mode='h3'),rows('resultList',IE,f"[{I}Inspection_Establishment = {CO}]",'Number descending',[p.t('{1} of {2}',TX('Number'),D('InspectionDate')),p.t('Final score {1}, rating {2}',TX('ScoreText'),EN('Rating'),cls='sp-sub')],[p.badge('State')],I+'Inspection_View','Inspection',''),
 p.t('Penalties',mode='h3'),rows('penaltyList',I+'Penalty',f"[{I}Penalty_Inspection/{IE}/{I}Inspection_Establishment = {CO}]",'Number descending',[p.t('{1}: EUR {2}',TX('Number'),N('AmountDue')),p.t('Due {1}',D('DueDate'),cls='sp-sub')],[p.badge('State')],'Enforcement.Penalty_View','Penalty',''))+')'
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('My establishments',mode='h1',name='heading'),p.t('What must be done and by when. Tap a line to open it.',cls='sp-sub'))),est,p.dv(mfs(I+'DS_ContactNote'),p.c('sp-note',p.t('{1}',TX('Note')),vis='$currentObject/Note != empty'),name='noteView'))
print(o+'\n'.join(CL))
