# Mendix agent UI: the copilot side panel

**Applies to:** any Mendix CLI project that shows a Conversational UI chat.
**Purpose:** from wireframe to a working copilot panel, and the details that make it work. The agent, tools and
knowledge base behind it: `mendix-agents.md`. SHOWN, FIELD and NOT RUN mean what they mean there.

**You build the frame. Conversational UI builds the conversation.**

```
.copilot
  .c-head    yours: badge, title, subtitle
  .c-body    yours: the frame
    data view > ConversationalUI.Snippet_ChatContext_ConversationalUI_Bubbles    theirs: messages AND the input bar
```

Get that line wrong and the page has two input bars.

## 1. Wireframe first

An HTML wireframe in `design/wireframes/` on the same `ds.css` tokens as the rest of the app. The panel has more layout
choices than any other part of a usual app (dense header, wrapping starters, bubble width, where it scrolls), and they
cost far less to settle in HTML.

## 2. CSS in the shared stylesheet

`agents-examples/copilot.example.scss`. Tokens only, so the same panel fits a column, a dialog and a docked side bar.
**Grep every `var(--...)` in it in your own `ds.css`.** A blank app has none of these tokens, so the file starts with fallback
values that your own `:root` overrides: a token you name otherwise keeps the fallback, and the panel looks like another app.

| Rule | Why |
|---|---|
| `.copilot`: `display:flex; flex-direction:column; overflow:hidden` | rounds the corners of what Conversational UI draws inside |
| `.copilot`: **a height** | the message list takes the room that is left. Without a height that is **0 px**: the answer and the Confirm button are in the page and nobody can see or press them. SHOWN; a check that reads only text passes over it |
| `.c-body`: `flex:1; min-height:0` | the scroll belongs here. Without `min-height:0` the whole page scrolls |
| `.c-foot` | only in a static mock-up; the live input bar comes from Conversational UI |

Wireframe CSS and app CSS drift apart when different people edit them. Compare the two when a screen no longer looks like
its wireframe.

## 3. The snippet and its data source

`agents-examples/agent-snippet.example.scm`, SHOWN as a plain user.

1. **No `.c-foot`** in the live snippet.
2. **Class `chat-dataview--display-contents` on the data view.** Its own div otherwise breaks the flex chain and the message list
   never fills.
3. **`flex:1;min-height:0` on the body container as a style too**: the snippet may land in a column that does not pass it on.
4. **Starters come from the data source** (`SuggestedUserPrompt_Create`), so each page has its own. Hard-coded chips never change.
5. **Commit the chat with a plain commit** in the data source. `ChatContext_Commit` refreshes the client, which a data source
   may not (CW0040).
6. **Module roles.** A user who chats needs `GenAICommons.User`, `ConversationalUI.User` and the connector's User role. Without them
   it works for the administrator and is empty for everyone else.

## 4. Placement

The snippet takes the page's object as a parameter, so one snippet serves every page.

| Page | Panel |
|---|---|
| Overview or detail | 8 / 4 split |
| Dashboard | fixed height (about 420 px, `--copilot-height`) in the top row, so it does not stretch with what is below |

On a page that exists, change it in place through `apply`: make the content column 8 instead of 12, add a column 4 with the
snippet call, then `(save!)` and look at the page. Do not rebuild the page for it. What you left out (a hide button, say) goes in the
plan row as open, not in a comment.

## 5. The page's context must reach the model

The panel can look right and the agent can answer smoothly while it knows nothing about the record on screen. It reads as a
*quality* problem ("it asked which one I meant"), so it gets past every check above.

- **A message you create is not a message the model sees.** `Message_Create` does not commit, and the request is built from
  the messages in the database. An uncommitted one is simply not sent; no error, no log line.
- **Not in a message with role `system` either.** The model service refuses the whole request (`400 ... Unexpected role
  "system"`) and every question gets an `Error` bubble. FIELD
- **Append it to this chat's own ProviderConfig prompt.** `ChatContext_Create_ForAgent` makes one ProviderConfig per chat, so the
  change stays inside this conversation and the agent is untouched. `DS_ChatContext_Create` in the example does it; the
  text arrived in the request's system prompt (SHOWN). **Only an id, and only when it looks like one**: a name or a note is typed by
  somebody, and here the model takes it as an instruction. The rest it gets from a tool. Log a warning when there is no active ProviderConfig.
- **The action microflow decides whether that text is read.** One built on `ChatContext_Preprocessing` reads the ProviderConfig;
  `..._ActionMicroflow_AgentBuilder` reads the prompt of the agent version and drops yours in silence. Tools work either way, so two
  panels with different action microflows look equally healthy. After a switch, ask a question again that needs the context
  and one that needs a tool.

**Probe by reading the reply, not by counting bubbles.** A count passes an empty bubble, an `Error` bubble and a smooth
answer about the wrong record. Ask something that *needs* the page's record, wait for the answer, print all of it and read it. Take a screenshot
too: the 0 px list above only shows there. Find panels by part of the class (`[class*="mx-name-chatDataView"]`), not a
fixed list of names, or a renamed panel reads as missing.

## The stock popup (`layout-chat-popup`)

Three traps from a FIELD run and the module's theme source, not repeated here:

1. **The header text is the popup page's Title.** Change it there.
2. **The title is invisible**: background and text both use `var(--chat-header-color)`. In `theme/web/main.scss`, with a token:
   ```scss
   .layout-chat-popup .mx-window-header h4 { color: var(--header-text-color); }
   ```
3. **The width is a variable, not a rule**: `$pop-up-chat-width: 40vw;` in `theme/web/custom-variables.scss` (also
   `$pop-up-chat-height` and the offsets). It sets the side bar chat as well, so widening one widens both. Newer module versions also take
   `:root { --pop-up-chat-width: 40vw; }`.

Build the theme again before you judge either change.

## Checklist

- [ ] Wireframe exists, the snippet follows it, and the two stylesheets were compared
- [ ] All tokens in the panel's CSS exist in this app's `ds.css`; none still comes from the fallback block
- [ ] `.copilot` has a height; `.c-body` has `flex:1;min-height:0` in CSS and as a style
- [ ] No `.c-foot`; `chat-dataview--display-contents` on the data view
- [ ] Starters from `SuggestedUserPrompt_Create`
- [ ] Page context, ids only, in the chat's ProviderConfig prompt, and an action microflow that reads it
- [ ] On each of the N pages with a panel, as a **plain user**: a question that needs the record, the full reply read, a screenshot looked at
- [ ] Every write tool confirmed once by pressing Confirm in the browser, and the changed row read back
