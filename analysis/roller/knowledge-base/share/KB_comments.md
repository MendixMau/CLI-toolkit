# KB: comments (posting, spam, moderation, comment mail)

Path short forms: `CS` = `ui/rendering/servlets/CommentServlet.java`, `MU` = `util/MailUtil.java`, `BW` = `util/Bannedwordslist.java`, `BWC` = `util/BannedwordslistChecker.java`, `EM` = `business/jpa/JPAWeblogEntryManagerImpl.java`, `C` = `ui/struts2/editor/Comments.java`, `GCM` = `ui/struts2/admin/GlobalCommentManagement.java`, all under `java/`.

## 1. Record WeblogEntryComment

| Field | Type, limit | Set when posting |
|---|---|---|
| entry | required, immutable | the entry of the page |
| name, email, url | 255 each, nullable (`createdb.vm:220-235`) | see 3 |
| content | unlimited text | as typed, no trim, no HTML removal |
| postTime | required | server time now; never changed later |
| status | APPROVED, DISAPPROVED, SPAM, PENDING (`WeblogEntryComment.java:36`) | see 3 |
| notify | boolean, default false | true if the tick was sent |
| remoteHost | 128 | host address (SCOPE 5.1: may be empty) |
| referrer, userAgent | 255 | never filled by CommentServlet |
| plugins, contentType | dropped | SCOPE: always plain text |

Every save or delete of a comment also sets the weblog's `lastModified` to now (`EM:159-175`). Nothing on the entry changes: no update time, tag, ping or hit effect. Deleting an entry (or weblog) deletes its comments (`EM:261-268`).

## 2. When commenting is open

`WeblogEntry.getCommentsStillAllowed` (`WeblogEntry.java:632-664`), in order; the first failure closes:
1. site setting `users.comments.enabled` is false;
2. weblog `allowComments` is false;
3. entry `allowComments` is false (editor choice "not allowed" = days -1);
4. `commentDays` null or 0: open, no limit. Otherwise open only while `now < pubTime + commentDays calendar days` (same clock time, so not end of day; exactly at that moment it is closed). No pubTime: update time is used (irrelevant to readers).

Choices for days: -1 not allowed, 0 no limit, 3, 7, 14, 30, 60, 90 (`UIAction.java:372-386`).
A weblog that is "not active" is no obstacle: only `visible` matters for the lookup (`WeblogRequest.java:189`).
Posting also needs state Published (`CS:279`). The page shows "Comments are closed for this entry." instead of the form when closed. Approved comments stay listed when commenting is closed at any level: the list has no such condition (`weblog.vm:266-308`).

## 3. Posting a comment

Anyone, no account. Form (`weblog.vm:361-420`): Name, E-Mail, URL (each JSP: maxlength 255), "Notify me by email of new comments" (JSP: only shown when `users.comments.emailnotify` is on; the server does not check), Your Comment, arithmetic question. SCOPE: no preview, no "remember information", no throttle.

**Normalising** (`WeblogCommentRequest.java:117-135`, `Utilities.java:153-192`)
- name, email, url: `removeHTML`. Without a `<` the text is unchanged (NOT trimmed). With a `<`, each `<...>` becomes one space (no space if the text starts with the tag), an unclosed `<` and what follows stays, then the whole is trimmed.
- url (`CS:235-248`): if not empty: trim, **lower-case the whole address** (ODD: path too), and put `http://` in front unless it starts with `http://` or `https://`. Empty stays empty.
- content: as typed.

**Checks, in order; the first failure stops, nothing is stored, no mail, the form keeps its values, the question stays the same:**

