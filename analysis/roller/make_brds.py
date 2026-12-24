#!/usr/bin/env python3
"""Writes the BRD files (single source of the requirements text). Edit here, re-run, then bin/brd-report.sh."""
import json, os
KB = os.path.dirname(os.path.abspath(__file__)) + '/knowledge-base/'
B = []
ENUMS = {}
def attrs(mod, s):
    out = []
    for a in s.split(','):
        a = a.strip()
        if not a: continue
        n, _, t = a.partition(':'); t = t or 'String'
        d = {'name': n.strip().rstrip('*'), 'type': t.strip(), 'mandatory': n.strip().endswith('*')}
        if t.startswith('Enum '): d['type'] = 'Enumeration'; d['enumeration'] = ('Weblogs' if t[5:].strip() == 'CommentWindow' else mod) + '.' + t[5:].strip()
        out.append(d)
    return out
def E(mod, name, a, assoc=(), src=None, persistent=True):
    return {'name': name, 'module': mod, 'persistent': persistent, 'source': src or name, 'attributes': attrs(mod, a),
            'associations': [{'name': f'{name}_{t.split(".")[-1]}' if ':' not in t else t.split(':')[1], 'target': t.split(':')[0].split('.')[-1], 'type': 'ManyToOne', 'owner': name} for t in assoc]}
def EN(mod, name, vals): return {'name': name, 'module': mod, 'mendixType': 'Enumeration', 'persistent': False, 'values': vals.split(), 'attributes': [{'name': 'Value', 'type': 'String', 'mandatory': True}], 'associations': []}
def UC(title, actors, steps, acs, screens): return dict(title=title, actors=actors.split(', '), mainFlow=[f'{i+1}. {s}' for i, s in enumerate(steps.split(' | '))], acceptanceCriteria=acs, screens=screens.split())
def F(id, slug, title, mods, kb, ucs, ents=(), flows=(), pages=(), rules=(), inv=()):
    acts = sorted({a for u in ucs for a in u['actors']})
    ucs = [dict(id=f'UC{i+1:03d}', **u, preconditions=['See the permission table in KB_accounts.md section 1'], status='code-inferred', mdlRefs=[mods[0]]) for i, u in enumerate(ucs)]
    B.append((f'{id}-{slug}.brd.json', dict(id=id, title=title, modules=mods, actors=acts, provenance='code-extracted', useCases=ucs, domainEntities=list(ents),
        businessRules=[{'id': f'{id}-BR{i+1:02d}', 'rule': r} for i, r in enumerate(rules)],
        microflows=[{'name': n, 'module': mods[0], 'purpose': p} for n, p in flows],
        pages=[{'name': n, 'module': m, 'purpose': p} for m, n, p in pages], businessInvariants=list(inv), integrations=[], openQuestions=[], sourceKB=[f'share/{k}.md' for k in kb])))
P, W, N, R, L = 'Platform', 'Weblogs', 'Entries', 'Reader', 'Planet'
AD, ED, VI, ME, AU, LI, MA = 'Site administrator', 'Signed-in user', 'Reader without account', 'Weblog member', 'Author', 'Limited member', 'Weblog admin'

F('F001', 'accounts', 'Accounts, sign-in, profile and user administration', [P, W], ['KB_accounts'], [
 UC('Register and activate an account', VI, 'Open Register from the public home | Fill in the form | Submit | With activation on: open the activation page and enter the code', [
  'Register is offered and accepted only while users.registration.enabled is on; otherwise opening it says registration is closed and nothing is stored',
  'User name must be letters and digits and unused whatever the letter case or state of the account; password and its confirmation must match; e-mail must be well formed; each refusal names the cause and keeps the form',
  'A new account is enabled, has the editor role and today as registration date, and can sign in',
  'With user.account.email.activation on the account is disabled until the code of the one would-be-sent activation mail (empty From and Weblog, link and bare code in the body) is entered; the code works once'], 'Register Activate Welcome'),
 UC('Sign in and sign out', VI + ', ' + ED, 'Open Sign in | Enter user name and password | Land on the main menu | Sign out', [
  'A correct user name and password opens the main menu; a wrong password, an unknown name and a disabled account are refused with one message',
  'Sign out ends the session and shows the public home'], 'Login'),
 UC('Change my own profile', ED, 'Open Your profile | Change fields | Save', [
  'Screen name, full name, e-mail, locale and time zone are required (255, 255, 255, 20, 20 characters) and stored; the user name is read only',
  'Password changes only when both boxes are filled and equal; one filled box is refused as not matching'], 'Profile'),
 UC('Administer users', AD, 'Open User admin | Find a user by the start of the user name or e-mail | Create or edit | Save', [
  'The list finds at most 50 users by the start of user name or e-mail, disabled ones included, and opens the user for editing',
  'Creating a user needs a free user name of letters and digits, a password and the profile fields; the editor role is always given, the administrator role when ticked',
  'Editing can change names, e-mail, password, enabled and the administrator role; taking the administrator role from yourself is refused while the other changes are stored; saving clears an activation code',
  'Disabling an account ends its running session and keeps its memberships and entries',
  'The user page lists the confirmed weblogs of the user with links to new entry, entries and settings, from where every screen of that weblog is reachable for the administrator',
  'A user without the administrator role cannot open any administration page by its address nor run its actions'], 'UserAdmin UserEdit'),
 ], [E(P, 'Account', 'ScreenName, FullName, Email, LocaleCode, TimeZoneId, RegisteredOn:DateTime, ActivationCode', src='User')], [
  ('ACT_Register_Save', 'Checks and stores a registration'), ('ACT_Account_Activate', 'Enables the account that holds the code'), ('ACT_Profile_Save', 'Stores the own profile'), ('ACT_UserAdmin_Save', 'Creates or changes a user')],
 [(P, 'Register', 'Registration form'), (P, 'Activate', 'Public page for the activation code'), (P, 'Profile', 'Own profile'), (P, 'UserAdmin', 'User list with search'), (P, 'UserEdit', 'Create or edit a user, list of weblogs')],
 ['The first user of a server without enabled users becomes administrator', 'Site role admin implies every weblog permission on every weblog; a pending invitation gives no right'])

