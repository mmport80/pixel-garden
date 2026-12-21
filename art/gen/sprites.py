"""Generate the plant and soil sprite sheets from content/plants.json.

Placeholder art in the style of art/prototype/sheet2.py, until real sprites
are drawn in Aseprite. Everything is drawn at 1x on whole pixels:

    public/sprites/plants.png   one row per crop (plants.json order), cells 16 x 32,
                                columns: seed, sprout, growing, mature, ready,
                                thirsty, dead. Short crops sit in the bottom 16 px.
    public/sprites/soil.png     24 x 24 cells: dry, moist, waterlogged, frost.
    art/gen/preview.png         both sheets at 4x on a light ground, to check by eye.

Rules from docs/02-art-style.md: one light from the top-left, hue-shifted ramps
(cool shadows, warm highlights), foliage as lit bundles, no orphan pixels in
soil, dark coloured outlines rather than black.

Run from the repo root:  nix develop -c python art/gen/sprites.py
"""

import json
import math
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]

# ---------------------------------------------------------------- palette
FOLIAGE = ['#183238', '#255440', '#3f803f', '#79b14a', '#c2d36a']  # a..e, from sheet2
STEM = '#2c5a3a'
SOIL = ['#35262a', '#583c2c', '#7b5636', '#a07a4e', '#c09a64']  # 1..5
WATER = {'A': '#6f97b8', 'B': '#c4dceb', 'C': '#4c7091'}
WHITE = '#ece8dc'
YELLOW = '#e8c547'
CANE = '#8a6a40'
CANE_DARK = '#5e4426'
POT = ['#7a3a22', '#b5653a', '#d98b56']
NET = '#cfc6a8'
FROST = '#e6f0f6'
HUSK = ['#3a332e', '#5c5047', '#7f7164', '#a39484']

CELL_W, CELL_H = 16, 32
GROUND = 29  # the soil line in a cell; the mound sits on rows 28 to 30
COLUMNS = ['seed', 'sprout', 'growing', 'mature', 'ready', 'thirsty', 'dead']


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hexs(c):
    return '#%02x%02x%02x' % tuple(max(0, min(255, int(v))) for v in c)


def mix(a, b, t):
    ca, cb = rgb(a), rgb(b)
    return hexs(tuple(ca[i] + (cb[i] - ca[i]) * t for i in range(3)))


def ramp(base):
    """A 4-step ramp for produce or petals: cool dark, base, warm light, highlight."""
    return [mix(base, '#1e2a40', 0.45), base, mix(base, '#fff3c0', 0.35), mix(base, '#fffbe8', 0.7)]


# ---------------------------------------------------------------- a cell
class Cell:
    def __init__(self, w=CELL_W, h=CELL_H):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]

    def set(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h and col:
            self.px[y][x] = col

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def map(self, f):
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x]:
                    self.px[y][x] = f(self.px[y][x])

    def copy(self):
        c = Cell(self.w, self.h)
        c.px = [row[:] for row in self.px]
        return c


def mound(c):
    rows = ["....43333334....", "...4333333332...", "...1111111111..."]
    for i, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != '.' and c.get(x, GROUND - 1 + i) is None:
                c.set(x, GROUND - 1 + i, SOIL[int(ch) - 1])


def bundles(c, blobs, shades=FOLIAGE):
    """Leaf bundles lit from the top-left, as in sheet2.bush. blobs: (cx, cy, r)."""
    lx, ly = -0.7071, -0.7071
    cx0 = sum(b[0] for b in blobs) / len(blobs)
    cy0 = sum(b[1] for b in blobs) / len(blobs)
    for (cx, cy, r) in sorted(blobs, key=lambda b: b[1]):
        for y in range(c.h):
            for x in range(c.w):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                dist = math.hypot(dx, dy)
                if dist > r:
                    continue
                local = (dx * lx + dy * ly) / r
                globl = ((cx0 - x) + (cy0 - y)) / 12.0
                s = 0.6 * local + 0.4 * globl
                if dist > r - 1.0 and (dx * lx + dy * ly) < 0:
                    col = shades[0]  # shadow-side rim works as the outline
                elif s > 0.68:
                    col = shades[4]
                elif s > 0.32:
                    col = shades[3]
                elif s > -0.05:
                    col = shades[2]
                elif s > -0.42:
                    col = shades[1]
                else:
                    col = shades[0]
                c.set(x, y, col)