| # | Condition | Message |
|---|---|---|
| 0 | weblog or entry not found | "not found" page (`CS:198-223`) |
| 1 | commenting closed, or entry not Published (`CS:279`) | Comments are closed for this entry. |
| 2 | content empty (SCOPE 5.1; in the source only JSP: `validateComments`) | Please enter a comment. |
| 3 | email empty or invalid (`CS:283-288`). ODD: e-mail is **required**. Valid (`Utilities.java:1035-1063`) = `InternetAddress` strict parse succeeds AND splitting at `@` gives exactly 2 non-empty parts. No dot in the domain is needed (`a@b` passes); inner spaces, two addresses or a second `@` fail | The e-mail address is invalid. |
| 4 | url not empty and not valid for commons-validator 1.8 `UrlValidator(http, https)` with default options (`CS:291-295`): needs a syntactically valid host with a known top-level domain or an IP address; `localhost`, one-word hosts, spaces and `//` in the path fail. An url of only spaces becomes `http://` and fails | The URL is invalid. |
| 5 | arithmetic answer wrong, missing or not a whole number | The response is not correct. Please try again. |

A missing name is accepted.

**Arithmetic question** (`MathCommentAuthenticator.java:40-111`): "Please answer this simple math question", `a + b =`, a random 0..9, b random 0..99, kept in the server session; field prefilled with 0. The answer is `Integer.parseInt` (no spaces). A right answer removes the question, so the next comment gets a new one; a wrong answer, or a failure at 1 to 4, keeps it. The question is used up before the spam test, so a comment marked as spam also needs a new one.

**Spam test** (`CommentValidationManager.java:64-77`; classes from `roller.properties:176-183`). All three validators always run, each scores 100 or 0, the total is the integer average: only 100 (all pass) is "valid". Error messages collect in this order:
1. Banned words (section 4): "Comment contains banned/ignored words".
2. Excess links: count matches of `<a\s*href\s*=` in content, case-sensitive; ODD: threshold 3 but fails only at the **fifth** link (`count++ > 3`, `ExcessLinksCommentValidator.java:49-57`): "Comment has more than 3 links". Bare URLs do not count.
3. Excess size: content length > 1000 characters (1000 passes): "Comment has more than 1000 characters". ODD: too long is not refused, it is spam. A browser sends a line break as two characters (CR LF), so each counts 2.

Trackback and Akismet validators are not configured: dead for this app.

**Result** (`CS:316-405`); "moderation" = weblog `moderateComments` OR site `users.moderation.required` (`Weblog.java:486-489`):

| Spam test | Moderation | Status | Reader sees | Stored |
|---|---|---|---|---|
| pass | off | APPROVED | Your comment has been accepted. | yes |
| pass | on | PENDING | Your comment has been submitted to the moderator for approval. | yes |
| fail | either | SPAM | (error) Your comment was marked as spam and will not be displayed. + bullet list of the messages above | only if `comments.ignoreSpam.enabled` is false (default false) |

After storing, mail is made (section 7) and the form is emptied, for stored spam too. With ignoreSpam on: same error text, nothing stored, no mail, `lastModified` untouched, the form keeps the text. A value over 255 characters is a database error in the source (nothing stored, technical text shown): refuse it with a clear message.

## 4. Banned words matching

Texts: url (after normalising, so lower case), email, name, content. Each non-empty text is tested on its own; one hit in any text makes the comment spam (`BWC:86-102`).
Rules: union of the site list `spam.bannedwordslist`, the weblog's `bannedwordslist` and the bundled file. All apply to every comment; `site.bannedwordslist.enable.comments=true` is fixed.

**Parsing the site and weblog lists** (`BW:426-443`): split at LF; trim each line (this drops a CR); a line starting with `#` is skipped; a line starting with `(` is a **regex rule**; every other line is a **word rule**. A `#` later in the line is NOT a comment here.

ODD: a line that is blank after trimming is not skipped but becomes an empty word rule, which matches any text with a letter or digit. As the e-mail is always filled, **every comment on that weblog (site list: on the whole site) then becomes spam**. Only truly empty tokens between two LFs are skipped, but browsers send CR LF, so in the source a blank line between two words, or two line ends after the last word, triggers this. The site list is trimmed as a whole on saving (`GlobalConfig.java:213`), so there only inner blank lines do. (Confirmed by running the same regex and tokenizer calls.)

