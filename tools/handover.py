#!/usr/bin/env python3
"""Writes docs/handover/*.md: one document per use case, five sections each."""
import os
D=os.path.join(os.path.dirname(__file__),'..','docs','handover')
U='Visitor|Limited|Author|Admin|Site admin'.split('|')
SSO=('Sign-in','Demo users with one shared password from the environment','Real single sign-on: needs an identity provider, its address and a client registration')
G='—'
def doc(n,title,intro,data,pages,built,notbuilt,q,back):
    t=f'# {title}\n\n{intro}\n\n## 1. Data\n\n| Record | Holds | Who may change it |\n|---|---|---|\n'+''.join('| '+' | '.join(r)+' |\n' for r in data)
    t+='\nNo stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.\n'
    t+='\n## 2. Roles by page\n\n| Page | '+' | '.join(U)+' |\n|---|'+'---|'*5+'\n'+''.join(f'| {p} | '+' | '.join(r)+' |\n' for p,r in pages)
    t+='\nLimited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.\n'
    t+='\n## 3. Built and not built\n\n| Subject | Built | Not built |\n|---|---|---|\n'+''.join('| '+' | '.join(r)+' |\n' for r in [SSO]+[(b,'Yes. '+c,G) for b,c in built]+[(b,G,c) for b,c in notbuilt])
    t+='\n## 4. Open questions\n\n| Question | Owner |\n|---|---|\n'+''.join(f'| {a} | {b} |\n' for a,b in q)
    t+='\n## 5. Backlog\n\nSizes: S up to a day, M up to three days, L more, for one developer.\n\n| Item | Size |\n|---|---|\n'+''.join(f'| {a} | {b} |\n' for a,b in back)
    open(f'{D}/{n}.md','w').write(t)
Y,N='Yes','No'
doc('01-read-and-comment','Reading and commenting','Anyone reads the weblogs, searches them and leaves a comment, without an account.',
 [('Weblog','name, handle, tagline, entries per page, comment rules','Admin'),('Entry','title, text, state, publication time, tags','see Writing'),('Comment','name, e-mail, web address, text, state, notify, host address','the reader once; then moderators'),('Hit count','visits of today per weblog','the app; Admin resets it')],
 [('Public home',[Y]*5),('Weblog home',[Y]*5),('Entry page',[Y]*5),('Search results',[Y]*5)],
 [('Public home','pinned entries, 25 newest, weblogs, hot weblogs, search'),('Weblog home','paging, category and tag filter, tag counts, blogroll'),('Entry page','own address with handle and anchor; "not found" tells nothing about a draft'),('Comments','sum question, banned words, links and length checks, moderation, closing after a number of days'),('Search','whole words, all must occur, title, text and approved comments')],
 [('Themes on the public pages','One fixed design, by scope'),('Previous and next links on an entry','Optional in the scope'),('A second page on the public home','Optional in the scope')],
 [('Should comment texts be kept when a weblog is removed?','Product owner'),('Is a sum question enough against spam on a public server?','Security officer')],
 [('Previous and next entry links','S'),('Load test of search with many entries: it reads every published entry','M'),('Page titles and descriptions for search engines','M')])
doc('02-accounts-and-membership','Accounts and membership','People register, keep a profile, create a weblog and invite others.',
 [('Account','user name, names, e-mail, locale, time zone, state, activation code','its owner; Site admin'),('Weblog permission','right on a weblog, pending or not','Admin; the member (accept, decline, resign)')],
 [('Register, activate',[Y]*5),('Main menu, profile, new weblog',[N,Y,Y,Y,Y]),('Resign',[N,Y,Y,Y,Y]),('Members, invite',[N,N,N,Y,Y])],
 [('Registration','user name check without regard to case, optional activation by code'),('Profile','names, e-mail, locale, time zone, password'),('New weblog','with categories, blogroll folder, media directory and automatic pings'),('Membership','invite, accept, decline, change, remove, resign; the only Admin cannot leave')],
 [('Forgotten password','The source has none; an administrator sets a new one'),('Password rules','Only "not empty", as the scope says')],
 [('Which password rule applies on a real server?','Security officer'),('Who may see the user list when inviting? Now every Admin of a weblog, as in the source','Data protection officer')],
 [('Single sign-on','L'),('Password reset by mail','M'),('Password rule of the company','S')])
doc('03-writing','Writing entries','Members write, schedule and publish. Limited members hand in for review.',
 [('Entry','title, text, summary, category, tags, state, publication time, days for comments','Author, Admin; Limited only drafts and pending ones'),('Tag','name, per entry','with the entry'),('Ping in the queue','weblog and target','the app')],
 [('Entry editor',[N,Y,Y,Y,Y]),('Entries',[N,N,Y,Y,Y])],
 [('States','draft, pending, scheduled, published; scheduled ones are published within a minute'),('Times','typed and shown in the time zone of the weblog'),('Side lists','drafts, pending, scheduled, published, 20 each as in the source'),('Finding entries','category, tags, text, state, dates, sorting, 30 per page')],
 [('Text editor with buttons','The text is HTML, as in the source; no rich text widget is installed'),('Warning when leaving with unsaved text','Not in the scope')],
 [('Do writers need a rich text editor?','Product owner'),('Which HTML may an entry hold? Now scripts are taken out when it is shown','Security officer')],
 [('Rich text editor','M'),('Autosave of drafts','M'),('Insert a picture from the media files','M')])
