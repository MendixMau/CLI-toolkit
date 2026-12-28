# Mendix agent setup: modules, keys, model, and the proof that it answers

**Applies to:** any Mendix CLI project that ships AI agents.
**Purpose:** get the modules in, make a fresh environment's agents work, and prove it by an answer. The agent itself:
`mendix-agents.md`. The panel: `mendix-agent-ui.md`. SHOWN, FIELD and NOT RUN mean what they mean there.

**Order:** 1 modules, 2 constants, 3 key, **4 models are there**, agent and model binding, **5 every agent answers a question**. Steps
1 to 3 can all end clean in an app whose agents cannot answer anything; people skip 4 and 5.

## 1. Modules

**First a plan, or for a small app the declared mode** (`Build type: poc`, `poc-build.md`). Until then the build-ready gate refuses every apply, also
the clean-up below. Every Scheme example here goes in with `python3 bin/mcp-call.py apply --file <file>`, then `(save!)`.

The CLI cannot search or download. How to fetch an `.mpk` by script and import it: `mendixcli-gotchas.md`, "Marketplace
import". The list `GET .../v1/content?limit=100&offset=N` ignores `search=`: page through it and pick by content id. A module
says in `minSupportedMendixVersion` what it needs (the current GenAI modules: Mendix 11.12.5).

Import in this order; ids are Marketplace content ids. SHOWN on a blank Mendix 11.18 app:

1. Community Commons 170, Encryption 1011, Nanoflow Commons 109515. Encryption's note about the data grid goes with step 2
2. widgets: Data Widgets 116540, Events 224259, Markdown viewer 230248, Combo box 219304, Pop-up Menu 115826. Give each file the name
   it has in the app's `widgets/` (such as `com.mendix.widget.web.Combobox.mpk`), or it lands twice (CE8739)
3. GenAI Commons 239448, then the connector: Mendix Cloud GenAI 239449, or OpenAI 220472, or another
4. MCP Client 244893, Conversational UI 239450, Agent Commons 240371
5. Agent Editor 257918, only when agents are drawn in Studio Pro. Then commit `modules/*.mxmodule`, and have the app's
   after-startup microflow call `AgentEditorCommons.ASU_AgentEditor`: without it the agents drawn there never reach the running app
   (from the module; NOT RUN here)

A blank app already has Data Widgets, Nanoflow Commons, Combo box and Pop-up Menu: import those with `'replace`.

Then, each a step people miss:

- `(update-widgets! 'M)` and `(update-design-properties! 'M)` for every module, then `(save!)`: 365 errors became 10.
- **The last 10 are false on these versions**: 8 x CE7805 and 2 x CE7823 inside the Marketplace modules, while MxBuild passes.
  `(check-build!)` decides. `bin/warm-app.sh check` keeps saying FAIL; name these ten in the register, and look at any other
  code or any error in your own modules as a real one.
- `(sync-java-dependencies!)`: the modules name their Java libraries but do not bring them. Skipped, the build fails on `package
  OkHttpClient does not exist` or `io.modelcontextprotocol.client does not exist`. Probe: `ls app/vendorlib | grep -c okhttp`, 0 before; after, 2
  with the Mendix Cloud connector alone and 3 with the OpenAI Connector too. HTTP 429 from the library server: run it again with `GRADLE_OPTS="-Dorg.gradle.workers.max=1"` in the server's environment.
- `JAVA_HOME` at the Java of your Mendix version (11.18: Java 25), or the check adds an eleventh error, CE6208.
- Module roles on the app's user roles, or only the administrator can chat: `domain.example.scm` in `agents-examples/` has the list.

## 2. Constants

A Marketplace module's constants are read-only to the CLI (MML5008): give them a value in the run configuration.

- `Encryption.EncryptionKey`: **exactly 32 characters**. Empty, it blocks every way to import a key, and the message names
  Encryption while the fault shows in GenAI. Story and channels: `learned-constants-and-secrets.md`.
- `(set-configuration-value! <configuration> 'Encryption.EncryptionKey "...")` puts it in the model file, so in git (CW8442). Only
  for a throwaway value; a real one goes through a channel of that guide.
- `GenAICommons.StoreTraces` = true when you want to see what was sent. It then also keeps the users' questions and
  the data the tools returned: decide who may read that and how long it stays.
- `GenAICommons.StoreUsageMetrics` = true counts tokens per call. Read them with
  `(app-query "SELECT u.InputTokens, u.OutputTokens, u.TotalTokens FROM GenAICommons.Usage AS u")`.

## 3. Import the key

**Someone has to hand you the keys**, and say which environment they are for: text generation, embeddings, knowledge base, each a
base64 text from the Mendix Portal. There is no way without one. A single-call agent needs only text generation.

