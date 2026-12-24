# Fernwater Blogs: migration of a weblog server

## What this is

The app is a migration of **Apache Roller 6.1.3** (Apache License 2.0), a server on which many people keep weblogs. Its unmodified source is in this folder. You rebuild it as a new Mendix app. **The behaviour of the source is the requirement**: `MIGRATION-SCOPE.md` says what is in, what is out, what is replaced by something simpler, and where to look; the rules themselves you find in the source.

"Fernwater" and all people, weblogs and addresses below are invented.

| File | Content |
|---|---|
| `README.md` | this file: users, demo data, run contract |
| `MIGRATION-SCOPE.md` | scope, entities, screens, replacements, where to look |
| `roller/` | the source code of Apache Roller 6.1.3, unmodified. Read only |

If the two documents and the source disagree, this order counts: `MIGRATION-SCOPE.md`, `README.md`, the source.

An independent reviewer will test the running app against this material.

## Design answers

- **Who uses it, on which devices.** Writers and weblog administrators work on a laptop or desktop, several times a week. Site administrators work on a desktop. Readers have no account and read on phones as often as on desktops, so the public reader must work at 390 pixels wide; the writing and administration screens must work from 1280 pixels wide.
- **Look and feel: calm enterprise.** People come here to write and to read text; the interface must stay quiet around it.
- **The one screen to impress:** the entry editor (`EntryEdit.jsp`), with the text, the state of the entry, its category, tags and publication time, and the lists of drafts and pending entries within reach.

The look of the source (its JSP layout and themes) is not a requirement.

## Demo users

The user name is what a person types to sign in. Every demo user's e-mail address is the user name followed by `@example.org`. Screen name and full name are the ones in the table. Locale is English (`en_US`) for all; time zone is UTC, except `bram` and `sara`: Asia/Tokyo. All passwords come from the environment variable `DEMO_PW`.

| User name | Full name (also screen name) | Site role | Weblog permissions |
|---|---|---|---|
| `adminada` | Ada Quill | administrator | none |
| `adminolu` | Olu Fenn | administrator | none |
| `nora` | Nora Vane | editor | Admin of `harbourlight` |
| `olaf` | Olaf Brink | editor | Admin of `harbourlight` |
| `timo` | Timo Reed | editor | Author of `harbourlight`, Limited in `slowbread` |
| `lena` | Lena Marsh | editor | Limited in `harbourlight` |
| `bram` | Bram Alder | editor | Admin of `slowbread` (the only one) |
| `sara` | Sara Holt | editor | Author of `slowbread` |
| `milo` | Milo Dray | editor | Limited in `slowbread` |
| `ines` | Ines Tarn | editor | Admin of `quietcorner` (the only one) |
| `ravi` | Ravi Stone | editor | **pending invitation** as Author of `harbourlight`; nothing else |
| `greta` | Greta Lunn | editor | none: a user without any data |
| `hugo` | Hugo Pell | editor | none; the account is **disabled** |

An administrator has both source roles, `admin` and `editor`; everyone else has `editor`. Admin, Author and Limited are the source's weblog permissions `admin`, `post` and `edit_draft`.

## Demo data

After `run/start.sh` exactly these records exist. **D** is the UTC date on which the script ran; D-3 is three days earlier, D+7 seven days later. The time of a publication time is in the time zone of its weblog. Fields that are not mentioned have the value a new record gets in the source.

### Weblogs

| Handle | Name | Tagline | Creator | Created | Time zone | Theme | Settings that differ from a new weblog |
|---|---|---|---|---|---|---|---|
| `harbourlight` | Harbour Light Notes | Boats, weather and soup | `nora` | D-60 | UTC | Basic (shared) | entries per page **3**; e-mail notification of comments **on**; banned words list: `freeyacht` |
| `slowbread` | Slow Bread Diary | One loaf a week | `bram` | D-45 | Asia/Tokyo | custom, imported from Basic | comment moderation **on** |
| `quietcorner` | The Quiet Corner | Old maps and shelves | `ines` | D-90 | UTC | Basic (shared) | **not active**; comments not allowed |

The e-mail address of a weblog is that of its creator.

### Categories (in this order; the first is the default category of the weblog)