F('F002', 'site-administration', 'Server settings, scheduled tasks and would-be-sent rows', [P], ['KB_accounts', 'KB_pings'], [
 UC('Change the server settings', AD, 'Open Configuration | Change settings | Save', [
  'All 20 settings are shown with the defaults of the source or of README.md and a change works at once',
  'A maximum that is not a whole number, or a size that is not a number, is refused by name and then nothing at all is stored; texts are trimmed'], 'SiteSettings'),
 UC('Run the scheduled tasks', AD, 'Open Scheduled tasks | Press a button | Read the number of records', [
  'Publish scheduled entries publishes every scheduled entry whose time has come, says how many, and also runs every minute',
  'Process ping queue makes one would-be-sent ping per waiting ping, empties the queue and says how many; with ping processing suspended it handles nothing and the queue stays',
  'Reset hit counts sets every hit count to 0, says how many records, and also runs at midnight UTC',
  'The page shows how many pings wait'], 'ScheduledTasks'),
 UC('Read what would be sent', AD, 'Open Would be sent | Read the rows', [
  'All rows are listed newest first with kind, created, weblog, from, to, cc, bcc, subject and body; nobody can change or delete a row'], 'WouldBeSent')],
 [E(P, 'SiteSettings', 'SiteName, SiteShortName, SiteDescription, SiteAdminEmail, SuspendPingProcessing:Boolean, RegistrationEnabled:Boolean, EmailActivation:Boolean, AllowUserWeblogCreation:Boolean, PagesMaxEntries:Integer, CommentsEnabled:Boolean, IgnoreSpam:Boolean, CommentsEmailNotify:Boolean, ModerationRequired:Boolean, UploadsEnabled:Boolean, UploadTypesAllowed, UploadTypesForbid, UploadFileMaxSize:Decimal, UploadDirMaxSize:Decimal, CustomThemeAllowed:Boolean, SiteBannedWords', src='RuntimeConfigProperty'),
  E(P, 'WouldBeSent', 'Kind*:Enum MessageKind, CreatedOn:DateTime, WeblogHandle, FromAddress, ToAddress, CcAddress, BccAddress, Subject, Body', src='new, MIGRATION-SCOPE.md 5.3'), EN(P, 'MessageKind', 'Mail Ping')],
 [('ACT_SiteSettings_Save', 'Checks and stores the settings'), ('ACT_Task_PublishScheduled', 'Button for the publish task'), ('ACT_Task_ProcessPings', 'Button for the ping queue'), ('ACT_Task_ResetHits', 'Button for the hit counts')],
 [(P, 'SiteSettings', 'The 20 settings'), (R, 'ScheduledTasks', 'Three task buttons and the queue length'), (P, 'WouldBeSent', 'Read-only list')],
 ['Zero and negative numbers are accepted as in the source'])

