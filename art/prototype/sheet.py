import random
from PIL import Image, ImageDraw, ImageFont

PAL = {
    # soil
    '1': '#3b2a20', '2': '#5a3e2b', '3': '#7a5638', '4': '#9c7650',
    # foliage dark -> light
    'a': '#1f3d2b', 'b': '#2f5e34', 'c': '#4e8f3a', 'd': '#7fbf5a', 'e': '#b8dc7a',
    # marker stick and tag
    'W': '#6e4a2e', 'w': '#e8e4d8', 'p': '#a8743f',
    # potato flowers
    'v': '#a58ac9', 'y': '#e8c547', '*': '#fffbe8',
    # character
    'o': '#1b1a1f', 'r': '#7a2418', 'h': '#b8402a', 'l': '#e0703a',
    'k': '#f1c7a5', 's': '#d9a07f', 'P': '#e39a8a',
    'm': '#3e4a2a', 'n': '#5b6b38', 'q': '#7d8f4c',
    'u': '#2b3550', 'x': '#3e4d73',
    'g': '#d9a83a', 'f': '#a87d26',
    'z': '#2b4a33', 't': '#3f6b49',
    # water
    'A': '#6f97b8', 'B': '#b9d3e6',
}

MOUND = [
    "......3bb3......",
    "....33333333....",
    "...4333333334...",
    "...1111111111...",
]

def plant(rows):
    rows = rows + [None] * 0
    assert len(rows) == 16, len(rows)
    for r in rows:
        assert len(r) == 16, (r, len(r))
    return rows

E = "................"

SEED = plant([E, E, E, E, E,
    "..........www...",
    "..........wpw...",
    "..........www...",
    "...........W....",
    "...........W....",
    "...........W....",
    "....4444...W....",
    "...43333334W....",
    "..4333333334....",
    "..1111111111....",
    E])

SPROUT = plant([E, E, E, E, E, E, E,
    "....dc....cd....",
    "...dccd..dccd...",
    "....bccbbccb....",
    ".......bb.......",
] + MOUND + [E])

GROWING = plant([E, E, E, E, E, E,
    "......dd........",
    ".....dccd.dd....",
    "...dd.cbc.dccd..",
    "..dccdbcbdcbc...",
    "..cbbcbbbcbbcd..",
    "...bbabbbabb....",
    "....33abba33....",
    "...4333333334...",
    "...1111111111...",
    E])

MATURE_BODY = [
    "...dccddccddccd.",
    "..dcbccbcbccbcd.",
    ".dcbbcbbbbcbbcd.",
    ".cbbabbcbbabbcd.",
    ".dcbbabbbbabbcc.",
    "..cbaabbbbaabc..",
    "..dbbabbcbbabd..",
    "...cbaabbaabc...",
    "....3bbaabb3....",
    "...4333333334...",
    "...1111111111...",
    E,
]

MATURE = plant([E, E,
    ".......dd.......",
    "....dd.dcd.dd...",
] + MATURE_BODY)

READY = plant([
    ".............*..",
    "............***.",
    "....w..vyv..w*..",
    "...wyw.dvd.wyw..",
] + MATURE_BODY)

SISTER = [
    E,
    ".....oooooo.....",
    "....ohhllhho....",
    "...ohhhllhhho...",
    "...ohhrrrrhho...",
    "...ohrkkkkrho...",
    "...ohkokkokho...",
    "...ohPkkkkPho...",
    "...orhksskhro...",
    "...orhrssrhro...",
    "..omrnnqqnnrmo..",
    ".omnnnnmmnnnnmo.",
    ".omnnnnmmnnnnmo.",
    ".omnqnnmmnnqnmo.",
    ".omnnnnmmnnnnmo.",
    ".ofgnnnmmnnngfo.",
    "..oommmmmmmmoo..",
    "...ouxxxxxxuo...",
    "...ouxxuuxxuo...",
    "...ouxo..oxuo...",
    "...ozzo..ozzo...",
    "..oztzo..oztzo..",
    "..ozzzo..ozzzo..",
    "..ooooo..ooooo..",
]
for r in SISTER:
    assert len(r) == 16, (r, len(r))
assert len(SISTER) == 24


