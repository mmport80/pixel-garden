import math
import random
from PIL import Image, ImageDraw, ImageFont

import sheet as old  # first-pass maps, used for the "before" column

def hexrgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)

# ---------------------------------------------------------------- palette (hue-shifted)
PAL = dict(old.PAL)
PAL.update({
    # foliage: shadows lean blue-green, highlights lean yellow-green
    'a': '#183238', 'b': '#255440', 'c': '#3f803f', 'd': '#79b14a', 'e': '#c2d36a',
    # stems
    'S': '#2c5a3a',
    # soil, slightly warmer lights and cooler darks
    '1': '#35262a', '2': '#583c2c', '3': '#7b5636', '4': '#a07a4e', '5': '#c09a64',
    # water
    'A': '#6f97b8', 'B': '#c4dceb', 'C': '#4c7091',
})

# selective outline colours by neighbouring material
OUTLINE = {
    'rhl': '#4a1a12',   # hair
    'ksP': '#7a4034',   # skin
    'mnq': '#252d18',   # jacket
    'ux':  '#181f33',   # jeans
    'gf':  '#5e4214',   # gloves
    'zt':  '#132a1c',   # boots
}


def put(img, x, y, ch):
    img.load()[x, y] = hexrgb(PAL[ch])


def draw_map(img, rows, ox, oy, pal=PAL):
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != '.':
                px[ox + x, oy + y] = hexrgb(pal[ch])


# ---------------------------------------------------------------- soil with clusters
SHAPES = [
    [(0, 0), (1, 0)], [(0, 0), (0, 1)], [(0, 0), (1, 0), (0, 1)],
    [(0, 0), (1, 0), (1, 1)], [(0, 0), (0, 1), (1, 1)], [(0, 0), (1, 1)],
]


def soil(state, seed):
    rnd = random.Random(seed)
    base = {'dry': '4', 'moist': '2', 'wet': '2'}[state]
    g = [[base] * 16 for _ in range(16)]
    taken = set()

    def place(ch, n):
        tries = 0
        while n > 0 and tries < 500:
            tries += 1
            sx, sy = rnd.randrange(16), rnd.randrange(16)
            shape = rnd.choice(SHAPES)
            cells = [((sx + dx) % 16, (sy + dy) % 16) for dx, dy in shape]
            # keep clusters from touching each other (wraps, so the tile is seamless)
            near = {((x + ox) % 16, (y + oy) % 16) for x, y in cells
                    for ox in (-1, 0, 1) for oy in (-1, 0, 1)}
            if near & taken:
                continue
            for c in cells:
                taken.add(c)
                g[c[1]][c[0]] = ch
            n -= 1

    if state == 'dry':
        cracks = [(2, 3), (3, 3), (4, 4), (5, 4), (5, 5), (6, 6),
                  (10, 2), (11, 3), (11, 4), (12, 4),
                  (8, 10), (9, 10), (10, 11), (11, 11), (11, 12),
                  (2, 12), (3, 12), (4, 13)]
        for x, y in cracks:
            g[y][x] = '2'
            taken.add((x, y))
            # lit lip on the top-left side of each crack
            lx, ly = x, y - 1
            if g[ly][lx] == '4':
                g[ly][lx] = '5'
                taken.add((lx, ly))
        place('3', 8)
    elif state == 'moist':
        place('1', 9)
        place('3', 6)
    else:
        puddles = [(5, 5, 3.8, 2.5), (11.5, 11.5, 3.2, 2.2)]
        for cx, cy, rx, ry in puddles:
            for y in range(16):
                for x in range(16):
                    d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2
                    if d <= 1.0:
                        g[y][x] = 'A'
                        taken.add((x, y))
                    elif d <= 1.7 and g[y][x] == '2':
                        g[y][x] = '1'  # dark wet rim
                        taken.add((x, y))
            # highlight top-left, deeper water bottom-right
            hx, hy = int(cx - rx * 0.4), int(cy - ry * 0.5)
            g[hy][hx] = 'B'
            g[hy][hx + 1] = 'B'
            bx, by = int(cx + rx * 0.5), int(cy + ry * 0.5)
            g[by][bx] = 'C'
            g[by][bx - 1] = 'C'
        place('1', 5)
    return [''.join(r) for r in g]


