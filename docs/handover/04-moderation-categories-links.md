# Comments, categories and blogroll

Authors moderate comments and keep categories. Admins keep the links beside the weblog.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Comment | state: pending, approved, disapproved, spam | Author, Admin; Site admin on all weblogs |
| Category | name, description, image address, position | Author, Admin |
| Bookmark folder and bookmark | name, address, description, image and feed address | Admin |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Comments | No | No | Yes | Yes | Yes |
| Categories | No | No | Yes | Yes | Yes |
| Blogroll, import | No | No | No | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Comments | Yes. one action per comment, edit the text, filter, 30 per page | — |
| Categories | Yes. removing one in use moves its entries | — |
| Blogroll | Yes. folders, move and delete selected links, OPML import | — |
| Actions on all comments of a page at once | — | The scope asks for one action per comment |

## 4. Open questions

| Question | Owner |
|---|---|
| How long are e-mail and host addresses of commenters kept? | Data protection officer |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Actions on several comments at once | S |
| Order links and categories by hand | S |
