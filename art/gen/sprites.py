"""Generate the plant, soil and pest sprite sheets from content/plants.json.

Placeholder art until real sprites are drawn in Aseprite. Everything is drawn at 1x
on whole pixels:

    public/sprites/plants.png   one row per crop (plants.json order), cells 24 x 40,
                                columns: seed, sprout, growing, mature, ready,
                                thirsty, dead. The soil line is row 37; short crops
                                stay in the bottom 24 px, tall ones use the whole cell.
    public/sprites/soil.png     24 x 24 cells: dry, moist, waterlogged, frost.
    public/sprites/pests.png    16 x 16 cells: slug, weed.
    art/gen/preview.png         the sheets at 4x on soil, to check by eye.

Rules from docs/02-art-style.md: one light from the top-left, hue-shifted ramps
(cool shadows, warm highlights), foliage as lit bundles, no orphan pixels in soil.
Cues from 16-bit action RPG foliage: a deep six-step green ramp, round leaf clumps
each with its own lit top and shaded underside, a dark coloured outline round every
plant so it stands off the soil, and big produce with a glint.

Run from the repo root:  nix develop -c python art/gen/sprites.py
"""

import json
import math
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]

# ---------------------------------------------------------------- palette
FOLIAGE = ['#14313a', '#1e5640', '#2f8640', '#56ad3c', '#9ed24a', '#dcec8c']  # deep teal to sunlit
GLAUCOUS = ['#1c3640', '#2f5a5a', '#4a8574', '#76ad8c', '#aed2a8', '#dcecd0']  # tulip and garlic
LETTUCE = ['#1f4a30', '#3c7a36', '#62a83c', '#94cc52', '#c8e676', '#eef6b4']
STRAW = ['#3a3220', '#6a5a2c', '#9a8436', '#c4ac4a', '#e0cc74', '#f0e4a8']  # thirsty leaves
STEM = '#2c5a3a'
DEEP = ['#102a30', '#1a4a3a', '#256e3a', '#3f9038', '#7cbc44', '#b8dc70']  # potato haulm
SOIL = ['#35262a', '#583c2c', '#7b5636', '#a07a4e', '#c09a64']  # 1..5
WATER = {'A': '#6f97b8', 'B': '#c4dceb', 'C': '#4c7091'}
WHITE = '#ece8dc'
YELLOW = '#e8c547'
CANE = '#a07a48'
CANE_DARK = '#5e4426'
POT = ['#6a3020', '#a5552e', '#d07a46', '#eaa070']
NET = '#d8cfb0'
FROST = '#e6f0f6'
HUSK = ['#5a4a40', '#86705c', '#ab9478', '#cdb89a']
PALE = ['#1e4a3a', '#36703e', '#5a9a48', '#86c05a', '#b4dc7c', '#e0f0b0']  # nasturtium
INK = '#0e1a22'  # the outline is this, mixed with the colour it borders
GLINT = '#fffbe8'
SPARKS = {GLINT, '#fff0a0', '#ffe070', '#fff6c8'}

CELL_W, CELL_H = 24, 40
GROUND = 37  # the soil line; the mound sits on rows 36 to 38
CX = 12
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
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h and col:
            self.px[y][x] = col

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None


SOILSET = set(SOIL)


def outline(c, skip=()):
    """A dark coloured edge round the plant: each empty pixel touching the plant takes
    the darkened colour of its neighbour. Soil and the sparkle are left bare."""
    skip = set(skip) | SOILSET | {GLINT}
    edge = []
    for y in range(c.h):
        for x in range(c.w):
            if c.px[y][x] is not None:
                continue
            for dx, dy in ((0, 1), (-1, 0), (1, 0), (0, -1)):
                n = c.get(x + dx, y + dy)
                if n and n not in skip:
                    edge.append((x, y, mix(n, INK, 0.72)))
                    break
    for x, y, col in edge:
        c.set(x, y, col)


def mound(c, w=16):
    x0 = CX - w // 2
    rows = [(1, SOIL[3]), (0, SOIL[2]), (0, SOIL[1])]
    for i, (inset, col) in enumerate(rows):
        for x in range(x0 + inset + (1 if i == 0 else 0), x0 + w - inset - (1 if i == 0 else 0)):
            if c.get(x, GROUND - 1 + i) is None:
                c.set(x, GROUND - 1 + i, col)
    c.set(x0 + 2, GROUND - 1, SOIL[4]); c.set(x0 + 3, GROUND - 1, SOIL[4])


def bundles(c, blobs, shades=FOLIAGE):
    """Round leaf clumps lit from the top-left. Each clump has its own bright cap and a
    dark crescent underneath; clumps further down are drawn last, in front."""
    lx, ly = -0.6, -0.8
    for (cx, cy, r) in sorted(blobs, key=lambda b: b[1]):
        for y in range(c.h):
            for x in range(c.w):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                dist = math.hypot(dx, dy)
                if dist > r:
                    continue
                s = (dx * lx + dy * ly) / r  # -1 shadow side .. 1 lit side
                if dist > r - 1.1 and s < -0.15:
                    col = shades[0]
                elif s > 0.74 and dist > r * 0.45:
                    col = shades[5]
                elif s > 0.4:
                    col = shades[4]
                elif s > 0.0:
                    col = shades[3]
                elif s > -0.45:
                    col = shades[2]
                else:
                    col = shades[1]
                c.set(x, y, col)


