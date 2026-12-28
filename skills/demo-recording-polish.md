# How a demo film moves: 60 frames a second, a visible cursor, a still camera

**Applies to:** a film made with Playwright, after `record-demo-video.md` has settled what is in it
**Purpose:** smooth motion, a pointer the viewer can follow, scrolling that glides, and a camera that stays on the full page.

**When:** you write or change the recording script of a film; or somebody said that it looks jerky, that the scroll jumps, that the zooming makes them
dizzy, or that a table cannot be read. Not for test evidence.

Tool: `bin/demo-polish.js`. It needs Playwright and ffmpeg. Status: the camera rules are tested without a browser
(`tests/wave2/test-demo-polish.sh` in the toolkit); one take of a clickable prototype was recorded and rendered on Linux on 2026-12-28 (10 seconds of film,
12 seconds to render). The figures of a Mendix page below are from an earlier toolkit on macOS. Windows: not run.

## The method

```js
const polish = require('../bin/demo-polish.js');                 // a script in tests/
const browser = await polish.playwright().chromium.launch({args: polish.launchArgs(2)});
const ctx = await browser.newContext({viewport: {width: 1920, height: 1080}, deviceScaleFactor: 2});
await polish.prepare(ctx);                                       // cursor, click ring, scroll helper; they survive a new page
const page = await ctx.newPage();
// sign in and go to the first page, off camera
const rec = await polish.startCapture(page, {dir: 'film/take1'});
await polish.click(page, page.locator('.mx-name-btnNew'));       // glide, pause, ring, click, park the cursor at the side
await polish.scrollTo(page, page.locator('.mx-name-grid'));      // eased, on the page's real scroll container
await polish.focus(page, page.locator('.mx-name-small'));        // "this may earn a zoom": the planner decides
await rec.stop();
await browser.close();
await polish.render('film/take1', 'film/take1.mp4');             // or assemble(): the same frames without a camera
```

- **`launchArgs(2)` is not optional.** `deviceScaleFactor` alone still gives frames of 1920 x 1080, and a zoom is soft. Check `frameSize` in what
  `rec.stop()` returns: 3840 x 2160.
- **The camera works after the take.** A CSS zoom in the page moves fixed bars, breaks popups and moves the next click. The recorder only writes down
  what was clicked and where, so another framing is another render, not another take.
- A take folder without a single frame is an error (exit 1), never an empty film.

## Camera rules

The owner of the first films said about a camera that kept moving: "very hard to follow". So:

1. **Highlight first.** Show the full page and outline what the line names for 2 to 4 seconds. Your own script draws the outline.
2. **Zoom only where text cannot be read** on the full page: small cells, a status chip, a footnote. Never for drama, never on each click.
3. **At most 2 zooms in a take, at most 1.4 times.** The planner refuses the rest and lists each refusal in `shots.json` under `skipped`, with the
   reason. Read that list: every row is a beat that needs its outline.
4. No zoom in the first 1.5 seconds, and every take ends on the full page. The camera is back before the page scrolls.
5. A target at the edge of the page gets no zoom: it cannot stand in the middle.

The cursor parks at the side between steps, so it never covers what the viewer reads. Keep its colour away from the colour of your outline: an orange ring on an
orange outline was invisible.

## Check

```bash
node bin/demo-polish.js stats film/take1          # frames and the gaps between them while something moved
ffprobe -v error -select_streams v -show_entries stream=avg_frame_rate,width,height,nb_frames -of compact film/take1.mp4
```

The file says 60 frames a second whatever the page did; the gaps in `stats` are the true smoothness (a Mendix page: half of them within 23 ms, measured before).

Look at five frames: in a scroll, at a click, in each zoom, with the cursor at rest, and the last one.

| You see | Cause |
|---|---|
| soft text in a zoom | `launchArgs(2)` is missing |
| the caption bar twice, or zoomed | render with `{keepBottom: <height of the bar>}` |
| a zoom that never came | its reason is in `shots.json`, `skipped` |
| a zoom on a page that has scrolled on | the script scrolled by itself; use `scrollTo` |
| `scrollTo` does nothing | the page has nothing below the fold |

**Done when** five of five frames are as described, 0 zooms are past 1.4, and the last frame shows the full page.
