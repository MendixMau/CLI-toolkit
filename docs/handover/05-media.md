# Media files

Authors keep pictures and other files for their weblog.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Media directory | name | Author, Admin |
| Media file | the file, name, description, copyright, tags, gallery mark, size, picture size, thumbnail | Author, Admin |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Media files, upload, edit | No | No | Yes | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Upload | Yes. one file at a time, repeated; type, size and space limits from the server settings | — |
| Directories | Yes. create, delete, move files | — |
| Search | Yes. name, tags, type and size, 10 per page | — |
| Public address of a file | — | Not needed by the scope, so an entry cannot show a stored picture |
| Five files in one go | — | One at a time, which the scope allows |

## 4. Open questions

| Question | Owner |
|---|---|
| Must stored pictures be shown in entries? | Product owner |
| Is a virus scan needed? | Security officer |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Several files in one go | M |
| Public address for pictures | M |
| Virus scan | L |