- Environment variables only. Never on the command line, in git, in chat, or on a screenshot of the filled field.
- **A key you find is not a key you were given.** A container can carry `GenAI...` variables for another app. Real case (2026-12-28): a
  test meant to send one invalid key also sent two real ones, because the script took every variable that was set. The
  script now wants the names in `GENAI_KEYS`.
- **Success is silent.** The import dialog closes with no message (Connector 7.4.1); a message is a refusal or "no models". The script
  counts only that as imported, with the page itself still there, or a message with the text "imported successfully" and no "no models"; it waits up to 90 s, and exits 1 on anything else. SHOWN with real keys, by a copy of the script that took a closed dialog without a message as success.

**A person sets it up:** the GenAI Resources page, by hand or with `agents-examples/configure-genai.example.js`. SHOWN with
real keys for text, embeddings and a knowledge base, and with an invalid one. Before a second run, read its note on key names.

**Nobody is there** (a container that sets itself up): `Configuration_RegisterByString`, from the after-startup microflow:

```scheme
(create-microflow! 'Assistant
  '(microflow SUB_GenAIKey_Register (parameter KeyString String) (returns Boolean)
     (note "Registers a Mendix Cloud GenAI key with nobody clicking. Does nothing when a model is there already: a second import stacks configurations")
     (1 retrieve Existing (from GenAICommons.DeployedModel) (first))
     (2 decision "$Existing = empty and trim($KeyString) != ''" (true 3) (false 8) (caption "Key given, no model yet?"))
     (3 call MxGenAIConnector.Configuration_RegisterByString (ConfigurationStringImport "$KeyString") (result Configuration))
     (4 retrieve Model (from GenAICommons.DeployedModel) (first))
     (5 decision "$Configuration != empty and $Model != empty" (true 8) (false 6) (caption "Key read, model made?"))
     (6 log error "'Assistant'" "GenAI key: not read, or stored without a model. The connector's own error is just above this line.")
     (7 end "false")
     (8 end "true")))
```

`KeyString` comes from a constant with an empty default; its value goes through a channel of `learned-constants-and-secrets.md`, never
as a text in the microflow.

SHOWN: it applies and builds, skips when a model exists, and answers false with both log lines on an invalid key. A valid key
**this way**: NOT RUN (it is shown on the page only). Two limits: a model of *another* connector also counts as "there already" (then retrieve
`MxGenAIConnector.MxCloudDeployedModel` instead), and with more than one key the check at step 2 skips the second, so register them all behind one check.

- **Never write the rows yourself.** A key import does two things: it stores the key and asks Mendix which models it gives. A row
  made by hand gives a key with no models; the page shows it as configured and the agents fail at chat time.
- **Older connector versions do only the first half in `Configuration_RegisterByString`.** FIELD (2026-08-31): three keys gave 4
  configurations and **0** models, until the body of `ACT_Configuration_Sync` was added after it, without its last message:
  `Configuration_ModelDetails_GET`, `Configuration_CreateSetAndCommitMxCloudDeployedModel`, `Configuration_AddEmbeddingsModel`,
  `Configuration_UpdateIsCreatedInStudioPro`. In 7.4.1 the microflow makes the models itself (read in the module). Step 4 tells which one you have.
- **A second import can stack up.** The documentation says it overwrites; FIELD: four starts, 4 became 15 configurations with the same
  three ids, and nothing visibly broke. Hence the guard.
- **Cleaning up stacked rows:** for text and embeddings, delete the copies without models. Each *knowledge base* copy has its own
  `MxCloudKnowledgeBaseResource`, which stays behind when the configuration goes: delete the resources first, in a microflow, and
  count before and after.

## 4. Are the models there?

```scheme
(app-query "SELECT count(m/ID) AS N FROM GenAICommons.DeployedModel AS m")
(app-query "SELECT count(c/ID) AS N FROM MxGenAIConnector.Configuration AS c")
```

**Configurations without models is the fault to look for.** The page also says it: "no models could be retrieved", or an empty
"Available models" column. Do not go on, and do not add a model row by hand.

Then the agent and its model:

- **On the Agents page:** `agents-examples/import-agents.example.js`. Its second dialog, "Model for the selected version", binds the model; an empty list
  there means step 4 failed, so click *Not now*, never Confirm. SHOWN.
- **At startup:** `DeployedModel` in the agent's JSON (`agent-create.example.scm`), with the values of the model's own row. SHOWN.
- **Knowledge base:** its key, then your load microflow, then a few minutes before the first question. SHOWN. The key's import fetches the
  collections itself; *Update collections* appears only when you select a row.

