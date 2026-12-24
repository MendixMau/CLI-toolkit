# KB: Blogroll (screens 14 bookmarks, 15 bookmarkAdd/Edit, 16 folderAdd/Edit, 17 bookmarksImport)

Paths: `W/` = roller/app/src/main/java/org/apache/roller/weblogger/, `R/` = roller/app/src/main/resources/org/apache/roller/weblogger/, `J/` = roller/app/src/main/webapp/WEB-INF/jsps/editor/.
Screen words: folder = "blogroll", bookmark = "blogroll link".

## Who
- All six actions (bookmarks, bookmarkAdd, bookmarkEdit, folderAdd, folderEdit, bookmarksImport): signed in, global `login`, weblog permission **admin** (none overrides the default in W/ui/struts2/util/UIAction.java:124-132). Authors (post), Limited and non-members are denied; site administrators pass for any weblog (JPAUserManagerImpl.java:370-374).
- Menu: weblog menu, "Blogroll", weblogPerms admin (R/ui/struts2/editor/editor-menu.xml).
- SCOPE: section 7: folder, bookmark and move-target ids must belong to the screen's weblog. The source checks none (W/ui/struts2/editor/Bookmarks.java:75,137,163,228; BookmarkEdit.java:68,78; FolderEdit.java:77).

## Records
- Folder: name (required, 255), weblog. Flat, no nesting, no order field.
- Bookmark: name (255, required), url (255, required), feedUrl (255), description (255), image (255), priority (int, required), folder (R/pojos/WeblogBookmark.orm.xml; roller/app/src/main/resources/sql/createdb.vm:121-138).
- Deleting a folder deletes its bookmarks (cascade, R/pojos/WeblogBookmarkFolder.orm.xml). Deleting a weblog deletes its folders and bookmarks.
- A new weblog gets folder `default` holding two links from `newuser.blogroll` (roller.properties:607-609): "Apache Software Foundation" `http://apache.org` (priority 0) and "Apache Roller Project" `http://roller.apache.org` (priority 1), description "" (JPAWeblogManagerImpl.java:309-330). SCOPE 1.4: roller.properties defaults are part of the behaviour. (Demo data lists its own links.)
- No HTML sanitising of names/descriptions: `weblogAdminsUntrusted` is unset, so off (W/util/HTMLSanitizer.java:52,94-100). Show as plain text.
- Every successful change (bookmark add/edit/delete/move, folder add/rename/delete, import) sets weblog lastModified = now (JPABookmarkManagerImpl saveBookmark, removeBookmark, saveFolder, removeFolder). ODD: import does not.

## Priority and order
- Links are listed by priority ascending (order-by in ORM). No control changes the order.
- New link: priority = (priority of the last link in the folder) + 1, or 0 if the folder was empty (WeblogBookmark.java:81-88; JPABookmarkManagerImpl.saveBookmark).
- Edit and move **keep** the priority. So after a move two links may tie; tie order is unspecified (SCOPE: free).

## bookmarks screen (J/Bookmarks.jsp, BookmarksSidebar.jsp)
- Shows folder `folderId`, else `default` (Bookmarks.java:71-85). Title "Manage blogrolls in weblog {handle}"; tip differs for `default` and other folders.
- "Blogroll name": `default` is read-only text; other folders have a text box with "Rename" and "Cancel" (enabled only when the text changed and is not blank).
- "Switch to blogroll": empty option, then all **other** folders of the weblog (no defined order; recommend by name), then "New blogroll...".
- Table: select-all checkbox, Name (cut ~50 chars), URL (clickable, new tab, cut ~90), edit icon. Sorted by priority. Empty: "There are currently no Blogroll links". No paging.
- Buttons: "Add blogroll link" always; "Move selected to" + target list (other folders only) if the folder has links **and** another folder exists; "Delete selected" if it has links; "Delete current blogroll" if not `default`; sidebar "New blogroll". Move/Delete disabled until something is ticked.

## Folder create / rename
Field: Name (maxlength 255, JSP; Save disabled while trimmed blank).
Order:
1. "Name is a required field" (blank after trim) / "Name cannot be more than 255 characters" (trimmed length) (R/ui/struts2/editor/FolderEdit-validation.xml).
2. Only if creating, or the new name differs from the old: if any folder of this weblog has that name **ignoring case**: "The folder name x is already in use, please choose another name" (FolderEdit.java:146-153; W/pojos/Weblog.java:891-898). So a second `Default` is refused.
3. Save: name stored as typed (not trimmed).
- Create: "Folder created"; screen switches to the new (empty) folder. Rename: "Folder name updated".
- ODD: changing only the letter case of a folder's own name is refused (names differ, case-insensitive match is itself). Keep.
- `default` protection for rename is JSP only (no input shown); the server would rename it and break the screen. Build: server refuses renaming `default`.
- ODD/JSP: the dialog posts by AJAX and only looks for the *bookmark* duplicate text, so a refused folder name reports success silently. SCOPE 3: show the reason instead.

