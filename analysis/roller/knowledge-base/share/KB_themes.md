# KB: themes, stylesheet, templates

Paths relative to `roller/app/src/main/`; `J/` = `java/org/apache/roller/weblogger/`.

## 0. Common

- Screens themeEdit, stylesheetEdit, templates (add/remove), templateEdit (execute/save). Each needs global `login` and weblog permission `admin` (no action overrides the default, `J/ui/struts2/util/UIAction.java:125-132`; check in `UISecurityInterceptor.java`). Menu "Design" (`res editor-menu.xml`): Theme, Stylesheet, Templates; needs weblog `admin`; shown only if `themes.customtheme.allowed`.
- SCOPE (7): with `themes.customtheme.allowed` off, all theme, stylesheet and template screens are not offered and are refused by the server (this includes choosing a shared theme). Stored themes and templates stay. Also hide the main-menu theme link (`MainMenu.jsp:126`).
- SCOPE (7): a template (and stylesheet) is only reachable through its own weblog. Source `templateEdit`/`templates!remove` load by id with no ownership check (`TemplateEdit.java:59-65`, `Templates.java:213`).
- `Weblog.editorTheme` = shared theme id (`basic`, `gaurav`) or `custom`.
- A weblog template record: name, action, description, link, navbar, hidden, lastModified, one text (standard rendition). No DB unique constraint on name or link (`resources/sql/createdb.vm:97-111`); uniqueness is only what the actions check.
- Actions (`ThemeTemplate.ComponentType`), labels: WEBLOG "Weblog", PERMALINK "Permalink", SEARCH "Search", TAGSINDEX "Tag Index", STYLESHEET "Stylesheet", CUSTOM "Custom".
- Every template save or removal also sets the weblog's lastModified (`J/business/jpa/JPAWeblogManagerImpl.java:244-264`).
- Removing a weblog removes its templates.

## 1. Template methods (JPAWeblogManagerImpl.java)

- `getTemplate(id)` (512): null for ids ending `.vm`.
- `getTemplateByLink/ByAction/ByName(weblog, x)` (525, 551, 577): exact match within the weblog, single result or null. Two matches would raise an error, so the app should keep name, non-empty link and non-CUSTOM action unique per weblog.
- `getTemplates(weblog)` (603): all of the weblog's templates ordered by name.
- `saveTemplate`, `removeTemplate`: store/delete (renditions cascade), then touch the weblog.

Theme lookups: for a shared-theme weblog, `getStylesheet()` = the weblog's template with action STYLESHEET (the override) if it exists, else the theme's stylesheet (`J/business/themes/WeblogSharedTheme.java:122-140`). For a custom weblog it is the template with action STYLESHEET, possibly none.

## 2. ThemeEdit

### Screen
- Two radios: "Shared Theme" / "Custom Theme", preselected from editorTheme.
- Theme dropdown (enabled themes sorted by name: Basic, Gaurav) with description and preview image; preselected = current theme (first theme if custom). Preview button: out of scope.
- JSP: the current-state text and the "Update Theme" button depend on the proposed change (`ThemeEdit.jsp`). "Cancel" restores the original choice.

| Current | Selected | Shown |
|---|---|---|
| shared | same theme | "Your current theme is X" + "using custom override stylesheet." or "using the Shared Theme default stylesheet."; no button |
| shared | other theme | "You are proposing to switch to a new Shared Theme." + Update |
| shared | Custom | "...switch from a Shared Theme to a Custom Theme." + import choice + Update |
| custom | Custom | "This weblog is using a custom theme."; no button, no import possible |
| custom | Shared (dropdown visible) | "...switch from a Custom Theme to a new Shared Theme." + Update |

- "Custom override stylesheet" = weblog is shared, its theme has a stylesheet, and a DB template exists with that stylesheet's link (`ThemeEdit.java:77-100`).
- Import choice (shared to custom): if the weblog has NO template with action WEBLOG (`isFirstCustomization`, 234): text "Since this is the first time using a custom theme, Roller will copy the templates from your existing Shared Theme so you can edit them.", import is forced (hidden true). Otherwise a warning ("This blog already has a custom theme defined... switch back to using that theme, or over write it") and a checkbox "Import the Shared Theme selected above and overwrite existing custom theme.", default unchecked.
- ODD/JSP: the theme imported is the dropdown's value. The dropdown is hidden in the custom view but keeps the last selection; normally it is the current theme.

