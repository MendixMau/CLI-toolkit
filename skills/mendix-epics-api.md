# The Mendix Epics board, through its API

**Applies to:** a project whose stories live on the Epics board of the Mendix portal
**Purpose:** read stories and epics, create them from a build plan, and move their status, without losing one silently.

**When:** somebody asks to put the plan on the board, to read stories from it, or to keep it in step with the build.

Status: checked against the published description on 2026-12-28 ([page](https://docs.mendix.com/apidocs-mxsdk/apidocs/epics-api/),
[spec](https://docs.mendix.com/openapi-spec/epics.yaml)). FIELD marks what an earlier project met and the spec does not say. **No call was made here: that needs a token.**

## Before the first call

- **Writing on the board is an action outside the project.** Show the list of stories and get a person's yes first; the team sees them at once. Reading needs no yes.
- A personal access token with the scopes `mx:epics:read` and, only to write, `mx:epics:write`. It stays outside git (`~/Mendix/.env`: `MX_PAT=`, `MX_APP_ID=`) and is never printed, not in
  the chat and not in a log. In a cloud session it is a secret of the environment.
- Read `/statuses` first. A status name that the project does not have is refused.

```bash
set -a; . ~/Mendix/.env; set +a
epics() { printf 'header = "Authorization: MxToken %s"\n' "$MX_PAT" |            # not on the command line, where other processes can read it
  curl -sS -K - -H 'Content-Type: application/json' -w '\nHTTP %{http_code}\n' "$@"; }
B="https://epics-api.mendix.com/v1/projects/$MX_APP_ID"
epics "$B/statuses"
epics "$B/stories?limit=100&offset=0"
epics -X POST "$B/stories" -d '[{"title":"Submit a request","description":"...","storyType":"Feature","storyPoints":3,"storyLevel":"Backlog"}]'
epics -X PATCH "$B/stories/PROJ-8" -d '{"storyStatus":"Done"}'
```

| Path | Can |
|---|---|
| `/stories` | GET, POST |
| `/stories/{storyId}` | GET, PATCH |
| `/stories/{storyId}/tasks` | GET, POST (a list of `title`, `isDone`) |
| `/epics` | GET, POST (one object: `name`, `objective`, `labels`, `assigneeId`) |
| `/epics/{epicUUID}` | PATCH, DELETE |
| `/statuses`, `/labels` | GET |

## What goes wrong

- **POST `/stories` takes a list, also for one story.** FIELD: one object instead of a list answered `{"items":[]}` and no error. So count: stories sent, stories in the answer.
- **207 is partly failed.** Read the code of each item.
- **A list stops at 20, at most 100.** Go on with `offset` until you have `totalStories`. *Failure: "the board has 20 stories" on a board with 70, and 50 made twice.*
- **Read `status`, write `storyStatus`.** `{"status":"Done"}` is refused (400).
- **An active story needs a status, and `Active` needs a sprint that runs.** Otherwise 400. The levels are `Active`, `NextSprint`, `InRefinement`, `Backlog`. No call puts a story in a chosen sprint: that is
  done in the portal.
- **PATCH answers 204 with an empty body.** Read the story again to see the change.
- **A story has a readable id** (`PROJ-8`) in its path, an epic its UUID. FIELD: a story's UUID in the path gives 404.
- **The link from a story to its epic is not in the published create and change calls.** FIELD: an earlier project sent `"epicId": "PROJ-EP-1"` (the readable id) with the create call, and deleted a story with
  DELETE. Neither is in the spec: try one story, read it back, then decide.
- 401: the token has expired or lacks the scope.

## Keeping the board and the plan in step

One side is the source, and that is the build plan (`brd-to-build-plan.md`). Put the row id in the story's title, look for it before you create, and never create a story that is there.
A story goes to Done when the row is closed with its proof, not when the script was written.

**Done when** `N of N` rows are on the board, counted by reading it back, 0 twice, and what was not sent is named.
