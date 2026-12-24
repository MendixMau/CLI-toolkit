# Module: Planet

**Purpose:** Planet groups and subscriptions.

## Entities

| Entity | Attributes | Associations | Source |
|---|---|---|---|
| Planet | Handle, Title | — | Planet |
| PlanetGroup | Handle, Title | PlanetGroup_Planet | PlanetGroup |
| Subscription | Title, FeedUrl | Subscription_PlanetGroup | Subscription |

Forms and views that are not stored are listed in the module brief.

## Key microflows

| Microflow | Does |
|---|---|
| ACT_PlanetGroup_Save | Creates or changes |
| ACT_PlanetGroup_Delete | Deletes |
| ACT_Subscription_Add | Adds |
| ACT_Subscription_Remove | Removes |

## Pages / snippets

| Page | Purpose |
|---|---|
| PlanetGroups | List |
| PlanetGroupEdit | Group with subscriptions |

## Security

Module roles: Administrator. No create, change or delete right on a persistent entity for any role; microflows check the weblog role.

## Dependencies

Platform
