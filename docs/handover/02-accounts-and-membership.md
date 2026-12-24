# Accounts and membership

People register, keep a profile, create a weblog and invite others.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Account | user name, names, e-mail, locale, time zone, state, activation code | its owner; Site admin |
| Weblog permission | right on a weblog, pending or not | Admin; the member (accept, decline, resign) |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Register, activate | Yes | Yes | Yes | Yes | Yes |
| Main menu, profile, new weblog | No | Yes | Yes | Yes | Yes |
| Resign | No | Yes | Yes | Yes | Yes |
| Members, invite | No | No | No | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Registration | Yes. user name check without regard to case, optional activation by code | — |
| Profile | Yes. names, e-mail, locale, time zone, password | — |
| New weblog | Yes. with categories, blogroll folder, media directory and automatic pings | — |
| Membership | Yes. invite, accept, decline, change, remove, resign; the only Admin cannot leave | — |
| Forgotten password | — | The source has none; an administrator sets a new one |
| Password rules | — | Only "not empty", as the scope says |

## 4. Open questions

| Question | Owner |
|---|---|
| Which password rule applies on a real server? | Security officer |
| Who may see the user list when inviting? Now every Admin of a weblog, as in the source | Data protection officer |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Single sign-on | L |
| Password reset by mail | M |
| Password rule of the company | S |
