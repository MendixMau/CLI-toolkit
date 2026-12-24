# Module Brief — Entries

- **Dependency order:** 3 (depends on: Weblogs, Platform) · **Build status:** in progress
- **Pointers:** BRD F004, F005, F006, F008 · plan rows 20–28 · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md T-41, T-42, T-43, T-44, T-45, T-46, T-51, T-52, T-62, T-63, T-64, T-81, T-82, T-83, T-84 · exact rules: analysis/roller/knowledge-base/share/KB_comments.md, KB_entries.md, KB_media.md
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
| Write an entry | Title (255), category and text are required; a refusal names all missing fields, keeps what was typed and stores nothing (F004/useCases/0/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | Save as draft stores a draft from any state with the signed-in user as creator (never changed later) and the update time; un-publishing removes it from the reader (F004/useCases/0/acceptanceCriteria/1; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | Post to weblog by an Author or Admin publishes when the time is empty (then now) or at most 60 seconds ahead, otherwise the entry is Scheduled (F004/useCases/0/acceptanceCriteria/2; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | The publication time is entered and shown in the time zone of the weblog, whose name stands beside it (F004/useCases/0/acceptanceCriteria/3; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | The anchor is made at the first save from the first five words of the title, made unique with 1, 2, 3, and never changes; the editor shows the address of a saved entry (F004/useCases/0/acceptanceCriteria/4; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | Tags are lower case, split at every character that is not a letter or digit, without doubles, and shown by name (F004/useCases/0/acceptanceCriteria/5; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | The comment window (not allowed, no limit, 3, 7, 14, 30, 60, 90 days) starts with the default of the weblog; not allowed closes the entry for comments (F004/useCases/0/acceptanceCriteria/6; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Write an entry | Pinned to main is offered to and stored for a site administrator only (F004/useCases/0/acceptanceCriteria/7; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Submit for review | A Limited member submits and the entry becomes Pending whatever time is entered, with one mail row per submit to the enabled Admins and Authors (From and Cc the creator, subject Roller: new post pending review in weblog "name" (handle)); a Limited member is never offered Post (F004/useCases/1/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Submit for review | A Limited member opens, saves and deletes only drafts and pending entries of the weblog, by the server also for an address typed by hand; an entry of another weblog is refused (F004/useCases/1/acceptanceCriteria/1; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Work from the side lists | The editor shows pending entries and recent drafts, and for Authors and Admins also published and scheduled entries, at most 20 each, newest first, each opening the entry (F004/useCases/2/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Queue pings on publishing | Every save that ends in Published queues one ping per automatic target of the weblog unless one is already waiting; nothing is queued while ping processing is suspended (F004/useCases/3/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Delete an entry | After confirmation the entry goes with its comments and tags; the tag counts follow (F004/useCases/4/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Find entries | Entries are filtered by category, any of the tags, text in title, summary or text, publication dates in the time zone of the weblog, and status, combined with and; sorted by update time or publication time, newest first, 30 per page (F004/useCases/5/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Find entries | A Limited member cannot open the entries list (F004/useCases/5/acceptanceCriteria/1; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Maintain categories | Categories are listed by position with name and description; a new one gets the next position (F005/useCases/0/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Maintain categories | Name is required (255), may not hold & < > quotation marks or accented letters and must be unused in the weblog; description has at most 255 characters; an image address must be a valid URL (F005/useCases/0/acceptanceCriteria/1; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Remove a category | A category with entries or the default category needs a target of the same weblog: all entries move there unchanged otherwise, and the target becomes the default if the removed one was (F005/useCases/1/acceptanceCriteria/0; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Remove a category | The last category cannot be removed (F005/useCases/1/acceptanceCriteria/1; KB_entries) | red block on the form names the cause; nothing is stored, input stays |
| Send comment mails | A pending comment makes one mail row to the author (subject Pending Blog Comment: title); an approved one makes one to the author when site and weblog notification are on, and one row with all earlier approved commenters who asked for it in Bcc when the site setting is on (F006/useCases/1/acceptanceCriteria/0; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Send comment mails | Approving a pending comment makes the approval mail to its writer always, with the author and subscriber mails by the same rules; no other state change makes a mail; a disabled author gets none (F006/useCases/1/acceptanceCriteria/1; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Moderate comments of a weblog | Comments are listed newest first, 30 per page, filtered by text, dates and state, or for one entry from the link in the editor (F006/useCases/2/acceptanceCriteria/0; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Moderate comments of a weblog | Approve, mark as spam, disapprove and delete work on one comment and leave the others; the state change shows at once in the reader and the counts (F006/useCases/2/acceptanceCriteria/1; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Moderate comments of a weblog | The text of a comment can be edited; state and time of posting stay (F006/useCases/2/acceptanceCriteria/2; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Moderate comments of a weblog | A Limited member and a member of another weblog can neither see nor change comments (F006/useCases/2/acceptanceCriteria/3; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Moderate comments of the site | All comments of all weblogs are listed with the same filters; mark as spam, take the mark away (then Disapproved) and delete work without any mail (F006/useCases/3/acceptanceCriteria/0; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Browse and search media files | Files of a folder are shown with thumbnail for images, sorted by name, date (newest first) or type; each file can be opened or downloaded by those who may use the screen (F008/useCases/0/acceptanceCriteria/0; KB_media) | red block on the form names the cause; nothing is stored, input stays |
| Browse and search media files | Search finds files of the weblog by start of the name, type, size with operator and unit, and any of the tags, by name, ten per page (F008/useCases/0/acceptanceCriteria/1; KB_media) | red block on the form names the cause; nothing is stored, input stays |
| Maintain folders | A folder name is required, has no slash and is unused in the weblog; a folder is deleted with its files after confirmation; default cannot be deleted (F008/useCases/1/acceptanceCriteria/0; KB_media) | red block on the form names the cause; nothing is stored, input stays |
| Upload files | An upload is stored under its own file name with description, copyright, tags, gallery mark, size, type and for images width and height; an image that opens gets a thumbnail (F008/useCases/2/acceptanceCriteria/0; KB_media) | red block on the form names the cause; nothing is stored, input stays |
| Upload files | Refused with the reason and not stored: uploads off, a file larger than uploads.file.maxsize, a weblog total above uploads.dir.maxsize, a type that is not allowed or is forbidden (F008/useCases/2/acceptanceCriteria/1; KB_media) | red block on the form names the cause; nothing is stored, input stays |
| Edit, move and delete files | Name (required, 255, unused in the folder), description, copyright, tags, folder and gallery mark can be edited; selected files can be moved to another folder or deleted after confirmation (F008/useCases/3/acceptanceCriteria/0; KB_media) | red block on the form names the cause; nothing is stored, input stays |
| Edit, move and delete files | A folder or file of another weblog cannot be seen, chosen or changed (F008/useCases/3/acceptanceCriteria/1; KB_media) | red block on the form names the cause; nothing is stored, input stays |

## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| Save entry | Entry, EntryTag; PingQueueEntry when Published; WouldBeSent when Pending | Entry_Weblog, Entry_Category, Entry_Creator, EntryTag_Entry |
| Delete entry | Entry with comments and tags | — |
| Remove category | entries moved, default moved | Entry_Category, Weblog_DefaultCategory |
| Approve comment | Status; WouldBeSent rows when it was Pending | — |
| Upload | MediaFile, MediaTag | MediaFile_MediaDirectory, MediaTag_MediaFile |
| Add folder | MediaDirectory | MediaDirectory_Weblog |

## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** Administration, Categories, Category, CategoryEdit, CategoryRemove, Comment, CommentEdit, Comments, Entries, Entry, EntryEdit, MediaDirectory, MediaFile, MediaFileAdd, MediaFileEdit, MediaFiles · plus `Common/`

| Document | Folder |
|---|---|
| ACT_Entry_SaveDraft | `Entry` |
| ACT_Entry_Post | `Entry` |
| SUB_Entry_Save | `Entry` |
| SUB_Entry_MayWrite | `Entry` |
| ACT_Entry_Delete | `Entry` |
| SUB_Entries_PublishDue | `Entries` |
| DS_Entries_List | `Entries` |
| ACT_Category_Save | `Category` |
| ACT_Category_Remove | `Category` |
| ACT_Comment_Post | `Comment` |
| SUB_Comment_Mails | `Comment` |
| SUB_Comment_SetStatus | `Comment` |
| ACT_Comment_SaveText | `Comment` |
| ACT_MediaFile_Upload | `MediaFile` |
| ACT_MediaFile_Save | `MediaFile` |
| ACT_MediaFiles_Move | `MediaFiles` |
| ACT_MediaFiles_Delete | `MediaFiles` |
| ACT_MediaDirectory_Create | `MediaDirectory` |
| ACT_MediaDirectory_Delete | `MediaDirectory` |
| EntryEdit | `EntryEdit` |
| Entries | `Entries` |
| Categories | `Categories` |
| CategoryEdit | `CategoryEdit` |
| CategoryRemove | `CategoryRemove` |
| Comments | `Comments` |
| CommentEdit | `CommentEdit` |
| SiteComments | `Administration` |
| MediaFiles | `MediaFiles` |
| MediaFileAdd | `MediaFileAdd` |
| MediaFileEdit | `MediaFileEdit` |

Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 21 | scripts/21-categories.scm: Categories, CategoryEdit, CategoryRemove | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | — | plan row 21 |
| 22 | scripts/22-editor.scm: EntryEdit with side lists, save flows, review mail, ping queue | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 22 |
| 23 | scripts/23-entries.scm: Entries list, delete | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 23 |
| 24 | scripts/24-comments.scm: Comments, CommentEdit, SiteComments, comment mails | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 24 |
| 25 | scripts/25-media-view.scm: MediaFiles with folders and search | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 25 |
| 26 | scripts/26-media-edit.scm: MediaFileAdd, MediaFileEdit, move, delete | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 26 |

## Ready-check

- [x] Every pointer resolves
- [x] Every action this phase builds has a validation row; no integration calls
- [x] Every create or change action has a golden-path row
- [x] No open business question blocks this phase
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps has a row for every script of this phase