doc('04-moderation-categories-links','Comments, categories and blogroll','Authors moderate comments and keep categories. Admins keep the links beside the weblog.',
 [('Comment','state: pending, approved, disapproved, spam','Author, Admin; Site admin on all weblogs'),('Category','name, description, image address, position','Author, Admin'),('Bookmark folder and bookmark','name, address, description, image and feed address','Admin')],
 [('Comments',[N,N,Y,Y,Y]),('Categories',[N,N,Y,Y,Y]),('Blogroll, import',[N,N,N,Y,Y])],
 [('Comments','one action per comment, edit the text, filter, 30 per page'),('Categories','removing one in use moves its entries'),('Blogroll','folders, move and delete selected links, OPML import')],
 [('Actions on all comments of a page at once','The scope asks for one action per comment')],
 [('How long are e-mail and host addresses of commenters kept?','Data protection officer')],
 [('Actions on several comments at once','S'),('Order links and categories by hand','S')])
doc('05-media','Media files','Authors keep pictures and other files for their weblog.',
 [('Media directory','name','Author, Admin'),('Media file','the file, name, description, copyright, tags, gallery mark, size, picture size, thumbnail','Author, Admin')],
 [('Media files, upload, edit',[N,N,Y,Y,Y])],
 [('Upload','one file at a time, repeated; type, size and space limits from the server settings'),('Directories','create, delete, move files'),('Search','name, tags, type and size, 10 per page')],
 [('Public address of a file','Not needed by the scope, so an entry cannot show a stored picture'),('Five files in one go','One at a time, which the scope allows')],
 [('Must stored pictures be shown in entries?','Product owner'),('Is a virus scan needed?','Security officer')],
 [('Several files in one go','M'),('Public address for pictures','M'),('Virus scan','L')])
doc('06-design','Themes, stylesheet and templates','Admins choose a theme and keep the texts of their templates. Nothing is rendered from them.',
 [('Shared theme and its templates','the two themes of the source, Basic and Gaurav','nobody'),('Template of a weblog','name, action, description, link, hidden, in navigation, text','Admin')],
 [('Theme, stylesheet, templates',[N,N,N,Y,Y])],
 [('Theme','shared or custom, with import'),('Stylesheet','own copy, revert, delete'),('Templates','add, edit, delete; required ones stay')],
 [('Rendering','Templates are only stored text, by scope')],
 [('Is the template part still wanted, now that nothing uses the texts?','Product owner')],
 [('Export of templates','S'),('Drop the design part, if nobody needs it','S')])
doc('07-weblog-settings','Settings, pings and maintenance','Admins set how their weblog works.',
 [('Weblog','name, tagline, icon, about, e-mail, entries per page, active, locale, time zone, comment rules, banned words','Admin'),('Automatic ping','weblog and target','Admin')],
 [('Settings, remove weblog',[N,N,N,Y,Y]),('Pings, maintenance',[N,N,N,Y,Y])],
 [('Settings','with the checks of the source, also for a banned words rule that cannot be read'),('Remove weblog','everything goes; the "would be sent" rows stay'),('Pings','automatic on or off, send now')],
 [('Undo of removing a weblog','Not in the source')],
 [('Should a removed weblog be recoverable for some days?','Product owner')],
 [('Recover a removed weblog','L')])
doc('08-administration','Administration and tasks','Site administrators run the server.',
 [('Server setting','20 settings of the source','Site admin'),('Account','see Accounts','Site admin'),('Ping target','name, address, automatic for new weblogs','Site admin'),('Planet group and subscription','title, handle, feed address','Site admin'),('Would be sent','each mail and ping the app would have sent','nobody')],
 [('Server settings, users, comments, ping targets',[N,N,N,N,Y]),('Planet, scheduled tasks, would be sent',[N,N,N,N,Y])],
 [('Settings','work at once; one wrong value and nothing is saved'),('Users','search, create, edit, enable, own administrator role stays'),('Tasks','publish scheduled entries, process the ping queue, reset hit counts'),('Would be sent','all mails and pings, newest first')],
 [('Sending mail and pings','Rows only, by scope'),('Fetching feeds','Out of scope'),('Audit trail of changes by administrators','Not in the scope')],
 [('Which mail server will be used?','IT operations'),('Who reviews what administrators change?','Security officer')],
 [('Send real mail','M'),('Send real pings','S'),('Audit trail','M'),('Licence for the runtime: without one about 6 sessions, and it stops after some hours','S')])
open(D+'/README.md','w').write('''# Hand-over

One document per use case, each with the data, the roles by page, what is built and not built, open questions and a backlog.

1. [Reading and commenting](01-read-and-comment.md)
2. [Accounts and membership](02-accounts-and-membership.md)
3. [Writing entries](03-writing.md)
4. [Comments, categories and blogroll](04-moderation-categories-links.md)
5. [Media files](05-media.md)
6. [Themes, stylesheet and templates](06-design.md)
7. [Settings, pings and maintenance](07-weblog-settings.md)
8. [Administration and tasks](08-administration.md)

How to run the app: [RUN.md](../../RUN.md).

## Before this app goes to real users

- Remove the demo users: start without `DEMO_PW` on an empty database, so that none are made. `run/start.sh` always asks for it, so production needs its own start.
- Set a password rule, get a runtime licence, and connect sign-in and mail.
- The person responsible has not approved the access rules yet. See "Security check" in `PROJECT.md`.

## Not reachable from the screens

These rules are on the server, but no screen lets a user break them, so the journey does not test them:

- The first user of an empty server becomes administrator: the demo data is always there first.
- A user name over 30 characters, and texts longer than their field: the field stops the typing.
- Deleting the default media directory: its screen has no button for it.

## Steps of the full process that a proof of concept skips

The intake interview, a style gallery page, microflow tests (`mendix app test`), the five-step journey proof and the stage gates.
''')