# ---------------------------------------------------------------- bushes from lit bundles
def bush(bundles, flowers=(), sparkle=None, mound=True):
    grid = [['.'] * 16 for _ in range(16)]
    lx, ly = -0.7071, -0.7071  # light from top-left
    for (cx, cy, r) in sorted(bundles, key=lambda b: b[1]):
        for y in range(16):
            for x in range(16):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                dist = math.hypot(dx, dy)
                if dist > r:
                    continue
                local = (dx * lx + dy * ly) / r
                globl = ((7.5 - x) + (7.0 - y)) / 12.0
                s = 0.6 * local + 0.4 * globl
                edge = dist > r - 1.0
                if edge and (dx * lx + dy * ly) < 0:
                    ch = 'a'  # shadow-side rim acts as the outline
                elif s > 0.68:
                    ch = 'e'
                elif s > 0.32:
                    ch = 'd'
                elif s > -0.05:
                    ch = 'c'
                elif s > -0.42:
                    ch = 'b'
                else:
                    ch = 'a'
                grid[y][x] = ch
    for (fx, fy, col) in flowers:
        for ddx, ddy in [(0, -1), (-1, 0), (1, 0), (0, 1)]:
            grid[fy + ddy][fx + ddx] = col
        grid[fy][fx] = 'y'
    if sparkle:
        sx, sy = sparkle
        for ddx, ddy in [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)]:
            grid[sy + ddy][sx + ddx] = '*'
    if mound:
        rows = ["....43333334....", "...4333333332...", "...1111111111..."]
        for i, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch != '.' and grid[12 + i][x] == '.':
                    grid[12 + i][x] = ch
    return [''.join(r) for r in grid]


MATURE_B = [(5.5, 5.5, 3.2), (10.5, 5.0, 3.0), (3.5, 8.5, 3.0), (8.0, 7.5, 3.6),
            (12.5, 8.5, 2.8), (6.0, 10.5, 3.0), (10.5, 10.5, 3.0)]
MATURE = bush(MATURE_B)
READY = bush(MATURE_B, flowers=[(5, 3, 'w'), (10, 3, 'v'), (13, 6, 'w')], sparkle=(14, 1))
GROWING = bush([(6.0, 9.5, 2.6), (10.0, 9.5, 2.6), (8.0, 7.5, 2.6)])

SPROUT = [
    "................", "................", "................", "................",
    "................", "................", "................",
    "....ed....cb....",
    "...edcc..dcba...",
    "....dcSSccba....",
    ".......SS.......",
    "................",
    "....43333334....",
    "...4333333332...",
    "...1111111111...",
    "................",
]
SEED = old.SEED

SISTER = [
    "................",
    ".....oooooo.....",
    "....ohllhhho....",
    "...ohllhhhhho...",
    "...ohlrrrrhro...",
    "...ohrkkkkrro...",
    "...ohkokkosro...",
    "...ohPkkkkPro...",
    "...olhksskhro...",
    "...orhrssrrro...",
    "..omrqqnnnnrmo..",
    ".oqnnnnmmnnnmmo.",
    ".oqnnnnmmnnnmmo.",
    ".oqnqnnmmnnmnmo.",
    ".oqnnnnmmnnnmmo.",
    ".oggnnnmmnnmffo.",
    "..oommmmmmmmoo..",
    "...oxxxxxxuuo...",
    "...oxxxuuxuuo...",
    "...oxxo..oxuo...",
    "...ozzo..ozzo...",
    "..otzzo..otzzo..",
    "..ozzzo..ozzzo..",
    "..ooooo..ooooo..",
]
for r in SISTER:
    assert len(r) == 16, r


