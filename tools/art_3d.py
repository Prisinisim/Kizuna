# Kizuna art for the 3D world view. (c) 2026 Prisinisim.
# Upright, front-facing props that stand in the 3D village, and house textures.
import random

from PIL import Image

from art_hd import C, R, Canvas, solid


def tree_round(seed):
    rnd = random.Random(seed)
    cv = Canvas(32, 48)
    cv.rect(13, 34, 18, 46, R["wood"])
    cv.ell(16, 30, 13, 9, R["leaf"])
    cv.ell(16, 20, 12, 10, R["leaf"])
    cv.ell(16, 11, 9, 8, R["leaf"])
    cv.shade()
    for _ in range(26):
        x, y = rnd.randrange(5, 27), rnd.randrange(4, 36)
        if cv.part[y][x] and cv.part[y][x] > 1 and cv.col[y][x] != C["grass4"]:
            cv.px(x, y, C["grass1"] if x + y < 40 else C["grass4"])
    for y in (24, 33):  # layer shadows between leaf clusters
        for x in range(6, 27):
            if cv.part[y][x] and cv.part[y][x] > 1 and rnd.random() < 0.7:
                cv.px(x, y, C["grass4"])
    cv.px(14, 38, C["wood3"])
    cv.px(17, 42, C["wood3"])
    cv.outline()
    return cv.image()


def tree_pine(seed):
    rnd = random.Random(seed)
    cv = Canvas(32, 48)
    cv.rect(14, 38, 17, 46, R["wood"])
    dark = ((70, 150, 96), (40, 104, 76), (24, 64, 54))
    for top, bot, half in [(2, 16, 7), (9, 26, 10), (17, 36, 13), (26, 41, 14)]:
        cv.poly([(16, top), (16 + half, bot), (16 - half, bot)], dark)
    cv.shade()
    for _ in range(18):
        x, y = rnd.randrange(6, 26), rnd.randrange(6, 40)
        if cv.part[y][x] and cv.part[y][x] > 1:
            cv.px(x, y, (110, 190, 120) if x < 16 else (24, 64, 54))
    cv.outline()
    return cv.image()


def lantern():
    cv = Canvas(16, 32)
    cv.rect(3, 28, 12, 30, R["stone"])
    cv.rect(6, 18, 9, 27, R["stone"])
    cv.rect(4, 15, 11, 17, R["stone"])
    cv.rect(4, 9, 11, 14, R["stone"])
    cv.poly([(1, 9), (15, 9), (11, 4), (5, 4)], R["stone"])
    cv.rect(7, 1, 8, 3, R["stone"])
    cv.shade()
    cv.rect(6, 10, 9, 13, R["gold"], flat=True)
    cv.px(7, 10, C["paper"])
    cv.px(8, 11, C["gold1"])
    cv.outline()
    return cv.image()


def sign():
    cv = Canvas(16, 20)
    cv.rect(7, 11, 8, 18, R["wood"])
    cv.rect(1, 2, 14, 11, R["wood"])
    cv.shade()
    for y, x1 in ((5, 12), (7, 10), (9, 11)):
        cv.hline(4, x1, y, C["wood3"])
    cv.outline()
    return cv.image()


def shrine():
    cv = Canvas(32, 32)
    cv.rect(4, 26, 27, 29, R["stone"])
    cv.rect(8, 23, 23, 25, R["stone"])
    cv.rect(10, 13, 21, 22, R["wood"])
    cv.poly([(2, 14), (29, 14), (24, 6), (7, 6)], R["red"])
    cv.rect(14, 2, 17, 6, R["red"])
    cv.shade()
    cv.hline(6, 25, 6, C["red1"])
    cv.rect(12, 15, 19, 21, R["gold"], flat=True)
    cv.rect(14, 16, 17, 20, (C["paper"], C["paper"], C["paper"]), flat=True)
    cv.hline(10, 21, 13, C["wood3"])
    for x in (12, 15, 18):  # paper streamers
        cv.vline(x, 14, 17, C["paper"])
    cv.outline()
    return cv.image()


def fence():
    cv = Canvas(16, 16)
    bamboo = (C["grass1"], (150, 196, 96), C["grass3"])
    rope = (C["sand1"], C["sand2"], C["sand3"])
    cv.rect(0, 5, 15, 6, rope)
    cv.rect(0, 10, 15, 11, rope)
    for x in (1, 6, 11):
        cv.rect(x, 1, x + 3, 15, bamboo)
    cv.shade()
    for x in (1, 6, 11):
        cv.hline(x, x + 3, 8, C["grass4"])
        cv.hline(x, x + 3, 1, C["grass1"])
    cv.outline()
    return cv.image()


