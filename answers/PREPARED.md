# Prepared answers (derived only from `sources/`)

The build runs without a person. These answers stand in for the two stops of the POC skill.

## Stop 1: design questions

| Question | Answer | Source |
|---|---|---|
| Do you have a prototype or a design? | Nothing. | `sources/` holds only README.md and SPEC.md |
| Sign in through your identity provider, or a stand-in? | Stand-in: the app's own sign-in page with the eight demo users; password from `DEMO_PW`. | README "Demo users" |
| Who uses it and on what device? | Desk clerks on a counter PC (1366 px wide), sometimes a tablet (768 px, touch); agents and supervisors on a desktop (1440 px). No phone use. | README "Design answers" |
| Look and feel | Calm enterprise. A passenger is waiting at the counter, so the clerk must find the next step at a glance. | README "Design answers" |
| The one screen to impress | The item detail (SC-03): state, keep-until date, history and the next possible action together. | README "Design answers" |
| Size warning (over 3 entities, 5 pages, 2 roles) | Build the full app as a POC; do not cut scope. | build brief |

## Stop 2: approval rule for the prototype

Approve if the buildability check shows 0 unchecked elements and every use case (UC-01 to UC-10) has a wireframe.
Otherwise one revision round, then approve.
