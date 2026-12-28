# A demo film: a recording somebody wants to watch

**Applies to:** any Mendix CLI project whose app runs on this machine
**Purpose:** a film that opens on the app, says what is on the screen when it is on the screen, and claims nothing that the picture does not show.
How the picture moves (cursor, scroll, zoom) is `demo-recording-polish.md`. A demo that runs live, in the room, is `live-demo-autopilot.md`.

**When:** somebody asks for a demo film or a walkthrough; or a film came back with "nothing happens for the first 20 seconds", "you do not
explain the steps" or "I cannot see where it clicks".

**Not the judge's video.** `bin/judge-video.js` proves that a journey runs; it refuses before the pre-judge gate and nobody has to enjoy it
(`build-judge.md`). This film sells or explains. It is never test evidence and never fails a build.

Status: the rules come from field films on an earlier toolkit (2026-09 and 2026-10). `bin/demo-polish.js` was run here on a clickable prototype
(2026-12-28). **Not run here: a film of a running Mendix app on the Mendix CLI route.**

## Before you record

1. **Write the shooting script:** 25 to 35 beats, 90 to 150 seconds per role, in the order of a user's day, not of the menu. Open with the
   app's name and the role, close with signing out. Show the script to the person who asked before you record.
2. **Decide for each outside service: up or down in this film.** List every one that the path touches (mail, REST, a login provider) and prove its
   state. *Failure: a mail server that nobody had started put "Connection refused" over the screen, right after the step that should feel like
   success. The recorder still ended with exit 0.*
3. **Same data every take.** Remove what earlier takes made, seed on a business key and not on an object id, and undo what the tour itself
   switches (a favourite that is still on hides the "Favourite" button, and the step is gone from the film).
4. **Film first, then run the test suites.** A suite that resets data destroys the state that the rehearsal built. *Failure: the narration said
   "three apps" and the film showed two.* Keep a copy of the state after the rehearsal: a database dump, treated as a secret.
5. **Users and sign-in:** `tests/users.json` and `$DEMO_PW` from the session. A film shows no password: sign in before the capture starts.

## The rules of the film

1. **Open on the app.** `startCapture` of `demo-polish.js` starts when you call it, so call it when the first page is there. Playwright's own
   `recordVideo` starts with the browser context and gives 10 to 20 blank seconds; its clock does not follow the wall clock, so a cut by the clock
   lands in the wrong place (13 seconds measured, 28 in the film).
2. **Two captions per step.** Before the click, short, what you are about to do ("Next, the schedule", 1.2 to 1.5 s). After the new screen is there,
   what the viewer sees and why it matters (2.2 to 2.8 s). *Failure: "Opening a request" still stood over a page that had been open for four seconds.*
3. **The caption bar covers nothing.** Give it a fixed height and lift the app's own bottom bar by the same amount.
4. **A caption must be seen to change:** a step number, a short fade, a bar that runs for the time it stays. The number only, never "25/34": the total
   is guessed before the film is final.
5. **Time to read:** words / 2.5 plus 0.6 seconds. A warning the viewer has to take in: 3.2 to 4 seconds.
6. **Scroll** where the page goes on below the fold, down and back up. A film that never scrolls is a set of screenshots.
7. **Show a change, do not claim it:** before, action, after. The landing caption names what changed.
8. **Mark the choice, not the control.** In a list or a radio group, put the marker on the option, hold 600 ms, click, hold 450 ms. *Failure: eight fields
   filled in with no visible choice; the viewer took it for a playback.*
9. **Only paths a user has.** A page without a menu item is not opened by its address; say that it is missing. A known fault on the path is filmed
   and captioned. When the machine and not the app is the cause, say which and what you checked.
10. **Length is a matter for the cut.** Record at human speed. Afterwards speed up the whole film by at most 1.2 (1.6 is where nobody can read it any
    more: `ffmpeg -i in.mp4 -vf "setpts=PTS/1.15" -an out.mp4`), or take out a whole part. Never shorten the pauses.

## The recording script

- `isVisible()` looks once and does not wait. Use `waitFor({state: 'visible'})`; count each step that was skipped, print the count as the last line and
  end with a non-zero exit. *Failure: four beats were skipped, only logged, and the film was delivered.*
- Find a row by a value that the grid shows, not by a key that only the script knows.
- Check the address and the users before the browser opens. Keep recording and rendering apart, so that a crash in the render costs no new take.
- Sign out at the end, also after a crash: a runtime without a licence has 6 sessions, and a closed browser does not give one back.

## Check it before anybody else does

**Every spoken or written claim against its frame.** One row per line: time, line, what it claims (number, name, role, status), what the frame shows.
Pull each frame (`ffmpeg -ss <t> -i film.mp4 -frames:v 1 f.png`) and look at it. *Failure: a contact sheet had passed a film in which five lines were wrong: a count
that differed by one, a wrong role, "answered" beside a card that said "not answered yet".*

**Still picture.** `ffmpeg -i film.mp4 -vf freezedetect=n=-60dB:d=1.5 -map 0:v -f null - 2>&1 | grep freeze` names each stretch where nothing moves (the
answer comes on stderr). Cut a stretch without a voice or a caption down to about 1.5 seconds.

**Quiet time.** Seconds with a voice or a caption, divided by the length: aim for 55 to 65%, cut above 70%.

**Done when**
- frame 0 shows the app, and the frames after each save show no error window;
- `N of N lines checked, 0 wrong`; `0 steps skipped of N`;
- the file is an `.mp4` (H.264, `+faststart`): many chat tools and phones do not play `.webm`;
- it is outside git, unless the owner wants it there: a film is large and shows data. Sending it to somebody outside: `share-demo-package.md`.
