# KB: pings

Paths relative to `roller/app/src/main/`; `J/` = `java/org/apache/roller/weblogger/`.

## 0. Records

- **PingTarget**: name (varchar 255, not null), pingUrl (255), autoEnabled (bool, default false), conditionCode (0 = OK, set when added, never changed afterwards), lastSuccess (never written anywhere) (`J/pojos/PingTarget.java`, `createdb.vm:244-251`). Only common (site-wide) targets exist; there are no per-weblog targets.
- **AutoPing**: (ping target, weblog). Its existence means "automatic ping on".
- **PingQueueEntry**: entryTime, ping target, weblog, attempts (starts 0).

## 1. Editor screen "Pings" (`J/ui/struts2/editor/Pings.java`, `jsps/editor/Pings.jsp`)

### Access
Weblog permission `admin` + global `login`. (`requireWeblogPermissions()` at :73 is misnamed and overrides nothing; the default is also `admin`.) Menu "Ping setup" under website settings, hidden only if `pings.disablePingUsage` (file value false, so always shown).

### List
All ping targets ordered by name; no paging, no empty-state text. Columns: Name (JSP: truncated at about 20 characters), Ping URL (about 75), Auto state "ON"/"OFF", link "Enable" (when OFF) or "Disable" (when ON), link "Send Ping Now". ON = an AutoPing exists for this weblog and target (:218-236).

### Enable (:118-133)
Creates AutoPing(target, weblog). No message. Unknown or missing target id: silently nothing. ODD: no existence check, so a repeated request makes a second identical row. SCOPE (7): never two.

### Disable (:139-153)
Deletes all AutoPing rows of this weblog and target. No message. ODD: already queued entries are NOT removed and are still sent.

### Send Ping Now (:159-193)
- If `pings.suspendPingProcessing`: error "Ping processing has been suspended temporarily by a site administrator."; nothing sent, no row.
- Else one XML-RPC ping immediately. Independent of auto ping and of the queue (queue untouched).
- Source outcomes: "The ping was successful."; on an error reply "The ping was transmitted but the server responded with the following error message." + the message, or "The ping transmission failed. Check to make sure the ping target URL is correct."; extra lines for unknown host / network problems.
- SCOPE (5.3): always succeeds: make one "would be sent" row at once and show "The ping was successful." The failure messages are not needed. A double click makes one row (SCOPE 7).

### "Would be sent" row for a ping (SCOPE 5.3)
Kind Ping; Created now; Weblog handle; From empty; To = target's pingUrl; Cc/Bcc empty; Subject = weblog NAME; Body = public address of the weblog. (Source payload: `weblogUpdates.ping(name, url)`, `J/business/pings/WeblogUpdatePinger.java:101-136`; the "noname" variant applies only to one named URL and can be ignored.)

## 2. Admin screen "Ping targets" (`J/ui/struts2/admin/PingTargets.java`, `PingTargetEdit.java`, `jsps/admin/PingTargets.jsp`)

### Access
Admin menu "Ping targets". The actions themselves only declare global `login` (default) and no weblog, but `WEB-INF/security.xml:37` restricts `/roller-ui/admin/**` to role admin. App: require global admin on the server.

### List
All targets ordered by name. Columns: Name, Ping URL, "Auto Ping?" ON/OFF with "Enable"/"Disable", Edit, Remove. Link "Add Ping Target".

### Enable / Disable automatic default (`PingTargets.java:102-143`)
Sets autoEnabled true/false and saves. No success message. Target not found: "Error enabling ping target" / "Error disabling ping target".
Effect: ONLY on weblogs created afterwards: weblog creation makes an AutoPing for every target with autoEnabled (`J/business/jpa/JPAWeblogManagerImpl.java:336-347`). Existing weblogs' AutoPings are never added or removed. It does not affect manual pings or the editor list.

### Add / Edit (dialog; `PingTargetEdit.java`)
Fields: Name (required; JSP maxlength 30, column 255), Ping URL (required; JSP maxlength 255). No trimming.
Validation (:112-137), name check and URL check both run, messages collected:
1. Name empty: "Name is required". Else, when adding or when the name differs from the current one: another target has exactly this name (case-sensitive, `JPAPingTargetManagerImpl.java:88-100`): "Target name already exists, please choose another."
2. URL empty: "Ping URL is required". Else not well formed: "The URL is not properly formed." Well formed = parses as a URL, protocol is `http`, host not blank (`JPAPingTargetManagerImpl.java:105-122`). ODD: `https` is refused. Upper-case `HTTP://` is accepted (the parser lower-cases the protocol). No TLD or path rule; `http://localhost` is fine.
3. Host lookup, "The hostname in this URL doesn't seem to exist.": SCOPE (5.3) not done.

A name of only blanks passes the server check (not trimmed).

Add stores: name, pingUrl, autoEnabled=false, conditionCode=0. Edit changes name and pingUrl only; AutoPings and queue entries stay linked and use the new URL. Messages: 'Ping target "{name}" created' / 'updated'. Edit of a deleted id: "Ping target id {0} was not found". Refused: nothing changes.

