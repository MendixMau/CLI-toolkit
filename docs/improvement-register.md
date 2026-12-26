# Improvement register

| Date | Module/Cluster | Source pass | Defect class | Severity | Finding | Disposition |
|---|---|---|---|---|---|---|
| 2026-12-26 | design | prototype look 2 | layout | P2 | long values on phone cards wrap under the label | build: label and value in their own column |
| 2026-12-26 | design | prototype look 2 | data | P2 | dashboard figure for penalties ignores the late surcharge in the drawing | build: figure is calculated (BR-45g) |
| 2026-12-26 | design | prototype look 2 | layout | P2 | state and date are not first on phone cards | build: columns ordered number, state, date |
| 2026-12-26 | design | prototype look 2 | scope | P2 | contact cannot open a penalty | accepted: SPEC gives six fields, all shown in the list |
| 2026-12-26 | design | prototype look 2 | polish | P3 | numbers break at the hyphen, HTTP status label, plain-text references | build: nowrap on numbers, links on references |
| 2026-12-26 | Checklists | fast look 1 | behaviour | P2 | Start a draft shown while a draft exists | fixed 7f852e9: button hidden, hint names the draft |
| 2026-12-26 | Checklists | fast look 1 | layout | P2 | Edit and Remove stacked at 900 | fixed 7f852e9 |
| 2026-12-26 | Core | fast look 1 | layout | P2 | audit Detail column squeezed at 1280 | fixed 7f852e9: other columns fit their content |
| 2026-12-26 | Laboratory | fast look 1 | layout | P2 | empty sentence squeezed at 900 and 390 on the lab log and on the sample log | fixed 7f852e9 |
| 2026-12-26 | Laboratory | fast look 1 | layout | P2 | third test type cut off at 390 | fixed 7f852e9: choices wrap |
| 2026-12-26 | Oversight | fast look 1 | content | P2 | district filter empty for an auditor | fixed 7f852e9: All districts |
| 2026-12-26 | Inspections | fast look 1 | flow | P2 | no way to the next open question | fixed 7f852e9: Go to the next open question |
| 2026-12-26 | Establishments | fast look 1 | layout | P2 | conflict dialog cut off at 390 | fixed 7f852e9: dialog height follows its content |
| 2026-12-26 | Establishments | fast look 1 | content | P2 | wrong label Result on the conflict cards | fixed 7f852e9: End reason |
| 2026-12-26 | Establishments | fast look 1 | layout | P2 | empty conflict list sentence squeezed | fixed 7f852e9 |
| 2026-12-26 | Core | fast look 2 | polish | P3 | pager text under one-page lists; filters carry their label as placeholder only; audit states are plain text | accepted: open for a next version |
| 2026-12-26 | Checklists | fast look 2 | polish | P3 | question text column narrow at 1280; activation hint does not name the version | accepted: open for a next version |
| 2026-12-26 | Laboratory | fast look 2 | polish | P3 | sample result in a narrow right column at 1280; empty log card without border on phones | accepted: open for a next version |
| 2026-12-26 | Penalties | fast look 2 | polish | P3 | payment and people cards in a narrow right column at 1280 | accepted: open for a next version |
| 2026-12-26 | Oversight | fast look 2 | polish | P3 | daily run and export cards two thirds wide; state counts as large as the key figures | accepted: open for a next version |
| 2026-12-26 | Inspections | fast look 2 | polish | P3 | popup titles generic (Give a reason, Sample, Question): the number is in the text below the title | accepted: open for a next version |
| 2026-12-26 | Establishments | fast look 2 | polish | P3 | Open action is a solid button on rows where the contact has nothing to do; active conflict is a red Yes, the drawing has a blue Active | accepted: open for a next version |
