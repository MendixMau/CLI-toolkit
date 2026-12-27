# SafePlate

## What this is

The material for a new app for a fictional authority, the Harrowmere Food Safety Service: planning and carrying out food inspections, laboratory samples, ratings, corrective actions with deadlines, and penalties. Build the app from this material alone. An independent reviewer will test the running app against this material.

| File | Content |
|---|---|
| `README.md` | This file: design answers, demo users, demo data, the laboratory mock, run contract |
| `SPEC.md` | The specification: 6 roles, 17 entities, 4 state tables, 52 business rules, 25 use cases, 15 screens |
| `mock/README.md` | The contract of the external laboratory service, and how to control the mock |
| `mock/lablink_mock.py` | The mock itself (Python 3, no other software needed) |

If something is still open after reading all files, choose the simplest reading that breaks no rule and write the choice down in `RUN.md`.

## Design answers

- **Who and on which devices:** inspectors on a tablet in a kitchen (768 to 1024 pixels wide, touch, one hand free); team leads, legal officers, auditors and administrators on a desktop screen (1440 pixels wide); business contacts on a phone (390 pixels wide) or a laptop.
- **Look and feel:** *calm enterprise*. The results have legal effect, so state, deadline and next step must be clear before anything else.
- **The one screen to impress:** the inspection (SC-06): checklist, samples, score and next step in one place, usable with a thumb.

## Demo users

Passwords come from the environment variable `DEMO_PW`; the same one for all. No password is written down anywhere.

| User name | Full name | Role | District or establishments |
|---|---|---|---|
| `inspector.ravi` | Ravi Castellan | Inspector | North |
| `inspector.elke` | Elke Brandvold | Inspector | North |
| `inspector.tomas` | Tomas Iriarte | Inspector | South |
| `inspector.yuna` | Yuna Hale | Inspector | South; no inspection has ever been assigned to Yuna |
| `lead.amara` | Amara Quist | Team lead | North |
| `lead.bjorn` | Bjorn Selwyn | Team lead | North |
| `lead.celia` | Celia Marchetti | Team lead | South |
| `lead.dario` | Dario Penhale | Team lead | South |
| `legal.fenna` | Fenna Oduya | Legal officer | |
| `legal.hugo` | Hugo Lanthier | Legal officer | |
| `contact.oliver` | Oliver Strand | Business contact | E-001, E-004 |
| `contact.petra` | Petra Yilmaz | Business contact | E-002, E-003, E-006 |
| `contact.quinn` | Quinn Abara | Business contact | none: this user has no data at all |
| `auditor.selma` | Selma Roth | Auditor | |
| `auditor.viktor` | Viktor Lund | Auditor | |
| `admin.wanda` | Wanda Teague | Administrator | |
| `admin.zeno` | Zeno Falk | Administrator | |

## Demo data

Everything below exists after a fresh start, and nothing else. Demo records are loaded as they are: the rules for making records (dates in the past, deadlines, calculated amounts) are not applied to them, and what the tables do not mention is empty.

**Dates.** *T* is the day the demo data is loaded, T-3 is three calendar days earlier. *W0* is T if T is a working day, else the last working day before T. *W-3* is the third working day before W0, *W+3* the third working day after W0 (BR-01).

**Districts:** North, South.

**Holidays:** 15 July of the year of T and 15 July of the next year, both named Harrowmere Day.

**Settings:** base URL `http://localhost:9090`; automatic synchronisation **off**; rates Critical 400, Major 150, Minor 45; second-approval threshold 1000.

**Establishments** (address: any invented one):

| Code | Name | District | Type | Risk class | Size | Current rating | Next due date |
|---|---|---|---|---|---|---|---|
| E-001 | Golden Ladle Bistro | North | Restaurant | High | Small | none | T-5 |
| E-002 | Harbour Fish Market | North | Shop | High | Medium | D | T+20 |
| E-003 | Mill Lane Bakery | North | Bakery | Low | Small | A | T+240 |
| E-004 | Sunny Days Nursery Kitchen | South | Institution kitchen | High | Medium | none | T+2 |
| E-005 | Station Kiosk | South | Shop | Low | Small | B | T+60 |
| E-006 | Grand Regent Hotel | South | Hotel | High | Large | D | T-30 |
| E-007 | Corner Deli | North | Shop | Normal | Small | none | T+10 |

The next due dates are chosen for the demo and do not follow BR-22.

**Contact links:** as in the table of users.

**Checklist versions.** Version 1: Retired, holds Q1 to Q6. Version 2: Active, holds Q1 to Q8, activated by `admin.zeno`. Version 3: Draft, holds Q1 to Q9, last changed by `admin.wanda`.

| Code | Text | Severity | Points |
|---|---|---|---|
| Q1 | Chilled food is kept at a safe temperature | Critical | 20 |
| Q2 | Raw and cooked food are kept apart | Critical | 20 |
| Q3 | Hand-washing places have soap and towels | Major | 10 |
| Q4 | Work surfaces are clean | Major | 10 |
| Q5 | Pest control is recorded | Major | 10 |
| Q6 | Products carry date labels | Minor | 5 |
| Q7 | Staff training is recorded | Minor | 5 |
| Q8 | Waste bins are closed | Minor | 3 |
| Q9 | The allergen list is available | Major | 10 |

**Inspections.** "NC" lists the Non-compliant answers (remark: `Seen during the visit`); all other answers are Compliant. For these the planned date is the same as the inspection date. Checklist score and final score are equal.

