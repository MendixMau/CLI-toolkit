# read-scope: captured, not hand-written

`app.tgz`: four model units of a finished trial build on Mendix 11.18 (an inspection app, 20 stored entities, 6 user roles), as
its release commit held them: the app module's domain model with all its access rules, verbatim; its module unit and the project
unit; and the project security, cut to its user roles (demo users and passwords left out, the kept elements byte for byte).
`App.mpr` is a new database with those four rows of the build's `Unit` table. `model-impact.py access` prints the same text on
this subset as on the whole app. A fresh judge found the leak the first case asserts; the build's own 40 tests were green over it.
