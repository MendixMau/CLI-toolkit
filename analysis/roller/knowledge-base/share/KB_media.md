# KB: Media files (screens 18 mediaFileView + search, 19 mediaFileAdd, 20 mediaFileEdit)

Paths: `W/` = roller/app/src/main/java/org/apache/roller/weblogger/, `R/` = roller/app/src/main/resources/, `J/` = roller/app/src/main/webapp/WEB-INF/jsps/editor/.

## Who
- All media actions: signed in + global `login` + weblog permission **post** (W/ui/struts2/editor/MediaFileBase.java:52; W/ui/struts2/util/UIAction.java:131; UISecurityInterceptor.java:60-116). Authors and Admins of the weblog, plus site administrators (global admin implies every weblog permission, JPAUserManagerImpl.java:370-374). Limited members (edit_draft), non-members, pending invitees: access denied, nothing changes.
- Menu: weblog menu, "Media Files", weblogPerms post (R/org/apache/roller/weblogger/ui/struts2/editor/editor-menu.xml). Not hidden when `uploads.enabled` is off.
- SCOPE: section 7: every directory/file id must belong to the screen's weblog. The source never checks this (view, move target, edit, delete, delete folder all load by id: MediaFileView.java:202,329; MediaFileBase.java:65,114,150; MediaFileEdit.java:122).

## Records
- MediaFileDirectory: name (255, required), description, weblog. Flat: no nesting. Every new weblog gets `default` with description "default directory" (JPAMediaFileManagerImpl.java:192-198; JPAWeblogManagerImpl.java:332). mediaFileAdd creates it if missing (MediaFileAdd.java:93-95).
- MediaFile: name (255, required), description (255), copyrightText (1023), sharedForGallery (bool, default false), length (bytes), width/height (default -1), contentType (**50**), originalPath (null), dateUploaded and lastUpdated (now), creator (user name), weblog, directory, tags (name max **30**) (W/pojos/MediaFile.java:48-64; R/sql/createdb.vm:412-442). No unique constraint on names.

## mediaFileView: folder view
- Directory chosen by `directoryId`, else `directoryName` (leading "/" stripped), else `default` (MediaFileView.java:197-212). Unknown: "Error viewing directory."
- Folder dropdown "Folder": all directories of the weblog, sorted by name with case-sensitive String order (MediaFileBase.java:178-190).
- "Sort by": Name (`name`, default), Date (`date_uploaded`), Type (`type`). Name = case-sensitive ascending; Date = **newest first**; Type = contentType ascending (MediaFileView.java:217-227; W/pojos/MediaFileComparator.java:50-56). No paging: all files of the directory.
- Tile: thumbnail for images (contentType starts `image/`), generic page icon otherwise; name cut at 47 chars; checkbox. Click opens the edit dialog (titled with the file name). Empty: "No files in this folder."
- Controls (J/MediaFileView.jsp): Toggle (select/unselect all), "Delete selected", "Move selected to:" appear only when files exist; the move-target dropdown lists all directories (current one included); "Delete folder" only when the folder is not `default` and not in search results (also for an empty folder). Delete/move buttons disabled until something is ticked. Sidebar (J/MediaFileSidebar.jsp): "Add Media File" (preselects current folder), "Add New Folder" (not on search results), search form.

## Create folder (createNewDirectory)
Order (MediaFileView.java:133-178):
1. Name null/empty: "Directory name is empty."
2. Contains "/": "Directory name is invalid."
3. A directory of this weblog with exactly this name (case-sensitive, W/pojos/Weblog.java:907-914): "New folder [x] already exists.  Please choose another name." (shown as info message, not error). So `default` is refused this way.
4. Else create with description null; weblog lastModified = now; "New folder [x] successfully created."; view switches to it.
- Name is **not trimmed**; spaces-only, `Default`, backslash, ".." accepted by the server. >255: "Error creating new directory".
- JSP: input maxlength 25; Create button disabled while trimmed name is empty. These count as rules.

## Delete folder
MediaFileView.java:321-355; JPAMediaFileManagerImpl.java:858-887. Confirm "Delete entire folder including all its media files?". Removes every file of it (stored bytes, thumbnail, tags, record), then the directory; weblog lastModified = now; "Media folder successfully deleted."; shows `default`.
- JSP only: the `default` folder is protected solely by hiding the button; the server has no check. Build: refuse deleting `default` in the server too. There is no rename of folders.

