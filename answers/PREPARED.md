# Prepared answers

Written before the design work, from `sources/` and the build order only. Every answer is recorded in `PROJECT.md` as ASSUMED (prepared answers).

## Stop 1: design questions
| Question | Answer |
|---|---|
| Prototype or design? | Nothing |
| Sign-in through the real identity provider, or a stand-in? | Stand-in: the app's own sign-in page with the demo users of `sources/README.md` |
| Who uses it, on which devices? | Writers and weblog administrators on a laptop or desktop, several times a week; site administrators on a desktop; readers without an account on phones as often as on desktops. Public reader at 390 px; writing and administration from 1280 px |
| Look and feel | Calm enterprise: people come to write and read text, the interface stays quiet |
| The one screen to impress | The entry editor: text, state, category, tags and publication time, with drafts and pending entries within reach |
| Size warning (more than 3 entities, 5 pages, 2 roles) | Build the full app; the warning is noted, scope is not cut |

## Stop 2: prototype approval
Approve when the buildability check shows 0 unchecked elements and every use case has a wireframe. Otherwise one revision round, then approve.
