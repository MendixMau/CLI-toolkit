from dsl import *
load_domain(); t=''; F='Accounts'; ED=('Editor',); PUB=('Reader','Editor')
def no(txt,v='Form'): return [CH(v,refresh=True,Message=txt,MessageOk='false'),RET_()]
def toast(txt,kind='information'): return RAW(f'show-message {kind} {q("{1}")} {q(txt)} (non-blocking)')
t+=mf('SUB_NameInUse',{'UserName':'String'},'Boolean',[V('Low','String','toLowerCase($UserName)'),GET('A','Account','[NameLower=$Low]'),GET('U','System.User','[Name=$UserName]'),RET_("$A != empty or $U != empty or $Low = 'mxadmin'")],folder=F)
t+=mf('SUB_EnabledAccountCount',{},'Integer',[ALL('L','Account','[Active=true()]'),COUNT('N','L'),RET_('$N')],folder=F)
# strict: profile and administration; the registration form checks only the e-mail address
t+=mf('SUB_AccountForm_Problem',{'Form':'AccountForm','MaxEmail':'Integer'},'String',[
  IF("$Form/ScreenName = empty or trim($Form/ScreenName) = ''",[RET_("'Enter a screen name.'")]),IF("$Form/FullName = empty or trim($Form/FullName) = ''",[RET_("'Enter a full name.'")]),
  IF('length($Form/ScreenName) > 30 or length($Form/FullName) > 30',[RET_("'The screen name and the full name can hold at most 30 characters.'")]),
  JAVA('IsValidAddress','MailOk',Kind="'email'",Value='$Form/Email'),IF('not($MailOk)',[RET_("'Enter a valid e-mail address.'")]),IF('length($Form/Email) > $MaxEmail',[RET_("'The e-mail address can hold at most ' + toString($MaxEmail) + ' characters.'")]),
  OVER('Z','Form','AccountForm_TimeZoneRef','TimeZoneRef'),OVER('L','Form','AccountForm_LocaleRef','LocaleRef'),IF('$L = empty',[RET_("'Choose a locale.'")]),IF('$Z = empty',[RET_("'Choose a time zone.'")]),
  IF('length($Z/Code) > 20',[RET_("'The name of the time zone can hold at most 20 characters. Choose another one.'")]),RET_("''")],folder=F)
t+=mf('SUB_AccountForm_Lists',{'Form':'AccountForm','LocaleCode':'String','Zone':'String'},None,[GET('L','LocaleRef','[Code=$LocaleCode]'),GET('Z','TimeZoneRef','[Code=$Zone]'),CH('Form',AccountForm_LocaleRef='$L',AccountForm_TimeZoneRef='$Z')],folder=F)
t+=mf('SUB_Account_Create',{'UserName':'String','Password':'String','ScreenName':'String','FullName':'String','Email':'String','LocaleCode':'String','Zone':'String','IsEnabled':'Boolean','Code':'String'},'Account',[
  CALL('SUB_EnabledAccountCount','N'),ALL('Roles','System.UserRole',"[Name='Editor' or (Name='Administrator' and $N = 0)]"),
  NEW('A','Account',True,Name='$UserName',NameLower='toLowerCase($UserName)',Password='$Password',ScreenName="if $ScreenName = empty then '' else $ScreenName",FullName="if $FullName = empty then '' else $FullName",Email='$Email',LocaleCode='$LocaleCode',TimeZoneId='$Zone',DateCreated='[%CurrentDateTime%]',Active='$IsEnabled or $N = 0',ActivationCode='if $N = 0 then empty else $Code',UserRoles='$Roles'),RET_('$A')],folder=F)