## Folder delete
- Confirm "Confirm Blogroll Delete" / "Are you sure you want to delete blogroll and all of its links?" + name, Yes/No.
- `default` → "Cannot delete default bookmark", nothing changes (server check, Bookmarks.java:167-170; exact, case-sensitive name).
- Else remove folder and links; show `default`. No success message in the source (show one, SCOPE 3).

## Bookmark add / edit
Dialog "Adding new bookmark in folder: X" / "Editing bookmark in folder: X". Fields in form order, all maxlength 255 (JSP):
| Field | Label | Required |
|---|---|---|
| name | Name | yes |
| url | Bookmark URL | yes |
| feedUrl | Newsfeed URL | no |
| description | Description | no |
| image | Image URL | no |

Server validation, all reported together (R/ui/struts2/editor/BookmarkEdit-validation.xml):
- name: "Name is a required field"; "Name cannot be more than 255 characters"
- description: "Description cannot be more than 255 characters"
- url: "Bookmark URL is a required field"; "The URL you entered is not valid"
- image: "The image URL you entered is not valid" (only if non-blank)
- feedUrl: "The feed URL you entered is not valid" (only if non-blank)

Then duplicate: if adding, or the name changed: another link **in the same folder** with exactly that name (case-sensitive) → "Bookmark with that name already exists in folder" (BookmarkEdit.java:120-126; WeblogBookmarkFolder.java:176-183). Same URL twice is allowed; same name in other folders is allowed.

Server URL rule (Struts 2.5.29 URLValidator, applied to the **trimmed** value, case-insensitive):
`^(?:https?|ftp)://(USER(:PASS)?@)?#?((LABEL.)*[a-z][a-z0-9-]*[a-z0-9] | IPv4)(:digits)?(/path)*(?query)?(#fragment)?$` with LABEL=`[a-z0-9]([a-z0-9-]*[a-z0-9])?`; path/query/fragment chars `a-z0-9 $_.+!*'(),;:@&=-` or `%XX` (query also `/ :`). No spaces or non-ASCII.

JSP rule, stricter, also a rule (scope 2): Save stays disabled unless name and url are non-blank and every non-blank URL (url, image, feed; trimmed) matches `^(http|https|ftp)://[a-z0-9]+([\-\.][a-z0-9]+)*\.[a-z]{2,5}(:[0-9]{1,5})?(/.*)?$` (case-insensitive) (roller/app/src/main/webapp/theme/scripts/roller.js:207-209). Messages: "Name and Bookmark URL are required." / "These URLs are invalid: Bookmark URL, Image URL, Newsfeed URL". So `http://localhost`, IPs, `user@host`, or `?q` directly after the host are blocked on screen. A user's input must pass both.
- **No URL prefixing**: nothing adds `http://`; `www.example.org` is refused. Values are stored exactly as typed (surrounding spaces included; recommend trimming URLs, invisible to tests of accept/refuse). Empty optional fields are stored as "".
- Edit changes name, url, feedUrl, description, image; folder and priority unchanged (BookmarkBean.java:86-92).
- Messages `Bookmark "x" created` / `Bookmark "x" updated` (BookmarkEdit.java:108). ODD: the UI posts adds to bookmarkEdit too (empty id), which works and applies the duplicate check, but would say "updated". Say created/updated correctly.
- JSP bugs, do **not** copy: "Add" does not clear the hidden id and description left from an earlier opened edit, so an "add" can overwrite that link; names with apostrophes break the edit icon.

## Delete and move links
- Delete: confirm "Confirm Selected Link Delete" / "Are you sure you want to delete the selected blogroll links?" (Yes/No). Removes each selected id that exists (Bookmarks.java:121-157). Remaining priorities unchanged. No success message.
- Move: target chosen from other folders; each selected link gets the new folder, keeps priority (Bookmarks.java:218-253). ODD: **no duplicate-name check** on move; a folder can end up with two links of one name (editing one of them without changing its name is still accepted). Failure: "Error performing move, parent to child moves not allowed" (legacy text). No success message.

