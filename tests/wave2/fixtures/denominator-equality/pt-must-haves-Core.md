Core · 13 of 13 rows ticked or NOT DONE with a reason · pages 7 of 7
1 NOT DONE — no user name, role or logout anywhere in the shell: the top bar holds only the hamburger, the Mendix 'mx' logo and the language selector, and the sidebar has menu items only (every shot in design/ui-reviews/shots/; nav-account and nav-logout missing on every page)
2 NOT DONE — Staff_Overview, Sku_Overview and Audit_Overview have no designed empty state; nothing was seen beyond the Mendix default
3 TICKED — seeded staff (4 rows), 8 SKUs and audit events are visible to the Supervisor (shots/Core/Staff_Overview-1280.png, Sku_Overview-1280.png, Audit_Overview-1280.png)
4 NOT DONE — refusals use the stock Mendix dialog titled 'Error'/'Warning' (e.g. Register blank submit 'Error: กรุณากรอกข้อมูลให้ครบ…', Staff_Edit blank reason 'Error: กรุณาระบุเหตุผลอย่างน้อย 5 ตัวอักษร'; Sku add is the one in-page validation), not a friendly in-page message
5 NOT DONE — on first landing after login no menu item carries the active class (demo_operator landing: active=''; demo_supervisor landing on อนุมัติเอกสาร: active=''; tests/review/out/review-state.json). It is marked only after a menu click
6 NOT DONE — Audit_Overview has Load more, but Staff_Overview and Sku_Overview show no count and no pager
7 TICKED — all 7 pages shot at 1280 and 390 (shots/Core/*-1280.png, *-390.png); the Supervisor reached every จัดการ page at 390 through the hamburger menu (review-state.json reach390sup); Register works at 390. Caveat: the menu stays open after navigation at 390 [M]
8 NOT DONE — not proven: tests/journeys.js reuses st.lot from state-CP-2.json across runs, and every menu open of บันทึกรายการบรรจุ / Check Sheet persists a draft, so each run leaves rows behind. The review script itself uses a unique tag (RV…) and tolerated leftovers
9 TICKED — .mx-demouserswitcher exists in the DOM but is not visible on any page at 1280 or 390 (layout check demo=false, tests/review/out/layout.json, layout390.json)
10 TICKED — register → activate → sign-in was run end to end by a brand-new user with no data (journey T-17, tests/results.jsonl run 2026-12-09T12:36:20Z, 4 steps PASS)
11 NOT DONE — no Core list was seen empty (no no-data user or filter exists for Staff/SKU/Audit lists)
12 NOT DONE — test leftovers on the main screens: SKUs AB, PVCSG1988, PVCSG670, PVCSG710; employee EMP52670 'ทดสอบ สมัครใหม่'; audit rows from journeys and from this review (target.update, sku.update, sku.delete of throwaway ZZRV14457)
13 NOT DONE — regions counted per page in design/ui-reviews/ui-review-Core.html: Home 5/16, Register 9/9, Staff_Overview 4/7, Staff_Edit 7/8, Sku_Overview 10/17, Target_Overview 5/9, Audit_Overview 3/10; missing regions are named there