OPEN=[CALL('SUB_ConfigOn','Reg',Name="'users.registration.enabled'"),CALL('SUB_EnabledAccountCount','Cnt')]
t+=mf('DS_RegisterForm',{},'AccountForm',[*OPEN,NEW('Form','AccountForm',IsNew='true',Open='$Reg or $Cnt = 0',MessageOk='true'),CALL('SUB_AccountForm_Lists',Form='$Form',LocaleCode="'en_US'",Zone="'UTC'"),RET_('$Form')],PUB,F)
t+=mf('ACT_Register',{'Form':'AccountForm'},None,[*OPEN,IF('not($Reg) and $Cnt != 0',no("'Registration is closed on this server.'")),
  IF("$Form/UserName = empty or trim($Form/UserName) = ''",no("'Enter a user name.'")),JAVA('HasOnlyLettersAndDigits','Ok',Value='$Form/UserName'),IF('not($Ok)',no("'The user name can hold only letters and digits.'")),IF('length($Form/UserName) > 30',no("'The user name can hold at most 30 characters.'")),
  JAVA('IsValidAddress','MailOk',Kind="'email'",Value='$Form/Email'),IF('not($MailOk)',no("'Enter a valid e-mail address.'")),IF('length($Form/ScreenName) > 30 or length($Form/FullName) > 30',no("'The screen name and the full name can hold at most 30 characters.'")),
  IF("$Form/Password1 = empty or $Form/Password1 = ''",no("'Enter a password.'")),IF('$Form/Password2 = empty or $Form/Password1 != $Form/Password2',no("'The two passwords are not the same.'")),
  CALL('SUB_NameInUse','Used',UserName='$Form/UserName'),IF('$Used',no("'That user name is already in use.'")),
  OVER('Z','Form','AccountForm_TimeZoneRef','TimeZoneRef'),OVER('L','Form','AccountForm_LocaleRef','LocaleRef'),
  CALL('SUB_ConfigOn','Act',Name="'user.account.email.activation'"),JAVA('NewCode','Code'),
  CALL('SUB_Account_Create','A',UserName='$Form/UserName',Password='$Form/Password1',ScreenName='$Form/ScreenName',FullName='$Form/FullName',Email='$Form/Email',LocaleCode="if $L = empty then 'en_US' else $L/Code",Zone="if $Z = empty then 'UTC' else $Z/Code",IsEnabled='not($Act)',Code='if $Act then $Code else empty'),
  CH('Form',refresh=True,UserName='empty',Password1='empty',Password2='empty',Message="''"),
  IF('$Act and $A/ActivationCode != empty',[CALL('SUB_WouldBeSent',Kind='SentKind.Mail',Handle="''",FromAddress="''",ToAddresses='$A/Email',Cc="''",Bcc="''",Subject="'Roller: Activation Code for your user account'",
     Body="'Dear ' + $A/FullName + ',\n\nTo activate your account ' + $A/Name + ', open this link:\n' + @Blog.SiteAddress + '/p/activate/' + $A/ActivationCode + '\n\nOr enter this activation code on the page ' + @Blog.SiteAddress + '/p/activate/enter : ' + $A/ActivationCode"),SHOW('Activate',Code="'pending'")],[SHOW('Activate',Code="'created'")])],PUB,F)
t+=mf('SUB_Activate',{'Form':'ActivateForm','Code':'String'},None,[IF("$Code = empty or trim($Code) = ''",no("'Enter the activation code.'")),GET('A','Account','[ActivationCode=$Code]'),IF('$A = empty',no("'This activation code is not known.'")),
  CH('A',True,Active='true',ActivationCode='empty'),CH('Form',refresh=True,MessageOk='true',NeedsCode='false',ActivationCode='empty',Message="'Your account is now active. You can sign in.'")],folder=F)
t+=mf('DS_ActivateForm',{'Code':'String'},'ActivateForm',[NEW('Form','ActivateForm',NeedsCode="$Code != 'created'",MessageOk='true',Message="if $Code = 'created' then 'Your account was created. You can sign in.' else if $Code = 'pending' then 'Your account was created. Activate it with the link in the mail, or enter the activation code here.' else ''"),
  IF("$Code != 'created' and $Code != 'pending' and $Code != 'enter'",[CALL('SUB_Activate',Form='$Form',Code='$Code')]),RET_('$Form')],PUB,F)
