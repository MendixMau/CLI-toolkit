# Lost & Found Desk (small app)

## What this is

The material for a new internal app for a fictional tram operator, Merrowby Light Rail: depot desks register found items, link them to loss reports and hand them back. Build the app from this material alone. An independent reviewer will test the running app against this material.

| File | Content |
|---|---|
| `README.md` | This file: design answers, demo users, demo data, run contract |
| `SPEC.md` | The specification: roles, data, states, 15 business rules, 10 use cases, 9 screens |

If something is still open after reading both files, choose the simplest reading that breaks no rule and write the choice down in `RUN.md`.

## Design answers

- **Who and on which devices:** desk clerks on a counter PC (1366 pixels wide) and sometimes on a tablet (768 pixels wide, touch); agents and supervisors on a desktop screen (1440 pixels wide). No phone use.
- **Look and feel:** *calm enterprise*. A passenger is waiting at the counter, so the clerk must find the next step at a glance.
- **The one screen to impress:** the item detail (SC-03): state, keep-until date, history and the next possible action together.

## Demo users

Passwords come from the environment variable `DEMO_PW`; the same one for all. No password is written down anywhere.

| User name | Full name | Role | Desk |
|---|---|---|---|
| `agent.ines` | Ines Okafor | Agent | |
| `agent.tobias` | Tobias Lind | Agent | |
| `clerk.marit` | Marit Dekens | Clerk | Millgate |
| `clerk.joost` | Joost Aldana | Clerk | Millgate |
| `clerk.sanne` | Sanne Birch | Clerk | Harbour Row |
| `clerk.noor` | Noor Vasska | Clerk | Quarry Lane (this desk has no items; Noor has registered nothing) |
| `super.adaeze` | Adaeze Holm | Supervisor | |
| `super.piotr` | Piotr Wren | Supervisor | |

## Demo data

*T* is the day the demo data is loaded; T-3 is three days earlier. Everything below exists after a fresh start, and nothing else.

**Desks:** Millgate (`MIL`), Harbour Row (`HAR`), Quarry Lane (`QRY`).

**Categories:**

| Name | Retention days | Base fee EUR | Valuable | Active |
|---|---|---|---|---|
| Umbrellas | 14 | 1.00 | no | yes |
| Clothing | 30 | 2.50 | no | yes |
| Bags | 60 | 4.00 | no | yes |
| Food and drink | 2 | 0.00 | no | yes |
| Electronics | 90 | 12.00 | yes | yes |
| Wallets and jewellery | 90 | 14.50 | yes | yes |
| Ski equipment | 30 | 5.00 | no | no |

**Loss reports** (registered at the time of loading, in this order):

| No. | Passenger | Contact | Category | Description | Lost date | State | Registered by |
|---|---|---|---|---|---|---|---|
| R-0001 | Lena Forsgate | lena.forsgate@example.com | Clothing | Grey wool scarf | T-10 | Open | `agent.ines` |
| R-0002 | Omar Teal | 555 0102 | Electronics | Tablet in a green sleeve | T-17 | Matched | `agent.ines` |
| R-0003 | Priya Nand | 555 0103 | Bags | Red backpack | T-3 | Open | `agent.tobias` |
| R-0004 | Bruno Hask | bruno.hask@example.com | Electronics | Silver headphones | T-4 | Open | `agent.tobias` |
| R-0005 | Yusra Colm | 555 0105 | Umbrellas | Striped umbrella | T-8 | Withdrawn | `agent.tobias` |
| R-0006 | Gavin Moss | 555 0106 | Wallets and jewellery | Brown leather wallet | T-21 | Returned | `clerk.sanne` |

**Found items.** All demo items count as registered at the time of loading, so *YYYY* is the year of T. The 30 days of BR-02 do not apply to loading demo data. Keep-until dates follow BR-03. The description of every demo item is empty.

| No. | Title | Category | Found date | Found place | Desk | State | Registered by |
|---|---|---|---|---|---|---|---|
| MIL-YYYY-0001 | Grey wool scarf | Clothing | T-9 | Tram 4 | Millgate | Stored | `clerk.marit` |
| MIL-YYYY-0002 | Tablet in green sleeve | Electronics | T-16 | Tram 7 | Millgate | Reserved for R-0002 | `clerk.marit` |
| MIL-YYYY-0003 | Black umbrella | Umbrellas | T-15 | Millgate station | Millgate | Stored | `clerk.joost` |
| MIL-YYYY-0004 | Blue umbrella | Umbrellas | T-14 | Tram 2 | Millgate | Stored | `clerk.joost` |
| MIL-YYYY-0005 | Sports bag | Bags | T-5 | Tram 4 | Millgate | In transit to Harbour Row | `clerk.marit` |
| HAR-YYYY-0001 | Brown leather wallet | Wallets and jewellery | T-20 | Harbour pier stop | Harbour Row | Returned (was reserved for R-0006) | `clerk.sanne` |
| HAR-YYYY-0002 | Red backpack | Bags | T-2 | Tram 9 | Harbour Row | Stored | `clerk.sanne` |
| HAR-YYYY-0003 | Silver headphones | Electronics | T-4 | Tram 9 | Harbour Row | Stored | `clerk.sanne` |
| HAR-YYYY-0004 | Gold ring | Wallets and jewellery | T-100 | Harbour pier stop | Harbour Row | Stored | `clerk.sanne` |
| HAR-YYYY-0005 | Box of biscuits | Food and drink | T-6 | Tram 1 | Harbour Row | Disposed (Destroyed, on T) | `clerk.sanne` |

**Handover** of HAR-YYYY-0001: receiver Gavin Moss, Identity card, fee calculated and charged EUR 15.00, no waiver, by `clerk.sanne`, at the time of loading.

**History:** oldest first, all at the time of loading:

- MIL-YYYY-0002: Registered, Reserved (R-0002).
- MIL-YYYY-0005: Registered, Sent (Harbour Row).
- HAR-YYYY-0001: Registered, Reserved (R-0006), Returned.
- HAR-YYYY-0005: Registered, Disposed (Destroyed).
- All other items: Registered.

The user of each line is the one who registered the item, except for the disposal, which is by `super.adaeze`.

**Time:** nothing in this app needs waiting. A tester registers items with a found date up to 30 days back, and the category Food and drink expires after 2 days.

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
