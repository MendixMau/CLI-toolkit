# Decisions

## Java actions, each with the reason why it is no microflow (app rule 7)

| Action | Reason |
|---|---|
| Platform.AnchorBase | Anchor of an entry: five words of the HTML-escaped title. Expressions have no HTML escaping and no split. |
| Platform.NormalizeTags | Unicode-aware split into lower-case tags, sorted, without doubles. Expressions cannot split or test character classes. |
| Platform.RemoveHtml | The tag removal rule of the source, tag by tag. |
| Platform.SafeHtml | Allow-list for entry HTML so that scripts cannot run. |
| Platform.CheckBannedList | Compiles the regular expressions of a word list and counts the rules. |
| Platform.SpamReasons | Matches word and regular expression rules of three lists; expressions cannot search with word boundaries. |
| Platform.IsEmail | E-mail rules of forms, commenters and subscribers. |
| Platform.IsUrl | Four address rules of the source (comment, link, image, ping). |
| Platform.WordsMatch | Whole-word search over title, text and comments. |
| Platform.FormatInZone | Shows a time in the time zone of a weblog; the platform formats only in the zone of the session. |
| Platform.MomentInZone | Reads a day and a clock time in the time zone of a weblog. |
| Platform.DayInZone | The day of a moment in the time zone of a weblog. |
| Platform.NewCode | Random activation code; expressions have no random UUID. |
| Platform.AppUrl | Root address of the app from the runtime settings, for links in mails. |
| Platform.ClientAddress | Host address of the visitor; microflows cannot read the request. |
| Platform.ReadThemeText | Reads a template text shipped in the resources folder. |
| Platform.EndSessions | Ends the sessions of an account that was disabled; there is no microflow activity for it. |
| Platform.FillOptions | Fills the lists of time zones and locales that Java knows. |
| Weblogs.AddHit | Adds one to the hit count in a transaction of its own, one at a time, so that two views at the same moment both count. |
| Weblogs.ParseOpml | Flattens the outlines of an OPML file of any depth; an import mapping has a fixed depth. |
| Entries.InspectFile | Content type by extension, size, width and height of an upload; the platform keeps none of them. |
| Entries.TypeAllowed | Extension and content type rules of the upload settings. |
| Platform.SplitWords | Splits a text at white space and commas; expressions cannot split. |
| Entries.CopyUpload | Moves the bytes of an upload into the media file record; the platform copies no contents between two file entities. |
| Entries.FileAddress | Address under which the runtime serves a stored file to those who may read it; expressions cannot read the id of an object. |
| Platform.FreeSeats | Ends the longest idle sessions when the runtime is about to reach its limit of 6 (no licence), visitors without account first, so that the next visitor gets a page instead of an error. |
| DemoData.DemoPassword | Reads DEMO_PW from the environment of the start script, so that no password is stored in the model or in a settings file. |
| DemoData.MakeFile | Makes the demo pictures and the demo text file. |

## Other

See the decision register in PROJECT.md.
