# Module: Entries

**Purpose:** Writing: entries, tags, comments, media files.

## Entities

| Entity | Attributes | Associations | Source |
|---|---|---|---|
| Entry | Title, Anchor, Text, Summary, SearchDescription, State, PublishedAt, UpdatedAt, CreatedOn, AllowComments, CommentDays, PinnedToMain, LocaleCode | Entry_Weblog, Entry_Category, Entry_Creator | WeblogEntry |
| EntryState (enumeration) | Draft, Pending, Scheduled, Published | — | — |
| EntryTag | Name, CreatedOn | EntryTag_Entry | WeblogEntryTag |
| TagCount (not stored) | Name, Total | — | WeblogEntryTagAggregate |
| Comment | Name, Email, Url, Content, PostedAt, Status, NotifyMe, HostAddress | Comment_Entry | WeblogEntryComment |
| CommentStatus (enumeration) | Approved, Disapproved, Spam, Pending | — | — |
| MediaDirectory | Name, Description | MediaDirectory_Weblog | MediaFileDirectory |
| MediaFile | FileTitle, Description, Copyright, SharedForGallery, ContentType, SizeBytes, Width, Height, UploadedOn, UpdatedOn | MediaFile_MediaDirectory | MediaFile |
| MediaTag | Name | MediaTag_MediaFile | MediaFileTag |

Forms and views that are not stored are listed in the module brief.

## Key microflows

| Microflow | Does |
|---|---|
| ACT_Entry_SaveDraft | Stores as draft |
| ACT_Entry_Post | Publishes, schedules or submits |
| SUB_Entry_Save | The one place that stores an entry |
| SUB_Entry_MayWrite | WeblogEntry.hasWritePermissions |
| ACT_Entry_Delete | Deletes an entry |
| SUB_Entries_PublishDue | The scheduled publish task |
| DS_Entries_List | Filtered page of entries |
| ACT_Category_Save | Adds or changes a category |
| ACT_Category_Remove | Moves the entries and removes |
| ACT_Comment_Post | Checks and stores a comment of a reader |
| SUB_Comment_Mails | Author, subscriber and approval mail rows |
| SUB_Comment_SetStatus | One state change with its mails |
| ACT_Comment_SaveText | Changes the text |
| ACT_MediaFile_Upload | Checks and stores an upload |
| ACT_MediaFile_Save | Changes a file |
| ACT_MediaFiles_Move | Moves the selection |
| ACT_MediaFiles_Delete | Deletes the selection |
| ACT_MediaDirectory_Create | Adds a folder |
| ACT_MediaDirectory_Delete | Deletes a folder |

## Pages / snippets

| Page | Purpose |
|---|---|
| EntryEdit | Editor with state, publication time and side lists |
| Entries | Filtered list |
| Categories | List |
| CategoryEdit | Dialog |
| CategoryRemove | Dialog with target |
| Comments | Moderation list |
| CommentEdit | Dialog |
| SiteComments | Site-wide list |
| MediaFiles | Folder view and search |
| MediaFileAdd | Upload |
| MediaFileEdit | Dialog |

## Security

Module roles: User, Administrator. No create, change or delete right on a persistent entity for any role; microflows check the weblog role.

## Dependencies

Weblogs, Platform