## Delete files
- "Delete selected", confirm "Delete selected media files?" (MediaFileBase.java:102-133). Each id that exists is removed (record, tags, bytes, thumbnail); missing ids skipped; weblog lastModified = now; "Media file(s) successfully deleted."; then the folder view (from search results: the `default` folder, search is lost). No check whether entries use the file.
- Single `delete` and `includeInGallery` actions (sets sharedForGallery true) exist on the server but no button calls them: dead UI (MediaFileBase.java:59-97).

## Move files
- "Move selected to:", confirm "Move selected media files?" (MediaFileBase.java:138-173). Files already in the target are skipped. Per moved file only the directory changes (lastUpdated unchanged); weblog lastModified = now (JPAMediaFileManagerImpl.java:106-132). "Media file(s) successfully moved." only if at least one moved; otherwise silent.
- ODD: no duplicate-name check in the target: two files with the same name can end up in one folder.

## Search
Form (J/MediaFileSidebar.jsp):
| Field | Values / default | Limit |
|---|---|---|
| Name | text | JSP 255 |
| Type | Any (default), Others, Image, Video, Audio | |
| Size operator | `>` (default), `>=`, `=`, `<=`, `<` | |
| Size | whole number | JSP 10 chars |
| Unit | Bytes (default), KB, MB | KB=1024, MB=1048576 |
| Tags | space separated | JSP 50 |
- Search button (JSP) disabled while name, tags, size are blank and type is Any. Server check (MediaFileView.java:426-434): name, tags, type empty and size 0 → "Please enter one or more criteria for search." ODD: "Any" is a non-empty value, so from the form this never fires.
- Scope: all directories of the weblog (JPAMediaFileManagerImpl.java:543-544). Criteria are ANDed:
  - Name: trimmed, "%" appended if absent: **prefix** match with SQL LIKE (`%`,`_` typed by the user are wildcards; case-sensitivity is that of the database) (:546-554).
  - Size: only if > 0; bytes = size × unit factor, compared with length using the operator (MediaFileSearchBean.java:161-183). 0 or negative ignored.
  - Tags: split on single space; a file matches if it has **any** of them (OR), exact match against stored tags; input is not lower-cased or cleaned, so `Harbour` does not find `harbour` (:582-596; Bean:185-187).
  - Type: Image/Video/Audio = contentType starts `image/`/`video/`/`audio/`; Others = none of the three (:598-612).
- Order: always by name. ODD: the bean has a sortOption (0 name, 1 date, 2 type) but the form never sends it.
- Paging: PAGE_SIZE 10; offset pageNum×10, fetch 11 to detect "more" (Bean:189-193; MediaFileView.java:279-288). ODD: the JSP renders **no next/previous links**, so only the first 10 matches are ever visible.
- Result page: "Search Results"; "Found N matching results." (N = shown, max 10) or "No matching results found. Try widening your search."; "You searched for all media files matching the following criteria:" then lines "Files named like X", "Files of size OP N UNIT", "Files of type T" (also "Any"), "Files with tags X". Reset button returns to the folder view. Delete/move work on results; changing "Sort by" or folder leaves the search. With no results, no file controls.

## mediaFileAdd (upload)
Form (J/MediaFileAdd.jsp; multipart): Name (JSP 255), Description (textarea), Copyright statement (textarea), Tags (space separated, JSP 255), Folder (dropdown, preselected), "Include in Gallery?" (unchecked), **5 file inputs**. Upload disabled until a file is chosen. JSP: with one file the Name box shows its file name; with several it shows "(Multiple names)" and is disabled. Cancel → media view. SCOPE 5.9: five at once or one at a time are both fine.
- ODD: the typed Name is **ignored**; each file is stored under its own uploaded file name (MediaFileAdd.java:153-170). Description, copyright, tags, gallery flag and folder apply to all files.
- There is **no field validation** on add (no validation.xml) and **no duplicate-name check**: same names are accepted, within one batch or against existing files.

