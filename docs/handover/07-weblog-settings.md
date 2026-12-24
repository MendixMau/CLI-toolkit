# Settings, pings and maintenance

Admins set how their weblog works.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Weblog | name, tagline, icon, about, e-mail, entries per page, active, locale, time zone, comment rules, banned words | Admin |
| Automatic ping | weblog and target | Admin |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Settings, remove weblog | No | No | No | Yes | Yes |
| Pings, maintenance | No | No | No | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Settings | Yes. with the checks of the source, also for a banned words rule that cannot be read | — |
| Remove weblog | Yes. everything goes; the "would be sent" rows stay | — |
| Pings | Yes. automatic on or off, send now | — |
| Undo of removing a weblog | — | Not in the source |

## 4. Open questions

| Question | Owner |
|---|---|
| Should a removed weblog be recoverable for some days? | Product owner |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Recover a removed weblog | L |