def dot(c, x, y, ramp4, big=False):
    """A round fruit or bloom of 2x2 (or 3x3) pixels, lit top-left."""
    if big:
        for dx, dy in [(0, 0), (1, 0), (2, 0), (0, 1), (1, 1), (2, 1), (0, 2), (1, 2), (2, 2)]:
            c.set(x + dx, y + dy, ramp4[1])
        c.set(x + 2, y + 2, ramp4[0]); c.set(x + 2, y + 1, ramp4[0]); c.set(x + 1, y + 2, ramp4[0])
        c.set(x, y, ramp4[3])
    else:
        c.set(x, y, ramp4[2]); c.set(x + 1, y, ramp4[1])
        c.set(x, y + 1, ramp4[1]); c.set(x + 1, y + 1, ramp4[0])


def flower(c, x, y, petal, centre=YELLOW):
    for dx, dy in [(0, -1), (-1, 0), (1, 0), (0, 1)]:
        c.set(x + dx, y + dy, petal)
    c.set(x, y, centre)


def sparkle(c, x=14, y=None):
    y = (GROUND - 14) if y is None else y
    for dx, dy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
        c.set(x + dx, y + dy, '#fffbe8')


def vline(c, x, y0, y1, col):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        c.set(x, y, col)


# ---------------------------------------------------------------- the shared stages
def seed_cell(colour):
    c = Cell()
    mound(c)
    # marker stick with the crop's colour on a little label
    vline(c, 10, GROUND - 6, GROUND - 1, CANE)
    for y in range(GROUND - 7, GROUND - 4):
        c.set(9, y, colour); c.set(10, y, colour)
    c.set(11, GROUND - 6, CANE_DARK); c.set(11, GROUND - 5, CANE_DARK)
    c.set(9, GROUND - 7, mix(colour, '#ffffff', 0.4))
    return c


def sprout_cell(spear=False):
    c = Cell()
    if spear:  # bulbs and garlic: a single green spear
        vline(c, 7, GROUND - 6, GROUND - 1, FOLIAGE[3])
        vline(c, 8, GROUND - 5, GROUND - 1, FOLIAGE[2])
        c.set(7, GROUND - 7, FOLIAGE[4])
    else:
        rows = ["....ed....cb....",
                "...edcc..dcba...",
                "....dcSSccba....",
                ".......SS......."]
        key = {'a': FOLIAGE[0], 'b': FOLIAGE[1], 'c': FOLIAGE[2], 'd': FOLIAGE[3], 'e': FOLIAGE[4], 'S': STEM}
        for i, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != '.':
                    c.set(x, GROUND - 5 + i, key[ch])
    mound(c)
    return c


def thirsty(c):
    """Leaves droop by a pixel or two and turn one step paler."""
    out = Cell(c.w, c.h)
    paler = {FOLIAGE[i]: FOLIAGE[min(4, i + 1)] for i in range(5)}
    paler[FOLIAGE[4]] = mix(FOLIAGE[4], '#d8cf9a', 0.5)
    soil = set(SOIL)
    for y in range(c.h):
        for x in range(c.w):
            col = c.px[y][x]
            if not col:
                continue
            if col in soil:
                out.set(x, y, col)
                continue
            # the outer columns droop further than the middle
            drop = 2 if (x < 4 or x > 11) else 1
            ny = min(GROUND - 2, y + drop)
            if out.get(x, ny) is None or out.get(x, ny) in soil:
                out.set(x, ny, paler.get(col, col))
    return out


def dead(c):
    """A grey-brown husk, slumped onto the mound."""
    out = Cell(c.w, c.h)
    soil = set(SOIL)
    for y in range(c.h):
        for x in range(c.w):
            col = c.px[y][x]
            if not col:
                continue
            if col in soil:
                out.set(x, y, col)
                continue
            r, g, b = rgb(col)
            lum = (r * 0.3 + g * 0.59 + b * 0.11) / 255
            shade = HUSK[min(3, int(lum * 4.5))]
            # flatten: squash the plant into its lower part
            ny = GROUND - 2 - (GROUND - 2 - y) // 3
            out.set(x, ny, shade)
    return out


# ---------------------------------------------------------------- crop shapes
def scaled(blobs, k, base_y=GROUND - 1):
    """Shrink bundles toward the ground for the Growing stage."""
    return [(8 + (x - 8) * k, base_y - (base_y - y) * k, r * k) for (x, y, r) in blobs]