Save order (MediaFileAdd.java:129-232):
1. `uploads.enabled` false: "File Upload has been turned off"; nothing stored. (The form itself still opens.)
2. No files: form again, no message.
3. Per file, independently: name = file name, cut at a NUL char and trimmed; if it contains "/", "\" or "..": `The path [x] is invalid.  Paths may not contain "/", "\", or ".."` and skip (in practice only ".." can occur, the upload layer strips paths). Content type = the one the browser sent; if null or ending `/octet-stream`, guessed from the file extension (Java mime table plus png → image/png; unknown stays application/octet-stream) (:184-192; W/util/Utilities.java:1004-1017). Then `canSave` (below); refused → its message is collected, file not stored. Any exception (name >255, description >255, copyright >1023, tag >30, content type >50, DB error) → "Error uploading file {typed Name}" and that file is not stored.
4. Success only if at least one file passed and there is no error at all: "Uploaded file(s):" + one link per file, then the success page listing images (thumbnail, name, type, bytes, W x H, link) and other files; buttons "Upload more...", Cancel (to the folder). "Create new weblog post"/enclosure choice are out of scope.
- **Partial success**: files that passed stay stored even though the form is shown again with only the errors of the others. Files stored earlier in the batch count against the folder quota of later ones.
- ODD: creator is never set on upload (null). Long MIME types (e.g. .docx, 71 chars) fail on the 50-char column (see open points).

## FileContentManagerImpl.canSave (W/business/FileContentManagerImpl.java:183-240)
Arguments: weblog, file name, content type, size in bytes. Checks in this order, the first failure returns:
1. `uploads.enabled` (default true) false → "File Upload has been turned off".
2. `uploads.file.maxsize` (MB, float, default 2.00): max = (int)(1048576 × value). size > max → `File x larger than maximum 2.00 MB allowed`. Equal is allowed.
3. `uploads.dir.maxsize` (MB, default 20.00): max = (long)(1048576 × value). used + size > max → `You cannot exceed the maximum directory size of 20.00 MB.` Equal is allowed. Source "used" = total bytes of all files under the weblog's storage folder, thumbnails included (:245-268). SCOPE 5.9: used = sum of the lengths of the weblog's media files (all directories); thumbnails do not count.
4. Type check → `File x content-type y not allowed`.
(`overQuota`, :150, has nothing to do with these screens.)

Type algorithm (:274-380):
- `uploads.types.allowed` (default empty) and `uploads.types.forbid` (default `exe`): remove all whitespace, split on ",", empty items dropped. An item containing "/" is a content-type rule; otherwise an extension rule.
- contentType null or without "/" → refused.
- allowed list empty → ok = true. Else ok = true only if (a) lower-cased file name **ends with** a lower-cased extension rule, or (b) a type rule matches.
- Then forbid (overrides): extension rule suffix match or type rule match → ok = false.
- Type rule match: rule `*/*`; or rule equals contentType exactly (case-sensitive); or main types equal and rule subtype is `*`. No other wildcard (`*/png` matches nothing).
- ODD: extension rules are plain suffixes without a dot: forbid `exe` also refuses `readme.fooexe` or a file named `annexe`; allow `png` accepts `xpng`.

## What a stored upload does (JPAMediaFileManagerImpl.java:203-228, 252-292)
Record + tags stored; weblog lastModified = now; bytes saved under the file id. If contentType starts "image/" (any case): decode the image; store width and height; write a PNG thumbnail: if width > height and width > 120: w=120, h=(int)(height×120/width); else if height ≥ width and height > 120: h=120, w=(int)(width×120/height); else original size (MAX 120x120; MediaFile.java:491-510). Undecodable images (e.g. SVG, WEBP) are stored with width/height -1 and no thumbnail, without error.

## Tags
Split the text on space , newline CR FF TAB (Utilities.java:936-942). Each: drop `"` and `,` and any char that is neither ASCII 33-126 nor a Unicode identifier char; lower-case in the weblog's locale (on add the default locale) (Utilities.java:901-930). Empty results skipped, duplicates collapsed (MediaFile.java:214-279). Editing replaces the set: missing tags removed, new ones added; blank text removes all. Displayed space-joined, **order undefined** (a set).

