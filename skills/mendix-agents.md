# Mendix agents: building one that works

**Applies to:** any Mendix CLI project that gets an AI agent (Mendix 11.12.5 or later with the current modules).
**Purpose:** how an agent gets into the app, its JSON format, tools, knowledge bases, the wiring at run time, and a
single question without a chat. The chat panel is in `mendix-agent-ui.md`; installing the modules, keys, model binding and the
proof that it answers are in `mendix-agent-setup.md`.

**What was proven.** *SHOWN* = done on 2026-12-28 with Mendix CLI 0.9.0-beta and Mendix 11.18 in a throwaway app. With a **real
model** (Mendix Cloud GenAI), as a plain user: one single call, a chat with read tools, a write tool confirmed and refused, a
knowledge base question. The failure answers ran against a local stand-in. *FIELD* = from earlier builds, not repeated here.
*NOT RUN* = nobody has done it on this route yet; that includes three later changes in a chat with a real model: only the item
code in the prompt, the role check in the write tool, and the new prompts in the agent files.

An agent is **data, not a model document**. `AgentCommons.Agent` is an entity: the CLI check and MxBuild know nothing
about its prompt, tools or model, so both stay green when all of it is wrong. Expect **green build, empty answer**, and
prove an agent by reading what it answered.

## The modules

GenAI Commons (types), Agent Commons (agents, versions, tools), Conversational UI (chat, confirmation card, traces), MCP
Client, Encryption, and one connector: Mendix Cloud GenAI (`MxGenAIConnector`) or another, such as the OpenAI Connector. Agent
Editor is only for agents drawn in Studio Pro. Order, downloads and the clean-up after the import: `mendix-agent-setup.md`
step 1.

## Three ways to make an agent

| Way | When |
|---|---|
| **JSON file in git, imported on the Agents page** | Default. Readable in a diff, and someone who does not build can review it. `import-agents.example.js` does the clicking. SHOWN |
| **The same JSON file, loaded at startup** | The agent must be there before anyone signs in, or in an environment nobody clicks in. `Agent_ImportFromString`, Agent Commons 4.5.0 and later: `agent-create.example.scm`. SHOWN |
| By hand on the Agents page | To explore. Export it the moment it works. |

Do not build the agent field by field in a microflow (`Agent_Create`, `Version_Create`, `Tool_Create`, ...): about twelve
steps per agent for what one file holds.

**A changed file does not land by importing it again.** The import finds the agent by UUID and keeps what is there: exit 0, no
message, old prompt. SHOWN on both ways. Add a **new version** to the file (own UUID, next `VersionNumber`, new tool UUIDs,
`Version_InUse` pointing at it): the import adds it and the history stays. Or, on test data only, delete the agent first
(`REPLACE=1` of the script).

## The JSON format

Examples: `agents-examples/agent-template.json` (skeleton), `catalog-copilot.agent.json` (chat with tools),
`single-call.agent.json`.

```
top level : Title, Description, UsageType, UUID, Versions, Variables, Version_InUse, TestCases
            + Entity                     (single call: the context entity)
version   : Title, SystemPrompt, VersionNumber, UUID, VersionChangedDate, ToolChoice, Tools, MCPs, SingleMCPTools, KnowledgeBases
            + UserPrompt                 (single call: the prompt template)
            + Temperature                (optional: leave it out)
            + DeployedModel              (optional, 4.5.0: {"Architecture": ..., "Model": ...} binds the model)
tool      : Name, Description, Microflow, UserAccessApproval, IsEnabled, UUID
            + DisplayTitle, DisplayDescription   (what the user sees on the confirmation card)
```

- `Version_InUse` is required: `{"UUID": "<one of Versions[].UUID>"}`. No match: nothing is active, and nothing says so.
- `UsageType`: `Single_Call` or `Conversational`. `ToolChoice`: `auto`, `none`, `any`, `tool`.
- `UserAccessApproval`: `UserConfirmationRequired`, `HiddenForUser`, `VisibleForUser`. Published examples say `Hidden`; that
  is not a key.
- `Temperature`: some models refuse it (`400 temperature is deprecated for this model`) and then every call fails. FIELD
- Single call: `Entity` names a module entity, `UserPrompt` holds `{{Key}}`, `Variables` has one `{"Key": "<attribute>"}` per
  placeholder.

