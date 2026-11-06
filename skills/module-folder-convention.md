# Module Folder Convention — where a document goes, decided before it is created
**Applies to:** Mendix CLI 11.16.
**Purpose:** One layout for documents inside a module, decided in the module brief and applied by
the build helper at create time, not discovered as a cleanup job months later.

## Why This Exists

Folder placement had a convention and no owner. Two older guides described different layouts, neither
was routed from `ROUTING.md`, neither was asked for by `module-brief.md`, and the build helper never
mentioned folders. So documents were created without a folder, which puts them at module root.

Measured on a live WMS conversion (2026-08-19, 12 project-owned modules): one module with **26
documents loose at module root**, another with 14, two with no folders at all, and three mutually
incompatible schemes among the modules that did have folders, while every *marketplace* module in
the same app was rigorously foldered. The tooling was never the obstacle: the folder is one argument
of the call that creates the document.

The failure mode is not untidiness. `modularize-domain.md` Step 3 answers "should this be a
separate module?" with **"no, one module, sub-areas as folders"**, and that answer is only sound
if the folders actually get made. A flat 26-document module is the outcome that skill exists to
prevent, reached by following its advice.

---

## The layout

**Feature group first, document type second.**

```
<Module>/
├── <FeatureGroup>/          a feature or aggregate root — RouteDefinition, Sequencing, Assignment
│   ├── Pages/               pages, and snippets used only by this feature
│   ├── Microflows/          ALL flow logic for this feature — microflows AND nanoflows together
│   ├── Services/            integration + reusable sub-logic: SUB_, published/consumed services,
│   │                        mappings, JSON structures, scheduled events
│   └── Resources/           this feature's own enums, constants, regexes, templates, images
├── <FeatureGroup>/
│   └── …
└── Common/                  module-wide, belongs to no single feature
    ├── Snippets/
    └── Resources/
```

**`Microflows/` holds nanoflows too.** One folder for the feature's flow logic, deliberately —
splitting microflows from nanoflows separates two documents that are usually edited in the same
breath (a nanoflow that opens a page, the microflow behind it), and the `NAV_`/`ACT_` prefixes
already say which is which. The folder name is a mild misnomer accepted in exchange for that.

**The type vocabulary is closed:** `Pages`, `Microflows`, `Services`, `Resources`, plus
module-level `Common/{Snippets,Resources}`. Closed on purpose — an open set becomes one dialect
per module, which is the state this skill was written to end. A type subfolder holding nothing is
simply not created; `Common/` is created only when something genuinely module-wide exists.

**`Common/` means module-wide, not unclassified.** A document goes there because every feature
uses it. A document nobody has classified goes to whoever can classify it — see "Deciding the
path" below.

**Feature groups are named after the feature or aggregate root** — `RouteDefinition`, not
`RoutePages`, not `Route_Overview_Screen`. If you cannot name the group without naming a document
type or a single screen, the grouping is wrong, not the name.

**Entities are not foldered.** They all live in the module's single domain model — that
co-location is the point, per `modularize-domain.md`: the relationships are visible in one diagram.

### This supersedes both earlier conventions

Two older guides (`organize-project.md`, feature-first and flat inside the feature; `assess-quality.md`
§B, type-first `[objects]` / `[UI]`) are superseded by this skill: feature group, then
`Pages`/`Microflows`/`Services`/`Resources`, with `Common/` at module level. A reader who lands on
either and follows it produces a layout this skill rejects. Do not resolve a conflict by picking
whichever file you read most recently.

---

## Every document type: where it goes

The convention covers every document type. Create the document in its folder in the same `apply`
as the create call: take the folder ref with `(folder-named 'Module "Name")` or
`(folder-at 'Module "Feature/Pages")` and pass it to the create form. Every `create-...!` returns
one ref. For the exact create form per document type, load server skill `mendix-project`; do not
guess it. Whether a given document type can be placed at creation or only moved afterwards on 11.16
is not recorded here: check with `(apropos "move")` and the create form's `(describe ...)`, then
record the answer in the project's FINDINGS.md.

