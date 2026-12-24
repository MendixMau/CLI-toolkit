# Administration and tasks

Site administrators run the server.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Server setting | 20 settings of the source | Site admin |
| Account | see Accounts | Site admin |
| Ping target | name, address, automatic for new weblogs | Site admin |
| Planet group and subscription | title, handle, feed address | Site admin |
| Would be sent | each mail and ping the app would have sent | nobody |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Server settings, users, comments, ping targets | No | No | No | No | Yes |
| Planet, scheduled tasks, would be sent | No | No | No | No | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Settings | Yes. work at once; one wrong value and nothing is saved | — |
| Users | Yes. search, create, edit, enable, own administrator role stays | — |
| Tasks | Yes. publish scheduled entries, process the ping queue, reset hit counts | — |
| Would be sent | Yes. all mails and pings, newest first | — |
| Sending mail and pings | — | Rows only, by scope |
| Fetching feeds | — | Out of scope |
| Audit trail of changes by administrators | — | Not in the scope |

## 4. Open questions

| Question | Owner |
|---|---|
| Which mail server will be used? | IT operations |
| Who reviews what administrators change? | Security officer |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Send real mail | M |
| Send real pings | S |
| Audit trail | M |
| Licence for the runtime: without one about 6 sessions, and it stops after some hours | S |