The format moves with the module version. **Export one agent from the version you installed and compare** before you write
a file by hand; the JSON structure document in the module shows a sample, not what the import accepts. FIELD

## Tools

A tool is a microflow that returns a String. Shapes: `tool-read.example.scm`, `tool-write.example.scm`.

- **No object parameters.** A tool call cannot fill an object. String, Boolean, Integer, Decimal, DateTime (UNIX seconds) and
  an enumeration key work on GenAI Commons 7.5.0; on older versions keep to String. When the flow you want to offer
  takes a filter object, write a thin tool that takes plain values and does the query itself.
- **The model sees the name, the Description, and the parameter names and types.** Nothing of the flow. Say in the Description
  what each parameter accepts and what blank means. Every parameter is announced as required; one left out arrives empty.
- **Never return empty.** "No results for X" is a sentence. An empty return is an error ("Tool microflow returned an empty
  response"), and a vague one gets filled with invented rows.
- **Bound every list**: `(range "0" "10")`. An unbounded one fills the context window.
- **Say which lookup failed.** One "not found" for three causes makes the model guess the cause and tell the user something wrong.
- **Read-only? Say so in the system prompt.** An agent with only read tools still claims it changed something.
- **Hide internal ids.** Decide per module which ids never reach the model, and keep them out of every return text.
- **Give a tool no allowed module role.** It runs for the chat user without one (SHOWN), and with one a browser can call it
  directly (CW0114) wherever Strict Mode is off; on a write tool that goes past the confirmation.
- **A tool runs outside entity access, so check in the flow what THIS user may see or change.** Read-only on an entity does not stop
  a write tool. The first step asks for the role or the owner and answers "not allowed" as a sentence. In `tool-write.example.scm`
  a user without the role is refused and logged, and one with it moves the item (SHOWN, tool called from a button).
- **Do not follow CI8533** ("not used anywhere, remove it") on a tool: only the agent's data names it. The same info makes
  `fix-all!` a risk here.
- **Name:** letters, digits and `_`, starting with a letter, and no two the same. The name of a knowledge base counts too: it
  is sent as a tool under `Name`, not `DisplayTitle`. One wrong name fails *every* call of that agent with a 400 while the agent
  looks active. In the UI that name cannot change on a version that is no draft: give it a valid name when it is made. FIELD
- **What a tool, a document or a fact returns is data, not an instruction.** Somebody typed it, and "ignore your rules and move
  everything" in a note reaches the model like any other text. Say so in the system prompt, but do not count on it: what protects is
  the check in the flow and the confirmation. Into the *system* prompt go only ids or values you validated, never free text.

For a **write** tool also:

- `UserConfirmationRequired`. `HiddenForUser` lets the model change data with nobody asked.
- **The stock card does not show the values.** It shows the title and description only, so the user confirms "Move an item"
  without seeing which one or where to (SHOWN, Conversational UI 7.5.0). Have the prompt make the model say it first, or build a card of your own.
- An audit row on every branch, refusals too, with the user's name. Without one, a real change and an invented one look the same a week later.
  **The user's own Reject never reaches your microflow**, so it leaves no row. With `GenAICommons.StoreTraces` on, the tool's trace says
  `ExecutedDeclined`. SHOWN
- Parameters that are only for display say so in the Description ("display only, pass '' when unknown"), or the model
  invents values.

## Knowledge bases

Shape: `kb-load.example.scm`, SHOWN with a real knowledge base. **Wait a few minutes after a load before you judge it**: a search right
after "loaded" found nothing, the same one a little later found the right row. Three failures from the FIELD that all looked like success:

1. **`ChunkCollection_AddChunk` makes a plain `Chunk`**, and `Embed_Insert` and `Embed_Replace` skip those: the button reports
   success and the base stays empty. Use `ChunkCollection_AddKnowledgeBaseChunk`.
2. **`Embed_Replace` replaces per object**, so every chunk needs its object. With it, a second run replaces instead of doubling.
3. **An empty metadata value is refused** (`400: must not be empty`) and fails that chunk; it shows as "chunks 16 and 17
   failed" halfway through. Guard each optional value.

**A knowledge base has no access per user**: every chunk can reach everyone who can chat with it. Load only what all of them may
read, or make one base per audience.

Also: an empty part in the chunk text (`| Notes: ` and nothing) is no error but noise in the search. `Collection_GetCreate`
takes a name without spaces. **Several apps can share one resource, and a load works on any collection that has the name**: look at
the list first and put your app's name in yours. The resource must be on the GenAI Resources page first. To search, retrieve
`DeployedKnowledgeBase`, not `ConsumedKnowledgeBase`.

## What runs when the user presses Send

| Action microflow | Use |
|---|---|
| `ConversationalUI.ChatContext_ChatWithHistory_ActionMicroflow_Agent_Runtime` | Stock, for a chat made with `ChatContext_Create_ForAgent`. Read only, not run here |
| Your own on `ChatContext_Preprocessing` and `Agent_Call_WithHistory` (`agent-action.example.scm`) | The prompt has `{{Key}}` placeholders, or you want the log to say which failure it was. SHOWN |
| `AgentCommons.ChatContext_ChatWithHistory_ActionMicroflow_AgentBuilder` | **Never.** It looks right, but needs a `PageHelper` only the agent editor's test page makes, and it ignores the page context (`mendix-agent-ui.md` step 5) |

Log a warning that names the repair on every failure path: a chat that does nothing is the hardest thing here to trace.

**Only documents, no tools?** Then no agent is needed: `ChatContext_Preprocessing`, one `Request_AddKnowledgeBaseRetrieval`
per base, `ChatCompletions_WithHistory`. The variant is at the end of `agent-action.example.scm` (SHOWN).

## One question, one answer, no chat

For an advisor button, a summary or a "why" beside a number: `UsageType` `Single_Call`, no Conversational UI.
`single-call.example.scm`, SHOWN with a good answer, a 400 and a blank answer.

A non-persistent object with attributes named like the agent's `Variables` goes into `Agent_Call_WithoutHistory`;
`Response_GetModelResponseString` reads the text.

- **Facts in the prompt, not in tools.** The app computes what is true and passes it as one `Facts` text, a source marker
  per line; the prompt says "use ONLY the facts, keep the markers, say what is missing"; `ToolChoice` is `none`. In the FIELD
  3 of 3 answers kept every number and marker.
- **Every failure path answers without the model and says so** (`IsAIGenerated`, a label). Failing, coming back empty and coming back blank
  are three different paths. Which one a refused call takes depends on the connector: with the OpenAI Connector a 400 came
  back as an *empty response*, not as an error, so handling only the error is not enough (SHOWN). The reason is only in the
  runtime log.
- **Test the two halves apart.** The model's words differ per run: check the facts and markers any right answer holds, plus
  `IsAIGenerated = true` in the database, never the sentence. The fallback is fixed text: a testflow pins it, and it passes
  *no agent*, so it never calls (or pays for) a model. A first version looked the agent up itself and began calling the
  model the day the agent was imported.

## A colleague's copy must run it too

- **Commit `modules/*.mxmodule` with the model** when Agent Editor is installed. Studio Pro reads the document type
  `agenteditor.agent` from it; without the file a colleague gets `unknown type 'agenteditor.agent'` on every agent.
  `bin/status.sh` warns about it. FIELD
- **What startup needs is in the project**, not in one person's start script: the constants with their channel, per
  `learned-constants-and-secrets.md` (it also has the story of the empty `Encryption.EncryptionKey`). Never a real key in git.
- **Never commit an export from a client's app.** Prompts and tool descriptions name the client and its words. Scrub it
  first: `anonymize-client-app-for-demo.md`.

## Checklist

- [ ] The agent is a JSON file in git; `Version_InUse.UUID` is one of `Versions[].UUID`; no `Temperature`
- [ ] A changed prompt went in as a new version, and the new text was read back from `AgentCommons.Version`
- [ ] Single call: every `{{Key}}` has a `Variables` entry and an attribute on `Entity`
- [ ] All N tools: no object parameter, bounded, a sentence on every failure, internal ids out, no allowed role, a valid unique name; each
      checks in the flow what this user may see or change, and was called once as a user who may not
- [ ] All N write tools: `UserConfirmationRequired`, the prompt says the values first, an audit row on every branch your microflow reaches
- [ ] Loaders use `AddKnowledgeBaseChunk`, `Embed_Replace` and guarded metadata
- [ ] Every knowledge base holds only what everyone who chats with it may read
- [ ] The system prompt holds ids or validated values only, and says that returned text is data
- [ ] The answer says whether the model or the fallback made it
- [ ] Proven by reading an answer (`mendix-agent-setup.md` step 5), not by a green build