### Save to custom (`ThemeEdit.java:128-166`)
1. If import requested and a theme id is given: skipStylesheet = (custom override exists AND selected id equals the current editorTheme). Run importTheme. Message "Shared theme {name} imported into custom templates". On failure: generic system error, nothing more.
2. editorTheme = `custom`, save weblog.
3. Messages "Theme set to custom" and "Use the Stylesheet and Templates tabs above to edit your custom theme."

Without import nothing else changes: existing templates and any override stylesheet stay and are now the custom theme (an override becomes the custom stylesheet; without one the custom theme has no stylesheet).

### Save to shared (`ThemeEdit.java:168-222`)
1. Unknown theme id: error "Theme not found", nothing changes.
2. If new id differs from the current editorTheme AND the weblog's current theme has a stylesheet (shared: always for both themes; custom: only if a STYLESHEET template exists): delete the weblog's STYLESHEET template if any.
3. editorTheme = id, save.
4. Message "Theme set to {name}" only if the theme changed. ODD: saving the same theme gives no message and changes nothing but lastModified.

Kept in both cases: all other templates (they are simply unused while shared, but still listed on Templates). Deleted: only the stylesheet template (custom or override).

## 3. ThemeManagerImpl.importTheme(weblog, theme, skipStylesheet) (`J/business/themes/ThemeManagerImpl.java:136-308`)

For each theme template, including the stylesheet:
1. Find the existing weblog record: action not CUSTOM: by action (and remember the action as imported); CUSTOM: by name.
2. Create a new record if none.
3. Unless (it is the stylesheet AND skipStylesheet): overwrite action, name, description, link, hidden, navbar from the theme; lastModified = now; text = theme's standard contents. With skipStylesheet the stylesheet record is left exactly as is.

Then delete every weblog template whose action is non-CUSTOM and was not among the imported actions (e.g. importing Basic deletes a TagsIndex template). CUSTOM templates not named in the theme are kept untouched. Finally editorTheme = `custom`.

Consequences:
- Action templates are renamed to the theme's names (e.g. Gaurav permalink `Entry` becomes `permalink` when Basic is imported).
- Custom theme templates with the same name lose the user's edits (text, description, link, navbar, hidden).
- Stylesheet field values: action STYLESHEET, name/description/link from `<stylesheet>`, hidden=false, navbar=false (`SharedThemeFromDir.java:269-292`). An existing STYLESHEET record is reused, so switching themes renames it.
- A theme template with no `<link>` stores no link (null).
- ODD: a CUSTOM theme template is matched by name only; a same-named record with another action would be turned into CUSTOM. An action theme template does not look at names, so it can create a duplicate name (existing CUSTOM template `Entry` + Gaurav import with no permalink record). Recommended: then overwrite the same-named record.
- SCOPE (5.2): theme resource files are not imported (source `ThemeManagerImpl.java:293-367` creates media directories and files); only the standard text; content type and template language dropped.

## 4. StylesheetEdit (`J/ui/struts2/editor/StylesheetEdit.java`)

The edited record is the weblog's DB template whose link equals the stylesheet link: shared weblog: the theme stylesheet's link (finds the override); custom weblog: the link of its STYLESHEET template (63-90).

| State | Screen offers |
|---|---|
| shared, override exists | text area (standard), Save, Revert, Delete; "You can customize!..." |
| shared, no override | "The Shared Theme you are using provides a customizable stylesheet. Would you like to copy that stylesheet into your weblog so you can edit it?" + button "Copy Stylesheet" |
| custom with stylesheet template | text area, Save only |
| custom without | "The Custom Theme you are using does not provide a customizable stylesheet, but since you are using a Custom Theme, you can add any stylesheets and new templates that you wish." |
| shared theme without stylesheet | "does not provide a customizable stylesheet" (unreachable with Basic/Gaurav) |