t+=mf('ACT_Activate',{'Form':'ActivateForm'},None,[CALL('SUB_Activate',Form='$Form',Code="if $Form/ActivationCode = empty then '' else trim($Form/ActivationCode)")],PUB,F)
t+=mf('DS_ProfileForm',{},'AccountForm',[CALL('SUB_CurrentAccount','A'),IF('$A = empty',[NEW('No','AccountForm',Open='false'),RET_('$No')]),NEW('Form','AccountForm',UserName='$A/Name',ScreenName='$A/ScreenName',FullName='$A/FullName',Email='$A/Email',MessageOk='true'),CALL('SUB_AccountForm_Lists',Form='$Form',LocaleCode='$A/LocaleCode',Zone='$A/TimeZoneId'),RET_('$Form')],ED,F)
t+=mf('ACT_Profile_Save',{'Form':'AccountForm'},None,[CALL('SUB_CurrentAccount','A'),IF('$A = empty or not($A/Active)',no("'This account cannot be changed.'")),CALL('SUB_AccountForm_Problem','P',Form='$Form',MaxEmail='40'),IF("$P != ''",no('$P')),
  V('P1','String',"if $Form/Password1 = empty then '' else $Form/Password1"),V('P2','String',"if $Form/Password2 = empty then '' else $Form/Password2"),IF('$P1 != $P2',no("'The two passwords are not the same.'")),
  OVER('Z','Form','AccountForm_TimeZoneRef','TimeZoneRef'),OVER('L','Form','AccountForm_LocaleRef','LocaleRef'),CH('A',True,ScreenName='$Form/ScreenName',FullName='$Form/FullName',Email='$Form/Email',LocaleCode='$L/Code',TimeZoneId='$Z/Code'),
  IF("$P1 != ''",[CH('A',True,Password='$P1')]),CH('Form',refresh=True,Password1='empty',Password2='empty',Message="'Your changes are saved.'",MessageOk='true')],ED,F)
# main menu
t+=mf('DS_MenuContext',{},'PageContext',[CALL('SUB_CurrentAccount','A'),CALL('SUB_ConfigOn','New',Name="'site.allowUserWeblogCreation'"),CALL('SUB_IsSiteAdmin','SA'),NEW('C','PageContext',Active="'menu'",Allowed='$A != empty and $A/Active',Flag='$New',SiteAdmin='$SA',MessageOk='true'),
  ALL('L','WeblogPermission',"[WeblogPermission_Account='[%CurrentUser%]']"),COUNT('N','L'),CH('C',Total='$N'),RET_('$C')],ED,F)
t+=mf('SUB_AdminCount',{'W':'Weblog'},'Integer',[ALL('L','WeblogPermission',"[WeblogPermission_Weblog=$W][IsPending=false()][Level='Admin']"),COUNT('N','L'),RET_('$N')],folder=F)
def menu(name,pend): return mf(name,{'Ctx':'PageContext'},'[WeblogRow]',[LIST('Rows','WeblogRow'),CALL('SUB_ConfigOn','Custom',Name="'themes.customtheme.allowed'"),
  ALL('Ps','WeblogPermission',f"[WeblogPermission_Account='[%CurrentUser%]'][IsPending={pend}()]",[('RecNo','Ascending')]),LOOP('P','Ps',[OVER('W','P','WeblogPermission_Weblog','Weblog'),CALL('SUB_WeblogRow','R',W='$W'),CALL('SUB_AdminCount','Admins',W='$W'),
   ALL('Es','WeblogEntry',"[WeblogEntry_Weblog=$W][Status='Published']"),COUNT('NE','Es'),ALL('Cs','WeblogEntryComment',"[WeblogEntryComment_WeblogEntry/WeblogEntry/WeblogEntry_Weblog=$W][Status='Approved']"),COUNT('NC','Cs'),
   CH('R',RecId='$P/RecNo',RoleLabel='getCaption($P/Level)',CanPost='$P/Level != WeblogLevel.Limited',CanAdmin='$P/Level = WeblogLevel.Admin',DesignOn='$P/Level = WeblogLevel.Admin and $Custom',CanResign='not($P/Level = WeblogLevel.Admin and $Admins = 1)',EntryCount='$NE',CommentCount='$NC'),ADD('Rows','$R')]),RET_('$Rows')],ED,F)
