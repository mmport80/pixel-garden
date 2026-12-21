"""Generate the garden backdrop, one per season, to public/sprites/garden.png.

Each row of the sheet is the garden from canvas y 34 to 272 (180 x 238): grass,
the gravel path, timber frames for the five beds, the greenhouse, the kitchen
wall and window behind the windowsill slots, a boundary wall with ivy, a water
butt, and the patio. Rows follow content/seasons.json; colours start from
content/palettes.json and shift with the season, as docs/02-art-style.md asks
(the same garden redrawn by colour, not a new map). The slots themselves (soil
and plants) are drawn on top by the game, at the places in src/Ui/Layout.elm.

Run from the repo root:  nix develop -c python art/gen/garden.py
"""

import json
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
W, H, TOP = 180, 238, 34  # the backdrop covers canvas rows 34 to 271


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hexs(c):
    return '#%02x%02x%02x' % tuple(max(0, min(255, round(v))) for v in c)


def mix(a, b, t):
    ca, cb = rgb(a), rgb(b)
    return hexs(tuple(ca[i] + (cb[i] - ca[i]) * t for i in range(3)))


def ramp(base):
    """Five steps, hue-shifted: shadows lean blue, highlights lean yellow."""
    return [mix(base, '#1a2438', 0.55), mix(base, '#1a2438', 0.28), base,
            mix(base, '#f4eab0', 0.25), mix(base, '#fff6d0', 0.5)]


# season touches: frost-white tips in winter, leaf litter in autumn, blossom in spring
EXTRAS = {
    'late_autumn': {'litter': ['#8a4a22', '#b0662a'], 'puddles': True},
    'winter': {'frost': '#dfe8ee', 'puddles': True},
    'early_spring': {'flowers': ['#f0e070', '#f4f0e0']},
    'main_sowing': {'flowers': ['#f4f0e0', '#e8c547']},
    'summer': {'flowers': ['#e8c547', '#f4f0e0', '#d87aa0']},
    'autumn': {'litter': ['#c0702a', '#e09a3a', '#8a3a1e']},
}


class Canvas:
    def __init__(self):
        self.img = Image.new('RGBA', (W, H), (0, 0, 0, 255))
        self.p = self.img.load()

    def px(self, x, y, col):
        y -= TOP
        if 0 <= x < W and 0 <= y < H and col:
            self.p[x, y] = rgb(col) + (255,)

    def rect(self, x, y, w, h, col):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.px(xx, yy, col)

    def get(self, x, y):
        return hexs(self.p[x, y - TOP][:3])


CLUSTERS = [[(0, 0), (1, 0)], [(0, 0), (0, 1)], [(0, 0), (1, 0), (0, 1)],
            [(0, 0), (1, 0), (1, 1)], [(0, 0), (1, -1), (2, 0)]]


def speckle(c, rnd, x0, y0, w, h, cols, count, taken=None):
    """Small clusters that never touch, so the texture reads without orphan pixels."""
    taken = set() if taken is None else taken
    tries = 0
    while count > 0 and tries < count * 60:
        tries += 1
        sx, sy = rnd.randrange(x0, x0 + w - 2), rnd.randrange(y0 + 1, y0 + h - 1)
        cells = [(sx + dx, sy + dy) for dx, dy in rnd.choice(CLUSTERS)]
        near = {(x + a, y + b) for x, y in cells for a in (-1, 0, 1) for b in (-1, 0, 1)}
        if near & taken:
            continue
        col = rnd.choice(cols)
        for x, y in cells:
            c.px(x, y, col)
            taken.add((x, y))
        count -= 1
    return taken


def tuft(c, x, y, g):
    """A grass tuft lit from the top-left: dark base, light tip."""
    c.px(x, y, g[1]); c.px(x + 2, y, g[1]); c.px(x + 1, y, g[0])
    c.px(x, y - 1, g[3]); c.px(x + 2, y - 2, g[3]); c.px(x + 1, y - 1, g[2])