- Copy (`copyStylesheet`, 119-187): if no override: create template {action STYLESHEET, name, description, link from theme, hidden=false, navbar=false, lastModified=now, text=theme text}. Message "Custom stylesheet created successfully." It then always runs revert, so "Stylesheet reverted successfully." also appears. ODD: if an override already exists (stale page, double click) it creates nothing but reverts it, discarding edits. App: a double click creates one record.
- Save (192-241): text = submitted (may be empty, no length limit), action forced to STYLESHEET, lastModified=now. "Stylesheet updated successfully."
- Revert (246-299, shared only): confirm "Are you sure you want to revert your stylesheet to the theme default?"; text = theme text, lastModified=now; name/description/link unchanged. "Stylesheet reverted successfully." In custom mode revert does nothing.
- Delete (304-335, shared only): confirm "Are you sure you want to delete your stylesheet and use the themes default instead?"; removes the override. "Stylesheet deleted successfully. Your theme is now using the Shared Theme default." Screen returns to the Copy state.
- None of these changes editorTheme.

## 5. Templates list (`J/ui/struts2/editor/Templates.java`)

- List (71-130): all weblog templates ordered by name, minus the record whose link equals the current theme's stylesheet link. No paging. For a shared weblog these are only DB records (leftovers or added ones), never the theme's templates.
- Columns: Name (link to edit; different icon for hidden), Action (label), Description, Remove (trash, or a lock when the template is required and the weblog is custom).
- Shared weblog shows "Reminder: You are currently using the {id} shared theme, so some template edits may not effect how your blog looks."
- Empty: "No templates defined. Select action 'weblog' to create from scratch or a predefined theme from the Theme tab."

### Add (sidebar "Add a new template": Name, Action select, button "Add")
Allowed actions (order of the dropdown):
- custom weblog: Weblog, Permalink, Search, Tag Index (each only if no listed template has that action), Custom (always). Default: the first.
- shared weblog: Weblog (only if none exists; preselected), Custom.

Server does not re-check the action list (crafted value accepted). App: offer and accept only the allowed ones.

Validation (267-292), all reported together:
1. name empty: "Name is a required field"; else length > 255: "Name cannot be more than 255 characters". No trimming: blanks are accepted.
2. no action: "The Action is a required field".
3. a template with the typed name exists (exact): "The template {name} already exists."

Stored (139-188): action; name = typed, but for action WEBLOG forced to `Weblog` (after the check); link = typed name for CUSTOM, none for the others; description none; hidden=false; navbar=false; lastModified=now; text = `<html><body></body></html>`. No success message; the form is cleared. On refusal nothing is stored.
ODD: the link is not checked for uniqueness; adding WEBLOG while a template named `Weblog` exists duplicates the name. Recommended: refuse both with "already exists".
ODD: a CUSTOM template named `Weblog` or `_day` becomes required.