def chest(opened):
    cv = Canvas(16, 16)
    if opened:
        cv.rect(1, 1, 14, 5, R["wood"])
        cv.rect(1, 6, 14, 14, R["wood"])
        cv.shade()
        cv.rect(2, 6, 13, 8, R["gold"], flat=True)
        cv.hline(3, 12, 6, C["gold1"])
        cv.rect(7, 10, 8, 12, R["gold"], flat=True)
    else:
        cv.poly([(1, 7), (14, 7), (13, 2), (2, 2)], R["wood"])
        cv.rect(1, 7, 14, 14, R["wood"])
        cv.shade()
        cv.hline(1, 14, 7, C["wood3"])
        cv.rect(1, 2, 2, 14, R["gold"], flat=True)
        cv.rect(13, 2, 14, 14, R["gold"], flat=True)
        cv.rect(6, 6, 9, 10, R["gold"], flat=True)
        cv.px(6, 6, C["gold1"])
        cv.px(7, 8, C["ink"])
        cv.px(7, 9, C["ink"])
    cv.outline()
    return cv.image()


def tuft(seed):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (16, 12), (0, 0, 0, 0))
    for bx in range(-1, 16, 3):
        h = rnd.randrange(7, 12)
        lean = rnd.choice((-1, 0, 1))
        for y in range(h):
            yy = 11 - y
            x = bx + (lean if y > h * 0.6 else 0)
            for dx in (0, 1):
                xx = x + dx
                if 0 <= xx < 16:
                    t = y / h
                    c = C["grass1"] if t > 0.75 else C["grass2"] if t > 0.4 else C["grass3"] if t > 0.15 else C["grass4"]
                    if dx == 1 and t <= 0.75:
                        c = C["grass3"] if c == C["grass2"] else C["grass4"]
                    img.putpixel((xx, yy), c + (255,))
    return img


def bubble():
    cv = Canvas(16, 16)
    cv.ell(8, 7, 6.5, 6, R["paper"], flat=True)
    cv.poly([(6, 11), (10, 11), (7, 15)], R["paper"], flat=True)
    cv.rect(7, 3, 8, 8, (C["red2"],) * 3, flat=True)
    cv.rect(7, 10, 8, 10, (C["red2"],) * 3, flat=True)
    cv.outline()
    return cv.image()


def shadow():
    img = Image.new("RGBA", (16, 8), (0, 0, 0, 0))
    for y in range(8):
        for x in range(16):
            d = ((x + 0.5 - 8) / 7.5) ** 2 + ((y + 0.5 - 4) / 3.5) ** 2
            if d <= 1:
                img.putpixel((x, y), (20, 30, 20, 90 if d < 0.6 else 60))
    return img


# ------------------------------------------------------------------ houses
def house_front(cells, door):
    """Front wall, 16 px per cell wide, 24 px tall: posts, shoji panels, stone footing, a curtained door."""
    w, h = cells * 16, 24
    img = solid(w, h, C["paper"])
    for y in range(h):
        for x in range(w):
            cx = x % 16
            c = None
            if y <= 1:
                c = C["wood3"] if y == 0 else C["wood2"]
            elif y >= 21:
                c = C["stone2"] if y < 23 else C["stone3"]
                if (x + y * 3) % 7 == 0:
                    c = C["stone3"]
            elif cx <= 1:
                c = C["wood2"] if cx == 0 else C["wood1"]
            elif y in (2, 11):
                c = C["wood2"]
            elif cx in (8,) or y in (6, 16):
                c = C["cream"]
            if c:
                img.putpixel((x, y), c + (255,))
    for x in range(w - 2, w):
        for y in range(2, 21):
            img.putpixel((x, y), C["wood2"] + (255,))
    dx = door * 16
    for y in range(2, 21):
        for x in range(dx + 2, dx + 14):
            c = C["indigo3"]
            if y <= 12:
                c = C["red2"]
                if x in (dx + 7, dx + 8):
                    c = C["red3"]
                if y == 12:
                    c = C["red3"]
                if y == 3:
                    c = C["red1"]
            img.putpixel((x, y), c + (255,))
    for (x, y) in [(4, 8), (5, 7), (5, 9), (6, 8), (10, 8), (11, 7), (11, 9), (12, 8)]:
        img.putpixel((dx + x, y), C["paper"] + (255,))
    return img


def house_side(cells):
    w, h = cells * 16, 24
    img = solid(w, h, C["cream"])
    for y in range(h):
        for x in range(w):
            c = None
            if y <= 1:
                c = C["wood3"]
            elif y >= 21:
                c = C["stone2"] if y < 23 else C["stone3"]
            elif x % 16 <= 1 or y == 11:
                c = C["wood2"]
            if c:
                img.putpixel((x, y), c + (255,))
    return img