t+=menu('DS_Menu_Weblogs','false')+menu('DS_Menu_Invitations','true')
PERM=[GET('P','WeblogPermission',"[RecNo=$Row/RecId][IsPending=true()][WeblogPermission_Account='[%CurrentUser%]'][WeblogPermission_Account/Account/Active=true()]"),IF('$P = empty',[CALL('SUB_Say',Ctx='$Ctx',Ok='false',Text="'This invitation does not exist any more.'"),RET_()])]
t+=mf('ACT_Invitation_Accept',{'Ctx':'PageContext','Row':'WeblogRow'},None,[*PERM,CH('P',True,IsPending='false'),CALL('SUB_Say',Ctx='$Ctx',Ok='true',Text="'You are now a member of ' + $Row/Name + '.'")],ED,F)
t+=mf('ACT_Invitation_Decline',{'Ctx':'PageContext','Row':'WeblogRow'},None,[*PERM,DEL('P'),CH('Ctx',Total='$Ctx/Total - 1'),CALL('SUB_Say',Ctx='$Ctx',Ok='true',Text="'You declined the invitation for ' + $Row/Name + '.'")],ED,F)
t+=mf('ACT_Resign',{'Ctx':'PageContext'},None,[CALL('SUB_Authorize','W',Handle='$Ctx/Handle',Need='WeblogLevel.Limited'),IF('$W = empty',[CALL('SUB_Say',Ctx='$Ctx',Ok='false',Text="'You are not a member of this weblog.'"),RET_()]),
  GET('P','WeblogPermission',"[WeblogPermission_Weblog=$W][WeblogPermission_Account='[%CurrentUser%]']"),IF('$P = empty',[CALL('SUB_Say',Ctx='$Ctx',Ok='false',Text="'You are not a member of this weblog.'"),RET_()]),
  CALL('SUB_AdminCount','N',W='$W'),IF('$P/Level = WeblogLevel.Admin and not($P/IsPending) and $N = 1',[CALL('SUB_Say',Ctx='$Ctx',Ok='false',Text="'You are the only Admin of this weblog, so you cannot resign.'"),RET_()]),DEL('P'),
  SHOW('MainMenu'),toast("'You are no longer a member of ' + $W/Handle + '.'")],ED,F)
# create a weblog
t+=mf('SUB_AddCategory',{'W':'Weblog','Name':'String'},'WeblogCategory',[ALL('L','WeblogCategory','[WeblogCategory_Weblog=$W]',[('Position','Descending')],("0","1")),RAW('head Last L',Last='WeblogCategory'),NEW('K','WeblogCategory',True,Name='$Name',Position='if $Last = empty then 0 else $Last/Position + 1',WeblogCategory_Weblog='$W'),RET_('$K')],folder='Shared')
t+=mf('SUB_Weblog_AddContents',{'W':'Weblog','Owner':'Account'},None,[NEW('P','WeblogPermission',True,Level='WeblogLevel.Admin',DateCreated='[%CurrentDateTime%]',WeblogPermission_Weblog='$W',WeblogPermission_Account='$Owner'),
  CALL('SUB_AddCategory','K1',W='$W',Name="'Technology'"),CALL('SUB_AddCategory','K2',W='$W',Name="'Finance'"),CALL('SUB_AddCategory','K3',W='$W',Name="'General'"),CH('W',True,Weblog_DefaultCategory='$K1'),
  NEW('D','WeblogBookmarkFolder',True,Name="'default'",WeblogBookmarkFolder_Weblog='$W'),NEW('B1','WeblogBookmark',True,Name="'Apache Software Foundation'",Description="''",Url="'http://apache.org'",Priority='0',WeblogBookmark_WeblogBookmarkFolder='$D'),NEW('B2','WeblogBookmark',True,Name="'Apache Roller Project'",Description="''",Url="'http://roller.apache.org'",Priority='1',WeblogBookmark_WeblogBookmarkFolder='$D'),NEW('M','MediaFileDirectory',True,Name="'default'",Description="'default directory'",MediaFileDirectory_Weblog='$W'),
  ALL('Ts','PingTarget','[AutoEnabled=true()]'),LOOP('T','Ts',[NEW('AP','AutoPing',True,AutoPing_PingTarget='$T',AutoPing_Weblog='$W')])],folder='Shared')
