# Reading and commenting

Anyone reads the weblogs, searches them and leaves a comment, without an account.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Weblog | name, handle, tagline, entries per page, comment rules | Admin |
| Entry | title, text, state, publication time, tags | see Writing |
| Comment | name, e-mail, web address, text, state, notify, host address | the reader once; then moderators |
| Hit count | visits of today per weblog | the app; Admin resets it |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Public home | Yes | Yes | Yes | Yes | Yes |
| Weblog home | Yes | Yes | Yes | Yes | Yes |
| Entry page | Yes | Yes | Yes | Yes | Yes |
| Search results | Yes | Yes | Yes | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Public home | Yes. pinned entries, 25 newest, weblogs, hot weblogs, search | — |
| Weblog home | Yes. paging, category and tag filter, tag counts, blogroll | — |
| Entry page | Yes. own address with handle and anchor; "not found" tells nothing about a draft | — |
| Comments | Yes. sum question, banned words, links and length checks, moderation, closing after a number of days | — |
| Search | Yes. whole words, all must occur, title, text and approved comments | — |
| Themes on the public pages | — | One fixed design, by scope |
| Previous and next links on an entry | — | Optional in the scope |
| A second page on the public home | — | Optional in the scope |

## 4. Open questions

| Question | Owner |
|---|---|
| Should comment texts be kept when a weblog is removed? | Product owner |
| Is a sum question enough against spam on a public server? | Security officer |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Previous and next entry links | S |
| Load test of search with many entries: it reads every published entry | M |
| Page titles and descriptions for search engines | M |
