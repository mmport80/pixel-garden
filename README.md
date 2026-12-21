# Pixel Garden: Irish Edition

A small, offline pixel-art gardening game for the phone: one year in an Irish back
garden, from 1 November to 17 October, with family cameos and a birthday ending.

- `docs/`: design, mechanics, art style and tech approach
- `art/test-sheets/`: early sprite tests
- `art/prototype/`: Python scripts that draw the placeholder sprites (`pip install pillow`)
- `CLAUDE.md`: context for Claude Code

Keep this repository private: it describes family members.

## Running it

```
npm install
npm run dev        # http://localhost:5173, add ?week=24 to start mid-year, ?new to ignore the save
npm test           # elm-test
npm run build      # static site plus service worker in dist/
```

Dev builds only: `+` cycles time x1 / x10 / x50, `P` pauses, keys `1` `2` `3` pick Seeds, Water, Hands.

The installed Elm compiler is 0.19.1 (there is no 0.19.3 release), so `elm.json` says 0.19.1.