JSP: the client-side URL/name check targets a non-existent button (`#save-button`) and is dead. The AJAX result handler recognises only the duplicate-name error; other refusals are shown as success and the page reloads with nothing saved. SCOPE (1.3): show the real reason.

### Remove (`PingTargets.java:166-183`)
Confirmation "Remove Ping Target Confirmation": "Removing this target will also remove all user's automatic ping configurations that use this target. Are you sure?" Yes: delete all queue entries of the target, all AutoPings of the target, then the target (`JPAPingTargetManagerImpl.java:51-72`). Message 'Ping target "{name}" deleted'. Unknown id: "Ping target id {0} was not found". "Would be sent" rows stay. (`deleteConfirm` is not used by the page.)

## 3. Queuing automatic pings on publish

### When
`queueApplicableAutoPings(entry)` runs:
- in `saveWeblogEntry` whenever the saved entry is PUBLISHED (`JPAWeblogEntryManagerImpl.java:248-251`);
- again in `EntryEdit` after saving a published entry (`J/ui/struts2/editor/EntryEdit.java:281-285`); the duplicate rule makes this a no-op.

So:
- Every save of a published entry queues (first publish and every later edit).
- Draft, pending, scheduled: nothing. A publication time more than 1 minute ahead turns PUBLISHED into SCHEDULED before this point.
- Scheduled entry: queued when the scheduled-publish task saves it as published (`ScheduledEntriesTask.java:150-158`).
- Deleting or unpublishing an entry, comments, settings: nothing. Already queued entries stay.
- The weblog's active flag is not checked.

### Rule (`JPAAutoPingManagerImpl.java:96-124`, `JPAPingQueueManagerImpl.java:79-115`)
1. If `pings.suspendPingProcessing` is true: queue nothing (not caught up later).
2. For each AutoPing of the entry's weblog: if a queue entry already exists for the same target AND weblog, do nothing (existing entryTime and attempts unchanged); else add {entryTime now, target, weblog, attempts 0}.

The target's autoEnabled flag plays no part here.
ODD: the duplicate query does not see unflushed rows, so one scheduled-task run publishing two entries of a weblog could add two rows. Recommended: at most one row per (target, weblog).

## 4. Processing the queue (`J/business/pings/PingQueueProcessor.java:79-185`)

Source: every 5 minutes (`pings.queueProcessingIntervalMins`=5).
1. Suspended: skip; entries stay.
2. (Skipped if the site URL is unknown; not relevant.)
3. All entries, oldest entryTime first. Send each. Sent without an exception (an error reply counts as sent): delete the entry.
4. On exception: attempts+1; keep the entry if attempts < 3 (`pings.maxPingAttempts`) and the error is not unknown host / malformed URL; else delete it.

SCOPE (5.3, 5.4): no automatic run. Task "Process ping queue" on the Scheduled tasks page (global admin): if suspended, handle nothing and keep all; else one "would be sent" row per waiting entry (fields as in section 1), delete the entry, report the number handled. Every ping succeeds, so retries and attempts never matter. The page shows the number of waiting entries. A queued entry is processed even if its AutoPing has since been disabled.

## 5. The suspend setting

`pings.suspendPingProcessing` (boolean, default false; `runtimeConfigDefs.xml:81-84`; on globalConfig). When true: nothing new is queued, the queue is not processed, "Send Ping Now" is refused. Enabling/disabling auto pings and target administration keep working.

## 6. Other effects

- Removing a weblog deletes its queue entries and AutoPings (`JPAWeblogManagerImpl.java:158-171`).
- At start-up the source creates four default targets only if none exist (`PingConfig.initializeCommonTargets`). SCOPE/README: not loaded. Demo: Pingboard `http://pingboard.example/rpc` auto on; Blog Radar `http://blogradar.example/ping` off; `harbourlight` has auto ping for Pingboard; queue empty.

## Files read
- `MIGRATION-SCOPE.md`, `README.md`: rows instead of pings; no host lookup; demo targets.
- `J/ui/struts2/editor/Pings.java`, `Pings.jsp`: enable without duplicate check.
- `J/ui/struts2/admin/PingTargets.java`, `PingTargetEdit.java`, `PingTargetBean.java`, `PingTargets.jsp`: validation and dead JSP check.
- `JPAPingTargetManagerImpl.java`: http only; exact name.
- `JPAAutoPingManagerImpl.java`, `JPAPingQueueManagerImpl.java`: queue rule.
- `JPAWeblogEntryManagerImpl.java`, `EntryEdit.java`, `ScheduledEntriesTask.java`: triggers.
- `PingQueueProcessor.java`, `PingQueueTask.java`, `WeblogUpdatePinger.java`, `PingConfig.java`: processing and retries.
- `JPAWeblogManagerImpl.java`: defaults for new weblogs; removal.
- `PingTarget/AutoPing/PingQueueEntry` pojos and orm, `createdb.vm`: fields.
- `editor-menu.xml`, `security.xml`, `ApplicationResources.properties`: access, messages.

## Open points
1. Keep refusing `https` ping URLs? Scope 5.3 says form checked as in the source: yes, refuse.
2. Name length: page 30, column 255; recommend 30 on the form (the only way to enter it).