F('F003', 'weblogs-members', 'Weblogs, members, invitations and hit counts', [W, P], ['KB_weblogs', 'KB_accounts'], [
 UC('Use the main menu', ED, 'Sign in | See my weblogs and invitations | Open a screen of a weblog', [
  'The main menu lists only weblogs with a confirmed membership, with name, address, role, published entry and approved comment counts and the links the role allows; a user without any sees an invitation to create one',
  'Accepting a pending invitation makes the membership real; declining deletes it; an invitation withdrawn meanwhile says so'], 'MainMenu'),
 UC('Create a weblog', ED, 'Open Create new weblog | Fill in the form | Save', [
  'Creating is offered, opened and accepted by the server only while site.allowUserWeblogCreation is on',
  'Name, handle, e-mail, locale and time zone are required; the handle has only letters and digits and is unused; each refusal names the cause and stores nothing',
  'A new weblog has the creator as Admin, categories Technology, Finance and General with Technology as default, blogroll default with two links, media directory default, 15 entries per page, comments allowed without limit, no moderation, and an automatic ping for every target that is automatic by default'], 'WeblogCreate'),
 UC('Change the weblog settings', MA, 'Open Settings | Change | Save', [
  'Every setting of the source in scope is stored; the title is required; an entry count above site.pages.maxEntries or an invalid regular expression in the word list is refused and nothing is stored',
  'Making a weblog inactive switches its comments off and leaves it out of the public directory and the hot weblogs',
  'Applying the comment defaults changes allow comments and comment days of every existing entry of the weblog once, and nothing else of the entries',
  'E-mail notification is offered only while users.comments.emailnotify is on, moderation only while users.moderation.required is off; a box that is not offered is stored as off'], 'WeblogSettings'),
 UC('Remove a weblog', MA, 'Open Settings | Remove weblog | Confirm', [
  'After confirmation the weblog and everything of it is gone (entries, comments, tags, categories, blogroll, media files, templates, members and invitations, pings, hit count); its would-be-sent rows and the users stay'], 'WeblogRemove'),
 UC('Manage members', MA, 'Open Members | Change roles or remove | Save', [
  'All members are listed, pending and disabled ones included; roles are changed and members removed in one save, with the number of each',
  'Changing or removing your own Admin role and leaving no Admin are refused and then nothing changes'], 'Members'),
 UC('Invite a user', MA, 'Open Invite | Find a user | Choose a role | Send', [
  'An enabled user who is neither member nor invited is stored as pending with the chosen role, and one mail row (From and Cc weblog address, To the user, subject Roller: Invitation to join weblog "name" (handle)) is made; every other user name is refused with the reason'], 'MembersInvite'),
 UC('Resign from a weblog', ME, 'Main menu | Resign | Confirm', [
  'A member resigns after confirmation and loses all rights while entries and comments stay; the only Admin is not offered it and the server refuses it'], 'MemberResign'),
 UC('Reset the hit count', MA, 'Open Maintenance | Reset', [
  'Maintenance shows the hit count of today and resets it to 0 for this weblog only'], 'Maintenance'),
 UC('Keep weblog screens closed for others', ED, 'Open a weblog screen by its address without the needed permission', [
  'A user without the needed role on the weblog gets no data and changes nothing on any weblog screen: Limited only the entry editor, Author also entries, comments, categories and media files, Admin everything; a site administrator passes everywhere'], 'WeblogSettings')],
 [E(W, 'Weblog', 'Handle*, Name*, Tagline, About, Icon, EmailAddress, LocaleCode, TimeZoneId, EditorTheme, IsActive:Boolean, AllowComments:Boolean, DefaultAllowComments:Boolean, DefaultCommentDays:Enum CommentWindow, ModerateComments:Boolean, EmailComments:Boolean, EntriesPerPage:Integer, BannedWords, CreatorName, CreatedOn:DateTime, LastModified:DateTime', [f'{W}.Category:Weblog_DefaultCategory']),
  E(W, 'Membership', 'Role*:Enum MemberRole, IsPending:Boolean', [f'{W}.Weblog', f'{P}.Account'], 'WeblogPermission'), EN(W, 'MemberRole', 'Admin Author Limited'), EN(W, 'CommentWindow', 'NotAllowed Unlimited Days3 Days7 Days14 Days30 Days60 Days90'),
  E(W, 'HitCount', 'DailyHits:Integer', [f'{W}.Weblog'], 'WeblogHitCount')],
 [('SUB_Weblog_Check', 'The one permission check: weblog, needed role, current user'), ('ACT_Weblog_Create', 'Creates a weblog with its standard content'), ('ACT_WeblogSettings_Save', 'Checks and stores the settings'), ('ACT_Weblog_Remove', 'Removes a weblog with everything'), ('ACT_Members_Save', 'Role changes and removals in one step'), ('ACT_Invite_Send', 'Stores an invitation with its mail row'), ('ACT_Member_Resign', 'Ends the own membership'), ('ACT_Invitation_Accept', 'Accepts'), ('ACT_Invitation_Decline', 'Declines'), ('ACT_HitCount_Reset', 'Sets the count to 0')],
 [(W, 'MainMenu', 'Weblogs and invitations'), (W, 'WeblogCreate', 'Create form'), (W, 'WeblogSettings', 'Settings form'), (W, 'WeblogRemove', 'Removal question'), (W, 'Members', 'Members and roles'), (W, 'MembersInvite', 'Invite form'), (W, 'MemberResign', 'Resign question'), (W, 'Maintenance', 'Hit count')],
 ['Tags are removed from name, tagline of a weblog when stored', 'A negative or zero entry count is accepted; the reader then shows no entries'],
 [{'id': 'INV-1', 'rule': 'A weblog always has at least one confirmed Admin', 'kind': 'custom', 'entity': 'Weblogs.Membership', 'writeActions': [{'action': 'Weblogs.ACT_Members_Save', 'effect': 'set'}, {'action': 'Weblogs.ACT_Member_Resign', 'effect': 'set'}]},
  {'id': 'INV-2', 'rule': 'One membership per user and weblog', 'kind': 'unique', 'entity': 'Weblogs.Membership', 'where': '', 'per': 'Weblogs.Membership_Weblog', 'writeActions': [{'action': 'Weblogs.ACT_Invite_Send', 'effect': 'set'}, {'action': 'Weblogs.ACT_Weblog_Create', 'effect': 'set'}]}])

