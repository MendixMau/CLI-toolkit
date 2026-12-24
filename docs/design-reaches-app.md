# Does the design reach the app?

10 of 39 design classes arrived under the same name; 37 of 37 tokens arrived with the design's value. Checked 2026-12-24 with bin/check-design-reaches-app.sh, exit 0, 1 warning (the classes).

The other 29 classes were not ported by name. Each is listed with what does its work in the app.

NOT DONE: .bar — its work is done by: sp-bar
NOT DONE: .bind — its work is done by: a drawing aid: the binding table
NOT DONE: .err — its work is done by: the framework's mx-validation-message
NOT DONE: .field — its work is done by: the framework's form-group
NOT DONE: .grid — its work is done by: the framework's widget-datagrid
NOT DONE: .head — its work is done by: sp-head
NOT DONE: .kv — its work is done by: sp-kv
NOT DONE: .main — its work is done by: the layout's content region
NOT DONE: .menu — its work is done by: the layout's menu button
NOT DONE: .no — its work is done by: sp-no
NOT DONE: .num — its work is done by: right-aligned grid columns
NOT DONE: .ok — its work is done by: sp-ok
NOT DONE: .on — its work is done by: the menu mark in _grids.scss
NOT DONE: .opt — its work is done by: phone cards, which hide no column
NOT DONE: .phone — its work is done by: a drawing aid: the phone frame
NOT DONE: .pick — its work is done by: the framework's combo box
NOT DONE: .popup — its work is done by: sp-popup
NOT DONE: .primary — its work is done by: btn-primary
NOT DONE: .q — its work is done by: sp-q
NOT DONE: .score — its work is done by: sp-score
NOT DONE: .seg — its work is done by: sp-seg
NOT DONE: .shell — its work is done by: the layout
NOT DONE: .side — its work is done by: the layout's sidebar
NOT DONE: .sm — its work is done by: the grid button rule
NOT DONE: .sub — its work is done by: sp-sub
NOT DONE: .tile — its work is done by: sp-tile
NOT DONE: .tiles — its work is done by: sp-tiles
NOT DONE: .wf-contract — its work is done by: a drawing aid: the wireframe contract
NOT DONE: .wf-state — its work is done by: a drawing aid: the state caption

Output of the check, unchanged:

```
WARN  10 of 39 design-system classes exist in app/deployment/web/theme.compiled.css
      Absent: .bar .bind .err .field .grid .head — dormant until a widget carries one, then silently inert.

design system   design/ds.css
built stylesheet app/deployment/web/theme.compiled.css
knob file       app/theme/web/custom-variables.scss
knobs bound     48 of 50 framework knobs point at a design-system token
tokens arrived  37 of 37
tokens valued   37 of 37 carry the design value in a bare :root (0 themed-only, compared block for block)
classes arrived 10 of 39
model classes   0 of 0 asked for by the model are undefined
css-vars mode   $use-css-variables: true

check-design-reaches-app: clean, 1 warning(s) — read them.
```
