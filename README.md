# Pixel Garden: Irish Edition

A small, offline pixel-art gardening game for the phone: one year in an Irish back
garden, from 1 November to 17 October, with family cameos and a birthday ending.

- `docs/`: design, mechanics, art style and tech approach
- `art/test-sheets/`: early sprite tests
- `art/prototype/`: Python scripts that drew the first sprite test sheets
- `art/gen/sprites.py`: generates the plant and soil sheets in `public/sprites/` from `content/plants.json`, with a preview in `art/gen/preview.png`
- `art/gen/garden.py`: draws the garden backdrop for each season to `public/sprites/garden.png`
- `art/gen/family.py`: exports the family sprites from the prototype maps to `public/sprites/family.png`
- `flake.nix`: the pinned toolchain (Node 20, Elm 0.19.1, elm-format, Python with Pillow)
- `CLAUDE.md`: context for Claude Code

Keep this repository private: it describes family members.

## Running it

With Nix (flakes), `nix develop` gives the exact toolchain from `flake.lock`; without it, install Node 20 and Python 3 with Pillow.

```
nix develop        # optional: pinned Node, Elm and Python
npm ci
npm run dev        # http://localhost:5173, add ?week=24 to start mid-year, ?new to ignore the save
npm test           # elm-test
npm run build      # static site plus service worker in dist/
python art/gen/sprites.py   # redraw the generated plant and soil sprites
python art/gen/family.py    # re-export the family sprites
python art/gen/garden.py    # redraw the seasonal garden backdrops
```

Dev builds only: `+` cycles time x1 / x10 / x50, `P` pauses, keys `1` `2` `3` pick Seeds, Water, Hands.

The installed Elm compiler is 0.19.1 (there is no 0.19.3 release), so `elm.json` says 0.19.1.

## Licence

Code under MIT; art, story and docs under CC BY-NC 4.0. See [LICENSE](LICENSE).