### Required templates and removal
required = name is `Weblog` or `_day`, or link is `Weblog` (`J/pojos/WeblogTemplate.java:43,158-171`).
Remove (209-264): confirm "Are you sure you want to remove this template: : '{name}'?". Refused only when required AND weblog is custom: "You cannot remove a required template". In shared mode anything listed can be removed. Unknown id: "Error removing template". If the removed template is named `Weblog`, the stylesheet record (by the current theme's stylesheet link) is deleted too; reachable only in shared mode, so it deletes the override. No success message.

## 6. TemplateEdit (`TemplateEdit.java`, `TemplateEditBean.java`, `TemplateEdit.jsp`)

"custom template" below = action CUSTOM and not required.

| Field | Shown/editable | Max | Saved when |
|---|---|---|---|
| Name (required) | always; read-only if required | 255 | custom template only |
| Action | read-only | | never changes |
| Link (path) | only custom template | 255 | custom only |
| Description | always; read-only if required | 255 | custom only |
| Text | always | none | always |
| Hidden ("cannot be accessed via URL") | only if custom ("Advanced Settings") | | custom only |
| Include in page menu (navbar) | same | | custom only |

(Template language and content type: dropped by SCOPE.)

ODD: for a non-required action template (Permalink, Search, Tag Index) name and description look editable but the change is silently discarded; only the text is saved. Recommended: show them read-only.

Validation:
1. Declarative first (`res .../editor/TemplateEdit-validation.xml`), all together: name required (blank-only refused, "Name is a required field"), name > 255, link > 255 "Link cannot be more than 255 characters", description > 255 "Description cannot be more than 255 characters".
2. Then (`TemplateEdit.java:149-175`): name changed and another template has it: "The template {name} already exists."; link non-empty, changed, and in use: "The template {link} already exists."
Refused: nothing saved, typed values stay on the form.

Save: text stored as typed; custom template additionally name, description, link (may be empty, then no URL: "No link! Will be unable to access this new page via the web"), navbar, hidden; lastModified=now. "Template updated successfully." Stays on the page; "Done" returns to the list. No characters are restricted in links. Link preview `<weblog URL>page/<link>`; launch link is JSP only and out of scope.
Unknown id: "Unable to locate specified template", back to the list.
Changing a custom template's link to `Weblog` or name to `_day` makes it required from then on.

## 7. Shared themes (SCOPE 5.2: records SharedTheme, SharedThemeTemplate)

- `basic`, name **Basic**, description "Super-simple blog theme useful for understanding Roller templates."
- `gaurav`, name **Gaurav**, description "Responsive Bootstrap-based theme using modern HTML5 and CSS3 design by Gaurav Saini."

Text = the whole file in `webapp/themes/<theme>/`, UTF-8, verbatim. All navbar=false and hidden=true unless stated; stylesheets hidden=false.

| Theme | Action | Name | Description | Link | navbar | hidden | File |
|---|---|---|---|---|---|---|---|
| basic | STYLESHEET | basic-custom.css | Stylesheet for Basic theme | basic-custom.css | no | no | basic/basic-custom.css |
| basic | WEBLOG | Weblog | weblog | - | no | yes | basic/weblog.vm |
| basic | PERMALINK | permalink | permalink | - | no | yes | basic/permalink.vm |
| basic | SEARCH | searchresults | searchresults | - | no | yes | basic/searchresults.vm |
| basic | CUSTOM | _day | _day | - | no | yes | basic/_day.vm |
| basic | CUSTOM | sidebar | sidebar | - | no | yes | basic/sidebar.vm |
| gaurav | STYLESHEET | custom.css | Custom style sheet | custom.css | no | no | gaurav/custom_css.vm (16 bytes, `/* custom CSS */`) |
| gaurav | WEBLOG | Weblog | Main page of weblog | - | no | yes | gaurav/weblog.vm |
| gaurav | PERMALINK | Entry | Page for one weblog entry | - | no | yes | gaurav/entry.vm |
| gaurav | TAGSINDEX | TagsIndex | Tag index page | - | no | yes | gaurav/tags_index.vm |
| gaurav | SEARCH | Search | Search results page | - | no | yes | gaurav/search.vm |
| gaurav | CUSTOM | _day | One day's worth of entries | - | no | yes | gaurav/day.vm |
| gaurav | CUSTOM | Archives | Calendar browser and links to latest entries | archives | yes | no | gaurav/archives.vm |
| gaurav | CUSTOM | standard_head | Contents of HTML head | - | no | yes | gaurav/std_head.vm |
| gaurav | CUSTOM | standard_header | Displayed in header of each page | - | no | yes | gaurav/std_header.vm |
| gaurav | CUSTOM | standard_footer | For footer of each page | - | no | yes | gaurav/std_footer.vm |

Demo `slowbread` = the six Basic rows as records (custom).

## Files read
- `MIGRATION-SCOPE.md`, `README.md`: records-only templates; flag off refuses screens; slowbread data.
- `J/ui/struts2/editor/ThemeEdit.java`, `ThemeEdit.jsp`: switch effects and import choice.
- `J/business/themes/ThemeManagerImpl.java`: record matching and stale deletion.
- `.../themes/SharedThemeFromDir.java`, `ThemeMetadataParser.java`: stylesheet is a STYLESHEET template, hidden/navbar false.
- `.../themes/WeblogSharedTheme.java`, `WeblogCustomTheme.java`: stylesheet override resolution.
- `StylesheetEdit.java`, `.jsp`: copy/save/revert/delete.
- `Templates.java`, `Templates.jsp`, `TemplatesSidebar.jsp`: add rules and locks.
- `TemplateEdit.java`, `TemplateEditBean.java`, `.jsp`, `-validation.xml`: only custom templates save properties.
- `J/pojos/WeblogTemplate.java`, `ThemeTemplate.java`, `.orm.xml`, `createdb.vm`: required rule; no unique keys.
- `JPAWeblogManagerImpl.java`: lookups.
- `webapp/themes/basic/theme.xml`, `gaurav/theme.xml`: table.
- `editor-menu.xml`, `UIAction.java`, `ApplicationResources.properties`: permissions, messages.

## Open points
1. Duplicate names/links reachable in the source (WEBLOG add, custom add link, import): recommend refusing on add, overwriting the same-named record on import.
2. Should a weblog's template list be reachable for shared weblogs? Source yes; keep it.
