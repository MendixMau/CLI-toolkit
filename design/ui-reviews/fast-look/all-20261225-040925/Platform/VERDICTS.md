# Verdicts — Platform

Reviewer: review-agent

<!-- One section per page. Keep the WIREFRAME-MATCH line: "match", "diverges: <what is structurally different>" or
     "no wireframe". One line per finding: "- P1|P2|P3 <width or role>: <what is wrong>". Close a flag group with
     "- flag <check>: false — <why>" when the tile shows it is not a defect. No findings = no "- P" lines. -->

## Platform.Activate
WIREFRAME-MATCH: Platform.Activate = match

## Platform.ActivateLink
WIREFRAME-MATCH: Platform.ActivateLink = match (wireframe Activate.html by PAGE-MAP.tsv; the shot is the refused code, with a red notice)

## Platform.Profile
WIREFRAME-MATCH: Platform.Profile = match
- P3 1280: the line "User name: ..." sits tight on the label "Screen name" below it

## Platform.Register
WIREFRAME-MATCH: Platform.Register = match (error notice of the wireframe is in no shot; state: sign-up refused)

## Platform.SiteSettings_Edit
WIREFRAME-MATCH: Platform.SiteSettings_Edit = match (wireframe SiteSettings.html by PAGE-MAP.tsv; one card split into five titled cards)

## Platform.UserAdmin
WIREFRAME-MATCH: Platform.UserAdmin = match

## Platform.UserEdit
WIREFRAME-MATCH: Platform.UserEdit = match (weblogs table is in no shot; the user in the shot has no weblogs)
- P3 1280+390: "Weblogs of this user" with "This user has no weblogs." stands bare and tight under the card, without a card of its own

## Platform.Welcome
WIREFRAME-MATCH: Platform.Welcome = match (seen on the guest shots Welcome-activation-1280/-390; the role shots of this address show the Register form)

## Platform.WouldBeSent_Overview
WIREFRAME-MATCH: Platform.WouldBeSent_Overview = match (wireframe WouldBeSent.html by PAGE-MAP.tsv)
- P3 390: an empty "Bcc:" line is shown for a message without Bcc

## theme.login
WIREFRAME-MATCH: theme.login = match
- P3 1280: the label "User name" sits tight on the focus ring of its field
- P3 1280+390: the three links under the button wrap unevenly over two rows
