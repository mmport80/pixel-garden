# Pixel Garden: Irish Edition

A one-play-through pixel-art gardening game, made as a personal gift. The player (the
sister) gardens an Irish back garden for one year, from 1 November to her birthday on
17 October, in about an hour of play on her phone. She is a gardener, not a gamer.

## Read these first

The docs in `docs/` are the spec. When they disagree, the more specific doc wins:

1. `docs/04-core-loop.md`: the second-pass core loop (turn-based weeks, daylight, jobs,
   weeds and slugs, requests). It replaces the real-time clock, tool bar and pacing in 01.
2. `docs/01-game-mechanics.md`: rules, numbers, calendar, story beats. Authoritative for gameplay.
3. `docs/02-art-style.md`: resolution, palette, sprites, drawing guidelines, asset list.
4. `docs/03-tech-approach.md`: stack, architecture, save format, project layout, milestones.
5. `docs/00-design.md`: the original one-page design; a summary of the above.

## Stack

- Elm 0.19.3 for all game rules, state, screens and story scenes.
- A thin JavaScript layer (about 300 lines) for Web Audio, palette-swap loading,
  IndexedDB saves, haptics and the service worker, talking to Elm through ports.
- `joakin/elm-canvas` for drawing, Vite with `vite-plugin-elm` and `vite-plugin-pwa`.
- Tests with `elm-test`, linting with `elm-review`.

## Rules for this codebase

- The simulation (`src/Sim/`) is pure: no ports, no browser packages. One step is
  `step : GameState -> ( GameState, List GameEvent )`, with the random seed inside the state.
- JavaScript never decides anything. It plays sound, stores data and decodes images.
- All tunable numbers live in `content/*.json`, decoded at start-up; never hard-code them.
- Art is drawn at 1x on a 180 x 320 portrait canvas, 16 x 16 tiles, integer scaling only,
  nearest-neighbour, no smoothing, every sprite on whole pixels.
- No accounts, servers, analytics or network calls. It must work offline.
- The game can't be lost: keep the meter floor and the fixed story weather.

## Art status

- `art/prototype/*.py` draw placeholder sprites as pixel maps with Pillow
  (`python3 sheet3.py` renders all three sheets). Use them as placeholder art until real
  sprites are drawn in Aseprite.
- `art/test-sheets/` shows the progression. The family silhouettes are settled:
  sister = red ponytail, husband = dark hair, glasses and a coffee mug, son = red hair,
  half her height.
- Plants and tiles can be generated; the family sprites will be redrawn by hand.

## Where to start

Milestone 1 in the tech doc: canvas scaling, the game loop, one bed, plant and water one
potato from seed to harvest, save and load, running on a real phone.

## Open questions

- The wording of the closing message from her brother at the end.