**Word rule** (`BW:384-423`): the pattern `\b(` + rule + `)\b`, case-insensitive (ASCII), searched anywhere (`find`). So:
- whole words only: `bargainboat` hits "Visit BargainBoat!" and `bargainboat.example.org`, not "bargainboats";
- the rule is itself a regex: `.` is any character (`spam.com` hits "spamXcom"), `c++` hits "c", `$100` never hits;
- a rule starting or ending with a non-word character needs a word character next to it;
- if the pattern does not compile (`*foo`, `foo)`, `a(b`) the test is a plain, **case-sensitive** "contains".

**Regex rule** (`BW:354-371`): `Pattern.compile(line)` as is, **case-sensitive**, `find` anywhere, no word boundaries.

An invalid regex line (starts with `(`): the weblog settings refuse to save it, "Error processing banned-words list: ..." (`WeblogConfig.java:190-199`), otherwise they report "Accepted {n} string and {m} regex banned-words list rules". ODD: the site settings do not test it; each later comment post on the whole site then ends in a server error with nothing stored.

**Bundled file** `res/bannedwordslist.txt` (`BW:226-280`): lines starting with `#` skipped; text from the first later `#` cut off, with the character before it, then trimmed; a rule containing `(` **anywhere** is a regex. It yields 0 word rules and these 8 regex rules (case-sensitive, `find`):

```
([\w\-_.]+\.)?(l(so|os)tr)\.[a-z]{2,}
(buy)[\w\-_.]*online[\w\-_.]*\.[a-z]{2,}
(diet|penis)[\w\-_.]*(pills|enlargement)[\w\-_.]*\.[a-z]{2,}
(online)[\w\-_.]*casino[\w\-_.]*\.[a-z]{2,}
(levitra|lolita|phentermine|viagra|vig-?rx|zyban|valtex|xenical|adipex|meridia\b)[\w\-_.]*\.[a-z]{2,}
(prozac|zoloft|xanax|valium|hydrocodone|vicodin|paxil|vioxx)[\w\-_.]*\.[a-z]{2,}
(ultram\b|\btenuate|tramadol|pheromones|phendimetrazine|ionamin|ortho.?tricyclen|retin.?a\b)[\w\-_.]*\.[a-z]{2,}
(valtrex|zyrtec|\bhgh\b|ambien\b|flonase|allegra|didrex|renova\b|bontril|nexium)[\w\-_.]*\.[a-z]{2,}
```

They hit domains only: "viagra.com" is spam; "viagra", "Viagra.com" (capital) in the content are not. In the url field capitals do not help, because it is lower-cased first. (An `uploads.dir/bannedwordslist.txt` would replace the file; not in scope.)

## 5. Comments screen of a weblog (`comments`)

**Rights:** weblog permission `post` (Author, Admin) (`C:91-93`); a site administrator passes for every weblog (`GlobalPermission.java:101-105`). Limited: refused, no menu item (`editor-menu.xml:45-47`). Main menu button "Comments" with the number of **approved** comments of the weblog, hidden from Limited (`MainMenu.jsp:107-117`). From the entry sidebar, "Comments [n]" opens the screen for that entry; n counts **all** states (`EntryBean.java:352`), "None" when 0.

**Filters** (`CommentsSidebar.jsp`, `CommentsBean.java:80-114`), combined with AND:

| Filter | Default | Rule |
|---|---|---|
| Search string | empty | content only, case-insensitive "contains" (`EM:646-649`); not name or email. ODD: `%` and `_` work as SQL wildcards |
| Start date | empty | postTime >= 00:00 of the day (UTC) |
| End date | empty | postTime <= 23:59:59.999, the end day **included** |
| Pending status | All | All, Pending only, Approved only, Disapproved only, Spam only |
| Entry | none | only through the link from the entry; replaces the weblog condition (`EM:638-644`) |

An unreadable date is ignored silently. SCOPE 7: the source does not check that the entry belongs to the weblog, so `bean.entryId` of another weblog shows its comments; the app must refuse that.

