# KB: planet (groups and subscriptions)

Paths relative to `roller/app/src/main/`; `P/` = `java/org/apache/roller/weblogger/planet/ui/`.

## 0. Records

- **Planet**: one, handle `default` (`P/PlanetUIAction.java:36-49`).
- **PlanetGroup**: handle (varchar 32, not null, unique within the planet), title (255, not null), planet. Other columns (description, max entries 45, category restriction) are never edited here (`createdb.vm:355-366`, `planet/pojos/PlanetGroup.java`).
- **Subscription**: title (255, not null), feedURL (255, not null, unique across the planet), site URL, author, lastUpdated, link counts (`createdb.vm:369-379`).
- Group and Subscription are many-to-many (`Subscription.orm.xml`, join table `rag_group_subscription`).
- Group `all` is the "Default Planet Group". Demo: `all` (title "Default Group") with `https://feeds.example.org/all.xml`; `coast` (title "Coastal blogs") with `.../gulls.xml`, `.../tides.xml`.

## 1. Access

Admin menu "Planet": "Default group subscriptions" (planetGroupSubs) and "Custom groups" (planetGroups); shown when `planet.aggregator.enabled` (true); planetConfig is out of scope. `planetGroupSubs` requires global `admin` (`P/PlanetGroupSubs.java:60`). `planetGroups` declares only `login`, but `/roller-ui/admin/**` is restricted to admin (`security.xml:37`). App: global admin on the server for all of it. No weblog involved.

## 2. planetGroups: list (`P/PlanetGroups.java`, `jsps/admin/PlanetGroups.jsp`)

- All groups of the planet except handle `all` (:98-108), ordered by title. No paging.
- Columns: Title, Handle, Edit (opens planetGroupSubs for the group), Delete.
- Empty: "No Custom Planet Groups defined."
- Sidebar: "Create new Custom Planet Group" (planetGroupSubs with createNew).
- ODD: the set is sorted and de-duplicated by title only (`PlanetGroup.java:66-68`), so two groups with the same title can show as one. Recommended: show both.

### Delete group (:69-84)
Confirm "Are you sure you want to remove this group?". Removes the group from the planet and deletes it (`JPAPlanetManagerImpl.java:91-97`). Subscriptions are NOT deleted: they only lose this membership (also ones left in no group) and keep other memberships. ODD: success message is "Subscription successfully deleted". Error: "Error deleting planet group".
The default group is protected only by not being listed. ODD: with no group parameter the server resolves the request to group `all` (`PlanetGroupSubs.java:80-103`), so a crafted delete could remove it. App: the server refuses to delete or rename `all`.

## 3. planetGroupSubs (`P/PlanetGroupSubs.java`, `jsps/admin/PlanetGroupSubs.jsp`, `PlanetGroupSubsSidebar.jsp`)

Which group: by id (from the list), by handle (from forms), none: `all`; createNew: a new empty group.

Page variants:
| Case | Title | Properties form | Subscriptions + add form |
|---|---|---|---|
| `all` | "Default Planet Group Subscriptions" | no | yes |
| existing custom | "Custom Planet Group {handle}" | yes | yes |
| new | "New Custom Planet Group" | yes, with Cancel back to the list | no (name and handle first) |

`all` page text: by default the planet includes all weblogs; here feeds from other sites are added.

### Save group (saveGroup, :116-166)
Fields: Title (maxlength 255), Handle (maxlength 255 on form; column 32). No trimming, no character rule (spaces allowed).
Validation, all collected:
1. title empty: "Title is required"
2. handle empty: "Handle is required"
3. handle exactly `all`: "Can't use handle 'all'" (case-sensitive: `All` is accepted)

Blank-only values pass. Then look up a group with the SUBMITTED handle:
- none: add the group (or, when editing an existing group under a new handle, the same group is saved with the new title and handle);
- found: set that group's title to the submitted title (handle unchanged).

Message "Saved group". Database failures (handle > 32, duplicate handle) give "Error saving planet group - duplicate?" and change nothing.

Cases:
- Edit title, same handle: title updated.
- ODD: "create" with the handle of an existing group silently overwrites that group's title and says "Saved group"; no second group. The source then still shows the new-group form.
- Edit changing the handle to another group's handle: fails with the duplicate message, nothing changes. (SCOPE 7 allows any behaviour for saving with a changed handle.)
- Edit changing to a free handle: renamed; subscriptions stay with the group.

After a successful create the page shows the new group with its subscriptions section.

### Subscriptions table
Columns: Title, Feed URL (first 100 characters), Delete. Ordered by title then URL (`Subscription.compareTo`). Feed URLs starting `weblogger:` (local weblogs) are hidden (:285-301). No paging. Empty: "No additional feeds have been added to the Default Planet Group" / "No feed subscriptions exist for this Custom Planet Group".

### Add subscription (saveSubscription, :173-219, 262-267)
Field "Feed URL" (subUrl, maxlength 255, no trimming), button Save.
1. empty: "Feed URL is required".
2. SCOPE (5.11): text must start with `http://` or `https://`, else refused ("Invalid URL"). Nothing is fetched.
3. Look up a Subscription with exactly this feedURL. If it exists, reuse it (its title and data unchanged). Else create one: feedURL = text, title = text (SCOPE; source fetches the feed and takes its data).
4. Add it to the group. If it is already in the group, nothing changes (set semantics); the message is still shown.

Message "Saved subscription"; field cleared. Refused: nothing stored, text stays.
The same Subscription record is shared by every group that has its URL.
JSP: the source page disables Save until something is typed and shows "Invalid URL" client-side; the server itself only checks non-empty. SCOPE's prefix rule replaces both.

### Remove subscription (deleteSubscription, :225-256)
Confirm "Are you sure you want to delete this subscription?". Removes only the link between this group and the subscription. The Subscription record remains, even with no group left (re-adding the URL reuses it). Other groups keep it. Message "Subscription successfully deleted". Error: "Error deleting object".

## 4. JPAPlanetManagerImpl effects (`java/org/apache/roller/planet/business/jpa/JPAPlanetManagerImpl.java`)

- `saveSubscription` (76): refuses a second record with an existing feed URL ("duplicate feed URLs not allowed").
- `getSubscription(url)` (107): exact match.
- `getGroup(planet, handle)`: exact match within the planet.
- `saveNewPlanetGroup` (355): sets planet, stores, adds to the planet's groups.
- `deleteGroup` (92): as above; no cascade to subscriptions.
- `deleteSubscription`: deletes the record (cascade to entries); not called by these screens.

## Files read
- `MIGRATION-SCOPE.md`, `README.md`: no fetching, prefix rule, demo groups.
- `P/PlanetGroups.java`, `PlanetGroupSubs.java`, `PlanetUIAction.java`: rules above.
- `jsps/admin/PlanetGroups.jsp`, `PlanetGroupSubs.jsp`, both sidebars: what shows when.
- `JPAPlanetManagerImpl.java`: delete and uniqueness effects.
- `planet/pojos/Planet|PlanetGroup|Subscription.java` and `.orm.xml`: ordering, many-to-many, cascades.
- `createdb.vm`: lengths and unique keys.
- `admin-menu.xml`, `security.xml`, `ApplicationResources.properties`: access, messages.

## Open points
1. Create with an existing handle: replicate the overwrite (scope "same stored result"), recommended; keep `all` refused.
2. Handle limit: enforce 32 with a clear message.
3. Is the `http://` prefix case-sensitive? Recommend accepting any case.
4. Orphaned subscriptions stay stored and invisible (as source).