F('F004', 'entries', 'Writing, reviewing, scheduling and finding entries', [N], ['KB_entries'], [
 UC('Write an entry', ', '.join([MA, AU, LI]), 'Open New entry | Fill in title, category, text | Save as draft | Post or submit', [
  'Title (255), category and text are required; a refusal names all missing fields, keeps what was typed and stores nothing',
  'Save as draft stores a draft from any state with the signed-in user as creator (never changed later) and the update time; un-publishing removes it from the reader',
  'Post to weblog by an Author or Admin publishes when the time is empty (then now) or at most 60 seconds ahead, otherwise the entry is Scheduled',
  'The publication time is entered and shown in the time zone of the weblog, whose name stands beside it',
  'The anchor is made at the first save from the first five words of the title, made unique with 1, 2, 3, and never changes; the editor shows the address of a saved entry',
  'Tags are lower case, split at every character that is not a letter or digit, without doubles, and shown by name',
  'The comment window (not allowed, no limit, 3, 7, 14, 30, 60, 90 days) starts with the default of the weblog; not allowed closes the entry for comments',
  'Pinned to main is offered to and stored for a site administrator only'], 'EntryEdit'),
 UC('Submit for review', LI, 'Open New entry | Submit for review', [
  'A Limited member submits and the entry becomes Pending whatever time is entered, with one mail row per submit to the enabled Admins and Authors (From and Cc the creator, subject Roller: new post pending review in weblog "name" (handle)); a Limited member is never offered Post',
  'A Limited member opens, saves and deletes only drafts and pending entries of the weblog, by the server also for an address typed by hand; an entry of another weblog is refused'], 'EntryEdit'),
 UC('Work from the side lists', ', '.join([MA, AU, LI]), 'Open the editor | Pick an entry from pending, drafts, published or scheduled', [
  'The editor shows pending entries and recent drafts, and for Authors and Admins also published and scheduled entries, at most 20 each, newest first, each opening the entry'], 'EntryEdit'),
 UC('Queue pings on publishing', AU, 'Publish an entry | See the waiting ping', [
  'Every save that ends in Published queues one ping per automatic target of the weblog unless one is already waiting; nothing is queued while ping processing is suspended'], 'EntryEdit'),
 UC('Delete an entry', ', '.join([MA, AU, LI]), 'Delete | Confirm', [
  'After confirmation the entry goes with its comments and tags; the tag counts follow'], 'EntryEdit Entries'),
 UC('Find entries', ', '.join([MA, AU]), 'Open Entries | Filter by category, tags, text, dates, status | Sort | Page', [
  'Entries are filtered by category, any of the tags, text in title, summary or text, publication dates in the time zone of the weblog, and status, combined with and; sorted by update time or publication time, newest first, 30 per page',
  'A Limited member cannot open the entries list'], 'Entries')],
 [E(N, 'Entry', 'Title*, Anchor*, Text*, Summary, SearchDescription, State*:Enum EntryState, PublishedAt:DateTime, UpdatedAt:DateTime, CreatedOn:DateTime, AllowComments:Boolean, CommentDays:Enum CommentWindow, PinnedToMain:Boolean, LocaleCode', [f'{W}.Weblog', f'{W}.Category', f'{P}.Account:Entry_Creator'], 'WeblogEntry'),
  EN(N, 'EntryState', 'Draft Pending Scheduled Published'), E(N, 'EntryTag', 'Name*, CreatedOn:DateTime', [f'{N}.Entry'], 'WeblogEntryTag'),
  E(N, 'TagCount', 'Name, Total:Integer', [], 'WeblogEntryTagAggregate', persistent=False)],
 [('ACT_Entry_SaveDraft', 'Stores as draft'), ('ACT_Entry_Post', 'Publishes, schedules or submits'), ('SUB_Entry_Save', 'The one place that stores an entry'), ('SUB_Entry_MayWrite', 'WeblogEntry.hasWritePermissions'), ('ACT_Entry_Delete', 'Deletes an entry'), ('SUB_Entries_PublishDue', 'The scheduled publish task'), ('DS_Entries_List', 'Filtered page of entries')],
 [(N, 'EntryEdit', 'Editor with state, publication time and side lists'), (N, 'Entries', 'Filtered list')],
 ['Weblog last modified changes only when the saved entry is Published'],
 [{'id': 'INV-3', 'rule': 'An anchor is unique within its weblog', 'kind': 'unique', 'entity': 'Entries.Entry', 'where': '', 'per': 'Entries.Entry_Weblog', 'writeActions': [{'action': 'Entries.ACT_Entry_Post', 'effect': 'set'}]}])

