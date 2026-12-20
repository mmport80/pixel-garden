from PIL import Image, ImageDraw, ImageFont
import sheet2 as v2
from sheet2 import PAL, OUTLINE, hexrgb, soil, draw_grid, silhouette, put

PAL.update({
    # husband: dark hair, glasses, navy jumper, brown trousers and shoes, coffee mug
    'D': '#211a1a', 'E': '#3d302c', 'F': '#5f4c42',
    'L': '#1b1a1f', 'I': '#cfe3ee',
    'M': '#22304a', 'N': '#33476e', 'Q': '#5272a3',
    'T': '#4a3f36', 'U': '#342c26', 'H': '#6a4430',
    'w': '#ece8dc', 'V': '#b4ad9c', 'X': '#d9d4ca',
    # son: bright blue jumper, yellow wellies (gloves colours g/f)
    'K': '#7fb0ee', 'j': '#3d7fd8', 'J': '#2a5aa8',
})
OUTLINE.update({
    'DEF': '#120d0c', 'MNQ': '#141c30', 'TU': '#1d1814', 'H': '#2e1d14',
    'wV': '#6b655a', 'KjJ': '#1a3566',
})

SISTER = [
    "................",
    ".....oooooo.....",
    "....ohllhhho....",
    "...ohllhhhhhoo..",
    "...ohlrrrrhrgo..",
    "...ohkkkkkkhohho",
    "...okkokkoksohro",
    "...okPkkkkPsohro",
    "....okksskso.hro",
    ".....osssso..oro",
    "..omqqqnnnnnmoo.",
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

HUSBAND = [
    "................",
    ".....oooooo.....",
    "....oFFEEEEo....",
    "...oFEEEEEEDo...",
    "...oEDDDDDDDo...",
    "...okLLkkLLso...",
    "...oLkoLLokLo...",
    "...okkkkkkkso...",
    "....okksssso....",
    ".....osssso..X..",
    "..oMQQNNNNNMoooX",
    ".oMQNNNNNNMowwwo",
    ".oMQNNNNNNkkwwVo",
    ".oMQNNNNNNMoVVVo",
    ".oMQNNNNNNMMoo..",
    ".okQNNNNNNMMo...",
    "..oMMMMMMMMMo...",
    "...oTTTTTTUUo...",
    "...oTTTUUTUUo...",
    "...oTTo..oTUo...",
    "...oHHo..oHHo...",
    "..oHHHo..oHHHo..",
    "..ooooo..ooooo..",
    "................",
]

SON = [
    "...oooooo...",
    "..ohllhhho..",
    ".ohllhhhhho.",
    ".ohrrrrrrho.",
    ".ohkokkokho.",
    ".ohPkkkkPho.",
    "..okksskko..",
    "..oKKjjKKo..",
    ".oKjjjjjjJo.",
    ".oKjjjjjjJo.",
    ".okjjjjjJko.",
    "..oxxxxuuo..",
    "..ogfo.ogfo.",
    "..oooo.oooo.",
]

for name, rows, w in [('sister', SISTER, 16), ('husband', HUSBAND, 16), ('son', SON, 12)]:
    for r in rows:
        assert len(r) == w, (name, r, len(r))


def build(rows, eyes):
    grid, cols = v2.selout(rows)
    for (ex, ey) in eyes:
        grid[ey][ex] = 'EYE'
    cols['EYE'] = '#1b1a1f'
    # glasses frames stay as drawn
    return grid, cols


FAMILY = [
    ('Sister', build(SISTER, [(6, 6), (9, 6)]), 24),
    ('Husband', build(HUSBAND, [(6, 6), (9, 6)]), 24),
    ('Son', build(SON, [(4, 4), (7, 4)]), 14),
]

W, H = 176, 104
BG = hexrgb('#efe6d2')
img = Image.new('RGBA', (W, H), BG)

ground_y = 40  # feet line for row 1
for row, mode in enumerate(['colour', 'sil']):
    gy = ground_y + row * 44
    for i in range(10):
        draw_map_rows = soil('moist', 200 + row * 10 + i)
        v2.draw_map(img, draw_map_rows, 8 + i * 16, gy - 6)
    x = 16
    for name, (grid, cols), h in FAMILY:
        w = len(grid[0])
        top = gy + 2 - h
        # contact shadow
        for sx in range(x + 1, x + w - 1):
            put(img, sx, gy + 1, '1')
        if mode == 'colour':
            draw_grid(img, grid, cols, x, top)
        else:
            silhouette(img, grid, x, top)
        x += w + 14
    # old v2 sister for comparison, silhouette row only
    if mode == 'sil':
        grid, cols = v2.SIS_GRID, v2.SIS_COL
        silhouette(img, grid, x + 18, gy + 2 - 24)
    else:
        grid, cols = v2.SIS_GRID, v2.SIS_COL
        draw_grid(img, grid, cols, x + 18, gy + 2 - 24)

SCALE = 5
big = img.resize((W * SCALE, H * SCALE), Image.NEAREST)
d = ImageDraw.Draw(big)
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s)
ink, quiet = (60, 48, 36), (120, 104, 86)
d.text((8 * SCALE, 3 * SCALE), 'Family: ponytail, coffee mug, half-height son', font=F(20), fill=ink)
d.text((8 * SCALE, 50 * SCALE), 'Silhouette test', font=F(20), fill=ink)
d.text((122 * SCALE, 8 * SCALE + 4), 'previous sister', font=F(14), fill=quiet)

strip = img.crop((0, 8, W, H)).resize((W * 3, (H - 8) * 3), Image.NEAREST)
final = Image.new('RGBA', (W * SCALE, H * SCALE + 44 + strip.height + 16), BG)
final.paste(big, (0, 0))
d2 = ImageDraw.Draw(final)
d2.text((8 * SCALE, H * SCALE + 10), 'Actual size on a phone at 3x:', font=F(18), fill=ink)
final.paste(strip, (8 * SCALE, H * SCALE + 44))
final.save('pixel_garden_family_v3.png')
print(final.size)
