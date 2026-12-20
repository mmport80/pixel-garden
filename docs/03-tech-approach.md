# Pixel Garden: Tech approach

Dec 20, 2026 · @John Orford

## Platform and stack

The game is an offline-first web app (a PWA) written in Elm 0.19.3 and drawn on an HTML canvas, with a thin JavaScript layer for sound, palette swaps and storage, and no game engine or server.

| Option | Fit | Why |
| --- | --- | --- |
| **Elm + elm-canvas + Vite (chosen)** | Best | The rules are already one pure step function, which is Elm’s `update`; seeded `elm/random` makes play-throughs replayable; custom types and exhaustive checks suit story beats and plant stages; tiny download |
| TypeScript + Canvas 2D + Vite | Good | Direct access to every browser API and the biggest ecosystem; purity and determinism have to be kept by discipline |
| Rust + macroquad compiled to WebAssembly | Good | Strong typing for the simulation; larger build and slower iteration on art and UI |
| Godot 4 web export | Weak | 30+ MB download and slow start on phones for a game this small |

**Targets:** iOS Safari 16+ and Chrome for Android 110+, portrait, 60 fps on a mid-range phone from 2020. Desktop browsers work too, for development and testing.

**Elm packages:** `elm/browser`, `elm/json`, `elm/random`, `joakin/elm-canvas` (drawing through its web component), and `elm-explorations/test` for tests.

**JavaScript side (about 300 lines):** the audio player, the palette-swap loader, save and load, haptics, and the service worker, all talking to Elm through ports. Tooling: Vite with `vite-plugin-elm`, `vite-plugin-pwa`, and `elm-review` for linting.

**Boundary rule:** all game rules and state live in Elm. JavaScript only does things Elm can’t (play sound, write storage, decode images) and never decides anything.

## Architecture overview

The simulation owns all game rules and state; every other module either feeds it input or reads the state and events it returns.

```mermaid
flowchart LR
  Input["Input<br/>pointer and keys"] -- taps --> Sim["Simulation<br/>pure Elm update<br/>10 ticks a second, seeded"]
  Content["Content<br/>tunable JSON files"] -- read at load --> Sim
  Sim -- state + events, every tick --> Render["Render<br/>elm-canvas, 180 x 320"]
  Sim --> UI["UI and HUD<br/>toasts and dialogue"]
  Sim --> Audio["Audio<br/>JS player via a port"]
  Sim --> Save["Save<br/>IndexedDB via a port"]
```

Render, UI and audio never change the state, and Save loads it back into the simulation at start-up.

## Simulation and time

The simulation is a pure, deterministic function of state, elapsed ticks and a seeded random generator, kept fully apart from drawing.

- **Two clocks.** Rendering runs on `requestAnimationFrame` (about 60 fps, delivered to Elm by Browser.Events.onAnimationFrameDelta). The simulation runs on a fixed step of 10 ticks per second, with an accumulator so a slow frame never changes the outcome.
- **Game time.** One game day is one calendar week, from 1 November to 17 October (51 weeks). Its real length depends on the season, from 30 to 90 seconds, read from seasons.json as ticks per week. Each week ends with a short dawn fade.
- **Time only runs while the game is open.** On resume there is no catch-up: the garden waits for the player. Backgrounding the tab pauses the clock (`visibilitychange`).
- **Weekly step.** Most plant and soil maths runs once at the start of each game week (growth, thirst, frost checks, story beats). Per-tick updates are only for animation, cameo movement and rain filling beds.
- **Random numbers.** One `elm/random seed` for the simulation, another for cosmetic effects, so particles never change the weather. The seed is stored in the save.
- **Events out, not callbacks.** The simulation returns a list of events (`Sprouted`, `FrostHit`, `MeterChanged`, `CameoArrives`). The UI, audio and meter layers read that list each tick.

```elm
step : GameState -> ( GameState, List GameEvent )
-- the simulation seed lives inside GameState, so a step depends only on its input
```

This makes balancing easy: a headless script can run hundreds of full play-throughs in seconds and report meter, rosettes, crop losses and play time.

## Rendering

Elm draws every frame into a 180×320 `elm-canvas` element, which CSS scales up by a whole number with `image-rendering: pixelated`, so pixels stay crisp.