def at(blobs, dy):
    return [(x, y + dy, r) for (x, y, r) in blobs]


POTATO = at([(5.5, 5.5, 3.2), (10.5, 5.0, 3.0), (3.5, 8.5, 3.0), (8.0, 7.5, 3.6),
             (12.5, 8.5, 2.8), (6.0, 10.5, 3.0), (10.5, 10.5, 3.0)], 16)


def potato(stage, colour, flowers=(WHITE, '#b9a0d8')):
    c = Cell()
    if stage == 'growing':
        bundles(c, scaled(POTATO, 0.62))
    else:
        bundles(c, POTATO)
        if stage == 'ready':
            for (x, y), col in zip([(5, 19), (10, 19), (13, 22)], [flowers[0], flowers[1], flowers[0]]):
                flower(c, x, y, col)
            sparkle(c, 14, 17)
    mound(c)
    return c


def rosette(stage, colour, edge=None, stems=None, veins=None, bulb=None):
    """Lettuce, chard, beetroot: leaves from one crown."""
    c = Cell()
    leaves = at([(4.5, 9.0, 3.0), (11.5, 9.0, 3.0), (8.0, 6.5, 3.4), (6.0, 10.5, 2.8), (10.0, 10.5, 2.8)], 16)
    if stage == 'growing':
        leaves = scaled(leaves, 0.65)
    shades = FOLIAGE if not edge else [FOLIAGE[0], FOLIAGE[1], edge, FOLIAGE[3], FOLIAGE[4]]
    if stems:
        for x in (5, 8, 11):
            vline(c, x, GROUND - 7 if stage != 'growing' else GROUND - 4, GROUND - 2, stems)
    bundles(c, leaves, shades)
    if veins:
        for x, y0 in [(5, 22), (11, 22), (8, 20)]:
            if stage == 'growing':
                y0 += 3
            for k in range(3):
                if c.get(x, y0 + k) is not None:
                    c.set(x, y0 + k, veins)
    if stage == 'ready':
        if bulb:
            dot(c, 7, GROUND - 3, ramp(bulb), big=True)
        sparkle(c, 14, 18)
    mound(c)
    return c