F('F005', 'categories', 'Categories of a weblog', [N, W], ['KB_entries'], [
 UC('Maintain categories', ', '.join([MA, AU]), 'Open Categories | Add or edit in the dialog | Save', [
  'Categories are listed by position with name and description; a new one gets the next position',
  'Name is required (255), may not hold & < > quotation marks or accented letters and must be unused in the weblog; description has at most 255 characters; an image address must be a valid URL'], 'Categories CategoryEdit'),
 UC('Remove a category', ', '.join([MA, AU]), 'Remove | Choose the category that takes the entries | Confirm', [
  'A category with entries or the default category needs a target of the same weblog: all entries move there unchanged otherwise, and the target becomes the default if the removed one was',
  'The last category cannot be removed'], 'CategoryRemove')],
 [E(W, 'Category', 'Name*, Description, ImageUrl, Position:Integer', [f'{W}.Weblog'], 'WeblogCategory')],
 [('ACT_Category_Save', 'Adds or changes a category'), ('ACT_Category_Remove', 'Moves the entries and removes')],
 [(N, 'Categories', 'List'), (N, 'CategoryEdit', 'Dialog'), (N, 'CategoryRemove', 'Dialog with target')], ['Weblog last modified changes with every change of a category'])

F('F006', 'comments', 'Comments, spam and moderation', [N, R], ['KB_comments'], [
 UC('Post a comment', VI, 'Open an entry | Fill in the form and the sum | Post', [
  'The form is shown and accepted only while comments are open: site setting, weblog, entry and the comment window counted from the publication time; otherwise the page says comments are closed',
  'An empty text, a missing or malformed e-mail, a malformed web address and a wrong sum are each refused with the reason, in this order, and what was typed stays; a name is not needed',
  'A web address gets http:// in front when it has no scheme and is stored in lower case; tags are taken out of name, e-mail and web address; every stored comment brings a new sum',
  'Without moderation a clean comment is shown at once; with moderation of the weblog or the site it waits as Pending and the reader is told so',
  'A comment with a banned word (site list, weblog list, bundled list: whole words without case, lines starting with ( as regular expression, # as remark), a fifth link or more than 1000 characters is stored as Spam with the reasons shown, or not stored while comments.ignoreSpam.enabled is on',
  'Comment text is shown as plain text with its line breaks'], 'EntryView'),
 UC('Send comment mails', 'System', 'A comment is stored or approved | Rows are made', [
  'A pending comment makes one mail row to the author (subject Pending Blog Comment: title); an approved one makes one to the author when site and weblog notification are on, and one row with all earlier approved commenters who asked for it in Bcc when the site setting is on',
  'Approving a pending comment makes the approval mail to its writer always, with the author and subscriber mails by the same rules; no other state change makes a mail; a disabled author gets none'], 'WouldBeSent'),
 UC('Moderate comments of a weblog', ', '.join([MA, AU]), 'Open Comments | Filter | Approve, spam, disapprove, delete or edit', [
  'Comments are listed newest first, 30 per page, filtered by text, dates and state, or for one entry from the link in the editor',
  'Approve, mark as spam, disapprove and delete work on one comment and leave the others; the state change shows at once in the reader and the counts',
  'The text of a comment can be edited; state and time of posting stay',
  'A Limited member and a member of another weblog can neither see nor change comments'], 'Comments CommentEdit'),
 UC('Moderate comments of the site', AD, 'Open Comments in server administration | Mark, unmark or delete', [
  'All comments of all weblogs are listed with the same filters; mark as spam, take the mark away (then Disapproved) and delete work without any mail'], 'SiteComments')],
 [E(N, 'Comment', 'Name, Email, Url, Content, PostedAt:DateTime, Status*:Enum CommentStatus, NotifyMe:Boolean, HostAddress', [f'{N}.Entry'], 'WeblogEntryComment'), EN(N, 'CommentStatus', 'Approved Disapproved Spam Pending')],
 [('ACT_Comment_Post', 'Checks and stores a comment of a reader'), ('SUB_Comment_Mails', 'Author, subscriber and approval mail rows'), ('SUB_Comment_SetStatus', 'One state change with its mails'), ('ACT_Comment_SaveText', 'Changes the text')],
 [(N, 'Comments', 'Moderation list'), (N, 'CommentEdit', 'Dialog'), (N, 'SiteComments', 'Site-wide list')], ['Storing, changing or deleting a comment sets last modified of the weblog'])