t+=mf('DS_WeblogForm',{},'WeblogForm',[CALL('SUB_CurrentAccount','A'),CALL('SUB_ConfigOn','On',Name="'site.allowUserWeblogCreation'"),IF('$A = empty',[NEW('No','WeblogForm',Open='false'),RET_('$No')]),NEW('Form','WeblogForm',Open='$On',Email='$A/Email'),
  GET('L','LocaleRef','[Code=$A/LocaleCode]'),GET('Z','TimeZoneRef','[Code=$A/TimeZoneId]'),CH('Form',WeblogForm_LocaleRef='$L',WeblogForm_TimeZoneRef='$Z'),ALL('Ts','SharedTheme','',[('Name','Descending')]),LOOP('T','Ts',[NEW('C','Choice',Code='$T/ThemeKey',Label='$T/Name',Choice_WeblogForm='$Form'),CH('Form',WeblogForm_Choice='$C')]),RET_('$Form')],ED,F)
def no2(txt): return [CH('Form',refresh=True,Message=txt),RET_()]
t+=mf('ACT_Weblog_Create',{'Form':'WeblogForm'},None,[CALL('SUB_ConfigOn','On',Name="'site.allowUserWeblogCreation'"),IF('not($On)',no2("'Creating weblogs is switched off on this server.'")),CALL('SUB_CurrentAccount','A'),IF('$A = empty or not($A/Active)',no2("'Sign in to create a weblog.'")),
  IF("$Form/Name = empty or trim($Form/Name) = ''",no2("'Enter a name.'")),IF("$Form/Handle = empty or trim($Form/Handle) = ''",no2("'Enter a handle.'")),IF('length($Form/Name) > 30 or length($Form/Handle) > 30',no2("'The name and the handle can hold at most 30 characters.'")),
  JAVA('IsValidAddress','MailOk',Kind="'email'",Value='$Form/Email'),IF('not($MailOk) or length($Form/Email) > 50',no2("'Enter a valid e-mail address of at most 50 characters.'")),
  OVER('Z','Form','WeblogForm_TimeZoneRef','TimeZoneRef'),OVER('L','Form','WeblogForm_LocaleRef','LocaleRef'),OVER('T','Form','WeblogForm_Choice','Choice'),IF('$L = empty',no2("'Choose a locale.'")),IF('$Z = empty',no2("'Choose a time zone.'")),IF('length($Z/Code) > 20',no2("'The name of the time zone can hold at most 20 characters. Choose another one.'")),IF('$T = empty',no2("'Choose a theme.'")),
  JAVA('HasOnlyLettersAndDigits','Ok',Value='$Form/Handle'),IF('not($Ok)',no2("'The handle can hold only letters and digits.'")),GET('Same','Weblog','[Handle=$Form/Handle]'),IF('$Same != empty',no2("'That handle is already in use.'")),
  JAVA('RemoveHtml','N',Value='$Form/Name'),JAVA('RemoveHtml','G',Value='$Form/Tagline'),
  NEW('W','Weblog',True,Handle='$Form/Handle',Name='$N',Tagline='$G',EmailAddress='$Form/Email',LocaleCode='$L/Code',TimeZoneId='$Z/Code',EditorTheme='$T/Code',DateCreated='[%CurrentDateTime%]',LastModified='[%CurrentDateTime%]',Weblog_Creator='$A'),CALL('SUB_Weblog_AddContents',W='$W',Owner='$A'),
  SHOW('MainMenu'),toast("'Weblog ' + $W/Handle + ' was created.'")],ED,F)
# pages referred to here are made in their own rows
for p,par in [('MainMenu',''),('Activate','(parameter Code String)')]:
  t+=f"(create-page! 'Blog '(page {p} (layout Atlas_Core.Atlas_TopBar) {par} (placeholder Main)))\n"
  if par: t+=f"(for-each (lambda (p) (transform! p (lambda (x) (with x 'parameterType '(DataTypes$StringType))))) (descendants 'Blog.{p} 'Pages$PageParameter))\n"
t+="(allow! 'Blog.MainMenu 'Blog.Editor)\n(allow! 'Blog.Activate '(Blog.Reader Blog.Editor))\n"
t+="(filter (lambda (d) (equal? (cadr d) 'error)) (diagnostics 'Blog))\n"
write('05-accounts',t,'Registration, activation, profile, main menu, invitations, resign, new weblog')