| No. | Establishment | Type | Version | State | Inspector | Inspection date | NC | Final score | Rating | Approved |
|---|---|---|---|---|---|---|---|---|---|---|
| I-0001 | E-002 | Routine | 1 | Closed | `inspector.ravi` | T-400 | Q1 | 73.3 | C | `lead.amara`, T-395 |
| I-0002 | E-003 | Routine | 1 | Closed | `inspector.elke` | T-300 | none | 100.0 | A | `lead.amara`, T-298 |
| I-0003 | E-003 | Routine | 2 | Closed | `inspector.elke` | T-120 | none | 100.0 | A | `lead.amara`, T-118 |
| I-0004 | E-002 | Routine | 2 | Approved | `inspector.ravi` | T-20 | Q1, Q3, Q4, Q6 | 45.8 | D | `lead.amara`, T-18 |
| I-0007 | E-004 | Routine | 2 | Submitted | `inspector.tomas` | T-1 | Q5 | 88.0 | B | |
| I-0009 | E-005 | Routine | 2 | Approved | `inspector.tomas` | T-30 | Q5, Q7 | 81.9 | B | `lead.celia`, T-28 |
| I-0010 | E-006 | Routine | 2 | Approved | `inspector.tomas` | T-60 | Q1, Q2, Q3 | 39.8 | D | `lead.celia`, T-58 |

Not submitted yet:

| No. | Establishment | Type | State | Inspector | Dates |
|---|---|---|---|---|---|
| I-0005 | E-002 | Follow-up | Planned | none | planned W+3 |
| I-0006 | E-001 | Routine | Planned | `inspector.ravi` | planned W0 |
| I-0008 | E-006 | Follow-up | In progress, version 2, no answers yet | `inspector.tomas` | planned T-7, inspection date T-7 |

**Samples:**

| No. | Inspection | Product | Test | Taken at | State |
|---|---|---|---|---|---|
| S-0001 | I-0007 | Rice pudding | SALMONELLA | T-1, 10:00 | Completed, PASS, measured 0.0, limit 0.0, unit cfu/25g; request id `demo-request-S-0001`, laboratory reference `LAB-DEMO-1`, 1 attempt, handed in T-1 |
| S-0002 | I-0008 | Smoked salmon | LISTERIA | T-7, 11:00 | Sent; request id `demo-request-S-0002`, laboratory reference `LAB-00001`, 1 attempt, handed in T-7. The mock knows this sample from its start |

The last processed sequence is 0. The laboratory log is empty.

**Corrective actions** (description: the text of the question):

| No. | Inspection | Question, severity | Deadline | State |
|---|---|---|---|---|
| A-0001 | I-0001 | Q1, Critical | T-390 | Verified |
| A-0002 | I-0004 | Q1, Critical | W-4 | Overdue |
| A-0003 | I-0004 | Q3, Major | W-1 | Open |
| A-0004 | I-0004 | Q4, Major | W+2 | Reported, note `Surfaces replaced` |
| A-0005 | I-0004 | Q6, Minor | W+5 | Open |
| A-0006 | I-0009 | Q5, Major | W-2 | Overdue |
| A-0007 | I-0009 | Q7, Minor | W-2 | Overdue |
| A-0008 | I-0010 | Q1, Critical | W-30 | Overdue |
| A-0009 | I-0010 | Q2, Critical | W-30 | Overdue |
| A-0010 | I-0010 | Q3, Major | W-30 | Overdue |

**Extension request:** for A-0003, requested deadline W+4, reason `Supplier delivers late`, Pending.

**Penalties.** The amounts stand as given and are not calculated again. Adjustment 0 for all.

| No. | Inspection | State | Amount | Proposed by | Approved by | Final approval | Due date | Settled on |
|---|---|---|---|---|---|---|---|---|
| P-0001 | I-0001 | Settled | 600 (B 400, F 1.5, no repeat, n 0) | `legal.fenna` | `legal.hugo` | T-380 | T-350 | T-360 |
| P-0002 | I-0009 | Proposed | 203 (B 195, F 1.0, no repeat, n 2) | `legal.fenna` | | | | |
| P-0003 | I-0010 | Approved | 2437 (B 950, F 2.25, no repeat, n 7) | `legal.fenna` | `legal.hugo`, then `lead.dario` | T-31 | T-1 | |

Motivation of all three: `Actions were not carried out in time`. Amount due equals the amount for P-0001 and P-0003.

**Active conflicts of interest:**

| User | Establishment | Reason | Since |
|---|---|---|---|
| `inspector.elke` | E-001 | Partner works there | T-60 |
| `lead.bjorn` | E-003 | Owner is a relative | T-90 |
| `legal.hugo` | E-006 | Former employer | T-10 |

**Audit trail:** after loading it holds at most one line, by `system`, that says that demo data was loaded.

## Making time pass

Nothing needs days of waiting:

- **Run daily processing** (BR-40) lets an administrator give a processing date up to 60 days ahead: deadlines, late penalties and planning react as if it were that day.
- With the demo data as loaded, a run with today's date changes A-0003, its extension request and P-0003, and plans one inspection for E-007.
- **Synchronise with laboratory** (BR-32) replaces waiting for the 10-minute rhythm; the automatic rhythm is off in the demo data.
- `POST /control/complete` of the mock finishes a sample at once.

## The laboratory service

The app talks to the laboratory over HTTP. The contract is in `mock/README.md`. The app finds the service through one setting, the laboratory base URL (BR-27), with the first value `http://localhost:9090`.

- The reviewer starts the mock: `python3 sources/mock/lablink_mock.py`. `run/start.sh` does not start it, does not wait for it, and prints `READY` without it.
- The mock forgets everything when it is restarted. After a fresh start of the app, restart or reset the mock too, so that both begin at the same point.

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
