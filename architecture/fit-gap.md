# Fit-gap

| Source capability | Mendix approach | Verdict | Reason |
|---|---|---|---|
| Accounts, password hash, sign-in, roles | System.User specialised as Platform.Account; security with user roles Guest, Editor, Administrator | **Native** | — |
| User administration | own pages; `Administration` ships with the app but knows no locale, time zone or activation | **Build** | Marketplace: Administration not used because the source has its own rules per field |
| Permission per weblog | Membership entity, one check microflow, XPath on every entity | **Build** | rule of the source; no component has it |
| Lists with paging and filters | list views fed by microflows; dates are shown in the time zone of the weblog | **Native** | — |
| Rich text editor | text area for HTML with buttons for bold, italic, link, list, paragraph and a preview (`com.mendix.widget.web.HTMLElement`) | **Build** | Marketplace: Rich Text widget not used because it is not in the app template and a download needs an account, which an unattended build has not; the source edits HTML text |
| Show entry HTML without scripts | Java action with an allow-list, shown by the HTML Element widget | **Build** | Marketplace: Community Commons (XSS sanitiser) not used because it needs a Marketplace account to download |
| Sending e-mail | WouldBeSent rows | **Build** | Marketplace: Email Connector not used because scope 5.3 forbids that mail leaves the app |
| Pings to other sites | WouldBeSent rows | **Build** | scope 5.3: nothing is transmitted |
| Full text search | database query plus whole-word check in Java | **Build** | scope 5.5 asks for a database search; XPath knows no whole words |
| Files and thumbnails | System.Image specialisation, platform thumbnails | **Native** | — |
| OPML import | Java action over the XML parser | **Build** | an import mapping cannot flatten outlines of any depth |
| Every-minute publishing, midnight reset | two scheduled events | **Native** | — |
| Public addresses with handle and anchor | page URLs with parameters | **Native** | — |
| Spam word rules as regular expressions | Java action | **Build** | expressions cannot search with word boundaries over a list |
| Time zones per weblog | Java actions to format and parse a time in a zone | **Build** | the platform formats only in the zone of the session |
| Community utilities | own small Java actions | **Build** | Marketplace: Community Commons not used because the app needs eight specific rules of the source, not general utilities |
