# Verdicts — Platform

Reviewer: review-agent (independent, did not build these pages)

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Platform.Activate
WIREFRAME-MATCH: Platform.Activate = match

## Platform.ActivateLink
WIREFRAME-MATCH: Platform.ActivateLink = no wireframe

## Platform.Profile
WIREFRAME-MATCH: Platform.Profile = match
- P3 1280, 390: "User name: adminada" sits directly on the label "Screen name", without the spacing between the other fields; it is grey text instead of a label with a value
- P3 390 (all signed-in pages): the top bar drops "Your profile" and "Server administration", which the wireframe keeps; both are still reached through Main menu

## Platform.Register
WIREFRAME-MATCH: Platform.Register = match

## Platform.SiteSettings_Edit
WIREFRAME-MATCH: Platform.SiteSettings_Edit = no wireframe

## Platform.UserAdmin
WIREFRAME-MATCH: Platform.UserAdmin = match

## Platform.UserEdit
WIREFRAME-MATCH: Platform.UserEdit = match
- P3 1280, 390: the sentence "This user has no weblogs." stands loose and centred on a thin line under a left-aligned heading, not in a card like other lists

## Platform.Welcome
WIREFRAME-MATCH: Platform.Welcome = match
- P3 1280, 390: the role shots of this page show Register, not Welcome; judged on guest/Welcome-activation only. The state without activation (button Sign in) has no shot

## Platform.WouldBeSent_Overview
WIREFRAME-MATCH: Platform.WouldBeSent_Overview = no wireframe
- P3 390: an empty "Bcc:" line is shown

## theme.login
WIREFRAME-MATCH: theme.login = match
- P3 1280: the label "User name" touches the focus ring of its field; the label "Password" has the same tight gap
- P3 1280, 390: the labels are repeated as placeholders in both fields