def selout(rows):
    """Replace the flat 'o' outline with a dark colour of the material it touches."""
    h, w = len(rows), len(rows[0])
    out = [list(r) for r in rows]
    colours = {}
    for y in range(h):
        for x in range(w):
            if rows[y][x] != 'o':
                continue
            counts = {}
            for dx, dy in [(0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    ch = rows[ny][nx]
                    for group, col in OUTLINE.items():
                        if ch in group:
                            counts[col] = counts.get(col, 0) + 1
            col = max(counts, key=counts.get) if counts else '#2a2228'
            key = 'O' + str(len(colours)) if col not in colours.values() else \
                [k for k, v in colours.items() if v == col][0]
            colours[key] = col
            out[y][x] = key
    # eyes stay near-black for contrast
    return out, colours


def draw_grid(img, grid, colours, ox, oy, pal=PAL):
    px = img.load()
    for y, row in enumerate(grid):
        for x, ch in enumerate(row):
            if ch == '.':
                continue
            col = colours.get(ch) or pal[ch]
            px[ox + x, oy + y] = hexrgb(col)


SIS_GRID, SIS_COL = selout(SISTER)
# keep the eye pixels dark and high-contrast
for (ex, ey) in [(6, 6), (9, 6)]:
    SIS_GRID[ey][ex] = 'EYE'
SIS_COL['EYE'] = '#1b1a1f'


def silhouette(img, grid, ox, oy):
    px = img.load()
    for y, row in enumerate(grid):
        for x, ch in enumerate(row):
            if ch != '.':
                px[ox + x, oy + y] = (20, 20, 24, 255)


# ---------------------------------------------------------------- compose the sheet
W, H = 200, 132
BG = hexrgb('#efe6d2')
img = Image.new('RGBA', (W, H), BG)

# Section A: before / after pairs
ax, ay = 8, 16
pairs_x = [ax, ax + 48, ax + 96]
# mature potato
draw_map(img, old.soil('moist', 10), pairs_x[0], ay, old.PAL); draw_map(img, old.MATURE, pairs_x[0], ay, old.PAL)
draw_map(img, soil('moist', 10), pairs_x[0] + 20, ay); draw_map(img, MATURE, pairs_x[0] + 20, ay)
# ready potato
draw_map(img, old.soil('moist', 11), pairs_x[1], ay, old.PAL); draw_map(img, old.READY, pairs_x[1], ay, old.PAL)
draw_map(img, soil('moist', 11), pairs_x[1] + 20, ay); draw_map(img, READY, pairs_x[1] + 20, ay)
# moist soil, 2x2 so the tiling shows
for i in range(2):
    for j in range(2):
        draw_map(img, old.soil('moist', 41), pairs_x[2] + i * 16 - 8, ay + j * 16 - 8, old.PAL) if False else None
for i in range(2):
    draw_map(img, old.soil('moist', 41), pairs_x[2] + i * 16 - 0, ay, old.PAL)
for i in range(2):
    draw_map(img, soil('moist', 41), pairs_x[2] + 40 + i * 16, ay)

# Section B: sister before / after / silhouette, standing on soil
by = 56
for k, (sx, kind) in enumerate([(ax, 'before'), (ax + 36, 'after'), (ax + 72, 'sil')]):
    for i in range(2):
        draw_map(img, soil('moist', 60 + k * 2 + i), sx + i * 16 - 8, by + 16)
    # soft contact shadow under the feet
    for x in range(sx + 1, sx + 15):
        for y in (by + 23, by + 24):
            if (x - (sx + 7.5)) ** 2 / 49 + (y - (by + 23.5)) ** 2 / 1.5 <= 1:
                put(img, x, y, '1')
    if kind == 'before':
        draw_map(img, old.SISTER, sx, by, old.PAL)
    elif kind == 'after':
        draw_grid(img, SIS_GRID, SIS_COL, sx, by)
    else:
        silhouette(img, SIS_GRID, sx, by)

# Section C: new potato stages, plus dry / waterlogged soil
cy = 100
stages = [SEED, SPROUT, GROWING, MATURE, READY]
for i, rows in enumerate(stages):
    draw_map(img, soil('moist', 70 + i), ax + i * 22, cy)
    draw_map(img, rows, ax + i * 22, cy)
draw_map(img, soil('dry', 80), ax + 5 * 22 + 6, cy)
draw_map(img, soil('wet', 81), ax + 6 * 22 + 6, cy)

SCALE = 5
big = img.resize((W * SCALE, H * SCALE), Image.NEAREST)
d = ImageDraw.Draw(big)
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s)
ink, quiet = (60, 48, 36), (120, 104, 86)
d.text((ax * SCALE, 3 * SCALE), 'Before  /  after', font=F(20), fill=ink)
labels = [(pairs_x[0], 'Mature potato'), (pairs_x[1], 'Ready potato'), (pairs_x[2], 'Moist soil, tiled')]
for x, t in labels:
    d.text((x * SCALE, (ay + 18) * SCALE), t, font=F(15), fill=ink)
d.text((pairs_x[2] * SCALE + 4, (ay + 22) * SCALE), 'before', font=F(13), fill=quiet)
d.text(((pairs_x[2] + 40) * SCALE + 4, (ay + 22) * SCALE), 'after', font=F(13), fill=quiet)
d.text((ax * SCALE, (by - 8) * SCALE), 'Sister: before, after (coloured outline, top-left light), silhouette test',
       font=F(15), fill=ink)
d.text((ax * SCALE, (cy - 9) * SCALE), 'New potato stages, then dry and waterlogged soil', font=F(15), fill=ink)

# actual-size strip at 3x
strip = img.crop((0, by - 2, W, H)).resize((W * 3, (H - by + 2) * 3), Image.NEAREST)
final = Image.new('RGBA', (W * SCALE, H * SCALE + 40 + strip.height + 16), BG)
final.paste(big, (0, 0))
d2 = ImageDraw.Draw(final)
d2.text((ax * SCALE, H * SCALE + 8), 'Actual size on a phone at 3x:', font=F(18), fill=ink)
final.paste(strip, (ax * SCALE, H * SCALE + 40))
final.save('pixel_garden_test_sheet_v2.png')
img.save('pixel_garden_test_sheet_v2_1x.png')
print(final.size)
