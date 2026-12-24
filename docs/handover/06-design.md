# Themes, stylesheet and templates

Admins choose a theme and keep the texts of their templates. Nothing is rendered from them.

## 1. Data

| Record | Holds | Who may change it |
|---|---|---|
| Shared theme and its templates | the two themes of the source, Basic and Gaurav | nobody |
| Template of a weblog | name, action, description, link, hidden, in navigation, text | Admin |

No stored record can be read or changed directly from the browser, except the content of a media file by those who may open it. Every screen shows a prepared copy, and every change goes through a server rule that checks the right again.

## 2. Roles by page

| Page | Visitor | Limited | Author | Admin | Site admin |
|---|---|---|---|---|---|
| Theme, stylesheet, templates | No | No | No | Yes | Yes |

Limited, Author and Admin are rights on one weblog. A site administrator passes every weblog check. "Yes" means only on weblogs where the right holds.

## 3. Built and not built

| Subject | Built | Not built |
|---|---|---|
| Sign-in | Demo users with one shared password from the environment | Real single sign-on: needs an identity provider, its address and a client registration |
| Theme | Yes. shared or custom, with import | — |
| Stylesheet | Yes. own copy, revert, delete | — |
| Templates | Yes. add, edit, delete; required ones stay | — |
| Rendering | — | Templates are only stored text, by scope |

## 4. Open questions

| Question | Owner |
|---|---|
| Is the template part still wanted, now that nothing uses the texts? | Product owner |

## 5. Backlog

Sizes: S up to a day, M up to three days, L more, for one developer.

| Item | Size |
|---|---|
| Export of templates | S |
| Drop the design part, if nobody needs it | S |
