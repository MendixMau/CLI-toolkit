# KB reader: public pages R1-R4 (scope 5.1, 5.5, 5.6)

Paths relative to `sources/roller/app/src/main/`. `J/` = `java/org/apache/roller/weblogger/`, `W/` = `webapp/`, `R/` = `resources/org/apache/roller/weblogger/`.

## 0. Access, visibility, "not found"

- All four pages are open to everyone, no account. Nothing is changed by viewing except the hit count (section 7).
- **A weblog has two flags.** `visible` (queries call it "enabled") is always TRUE: no screen changes it (`J/pojos/Weblog.java:74`). `active` is the "active" box of the weblog settings.
- **ODD: an inactive weblog is still served.** The page and search lookups require only `visible` (`J/ui/rendering/util/WeblogRequest.java:188`; `J/business/jpa/JPAWeblogManagerImpl.java:406`). So R2, R3 and weblog search of `quietcorner` work. Its entries are in R1 recent entries, pinned entries and site-wide search. `active` excludes it only from the weblog directory and Hot weblogs. Saving settings with active off also sets the weblog's "allow comments" to false (`J/ui/struts2/editor/WeblogConfig.java:143`).
- Weblog handle: letters and digits only, matched exactly (`WeblogRequest.java:89`; `R/pojos/Weblog.orm.xml`). Case is an allowed difference.

Not found (404) in the source (`J/ui/rendering/servlets/PageServlet.java:165-407`):

| Case | Line |
|---|---|
| unknown (or invisible) weblog | 165 |
| permalink: no entry with that anchor in this weblog | 371 |
| entry not in status PUBLISHED (draft, pending, scheduled) | 376 |
| entry publication time after now | 378 |
| category name that the weblog does not have (exact match) | 381-386 |
| tag request where any asked tag has no published-entry count in this weblog | 387-397 |
| more than 3 tags | `J/ui/rendering/util/WeblogPageRequest.java:165` |

A category that exists but has no entries (`Harbour history`, `General` of slowbread) gives an empty page, not 404. The "not found" page reveals nothing about the entry (scope 5.1). The permalink rules are the same for signed-in members: no preview through this address.

## 1. Addresses (form is free, content is not)

- Weblog home: `<site>/<handle>/`. Entry permalink: `<site>/<handle>/entry/<URL-encoded anchor>` (UTF-8 form encoding) (`J/business/MultiWeblogURLStrategy.java:36-61`). Category: `.../category/<name>`; tags: `.../tags/a+b`; page n (0-based): `?page=n`; search: `.../search?q=...&page=n`.
- Anchor (made at first save when blank; never changes with the title): take the title, replace every character that is not a letter or digit with a space; if empty use the text the same way; take the **first 5** words, lower-case, join with `-`. If both are empty use the publication date `yyyyMMdd`. If the anchor exists in the weblog, append 1, 2, 3... (`J/pojos/WeblogEntry.java:806-838`; `J/business/jpa/JPAWeblogEntryManagerImpl.java:575-601`; `roller.properties` `useUnderscoreSeparator=false`). The code comment says 4 words; the loop takes 5.
- The entry editor shows the permalink for every saved entry; it is a clickable link only when the entry is published, else plain text (`W/WEB-INF/jsps/editor/EntryEdit.jsp:66-86`).

## 2. R2 weblog home

**Entries** (`J/ui/rendering/pagers/WeblogEntriesLatestPager.java:75-84`):
- filter: this weblog, status PUBLISHED, publication time <= now, plus category or tag if chosen;
- sort: publication time descending (ties: any order);
- page size = `min(weblog "entries per page", site.pages.maxEntries)` (`AbstractWeblogEntriesPager.java:87-91`). Defaults 15 and 30. Saving a weblog refuses a value above the maximum (`WeblogConfig.java:186`); a maximum lowered later is applied here.
- offset = size x page number (page 0 is the first). The query reads size+1 rows; an extra row means "there are older entries". "Older/Next page" is shown only then; "Newer/Previous page" and "Main" (first page) only when page > 0 (Main also when there is a next page) (`AbstractWeblogEntriesPager.java:126-159`; `W/WEB-INF/velocity/weblog.vm:186-211`).
- The source groups entries by day in the weblog's time zone, newest day first; heading `EEEE MMMM dd, yyyy`.
- A page number past the end gives an empty list.

