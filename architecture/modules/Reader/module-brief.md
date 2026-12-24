# Module Brief — Reader

- **Dependency order:** 4 (depends on: Entries, Weblogs, Platform) · **Build status:** in progress
- **Pointers:** BRD F002, F006, F007 · plan rows 29–36 · access: plan section "Role-to-access table" · screens: design/interaction-model.md · tests: docs/progress/TEST-PLAN.md T-07, T-61, T-71, T-72, T-73, T-74, T-75, T-76 · exact rules: analysis/roller/knowledge-base/share/KB_accounts.md, KB_comments.md, KB_pings.md, KB_reader.md
- **Write route:** none — every element goes through a row script; Java bodies and theme files are written as files

## Field-level validation & edge cases

The KB files hold the order of checks, limits and defaults per field; they are read before a form is built.

| Field / action | Rule | Error path the user sees |
|---|---|---|
| Run the scheduled tasks | Publish scheduled entries publishes every scheduled entry whose time has come, says how many, and also runs every minute (F002/useCases/1/acceptanceCriteria/0; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Run the scheduled tasks | Process ping queue makes one would-be-sent ping per waiting ping, empties the queue and says how many; with ping processing suspended it handles nothing and the queue stays (F002/useCases/1/acceptanceCriteria/1; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Run the scheduled tasks | Reset hit counts sets every hit count to 0, says how many records, and also runs at midnight UTC (F002/useCases/1/acceptanceCriteria/2; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Run the scheduled tasks | The page shows how many pings wait (F002/useCases/1/acceptanceCriteria/3; KB_accounts, KB_pings) | red block on the form names the cause; nothing is stored, input stays |
| Post a comment | The form is shown and accepted only while comments are open: site setting, weblog, entry and the comment window counted from the publication time; otherwise the page says comments are closed (F006/useCases/0/acceptanceCriteria/0; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Post a comment | An empty text, a missing or malformed e-mail, a malformed web address and a wrong sum are each refused with the reason, in this order, and what was typed stays; a name is not needed (F006/useCases/0/acceptanceCriteria/1; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Post a comment | A web address gets http:// in front when it has no scheme and is stored in lower case; tags are taken out of name, e-mail and web address; every stored comment brings a new sum (F006/useCases/0/acceptanceCriteria/2; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Post a comment | Without moderation a clean comment is shown at once; with moderation of the weblog or the site it waits as Pending and the reader is told so (F006/useCases/0/acceptanceCriteria/3; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Post a comment | A comment with a banned word (site list, weblog list, bundled list: whole words without case, lines starting with ( as regular expression, # as remark), a fifth link or more than 1000 characters is stored as Spam with the reasons shown, or not stored while comments.ignoreSpam.enabled is on (F006/useCases/0/acceptanceCriteria/4; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Post a comment | Comment text is shown as plain text with its line breaks (F006/useCases/0/acceptanceCriteria/5; KB_comments) | red block on the form names the cause; nothing is stored, input stays |
| Read the public home | The home shows site name and description, active weblogs newest first with name, handle and tagline, and at most 25 published entries of the last 365 days newest first with title, weblog and date (F007/useCases/0/acceptanceCriteria/0; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read the public home | At most 5 pinned published entries stand above them, newest first (F007/useCases/0/acceptanceCriteria/1; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read the public home | Hot weblogs lists active weblogs with hits today, most first; it has links to sign in, and to register while registration is open, and for a signed-in user to the main menu (F007/useCases/0/acceptanceCriteria/2; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read a weblog | Published entries whose time has come are listed newest first, as many per page as the weblog says but not more than site.pages.maxEntries, with newer and older links (F007/useCases/1/acceptanceCriteria/0; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read a weblog | Each entry shows title, date and time in the time zone of the weblog, screen name of the author (disabled ones too), category, tags, number of approved comments, and the summary with a read-more link or else the text (F007/useCases/1/acceptanceCriteria/1; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read a weblog | The page shows name, tagline, all categories, all tags with the number of published entries, and the links of blogroll default by priority (F007/useCases/1/acceptanceCriteria/2; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read a weblog | A category or a tag shows only its entries, paged the same way; an unknown weblog, category or tag shows the not-found page (F007/useCases/1/acceptanceCriteria/3; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read an entry | The address with handle and anchor opens the published entry for anyone, with its approved comments oldest first (name or host address or unknown, date, text) (F007/useCases/2/acceptanceCriteria/0; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read an entry | A draft, pending or scheduled entry and an unknown anchor give the same not-found page, which reveals nothing, also to a signed-in member (F007/useCases/2/acceptanceCriteria/1; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read an entry | Paragraphs, line breaks, bold, italic, lists and links of the text are shown; scripts do not run (F007/useCases/2/acceptanceCriteria/2; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Search | An entry is found when every word occurs as a whole word, without case, in its title, text or approved comments; only published entries; from a weblog only its own; newest first, ten per page with the real total (F007/useCases/3/acceptanceCriteria/0; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Count hits | Each view of a weblog page or a published entry adds one to the count of that weblog at once; home, search, not-found pages and writing screens add nothing (F007/useCases/4/acceptanceCriteria/0; KB_reader) | red block on the form names the cause; nothing is stored, input stays |
| Read on a phone | All reader pages work at 390 pixels wide without sideways scrolling (F007/useCases/5/acceptanceCriteria/0; KB_reader) | red block on the form names the cause; nothing is stored, input stays |

## Golden-path data effects (what each key action must persist)

| Action | Creates/changes | Associations that MUST be set |
|---|---|---|
| View a weblog page or entry | HitCount plus one | HitCount_Weblog |
| Post a comment | Comment, WouldBeSent rows, weblog last modified | Comment_Entry |
| Run a task | see F002 UC002 | — |

## Open business questions

- [x] none

## Document folder plan

- **Feature groups:** Administration, EntryView, Home, Search, SearchResults, WeblogHome · plus `Common/`

| Document | Folder |
|---|---|
| DS_Home | `Home` |
| DS_WeblogHome | `WeblogHome` |
| DS_EntryView | `EntryView` |
| DS_Search | `Search` |
| ScheduledTasks | `Administration` |
| Home | `Home` |
| WeblogHome | `WeblogHome` |
| EntryView | `EntryView` |
| SearchResults | `SearchResults` |

Form objects and view objects are entities of this module; DS_ and SUB_ flows not listed go into the folder of the page they serve.

## Build steps

| Step | Builds | Reads | Example | Slice |
|---|---|---|---|---|
| 30 | scripts/30-home.scm: Home | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | — | plan row 30 |
| 31 | scripts/31-weblog.scm: WeblogHome, NotFound, hit count | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 31 |
| 32 | scripts/32-entry.scm: EntryView | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 32 |
| 33 | scripts/33-comment-form.scm: Comment form, spam check | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 33 |
| 34 | scripts/34-search.scm: SearchResults | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 34 |
| 35 | scripts/35-tasks.scm: ScheduledTasks, two scheduled events | the entities of `definition.md`, Platform.SiteSettings, Weblogs.SUB_Weblog_Check | the first page row | plan row 35 |

## Ready-check

- [x] Every pointer resolves
- [x] Every action this phase builds has a validation row; no integration calls
- [x] Every create or change action has a golden-path row
- [x] No open business question blocks this phase
- [x] Write route stated
- [x] Folder plan names the feature groups
- [x] Build steps has a row for every script of this phase
