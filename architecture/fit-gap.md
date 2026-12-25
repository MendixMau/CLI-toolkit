# Fit-gap

Marketplace review done against `marketplace-catalogue.md`, 2026-12-25. Nothing is bought: no capability needs a module the blank app does not carry.

| Source capability | Mendix approach | Verdict | Reason |
|---|---|---|---|
| Roles, sign-in, row access (BR-03 to 06) | module and user roles, entity access with XPath | **Config** | platform security |
| Lists with search and filters (SC-03, 05, 11, 12, 15) | Data Grid 2 with text and dropdown filters | **Native** | ships with the app |
| State changes (section 5) | microflows with a lock and a fresh read | **Build** | rules are specific to this app; a workflow would keep a second state beside the record |
| Working days, score, penalty amount | microflows with Decimal | **Build** | BR-01, 02, 17, 36 |
| Laboratory link | Call REST, JSON structures, import mappings | **Native** | contract in mock/README.md |
| Outcome stored before and after a slow call | Java action that ends the running transaction | **Build** | Marketplace: Community Commons not used because it needs a manual download and brings about 100 unused actions for one call |
| Daily processing, 10-minute rhythm | scheduled events | **Native** | BR-32, 40 |
| CSV export | microflow builds the text, a Java action writes it into a file document | **Build** | Marketplace: Community Commons (StringToFile) not used because it needs a manual download; Excel Exporter writes no CSV |
| Dashboard | figures and state bars built from standard widgets | **Native** | Marketplace: Charts not used because BR-45 asks for numbers, not series |
| Audit trail | one entity written by one microflow | **Build** | BR-48 fixes the exact lines |
| Demo data and users | after-startup microflow, password from the environment | **Build** | README run contract |