Demo: harbourlight page 1 = H1, H2, H3; page 2 = H4, H5.

**Per entry** (`W/themes/basic/_day.vm`): title; body; "Posted at <date time, link to permalink> by <screen name> in <category>"; comment link "Comments [n]" (only if comments are still allowed or n > 0). Date-time format `hh:mma MMM dd, yyyy` in the weblog's time zone (scope 5.8). `n` = approved comments only (`WeblogEntry.java:715-741`).
- SCOPE 5.1: also show the tags (names, alphabetical; Basic does not show them) and always the approved-comment count.
- SCOPE 7: the author's screen name stays when the account is disabled (source `getCreator` returns nothing then).

**Body on a list** (`WeblogEntry.displayContent`, `WeblogEntry.java:980-1012`):
1. summary non-empty: show the summary; if the text is also non-empty, add `[Read More]` linking to the permalink;
2. else: show the text in full.
There is no truncation and no automatic excerpt. Demo: H4 lists as "A short guide to semaphore and flags." plus Read More.

**Sidebar / navigation:**
- Categories: "All" plus every category of the weblog in position order, empty ones included; the current one highlighted (on R3 the entry's category) (`weblog.vm:525-541`).
- Links: bookmarks of the folder named exactly `default`, ordered by bookmark priority; each shows its name linking to its URL, description as tooltip (an image instead when the bookmark has one). No `default` folder: nothing. Other folders are not shown (`weblog.vm:492-521`; `Weblog.java:731-744`; `JPABookmarkManagerImpl.java:258-273`; `R/pojos/WeblogBookmarkFolder.orm.xml`).
- Search box: empty query is stopped in the browser ("Please enter a search term to continue."; browser script only).
- Name of weblog as heading. SCOPE 5.1: add the tagline.

**Tag list** (SCOPE 5.1; the Basic theme has none). Source data: `WeblogEntryTagAggregate` rows of the weblog, count = number of published entries with the tag (`JPAWeblogEntryManagerImpl.java:1089-1187`). A tag used only by drafts, pending or scheduled entries does not appear. Show all of them, sorted by name, with count (the source's tag-cloud query takes the top N by count and then sorts by name, `getPopularTags:934-998`). No limit.

**Category / tag filter:** same list, order, paging and body rule as the home. Paging keeps the filter. Category and tag are never combined. Tag names are matched as stored (lower case); case is an allowed difference. In the source several tags mean "any of them" (and can list an entry twice); SCOPE 5.1: one at a time.
- ODD/SCOPE: with the Basic theme the source answers every `/tags/...` address with 404, because it has no `tagsIndex` template (`PageServlet.java:304-321`). The app must have the tag filter.

## 3. R3 entry page

- Conditions: section 0. Title, then the entry with the same facts as R2.
- **Body:** the text if non-empty, else the summary. Never both, no Read More (`WeblogEntry.java:986-993`). H4 shows only "One black ball means trouble. Two flags mean stay ashore."
- Previous/next are optional (SCOPE). Source: neighbouring PUBLISHED entries of the same weblog by publication time (`JPAWeblogEntryManagerImpl.java:298-362`); link names are the titles cut to about 15-20 characters.
- **Comments:** APPROVED only, posting time ascending (`WeblogEntry.java:715-735`; `CommentSearchCriteria` default is not reverse). Shown even when comments are now closed or switched off. Each: text, "Posted by <who> on <MMMMM dd, yyyy 'at' hh:mm aa z>" in weblog time zone (`weblog.vm:266-306`). Spam, pending and disapproved never show.
- **Who:** name non-empty and URL non-empty: name linked to URL (`rel=nofollow`); name only: name; no name: host address; no host: "Unknown". SCOPE 5.1 says a given web address makes "the name" a link (see Open points).
- **Comments open?** (`WeblogEntry.getCommentsStillAllowed`, lines 632-663): false if setting `users.comments.enabled` is off; or weblog "allow comments" is false; or entry "allow comments" is false. Else open if comment days is empty or 0; else open while `now < (publication time, or update time if none) + commentDays calendar days`. Demo: H4 (D-10, 7 days) is closed, H5 closed.
- Closed: show "Comments are closed for this entry." and no form. Open: form with name, e-mail, web address (each max 255, JSP), comment text, "Notify me" (only when `users.comments.emailnotify`), the sum question. The posting rules belong to the comment area (`CommentServlet.java`); note that the reader requires an e-mail address even though the name may be empty.
- After posting, the entry page is shown again with a status message; on refusal the typed values stay.

## 4. R1 public home (`W/themes/frontpage/weblog.vm`)

Constants in the template: `maxResults = 25`, `since = 365`. Heading `site.name`, subtitle `site.description`.

**Recent entries** (`SiteModel.getWeblogEntriesPager` -> `WeblogEntriesListPager.java:91-140`; `JPAWeblogEntryManagerImpl.java:381-470`):
- status PUBLISHED, weblog `visible` (not `active`), publication time >= now - 365 days; no upper time bound;
- publication time descending; 25 per page; a 26th row gives a link to older entries. A further page is optional (SCOPE).
- Source shows per entry: title (HTML stripped, cut at 50 characters with "..."), weblog name (link to the weblog), tags, category, date `EEEE MMMM dd, yyyy`, "By <screen name>", stripped text excerpt of 240-260 characters (`_entry.vm`). SCOPE 5.1 needs only title (link to R3), weblog name (link to R2 is natural), publication date (weblog's time zone, 5.8).

**Pinned entries** (`weblog.vm` `getPinnedWeblogEntries(5)`; `JPAWeblogEntryManagerImpl.java:481-492`):
- `pinnedToMain` true and status PUBLISHED; newest publication time first; at most 5;
- **ODD: no age limit and no weblog visible/active condition**; a pinned entry younger than 365 days also appears again in the recent list;
- shown above the recent list; the source shows them only when there is no older page. SCOPE: always show them.
- The source shows the full body for pinned entries; the facts of 5.1 (title, weblog, date) are enough.
- No demo entry is pinned.

**Hot weblogs** (`getHotWeblogs(365, 25)`; `R/pojos/WeblogHitCount.orm.xml`): hit-count rows where weblog visible AND active AND weblog `lastModified` > now - 365 days AND hits > 0; hits descending; at most 25. Each: weblog handle (link to its home) and count. `lastModified` is set when the weblog is saved, including on every save of a published entry (`JPAWeblogEntryManagerImpl.java:244-246`). Demo: harbourlight 12, slowbread 5; quietcorner excluded.

**Weblog directory** (`WeblogsPager.java:122-165`; `JPAWeblogManagerImpl.java:418-476`; `_blogdirectory.vm`): no letter: weblogs with visible = true AND active = true, creation date descending, 25 per page (read 26 for "Next"), no date limit. Source columns: handle (link) and name. SCOPE 5.1: name, handle, tagline, each linking to R2; newest first. Demo: slowbread, harbourlight. Paging optional only in the sense that all weblogs must be reachable.
The letter filter, weblog profile page, "New blogs" box and site tag cloud (commented out) are not part of R1.

**Search box** searches all weblogs.

## 5. R4 search (SCOPE 5.5 replaces Lucene)

- Input: query `q`; blank or missing: no search, "0 results" (`WeblogSearchRequest.java:84`). From R2 the search is limited to that weblog; from R1 it covers all (`LuceneIndexManager.java:151-156`). Unknown weblog: not found.
- **Fields searched: entry title, entry text, text of approved comments** (`SearchOperation.java` SEARCH_FIELDS; `IndexOperation.getDocument`; `search.index.comments=true`). NOT summary, tags, category, author, comment names or e-mails.
- **Every query word must occur, each in any of the three fields** (words may be spread over title, text and different comments). Whole words only, case-insensitive, no stemming. The query is split into words the same way as the content.
- Word splitting (Lucene StandardAnalyzer, Unicode word boundaries): split at spaces, punctuation and hyphens ("e-mail" = e + mail); an apostrophe or period between letters/digits stays inside the word ("o'neil", "example.org"). HTML is indexed raw, so tags act as separators (and tag names count as words).
- **Which entries:** status PUBLISHED with publication time not in the future (`LuceneIndexManager.java:470`). Inactive weblogs included. Scheduled entries appear once published by the task; entries taken back to draft or deleted disappear; a newly approved comment is searchable (SCOPE: at once).
- Order: publication time descending. **10 per page** (`SearchResultsModel.RESULTS_PER_PAGE`).
- Page shows: `Entries found for "<q>": <n>`, a search-again box, "Showing {min} - {max} of total {n} search results", "Previous page"/"Next page"/"Main".
- **ODD (source bug): n is the number of results on the current page (max 10), so "Next page" never appears** (`SearchResultsModel.init`: `hits = results.size()`, more = `hits > offset + limit`). SCOPE: show the real total and working paging. Lucene also stops at 500 hits (not needed).
- Each hit (weblog search, `searchresults.vm` + `_day.vm`): as an R2 list entry (title, summary+Read More or full text, date, author, category, comment link). Site-wide (`frontpage/_entry.vm`): as an R1 recent entry with excerpt. Each links to R3.
- Demo: "storm" site-wide finds H4 (title) and B2 (title), newest first B2 then H4; "stormproof" finds only H2.

## 6. Text rendering and HTML safety

- Entry text and summary are stored and output as HTML, unchanged. Server-side sanitising is **off by default** (`J/util/HTMLSanitizer.java:52`, `weblogAdminsUntrusted` unset). SCOPE 5.1: keep at least paragraphs, line breaks, bold, italic, lists, links; scripts (script elements, event handlers, `javascript:` URLs) must not run.
- No automatic line-break or paragraph conversion: entry plugins ("Convert Line Breaks" etc.) apply only when selected on the entry, default none, and are out of scope (`WeblogEntry.java:935-968`). A newline in the stored HTML is just white space.
- Title: inserted unescaped by the Basic theme; R1 strips tags. Show it as text.
- Comment text: by default `users.comments.htmlenabled=false`, stored type `text/plain` and HTML-escaped on output (`WeblogEntryCommentWrapper.getContent`; `CommentServlet.java:256-267`). SCOPE 5.1: always plain text, line breaks kept, HTML appears as typed. The comment formatter plugins (autoformat, HTML subset, link markup) and the `htmlenabled` and `plugins` settings are dropped (not among the 20 settings). Name and URL are escaped. Do not turn URLs in comment text into links.
- A web address without `http://` or `https://` gets `http://` in front, and **ODD: the whole address is lower-cased** (`CommentServlet.java:236-249`, comment area).

## 7. Hit counting

Source (`PageServlet.java:250-257, 414-419`; `WeblogPageRequest.java:122-191`): one hit per successful view of a weblog home (any page number), category, tag, entry or custom page, by anyone, members included; also when served from cache. Not counted: 404s, search, feeds, the site-wide front page. Hits are queued in memory and added every 180 s to one row per weblog, created at the first hit (`HitCountQueue.java`, `HitCountProcessingJob.java:65-135`; `JPAWeblogEntryManagerImpl.java:1272-1305`).
SCOPE 5.6: add 1 at once for each view of R2 (home, category, tag, each page) and R3; never for R1, R4, not-found or writing screens; the view after posting a comment may or may not count. Reset: midnight UTC (all to 0) and per weblog on maintenance. No robot filtering.

## Files read

- `MIGRATION-SCOPE.md`, `README.md`: scope overrides and demo data.
- `roller/.../J/ui/rendering/servlets/PageServlet.java`: 404 rules, hit counting.
- `.../J/ui/rendering/servlets/SearchServlet.java`: unknown weblog, search rendering.
- `.../J/ui/rendering/servlets/CommentServlet.java` (lines 225-400): content type, URL normalising, reindex.
- `.../J/ui/rendering/util/WeblogRequest.java`, `WeblogPageRequest.java`, `WeblogSearchRequest.java`, `ParsedRequest.java`: handle, anchor, category, tag, page parsing.
- `.../J/ui/rendering/pagers/AbstractWeblogEntriesPager.java`, `WeblogEntriesLatestPager.java`, `WeblogEntriesPermalinkPager.java`, `WeblogEntriesListPager.java`, `WeblogsPager.java`, `AbstractPager.java`: paging and filters.
- `.../J/ui/rendering/pagers/SearchResultsPager.java`, `J/ui/rendering/model/SearchResultsModel.java`: result paging bug.
- `.../J/ui/rendering/model/SiteModel.java`, `PageModel.java`, `UtilitiesModel.java`: front-page queries, time zone of dates.
- `.../J/business/jpa/JPAWeblogManagerImpl.java`, `JPAWeblogEntryManagerImpl.java`, `JPABookmarkManagerImpl.java`: queries, tag counts, anchor.
- `.../J/business/search/lucene/SearchOperation.java`, `IndexOperation.java`, `IndexUtil.java`, `LuceneIndexManager.java`, `AddEntryOperation.java`, `ReIndexEntryOperation.java`, `RebuildWebsiteIndexOperation.java`, `FieldConstants.java`: fields, which entries.
- `.../J/business/HitCountQueue.java`, `runnable/HitCountProcessingJob.java`, `runnable/ScheduledEntriesTask.java`: delayed counting, reindex on publish.
- `.../J/business/plugins/entry/ConvertLineBreaksPlugin.java`, `plugins/PluginManagerImpl.java`, `plugins/comment/*.java`: formatting plugins.
- `.../J/pojos/WeblogEntry.java`, `Weblog.java`, `wrapper/WeblogEntryWrapper.java`, `wrapper/WeblogEntryCommentWrapper.java`: body choice, comments open, anchor.
- `.../J/util/HTMLSanitizer.java`, `Utilities.java`, `URLUtilities.java`: sanitising default, truncation, encoding.
- `.../J/business/MultiWeblogURLStrategy.java`: address composition.
- `.../J/ui/struts2/editor/WeblogConfig.java`, `EntryEdit.java`, `EntryRemove.java`: page-size check, inactive weblog, index updates.
- `.../R/pojos/*.orm.xml` (Weblog, WeblogEntry, Comment, TagAggregate, HitCount, Category, Bookmark): query conditions and order.
- `.../R/config/roller.properties`, `runtimeConfigDefs.xml`: defaults.
- `.../ApplicationResources.properties`: labels and date patterns.
- `.../webapp/themes/basic/*.vm`, `theme.xml`: R2/R3/R4 content.
- `.../webapp/themes/frontpage/*.vm`, `theme.xml`: R1 content.
- `.../webapp/WEB-INF/velocity/weblog.vm`: comments, form, categories, links, pager controls.
- `.../webapp/WEB-INF/jsps/editor/EntryEdit.jsp`: permalink display.

## Open points

1. Comment with a web address but no name: the source shows the host/"Unknown" without a link; scope 5.1 says "If a web address was given, the name is a link to it". Recommend following the scope: link whatever stands in the name's place.
2. HTML tag and attribute names are searchable words in the source. Recommend searching the text with tags removed: no reader expects a search for "strong" to hit markup. A tester comparing strictly would see a difference only for such words.
3. Directory paging: the source shows 25 per page, scope says "the list". Recommend all weblogs on R1.
4. Tags on R2: the Basic theme has no list, so no limit is defined. Recommend all tags of the weblog, by name.