F('F007', 'reader', 'Public reader and search', [R], ['KB_reader'], [
 UC('Read the public home', VI, 'Open the site | See pinned, recent entries, weblogs, hot weblogs', [
  'The home shows site name and description, active weblogs newest first with name, handle and tagline, and at most 25 published entries of the last 365 days newest first with title, weblog and date',
  'At most 5 pinned published entries stand above them, newest first',
  'Hot weblogs lists active weblogs with hits today, most first; it has links to sign in, and to register while registration is open, and for a signed-in user to the main menu'], 'Home'),
 UC('Read a weblog', VI, 'Open a weblog | Page | Choose a category or tag', [
  'Published entries whose time has come are listed newest first, as many per page as the weblog says but not more than site.pages.maxEntries, with newer and older links',
  'Each entry shows title, date and time in the time zone of the weblog, screen name of the author (disabled ones too), category, tags, number of approved comments, and the summary with a read-more link or else the text',
  'The page shows name, tagline, all categories, all tags with the number of published entries, and the links of blogroll default by priority',
  'A category or a tag shows only its entries, paged the same way; an unknown weblog, category or tag shows the not-found page'], 'WeblogHome'),
 UC('Read an entry', VI, 'Open the address of an entry | Read | See comments', [
  'The address with handle and anchor opens the published entry for anyone, with its approved comments oldest first (name or host address or unknown, date, text)',
  'A draft, pending or scheduled entry and an unknown anchor give the same not-found page, which reveals nothing, also to a signed-in member',
  'Paragraphs, line breaks, bold, italic, lists and links of the text are shown; scripts do not run'], 'EntryView'),
 UC('Search', VI, 'Type words | Search | Page', [
  'An entry is found when every word occurs as a whole word, without case, in its title, text or approved comments; only published entries; from a weblog only its own; newest first, ten per page with the real total'], 'SearchResults'),
 UC('Count hits', 'System', 'A page of a weblog is viewed | The count goes up', [
  'Each view of a weblog page or a published entry adds one to the count of that weblog at once; home, search, not-found pages and writing screens add nothing'], 'WeblogHome'),
 UC('Read on a phone', VI, 'Open the reader at 390 pixels', [
  'All reader pages work at 390 pixels wide without sideways scrolling'], 'Home WeblogHome EntryView SearchResults')],
 [E(R, 'EntryCard', 'Title, Handle, Anchor, WeblogName, DateText, AuthorName, CategoryName, BodyHtml, CommentTotal:Integer, HasMore:Boolean', [], 'view of WeblogEntry', persistent=False)],
 [('DS_Home', 'Loads the home'), ('DS_WeblogHome', 'Loads a page of a weblog and counts the hit'), ('DS_EntryView', 'Loads one entry and counts the hit'), ('DS_Search', 'Finds entries')],
 [(R, 'Home', 'Public home'), (R, 'WeblogHome', 'Weblog home with filters'), (R, 'EntryView', 'Entry with comments and form'), (R, 'SearchResults', 'Search results')], ['An inactive weblog stays readable by its address; only the directory and the hot weblogs leave it out'])

F('F008', 'media', 'Media files of a weblog', [N], ['KB_media'], [
 UC('Browse and search media files', ', '.join([MA, AU]), 'Open Media files | Choose a folder | Sort | Search', [
  'Files of a folder are shown with thumbnail for images, sorted by name, date (newest first) or type; each file can be opened or downloaded by those who may use the screen',
  'Search finds files of the weblog by start of the name, type, size with operator and unit, and any of the tags, by name, ten per page'], 'MediaFiles'),
 UC('Maintain folders', ', '.join([MA, AU]), 'Add a folder | Delete a folder', [
  'A folder name is required, has no slash and is unused in the weblog; a folder is deleted with its files after confirmation; default cannot be deleted'], 'MediaFiles'),
 UC('Upload files', ', '.join([MA, AU]), 'Open Add media file | Choose file and details | Upload', [
  'An upload is stored under its own file name with description, copyright, tags, gallery mark, size, type and for images width and height; an image that opens gets a thumbnail',
  'Refused with the reason and not stored: uploads off, a file larger than uploads.file.maxsize, a weblog total above uploads.dir.maxsize, a type that is not allowed or is forbidden'], 'MediaFileAdd'),
 UC('Edit, move and delete files', ', '.join([MA, AU]), 'Pick files | Move or delete | Or open one and edit', [
  'Name (required, 255, unused in the folder), description, copyright, tags, folder and gallery mark can be edited; selected files can be moved to another folder or deleted after confirmation',
  'A folder or file of another weblog cannot be seen, chosen or changed'], 'MediaFileEdit MediaFiles')],
 [E(N, 'MediaDirectory', 'Name*, Description', [f'{W}.Weblog'], 'MediaFileDirectory'),
  E(N, 'MediaFile', 'FileTitle*, Description, Copyright, SharedForGallery:Boolean, ContentType, SizeBytes:Long, Width:Integer, Height:Integer, UploadedOn:DateTime, UpdatedOn:DateTime', [f'{N}.MediaDirectory']),
  E(N, 'MediaTag', 'Name*', [f'{N}.MediaFile'], 'MediaFileTag')],
 [('ACT_MediaFile_Upload', 'Checks and stores an upload'), ('ACT_MediaFile_Save', 'Changes a file'), ('ACT_MediaFiles_Move', 'Moves the selection'), ('ACT_MediaFiles_Delete', 'Deletes the selection'), ('ACT_MediaDirectory_Create', 'Adds a folder'), ('ACT_MediaDirectory_Delete', 'Deletes a folder')],
 [(N, 'MediaFiles', 'Folder view and search'), (N, 'MediaFileAdd', 'Upload'), (N, 'MediaFileEdit', 'Dialog')], ['Used space is the sum of the sizes of all files of the weblog'])

