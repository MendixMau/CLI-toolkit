# Non-functional requirements

| Requirement | Target | How measured | Where enforced |
|---|---|---|---|
| Volumes (assumed: the sources name none) | 100 weblogs, 1,000 entries and 5,000 comments per weblog, 20 people at once | list pages stay paged | page sizes 30, 15, 10; indexes on every filter and sort attribute |
| Server-side permission | every screen and action refused without the right | journeys as every role, also by address | SUB_Weblog_Check, XPath, page access |
| Phone | reader at 390 pixels without sideways scrolling | screenshots at 390 | reader layout |
| Desktop | writing and administration from 1280 pixels | screenshots at 1280 | app layout |
| Accessibility | labels on every field, visible focus, contrast 4.5 to 1 | LOOK checklist | ds.css, theme |
| Double click | never two records or messages | double-click journeys | buttons disabled while running; save flows check that the form was not used before |
| No technical errors | two savers: last one wins | journey with two sessions | no optimistic lock; missing records answered with a sentence |
