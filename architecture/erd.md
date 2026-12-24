# Target domain

```mermaid
erDiagram
  Category ||--o{ Weblog : "Weblog_DefaultCategory"
  Weblog ||--o{ Membership : "Membership_Weblog"
  Account ||--o{ Membership : "Membership_Account"
  Weblog ||--o{ HitCount : "HitCount_Weblog"
  Weblog ||--o{ Category : "Category_Weblog"
  Weblog ||--o{ BookmarkFolder : "BookmarkFolder_Weblog"
  BookmarkFolder ||--o{ Bookmark : "Bookmark_BookmarkFolder"
  Weblog ||--o{ WeblogTemplate : "WeblogTemplate_Weblog"
  SharedTheme ||--o{ SharedThemeTemplate : "SharedThemeTemplate_SharedTheme"
  PingTarget ||--o{ AutoPing : "AutoPing_PingTarget"
  Weblog ||--o{ AutoPing : "AutoPing_Weblog"
  PingTarget ||--o{ PingQueueEntry : "PingQueueEntry_PingTarget"
  Weblog ||--o{ PingQueueEntry : "PingQueueEntry_Weblog"
  Weblog ||--o{ Entry : "Entry_Weblog"
  Category ||--o{ Entry : "Entry_Category"
  Account ||--o{ Entry : "Entry_Creator"
  Entry ||--o{ EntryTag : "EntryTag_Entry"
  Entry ||--o{ Comment : "Comment_Entry"
  Weblog ||--o{ MediaDirectory : "MediaDirectory_Weblog"
  MediaDirectory ||--o{ MediaFile : "MediaFile_MediaDirectory"
  MediaFile ||--o{ MediaTag : "MediaTag_MediaFile"
  Planet ||--o{ PlanetGroup : "PlanetGroup_Planet"
  PlanetGroup ||--o{ Subscription : "Subscription_PlanetGroup"
  Account {
    String ScreenName
    String FullName
    String Email
    String LocaleCode
    String TimeZoneId
    DateTime RegisteredOn
    String ActivationCode
  }
  SiteSettings {
    String SiteName
    String SiteShortName
    String SiteDescription
    String SiteAdminEmail
    Boolean SuspendPingProcessing
    Boolean RegistrationEnabled
    Boolean EmailActivation
    Boolean AllowUserWeblogCreation
    Integer PagesMaxEntries
    Boolean CommentsEnabled
    Boolean IgnoreSpam
    Boolean CommentsEmailNotify
    Boolean ModerationRequired
    Boolean UploadsEnabled
    String UploadTypesAllowed
    String UploadTypesForbid
    Decimal UploadFileMaxSize
    Decimal UploadDirMaxSize
    Boolean CustomThemeAllowed
    String SiteBannedWords
  }
  WouldBeSent {
    Enumeration Kind
    DateTime CreatedOn
    String WeblogHandle
    String FromAddress
    String ToAddress
    String CcAddress
    String BccAddress
    String Subject
    String Body
  }
  Weblog {
    String Handle
    String Name
    String Tagline
    String About
    String Icon
    String EmailAddress
    String LocaleCode
    String TimeZoneId
    String EditorTheme
    Boolean IsActive
    Boolean AllowComments
    Boolean DefaultAllowComments
    Integer DefaultCommentDays
    Boolean ModerateComments
    Boolean EmailComments
    Integer EntriesPerPage
    String BannedWords
    String CreatorName
    DateTime CreatedOn
    DateTime LastModified
  }
  Membership {
    Enumeration Role
    Boolean IsPending
  }
  HitCount {
    Integer DailyHits
  }
  Category {
    String Name
    String Description
    String ImageUrl
    Integer Position
  }
  BookmarkFolder {
    String Name
  }
  Bookmark {
    String Name
    String Url
    String FeedUrl
    String Description
    String ImageUrl
    Integer Priority
  }
  WeblogTemplate {
    String Name
    Enumeration ActionKind
    String Description
    String Link
    Boolean IsHidden
    Boolean InNavbar
    String Content
    DateTime ModifiedOn
  }
  SharedTheme {
    String ThemeKey
    String Name
    String Description
  }
  SharedThemeTemplate {
    String Name
    Enumeration ActionKind
    String Description
    String Link
    Boolean IsHidden
    Boolean InNavbar
    String Content
  }
  PingTarget {
    String Name
    String PingUrl
    Boolean AutoEnabled
  }
  AutoPing {
    DateTime CreatedOn
  }
  PingQueueEntry {
    DateTime EntryTime
  }
  Entry {
    String Title
    String Anchor
    String Text
    String Summary
    String SearchDescription
    Enumeration State
    DateTime PublishedAt
    DateTime UpdatedAt
    DateTime CreatedOn
    Boolean AllowComments
    Integer CommentDays
    Boolean PinnedToMain
    String LocaleCode
  }
  EntryTag {
    String Name
    DateTime CreatedOn
  }
  TagCount {
    String Name
    Integer Total
  }
  Comment {
    String Name
    String Email
    String Url
    String Content
    DateTime PostedAt
    Enumeration Status
    Boolean NotifyMe
    String HostAddress
  }
  MediaDirectory {
    String Name
    String Description
  }
  MediaFile {
    String FileTitle
    String Description
    String Copyright
    Boolean SharedForGallery
    String ContentType
    Long SizeBytes
    Integer Width
    Integer Height
    DateTime UploadedOn
    DateTime UpdatedOn
  }
  MediaTag {
    String Name
  }
  EntryCard {
    String Title
    String Handle
    String Anchor
    String WeblogName
    String DateText
    String AuthorName
    String CategoryName
    String BodyHtml
    Integer CommentTotal
    Boolean HasMore
  }
  Planet {
    String Handle
    String Title
  }
  PlanetGroup {
    String Handle
    String Title
  }
  Subscription {
    String Title
    String FeedUrl
  }
  DemoState {
    DateTime LoadedOn
  }
```
