# Stage 6 close

Counts of the newest run of each test on the release of app commit 5b482ca. The journeys ran on the package of 9cf852f, which differs in one theme rule; restart and everything after it ran on the package of 5b482ca. T-132 was red once in that long run and passed on a fresh start; the judge saw the same (docs/judge, J-08, open). Package `fernwater.zip`, sha256 d62d402ceacd….

journey 49/49 · restart 1/1 · limit 2/2 · race 1/1 · empty 1/1 · paging 1/1
journey-proof: 55 of 55 planned tests PASS, each requirement as every actor with its positive control: T-01, T-02, T-03, T-04, T-06, T-07, T-08, T-11, T-12, T-13, T-14, T-15, T-16, T-17, T-18, T-19, T-41, T-42, T-43, T-44, T-45, T-46, T-51, T-52, T-61, T-62, T-63, T-64, T-71, T-72, T-73, T-74, T-75, T-76, T-81, T-82, T-83, T-84, T-91, T-92, T-93, T-101, T-102, T-103, T-104, T-111, T-112, T-121, T-122, T-131, T-132, T-133, T-134, T-135, T-136; steps in tests/results.jsonl, report in reports/test-report.html
security-is-not-a-later-script: 89 of 89 entities checked with role-matrix and access-view (docs/progress/security-check.txt); 13 have no grant on purpose (reached by microflows only); of the persistent entities a user can write 2, both uploads of his own (Weblogs.OpmlFile, Entries.UploadFile); requests of an administrator and an Author sent again by a Limited member and a visitor are refused (F-3)
app-rule 1: PASS T-133: same handle, same title, one waiting comment approved twice, three rounds each; and the invitation race and three invariants of the integrity pack (docs/progress/integrity.txt)
app-rule 8: PASS the app has no constant and no demo user in the model; demo accounts are made only when the start script gives DEMO_PW; the current password stands in no commit of app/ (git grep over all commits, 0 hits); F-9: no built-in administrator with a known password
app-rule 9: PASS every filter and sort attribute of the list pages has an index, table in docs/progress/app-rule-9.md; not indexed on purpose: the text search inside title and text, and Name and Active of System.User
final-unhappy: 10 of 10 cases, 0 defects, package fernwater.zip
pre-judge: works 11 of 11, ui 13 of 13, testing 4 of 4, 0 P1, commit 5b482ca
