"""Export the family sprites from the prototype test sheets to public/sprites/family.png.

The pixel maps and palettes live in art/prototype/sheet.py, sheet2.py and sheet3.py
(the settled silhouettes: her red ponytail, his glasses and coffee mug, the son at
half her height). Those scripts draw a whole test sheet when imported, so this
reads their literals with `ast` instead of running them.

    family.png, 80 x 72: one row per person (sister, husband, son), five 16 x 24
    frames each, feet on the bottom row of the cell:
        stand, step (left foot up), stand, step (right foot up), kneel
    The son is 12 x 14, drawn in the bottom-left of his cells.

Run from the repo root:  nix develop -c python art/gen/family.py
"""

import ast
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PROTO = ROOT / 'art/prototype'


def literals(name):
    """Top-level `X = {...}` / `X = [...]` and `X.update({...})` literals in a script."""
    tree = ast.parse((PROTO / name).read_text())
    found, updates = {}, {}
    for node in tree.body:
        if isinstance(node, ast.Assign) and isinstance(node.targets[0], ast.Name):
            try:
                found[node.targets[0].id] = ast.literal_eval(node.value)
            except ValueError:
                pass
        elif (isinstance(node, ast.Expr) and isinstance(node.value, ast.Call)
              and isinstance(node.value.func, ast.Attribute) and node.value.func.attr == 'update'):
            updates.setdefault(node.value.func.value.id, {}).update(ast.literal_eval(node.value.args[0]))
    return found, updates


s1, _ = literals('sheet.py')
s2, u2 = literals('sheet2.py')
s3, u3 = literals('sheet3.py')

PAL = dict(s1['PAL'])
PAL.update(u2.get('PAL', {}))
PAL.update(u3.get('PAL', {}))
OUTLINE = dict(s2['OUTLINE'])
OUTLINE.update(u3.get('OUTLINE', {}))
EYE = '#1b1a1f'

FAMILY = [  # name, map, eye pixels, first row of the legs
    ('sister', s3['SISTER'], [(6, 6), (9, 6)], 17),
    ('husband', s3['HUSBAND'], [(6, 6), (9, 6)], 17),
    ('son', s3['SON'], [(4, 4), (7, 4)], 11),
]


def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def colours(rows, eyes):
    """Each 'o' outline pixel takes the dark colour of the material it touches (sheet2.selout)."""
    h, w = len(rows), len(rows[0])
    out = [[None] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            ch = rows[y][x]
            if ch == '.':
                continue
            if ch != 'o':
                out[y][x] = PAL[ch]
                continue
            counts = {}
            for dx, dy in [(0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h:
                    for group, col in OUTLINE.items():
                        if rows[ny][nx] in group:
                            counts[col] = counts.get(col, 0) + 1
            out[y][x] = max(counts, key=counts.get) if counts else '#2a2228'
    for (ex, ey) in eyes:
        out[ey][ex] = EYE
    return out


def step(grid, legs, left):
    """One foot lifted a pixel: the leg on that side moves up, leaving the other planted."""
    h, w = len(grid), len(grid[0])
    out = [row[:] for row in grid]
    cols = range(0, w // 2) if left else range(w // 2, w)
    for x in cols:
        for y in range(legs, h):
            out[y][x] = grid[y + 1][x] if y + 1 < h else None
    return out


def kneel(grid, legs):
    """Crouched to the soil: the body drops three pixels over the folded legs."""
    h, w = len(grid), len(grid[0])
    drop = 3
    out = [[None] * w for _ in range(h)]
    for y in range(legs, h):  # legs first, the body drawn over them
        out[y] = grid[y][:]
    for y in range(0, legs):
        for x in range(w):
            if grid[y][x]:
                out[y + drop][x] = grid[y][x]
    return out


def main():
    sheet = Image.new('RGBA', (80, 72), (0, 0, 0, 0))
    p = sheet.load()
    for row, (name, rows, eyes, legs) in enumerate(FAMILY):
        grid = colours(rows, eyes)
        frames = [grid, step(grid, legs, True), grid, step(grid, legs, False), kneel(grid, legs)]
        for f, frame in enumerate(frames):
            ox, oy = f * 16, row * 24 + 24 - len(frame)
            for y, line in enumerate(frame):
                for x, col in enumerate(line):
                    if col:
                        p[ox + x, oy + y] = rgb(col)
    out = ROOT / 'public/sprites/family.png'
    sheet.save(out)
    sheet.resize((80 * 6, 72 * 6), Image.NEAREST).save(ROOT / 'art/gen/family-preview.png')
    print('wrote', out, sheet.size)


if __name__ == '__main__':
    main()