## mediaFileEdit (dialog)
Shows: thumbnail (images; click opens file), "Type: t Size: n bytes", "Image: W X H pixels" (images), read-only URL with copy button (SCOPE 5.9: replace by open/download). SCOPE: no public address needed.
Fields: Name (required; JSP maxlength 100; server 255), Description (textarea; 255), Tags (JSP 100), Copyright (JSP 100; server 1023), Folder, gallery checkbox. originalPath field is hidden (`mediafile.originalPathEdit.enabled=false`). Buttons Save, Cancel.
Validation order:
1. All field rules together (R/org/apache/roller/weblogger/ui/struts2/editor/MediaFileEdit-validation.xml): "Name is a required field" (blank after trim), "Name cannot be more than 255 characters", "Description cannot be more than 255 characters", "Copyright text cannot be more than 1023 characters" (lengths measured trimmed; value stored untrimmed).
2. Duplicate: another file (not this one) with exactly the same name in the **selected** folder → "The file name x is already in use, you will need to choose another" (MediaFileEdit.java:81-86). Case-sensitive. So renaming or moving via this dialog is refused on a clash. No "/", "\" or ".." check on rename.
Save (:117-158): write name, description, copyright, tags, gallery flag (originalPath becomes null); lastUpdated = now; weblog lastModified = now; if the folder differs, move it. contentType, length, dimensions, dateUploaded, creator unchanged. "Media file successfully updated." (plus "successfully moved"); dialog closes and the list reloads. Other exceptions (e.g. tag >30): "Upload failed for [name]".

### Replace file content: server code only, **no control on the screen**
MediaFileEdit has `uploadedFile` (:125-129) but MediaFileEdit.jsp has no file input, so it is unreachable from the UI: do not offer it (open point). If posted anyway: length and contentType taken from the new file (no extension guessing), `updateMediaFile(..., stream)` commits the metadata, **then** runs canSave (quota counts the old bytes too); on refusal: "Upload failed for [name]", old bytes kept but the new name/length/type already stored (ODD); on success bytes overwritten, image thumbnail/dimensions rebuilt (JPAMediaFileManagerImpl.java:315-339).

## Effects elsewhere
Weblog lastModified changes on create/delete folder, upload, edit, move, delete files. No mail, pings or hit counts. Weblog removal: the source leaves stored files of non-default folders; SCOPE: remove all. Theme import media files (`createThemeMediaFile`) are out (SCOPE 5.2).

## Files read
- MIGRATION-SCOPE.md: 5.9 and section 7 override uploads and ownership.
- README.md: demo directories and files.
- roller W/ui/struts2/editor/MediaFileView.java: folder ops, search flow.
- W/ui/struts2/editor/MediaFileBase.java: POST permission; delete/move.
- W/ui/struts2/editor/MediaFileAdd.java: per-file loop, partial success.
- W/ui/struts2/editor/MediaFileEdit.java, MediaFileBean.java: edit rules, copied fields.
- W/ui/struts2/editor/MediaFileSearchBean.java: units, paging.
- W/business/FileContentManagerImpl.java: canSave.
- W/business/jpa/JPAMediaFileManagerImpl.java: effects, search query, thumbnails.
- W/business/jpa/JPAPersistenceStrategy.java: flush commits.
- W/pojos/MediaFile*.java, Weblog.java: tags, thumbnail size, comparators.
- W/util/Utilities.java, util/RollerConstants.java: tag cleaning, type guess, units.
- W/ui/struts2/util/UIAction.java, UISecurityInterceptor.java; JPAUserManagerImpl.java: permission check.
- R/org/apache/roller/weblogger/pojos/MediaFile*.orm.xml: cascades.
- R/.../editor/MediaFileEdit-validation.xml, editor-menu.xml: validation, menu.
- R/.../config/runtimeConfigDefs.xml: upload defaults.
- R/sql/createdb.vm: column sizes.
- R/struts.xml, struts.properties, ApplicationResources.properties: actions, messages.
- J/MediaFileView.jsp, MediaFileSidebar.jsp, MediaFileAdd.jsp, MediaFileAddSuccess.jsp, MediaFileEdit.jsp: JSP limits.
- Struts 2.5.29 validator classes (jar): length is measured trimmed.

## Open points
1. Search shows only 10 results (no pager links). Recommend: add simple next/previous over the same 10-per-page order (strict parity: show the first 10).
2. Replace file has no UI. Recommend: leave out.
3. Column overflows (content type >50, tag >30, name >255, description >255 on upload) fail with a generic error. Recommend: keep tag, name, description, copyright limits with a message naming the cause; store content types up to 255 (the 50 limit is a schema accident; lead to decide).
4. Name search case-sensitivity depends on the database. Recommend case-sensitive prefix.
