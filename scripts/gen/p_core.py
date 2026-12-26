from pg import *
import pg
with_=None
p=PAGE('Core.Administration','Administration','Administrator',url='administration',nav='administration')
p(HEAD('Administration'),
  '(list-view settingsList (database-source Core.AppSettings) (class "sp-plainlist") %s)'%CARD('Settings',
    FACTS(FACT('Laboratory address','{1}','AppSettings.LabBaseUrl'),
      FACT('Automatic synchronisation','{1}',"=if $currentObject/AutoSync then 'On, every 10 minutes' else 'Off'"),
      FACT('Rate Critical (EUR)','{1}','AppSettings.RateCritical:n0'),FACT('Rate Major (EUR)','{1}','AppSettings.RateMajor:n0'),
      FACT('Rate Minor (EUR)','{1}','AppSettings.RateMinor:n0'),FACT('Second approval from (EUR)','{1}','AppSettings.SecondApprovalThreshold:n0')),
    ACTS(BTN('Change settings','mf:Core.ACT_Settings_Open','primary',n='changeSettings'))),
  CARD('Holidays',
    GRID('holidayGrid','Holiday','sort HolidayDate',[('date','Date','HolidayDate:date','nowrap'),('name','Name','Name'),
      ('action','Action',[BTN('Remove','mf:Core.ACT_Holiday_Remove','danger',n='removeHoliday')],'fit')],
      'No holidays yet. Only weekends count as days off.'),
    ACTS(BTN('Add holiday','mf:Core.ACT_Holiday_Open',n='addHoliday'))),
  CARD('Other tasks',ACTS(BTN('Daily processing','page:Oversight.DailyRun',n='goDaily'),BTN('Contact links, at the establishment','page:Establishments.Establishment_Overview',n='goLinks'),BTN('Laboratory log','page:Laboratory.LabLog_Overview',n='goLabLog')),n='otherTasks'))
pg.cur and None
pg.OUT.append("(ask! (widget 'Core.Administration 'removeHoliday) \"Remove this holiday? Working days are counted without it from now on.\" \"Remove\")")
p=PAGE('Core.Holiday_New','Add holiday','Administrator',params={'Form':'HolidayForm'},popup=True)
p(DV('Form','HolidayForm',FORM(IN('date','HolidayForm.HolidayDate','Date *'),IN('text','HolidayForm.Name','Name *'),
  ACTS(BTN('Save','mf:Core.ACT_Holiday_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
p=PAGE('Core.Settings_Edit','Change settings','Administrator',params={'Form':'SettingsForm'},popup=True)
p(DV('Form','SettingsForm',FORM(IN('text','SettingsForm.LabBaseUrl','Laboratory address *','Used from the next call.'),
  IN('radio','SettingsForm.AutoSync','Automatic synchronisation, every 10 minutes *'),
  IN('text','SettingsForm.RateCritical','Rate per Critical action (EUR) *'),IN('text','SettingsForm.RateMajor','Rate per Major action (EUR) *'),
  IN('text','SettingsForm.RateMinor','Rate per Minor action (EUR) *'),IN('text','SettingsForm.SecondApprovalThreshold','Second approval from (EUR) *'),
  ACTS(BTN('Save','mf:Core.ACT_Settings_Save','primary',n='saveButton'),BTN('Cancel','cancel',n='cancelButton')))))
p=PAGE('Core.AuditTrail','Audit trail','Auditor Administrator',url='audit-trail',nav='audit')
p(HEAD('Audit trail'),GRID('auditGrid','AuditLine','sort LoggedAt desc',[('time','Time (UTC)','LoggedAt:dt','nowrap'),('user','User name','UserName','nowrap fit'),
  ('kind','Kind','RecordKind','nowrap fit'),('record','Number','RecordNumber','nowrap fit'),('event','Event','EventName','nowrap fit'),('old','Old state','OldState','nowrap fit'),('new','New state','NewState','nowrap fit'),('detail','Detail','Detail')],
  'No audit lines match these filters.',filters=[('drop','RecordKind','Record kind: any'),('text','RecordNumber','Record number'),('text','UserName','User name')]))
write('scripts/gen/p_core.py',ROOT+'/1-core/21-core-pages.scm')
