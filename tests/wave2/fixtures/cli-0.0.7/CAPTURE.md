# Mendix CLI 0.0.7-beta captures (Linux x64, 2026-12-24)

Verbatim output of real runs, read by `tests/wave2/test-gate-lint.sh`. CLI: `<base>/0.0.7-beta/install.sh`, sha256 checked
against that folder's `SHA256SUMS`. App: a sample made for this capture with `mendix create-project` (Mendix 11.17.0, MPR v2),
so no names were replaced: module `Orders` (an entity with an access rule for a right nothing uses, a microflow with an unused
parameter, a microflow that commits inside a loop) and an empty module `Catalog`.

LINT = `mendix check App.mpr -b -w --info --enable-security-recommendations --fail-on error --module-names`

| File | Command |
|---|---|
| `version.txt`, `help.txt`, `check-help.txt` | `mendix --version`, `mendix --help`, `mendix check --help` |
| `check-lint.txt` | `LINT Orders`, exit 0: the CLI's own report, a glyph before each finding |
| `check-lint-legacy.txt` | `MENDIX_OUTPUT=legacy LINT Orders`, exit 0: mx's lines, no `(only --module-names ...)` summary |
| `check-lint-legacy-clean.txt` | `MENDIX_OUTPUT=legacy LINT Catalog`, exit 0 |