**List:** newest postTime first, 30 per page, "Newer" / "Older" links when there are more (31 are fetched, `C:63,109-119`). Heading "Manage comments in weblog {handle}" or "Manage comments for entry titled {title}"; "Displaying {n} comments" (on this page) with the post times of the first and last; "No comments found" when empty, without a form.
**Columns:** Approved, Spam, Delete (ticks), Comment: "Regarding" entry title linked to the public entry; "Posted by" name (e-mail as mailto link) and IP address; "Posted url" if given (shown up to 60 characters); "Posted at"; the text, escaped, cut near 1000 characters with "View Entire Comment"; Edit. Pending and Spam have their own background colour with a legend.

**State changes in the source** (`C:268-408`): one save for the page. Delete ticks first; then per remaining comment: Approved ticked gives APPROVED (wins over Spam), else Spam ticked gives SPAM, else DISAPPROVED. Comments of another weblog are skipped. Message "Successfully updated comments"; back to page 1 with the filters kept. An error, for example a comment already deleted by someone else: "Error updating comments", nothing saved.

SCOPE 5.10: one action per comment, others untouched. Offer by state (any change is possible in the source):

| State | Approve | Mark as spam | Disapprove | Delete |
|---|---|---|---|---|
| PENDING | yes, **with mail** | yes | yes | yes |
| APPROVED | no | yes | yes | yes |
| SPAM | yes, no mail | no | yes | yes |
| DISAPPROVED | yes, no mail | yes | no | yes |

- No action leads back to PENDING.
- Mail is made only when the state was PENDING at the moment of approval (`C:327-330`). ODD: pending, then disapproved or spam, then approved: nobody is told. Disapprove, spam and delete never send mail.
- Moderation rights do not depend on commenting being open or on the moderation setting.
- Delete removes the record for good; no question in the source.
- The "delete them all" link (shown above 30 matches after Filter) does not work in the source: dropped by SCOPE.

**Editing the text** (`CommentDataServlet.java:92-134`): right `post` on the weblog of the comment itself, site administrators included; else 403, unknown id 404. Any state. Only content changes; state, postTime, name etc. stay; `lastModified` of the weblog is set. No validation at all: empty text, more than 1000 characters and banned words are accepted, and no spam test or mail follows. No sanitising on storing; HTML is escaped on showing. ODD: the source rewrites line ends to LF and appends one at the end (`Utilities.java:388-397`), and shows the answer wrapped at 72 characters; both are artefacts that need no copy.

## 6. Site-wide screen (`globalCommentManagement`)

Site administrators only (`GCM:88-91`; `security.xml:37`), admin menu "Comments". All comments of all weblogs, inactive ones included. Same filters (no entry), order, page size and messages as section 5. No Approved column, no Edit.

Actions (`GCM:247-326`): delete; mark as spam (any state but SPAM becomes SPAM); take the spam mark away: SPAM becomes **DISAPPROVED**, never the former state, "as blogger still needs to approve it". No mail ever (and the later approval by the blogger sends none either, as the state is no longer PENDING). ODD: after saving, the filters are reset to default, unlike section 5; keeping them is fine.

## 7. Mail

All are plain text (`users.comments.htmlenabled` is false and dropped). Mail failures never undo the comment (`MU:487`). SCOPE 5.3: each message below is one "would be sent" row, mail counts as configured.

**From, all kinds:** weblog e-mail address; if empty, the e-mail of the entry's author (`MU:437-440, 526-529`). Cc is always empty.

**Which mails** (`sendEmailNotification`, `MU:254-496`)

