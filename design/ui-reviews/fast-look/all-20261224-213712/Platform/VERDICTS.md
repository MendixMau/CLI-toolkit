# Verdicts — Platform

Reviewer: independent design reviewer (general-purpose subagent; did not build these pages)

Compared by hand with the file in design/wireframes/PAGE-MAP.tsv where the tile says "no wireframe": ActivateLink, SiteSettings_Edit, WouldBeSent_Overview. Welcome: the tiles show Register, because the page needs a sign-up first; judged on shots/guest/Welcome-activation-*. The variant without activation was not shot.

## Platform.Activate
WIREFRAME-MATCH: Platform.Activate = match

## Platform.ActivateLink
WIREFRAME-MATCH: Platform.ActivateLink = match
- P1 1280 and 390, second administrator: the page does not open. The full-size shots shots/admin2/Platform/ActivateLink-1280.png and -390.png show only an "Error" box, "The current license does not allow more users to sign in." on an empty page (HTTP 402). Condition: the runtime has no licence and its 6 sessions are taken. RUN.md names the limit, but promises that room is made for visitors, and says that only a further sign-in fails. The tile hides this: it calls admin2 equal to admin
- P3 1280 and 390, second administrator: the text of that system message box touches the left border, no padding

## Platform.Profile
WIREFRAME-MATCH: Platform.Profile = match
- P3 1280 and 390: "User name: adminada" stands directly on the label "Screen name", no gap
- P3 1280 and 390: the chosen value in a combo box is grey like a placeholder, text boxes have dark text (same on every page with a combo box)

## Platform.Register
WIREFRAME-MATCH: Platform.Register = match
- flag console: false — session of the second administrator was ended by the session limit (see ActivateLink); the visitor shots Register-1280 and -390 are good
- flag http: false — same cause

## Platform.SiteSettings_Edit
WIREFRAME-MATCH: Platform.SiteSettings_Edit = match

## Platform.UserAdmin
WIREFRAME-MATCH: Platform.UserAdmin = match

## Platform.UserEdit
WIREFRAME-MATCH: Platform.UserEdit = match
- P3 1280 and 390: the empty weblog list is a loose centred line without its card, other lists have a card and left-aligned text

## Platform.Welcome
WIREFRAME-MATCH: Platform.Welcome = match
- flag console: false — session of the second administrator was ended by the session limit (see ActivateLink)
- flag http: false — same cause
- P3 1280 and 390, visitor who must activate: "Sign in" is the main button although the text says that signing in needs the activation first; "Enter activation code" should be the main one

## Platform.WouldBeSent_Overview
WIREFRAME-MATCH: Platform.WouldBeSent_Overview = match

## theme.login
WIREFRAME-MATCH: theme.login = match
- P3 1280: the label "User name" touches the focus ring of its field; at 390 there is room
- P3 1280 and 390: the placeholders repeat the labels word for word