def leaf(c, x0, y0, x1, y1, width, shades=FOLIAGE):
    """A pointed leaf from (x0, y0) to (x1, y1), fat in the middle, lit on its upper side."""
    n = int(max(abs(x1 - x0), abs(y1 - y0)) * 2) + 1
    nx, ny = -(y1 - y0), (x1 - x0)
    ln = math.hypot(nx, ny) or 1
    nx, ny = nx / ln, ny / ln
    for i in range(n + 1):
        t = i / n
        px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        half = width * math.sin(math.pi * t) / 2
        k = -half
        while k <= half:
            qx, qy = px + nx * k, py + ny * k
            lit = (nx * k * -0.6 + ny * k * -0.8)
            col = shades[4] if lit > half * 0.4 else shades[3] if lit > -half * 0.2 else shades[2]
            c.set(round(qx), round(qy), col)
            k += 0.5
    # midrib
    for i in range(n + 1):
        t = i / n
        if 0.1 < t < 0.85:
            c.set(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), shades[1])


def dot(c, x, y, r4, size=3):
    """A round fruit, lit top-left, with a glint."""
    for dy in range(size):
        for dx in range(size):
            if size >= 4 and (dx, dy) in ((0, 0), (size - 1, 0), (0, size - 1), (size - 1, size - 1)):
                continue
            col = r4[1]
            if dx + dy >= size + (1 if size >= 4 else 0):
                col = r4[0]
            elif dx + dy <= (1 if size >= 4 else 0):
                col = r4[2]
            c.set(x + dx, y + dy, col)
    c.set(x + (1 if size >= 4 else 0), y + (1 if size >= 4 else 0), r4[3])


def flower(c, x, y, petal, centre=YELLOW, big=False):
    r = ramp(petal)
    pts = [(0, -1), (-1, 0), (1, 0), (0, 1)]
    if big:
        pts += [(-1, -1), (1, -1), (-1, 1), (1, 1), (0, -2), (-2, 0), (2, 0), (0, 2)]
    for dx, dy in pts:
        c.set(x + dx, y + dy, r[2] if dx + dy < 0 else r[1] if dx + dy == 0 else r[0])
    c.set(x, y, centre)


def sparkle(c, x=20, y=None):
    """The harvest star: a 5 x 5 twinkle at the top right, the same on every crop."""
    y = (GROUND - 20) if y is None else y
    y = max(3, y)
    x = min(c.w - 4, x)
    for d in (1, 2, 3):
        for dx, dy in ((0, -d), (0, d), (-d, 0), (d, 0)):
            c.set(x + dx, y + dy, GLINT if d < 3 else '#fff0a0')
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        c.set(x + dx, y + dy, '#ffe070')
    c.set(x, y, '#fff6c8')


def vline(c, x, y0, y1, col):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        c.set(x, y, col)


def scaled(blobs, k, base=(CX, GROUND - 1)):
    """Shrink bundles toward the ground for the Growing stage."""
    bx, by = base
    return [(bx + (x - bx) * k, by - (by - y) * k, r * k) for (x, y, r) in blobs]


# ---------------------------------------------------------------- the shared stages
def seed_cell(colour):
    """A sown drill with a plant label: a white tag with the crop's colour on it."""
    c = Cell()
    mound(c)
    for x in range(CX - 6, CX + 6, 3):  # the drill line, seeds just showing
        c.set(x, GROUND - 1, SOIL[0]); c.set(x + 1, GROUND - 1, SOIL[4])
    r = ramp(colour)
    vline(c, CX + 3, GROUND - 4, GROUND - 1, CANE_DARK)
    for y in range(GROUND - 11, GROUND - 4):
        for x in range(CX + 1, CX + 6):
            c.set(x, y, WHITE if y > GROUND - 9 else r[1])
    c.set(CX + 1, GROUND - 11, r[2]); c.set(CX + 2, GROUND - 11, r[3])
    for x in range(CX + 2, CX + 5):
        c.set(x, GROUND - 7, '#a09880')
    outline(c)
    return c


def sprout_cell(spear=False):
    c = Cell()
    if spear:  # bulbs and garlic: green spears
        for x, h in ((CX - 1, 8), (CX + 1, 6)):
            vline(c, x, GROUND - h, GROUND - 1, FOLIAGE[3])
            vline(c, x + 1, GROUND - h + 1, GROUND - 1, FOLIAGE[2])
            c.set(x, GROUND - h - 1, FOLIAGE[5])
    else:  # two seed leaves on a stem
        vline(c, CX, GROUND - 4, GROUND - 1, STEM)
        leaf(c, CX, GROUND - 5, CX - 5, GROUND - 8, 3.2)
        leaf(c, CX + 1, GROUND - 5, CX + 6, GROUND - 8, 3.2)
    outline(c)
    mound(c)
    return c


def thirsty(c):
    """Wilting: everything above the soil sags (the edges most) and goes straw-coloured."""
    out = Cell(c.w, c.h)
    to_straw = {}
    for ramp6 in (FOLIAGE, GLAUCOUS, LETTUCE, PALE, DEEP):
        for i, col in enumerate(ramp6):
            to_straw[col] = mix(col, STRAW[i], 0.6)
    for y in range(c.h - 1, -1, -1):
        for x in range(c.w):
            col = c.px[y][x]
            if not col or col == GLINT:
                continue
            if col in SOILSET:
                out.set(x, y, col)
                continue
            height = GROUND - y
            edge = abs(x + 0.5 - CX) / CX
            drop = round(height * (0.18 + 0.35 * edge)) if height > 2 else 0
            ny = min(GROUND - 2, y + drop)
            if out.get(x, ny) is None:
                out.set(x, ny, to_straw.get(col, mix(col, STRAW[2], 0.6)))
    # brown, crisp tips on the topmost pixel of each column
    for x in range(c.w):
        for y in range(c.h):
            if out.px[y][x] and out.px[y][x] not in SOILSET:
                if x % 3 == 0:
                    out.set(x, y, '#8a5a2a')
                break
    return out


