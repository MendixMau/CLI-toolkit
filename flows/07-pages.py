import sys; sys.path.insert(0,'tools'); from pg import *
o=''
E='Core.Establishment'
DIS=('Core.Establishment_District','Core.District','Core.District.Name')
p=Page('Core.Establishment_Overview','Establishments','Establishments',roles=['Inspector','Lead','Legal','Auditor','Admin'],url='establishments')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Establishments',mode='h1',name='heading'),p.t('Everything you may see, by code',cls='sp-sub')),p.c('sp-bar',p.btn('New establishment',mf('Core.ACT_Establishment_New'),'primary',to=['Lead']))),
 p.c('sp-card',p.grid(E,[('Code','Code'),('Name','Name','w2'),('District',DIS),('Risk class','RiskClass'),('Rating','CurrentRating','badge none=Not rated'),('Next due date','NextDueDate','date')],sort=['Code'],click=click('Core.Establishment_View',Establishment='@ROW'),empty='No establishment matches.',search=('Search code or name',['Code','Name']),drops=[('Rating','CurrentRating'),('Risk class','RiskClass')],name='establishmentGrid')))
p=Page('Core.Establishment_View','Establishments','Establishment',[('Establishment',E)],['Inspector','Lead','Legal','Contact','Auditor','Admin'])
IE='Inspections.Inspection'
o+=p.out(p.dv(mfs('Core.DS_Establishment_Now',Establishment=PP('Establishment')),
 p.c('sp-head',p.c('sp-titles',p.btn('Back',CLOSE,cls='sp-back'),p.t('{1} {2}',TX('Code'),TX('Name'),mode='h1',name='heading'),p.t('{1}',TX('Address'),cls='sp-sub')),
  p.dv(mfs('Core.DS_EstablishmentFlags',Establishment=PP('Establishment')),p.c('sp-bar',p.btn('Change',mf('Core.ACT_Establishment_Change',Establishment=PP('Establishment')),vis='$currentObject/MayChange',to=['Lead'])),name='flagsTop',cls='sp-inline')),
 p.c('sp-card',p.kv(('District','$currentObject/Core.Establishment_District/Core.District/Name'),('Type',EN('EstType')),('Risk class',EN('RiskClass')),('Size',EN('Size')),('Current rating',"if $currentObject/CurrentRating = empty then 'Not rated' else getCaption($currentObject/CurrentRating)"),('Next due date',D('NextDueDate'))))),
 p.dv(mfs('Core.DS_EstablishmentFlags',Establishment=PP('Establishment')),
  p.c('sp-note',p.t('{1}',TX('Note')),vis='$currentObject/Note != empty'),
  p.c('sp-card',p.c('sp-head',p.t('Contacts',mode='h2'),p.btn('Link a contact',mf('Core.ACT_ContactLink_New',Establishment=PP('Establishment')),to=['Admin'])),
   p.grid('Core.ContactLink',[('Contact','ContactFullName'),('User name','ContactUserName')],xpath='[Core.ContactLink_Establishment = $Establishment]',sort=['ContactFullName'],empty='No contact is linked.',buttons=["(action-button 'removeLink \"Remove link\" (microflow-action 'Core.ACT_ContactLink_Remove '(ContactLink (list-row contactGrid))))"],name='contactGrid'),vis='$currentObject/ShowContacts',to=['Lead','Auditor','Admin']),
  p.c('sp-card',p.t('Inspections',mode='h2'),p.c('sp-grid-later',name='inspectionsHolder'),vis='$currentObject/ShowInspections',to=['Inspector','Lead','Legal','Contact','Auditor']),name='flagsMain'))
o+="(set-widget! (widget 'Core.Establishment_View 'removeLink) '(visible-to Core.Admin))\n"
p=Page('Core.Establishment_Edit','Establishments','Establishment',[('Form','Core.EstablishmentForm')],['Lead'],popup=True)
F='Core.EstablishmentForm.'
o+=p.out(p.dv(pp(('Form','Core.EstablishmentForm')),p.t('{1}',TX('Title'),mode='h2',name='heading'),f'(text-box nameBox {F}Name "Name")',f'(text-box addressBox {F}Address "Address")',f'(combo-box typeBox {F}EstType (label "Type"))',f'(radio-buttons riskBox {F}RiskClass "Risk class")',f'(radio-buttons sizeBox {F}Size "Size")',foot=[p.btn('Save',mf('Core.ACT_Establishment_Save',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
p=Page('Core.ContactLink_Edit','Establishments','Link a contact',[('Form','Core.ContactLinkForm')],['Admin'],popup=True)
o+=p.out(p.dv(pp(('Form','Core.ContactLinkForm')),p.t('Link a contact',mode='h2',name='heading'),p.t('{1}',TX('EstablishmentLabel'),cls='sp-sub'),'(combo-box contactBox Core.ContactLinkForm_Contact Core.UserProfile.FullName (label "Business contact"))',foot=[p.btn('Link',mf('Core.ACT_ContactLink_Save',Form=PP('Form')),'primary'),p.btn('Cancel',CLOSE)]))
o+=f'''(define distf (add-pluggable-widget! (widget-value (widget 'Core.Establishment_Overview 'establishmentGrid) "filtersPlaceholder") "com.mendix.widget.web.datagridtextfilter.DatagridTextFilter" 'districtFilter))
(set-widget-value! distf "attrChoice" "linked")
(set-widget-value! distf "placeholder" "District")
'''
o+=pa('(add-widget-object! (widget-value distf "attributes"))','attribute',DIS)+'\n'
print(o)
