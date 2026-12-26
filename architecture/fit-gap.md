# SafePlate: fit-gap

2026-12-26. 16 capabilities: Native 7, Config 2, Buy 0, Build 7, Workaround 0, Gap 0. No gap is left open.

| Source capability | Mendix approach | Verdict | Reason |
|---|---|---|---|
| Sign-in, one role per user (SPEC §2) | System users and six user roles; sign-in page in the theme | Native | platform security |
| Rows per role, district and conflict (BR-03, BR-04, BR-06) | Entity access with XPath on every entity | Native | out of reach by address as well as by page |
| Working days and holidays (BR-01) | Core microflows over the holiday list | Build | Marketplace: community-commons not used because its date utilities know no holiday list; the rule is ten lines |
| Numbering per kind (SPEC §3) | NumberSeries under the write lock | Build | an autonumber is one sequence and cannot take over demo numbers |
| State tables (SPEC §5) | Enumerations and guarded microflows | Native | workflow engine rejected: events are buttons, not tasks in an inbox |
| Checklist on a tablet (BR-15, BR-16) | List view with three large answer buttons per question, saved at once | Config | no widget from the Marketplace needed |
| Score, rating, penalty formula (BR-17, 18, 36) | Microflows on Decimal, rounded once | Native | Mendix round() is half up for positive numbers |
| Laboratory calls (BR-27 to BR-34) | Call REST in microflows, results read in one Java action | Build | Marketplace: rest-services not used because the answer must be read leniently, one bad event may not stop the rest; an import mapping refuses the whole message |
| Automatic synchronisation and daily run (BR-32, BR-40) | Scheduled events | Native | UTC time |
| Dashboard figures (BR-45) | A microflow with entity access applied fills one object; tiles and small tables | Native | Marketplace: charts not used because the figures are counts per state, read as numbers |
| CSV export (BR-46, BR-47) | A microflow builds the lines, one Java action writes the file, download | Build | Marketplace: csv not used because it needs a package that cannot be fetched without an access token, and BR-47 asks for its own quoting |
| Audit trail (BR-48, BR-49) | Own entity, one microflow, no write access for anyone | Build | Marketplace: audit-trail not used because it logs attribute changes, the rule asks for one line per named event |
| Stale data and double clicks (BR-50, BR-51) | Write lock, second read, revision on forms | Build | optimistic locking alone refuses the second click with a platform error instead of a sentence |
| Demo data (README) | A seed microflow at start-up, only on an empty database, behind a setting | Build | no import file needed |
| Search, filter, paging in lists | Data grid 2 with column filters | Native | shipped with Atlas |
| Phone, tablet, desktop | Responsive web pages on Atlas | Config | one theme file with the tokens of design/ds.css |