def draw_map(img, rows, ox, oy):
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != '.':
                px[ox + x, oy + y] = hexrgb(PAL[ch])


def hexrgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def soil(state, seed):
    rnd = random.Random(seed)
    rows = []
    for y in range(16):
        row = ''
        for x in range(16):
            v = rnd.random()
            if state == 'dry':
                ch = '3' if v < 0.22 else '4'
            elif state == 'moist':
                ch = '1' if v < 0.14 else ('3' if v < 0.22 else '2')
            else:
                ch = '1' if v < 0.4 else '2'
            row += ch
        rows.append(row)
    grid = [list(r) for r in rows]
    if state == 'dry':
        for (x, y) in [(2, 3), (3, 4), (4, 4), (5, 5), (5, 6), (6, 7), (10, 2), (11, 3), (11, 4), (12, 5),
                       (8, 10), (9, 11), (10, 11), (11, 12), (3, 12), (4, 13), (5, 13), (13, 9), (13, 10)]:
            grid[y][x] = '2'
    if state == 'wet':
        puddles = [(4, 4, 3, 2), (11, 10, 3, 2), (11, 3, 1, 1), (3, 12, 2, 1)]
        for (cx, cy, rx, ry) in puddles:
            for y in range(16):
                for x in range(16):
                    if ((x - cx) / (rx + 0.5)) ** 2 + ((y - cy) / (ry + 0.5)) ** 2 <= 1:
                        grid[y][x] = 'A'
            grid[cy - ry][cx - rx + 1] = 'B'
            if rx > 1:
                grid[cy - ry][cx - rx + 2] = 'B'
    return [''.join(r) for r in grid]


S = 1  # 1x canvas
W, H = 168, 120
img = Image.new('RGBA', (W, H), hexrgb('#efe6d2'))

# Row 1: potato stages on moist soil
stages = [('Seed', SEED), ('Sprout', SPROUT), ('Growing', GROWING), ('Mature', MATURE), ('Ready', READY)]
x0, y0, gap = 8, 14, 32
for i, (name, rows) in enumerate(stages):
    ox = x0 + i * gap
    draw_map(img, soil('moist', 7 + i), ox, y0)
    draw_map(img, rows, ox, y0)

# Row 2: soil states
for i, st in enumerate(['dry', 'moist', 'wet']):
    draw_map(img, soil(st, 40 + i), x0 + i * gap, 58)

# Row 2 right: sister standing beside a ready potato on soil
draw_map(img, soil('moist', 90), 120, 66)
draw_map(img, READY, 120, 66)
draw_map(img, SISTER, 104, 58)

# Upscale
SCALE = 6
big = img.resize((W * SCALE, H * SCALE), Image.NEAREST)
d = ImageDraw.Draw(big)
font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 18)
small = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 15)
ink = (60, 48, 36)
d.text((x0 * SCALE, 2 * SCALE), 'Potato, five growth stages (16 x 16)', font=font, fill=ink)
for i, (name, _) in enumerate(stages):
    d.text(((x0 + i * gap) * SCALE, (y0 + 17) * SCALE), name, font=small, fill=ink)
d.text((x0 * SCALE, 46 * SCALE), 'Bed soil: dry, moist, waterlogged', font=font, fill=ink)
for i, st in enumerate(['Dry', 'Moist', 'Waterlogged']):
    d.text(((x0 + i * gap) * SCALE, 75 * SCALE), st, font=small, fill=ink)
d.text((104 * SCALE, 46 * SCALE), 'Sister (16 x 24), to scale', font=font, fill=ink)

# 1x preview inset
d.text((x0 * SCALE, 88 * SCALE), 'Actual size on a phone at 3x:', font=font, fill=ink)
inset = img.crop((0, 12, W, 84)).resize((W * 3, 72 * 3), Image.NEAREST)
final = Image.new('RGBA', (W * SCALE, 92 * SCALE + 72 * 3 + 24), hexrgb('#efe6d2'))
final.paste(big.crop((0, 0, W * SCALE, 92 * SCALE)), (0, 0))
final.paste(inset, (x0 * SCALE, 92 * SCALE))
big = final
big.save('pixel_garden_test_sheet.png')
img.save('pixel_garden_test_sheet_1x.png')
print(big.size)
