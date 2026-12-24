import sys; sys.path.insert(0,'tools'); from pg import *
o=''
p=Page('Core.Holiday_Overview','Administration','Holidays',roles=['Auditor','Admin'],url='holidays')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Holidays',mode='h1',name='heading'),p.t('A holiday is no working day. Dates that were set already do not move.',cls='sp-sub'))),
 p.c('sp-card',p.t('Add a holiday',mode='h2'),p.dv(mfs('Core.DS_HolidayForm'),p.c('sp-filters','(date-picker dayBox Core.HolidayForm.Day "Date")','(text-box nameBox Core.HolidayForm.Name "Name")',p.btn('Add holiday',mf('Core.ACT_Holiday_Add'),'primary')),name='holidayForm'),to=['Admin']),
 p.c('sp-card',p.grid('Core.Holiday',[('Date','Day','date'),('Name','Name','w2')],sort=['Day'],empty='No holiday is entered.',buttons=["(action-button 'removeHoliday \"Remove\" (microflow-action 'Core.ACT_Holiday_Remove '(Holiday (list-row holidayGrid))))"],name='holidayGrid')))
o+="(set-widget! (widget 'Core.Holiday_Overview 'removeHoliday) '(visible-to Core.Admin))\n"
S='Core.SettingsForm.'
p=Page('Core.Admin_Settings','Administration','Settings',roles=['Auditor','Admin'],url='settings')
o+=p.out(p.c('sp-head',p.c('sp-titles',p.t('Settings',mode='h1',name='heading'),p.t('A change counts from the next use.',cls='sp-sub'))),
 p.c('sp-card',p.dv(mfs('Core.DS_SettingsForm'),p.t('Laboratory',mode='h2'),f'(text-box urlBox {S}BaseUrl "Laboratory base URL")',f'(check-box autoBox {S}AutoSync "Synchronise with the laboratory every 10 minutes")',p.t('Penalties',mode='h2'),p.c('sp-kv',f'(text-box rateCriticalBox {S}RateCritical "Rate Critical (EUR)")',f'(text-box rateMajorBox {S}RateMajor "Rate Major (EUR)")',f'(text-box rateMinorBox {S}RateMinor "Rate Minor (EUR)")',f'(text-box thresholdBox {S}Threshold "Second approval from (EUR)")'),p.btn('Save settings',mf('Core.ACT_Settings_Save'),'primary',to=['Admin']),name='settingsForm')))
o+="(set-entity-access! 'Core.SettingsForm '((grant Core.SettingsForm (Core.Admin) read-write) (grant Core.SettingsForm (Core.Auditor) read-only)))\n"
print(o)
