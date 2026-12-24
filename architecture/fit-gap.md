# Fit-gap

Marketplace review: every capability looked up in `marketplace-catalogue.md` on 2026-12-24. Nobody can download packages in this run, and the run contract allows no other software.

| Capability | Mendix approach | Verdict | Why |
|---|---|---|---|
| Sign-in, roles, row access | System.User, user roles, entity access with XPath | Native | BR-03, BR-04, BR-06 |
| Lists with search and filter | Data grid 2 of the blank app | Native | SC-03, SC-05, SC-11, SC-12, SC-15 |
| Working days, score, penalty amount | microflows | Build | small, tested with testflows |
| Laboratory calls | Java action with a hard 5-second deadline, tolerant reading per event | Build | BR-29 counts the whole answer; Mendix REST time limits count per read, and an import mapping rejects the whole answer when one event is wrong (BR-33) |
| Approval of inspections and penalties | state in the entity, microflows | Build | four state tables with row conditions; a workflow engine would keep a second state beside the audited one. No workflow |
| Daily processing, 10-minute synchronisation | scheduled events | Native | BR-32, BR-40 |
| CSV export | Marketplace: CSV module — not taken; a microflow builds the text, a small Java action stores it in a FileDocument | Build | 13 fixed columns with own quoting rules (BR-47) |
| Audit trail | own entity written in the same transaction | Build | Marketplace: AuditTrail — not taken, event names and record numbers are fixed by BR-48 |
| Demo users with DEMO_PW | after-startup microflow, Java action reads the environment | Build | no password in the model or in a file |