| Moment | Author mail (To = e-mail of the entry's author) | Subscriber mail (To empty, Bcc = subscribers) | Approval mail (To = commenter) |
|---|---|---|---|
| Posted, PENDING | **always**, whatever the settings | no | no |
| Posted, APPROVED | if site `users.comments.emailnotify` AND weblog `emailComments` | if site `emailnotify` and the set is not empty | no |
| Posted, stored SPAM | if site `emailnotify` AND weblog `emailComments` | no | no |
| Spam not stored | no | no | no |
| PENDING approved | if site `emailnotify` AND weblog `emailComments` (the author's second mail) | if site `emailnotify` and the set is not empty | **always**, also with `emailnotify` off |

Order at approval: author, subscribers, approval mail (`MU:504-511`). The author gets the mail also when he wrote the comment or did the approving himself. It goes to the author of the entry, not to the owner of the weblog.

**Subscribers** (`MU:280-304`): walk the APPROVED comments of the entry, oldest first (the new one included). Skip an empty e-mail. If `notify` is true and the e-mail differs from that of the new comment: add it, provided it matches `^.*@.*[.].{2,}$`; otherwise remove that address. So the latest comment of an address decides; the new commenter never gets it; addresses are compared **case-sensitively**; no doubles; sorted alphabetically (`TreeSet`). Pending, spam and disapproved comments give no subscription. One message for all.

**Subject** (`MU:421-432`), the same for author and subscribers:
- PENDING: `Pending Blog Comment: {entry title}`
- else, if there are **more than one** subscriber, or the commenter's e-mail equals the author's exactly: `RE: Comment: {entry title}`
- else: `Comment: {entry title}` (ODD: with exactly one subscriber too)

**Body to subscribers** (`{url}` = absolute address of the entry + `#comments`):

```
{name} wrote: 

{content}

----
Respond to this comment at: 
{url}
```

Without a name the first line is `An anonymous user wrote: `. Lines ending in ": " have that trailing space.

**Body to the author:** for spam it starts with the reasons, in the order of section 3; otherwise it starts at "{name} wrote":

```
This comment failed validation for these reasons:

Comment contains banned/ignored words

{further reasons, each followed by an empty line}


{the subscriber body}

----
Commenter's email address: {email}

Link to comment management page: 
{management url}
```

Exactly: heading + LF LF, each reason + LF LF, after the last one another LF LF. The block "Messages from the Roller system:" appears only for previews: dead here. Management url in the source: `{site}/roller-ui/authoring/comments.rol?weblog={handle}&bean.entryId={entry id}`, that is, the comments screen filtered on this entry, for all states, after signing in (`MU:405-411`). There are no approve or delete links in any mail. SCOPE: both links must lead to this app.

**Approval mail** (`MU:518-552`): To = the commenter's address, whether or not he asked to be notified. Subject `Comment Approved`. Body:

```
Comment Approved

{url}
```

**Disabled author:** in the source `getCreator()` returns nothing for a disabled user (`JPAUserManagerImpl.java:132-134`), which mostly causes an error after the comment was stored. SCOPE 7: commenting works; no author mail; subscriber and approval mail as usual. From stays the weblog address, else the author's.

## 8. Approved comments for the reader

- List on R3: status APPROVED of this entry, oldest first (`EM:674`), no paging, no limit. Name in bold, a link (nofollow) to the url if both are given; no name: host address, else "Unknown"; then the post time (`MMMM dd, yyyy 'at' hh:mm aa z`). SCOPE: UTC, text plain with line breaks.
- Count on R2: number of APPROVED comments (`WeblogEntry.java:737`). In `_day.vm:27-31` the count is only shown if commenting is still allowed or the count is above 0.
- Changing a state or deleting works at once on list, count and main menu badge.

## 9. Settings that steer this area

`users.comments.enabled` (true), `comments.ignoreSpam.enabled` (false), `users.comments.emailnotify` (source default false, demo true), `users.moderation.required` (false), `spam.bannedwordslist` (empty; demo `bargainboat`). Weblog: `allowComments` (true), `emailComments` (false), `moderateComments` (false), `bannedwordslist`.
ODD (settings form): the weblog's "e-mail notification" tick is hidden while site `emailnotify` is off, and the moderation tick while the site requires moderation (`WeblogConfig.jsp:81-88`). A hidden tick is not posted, so saving the form in that state sets the weblog value to false.

Demo check: a valid comment on H1 by a new reader makes 2 rows: author mail to timo, subscriber mail with Bcc `ida@example.net`, both with subject `Comment: Morning fog over the breakwater`. Approving Wout on B1 makes 1 row (approval mail): `slowbread` has `emailComments` off and nobody subscribed.

## Files read

- `MIGRATION-SCOPE.md`, `README.md`: 5.1, 5.3, 5.10 and 7 override the source; demo comments and settings.
- `roller/.../ui/rendering/servlets/CommentServlet.java`: order of checks, status, ignoreSpam.
- `roller/.../ui/rendering/servlets/PageServlet.java` (parts): re-shows the entry after posting; not-found rules.
- `roller/.../ui/rendering/WeblogRequestMapper.java` (part): a POST to an entry with `content` is a comment.
- `roller/.../ui/rendering/util/WeblogCommentRequest.java`, `WeblogEntryCommentForm.java`: HTML removal; the form keeps its values.
- `roller/.../ui/rendering/plugins/comments/*.java` (without LDAP): three active validators, session-held question.
- `roller/.../ui/rendering/pagers/CommentsPager.java`: recent comments of feeds and site pages; out of scope.
- `roller/.../util/Bannedwordslist.java`, `BannedwordslistChecker.java`, `res/bannedwordslist.txt`: matching; blank line = matches all.
- `roller/.../util/MailUtil.java`: all mails.
- `roller/.../util/Utilities.java`, `I18nMessages.java`, `RollerMessages.java` (parts): e-mail check, removeHTML.
- `roller/.../ui/struts2/editor/Comments.java`, `CommentsBean.java`: moderation, mail only from PENDING.
- `roller/.../ui/struts2/admin/GlobalCommentManagement.java`, its bean: unspam gives DISAPPROVED.
- `roller/.../ui/struts2/admin/GlobalConfig.java`, `editor/WeblogConfig.java` (parts): only the weblog list is tested for bad regex.
- `roller/.../ui/struts2/ajax/CommentDataServlet.java`: edit right, no validation.
- `roller/.../ui/struts2/pagers/CommentsPager.java`, `util/UIAction.java`, `UISecurityInterceptor.java`: paging; day choices; permission check.
- `roller/.../business/jpa/JPAWeblogEntryManagerImpl.java`, `JPAWeblogManagerImpl.java`, `JPAUserManagerImpl.java` (parts): query, order, `lastModified`, enabled users only.
- `roller/.../business/AbstractURLStrategy.java`, `MultiWeblogURLStrategy.java` (parts): link shapes.
- `roller/.../pojos/WeblogEntryComment.java`, `WeblogEntry.java`, `Weblog.java`, `WeblogPermission.java`, `GlobalPermission.java` (parts), `WeblogEntryComment.orm.xml`, `sql/createdb.vm`: fields, lengths, open rule.
- `roller.properties`, `runtimeConfigDefs.xml`, `ApplicationResources.properties`, menus, `security.xml`: thresholds, defaults, texts.
- JSPs `Comments`, `CommentsSidebar`, `EntrySidebar`, `MainMenu`, `WeblogConfig`; `velocity/weblog.vm`, `themes/basic/_day.vm`, `permalink.vm`: columns, conditions, reader form.

## Open points

1. **Blank line in a banned words list** makes every comment spam in the source (when typed in a browser). Scope 1.2 says an odd rule is still the rule and section 7 does not list it. Recommended: follow the source (a blank line between words, or more than one line end at the end, matches everything) and say so in the "accepted" message; the lead should decide, as it looks like a defect to a user.
2. **Invalid regex in the site list**: the source saves it, and then no comment can be posted. Recommended: accept the save as the source does, and refuse the comment with a message that names the banned words list, storing nothing.
3. **Comment of only spaces**: the source's script refuses only a truly empty text. Recommended: refuse only the empty text.
4. **Length over 1000**: count a line break as 2 characters, as a browser does towards the source. Recommended: yes; it matters only at the edge.
