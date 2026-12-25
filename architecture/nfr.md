# Non-functional requirements

| NFR | Target | How measured | Where enforced |
|---|---|---|---|
| Once only (BR-51) | one effect for two clicks or two users | race journey T-16 | `SUB_Lock`: every state change first writes one lock row, then reads fresh |
| Laboratory answer | 5 s limit, outcome within 10 s | T-11 in slow mode | Call REST timeout 5; the transaction is ended before the call |
| Row security | nothing out of sight reachable | T-17 | entity access XPath |
| Volume | hundreds of establishments, thousands of inspections | paging, indexes | 20 rows a page; index on every filter and sort attribute |
| Time | UTC everywhere | T-07 | dates stored not localized, UTC functions |
