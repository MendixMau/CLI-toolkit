6 of 7 skeleton steps proven

1. entity + access: (entity-access-view 'Rooms.Room) and 'Bookings.Booking in the row 02/03 apply results (grant Rooms.Room (Rooms.Manager) ReadWrite create delete; Bookings.Booker ReadWrite).
2. own microflow: (microflow-view 'Bookings.ACT_Booking_Save) in row 04 apply result, 15 steps.
3. page: curl http://localhost:8082/dist/pages/Rooms.Room_Overview.js 200 and Bookings.Booking_NewEdit.js 200 after (start-app! 'keep-data), 2026-11-28 03:54.
4. nav item: (navigation-view 'Responsive) row 07: menu-item Rooms -> Rooms.Room_Overview, Bookings -> Bookings.Booking_Overview.
5. NOT DONE: no demo user role signed in; journeys sign in as MxAdmin (Administrator), decision ASSUMED in PROJECT.md (no demo users created).
6. bin/mendix-gate.sh all skeleton PASS (GATE-LOG.tsv, 03:52: check, lint, build).
7. tests/journeys.js T-01 PASS, screenshot docs/progress/snapshots/scenarios/T-01-rooms-create room-pass.png (T-04 screenshots opened).