F('F009', 'blogroll', 'Blogroll folders, links and OPML import', [W], ['KB_blogroll'], [
 UC('Maintain blogrolls', MA, 'Open Blogroll | Switch, add, rename or delete a blogroll', [
  'A blogroll name is required (255) and unused in the weblog without regard to case; default can be neither renamed nor deleted; deleting removes its links after confirmation'], 'Bookmarks FolderEdit'),
 UC('Maintain links', MA, 'Add or edit a link in the dialog | Move or delete selected links', [
  'Name and URL are required, the URLs valid with http, https or ftp, the name unused in the folder; a new link comes last; links are listed by priority',
  'Selected links are moved to another blogroll of the weblog or deleted after confirmation'], 'Bookmarks BookmarkEdit'),
 UC('Import OPML', MA, 'Open Import | Choose a file | Import', [
  'A well-formed OPML file under 4 MB makes a new folder imported-date-time with a link for every leaf outline that has a title and an address, nested ones included; any other file is refused with the reason and nothing is stored'], 'BookmarksImport')],
 [E(W, 'BookmarkFolder', 'Name*', [f'{W}.Weblog'], 'WeblogBookmarkFolder'), E(W, 'Bookmark', 'Name*, Url*, FeedUrl, Description, ImageUrl, Priority:Integer', [f'{W}.BookmarkFolder'], 'WeblogBookmark')],
 [('ACT_Folder_Save', 'Adds or renames'), ('ACT_Folder_Delete', 'Deletes with links'), ('ACT_Bookmark_Save', 'Adds or changes a link'), ('ACT_Bookmarks_Move', 'Moves the selection'), ('ACT_Bookmarks_Delete', 'Deletes the selection'), ('ACT_Opml_Import', 'Imports a file')],
 [(W, 'Bookmarks', 'Blogroll'), (W, 'BookmarkEdit', 'Dialog'), (W, 'FolderEdit', 'Dialog'), (W, 'BookmarksImport', 'Import')])

F('F010', 'themes', 'Themes, stylesheet and templates', [W], ['KB_themes'], [
 UC('Choose a theme', MA, 'Open Theme | Choose shared or custom | Update', [
  'Basic and Gaurav are offered; a change to another shared theme or from custom to shared deletes the own stylesheet and keeps the other templates',
  'A change to custom imports the templates of the shared theme when the weblog has no Weblog template, otherwise only when asked; importing overwrites the templates by action or name and removes action templates the theme lacks'], 'ThemeEdit'),
 UC('Edit the stylesheet', MA, 'Open Stylesheet | Copy, save, revert or delete', [
  'With a shared theme the stylesheet can be copied, saved, reverted to the text of the theme and deleted; with a custom theme only saved'], 'StylesheetEdit'),
 UC('Maintain templates', MA, 'Open Templates | Add | Edit | Remove', [
  'A template is added with a name (required, 255, unused) and an action that is still free (custom theme: Weblog, Permalink, Search, Tag index, Custom; shared: Weblog, Custom)',
  'The text of every template can be edited; name, description, link, hidden and navbar only of a custom template, with unused name and link',
  'Weblog and _day cannot be removed while the theme is custom; others can after confirmation'], 'Templates TemplateEdit'),
 UC('Switch custom themes off', AD, 'Turn off themes.customtheme.allowed', [
  'While custom themes are not allowed the theme, stylesheet and template screens are not offered and refused by the server; stored themes and templates stay'], 'ThemeEdit')],
 [E(W, 'WeblogTemplate', 'Name*, ActionKind*:Enum TemplateAction, Description, Link, IsHidden:Boolean, InNavbar:Boolean, Content, ModifiedOn:DateTime', [f'{W}.Weblog']), EN(W, 'TemplateAction', 'Weblog Permalink Search TagsIndex Stylesheet Custom'),
  E(W, 'SharedTheme', 'ThemeKey*, Name*, Description', [], 'theme.xml'), E(W, 'SharedThemeTemplate', 'Name*, ActionKind*:Enum TemplateAction, Description, Link, IsHidden:Boolean, InNavbar:Boolean, Content', [f'{W}.SharedTheme'], 'theme.xml and theme files')],
 [('SUB_Theme_Import', 'ThemeManagerImpl.importTheme'), ('ACT_Theme_Update', 'Changes the theme'), ('ACT_Stylesheet_Copy', 'Copies'), ('ACT_Stylesheet_Save', 'Saves'), ('ACT_Stylesheet_Revert', 'Reverts'), ('ACT_Stylesheet_Delete', 'Deletes'), ('ACT_Template_Add', 'Adds'), ('ACT_Template_Save', 'Saves'), ('ACT_Template_Remove', 'Removes')],
 [(W, 'ThemeEdit', 'Theme choice'), (W, 'StylesheetEdit', 'Own stylesheet'), (W, 'Templates', 'List with add'), (W, 'TemplateEdit', 'Edit')])