| Document type | Folder |
|---|---|
| Page | `<Feature>/Pages` |
| Snippet | `<Feature>/Pages`, or `Common/Snippets` |
| Microflow | `<Feature>/Microflows` |
| Nanoflow | `<Feature>/Microflows` |
| Enumeration | `<Feature>/Resources`, or `Common/Resources` |
| Constant | `<Feature>/Resources`, or `Common/Resources` |
| Java action | `<Feature>/Services` |
| Scheduled event | `<Feature>/Services` |
| Mapping, JSON structure, published/consumed service, message definition | `<Feature>/Services` |
| Workflow | `<Feature>/Microflows` |
| Document template, image collection, regex, dataset | `<Feature>/Resources` |

No Mendix CLI equivalent for the old "create-time versus MOVE" support matrix: a type the create form
cannot place is moved after creation in the same `apply` if a move procedure exists (`(apropos "move")`),
otherwise reported as an open placement in the helper's report, never silently left at root.

### A type no rule covers

New Mendix versions add document types, and this table will fall behind. When you hit one:

**Use the named default, then flag it.** Logic- or integration-shaped → `<Feature>/Services`.
A resource the feature owns → `<Feature>/Resources`. Genuinely module-wide → `Common/`.
Then say so in your report, naming the type. Never invent a fifth folder locally.

If that type shows up a second time, it stops being a fallback and earns an explicit row in the
table above. The fallback exists so nobody is ever blocked on a document-type question; the
amendment rule exists so the fallback doesn't quietly become the convention.

---

## Deciding the path

**Normal case: read it from the brief.** `module-brief.md`'s Technical layer carries a
`### Document folder plan` — the module's feature groups, then one row per document. The
architect names the groups because that is an architecture decision; the build helper looks the
document up and copies the path. There is nothing to derive.

**When the brief has no row for a document** (a stub, a late addition, a helper discovered while
writing), derive it:

1. **Type half — mechanical.** Read it off the table above: page or feature-local snippet →
   `Pages/`, microflow or nanoflow → `Microflows/`, `SUB_`/integration/scheduled → `Services/`,
   enum or constant → `Resources/`.
2. **Feature half — from the name.** Strip the known prefix
   (`ACT_ DS_ VAL_ SUB_ OCH_ NAV_ IVK_ ASU_ SCH_ TOOL_ BCO_`), take the leading token, and match it
   against the module's entity names and the brief's declared feature groups.
   `ACT_Route_Save` → `RouteDefinition/Microflows`. `Route_Overview` → `RouteDefinition/Pages`.

**No feature match → ask. Do not bucket.** `Common/` is for documents that genuinely serve every
feature in the module, never for documents nobody classified. Sweeping the unmatched into it is a
fail-open default: it produces a folder that looks organised, hides the open question, and grows
without bound. Surface the document by name and let the brief answer.

**Never fall through to module root.** Creating a document without a folder is legal and silently
produces the exact defect this skill exists to prevent.

---

## What this skill does NOT do

There is no runtime gate for placement: `bin/mendix-gate.sh check` does not fail on it. Placement is
enforced by being decided in the brief and required of the helper that builds, a documentation
control, deliberately chosen (2026-08-19) over building an instrument. After the write, confirm the
folder in the view output: `(parent 'Module.Doc)` for one document, `(folders 'Module)` for the paths,
`(descendants (folder-at 'Module "path") 'Microflow)` for the content of one folder.

Two consequences, stated so nobody mistakes silence for a pass:

- **A regression will not be detected.** A document created outside the brief-and-helper path lands
  wherever it lands and nothing says so.
- **Existing projects are not repaired.** Modules that are already flat stay flat until somebody
  writes the move script by hand. No Mendix CLI equivalent for a ready-made "list everything at module
  root" report: compare `(documents 'Page 'Module)` and the other kinds against `(descendants (folder-at ...) ...)`
  per folder, or load server skill `mendix-project`.

---

## Companion skills

`module-brief.md` (where the folder plan is decided) · `modularize-domain.md` Step 3 (folders as the
alternative to splitting a module) · `agents/build-agent.md` (applies it at create time) ·
`skills/mendixcli-idioms.md` (folder forms)