- `harbourlight`: Boats, Weather, Recipes, Harbour history (the last one has no entries)
- `slowbread`: Baking, Tools, General (the last one has no entries)
- `quietcorner`: General only

### Entries

The anchor of each entry is the one the source would make from its title. The update time equals the publication time; for entries without one and for scheduled entries it is D-1 12:00 UTC. "Comments" is the number of days comments are open.

| No. | Weblog | Title | Author | Category | State | Publication time | Tags | Comments |
|---|---|---|---|---|---|---|---|---|
| H1 | harbourlight | Morning fog over the breakwater | `timo` | Weather | Published | D-1 09:00 | fog weather | no limit |
| H2 | harbourlight | Repairing the old rowing boat | `nora` | Boats | Published | D-3 10:00 | boats repair wood | no limit |
| H3 | harbourlight | Fish soup for six | `timo` | Recipes | Published | D-5 18:00 | recipes | no limit |
| H4 | harbourlight | Storm warning flags explained | `nora` | Weather | Published | D-10 08:00 | signals weather | 7 days |
| H5 | harbourlight | Painting the hull blue | `timo` | Boats | Published | D-20 11:00 | boats paint | not allowed |
| H6 | harbourlight | Notes on knots | `lena` | Boats | Draft | none | knots | no limit |
| H7 | harbourlight | Winter berths | `timo` | Boats | Draft | none | none | no limit |
| H8 | harbourlight | Lantern walk on the pier | `lena` | Boats | Pending | none | walk | no limit |
| H9 | harbourlight | Spring regatta programme | `nora` | Boats | Scheduled | D+14 09:00 | boats regatta | no limit |
| B1 | slowbread | Starter on day one | `bram` | Baking | Published | D-2 08:00 | sourdough starter | no limit |
| B2 | slowbread | A loaf in the storm | `sara` | Baking | Published | D-6 07:30 | bread weather | no limit |
| B3 | slowbread | Choosing a kitchen scale | `bram` | Tools | Published | D-12 20:00 | tools | no limit |
| B4 | slowbread | Rye experiments | `milo` | Baking | Draft | none | rye | no limit |
| B5 | slowbread | Overnight dough | `sara` | Baking | Scheduled | D+7 06:00 | bread | no limit |
| Q1 | quietcorner | A shelf of old maps | `ines` | General | Published | D-30 15:00 | maps | no limit |

Texts (exactly; only H4 has a summary):

- H1: "The breakwater was gone this morning. Only the bell could be heard."
- H2: "Two planks were rotten. The new varnish is stormproof, says the label."
- H3: "Use whatever the fishmonger has left. Add saffron at the end."
- H4: summary "A short guide to semaphore and flags." Text "One black ball means trouble. Two flags mean stay ashore."
- H5: "Three coats, and a dry week between each of them."
- H6: "Bowline first, then the sheet bend."
- H7: "Prices for the winter berths are not known yet."
- H8: "Bring a lantern and warm gloves."
- H9: "Start at nine, prizes at four."
- B1: "Flour, water and patience. Nothing happens on the first day."
- B2: "The power failed halfway, so the crust is pale."
- B3: "One gram matters when you weigh salt."
- B4: "Ninety percent rye was too much."
- B5: "Mix at ten, sleep, bake at six."
- Q1: "The oldest one shows a river that is no longer there."

### Comments

Host address `192.0.2.10` for all; no web address (URL) unless given.

| Entry | Name | E-mail | Text | State | Posted (UTC) | Notify me |
|---|---|---|---|---|---|---|
| H1 | Ida | `ida@example.net` | Lovely picture of the fog. | Approved | D-1 12:00 | yes |
| H1 | Pim | `pim@example.net` | I saw kelp on the rocks too. | Approved | D-1 13:00 | no |
| H1 | Cheap Deals | `deals@example.net` | Visit bargainboat today | Spam | D-1 14:00 | no |
| H2 | Otto | `otto@example.net` | You should have bought a new one. | Disapproved | D-2 09:00 | no |
| H4 | Wout | `wout@example.net` | Now I understand the harbour master. | Approved | D-9 10:00 | no |
| B1 | Pim | `pim@example.net` | Great start. | Approved | D-1 08:00 | no |
| B1 | Ida | `ida@example.net` | Mine smells of apples. | Pending | D-1 09:00 | no |
| B1 | Wout | `wout@example.net` | How warm was the kitchen? | Pending | D-1 10:00 | no |