def carrot(stage, colour):
    """Feathery tops; orange shoulders at the soil when ready."""
    c = Cell()
    height = 6 if stage == 'growing' else 11
    for x, lean in [(4, -1), (6, 0), (8, 0), (10, 0), (12, 1), (7, -1), (9, 1)]:
        for k in range(height):
            y = GROUND - 2 - k
            xx = x + (lean if k > height // 2 else 0)
            col = FOLIAGE[3] if k > height * 0.6 else FOLIAGE[2]
            c.set(xx, y, col)
            if k % 3 == 1:  # little feathery side sprigs
                c.set(xx - 1, y, FOLIAGE[4] if k > height // 2 else FOLIAGE[3])
                c.set(xx + 1, y + 1, FOLIAGE[1])
    if stage == 'ready':
        r = ramp(colour)
        for x in (5, 8, 11):
            c.set(x, GROUND - 1, r[2]); c.set(x + 1, GROUND - 1, r[1])
        sparkle(c, 14, 16)
    mound(c)
    return c


def strappy(stage, colour, bloom=False):
    """Garlic and tulips: straight strap leaves; tulips flower, garlic yellows."""
    c = Cell()
    height = 6 if stage == 'growing' else 11
    for x, lean in [(5, -1), (7, 0), (9, 0), (11, 1)]:
        for k in range(height - (x % 3)):
            y = GROUND - 2 - k
            xx = x + (lean if k > height // 2 else 0)
            yellowing = (not bloom) and stage == 'ready' and k > height // 2
            col = (YELLOW if yellowing else FOLIAGE[3] if xx <= 7 else FOLIAGE[2])
            c.set(xx, y, col)
            c.set(xx + 1, y, FOLIAGE[1] if not yellowing else '#b89a3a')
    if stage == 'ready':
        if bloom:
            r = ramp(colour)
            vline(c, 8, GROUND - 15, GROUND - 3, STEM)
            for dx, dy, i in [(0, 0, 1), (1, 0, 1), (-1, 0, 0), (2, 0, 0), (0, -1, 2), (1, -1, 1),
                              (-1, -1, 1), (2, -1, 0), (0, 1, 1), (1, 1, 0)]:
                c.set(7 + dx, GROUND - 17 + dy, r[i])
            c.set(7, GROUND - 18, r[3])
        else:
            dot(c, 7, GROUND - 3, ramp(WHITE), big=True)
        sparkle(c, 14, 15)
    mound(c)
    return c


def chilli(stage, colour):
    """A small bush in a terracotta pot."""
    c = Cell()
    blobs = at([(6.0, 8.0, 2.8), (10.0, 8.0, 2.8), (8.0, 6.0, 3.0), (8.0, 9.5, 2.6)], 16)
    if stage == 'growing':
        blobs = scaled(blobs, 0.7, base_y=GROUND - 4)
    bundles(c, blobs)
    # the pot
    for y in range(GROUND - 4, GROUND + 1):
        inset = (y - (GROUND - 4)) // 2
        for x in range(4 + inset, 12 - inset):
            c.set(x, y, POT[2] if x <= 5 + inset else POT[1] if x < 10 - inset else POT[0])
    for x in range(3, 13):
        c.set(x, GROUND - 4, POT[1] if x > 3 else POT[2])
    if stage == 'ready':
        r = ramp(colour)
        for x, y in [(5, 22), (9, 21), (11, 23), (7, 24)]:
            c.set(x, y, r[2]); c.set(x, y + 1, r[1]); c.set(x, y + 2, r[0])
        sparkle(c, 14, 18)
    return c


def staked(stage, colour, cane_top=8):
    """Tomatoes: a cane with leaves up it; tall, so it uses the whole cell."""
    c = Cell()
    vline(c, 9, cane_top, GROUND - 1, CANE)
    vline(c, 10, cane_top + 1, GROUND - 1, CANE_DARK)
    top = 18 if stage == 'growing' else cane_top + 3
    blobs = []
    y = GROUND - 4
    side = -1
    while y > top:
        blobs.append((9 + side * 2.5, y, 2.7))
        y -= 4
        side = -side
    blobs.append((9, top + 1, 2.6))
    bundles(c, blobs)
    if stage == 'ready':
        r = ramp(colour)
        for x, y in [(5, 14), (11, 18), (6, 22), (12, 24)]:
            dot(c, x, y, r)
        sparkle(c, 14, top - 1)
    mound(c)
    return c


def netted(stage, colour, flowers=False):
    """Peas and sweet peas: a vine climbing a net."""
    c = Cell()
    for x in (3, 8, 13):
        vline(c, x, 6, GROUND - 1, NET)
    for y in range(7, GROUND - 1, 5):
        for x in range(3, 14):
            c.set(x, y, NET)
    top = 18 if stage == 'growing' else 7
    for x, phase in [(5, 0.0), (10, 1.7)]:
        for y in range(GROUND - 2, top - 1, -1):
            xx = x + round(math.sin(y / 2.2 + phase))
            c.set(xx, y, FOLIAGE[2])
            if y % 3 == 0:
                c.set(xx - 1, y, FOLIAGE[3]); c.set(xx + 1, y - 1, FOLIAGE[4])
                c.set(xx + 1, y, FOLIAGE[1])
    if stage == 'ready':
        r = ramp(colour)
        if flowers:
            for x, y in [(4, 10), (11, 13), (6, 17), (12, 20), (5, 23)]:
                flower(c, x, y, r[2], r[0])
        else:
            for x, y in [(4, 11), (11, 15), (6, 19), (12, 22)]:
                c.set(x, y, r[3]); c.set(x, y + 1, r[2]); c.set(x, y + 2, r[1])
        sparkle(c, 14, top - 2)
    mound(c)
    return c


def sunflower(stage, colour):
    """A tall stem with big leaves and a head; the full 16 x 32 cell."""
    c = Cell()
    top = 14 if stage == 'growing' else 5
    vline(c, 7, top, GROUND - 1, STEM)
    vline(c, 8, top, GROUND - 1, FOLIAGE[2])
    leaf_ys = range(GROUND - 5, top + 2, -5)
    for i, y in enumerate(leaf_ys):
        side = -1 if i % 2 == 0 else 1
        bundles(c, [(8 + side * 3.5, y, 2.4)])
    if stage in ('mature', 'ready'):
        if stage == 'ready':
            r = ramp(colour)
            for y in range(top - 4, top + 3):
                for x in range(3, 13):
                    d = math.hypot(x + 0.5 - 8, y + 0.5 - (top - 1))
                    if d <= 4.6:
                        c.set(x, y, r[2] if (x + y) % 2 else r[1])
                    if d <= 2.4:
                        c.set(x, y, '#5a3a22' if (x + y) % 2 else '#3a2618')
            sparkle(c, 14, top - 5)
        else:
            bundles(c, [(8, top, 2.8)])
    mound(c)
    return c


def bush_flowers(stage, colour, petals=None):
    """Marigolds, cosmos, nasturtiums, courgettes: a low bush, then blooms or fruit."""
    c = Cell()
    blobs = at([(5.0, 8.5, 3.0), (11.0, 8.5, 3.0), (8.0, 6.5, 3.2), (8.0, 10.0, 3.0)], 16)
    if stage == 'growing':
        blobs = scaled(blobs, 0.65)
    bundles(c, blobs)
    if stage == 'ready':
        r = ramp(colour)
        if petals == 'fruit':  # courgettes: long fruit and a yellow flower
            for x, y in [(4, 25), (10, 24)]:
                for k in range(4):
                    c.set(x + k, y, r[2] if k < 2 else r[1])
                    c.set(x + k, y + 1, r[0])
            flower(c, 9, 20, YELLOW, '#d48a1a')
        else:
            for x, y in [(5, 20), (10, 19), (13, 23), (7, 24), (3, 24)]:
                flower(c, x, y, r[2], YELLOW if colour != YELLOW else '#a8531a')
        sparkle(c, 14, 17)
    mound(c)
    return c


# which shape each crop uses; unknown crops fall back to a bush
SHAPES = {
    'garlic': lambda st, col: strappy(st, col, bloom=False),
    'tulip': lambda st, col: strappy(st, col, bloom=True),
    'potato_early': lambda st, col: potato(st, col),
    'potato_maincrop': lambda st, col: potato(st, col, flowers=('#d8b4e0', WHITE)),
    'tomato': lambda st, col: staked(st, col),
    'chilli': chilli,
    'courgette': lambda st, col: bush_flowers(st, col, petals='fruit'),
    'pea': lambda st, col: netted(st, col, flowers=False),
    'carrot': carrot,
    'beetroot': lambda st, col: rosette(st, col, veins='#8a2040', bulb=col),
    'lettuce': lambda st, col: rosette(st, col, edge='#5aa040'),
    'chard': lambda st, col: rosette(st, col, stems=col),
    'sunflower': sunflower,
    'sweet_pea': lambda st, col: netted(st, col, flowers=True),
}
SPEAR = {'garlic', 'tulip'}


def crop_cells(plant):
    colour = plant['colour']
    shape = SHAPES.get(plant['id'], lambda st, col: bush_flowers(st, col))
    mature = shape('mature', colour)
    return [
        seed_cell(colour),
        sprout_cell(spear=plant['id'] in SPEAR),
        shape('growing', colour),
        mature,
        shape('ready', colour),
        thirsty(mature),
        dead(mature),
    ]


# ---------------------------------------------------------------- soil, 24 x 24
CLUSTERS = [[(0, 0), (1, 0)], [(0, 0), (0, 1)], [(0, 0), (1, 0), (0, 1)],
            [(0, 0), (1, 0), (1, 1)], [(0, 0), (0, 1), (1, 1)]]


def soil_tile(state, seed, n=24):
    rnd = random.Random(seed)
    base = SOIL[3] if state == 'dry' else SOIL[1]
    g = [[base] * n for _ in range(n)]
    taken = set()

    def place(col, count):
        tries = 0
        while count > 0 and tries < 800:
            tries += 1
            sx, sy = rnd.randrange(1, n - 2), rnd.randrange(1, n - 2)
            cells = [(sx + dx, sy + dy) for dx, dy in rnd.choice(CLUSTERS)]
            near = {(x + ox, y + oy) for x, y in cells for ox in (-1, 0, 1) for oy in (-1, 0, 1)}
            if near & taken:
                continue
            for (x, y) in cells:
                g[y][x] = col
                taken.add((x, y))
            count -= 1

    if state == 'dry':
        for (x0, y0, dirs) in [(3, 4, [(1, 0), (1, 1), (1, 0), (0, 1)]), (14, 3, [(1, 1), (0, 1), (1, 0)]),
                               (9, 13, [(1, 0), (1, 1), (1, 1), (1, 0)]), (3, 18, [(1, 0), (1, -1), (1, 0)]),
                               (16, 17, [(1, 1), (1, 0), (0, 1)])]:
            x, y = x0, y0
            for dx, dy in [(0, 0)] + dirs:
                x, y = x + dx, y + dy
                g[y][x] = SOIL[1]
                taken.add((x, y))
                if g[y - 1][x] == SOIL[3]:
                    g[y - 1][x] = SOIL[4]  # lit lip on the top-left side of a crack
                    taken.add((x, y - 1))
        place(SOIL[2], 10)
    elif state in ('moist', 'frost'):
        place(SOIL[0], 13)
        place(SOIL[2], 9)
        if state == 'frost':
            for _ in range(14):
                x, y = rnd.randrange(1, n - 1), rnd.randrange(1, n - 1)
                g[y][x] = FROST
                if rnd.random() < 0.5 and x + 1 < n:
                    g[y][x + 1] = '#b8c8d4'
    else:  # waterlogged: two puddles, highlight top-left, deep water bottom-right
        for cx, cy, rx, ry in [(7, 7, 4.5, 3.0), (16.5, 16.5, 4.0, 2.8)]:
            for y in range(n):
                for x in range(n):
                    d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                    if d <= 1.0:
                        g[y][x] = WATER['A']
                        taken.add((x, y))
                    elif d <= 1.6 and g[y][x] == SOIL[1]:
                        g[y][x] = SOIL[0]
                        taken.add((x, y))
            hx, hy = int(cx - rx * 0.45), int(cy - ry * 0.5)
            g[hy][hx] = WATER['B']; g[hy][hx + 1] = WATER['B']
            bx, by = int(cx + rx * 0.5), int(cy + ry * 0.45)
            g[by][bx] = WATER['C']; g[by][bx - 1] = WATER['C']
        place(SOIL[0], 6)
    # timber edging: light along the top and left, dark along the bottom and right
    for i in range(n):
        g[0][i] = '#9c7a50'
        g[i][0] = '#9c7a50'
        g[n - 1][i] = '#4a3220'
        g[i][n - 1] = '#4a3220'
    return g


# ---------------------------------------------------------------- write the sheets
def paint(img, cell_px, ox, oy):
    p = img.load()
    for y, row in enumerate(cell_px):
        for x, col in enumerate(row):
            if col:
                p[ox + x, oy + y] = rgb(col) + (255,)


def main():
    plants = json.loads((ROOT / 'content/plants.json').read_text())
    out = ROOT / 'public/sprites'
    out.mkdir(parents=True, exist_ok=True)

    sheet = Image.new('RGBA', (CELL_W * len(COLUMNS), CELL_H * len(plants)), (0, 0, 0, 0))
    for row, plant in enumerate(plants):
        for col, cell in enumerate(crop_cells(plant)):
            paint(sheet, cell.px, col * CELL_W, row * CELL_H)
    sheet.save(out / 'plants.png')

    states = ['dry', 'moist', 'wet', 'frost']
    soil = Image.new('RGBA', (24 * len(states), 24), (0, 0, 0, 0))
    for i, st in enumerate(states):
        paint(soil, soil_tile(st, 40 + i), i * 24, 0)
    soil.save(out / 'soil.png')

    # a preview at 4x, each crop on moist soil, to judge by eye
    k = 4
    pw = 24 * len(COLUMNS) + 8
    prev = Image.new('RGBA', (pw, 32 * len(plants) + 40), rgb('#efe6d2') + (255,))
    moist = soil_tile('moist', 41)
    for row in range(len(plants)):
        for col in range(len(COLUMNS)):
            paint(prev, moist, 4 + col * 24, row * 32 + 8 + 4)
            prev.alpha_composite(sheet.crop((col * CELL_W, row * CELL_H, (col + 1) * CELL_W, (row + 1) * CELL_H)),
                                 (4 + col * 24 + 4, row * 32 + 4 - 2))
    prev.alpha_composite(soil, (4, 32 * len(plants) + 8))
    prev = prev.resize((prev.width * k, prev.height * k), Image.NEAREST)
    prev.save(ROOT / 'art/gen/preview.png')
    print('wrote', out / 'plants.png', sheet.size, out / 'soil.png', soil.size)


if __name__ == '__main__':
    main()