def dead(c):
    """A grey-brown husk, slumped flat onto the mound."""
    out = Cell(c.w, c.h)
    for y in range(c.h):
        for x in range(c.w):
            col = c.px[y][x]
            if not col or col == GLINT:
                continue
            if col in SOILSET:
                out.set(x, y, col)
                continue
            r, g, b = rgb(col)
            lum = (r * 0.3 + g * 0.59 + b * 0.11) / 255
            shade = HUSK[min(3, int(lum * 4.5))]
            ny = GROUND - 2 - (GROUND - 2 - y) // 3
            if out.get(x, ny) is None or out.get(x, ny) in SOILSET:
                out.set(x, ny, shade)
    # a few snapped stalks sticking up out of the heap
    for x, h in ((CX - 4, 5), (CX + 1, 7), (CX + 5, 4)):
        for k in range(h):
            out.set(x + (k // 3), GROUND - 3 - k, HUSK[2] if k % 2 else HUSK[1])
    outline(out)
    return out


# ---------------------------------------------------------------- crop shapes
def finish(c, stage, sx=20, sy=None, w=16):
    outline(c)
    mound(c, w)
    if stage == 'ready':
        sparkle(c, sx, sy)
    return c


POTATO = [(7, 27, 4.2), (16, 26, 4.0), (5, 32, 4.0), (12, 29, 4.8), (19, 31, 3.8), (9, 34, 3.6), (15, 34, 3.6)]


def potato(stage, colour, flowers=(WHITE, '#c8a8e0')):
    """A low leafy mound; ready shows flowers on top and tubers poking from the soil."""
    c = Cell()
    bundles(c, scaled(POTATO, 0.6) if stage == 'growing' else POTATO, DEEP)
    if stage == 'ready':
        for (x, y), col in zip([(7, 23), (13, 24), (17, 22)], [flowers[0], flowers[1], flowers[0]]):
            flower(c, x, y, col)
    outline(c)
    mound(c, 20)
    if stage == 'ready':
        r = ramp(colour)
        tuber = [".1221.", "122221", "011110", ".0000."]
        for x in (2, 9, 16):  # new potatoes turned up on the front of the ridge
            for j, row in enumerate(tuber):
                for i, ch in enumerate(row):
                    if ch != '.':
                        c.set(x + i, GROUND - 2 + j, mix(r[int(ch)], '#fff0d0', 0.25) if ch != '0' else '#5a3a26')
            c.set(x + 2, GROUND - 2, '#fff8e8')
        sparkle(c, 20, 18)
    return c


def strappy(stage, colour, bloom=False):
    """Garlic and tulips: blue-green strap leaves; tulips flower, garlic yellows and bulbs."""
    c = Cell()
    h = 8 if stage == 'growing' else 14
    shades = GLAUCOUS
    for x0, x1, hh in [(CX - 1, CX - 7, h - 3), (CX + 1, CX + 7, h - 4), (CX, CX - 3, h), (CX + 1, CX + 4, h - 1)]:
        yellow = (not bloom) and stage == 'ready'
        sh = STRAW if yellow else shades
        leaf(c, x0, GROUND - 1, x1, GROUND - 1 - hh, 3.0, sh if not yellow else [sh[0], sh[1], shades[2], sh[3], sh[4], sh[5]])
    if bloom and stage in ('mature', 'ready'):
        top = GROUND - 23
        vline(c, CX, top + 3, GROUND - 6, STEM)
        r = ramp(colour) if stage == 'ready' else [FOLIAGE[1], FOLIAGE[3], FOLIAGE[4], FOLIAGE[5]]
        cup = [".1.1.1.", "1121211", "1222211", "1222210", ".11110.", "..000.."] if stage == 'ready' \
            else ["..1..", ".121.", ".121.", ".110.", "..0.."]
        w = len(cup[0])
        for j, row in enumerate(cup):
            for i, ch in enumerate(row):
                if ch != '.':
                    c.set(CX - w // 2 + i, top - 2 + j, r[{'0': 0, '1': 1, '2': 2}[ch]])
        if stage == 'ready':
            c.set(CX - 2, top - 1, r[3])
    outline(c)
    mound(c)
    if stage == 'ready' and not bloom:
        r = ramp(WHITE)
        bulb = [".111.", "12221", "12221", ".100."]
        for j, row in enumerate(bulb):
            for i, ch in enumerate(row):
                if ch != '.':
                    c.set(CX - 2 + i, GROUND - 3 + j, r[int(ch)])
        c.set(CX, GROUND - 2, '#b890c0')
        c.set(CX - 1, GROUND - 2, r[3])
    if stage == 'ready':
        sparkle(c, 20, 16)
    return c


def staked(stage, colour):
    """Tomatoes: a tall cane with leaf clumps up it and trusses of round red fruit."""
    c = Cell()
    top = 22 if stage == 'growing' else 12
    vline(c, CX, top - 2, GROUND - 1, CANE)
    vline(c, CX + 1, top - 1, GROUND - 1, CANE_DARK)
    blobs, y, side = [], GROUND - 5, -1
    while y > top:
        blobs.append((CX + side * 4, y, 3.8))
        y -= 5
        side = -side
    blobs.append((CX + 0.5, top + 1, 3.4))
    bundles(c, blobs)
    if stage == 'ready':
        r = ramp(colour)
        for x, y in [(5, 16), (15, 20), (6, 25), (16, 29)]:
            dot(c, x, y, r, 4)
    return finish(c, stage, 20, top)


def chilli(stage, colour):
    """A bushy plant in a terracotta pot, hung with long red pods."""
    c = Cell()
    blobs = [(8, 25, 3.8), (16, 25, 3.8), (12, 21, 4.2), (12, 27, 3.6)]
    if stage == 'growing':
        blobs = scaled(blobs, 0.7, base=(CX, GROUND - 6))
    vline(c, CX, 26, GROUND - 6, STEM)
    bundles(c, blobs)
    if stage == 'ready':
        r = ramp(colour)
        for x, y in [(6, 24), (11, 27), (16, 25), (19, 22), (9, 21)]:
            c.set(x, y, STEM)
            c.set(x, y + 1, r[2]); c.set(x + 1, y + 1, r[1])
            c.set(x, y + 2, r[1]); c.set(x + 1, y + 2, r[0])
            c.set(x + 1, y + 3, r[0]); c.set(x + 1, y + 4, r[0])
    pot_top = GROUND - 6
    for y in range(pot_top, GROUND + 1):
        inset = (y - pot_top) // 3
        for x in range(6 + inset, 18 - inset):
            rel = x - (6 + inset)
            c.set(x, y, POT[3] if rel < 2 else POT[2] if rel < 6 else POT[1] if rel < 9 else POT[0])
    for x in range(5, 19):
        c.set(x, pot_top, POT[3] if x < 9 else POT[2])
        c.set(x, pot_top + 1, POT[0])
    outline(c)
    if stage == 'ready':
        sparkle(c, 20, 16)
    return c


def courgette(stage, colour):
    """Huge low lobed leaves, mottled, with a yellow trumpet flower and striped fruit."""
    c = Cell()
    k = 0.6 if stage == 'growing' else 1.0
    # three big palmate leaves held up on stalks, each lobed like a hand
    for lx, ly, r in [(5, 26, 5.0), (19, 26, 5.0), (12, 21, 5.6)]:
        lx, ly, r = CX + (lx - CX) * k, GROUND - 1 - (GROUND - 1 - ly) * k, r * k
        for t in range(10):
            c.set(round(CX + (lx - CX) * t / 10), round(GROUND - 1 + (ly + r * 0.6 - GROUND + 1) * t / 10), FOLIAGE[1])
        lobes = [(lx, ly - r * 0.45, r * 0.62), (lx - r * 0.5, ly, r * 0.55), (lx + r * 0.5, ly, r * 0.55),
                 (lx - r * 0.3, ly + r * 0.4, r * 0.5), (lx + r * 0.3, ly + r * 0.4, r * 0.5)]
        bundles(c, lobes)
        if stage != 'growing':
            for a in (-1.2, -0.4, 0.4, 1.2):  # pale veins and the silver mottling
                for d in range(1, int(r * 0.8)):
                    x, y = round(lx + math.sin(a) * d), round(ly + r * 0.3 - math.cos(a) * d)
                    if c.get(x, y) in FOLIAGE:
                        c.set(x, y, '#c4dcaa' if d % 2 else FOLIAGE[4])
    if stage in ('mature', 'ready'):
        flower(c, 12, 30, '#f0b020', '#d06010', big=True)
        c.set(12, 27, '#f6d050'); c.set(11, 28, '#f6d050')
    if stage == 'ready':
        r4 = ['#1e3a24', colour, '#5c8e4a', '#a8cc80']
        for x0, y0, n in [(2, 32, 9), (13, 33, 9)]:  # fat striped courgettes on the soil
            for i in range(n):
                end = i in (0, n - 1)
                c.set(x0 + i, y0, r4[2] if not end else None)
                c.set(x0 + i, y0 + 1, r4[3] if i % 3 == 1 else r4[1])
                c.set(x0 + i, y0 + 2, r4[1] if not end else r4[0])
                c.set(x0 + i, y0 + 3, r4[0] if not end else None)
            c.set(x0 + 1, y0, r4[3])
            c.set(x0 + n, y0 + 1, '#8a9a40'); c.set(x0 + n, y0 + 2, '#8a9a40')
    return finish(c, stage, 20, 14, 20)


def netted(stage, colour, flowers=False):
    """Peas and sweet peas: twining vines up a net on two canes."""
    c = Cell()
    for x in (3, 20):
        vline(c, x, 9, GROUND - 1, CANE)
    for y in range(11, GROUND - 2, 5):
        for x in range(4, 20):
            if (x + y) % 2 == 0:
                c.set(x, y, NET)
    for x in range(5, 20, 4):
        for y in range(10, GROUND - 2):
            if y % 2 == 0:
                c.set(x, y, NET)
    top = 24 if stage == 'growing' else 12
    for x, phase in [(8, 0.0), (15, 2.1)]:
        for y in range(GROUND - 2, top - 1, -1):
            xx = x + round(1.6 * math.sin(y / 2.8 + phase))
            c.set(xx, y, FOLIAGE[2])
            c.set(xx + 1, y, FOLIAGE[1])
            if y % 6 == 0:  # paired leaflets, then a curling tendril
                bundles(c, [(xx - 2, y, 2.1), (xx + 3, y + 1, 2.0)])
            elif y % 6 == 3:
                c.set(xx + 2, y - 1, FOLIAGE[3]); c.set(xx + 3, y - 2, FOLIAGE[3]); c.set(xx + 3, y - 3, FOLIAGE[4])
    bundles(c, [(8, top, 2.0), (15, top + 1, 2.0)])
    if stage == 'ready':
        if flowers:
            mixes = [colour, '#f08ac0', WHITE, '#d04060', colour, '#f08ac0']
            for (x, y), col in zip([(6, 14), (16, 15), (11, 20), (18, 24), (6, 27), (13, 30)], mixes):
                flower(c, x, y, col, ramp(col)[0], big=True)
        else:
            pod = ['#e4f4a0', '#b4dc5a', '#7aae38', '#3c6a28']
            for x, y in [(4, 14), (17, 16), (10, 20), (18, 25), (5, 28)]:
                for k in range(6):
                    c.set(x, y + k, pod[0] if k < 2 else pod[1])
                    c.set(x + 1, y + k, pod[1])
                    c.set(x + 2, y + k, pod[2] if k < 5 else pod[3])
                c.set(x + 1, y + 1, pod[2]); c.set(x + 1, y + 3, pod[2])  # the peas inside
                c.set(x + 1, y - 1, STEM)
    return finish(c, stage, 21, top + 2, 20)


def carrot(stage, colour):
    """Fern-like fronds arching out from the crown; orange shoulders when ready."""
    c = Cell()
    k = 0.55 if stage == 'growing' else 1.0
    for ang, length in [(-62, 13), (-38, 16), (-14, 18), (10, 18), (34, 16), (58, 13), (-2, 12)]:
        a = math.radians(ang)
        n = int(length * k)
        pts = []
        for t in range(n):
            f = t / max(1, n - 1)
            bend = a * (0.6 + 0.6 * f)  # the frond arches outwards as it rises
            x = CX + math.sin(bend) * t * 0.9
            y = GROUND - 2 - math.cos(bend) * t
            pts.append((x, y))
        for t, (x, y) in enumerate(pts):
            c.set(round(x), round(y), FOLIAGE[1] if t < n * 0.4 else FOLIAGE[2])
            if t > 2 and t % 2 == 0:  # pairs of lacy leaflets along the stalk
                lit = FOLIAGE[4] if t > n * 0.5 else FOLIAGE[3]
                c.set(round(x - 1), round(y - 1), lit)
                c.set(round(x + 1), round(y - 1), FOLIAGE[3] if t > n * 0.5 else FOLIAGE[2])
                if t > n * 0.6:
                    c.set(round(x - 2), round(y - 2), FOLIAGE[5] if t % 4 == 0 else FOLIAGE[4])
                    c.set(round(x + 2), round(y - 2), FOLIAGE[3])
        if pts:
            c.set(round(pts[-1][0]), round(pts[-1][1]) - 1, FOLIAGE[5])
    outline(c)
    mound(c)
    if stage == 'ready':
        r = ramp(colour)
        for x in (5, 10, 15):
            shoulder = [".1221", "11221", "01110", ".000."]
            for j, row in enumerate(shoulder):
                for i, ch in enumerate(row):
                    if ch != '.':
                        c.set(x + i, GROUND - 3 + j, r[int(ch)])
        sparkle(c, 20, 14)
    return c


def rosette(stage, colour, kind):
    """Leafy crops from one crown: beetroot (red veins, a bulb), lettuce (a frilly round
    head), chard (big upright leaves on bright stems)."""
    c = Cell()
    grow = stage == 'growing'
    if kind == 'lettuce':
        k = 0.6 if grow else 1.0
        # loose outer leaves, darker, then the pale crinkled heart in front
        outer = [(4, 32, 4.4), (20, 32, 4.4), (8, 27, 4.4), (16, 27, 4.4)]
        bundles(c, scaled(outer, k), FOLIAGE)
        heart = [(12, 30, 5.6), (9, 33, 4.0), (15, 33, 4.0)]
        bundles(c, scaled(heart, k), LETTUCE)
        # crinkles: short dark arcs across the leaves, and a frilled, lit top edge
        for x in range(c.w):
            top = next((y for y in range(c.h) if c.px[y][x]), None)
            if top is not None and top < GROUND - 2:
                c.set(x, top, LETTUCE[5] if x % 3 else LETTUCE[3])
                if x % 3 == 0:
                    c.px[top][x] = None
        for x0, y0 in [(9, 29), (14, 30), (11, 33), (6, 31), (18, 31)]:
            x0, y0 = CX + (x0 - CX) * k, GROUND - 1 - (GROUND - 1 - y0) * k
            for dx in (-1, 0, 1):
                if c.get(round(x0 + dx), round(y0 + abs(dx) * 0.6)):
                    c.set(round(x0 + dx), round(y0 + abs(dx) * 0.6), LETTUCE[2] if dx else LETTUCE[1])
    else:
        stems = colour if kind == 'chard' else '#a02848'
        tips = [(4, 22), (8, 18), (12, 15), (16, 18), (20, 22)] if kind == 'chard' else \
               [(4, 26), (8, 22), (13, 21), (18, 24), (20, 28)]
        if grow:
            tips = [(CX + (x - CX) * 0.6, GROUND - (GROUND - y) * 0.55) for x, y in tips]
        cols = [colour, '#f0c040', colour, '#f08030', colour] if kind == 'chard' else [stems] * 5
        for (tx, ty), sc in zip(tips, cols):
            mx, my = CX + (tx - CX) * 0.35, GROUND - 1 - (GROUND - ty) * 0.35
            for t in range(11):
                c.set(round(CX + (mx - CX) * t / 10), round(GROUND - 1 + (my - GROUND + 1) * t / 10), sc)
            leaf(c, mx, my, tx, ty, 5.5 if kind == 'chard' else 4.6)
            for t in range(2, 9):  # the coloured midrib runs up the leaf
                c.set(round(mx + (tx - mx) * t / 10), round(my + (ty - my) * t / 10), sc if kind == 'beet' else mix(sc, '#ffffff', 0.2))
    outline(c)
    mound(c)
    if stage == 'ready':
        if kind == 'beet':
            r = ramp(colour)
            bulb = ["..111..", ".12221.", "1223221", "1222210", ".11100.", "...0..."]
            for j, row in enumerate(bulb):
                for i, ch in enumerate(row):
                    if ch != '.':
                        c.set(CX - 3 + i, GROUND - 4 + j, r[int(ch)])
        sparkle(c, 20, 16)
    return c


def sunflower(stage, colour):
    """A tall stem with big leaves and a huge head; the whole 24 x 40 cell."""
    c = Cell()
    top = 23 if stage == 'growing' else 16
    vline(c, CX, top, GROUND - 1, STEM)
    vline(c, CX + 1, top, GROUND - 1, FOLIAGE[2])
    for i, y in enumerate(range(GROUND - 4, top + 3, -5)):
        side = -1 if i % 2 == 0 else 1
        leaf(c, CX + (1 if side > 0 else 0), y, CX + side * 8, y - 3, 4.5)
    if stage == 'mature':
        bundles(c, [(CX + 0.5, top - 1, 3.2)])
    elif stage == 'ready':
        r = ramp(colour)
        hy = top - 3
        for y in range(hy - 7, hy + 8):
            for x in range(c.w):
                d = math.hypot(x + 0.5 - (CX + 1), y + 0.5 - hy)
                ang = math.atan2(y + 0.5 - hy, x + 0.5 - (CX + 1))
                petal = 6.2 + 0.9 * math.cos(ang * 12)
                if d <= petal:
                    lit = (x - CX) + (y - hy) < 0
                    c.set(x, y, r[2] if lit else r[1] if d < 5.5 else r[0])
                if d <= 3.4:
                    c.set(x, y, '#6a4428' if (x + y) % 2 else '#3e2818')
        c.set(CX - 1, hy - 2, '#8a5a34')
    return finish(c, stage, 21, 6)


def bush_flowers(stage, colour, kind):
    """Bedding flowers, each with its own habit: marigold (a tight bush of pompoms),
    cosmos (tall airy stems and daisies), nasturtium (round shield leaves, sprawling)."""
    c = Cell()
    grow = stage == 'growing'
    r = ramp(colour)
    if kind == 'cosmos':
        h = 11 if grow else 21
        for x, lean in [(7, -4), (12, 0), (17, 4), (10, -1), (15, 2)]:
            hh = h - abs(lean)
            for kk in range(hh):
                y = GROUND - 2 - kk
                xx = round(x + lean * kk / h)
                c.set(xx, y, FOLIAGE[2] if kk % 4 else FOLIAGE[1])
                if kk % 4 == 2 and 2 < kk < hh - 2:  # thread-fine leaves, sparse
                    side = 1 if (kk // 4 + x) % 2 else -1
                    c.set(xx + side, y - 1, FOLIAGE[4])
                    c.set(xx + 2 * side, y - 2, FOLIAGE[3])
        if stage in ('mature', 'ready'):
            for x, y in [(4, 18), (12, 15), (20, 18), (9, 21), (16, 21)]:
                if stage == 'ready':
                    flower(c, x, y, colour, YELLOW, big=True)
                else:
                    c.set(x, y, FOLIAGE[4]); c.set(x, y + 1, FOLIAGE[3]); c.set(x + 1, y, FOLIAGE[2])
        return finish(c, stage, 21, 10)
    if kind == 'nasturtium':
        pads = [(5, 31, 3.2), (11, 28, 3.4), (18, 30, 3.2), (8, 34, 3.0), (15, 34, 3.0), (20, 35, 2.6)]
        if grow:
            pads = scaled(pads, 0.6)
        pale = PALE
        bundles(c, pads, pale)
        for x, y, rr in pads:  # the spot where the stalk meets each leaf
            c.set(round(x), round(y), pale[1])
        if stage == 'ready':
            for x, y in [(8, 26), (15, 26), (3, 29), (20, 27)]:
                flower(c, x, y, colour, '#c04010', big=True)
        return finish(c, stage, 21, 20, 20)
    # marigold
    blobs = [(7, 30, 4.2), (17, 30, 4.2), (12, 27, 4.8), (12, 33, 4.0)]
    bundles(c, scaled(blobs, 0.6) if grow else blobs)
    if stage == 'ready':
        dark = mix(colour, '#802010', 0.5)
        for x, y in [(7, 25), (13, 23), (18, 27), (10, 29), (16, 31), (5, 31)]:
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    c.set(x + dx, y + dy, r[2] if dx + dy < 0 else r[1])
            c.set(x, y, dark)
            c.set(x - 1, y - 1, r[3])
    elif stage == 'mature':
        for x, y in [(8, 26), (14, 25), (17, 29)]:
            c.set(x, y, '#6a9a30')
    return finish(c, stage, 21, 18, 18)


# which shape each crop uses; unknown crops fall back to a marigold-like bush
SHAPES = {
    'garlic': lambda st, col: strappy(st, col, bloom=False),
    'tulip': lambda st, col: strappy(st, col, bloom=True),
    'potato_early': lambda st, col: potato(st, col),
    'potato_maincrop': lambda st, col: potato(st, col, flowers=('#d8b4e0', WHITE)),
    'tomato': staked,
    'chilli': chilli,
    'courgette': courgette,
    'pea': lambda st, col: netted(st, col, flowers=False),
    'carrot': carrot,
    'beetroot': lambda st, col: rosette(st, col, 'beet'),
    'lettuce': lambda st, col: rosette(st, col, 'lettuce'),
    'chard': lambda st, col: rosette(st, col, 'chard'),
    'sunflower': sunflower,
    'sweet_pea': lambda st, col: netted(st, col, flowers=True),
    'marigold': lambda st, col: bush_flowers(st, col, 'marigold'),
    'cosmos': lambda st, col: bush_flowers(st, col, 'cosmos'),
    'nasturtium': lambda st, col: bush_flowers(st, col, 'nasturtium'),
}
SPEAR = {'garlic', 'tulip'}


def crop_cells(plant):
    colour = plant['colour']
    shape = SHAPES.get(plant['id'], lambda st, col: bush_flowers(st, col, 'marigold'))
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


# ---------------------------------------------------------------- pests, 16 x 16
def slug():
    """A garden slug, the orange-brown kind: long and low, a saddle on its back,
    two tentacles with dark eye tips, a pale foot fringe and a silver trail, so it
    reads as an animal against dark soil and green leaves alike."""
    c = Cell(16, 16)
    body = ["................",
            "................",
            "................",
            "........mmmmhh..",
            "......bmMgmphhh.",
            "....bbBBBBBBBhh.",
            "..bbbbbbbbbbbbh.",
            "...fffffffffff.."]
    key = {'a': '#1a1008', 't': '#b0602a', 'h': '#d07a3c', 'm': '#b4622c', 'M': '#e0904a',
           'g': '#fff0d0', 'p': '#4a2010', 'B': '#e08a46', 'b': '#c06a30', 'f': '#f0c080'}
    for j, row in enumerate(body):
        for i, ch in enumerate(row):
            if ch != '.':
                c.set(i, 5 + j, key[ch])
    outline(c)
    # thin tentacles leaning forward, drawn after the outline so they stay fine
    for x, y, col in [(12, 7, '#9a5224'), (13, 6, '#9a5224'), (14, 7, '#9a5224'), (15, 6, '#9a5224'),
                      (13, 5, '#1a1008'), (15, 5, '#1a1008')]:
        c.set(x, y, col)
    for x in range(0, 3):  # the silver trail behind it
        c.set(x, 13, '#d8e8f0' if x % 2 else '#a8c0cc')
    return c


def weed():
    """A dandelion: a rosette of jagged leaves and one yellow flower on a stalk."""
    c = Cell(16, 16)
    for x1, y1 in [(1, 11), (14, 11), (4, 7), (11, 7)]:
        leaf(c, 8, 14, x1, y1, 2.6)
    for x, y in [(3, 11), (12, 11), (5, 9), (10, 9)]:  # the teeth
        c.set(x, y - 1, FOLIAGE[3])
    vline(c, 8, 4, 13, FOLIAGE[1])
    for dx, dy in [(-1, -1), (0, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (0, 1), (1, 1), (0, -2), (-2, 0), (2, 0)]:
        c.set(8 + dx, 3 + dy, '#f6d23a' if dx + dy < 1 else '#e0a818')
    c.set(8, 3, '#c08010'); c.set(7, 2, GLINT)
    outline(c)
    return c




# ---------------------------------------------------------------- critters, 16 x 16
ROBIN = {'k': '#1a1418', 'b': '#6a4a30', 'B': '#8a6440', 'h': '#a8845a', 'r': '#e0602a', 'R': '#f08a48',
         'w': '#ece4d8', 'g': '#b8b0a4', 'l': '#5a3a2a', 'e': '#0c0a0a', 'i': '#ffffff'}
ROBIN_FRAMES = {
    'stand': ["................",
              "................",
              "................",
              "................",
              "........kbbk....",
              ".......kbheBk...",
              ".......kRRrkk...",
              "......kRRRrk....",
              ".bbk.kbRRrrwk...",
              "..kbbbBbrrwwk...",
              "...kbbbbwwwk....",
              "....kkbwwgk.....",
              "......kkkk......",
              "......l..l......",
              ".....ll.ll......",
              "................"],
    'peck': ["................",
             "................",
             "................",
             "................",
             "................",
             "................",
             "................",
             ".bbk...kbbk.....",
             "..kbbkkbheBk....",
             "...kbbBbRRrkk...",
             "...kbbbRRrrwk...",
             "....kbbbrwwgk...",
             ".....kkkwwkk....",
             "......kkkk......",
             "......l..l......",
             ".....ll.ll......"],
    'hop': ["................",
            "................",
            "........kbbk....",
            ".......kbheBk...",
            ".......kRRrkk...",
            "......kRRRrk....",
            ".bbk.kbRRrrwk...",
            "..kbbbBbrrwwk...",
            "...kbbbbwwwk....",
            "....kkbwwgk.....",
            "......kkkk......",
            ".....l....l.....",
            "................",
            "................",
            "................",
            "................"],
}
CAT = {'k': '#141418', 'K': '#2a2a32', 'G': '#44444e', 'w': '#ece8e0', 'W': '#c8c4bc', 'e': '#c8d840',
       'p': '#e890a0', 'n': '#d06070'}
CAT_FRAMES = {
    'sit': ["................",
            "....k.....k.....",
            "....kk...kk.....",
            "....kGKKKGk.....",
            "....KeKKKeK.....",
            "....KKwnwKK.....",
            ".....KwwwK......",
            "....KKKwKKK.....",
            "...KKKwwwKKK....",
            "...KGKwwwKKK....",
            "...KGKwwwKKKk...",
            "...KKKwwwKKK.k..",
            "...KKwwKwwKK..k.",
            "....ww...ww..kk.",
            "................",
            "................"],
    'flick': ["................",
              "....k.....k.....",
              "....kk...kk.....",
              "....kGKKKGk.....",
              "....KeKKKeK.....",
              "....KKwnwKK.....",
              ".....KwwwK......",
              "....KKKwKKK.....",
              "...KKKwwwKKK....",
              "...KGKwwwKKK..k.",
              "...KGKwwwKKK.k..",
              "...KKKwwwKKKk...",
              "...KKwwKwwKK....",
              "....ww...ww.....",
              "................",
              "................"],
    'curl': ["................",
             "................",
             "................",
             "................",
             "................",
             "................",
             "................",
             "................",
             "....KKKKKK......",
             "..KKGGKKKKKk....",
             ".KGKKKKKKKKKk...",
             ".KKKKKKKKKwwk...",
             ".kwwKKKKKwKKk...",
             "..kkwwwwwKKk....",
             "....kkkkkkk.....",
             "................"],
}


def from_rows(rows, key, flip=False):
    c = Cell(16, 16)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != '.':
                c.set(15 - x if flip else x, y, key[ch])
    return c


def critter_cells():
    """Robin: stand, peck, hop facing right, then the same facing left; the cat on the
    wall: sitting, a flick of the tail, curled up asleep."""
    out = [from_rows(ROBIN_FRAMES[f], ROBIN) for f in ('stand', 'peck', 'hop')]
    out += [from_rows(ROBIN_FRAMES[f], ROBIN, flip=True) for f in ('stand', 'peck', 'hop')]
    out += [from_rows(CAT_FRAMES[f], CAT) for f in ('sit', 'flick', 'curl')]
    return out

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

    pests = Image.new('RGBA', (32, 16), (0, 0, 0, 0))
    paint(pests, slug().px, 0, 0)
    paint(pests, weed().px, 16, 0)
    pests.save(out / 'pests.png')

    # the seed picker's icons: each crop's ready picture, the 24 rows from its top (or
    # from the soil up, for short crops), so a sunflower shows its head
    icons = Image.new('RGBA', (24, 24 * len(plants)), (0, 0, 0, 0))
    for row in range(len(plants)):
        cell = sheet.crop((4 * CELL_W, row * CELL_H, 5 * CELL_W, (row + 1) * CELL_H))
        bbox = cell.getbbox()
        top = min(bbox[1] if bbox else 15, 15)
        icon = cell.crop((0, top, 24, top + 24))
        px = icon.load()
        for y in range(24):  # the twinkle star is for the garden, not the picker
            for x in range(24):
                if px[x, y][3] and hexs(px[x, y][:3]) in SPARKS:
                    px[x, y] = (0, 0, 0, 0)
        icons.alpha_composite(icon, (0, row * 24))
    icons.save(out / 'icons.png')

    critters = Image.new('RGBA', (16 * 9, 16), (0, 0, 0, 0))
    for i, cell in enumerate(critter_cells()):
        paint(critters, cell.px, i * 16, 0)
    critters.save(out / 'critters.png')
    big = Image.new('RGBA', (16 * 9, 16), rgb('#5a9a48') + (255,))
    big.alpha_composite(critters)
    big.resize((16 * 9 * 8, 16 * 8), Image.NEAREST).save(ROOT / 'art/gen/critters-preview.png')

    # a preview at 4x: each crop standing on moist soil as in the game (cell bottom
    # row 37 on tile row 22), then the soil states and the pests on soil
    k, gap = 4, 2
    cw, ch = 24 + gap, 40 + gap
    prev = Image.new('RGBA', (cw * len(COLUMNS) + gap, ch * len(plants) + 40), rgb('#efe6d2') + (255,))
    moist = soil_tile('moist', 41)
    for row in range(len(plants)):
        for col in range(len(COLUMNS)):
            ox, oy = gap + col * cw, gap + row * ch
            paint(prev, moist, ox, oy + 15)
            prev.alpha_composite(sheet.crop((col * CELL_W, row * CELL_H, (col + 1) * CELL_W, (row + 1) * CELL_H)), (ox, oy))
    by = ch * len(plants) + 4
    prev.alpha_composite(soil, (gap, by))
    for i in range(2):
        paint(prev, moist, gap + 24 * 4 + 4 + i * 26, by)
        prev.alpha_composite(pests.crop((i * 16, 0, i * 16 + 16, 16)), (gap + 24 * 4 + 8 + i * 26, by + 6))
    prev = prev.resize((prev.width * k, prev.height * k), Image.NEAREST)
    prev.save(ROOT / 'art/gen/preview.png')
    print('wrote', out / 'plants.png', sheet.size, out / 'soil.png', out / 'pests.png')


if __name__ == '__main__':
    main()
