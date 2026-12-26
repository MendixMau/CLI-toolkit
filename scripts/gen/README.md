# Script generators

The row scripts in `scripts/<n-module>/` for flows (`20-*.scm`) and pages (`21-*.scm`) are generated. Change the source here, not the `.scm`.

| File | Role |
|---|---|
| `<module>.mf` | microflows of a module in a short, indented notation |
| `mf.py` | `python3 mf.py <module>.mf <out.scm>`: turns the notation into Mendix CLI steps |
| `p_<module>.py` | pages of a module as calls such as `PAGE`, `GRID`, `FORM`, `BTN` |
| `pg.py`, `pg-lib.scm` | the page functions and the Scheme helpers written into each script |
| `meta.py` | reads entities, associations and enumerations from the domain scripts, so that a wrong name stops the generator |

Notation of `.mf`: `MF Mod.NAME(P: Entity) : ReturnType [Role Role]`, then `call`, `first`, `all`, `new`, `set`, `if`/`elif`/`else`, `for`, `require <condition> :: "message"` (stop with a message), `check <condition> :: Form.Attr "text"` (message on a field) and `ok?` (stop when a check failed). `@Assoc` and `#Enum.Value` are filled in with their full names.

Apply a generated script with `python3 bin/mcp-call.py read|apply`, then save, then `bin/warm-app.sh check <row>`.