- **Scaling.** `scale = floor(min(screenW / 180, screenH / 320))`, times `devicePixelRatio`. Leftover space becomes letterbox bars in the season’s sky colour. `imageSmoothingEnabled = false` on both canvases.
- **Draw order.** Ground tiles, bed soil, plants (sorted by y), characters and critters (sorted by y), buildings’ front faces, weather particles, time-of-day tint, HUD, dialogue.
- **Static layer cache.** Walls, paths and patio are pre-rendered once per season by the JavaScript loader into one background image, drawn as a single texture each frame. Only plants, sprites and particles redraw.
- **Palette swaps.** At load, the JavaScript loader pre-renders each sprite sheet once per season ramp map and hands the results to Elm as textures (only the five sheets that use seasonal ramps: tiles, both plant sheets, buildings and decor; 6 × 5 sheets at 256 × 256 px is about 8 MB). Switching season is then a pointer swap, not per-pixel work each frame.
- **Tint.** Time of day uses `globalCompositeOperation = 'multiply'` with a single coloured rectangle over the garden, not over the HUD.
- **Particles.** Particles are capped at 256 and kept as a plain list of records, so heavy rain stays cheap.
- **Budget.** Under 4 ms per frame on the target phone; draw calls stay below 400 per frame.

## Input

The game is played with one thumb: tap to act, drag to scroll the seed picker, and nothing needs a double tap or a long press.

- **Pointer Events** only (`pointerdown`, `pointerup`), which covers touch, mouse and pen, decoded in Elm with Html.Events.on. `touch-action: none` on the canvas stops the page from scrolling or zooming.
- **Hit testing** maps the screen point back to canvas pixels (divide by scale, subtract the letterbox offset), then to a tile. Tap targets are at least 16 × 16 canvas pixels, which is 48 px or more on screen at ×3.
- **Tap on a bed slot** applies the selected tool. The player character walks to the slot and plays the action; the result lands when the animation ends (about 400 ms). Taps during the walk are queued, up to 3.
- **Tool bar** taps change the tool. The current tool persists until changed.
- **Keyboard** for desktop testing: 1 to 5 select tools, arrow keys move a cursor, Space acts, P pauses.
- **Haptics.** `navigator.vibrate(10)` on harvest, sent through a port, where supported (Android); silently skipped on iOS.

## Audio

Music is composed in a chiptune tracker and shipped as pre-rendered loops; sound effects are short pre-rendered clips; both play through a small JavaScript player on the Web Audio API, which Elm drives through a port (play, stop, crossfade, volume).

- **Authoring.** Music in Furnace or a similar tracker set to a four-voice chip. Effects made in a tracker or an sfxr-style tool. Export everything to 44.1 kHz AAC (`.m4a`), which plays on both iOS and Android browsers.
- **Loading.** All clips are decoded once with `decodeAudioData` after the first tap; about 2 MB of audio in total.
- **iOS unlock.** The `AudioContext` is created or resumed inside the first `pointerdown` handler (the “Tap to start” on the title screen), since iOS blocks sound until a user gesture.
- **Mixer.** Three gain nodes: music, effects, ambience (rain and wind loops), into one master gain. Volumes and mute are saved with the settings.
- **Season changes** cross-fade music over 2 seconds. Loops carry a loop-start point, set via `AudioBufferSourceNode.loopStart`, so intros play once.
- **Pitch variation.** Each effect plays with `playbackRate` randomised by ±4% (from the cosmetic random stream) so repeated taps don’t sound mechanical.
- **Concurrency cap.** At most 8 effect voices; the oldest stops first.

## Data and content

All tunable content lives in JSON files under `content/`, decoded by Elm JSON decoders at start-up and in tests, so a bad file fails loudly, so balancing never needs a code change.

| File | Holds |
| --- | --- |
| `plants.json` | Every plant: stages, days per stage, water needs, hardiness, seasons, meter rewards, sprite indices |
| `seasons.json` | Season order, weeks, real seconds per week, growth multiplier, music track, ramp map name |
| `weather.json` | Per-season weighted table of weather events and their effects |
| `meter.json` | Every meter change by event, the thresholds for presents and the Garden Show |
| `cameos.json` | Characters, when they may appear, where they walk, and their lines per season and event |
| `hints.json` | Seasonal hint lines and the conditions that trigger them |
| `palettes.json` | Master palette and ramp maps (owned by the art side) |

A further file, `story.json`, holds the dated story beats: week, scene script, any action it waits for, meter reward and scrapbook caption.

Example plant entry:

```json
{
  "id": "potato",
  "name": "Potatoes",
  "kind": "veg",
  "tender": false,
  "sowSeasons": ["early_spring", "main_sowing"],
  "needsChitting": true,
  "stageWeeks": [2, 3, 5, 5],
  "waterPerDay": 1,
  "risks": ["frost_seedling", "blight"],
  "harvest": { "meter": 4, "icon": 12 },
  "sprite": { "sheet": "plants_veg", "row": 0 }
}
```

Text lines are kept in one `strings.en.json`, so another language could be added later without touching content files.

## Save and load

The game saves the whole `GameState` as versioned JSON, encoded in Elm and written to IndexedDB through a port, automatically, with no save button.

