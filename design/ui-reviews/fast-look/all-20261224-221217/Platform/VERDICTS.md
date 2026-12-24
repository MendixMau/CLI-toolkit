# Verdicts — Platform

Reviewer: independent review agent (did not build this app; earlier verdicts not read)

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Platform.Activate
WIREFRAME-MATCH: Platform.Activate = match

## Platform.ActivateLink
WIREFRAME-MATCH: Platform.ActivateLink = no wireframe

## Platform.Profile
WIREFRAME-MATCH: Platform.Profile = match
- P3 1280, 390: the line "User name: adminada" stands directly on the label Screen name, without the gap the other fields have; the wireframe shows it as a field of its own
- P3 390: the top bar drops Your profile and Server administration, which the wireframe keeps at 390; both are still reached through Main menu (all signed-in pages)

## Platform.Register
WIREFRAME-MATCH: Platform.Register = match

## Platform.SiteSettings_Edit
WIREFRAME-MATCH: Platform.SiteSettings_Edit = no wireframe

## Platform.UserAdmin
WIREFRAME-MATCH: Platform.UserAdmin = match

## Platform.UserEdit
WIREFRAME-MATCH: Platform.UserEdit = match
- P3 1280, 390: "This user has no weblogs." is centred outside any card and sits on a stray line, while the title above it is left-aligned

## Platform.Welcome
WIREFRAME-MATCH: Platform.Welcome = match

## Platform.WouldBeSent_Overview
WIREFRAME-MATCH: Platform.WouldBeSent_Overview = no wireframe
- P3 1280: the addresses in From, To and Cc are set smaller than the rest of the row
- P3 390: an empty "Bcc:" line is shown

## theme.login
WIREFRAME-MATCH: theme.login = match
- P3 1280: the label User name touches the focus ring of its field; at 390 there is room between them
- P3 1280, 390: the placeholders repeat the labels User name and Password