## OPML import (screen 17)
- ODD: the sidebar link is commented out (J/BookmarksSidebar.jsp), so the source reaches it only by address. SCOPE 4.1 lists it: offer it ("Import Blogroll via OPML") to weblog admins.
- Form: one file input; "Import", "Cancel" (back to the blogroll). Title "Import OPML Bookmarks", "Import bookmarks in to weblog {handle} via OPML". No check of extension or content type. Independent of the `uploads.*` settings (no canSave).
- No file: form again, no message.
- Size must be **< 4,096,000 bytes** (4 × 1,024,000); else "Error importing bookmarks: The file is greater than 4 MB, and has not been written to stream. File Size: N bytes.  This is a limitation of this particular web application" (BookmarksImport.java:46-47,84-123).
- Read as text in the platform default charset (the XML declaration's encoding has no effect; recommend UTF-8; a leading BOM would fail to parse).
- Folder name = `imported-` + `yyyyMMddHHmmss` of now (server time; app: UTC) (:96-99). If it already exists (same second) the links are appended to it.

Parsing (W/business/jpa/JPABookmarkManagerImpl.java importBookmarks / importOpmlElement):
1. Parse as XML. Root element name is not checked. It must have a child `body`; otherwise, or if not well formed, the whole import fails: "Error importing bookmarks: <exception text>", nothing stored (no folder).
2. Create the folder (even if the body yields no links).
3. Every **child element of body** (any name) is processed in document order:
   - attributes (case-sensitive): text, title, description, url, xmlUrl, htmlUrl
   - title = title ?? text
   - desc = description ?? title
   - xmlUrl = xmlUrl ?? url
   - url = htmlUrl ?? url
   - title, desc, url, xmlUrl each cut to 255 chars
   - if the element has **no child elements** (leaf): store a link only if title ≠ null and url ≠ null: name=title, url=url, description=desc, feedUrl=xmlUrl, image=null, priority = next (0,1,2…). Else skip silently.
   - else (it has children): the element itself makes no link; recurse into its child elements **named `outline`** only. Nested structure is flattened into the one folder.
- "??" means attribute absent; an empty attribute counts as present (`htmlUrl=""` gives url "", a blank name is possible).
- No URL validation, no prefixing, no duplicate-name check: any strings are stored. An outline with only xmlUrl (no htmlUrl/url) is skipped.
- Success: "Imported OPML bookmarks into folder [imported-…]", then the blogroll screen showing `default` (switch list contains the new folder).
- All or nothing: any error leaves no folder and no links (BookmarksImport.java:124-126; nothing flushed).
- Build note: do not resolve external entities/DTDs (the source's SAXBuilder is unhardened; not behaviour to copy).

## Related (not this area)
R2 shows the links of blogroll `default` (SCOPE 5.1), in priority order. No mail, pings or hit counts here.

## Files read
- MIGRATION-SCOPE.md: screens 14-17 in scope; ownership rule.
- README.md: demo folders and links.
- roller W/ui/struts2/editor/Bookmarks.java: view, delete, move, default protection.
- W/ui/struts2/editor/BookmarkEdit.java, BookmarkBean.java: duplicate rule, stored fields.
- W/ui/struts2/editor/FolderEdit.java, FolderBean.java: case-insensitive folder names.
- W/ui/struts2/editor/BookmarksImport.java: size limit, folder name.
- W/business/jpa/JPABookmarkManagerImpl.java: OPML parsing, saves.
- W/business/jpa/JPAWeblogManagerImpl.java: default folder and default links.
- W/business/jpa/JPAUserManagerImpl.java, W/ui/struts2/util/UIAction.java: permissions.
- W/pojos/WeblogBookmark.java, WeblogBookmarkFolder.java, Weblog.java: priority, name checks.
- W/util/HTMLSanitizer.java: sanitising off.
- R/pojos/WeblogBookmark*.orm.xml, Weblog.orm.xml: order, cascades.
- R/ui/struts2/editor/*-validation.xml, editor-menu.xml: validation, menu.
- R/config/roller.properties: newuser.blogroll.
- roller/app/src/main/resources/sql/createdb.vm: column sizes.
- roller app/src/main/resources/ApplicationResources.properties: messages.
- J/Bookmarks.jsp, BookmarksSidebar.jsp, BookmarksImport.jsp: JSP rules.
- roller app/src/main/webapp/theme/scripts/roller.js: client URL regex.
- Struts 2.5.29 URLValidator/StringLength validators (jar): server URL regex.

## Open points
1. Two URL rules (screen regex stricter than server). Recommend: apply the screen regex (it is what a user of the source can save), with the message naming the bad field.
2. OPML import link is disabled in the source sidebar. Recommend: show it, since scope lists the screen.