- **When.** At the start of every game week, after every story beat, on every harvest, and on `visibilitychange` to hidden (the phone locks or the app is switched away).
- **Where.** IndexedDB, key `save/v1`, with a copy in `localStorage` as a fallback (a save is under 200 KB, most of it scrapbook snapshots). The PWA requests persistent storage with `navigator.storage.persist()` so the browser doesn’t clear it.
- **What.** Calendar position, every bed slot (plant id, stage, days in stage, water level, flags), meter value, presents earned, Garden Show wins, cameo cooldowns, both random seeds and their positions, story beats already played, the scrapbook, and settings.
- **Versioning.** Each save carries `version`. A list of migration functions upgrades old saves step by step on load, so updates never wipe a garden.
- **Safety.** Write to a temporary key, then swap, so a crash mid-save can’t corrupt the garden. A corrupt save falls back to the last good copy, then to a new garden.
- **Export.** A pause-menu option copies the save as a text string, and an import box restores it, so a garden can move to a new phone without accounts.

## Story scenes and scrapbook

Story beats are short scripts run by a small scene player on top of the normal game, and the scrapbook is a set of tiny snapshots of the garden canvas.

- **Scene scripts.** Each beat in `story.json` is a list of steps: `say` (portrait, line), `walk` (character, tile), `place` (prop such as bunting or cake), `wait_for` (an action such as sowing garlic), `sound`, `snapshot`. The scene player runs one step at a time and pauses the simulation clock.
- **Skipping.** A tap fast-forwards to the end of the current scene, applying its props and rewards, so skipping never breaks state.
- **Snapshots.** A `snapshot` step copies the 176 × 256 garden area from the offscreen canvas, stores it as an indexed PNG (3 to 6 KB) with a caption and date, and adds it to the scrapbook. About 20 snapshots a year.
- **Ending.** The birthday ending plays the snapshots in order as a slideshow, then the closing card (text from `strings.en.json`), then credits.
- **Dynamic content.** The harvest table and the Show entry read the real harvest log, so the ending shows what she actually grew.

## Project structure, build and testing

One repository, one Vite project; the Sim modules use no ports or browser packages, so it runs in tests and scripts unchanged.

```
pixel-garden/
  content/            JSON content files (plants, seasons, weather, meter, cameos, story, hints, strings)
  assets/             PNG sheets, Aseprite sources, audio
  src/
    Sim/              pure rules: State, Step, Calendar, Plants, Weather, Meter, Cameos, Story
    Render/           sprites, layers, particles, scaling (elm-canvas)
    Ui/               HUD, tool bar, seed picker, dialogue, scrapbook, title screen
    Content.elm       JSON decoders for content/
    Ports.elm         audio, save, haptics, image loading
    Main.elm          Browser.element wiring
  js/
    main.js           boots Elm and wires the ports
    audio.js          Web Audio player
    palette.js        palette-swap loader
    save.js           IndexedDB store, migrations, export and import
  tools/
    Simulate.elm      headless Platform.worker, run under Node for balance stats
  tests/              elm-test suites
```

- **Build.** `vite build` produces static files plus the service worker. Assets are cached on first load, so the game then works fully offline.
- **Hosting.** Any static host (GitLab Pages, GitHub Pages or similar). HTTPS is required for the PWA install.
- **CI.** On every push: `elm make, elm-review, elm-test`, 200 headless play-throughs per player bot, failing if any tuning target from the mechanics doc is missed, then deploy the main branch.
- **Tests.** Unit tests for growth maths, frost and blight rules, meter changes, save migrations and the calendar. A golden test runs a fixed seed for one year and compares the event log to a stored snapshot.
- **Debug tools** (dev builds only): a speed-up key (×10 time), a season jump, a jump to any story beat, a weather picker, and an overlay showing soil moisture numbers.

## Milestones

The build goes in five steps, each ending in something playable on a phone.

1. **Skeleton.** Canvas scaling, game loop, one bed, tap to plant and water one crop, save and load. Exit: a potato grows from seed to harvest on a real phone.
2. **Full garden.** All beds, greenhouse, paths, the calendar and six seasons, palette swaps, all plants from `plants.json`. Exit: a whole year passes with seasonal visuals.
3. **Climate and meter.** Weather tables, frost, wind, blight, waterlogging, fleece cover, the Garden Health meter and its messages. Exit: the headless simulation hits its target bands.
4. **Life.** Story beats and birthdays, cameos, the cat and the neighbour, hints, gardener’s jobs, presents, the Garden Show and the birthday ending. Exit: someone who doesn’t play games gets from 1 November to 17 October without help.
5. **Polish.** Music, effects, juice, title screen, scrapbook slideshow, PWA install and offline mode, export and import. Exit: installs from the home screen and plays in flight mode.