## 5. Every agent answers a question

As a plain user, in the browser, for all N agents. Judge the *content* against the page and the data: a smooth answer about the
wrong record is a failure (`mendix-agent-ui.md` step 5).

- **"Active" needs two signs**: a model is bound, and the chat is not disabled. The disabled class follows *test runs*, not the
  model: on a fresh page it is often absent while no model is bound, so that sign alone called a broken agent ready. FIELD
- **Wait on the message's status, not on its text.** The answer row exists at once with status `Loading`. Wait until it is
  something else.
- **Give it 300 seconds.** An agent with tools is a model call, a tool, and a second model call. FIELD: the answer came after a 120 s limit,
  and the run said "the agent did not reach our data" about one that had. Before you write SILENT, look for a row that arrived late.
- **An `Error` bubble is a result.** Report it; do not let it run out as "no answer".
- **The reason is in the runtime log only**: `app/.mendix-cache/cli/run/runtime.log` for an app started by the CLI. An app with a fallback answers anyway, so
  nothing looks broken.
- **Check facts, not words**: the counts, ids and markers any right answer holds, plus the stored `IsAIGenerated`. Not "the text is
  absent" for a number the page itself also shows.
- **Cost:** each question is a call on somebody's key. Ask before a run that repeats many.

| In the log or on the screen | Cause |
|---|---|
| 400 that names `temperature` | the agent version carries `Temperature`; take it out in a new version |
| 400 on a tool name, or "already defined" | a tool or knowledge base name with a space, or two tools with one name. Often a startup "repair" flow that makes a tool every time: check first, then make |
| 400 `Unexpected role "system"` | page context sent as a message (`mendix-agent-ui.md` step 5) |
| `DeployedModel is required`, `EmbeddingsResponse was empty` | step 4: no models. Never repair it with a row by hand |
| "Tool microflow returned an empty response" | a tool without a sentence on one of its paths |
| `Key could not be imported` | a truncated key, a stray character in it (`wrong 4-byte ending unit` in the log), or not a key. Copy it from the Portal again |
| `Something went wrong while attempting to retrieve model information from the backend:` and nothing after it | the app cannot reach the service, see below. It says nothing about the key |

## Driving the pages with a script

For the two scripts, or your own:

- They sign in through `tests/lib.js` and sign out at the end, also after a failure: a runtime without a licence allows few sessions, and
  a leaked one makes the next right password read as "Sign in failed".
- A Marketplace page has no URL and is read-only: reach it through a menu item (`add-menu-item!`) and pass its caption.
- `page.click()` gets caught by the menu and by the `.mx-underlay` of a dialog: click inside `page.evaluate()`. The row menu of the Agents grid is
  the opposite and needs a real pointer click.
- Message dialogs lie on top of the dialog that raised them. Close them **and keep their text**: it is the most important
  thing the run says. A dialog whose import failed stays open; cancel it.
- To see whether something is there already, read the page's text. A data grid's cells are neither `td` nor `gridcell`, and what is on an unopened tab
  is not in the page. A miss imports it twice.
- The markup moves with the module version (4.3 dropped the class of the model list). A script that does not find its field must fail, not skip.

## Behind a proxy or a closed network

From a cloud container with an allow-list; skip it on a normal machine. FIELD, except where it says SHOWN.

- The connector ignores Java's proxy options and goes direct, which the gateway refuses (`Host not in allowlist`). Test the way out with
  `curl` before you doubt the key.
- **Mendix's own runtime settings first**: `http.proxyHost` and `http.proxyPort`. On a deployed package, from the environment
  (`RUNTIME_PARAMS_HTTP_PROXYHOST`, `RUNTIME_PARAMS_HTTP_PROXYPORT`). Two values, worked at the first start.
  SHOWN on a local run too, as custom runtime settings of the run configuration: key import and chat both went through.
- **Only when you cannot set those**: a local listener per service host that tunnels through the proxy, plus lines in the hosts file.
  The proxy's certificate goes in Java's trust store; never turn certificate checks off.
- **The proxy's port changes when a container is replaced.** Read it from `$HTTPS_PROXY` at every start. Order after that: database, hosts
  lines, listener, probe the service (401 is good: reached and asked for a key), then the app.

## Checklist

- [ ] `(check-build!)` passes; the only errors left are the ten named in step 1
- [ ] `Encryption.EncryptionKey` is 32 characters and has a channel for every environment
- [ ] The keys were handed over for this app, and none is in git, in a log or on a screenshot
- [ ] Models counted, more than 0; a second start leaves the number of configurations the same
- [ ] A model is bound to the version in use of all N agents
- [ ] All N agents answered a question that needs the app's data, as a plain user, and the answer was read