def house_gable(cells):
    """Triangle above a side wall, as a full rectangle (the mesh cuts it)."""
    w, h = cells * 16, 16
    img = solid(w, h, C["paper"])
    for y in range(h):
        for x in range(w):
            if x % 12 == 0 or y % 8 == 7:
                img.putpixel((x, y), C["wood2"] + (255,))
    return img


def roof(cells_w, rows):
    """One slope of the gabled roof: tile rows, a ridge cap at the top, a wooden eave at the bottom."""
    w, h = cells_w * 16 + 8, rows * 8
    img = solid(w, h, C["slate2"])
    for y in range(h):
        for x in range(w):
            row = y % 6
            c = C["slate2"]
            if row == 5:
                c = C["slate3"]
            elif row == 0:
                c = C["slate1"]
            elif (x + (4 if (y // 6) % 2 else 0)) % 8 == 0:
                c = C["slate3"]
            if y <= 2:
                c = (C["ink"], C["stone4"], C["slate1"])[y]
            if y >= h - 3:
                c = (C["wood1"], C["wood2"], C["wood3"])[y - (h - 3)]
            if x <= 1 or x >= w - 2:
                c = C["ink"] if x in (0, w - 1) else C["slate3"]
            img.putpixel((x, y), c + (255,))
    return img


def bramble():
    cv = Canvas(24, 24)
    thorn = ((150, 110, 160), (104, 70, 118), (62, 40, 76))
    cv.ell(7, 15, 7, 7, thorn)
    cv.ell(16, 13, 7, 8.5, thorn)
    cv.ell(12, 6, 5, 4.5, thorn)
    cv.ell(12, 19, 10, 4.5, thorn)
    cv.shade()
    for (x, y) in [(3, 11), (8, 8), (13, 3), (20, 8), (22, 14), (2, 18), (11, 13), (17, 18), (6, 21)]:
        cv.px(x, y, C["paper"]); cv.px(x, y - 1, (196, 160, 226))
    cv.outline()
    return cv.image()


def boulder():
    cv = Canvas(24, 22)
    cv.ell(12, 12, 11, 9.5, R["stone"])
    cv.ell(9, 5, 6, 3, R["grass"])
    cv.shade()
    cv.hline(6, 9, 9, C["stone1"]); cv.hline(14, 18, 16, C["stone3"]); cv.px(16, 15, C["stone3"])
    cv.outline()
    return cv.image()


def mist():
    img = Image.new("RGBA", (32, 26), (0, 0, 0, 0))
    puffs = [(9, 16, 8), (20, 14, 9), (15, 8, 7), (25, 19, 6), (6, 20, 5)]
    for y in range(26):
        for x in range(32):
            best = min(((x - px) ** 2 + (y - py) ** 2) ** 0.5 - r for px, py, r in puffs)
            if best < -3:
                img.putpixel((x, y), (190, 164, 216, 255))
            elif best < 0 and (x + y) % 2 == 0:
                img.putpixel((x, y), (150, 120, 186, 255))
    return img


def stones():
    cv = Canvas(16, 16)
    cv.ell(5, 5, 4, 3, R["stone"])
    cv.ell(11, 11, 4, 3, R["stone"])
    cv.shade()
    cv.outline()
    return cv.image()


def build_props():
    """Returns a list of (name, image) for the props atlas."""
    return [
        ("tree_round0", tree_round(1)), ("tree_round1", tree_round(2)),
        ("tree_pine0", tree_pine(3)), ("tree_pine1", tree_pine(4)),
        ("lantern", lantern()), ("sign", sign()), ("shrine", shrine()),
        ("fence", fence()), ("chest", chest(False)), ("chest_open", chest(True)),
        ("tuft0", tuft(1)), ("tuft1", tuft(2)), ("bubble", bubble()), ("shadow", shadow()),
        ("bramble", bramble()), ("boulder", boulder()), ("mist", mist()), ("stones", stones()),
    ]


def pack(items):
    """Simple shelf packing. Returns (atlas image, {name: [x, y, w, h]})."""
    W = 256
    x = y = shelf = 0
    rects = {}
    for name, im in sorted(items, key=lambda t: -t[1].size[1]):
        w, h = im.size
        if x + w > W:
            x, y, shelf = 0, y + shelf + 1, 0
        rects[name] = [x, y, w, h]
        x += w + 1
        shelf = max(shelf, h)
    atlas = Image.new("RGBA", (W, y + shelf + 1), (0, 0, 0, 0))
    for name, im in items:
        r = rects[name]
        atlas.alpha_composite(im, (r[0], r[1]))
    return atlas, rects
