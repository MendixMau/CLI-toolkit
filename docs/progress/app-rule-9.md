# Indexes for the filter and sort attributes of the list pages (app rule 9)

Read from the row scripts that hold the data sources of the list pages (`scripts/src/*.scm`); indexes from rows 02 and 46.
Associations are indexed by the platform. `Name` and `Active` of an account belong to `System.User`; an app cannot add an index to an entity of the System module.

| Entity | Filter or sort attributes | Index |
|---|---|---|
| Platform.Account | Email | Email |
| Platform.WouldBeSent | CreatedOn | CreatedOn descending |
| Platform.ZoneOption, LocaleOption | Code; Caption, Code | yes, three |
| Weblogs.Weblog | Handle, Name, IsActive, CreatedOn, LastModified | Handle; Name; IsActive with CreatedOn; LastModified |
| Weblogs.Membership | IsPending, Role | IsPending; Role |
| Weblogs.HitCount | DailyHits | DailyHits descending |
| Weblogs.Category | Position, Name | Position; Name |
| Weblogs.BookmarkFolder, Bookmark | Name; Priority | Name; Priority |
| Weblogs.WeblogTemplate | Name, ActionKind | Name; ActionKind |
| Weblogs.SharedTheme, SharedThemeTemplate | Name, ThemeKey; Name | Name; ThemeKey; Name |
| Weblogs.PingTarget, PingQueueEntry | Name; EntryTime | Name; EntryTime |
| Entries.Entry | State, PublishedAt, UpdatedAt, Anchor, PinnedToMain | State with PublishedAt; UpdatedAt; Anchor; PinnedToMain |
| Entries.EntryTag, MediaTag | Name | Name, both |
| Entries.Comment | Status, PostedAt | Status with PostedAt; PostedAt |
| Entries.MediaDirectory, MediaFile | Name; FileTitle, UploadedOn, ContentType | Name; FileTitle; UploadedOn; ContentType |
| Planet.PlanetGroup, Subscription | Title, Handle; Title, FeedUrl | all four |

Not indexed on purpose: the entry search in the entries list looks inside the title and the text (`contains`), which no index serves.
