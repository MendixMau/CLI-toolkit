# Test plan

One journey per use case, run as every actor it names. Unhappy cases across the app are the one final pass (unhappy-path-testing.md). Run all: `node bin/journeys-run.js --module all`.

| Id | Module | Kind | Run | Requirement | Actors | Positive control |
|---|---|---|---|---|---|---|
| T-01 | Platform | journey |  | F001-UC001 Register and activate an account: F001/useCases/0/acceptanceCriteria/0, F001/useCases/0/acceptanceCriteria/1, F001/useCases/0/acceptanceCriteria/2, F001/useCases/0/acceptanceCriteria/3 | Reader without account | a correct account signs in in the same run |
| T-02 | Platform | journey |  | F001-UC002 Sign in and sign out: F001/useCases/1/acceptanceCriteria/0, F001/useCases/1/acceptanceCriteria/1 | Reader without account, Signed-in user | a correct account signs in in the same run |
| T-03 | Platform | journey |  | F001-UC003 Change my own profile: F001/useCases/2/acceptanceCriteria/0, F001/useCases/2/acceptanceCriteria/1 | Signed-in user | a correct account signs in in the same run |
| T-04 | Platform | journey |  | F001-UC004 Administer users: F001/useCases/3/acceptanceCriteria/0, F001/useCases/3/acceptanceCriteria/1, F001/useCases/3/acceptanceCriteria/2, F001/useCases/3/acceptanceCriteria/3, F001/useCases/3/acceptanceCriteria/4, F001/useCases/3/acceptanceCriteria/5 | Site administrator | a correct account signs in in the same run |
| T-06 | Platform | journey |  | F002-UC001 Change the server settings: F002/useCases/0/acceptanceCriteria/0, F002/useCases/0/acceptanceCriteria/1 | Site administrator | the administrator sees the changed value on the page it steers |
| T-07 | Reader | journey |  | F002-UC002 Run the scheduled tasks: F002/useCases/1/acceptanceCriteria/0, F002/useCases/1/acceptanceCriteria/1, F002/useCases/1/acceptanceCriteria/2, F002/useCases/1/acceptanceCriteria/3 | Site administrator | the administrator sees the changed value on the page it steers |
| T-08 | Platform | journey |  | F002-UC003 Read what would be sent: F002/useCases/2/acceptanceCriteria/0 | Site administrator | the administrator sees the changed value on the page it steers |
| T-11 | Weblogs | journey |  | F003-UC001 Use the main menu: F003/useCases/0/acceptanceCriteria/0, F003/useCases/0/acceptanceCriteria/1 | Signed-in user | an Admin of the weblog can do it in the same run |
| T-12 | Weblogs | journey |  | F003-UC002 Create a weblog: F003/useCases/1/acceptanceCriteria/0, F003/useCases/1/acceptanceCriteria/1, F003/useCases/1/acceptanceCriteria/2 | Signed-in user | an Admin of the weblog can do it in the same run |
| T-13 | Weblogs | journey |  | F003-UC003 Change the weblog settings: F003/useCases/2/acceptanceCriteria/0, F003/useCases/2/acceptanceCriteria/1, F003/useCases/2/acceptanceCriteria/2, F003/useCases/2/acceptanceCriteria/3 | Weblog admin | an Admin of the weblog can do it in the same run |
| T-14 | Weblogs | journey |  | F003-UC004 Remove a weblog: F003/useCases/3/acceptanceCriteria/0 | Weblog admin | an Admin of the weblog can do it in the same run |
| T-15 | Weblogs | journey |  | F003-UC005 Manage members: F003/useCases/4/acceptanceCriteria/0, F003/useCases/4/acceptanceCriteria/1 | Weblog admin | an Admin of the weblog can do it in the same run |
| T-16 | Weblogs | journey |  | F003-UC006 Invite a user: F003/useCases/5/acceptanceCriteria/0 | Weblog admin | an Admin of the weblog can do it in the same run |
| T-17 | Weblogs | journey |  | F003-UC007 Resign from a weblog: F003/useCases/6/acceptanceCriteria/0 | Weblog member | an Admin of the weblog can do it in the same run |
| T-18 | Weblogs | journey |  | F003-UC008 Reset the hit count: F003/useCases/7/acceptanceCriteria/0 | Weblog admin | an Admin of the weblog can do it in the same run |
| T-19 | Weblogs | journey |  | F003-UC009 Keep weblog screens closed for others: F003/useCases/8/acceptanceCriteria/0 | Signed-in user | an Admin of the weblog can do it in the same run |
| T-41 | Entries | journey |  | F004-UC001 Write an entry: F004/useCases/0/acceptanceCriteria/0, F004/useCases/0/acceptanceCriteria/1, F004/useCases/0/acceptanceCriteria/2, F004/useCases/0/acceptanceCriteria/3, F004/useCases/0/acceptanceCriteria/4, F004/useCases/0/acceptanceCriteria/5, F004/useCases/0/acceptanceCriteria/6, F004/useCases/0/acceptanceCriteria/7 | Weblog admin, Author, Limited member | an Author can do what the Limited member is refused |
| T-42 | Entries | journey |  | F004-UC002 Submit for review: F004/useCases/1/acceptanceCriteria/0, F004/useCases/1/acceptanceCriteria/1 | Limited member | an Author can do what the Limited member is refused |
| T-43 | Entries | journey |  | F004-UC003 Work from the side lists: F004/useCases/2/acceptanceCriteria/0 | Weblog admin, Author, Limited member | an Author can do what the Limited member is refused |
| T-44 | Entries | journey |  | F004-UC004 Queue pings on publishing: F004/useCases/3/acceptanceCriteria/0 | Author | an Author can do what the Limited member is refused |
| T-45 | Entries | journey |  | F004-UC005 Delete an entry: F004/useCases/4/acceptanceCriteria/0 | Weblog admin, Author, Limited member | an Author can do what the Limited member is refused |
| T-46 | Entries | journey |  | F004-UC006 Find entries: F004/useCases/5/acceptanceCriteria/0, F004/useCases/5/acceptanceCriteria/1 | Weblog admin, Author | an Author can do what the Limited member is refused |
| T-51 | Entries | journey |  | F005-UC001 Maintain categories: F005/useCases/0/acceptanceCriteria/0, F005/useCases/0/acceptanceCriteria/1 | Weblog admin, Author | the allowed role does the same action in the same run |
| T-52 | Entries | journey |  | F005-UC002 Remove a category: F005/useCases/1/acceptanceCriteria/0, F005/useCases/1/acceptanceCriteria/1 | Weblog admin, Author | the allowed role does the same action in the same run |
| T-61 | Reader | journey |  | F006-UC001 Post a comment: F006/useCases/0/acceptanceCriteria/0, F006/useCases/0/acceptanceCriteria/1, F006/useCases/0/acceptanceCriteria/2, F006/useCases/0/acceptanceCriteria/3, F006/useCases/0/acceptanceCriteria/4, F006/useCases/0/acceptanceCriteria/5 | Reader without account | a clean comment is stored in the same run |
| T-62 | Entries | journey |  | F006-UC002 Send comment mails: F006/useCases/1/acceptanceCriteria/0, F006/useCases/1/acceptanceCriteria/1 | System | a clean comment is stored in the same run |
| T-63 | Entries | journey |  | F006-UC003 Moderate comments of a weblog: F006/useCases/2/acceptanceCriteria/0, F006/useCases/2/acceptanceCriteria/1, F006/useCases/2/acceptanceCriteria/2, F006/useCases/2/acceptanceCriteria/3 | Weblog admin, Author | a clean comment is stored in the same run |
| T-64 | Entries | journey |  | F006-UC004 Moderate comments of the site: F006/useCases/3/acceptanceCriteria/0 | Site administrator | a clean comment is stored in the same run |
| T-71 | Reader | journey |  | F007-UC001 Read the public home: F007/useCases/0/acceptanceCriteria/0, F007/useCases/0/acceptanceCriteria/1, F007/useCases/0/acceptanceCriteria/2 | Reader without account | the published entry H1 opens for the same reader |
| T-72 | Reader | journey |  | F007-UC002 Read a weblog: F007/useCases/1/acceptanceCriteria/0, F007/useCases/1/acceptanceCriteria/1, F007/useCases/1/acceptanceCriteria/2, F007/useCases/1/acceptanceCriteria/3 | Reader without account | the published entry H1 opens for the same reader |
| T-73 | Reader | journey |  | F007-UC003 Read an entry: F007/useCases/2/acceptanceCriteria/0, F007/useCases/2/acceptanceCriteria/1, F007/useCases/2/acceptanceCriteria/2 | Reader without account | the published entry H1 opens for the same reader |
| T-74 | Reader | journey |  | F007-UC004 Search: F007/useCases/3/acceptanceCriteria/0 | Reader without account | the published entry H1 opens for the same reader |
| T-75 | Reader | journey |  | F007-UC005 Count hits: F007/useCases/4/acceptanceCriteria/0 | System | the published entry H1 opens for the same reader |
| T-76 | Reader | journey |  | F007-UC006 Read on a phone: F007/useCases/5/acceptanceCriteria/0 | Reader without account | the published entry H1 opens for the same reader |
| T-81 | Entries | journey |  | F008-UC001 Browse and search media files: F008/useCases/0/acceptanceCriteria/0, F008/useCases/0/acceptanceCriteria/1 | Weblog admin, Author | the allowed role does the same action in the same run |
| T-82 | Entries | journey |  | F008-UC002 Maintain folders: F008/useCases/1/acceptanceCriteria/0 | Weblog admin, Author | the allowed role does the same action in the same run |
| T-83 | Entries | journey |  | F008-UC003 Upload files: F008/useCases/2/acceptanceCriteria/0, F008/useCases/2/acceptanceCriteria/1 | Weblog admin, Author | the allowed role does the same action in the same run |
| T-84 | Entries | journey |  | F008-UC004 Edit, move and delete files: F008/useCases/3/acceptanceCriteria/0, F008/useCases/3/acceptanceCriteria/1 | Weblog admin, Author | the allowed role does the same action in the same run |
| T-91 | Weblogs | journey |  | F009-UC001 Maintain blogrolls: F009/useCases/0/acceptanceCriteria/0 | Weblog admin | the allowed role does the same action in the same run |
| T-92 | Weblogs | journey |  | F009-UC002 Maintain links: F009/useCases/1/acceptanceCriteria/0, F009/useCases/1/acceptanceCriteria/1 | Weblog admin | the allowed role does the same action in the same run |
| T-93 | Weblogs | journey |  | F009-UC003 Import OPML: F009/useCases/2/acceptanceCriteria/0 | Weblog admin | the allowed role does the same action in the same run |
| T-101 | Weblogs | journey |  | F010-UC001 Choose a theme: F010/useCases/0/acceptanceCriteria/0, F010/useCases/0/acceptanceCriteria/1 | Weblog admin | the allowed role does the same action in the same run |
| T-102 | Weblogs | journey |  | F010-UC002 Edit the stylesheet: F010/useCases/1/acceptanceCriteria/0 | Weblog admin | the allowed role does the same action in the same run |
| T-103 | Weblogs | journey |  | F010-UC003 Maintain templates: F010/useCases/2/acceptanceCriteria/0, F010/useCases/2/acceptanceCriteria/1, F010/useCases/2/acceptanceCriteria/2 | Weblog admin | the allowed role does the same action in the same run |
| T-104 | Weblogs | journey |  | F010-UC004 Switch custom themes off: F010/useCases/3/acceptanceCriteria/0 | Site administrator | the allowed role does the same action in the same run |
| T-111 | Weblogs | journey |  | F011-UC001 Set up pings of a weblog: F011/useCases/0/acceptanceCriteria/0, F011/useCases/0/acceptanceCriteria/1 | Weblog admin | the allowed role does the same action in the same run |
| T-112 | Weblogs | journey |  | F011-UC002 Administer ping targets: F011/useCases/1/acceptanceCriteria/0, F011/useCases/1/acceptanceCriteria/1 | Site administrator | the allowed role does the same action in the same run |
| T-121 | Planet | journey |  | F012-UC001 Administer groups: F012/useCases/0/acceptanceCriteria/0, F012/useCases/0/acceptanceCriteria/1 | Site administrator | the allowed role does the same action in the same run |
| T-122 | Planet | journey |  | F012-UC002 Administer subscriptions: F012/useCases/1/acceptanceCriteria/0 | Site administrator | the allowed role does the same action in the same run |
| T-131 | DemoData | restart | `bash tests/restart.sh` | F013-UC001 Start with the demo data: F013/useCases/0/acceptanceCriteria/0, F013/useCases/0/acceptanceCriteria/1, F013/useCases/0/acceptanceCriteria/2 | Operator | the allowed role does the same action in the same run |
| T-132 | Platform | limit | `node tests/seats.js` | More browsers than the 6 sessions of a runtime without licence; sources/README.md run contract, NFR availability | Reader without account, Signed-in user | the first signed-in page still works at the end |
| T-133 | Weblogs | race | `node tests/unhappy.js T-133` | App rule 1: F003/useCases/1/acceptanceCriteria/1, F004/useCases/0/acceptanceCriteria/4, F006/useCases/1/acceptanceCriteria/1 | Site administrator (two at once) | one of the two gets it each time |
| T-134 | Platform, Weblogs, Entries, Reader, Planet | empty | `node tests/empty.js` | Must-haves 2, 10 and 11: F003/useCases/0/acceptanceCriteria/0, F004/useCases/5/acceptanceCriteria/0, F007/useCases/3/acceptanceCriteria/0 | New user, Reader without account, Site administrator | the same lists with demo data are filled (docs/progress/demo-coverage.txt) |
| T-135 | Entries, Reader | paging | `node tests/paging.js` | Lists longer than one page: F004/useCases/5/acceptanceCriteria/0, F006/useCases/2/acceptanceCriteria/0, F007/useCases/0/acceptanceCriteria/0, F008/useCases/0/acceptanceCriteria/0 | Site administrator, Reader without account | no Newer on the first page, no Older on the last |
| T-136 | Platform | limit | `node tests/signin.js 40` | Signing in at different speeds always ends on the main menu: F001/useCases/1/acceptanceCriteria/1 | Four editors through the Sign in button | the count of sign-ins that stayed is printed |
| T-137 | Platform, Weblogs, Entries | access | `node tests/access.js` | No data beyond the role, by record id, by file address and in normal use: MIGRATION-SCOPE 1.5 and 5.9, F003/useCases/8/acceptanceCriteria/0 | Limited member of two weblogs, Author, invited user, member of another weblog, Reader without account | the Admin of the weblog gets the same file and records in the same run |
| T-138 | Platform, Entries, Reader | words | `node tests/words.js` | Empty lists name what is missing, the side menu marks the right place, a refused page explains itself: F007/useCases/1/acceptanceCriteria/0, F004/useCases/0/acceptanceCriteria/0, F001/useCases/1/acceptanceCriteria/0 | Site administrator, Weblog admin, Reader without account | a visitor sees the sign-in page without the note |

## App rules

| Rule | Where proved |
|---|---|
| 1 state-change guard | T-42 and T-63: a second approve, publish or accept on a changed record answers with a sentence |
| 2 one open request | T-16: a second invitation is refused |
| 3 action matrix | T-19, T-42, T-64 |
| 4 offline | N/A, the app does not work offline and the brief does not ask for it |
| 5 calendar | N/A, no calendar; publication times over month and year ends in T-41 |
| 6 backend down | N/A, no outgoing call |
| 7 platform first | docs/progress/DECISIONS.md lists every Java action |
| 8 demo users behind a flag | T-131: without DEMO_PW no demo account exists |
| 9 indexes | module review |
| 10 acting user from the session | module review, T-19 |

<!-- plan-render:test-stubs BEGIN (bin/plan-render.sh; generated, edits inside are overwritten) -->
### Use cases with no test (generated)

All 50 BRD use cases are named by a test row.
<!-- plan-render:test-stubs END -->
