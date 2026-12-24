# Module: Core

**Layer:** Common
**Responsibility:** who belongs where, what is a working day, what happened when.

## Entities

District, UserProfile, Establishment, ContactLink, Conflict, Holiday, Settings, AuditLine, Counter, Mutex

## Key microflows

SUB_Lock, SUB_Audit, SUB_NextNumber, SUB_AddWorkingDays, SUB_IsWorkingDay, SUB_MayAct, ACT_Establishment_Save, ACT_Conflict_Declare, ACT_Conflict_End, ACT_ContactLink_Save, ACT_Holiday_Add, ACT_Settings_Save

## Pages / snippets

Establishment_Overview, Establishment_View, Establishment_Edit, ContactLink_Edit, Conflict_Overview, Conflict_Declare, Conflict_End, Admin_Settings, Holiday_Overview, Audit_Overview

## Security

Six module roles: Inspector, Lead, Legal, Contact, Auditor, Admin. Rules per entity: `architecture/blueprint.md`, "Roles and access".

## Dependencies

none