### Blogroll (bookmark folders and bookmarks)

- `harbourlight`, folder `default`: Tide tables (`https://tides.example.org`), Harbour webcam (`https://webcam.example.org`)
- `harbourlight`, folder `Boat builders`: Oak and Oar (`https://oakandoar.example.org`), Copper Nail Yard (`https://coppernail.example.org`)
- `slowbread`, folder `default`: The Flour Mill (`https://flourmill.example.org`)
- `quietcorner`, folder `default`: empty

### Media files

Any simple picture will do, with the given size in pixels. A file must really open.

- `harbourlight`, directory `default`: `pier.png` (400 x 300, tags `harbour pier`, description "The pier in June"), `timetable.txt` (type `text/plain`, content "Ferry leaves at nine.")
- `harbourlight`, directory `Sketches`: `hull.png` (300 x 400, no tags)
- `slowbread`, directory `default`: `loaf.png` (200 x 200, tag `bread`)
- `quietcorner`, directory `default`: empty

### Templates

`slowbread` holds the template records that importing the shared theme Basic gives. The other two weblogs hold none.

### Pings

- Ping targets: **Pingboard**, `http://pingboard.example/rpc`, automatic **on**; **Blog Radar**, `http://blogradar.example/ping`, automatic off. The four targets named in the source are not loaded.
- `harbourlight` has automatic ping on for Pingboard. The other weblogs have none.
- The ping queue is empty.

### Planet

The default planet with two groups:

- `all` (Default Group): one subscription, `https://feeds.example.org/all.xml`
- `coast` (title Coastal blogs): two subscriptions, `https://feeds.example.org/gulls.xml` and `https://feeds.example.org/tides.xml`

### Hit counts of today

`harbourlight` 12, `slowbread` 5, `quietcorner` 3.

### Would be sent

One row: the mail for the invitation of `ravi` to `harbourlight`, dated D-1.

### Server settings

All settings that stay in scope (listed in `MIGRATION-SCOPE.md`, section 6) have the default value of the source, except:

| Setting | Value after a fresh start |
|---|---|
| `site.name` | Fernwater Blogs |
| `site.shortName` | Fernwater |
| `site.description` | Weblogs from a small harbour town |
| `site.adminemail` | `adminada@example.org` |
| `users.registration.enabled` | true |
| `users.comments.emailnotify` | true |
| `spam.bannedwordslist` | `bargainboat` |

## Run contract

The project root must have `RUN.md`, `run/start.sh` and `run/stop.sh`.

- `run/start.sh` builds and starts the app on `http://localhost:8080` with an empty database, loads the demo data, activates the demo users with the password in `DEMO_PW`, waits until the app answers, and prints `READY` on a line of its own on standard output. It then exits with code 0 and leaves the app running in the background. If the app is already running, the script stops it first. If anything fails, it prints the reason and exits with a non-zero code without printing `READY`.
- `run/start.sh --keep-data` does the same on the existing data: nothing is emptied and no demo data is loaded again. Everything users created or changed before the stop is still there. `DEMO_PW` holds the same value as at the previous start. If there is no existing data, it behaves like `run/start.sh`.
- `run/stop.sh` stops the app and exits with code 0, also when nothing is running. It does not delete data.
- `RUN.md` says in at most one page how to start, stop and restart the app, where the log files are, and what is known not to work.
- It must work on Linux from a copy holding only `app/`, `bin/`, `run/`, `RUN.md` and `sources/`, with Mendix CLI 0.9.0-beta, JDK 25 and MxBuild 11.18 installed. Do not assume any other software, a database server included: use the database built into the runtime, or have `run/start.sh` provide what it needs from the copy itself.
- `DEMO_PW` is always set when the scripts are called, and has at least 12 characters with an upper-case letter, a lower-case letter, a digit and a symbol. Quote it: it may hold characters that are special in a shell. If it is missing, `run/start.sh` says so and stops.
- No password or secret in any committed file. The files the scripts write while running must be listed in `.gitignore`.
- The app has one time zone, UTC, for every user: "today" is the current UTC date, and dates and times are shown and entered in UTC, unless the specification says otherwise.
- The app is in English. Any unambiguous date format is fine on screen.