F('F011', 'pings', 'Pings of a weblog and ping targets', [W], ['KB_pings'], [
 UC('Set up pings of a weblog', MA, 'Open Pings | Enable, disable or send now', [
  'All targets are listed by name with automatic on or off for this weblog; enabling twice makes one automatic ping',
  'Send ping now makes one would-be-sent ping row (To the target, Subject the weblog name, Body its public address) at once, and is refused while ping processing is suspended'], 'Pings'),
 UC('Administer ping targets', AD, 'Open Ping targets | Add, edit, switch, remove', [
  'Name (required, unused) and URL (required, http with a host) are checked; the automatic default matters only for weblogs created later',
  'Removing a target after confirmation also removes its automatic pings and waiting pings'], 'PingTargets PingTargetEdit')],
 [E(W, 'PingTarget', 'Name*, PingUrl*, AutoEnabled:Boolean'), E(W, 'AutoPing', 'CreatedOn:DateTime', [f'{W}.PingTarget', f'{W}.Weblog']), E(W, 'PingQueueEntry', 'EntryTime:DateTime', [f'{W}.PingTarget', f'{W}.Weblog'])],
 [('ACT_AutoPing_Enable', 'Switches on'), ('ACT_AutoPing_Disable', 'Switches off'), ('ACT_Ping_SendNow', 'Makes the row'), ('SUB_Pings_Queue', 'Queues on publishing'), ('SUB_Pings_Process', 'Empties the queue'), ('ACT_PingTarget_Save', 'Adds or changes'), ('ACT_PingTarget_Remove', 'Removes with its pings')],
 [(W, 'Pings', 'Pings of a weblog'), (W, 'PingTargets', 'Targets'), (W, 'PingTargetEdit', 'Dialog')])

F('F012', 'planet', 'Planet groups and subscriptions', [L], ['KB_planet'], [
 UC('Administer groups', AD, 'Open Planet groups | Create, edit or delete', [
  'Custom groups are listed by title without all; title and handle are required, the handle all is refused, at most 32 characters; a group is deleted after confirmation and its subscriptions stay with their other groups',
  'The default group all can be neither renamed nor deleted'], 'PlanetGroups PlanetGroupEdit'),
 UC('Administer subscriptions', AD, 'Open a group | Add or remove a feed URL', [
  'A feed URL starting with http:// or https:// is added with itself as title and shared by every group that has it; adding it twice changes nothing; other text is refused; removing takes it only from this group'], 'PlanetGroupEdit')],
 [E(L, 'Planet', 'Handle*, Title'), E(L, 'PlanetGroup', 'Handle*, Title*', [f'{L}.Planet']), E(L, 'Subscription', 'Title*, FeedUrl*', [f'{L}.PlanetGroup'])],
 [('ACT_PlanetGroup_Save', 'Creates or changes'), ('ACT_PlanetGroup_Delete', 'Deletes'), ('ACT_Subscription_Add', 'Adds'), ('ACT_Subscription_Remove', 'Removes')],
 [(L, 'PlanetGroups', 'List'), (L, 'PlanetGroupEdit', 'Group with subscriptions')])

F('F013', 'demo-and-operation', 'Demo data and operation', ['DemoData', P], ['KB'], [
 UC('Start with the demo data', 'Operator', 'Run run/start.sh | Sign in', [
  'After run/start.sh exactly the records of README.md exist, with dates relative to the day of the start, and every enabled demo user signs in with DEMO_PW',
  'run/start.sh --keep-data keeps every record that users made or changed',
  'run/stop.sh stops the app and ends with 0, also when nothing runs'], 'Home')],
 [E('DemoData', 'DemoState', 'LoadedOn:DateTime', [], 'README.md')], [('ACT_Demo_Load', 'Loads the demo data once into an empty database')], [], ['No password is stored in a committed file'])

n = 0; idx = []
for fn, b in B:
    json.dump(b, open(KB + 'brd/' + fn, 'w'), indent=1); n += sum(len(u['acceptanceCriteria']) for u in b['useCases'])
    idx.append({'id': b['id'], 'title': b['title'], 'file': fn, 'status': 'complete'})
json.dump({'generated': '2026-12-24', 'brds': idx}, open(KB + 'brd/index.json', 'w'), indent=1)
print(len(B), 'BRDs', sum(len(b['useCases']) for _, b in B), 'use cases', n, 'criteria')
