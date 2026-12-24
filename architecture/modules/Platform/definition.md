# Module: Platform

**Purpose:** Accounts, server settings, would-be-sent rows, shared Java helpers, the app layouts.

## Entities

| Entity | Attributes | Associations | Source |
|---|---|---|---|
| Account | ScreenName, FullName, Email, LocaleCode, TimeZoneId, RegisteredOn, ActivationCode | — | User |
| SiteSettings | SiteName, SiteShortName, SiteDescription, SiteAdminEmail, SuspendPingProcessing, RegistrationEnabled, EmailActivation, AllowUserWeblogCreation, PagesMaxEntries, CommentsEnabled, IgnoreSpam, CommentsEmailNotify, ModerationRequired, UploadsEnabled, UploadTypesAllowed, UploadTypesForbid, UploadFileMaxSize, UploadDirMaxSize, CustomThemeAllowed, SiteBannedWords | — | RuntimeConfigProperty |
| WouldBeSent | Kind, CreatedOn, WeblogHandle, FromAddress, ToAddress, CcAddress, BccAddress, Subject, Body | — | new, MIGRATION-SCOPE.md 5.3 |
| MessageKind (enumeration) | Mail, Ping | — | — |

Forms and views that are not stored are listed in the module brief.

## Key microflows

| Microflow | Does |
|---|---|
| ACT_Register_Save | Checks and stores a registration |
| ACT_Account_Activate | Enables the account that holds the code |
| ACT_Profile_Save | Stores the own profile |
| ACT_UserAdmin_Save | Creates or changes a user |
| ACT_SiteSettings_Save | Checks and stores the settings |
| ACT_Task_PublishScheduled | Button for the publish task |
| ACT_Task_ProcessPings | Button for the ping queue |
| ACT_Task_ResetHits | Button for the hit counts |

## Pages / snippets

| Page | Purpose |
|---|---|
| Register | Registration form |
| Activate | Public page for the activation code |
| Profile | Own profile |
| UserAdmin | User list with search |
| UserEdit | Create or edit a user, list of weblogs |
| SiteSettings | The 20 settings |
| WouldBeSent | Read-only list |

## Security

Module roles: Guest, User, Administrator. No create, change or delete right on a persistent entity for any role; microflows check the weblog role.

## Dependencies

none