def draw(season, pal, rnd):
    c = Canvas()
    extra = EXTRAS.get(season, {})
    g = ramp(pal['ground'])
    path = ramp(pal['path'])
    wood = ['#3a2618', '#5e3f26', '#82593a', '#a87c52']

    # grass over the whole garden, tufts spread evenly
    c.rect(0, 34, 180, 192, g[2])
    taken = speckle(c, rnd, 0, 34, 180, 192, [g[1], g[3]], 150)
    for _ in range(70):
        x, y = rnd.randrange(2, 176), rnd.randrange(38, 224)
        tuft(c, x, y, g)

    # boundary wall down the left side: rendered block, capping lit from the left
    c.rect(0, 34, 5, 192, '#a39a8c')
    c.rect(0, 34, 1, 192, '#c4bcae')
    c.rect(4, 34, 1, 192, '#6e665c')
    for y in range(40, 226, 12):
        c.rect(1, y, 3, 1, '#8a8276')
    ivy = ramp(pal['foliage'])
    for y0 in (46, 104, 160):
        for k in range(14):
            x, y = rnd.randrange(0, 5), y0 + rnd.randrange(0, 22)
            c.px(x, y, ivy[rnd.choice([1, 2, 3])])
            c.px(x, y + 1, ivy[1])

    # the gravel path between the beds and the greenhouse
    c.rect(85, 34, 9, 192, path[2])
    c.rect(85, 34, 1, 192, path[1])
    c.rect(93, 34, 1, 192, path[3])
    speckle(c, rnd, 86, 34, 7, 192, [path[1], path[3], path[0]], 70)

    # five beds, each a timber frame round three slots (slots at x 8, 34, 60, y 40 + 30j)
    for j in range(5):
        y = 40 + 30 * j
        # drop shadow down and right seats the frame in the grass
        c.rect(8, y + 27, 80, 2, g[0])
        c.rect(87, y - 1, 1, 29, g[0])
        c.rect(6, y - 2, 81, 29, wood[1])
        c.rect(6, y - 2, 81, 1, wood[3])  # lit top edge
        c.rect(6, y - 2, 1, 29, wood[2])  # lit left edge
        c.rect(6, y + 26, 81, 1, wood[0])
        c.rect(86, y - 2, 1, 29, wood[0])
        for x in (32, 58):  # cross boards between slots
            c.rect(x, y, 2, 24, wood[2])
            c.rect(x + 1, y, 1, 24, wood[1])
        for x in (12, 44, 74):  # nail heads
            c.px(x, y - 2, wood[0])

    # the greenhouse (frame 98..174 x 42..118), glass over staging, shadow below right
    c.rect(100, 118, 76, 3, g[0])
    c.rect(174, 44, 3, 76, g[0])
    frame, frame_dark = '#f2f0e6', '#b8b6aa'
    c.rect(98, 42, 76, 76, frame)
    glass = mix(pal['sky'], '#e8f4f0', 0.65)
    if season == 'winter':
        glass = mix(glass, '#ffffff', 0.35)  # condensation
    c.rect(101, 45, 70, 70, glass)
    staging = ['#6e5236', '#8a6a48']
    c.rect(102, 46, 68, 68, staging[0])
    for y in range(47, 114, 4):
        c.rect(102, y, 68, 1, staging[1])
    # glazing bars between the four slots, and the lit and shaded frame edges
    c.rect(134, 45, 4, 70, frame)
    c.rect(101, 78, 70, 4, frame)
    c.rect(137, 45, 1, 70, frame_dark)
    c.rect(101, 81, 70, 1, frame_dark)
    c.rect(98, 117, 76, 1, frame_dark)
    c.rect(173, 42, 1, 76, frame_dark)
    for (x, y) in ((101, 45), (138, 45), (101, 82), (138, 82)):  # glints on the glass
        c.px(x + 1, y + 1, '#ffffff'); c.px(x + 2, y + 1, '#ffffff'); c.px(x + 1, y + 2, '#ffffff')
    if season == 'summer':  # the vent propped open
        c.rect(150, 40, 14, 3, frame_dark)
        c.rect(151, 41, 12, 1, '#5a6a70')

    # a water butt on the grass, lit from the top-left
    bx, by = 150, 132
    c.rect(bx + 2, by + 18, 14, 2, g[0])
    butt = ['#1e3a2c', '#2c5440', '#3e7254', '#5a9470']
    for x in range(bx, bx + 14):
        shade = butt[3] if x < bx + 3 else butt[2] if x < bx + 8 else butt[1] if x < bx + 12 else butt[0]
        c.rect(x, by + 3, 1, 15, shade)
    c.rect(bx, by, 14, 3, butt[1])
    c.rect(bx + 1, by + 1, 12, 1, '#4c7091' if season != 'winter' else '#c4dceb')  # water, ice in winter
    for y in (by + 7, by + 13):
        c.rect(bx, y, 14, 1, butt[0])
    c.rect(bx + 12, by + 14, 3, 2, '#8a8276')  # the tap

    # a little compost bin in the far corner
    cx, cy = 116, 150
    c.rect(cx + 1, cy + 12, 16, 2, g[0])
    for x in range(cx, cx + 16, 4):
        c.rect(x, cy, 3, 12, wood[2])
        c.rect(x, cy, 1, 12, wood[3])
        c.rect(x + 2, cy, 1, 12, wood[1])
    c.rect(cx, cy + 3, 16, 1, wood[0])
    c.rect(cx + 2, cy - 1, 12, 2, '#4a3428')

    # the kitchen wall (94..180 x 188..226) with the window the windowsill slots sit in
    render = ['#8a7a68', '#b09a84', '#c8b49c']
    c.rect(94, 186, 86, 40, render[1])
    c.rect(94, 186, 86, 2, render[2])
    speckle(c, rnd, 95, 188, 84, 37, [render[0], render[2]], 30)
    c.rect(97, 191, 81, 32, '#f2f0e6')  # window frame
    c.rect(98, 192, 79, 30, '#3c4a5a')  # dark glass of the kitchen
    c.rect(98, 192, 79, 2, '#56687a')
    for x in (124, 150):
        c.rect(x, 192, 2, 30, '#f2f0e6')
    c.rect(95, 222, 85, 3, '#d8d2c4')  # stone sill
    c.rect(95, 224, 85, 1, '#9a9284')

    # the step down to the patio, then concrete slabs with lit joints
    c.rect(0, 226, 180, 6, path[1])
    c.rect(0, 226, 180, 1, path[3])
    slab = ['#7e7c78', '#9a9894', '#b4b2ac', '#c8c6c0']
    c.rect(0, 232, 180, 40, slab[2])
    for row, y in enumerate(range(232, 272, 20)):
        off = 10 if row % 2 else 0
        for x in range(-20 + off, 180, 20):
            c.rect(x, y, 20, 1, slab[3])
            c.rect(x, y, 1, 20, slab[3])
            c.rect(x + 19, y, 1, 20, slab[1])
            c.rect(x, y + 19, 20, 1, slab[0])
    speckle(c, rnd, 0, 232, 180, 40, [slab[1], slab[3]], 40)

    # the season's own touches
    if 'flowers' in extra:
        for _ in range(26):
            x, y = rnd.randrange(96, 178), rnd.randrange(122, 184)
            if c.get(x, y) in (g[1], g[2], g[3]) and c.get(x + 1, y) in (g[1], g[2], g[3]):
                c.px(x, y, rnd.choice(extra['flowers']))
    if 'litter' in extra:
        ground = set(g) | set(path) | set(slab)
        for _ in range(60):
            x, y = rnd.randrange(0, 179), rnd.randrange(36, 270)
            if c.get(x, y) in ground and c.get(x + 1, y) in ground:
                col = rnd.choice(extra['litter'])
                c.px(x, y, col); c.px(x + 1, y, col)
    if 'frost' in extra:
        for _ in range(60):
            x, y = rnd.randrange(0, 179), rnd.randrange(36, 224)
            if c.get(x, y) in g:
                c.px(x, y, extra['frost'])
    if extra.get('puddles'):
        for (x, y, w) in ((20, 250, 12), (130, 258, 9)):
            c.rect(x, y, w, 3, '#6f8aa0')
            c.rect(x + 1, y, w - 3, 1, '#a8c0d0')
    return c.img


def main():
    seasons = json.loads((ROOT / 'content/seasons.json').read_text())
    palettes = json.loads((ROOT / 'content/palettes.json').read_text())
    sheet = Image.new('RGBA', (W, H * len(seasons)))
    for i, s in enumerate(seasons):
        sheet.paste(draw(s['id'], palettes[s['id']], random.Random(7)), (0, i * H))
    out = ROOT / 'public/sprites/garden.png'
    sheet.save(out)
    # preview: all seasons side by side at 2x
    prev = Image.new('RGBA', (W * len(seasons) + 4 * (len(seasons) - 1), H), (239, 230, 210, 255))
    for i in range(len(seasons)):
        prev.paste(sheet.crop((0, i * H, W, (i + 1) * H)), (i * (W + 4), 0))
    prev.resize((prev.width * 2, prev.height * 2), Image.NEAREST).save(ROOT / 'art/gen/garden-preview.png')
    print('wrote', out, sheet.size)


if __name__ == '__main__':
    main()
