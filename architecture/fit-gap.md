# Fit-gap

Marketplace review: every capability looked up in `marketplace-catalogue.md` on 2026-12-26.

| Source capability | Mendix approach | Verdict | Open issue? |
|---|---|---|---|
| Rows per role and conflict of interest | Entity access with XPath | **Native** | - |
| Edit forms that keep typed values | Non-persistent form objects, popup pages | **Native** | - |
| Lists with search and filters | `Data Grid 2` (in the blank app) | **Native** | - |
| State tables | Status enumerations and microflows | **Build** | no workflow engine needed, see blueprint |
| Laboratory link | Java action with a hard 5 s total limit, JSON read in Java | **Build** | Marketplace: none listed for this contract. The Mendix CLI has no form for import mappings |
| Release the lock before the HTTP call | Java action that commits and starts a new transaction | **Build** | Marketplace: Community Commons not used because one 5-line action is needed and nothing may be downloaded by hand |
| CSV export | Microflow builds the text, Java action stores it as UTF-8 file | **Build** | Marketplace: Excel Exporter not used because BR-46 fixes a CSV format |
| Dashboard figures | Microflow data source, tiles and tables | **Native** | Marketplace: Charts not used because BR-45 asks for figures, not charts |
| Daily and 10-minute runs | Scheduled events | **Native** | - |
| Demo users | After-startup microflow, password from a constant | **Build** | no password in the model |
| Audit trail | Microflow SUB_Audit_Write, entity without write access | **Build** | the event words are fixed by BR-48 |
