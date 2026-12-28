# A live demo that drives itself, and that the presenter can take over

**Applies to:** an app that runs on the presenter's machine
**Purpose:** a script clicks through the real app while the presenter talks. A panel shows the next line to say, and the presenter can pause, take over, redo,
skip or stop at any moment.

**When:** a demo in a room or a call for which a film is too safe and clicking by hand is too risky. A film: `record-demo-video.md`.

Status: two field builds on an earlier toolkit (2026-10; 28 of 28 steps, with one app stopped halfway and a pause of 11 minutes), on macOS only.
**The toolkit has no ready-made autopilot: you write it for the app.** Not run on the Mendix CLI route.

## 1. The parts

| Part | What it does |
|---|---|
| Script | data, not code: scenes with a title, a user and steps; each step an id, a caption, why it matters, the line to say, the requirement it shows |
| Actions | one function per step id |
| App window | the real app in a visible browser, a drawn cursor, a caption bar |
| Panel | a second window: the scenes with a mark each, the current step, the line to say, the buttons |
| Control file | `pause`, `resume`, `redo`, `skip`, `restart`, `stop` as lines in a file that the script reads, so that a clicker or a test can press them too |

Every scene starts with an **anchor**: the right user on the right page. Without it, redo and skip start from an unknown place.

## 2. Signing in

`DEMO_PW=... bin/demo-login-tiles.sh` puts one button per demo user on the app's own sign-in page (`tests/users.json` says which). One press signs in, and no
password is typed or shown.

- **Only on this machine.** The script writes the password file only when the repository that holds the sign-in page ignores it, and stops when git gives an error. The buttons do not show on another address than localhost, but the file with the password would be on a server for anybody who knows its
  name. So `bin/mendix-gate.sh build release` and every build with `--keep` refuse while the tiles are there, and the package is read once more.
- After the demo: `bin/demo-login-tiles.sh --remove`.
- Several users in one demo: press another tile after signing out. Do not carry session cookies from one browser to another.

## 3. Rules that each broke a run once

1. **Every click goes through one function.** Pause, redo and stop work only there. After a pause it checks the session and the page again: the presenter
   clicked around.
2. **The same address is not the same page.** Mendix opens many pages without changing the address. Look for something that is only on that page.
3. **Sessions end.** A user who was idle for more than 8 minutes signs in again before the scene. Recognise the sign-in page and recover.
4. **Before each scene the app must answer.** Otherwise the panel names the app that is down and waits, instead of stopping with `fetch failed`.
5. **A step that needs something from a skipped step** finds it on the screen.
6. **Mark what the demo types** (`DEMO-...`), so that a reset finds it.
7. **Count honestly:** `passed X of N, failed F, not possible in the app G`. What the app cannot do is never a pass.
8. **The panel steals the keyboard** when it opens: ignore its keys for the first 3 seconds, or the run stands on pause at the start.
9. **Sign out yourself on stop.** Playwright closes the browser at a stop signal before your code runs (`handleSIGINT: false`, `handleSIGTERM: false`,
   `handleSIGHUP: false`).
10. **Word guard.** Words that may never be on the screen ("mock", a customer's name) are replaced while the demo runs, and the log counts each hit. Use a
    `MutationObserver` that writes only when the text really changes: one that writes at every change freezes the page (`learned-ham-runs.md`). A hit is a text
    to repair in the app afterwards, and the guard never hides that a part is a stand-in.

## 4. The clock and the seats of a runtime without a licence

- It stops by itself after 2 to 4 hours (`mendixcli-gotchas.md`, "Trial runtime licence"). **Restart less than an hour before the demo,** keep the data, and show the start time in the panel.
- It has 6 sessions. A closed browser gives none back, and neither does a sign-out that you did not check or, seen on 0.0.7-beta, a restart that keeps the data. `logout` of `tests/lib.js` (`bin/init-project.sh` makes that file from the toolkit's `project-bin/journeys-lib.js`) waits for the server's answer to the sign-out.
- Make one real call to each outside service on the day itself.

## 5. Prove it before the audience does

Run the whole demo without anybody at the keys. During that run, triggered by a line in the log and not by a timer: stop the app after one scene and start it again;
pause for 11 minutes and resume. Save one picture per scene and look at each.

**Done when** the last line says `N of N steps passed`, the stop and the long pause were both in that run, every session is signed out, and a person has pressed
pause, take over, redo and stop once.

**Portability.** The field builds placed windows, opened the browser and looked for processes with macOS commands. On Windows and Linux write those three parts
again and rehearse them. Find Playwright the way `bin/demo-polish.js` does, never by a fixed path.

## 6. The strongest ending: change the app in the room

Ask for a small change, make it, show it. On a **copy** of the project, never on the one the demo runs on. Choose something on one page, a column or a caption, and
keep a spare. Picture before; `bin/row.sh apply <row>` (it checks, saves and runs the check gate); restart; picture after. Rehearse this exact kind of change
with a clock beside it. A new attribute, a new role or a new page is for the next round, not for the stage.
