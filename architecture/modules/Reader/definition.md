# Module: Reader

**Purpose:** What everyone sees without an account, search, and the scheduled tasks page.

## Entities

| Entity | Attributes | Associations | Source |
|---|---|---|---|
| EntryCard (not stored) | Title, Handle, Anchor, WeblogName, DateText, AuthorName, CategoryName, BodyHtml, CommentTotal, HasMore | — | view of WeblogEntry |

Forms and views that are not stored are listed in the module brief.

## Key microflows

| Microflow | Does |
|---|---|
| DS_Home | Loads the home |
| DS_WeblogHome | Loads a page of a weblog and counts the hit |
| DS_EntryView | Loads one entry and counts the hit |
| DS_Search | Finds entries |

## Pages / snippets

| Page | Purpose |
|---|---|
| ScheduledTasks | Three task buttons and the queue length |
| Home | Public home |
| WeblogHome | Weblog home with filters |
| EntryView | Entry with comments and form |
| SearchResults | Search results |

## Security

Module roles: Guest, User, Administrator. No create, change or delete right on a persistent entity for any role; microflows check the weblog role.

## Dependencies

Entries, Weblogs, Platform
