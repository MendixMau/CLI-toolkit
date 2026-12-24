# Writing entries

Members write, schedule and publish. Limited members hand in for review.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Entry | title, text, summary, category, tags, state, publication time, days for comments | Author, Admin; Limited only drafts and pending ones |
| Tag | name, per entry | with the entry |
| Ping in the queue | weblog and target | the app |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Entry editor | No | Yes | Yes | Yes | Yes |
| Entries | No | No | Yes | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| States | Yes. draft, pending, scheduled, published; scheduled ones are published within a minute | — |
| Times | Yes. typed and shown in the time zone of the weblog | — |
| Side lists | Yes. drafts, pending, scheduled, published, 20 each as in the source | — |
| Finding entries | Yes. category, tags, text, state, dates, sorting, 30 per page | — |
| Text editor with buttons | — | The text is HTML, as in the source; no rich text widget is installed |
| Warning when leaving with unsaved text | — | Not in the scope |

## 4. Open questions

| Question | Owner |
|---|---|
| Do writers need a rich text editor? | Product owner |
| Which HTML may an entry hold? Now scripts are taken out when it is shown | Security officer |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Rich text editor | M |
| Autosave of drafts | M |
| Insert a picture from the media files | M |
