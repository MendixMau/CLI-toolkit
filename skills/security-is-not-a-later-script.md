# Security Is Not a Later Script

**Applies to:** any Mendix module built with Mendix CLI 11.16 where security is written
separately from the domain model.
**Purpose:** stop the "perfect page nobody can read" failure: entity access, role mapping, ready-checks.

Written after a module build shipped a structurally perfect page that no user could read; a user
found it in an error list, not the pipeline.

**Companion:** `tool-output-is-not-ground-truth.md`.

---

## What happened

Three security omissions, all found at the end:

| # | Omission | Surfaced as |
|---|---|---|
| 1 | No entity access rules on any module entity | 12 × `CE2729 No read access to attribute 'X'` (`(diagnostics 'M 'error)`) |
| 2 | Module role never mapped into a *user* role | silent — page invisible to non-admins |
| 3 | The source system's own roles never modelled | not surfaced at all; still open at handoff |

## The reasoning error worth remembering

The build script asserted: "Non-persistent entities carry no row-level security, so there are no
entity access rules to grant."

**This is wrong.** It conflates two things:

| | Non-persistent entities |
|---|---|
| **Row-level** security (XPath constraints) | genuinely absent — there are no rows to constrain |
| **Member-level** access (read/write per attribute) | **required** — without it no widget can bind |

A page bound to a non-persistent entity with no access rules renders and displays nothing.

**A wrong justification is more dangerous than no justification:** an unexplained gap invites
review; a confident one closes the question.

## The invisible one

Omission 2 produced no error at all. `grant view on page X to Module.User` succeeds, and the
security matrix looks populated. But if no *user role* contains `Module.User`, nobody holds it.

It was masked because **the new module role was auto-added to `Administrator`**: testing as
admin worked, a demo user saw an empty menu.

```scheme
;; the check that catches it (MCP read)
(role-matrix 'YourModule)
(user-roles-with 'YourModule.User)
```

If every sibling module's role sits in the demo user role and yours does not, that is the bug.

---

## THE RULE: entities and their access rules are one unit

Write the entity's access rules in the **same `apply`** as the entity. Not a later "security
script", not a "grants pass". (Form names: load server skill `mendix` and its security domain skill.)

Splitting them leaves a model that is complete and unusable, and nothing compares the two.

## THE SECOND RULE: a ready-check must mean *built*, not *decided*

A module brief had a full security section and a ready-check reading **"Security model confirmed"**.
It was confirmed as *designed*, not *built*; no gate compared brief and model.

Any ready-check item about the model must be verified against the model:

```scheme
(role-matrix 'M)
(access-view 'M)
```

An empty entity access section on a module that has pages means security is **not
done**, whatever the brief says.

---

## CE2729 also fires from navigation and page microflows

Field run (earlier engine): eight failed gates, grants written for the page's own role only.

| Cause | Write it so |
|---|---|
| The **default** profile home page points at a page a role cannot view | Keep the default home page one **every role can view**; set a role home page per role that needs its own (`(set-home-page! 'Responsive 'M.Page 'UserRoleName)`, see `mendixcli-idioms.md`) |
| A page data-source microflow allows execute only for the designing role | Allow execute on the microflow for **every module role that can reach the page**, in the microflow's own `apply` |
| Re-running a partial navigation write resets the menu | Give the **final** profile its own last `apply`; never re-run an earlier one. Check with `(navigation-view)` |

## Pre-flight checklist — before calling any module complete

1. `(role-matrix 'M)` and `(access-view 'M)`: is entity access populated?
2. `(user-roles-with 'M.Role)`: does a real user role contain the module role?
3. Do the entity grants cover **create** where a microflow or import mapping constructs
   objects (non-persistent DTOs: everything a mapping populates)?
4. Do editable widgets have **write** on their bound attributes, not just read?
5. Does every role that can reach a page have page access **and** execute on each microflow it calls? (CE2729 above)
6. Does every entry flow take the acting user from `$currentUser`, never from an association on an input or non-persistent
   object the client can write? List each microflow with an input/non-persistent parameter that carries a user or
   employee association and say where its value is used (`mendixcli-app-rules.md` rule 10, review row S2).
7. Does the built model match the build plan's role-to-access table — and if not deliberately,
   is the deviation written down?
8. Does each child's rule carry its parent's state and owner conditions? `python3 bin/model-impact.py access <app-dir>` lists those lacking one.

## On `create`/`delete` rights

A review rule may discourage granting create/delete in access rules. It targets **persistent**
entities holding real data. No Mendix CLI equivalent for the old rule id: read the finding text from
`(review-view 'M)` if one appears. Non-persistent DTOs populated by an import mapping require
`create` on every entity the mapping instantiates; restricting it breaks the mapping and
protects nothing, as the upstream system revalidates every call.

Note the deviation explicitly rather than tripping the review silently.
