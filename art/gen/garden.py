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

    # the greenhouse (frame 98..174 x 42..118): an aluminium frame round tinted glass,
    # wooden staging under the four slots, a ridge down the middle and a glass door at
    # the front, so it reads as a greenhouse and not a window
    alu = ['#5e646c', '#8a9098', '#b8bec4', '#e4e8ec']
    c.rect(100, 126, 76, 3, g[0])  # shadow
    c.rect(174, 44, 3, 84, g[0])
    glass = mix(pal['sky'], '#bfe6e0', 0.55)
    if season == 'winter':
        glass = mix(glass, '#ffffff', 0.35)  # condensation
    c.rect(98, 42, 76, 84, alu[2])
    c.rect(101, 45, 70, 70, mix(glass, '#5a4a3a', 0.55))
    staging = ['#5a4028', '#7a5a3a', '#9a7a52']
    for (sx, sy) in ((102, 46), (136, 46), (102, 80), (136, 80)):  # benches under the slots
        c.rect(sx, sy, 34, 34, staging[1])
        for y in range(sy + 1, sy + 34, 3):
            c.rect(sx, y, 34, 1, staging[2])
        c.rect(sx, sy + 33, 34, 1, staging[0])
    # glass tint over the inside: light diagonal reflections on each pane
    for (px0, py0) in ((101, 45), (138, 45), (101, 82), (138, 82)):
        for k in range(0, 33):
            for d in (0, 1):
                x, y = px0 + k + d, py0 + 32 - k
                if px0 <= x < px0 + 33 and py0 <= y < py0 + 33 and (k // 4) % 3 == 0:
                    c.px(x, y, mix(c.get(x, y), '#ffffff', 0.35))
        c.px(px0 + 1, py0 + 1, '#ffffff'); c.px(px0 + 2, py0 + 1, '#ffffff'); c.px(px0 + 1, py0 + 2, '#ffffff')
    # frame: outer edges lit top-left, the ridge down the middle, the cross bar
    c.rect(98, 42, 76, 2, alu[3]); c.rect(98, 42, 2, 84, alu[3])
    c.rect(172, 42, 2, 84, alu[1]); c.rect(98, 124, 76, 2, alu[0])
    c.rect(134, 42, 4, 76, alu[2]); c.rect(134, 42, 1, 76, alu[3]); c.rect(137, 42, 1, 76, alu[0])
    c.rect(98, 78, 76, 4, alu[2]); c.rect(98, 78, 76, 1, alu[3]); c.rect(98, 81, 76, 1, alu[0])
    for x in range(100, 172, 6):  # ridge cap bolts along the top
        c.px(x, 43, alu[1])
    # the front: a low glass wall with a sliding door in the middle
    c.rect(100, 116, 72, 8, mix(glass, '#ffffff', 0.15))
    c.rect(100, 116, 72, 1, alu[1])
    c.rect(127, 115, 18, 10, alu[2])
    c.rect(129, 117, 14, 7, mix(glass, '#ffffff', 0.3))
    c.rect(136, 117, 1, 7, alu[1])
    c.px(134, 120, alu[0]); c.px(134, 121, alu[0])  # handle
    c.px(130, 118, '#ffffff')
    if season == 'summer':  # the roof vent propped open
        c.rect(150, 39, 16, 3, alu[1])
        c.rect(151, 40, 14, 1, '#3a4248')

    # a compost bay of slatted boards, the heap in it, scraps on top and a fork in it
    cx, cy = 98, 134
    c.rect(cx + 2, cy + 22, 26, 2, g[0])
    c.rect(cx, cy, 26, 22, wood[1])
    heap = ['#2e2018', '#4a3424', '#6a4c32', '#8a6644']
    for y in range(cy + 3, cy + 20):
        for x in range(cx + 3, cx + 23):
            d = ((x - (cx + 13)) / 10.5) ** 2 + ((y - (cy + 13)) / 8.5) ** 2
            if d <= 1:
                c.px(x, y, heap[1] if (x * 7 + y * 3) % 5 else heap[0])
                if d < 0.45 and (x + y) % 3 == 0:
                    c.px(x, y, heap[2])
                if d < 0.15:
                    c.px(x, y, heap[3])
    for (x, y, col) in ((cx + 9, cy + 9, '#e8902a'), (cx + 10, cy + 9, '#e8902a'), (cx + 15, cy + 11, '#7ab040'),
                        (cx + 16, cy + 12, '#7ab040'), (cx + 12, cy + 15, '#f0ece0'), (cx + 7, cy + 14, '#c84a3a'),
                        (cx + 18, cy + 8, '#d8c040'), (cx + 13, cy + 7, '#7ab040')):
        c.px(x, y, col)
    for side in (cx, cx + 23):  # posts and slats, lit on the left
        c.rect(side, cy, 3, 22, wood[2]); c.rect(side, cy, 1, 22, wood[3]); c.rect(side + 2, cy, 1, 22, wood[0])
    for y in (cy, cy + 19):
        c.rect(cx, y, 26, 3, wood[2]); c.rect(cx, y, 26, 1, wood[3]); c.rect(cx, y + 2, 26, 1, wood[0])
    for x in range(cx + 4, cx + 23, 5):
        c.px(x, cy + 20, wood[0])
    # the fork: a handle leaning out of the heap and its tines in it
    for k in range(9):
        c.px(cx + 20 - k // 3, cy - 4 + k, '#b08850' if k else '#5a3a22')
    c.rect(cx + 16, cy + 5, 4, 1, '#9aa0a8')
    for x in (cx + 16, cx + 18):
        c.px(x, cy + 6, '#9aa0a8')

    # the water butt: a ribbed green barrel with a lid, a brass tap, and the watering
    # can waiting by it, so water reads as water
    bx, by = 154, 132
    c.rect(bx + 3, by + 24, 18, 3, g[0])
    butt = ['#163024', '#244a36', '#346a4c', '#4c8a64', '#74ac84']
    for x in range(bx, bx + 18):
        t = (x - bx) / 17
        shade = butt[4] if t < 0.12 else butt[3] if t < 0.35 else butt[2] if t < 0.7 else butt[1] if t < 0.9 else butt[0]
        c.rect(x, by + 4, 1, 21, shade)
    for y in (by + 9, by + 16, by + 22):  # ribs
        for x in range(bx, bx + 18):
            c.px(x, y, mix(c.get(x, y), '#0a1a14', 0.35))
            c.px(x, y - 1, mix(c.get(x, y - 1), '#ffffff', 0.12))
    c.rect(bx - 1, by, 20, 5, butt[2])  # the lid, an ellipse seen from above
    c.rect(bx, by - 1, 18, 1, butt[3]); c.rect(bx - 1, by + 4, 20, 1, butt[0])
    c.rect(bx + 2, by + 1, 14, 3, '#5a8ab0' if season != 'winter' else '#d8eaf4')  # water, or ice
    c.rect(bx + 3, by + 1, 5, 1, '#a8d0ec' if season != 'winter' else '#ffffff')
    c.rect(bx + 18, by + 18, 3, 2, '#c8a040'); c.px(bx + 20, by + 20, '#8a6a20')  # brass tap
    c.px(bx + 20, by + 21, '#7ab0d8')  # a drip
    # the watering can: galvanised, a long spout with a rose, a handle over the top
    wx, wy = 134, 146
    c.rect(wx + 2, wy + 11, 14, 2, g[0])
    can = ['#5a6470', '#8a96a2', '#b4c0cc', '#dce4ec']
    c.rect(wx + 2, wy + 3, 10, 9, can[1]); c.rect(wx + 2, wy + 3, 3, 9, can[2]); c.rect(wx + 10, wy + 3, 2, 9, can[0])
    c.px(wx + 3, wy + 4, can[3])
    for k in range(6):  # spout
        c.px(wx + 12 + k, wy + 9 - k, can[1]); c.px(wx + 12 + k, wy + 10 - k, can[0])
    c.rect(wx + 17, wy + 2, 3, 3, can[2]); c.px(wx + 18, wy + 3, can[0])  # rose
    for x in range(wx + 3, wx + 11):  # handle
        c.px(x, wy, can[2])
    c.px(wx + 3, wy + 1, can[2]); c.px(wx + 3, wy + 2, can[2]); c.px(wx + 10, wy + 1, can[1]); c.px(wx + 10, wy + 2, can[1])

    # a garden bench, with E's coffee mug on it
    bx, by = 112, 168
    c.rect(bx + 2, by + 10, 30, 2, g[0])
    for y, col in ((by, wood[3]), (by + 1, wood[2]), (by + 3, wood[3]), (by + 4, wood[2]), (by + 6, wood[2]), (by + 7, wood[1])):
        c.rect(bx, y, 30, 1, col)
    for x in (bx + 1, bx + 27):
        c.rect(x, by + 8, 2, 3, '#3a3a3a')
    c.rect(bx + 21, by + 1, 4, 4, '#f2f0e6'); c.rect(bx + 22, by + 1, 2, 1, '#4a2e1e'); c.px(bx + 25, by + 2, '#f2f0e6')
    c.px(bx + 24, by + 4, '#b8b6aa')

    # the kitchen wall (94..180 x 186..226) and its window, with curtains and a warm
    # light inside, the windowsill slots on the sill
    render = ['#8a7a68', '#b09a84', '#c8b49c']
    c.rect(94, 186, 86, 40, render[1])
    c.rect(94, 186, 86, 2, render[2])
    speckle(c, rnd, 95, 188, 84, 37, [render[0], render[2]], 30)
    c.rect(97, 191, 81, 32, '#f2f0e6')  # window frame
    for y in range(192, 222):  # glass: dusk blue at the top to the kitchen's lamp glow
        t = (y - 192) / 29
        c.rect(98, y, 79, 1, mix('#3c4c64', '#a07850', t * 0.7))
    for x0 in (98, 124, 150):  # reflections on each pane
        for k in range(10):
            c.px(x0 + 3 + k, 193 + k, mix(c.get(x0 + 3 + k, 193 + k), '#ffffff', 0.25))
    gingham = ['#c84a4a', '#f0e8e0']
    for (x0, w) in ((98, 4), (173, 4)):
        for y in range(192, 214):
            for x in range(x0, x0 + w):
                c.px(x, y, gingham[(x // 2 + y // 2) % 2])
        c.rect(x0, 213, w, 1, '#8a2a2a')
    c.rect(97, 191, 81, 1, '#ffffff')
    for x in (124, 150):
        c.rect(x, 192, 2, 30, '#f2f0e6'); c.rect(x + 1, 192, 1, 30, '#c8c4b8')
    c.rect(95, 222, 85, 3, '#d8d2c4')  # stone sill
    c.rect(95, 222, 85, 1, '#ece8dc')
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
