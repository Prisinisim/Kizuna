# Kizuna pixel art, high quality set. (c) 2026 Prisinisim.
# Everything here is drawn in code from simple shapes, then shaded and outlined,
# so the whole look stays consistent. build.py turns it into PNG sheets.
import math
import random

from PIL import Image

import art  # for the 5x7 font

# ---------------------------------------------------------------- palette
C = {
    "ink": (38, 26, 36),
    "paper": (255, 248, 230),
    "cream": (244, 228, 192),
    "sand1": (236, 206, 146), "sand2": (210, 166, 106), "sand3": (156, 110, 70),
    "wood1": (204, 140, 84), "wood2": (156, 96, 56), "wood3": (104, 60, 40),
    "grass1": (184, 228, 118), "grass2": (128, 196, 88), "grass3": (80, 150, 70),
    "grass4": (46, 100, 62), "leaf5": (30, 66, 52),
    "water1": (184, 232, 248), "water2": (104, 182, 230), "water3": (60, 120, 192),
    "water4": (40, 78, 142),
    "red1": (250, 146, 112), "red2": (222, 74, 60), "red3": (150, 40, 48),
    "gold1": (255, 230, 120), "gold2": (238, 176, 56), "gold3": (176, 110, 38),
    "stone1": (220, 220, 228), "stone2": (166, 166, 184), "stone3": (108, 108, 130),
    "stone4": (70, 70, 94),
    "skin1": (255, 226, 196), "skin2": (242, 186, 152), "skin3": (196, 130, 108),
    "indigo1": (126, 148, 226), "indigo2": (72, 88, 176), "indigo3": (44, 50, 112),
    "pink1": (255, 196, 214), "pink2": (234, 128, 164), "pink3": (168, 70, 112),
    "teal1": (156, 226, 196), "teal2": (78, 172, 152), "teal3": (40, 110, 104),
    "tan1": (226, 172, 112), "tan2": (178, 116, 72), "tan3": (112, 72, 48),
    "slate1": (122, 132, 172), "slate2": (82, 90, 132), "slate3": (52, 56, 92),
    "plum1": (196, 150, 220), "plum2": (134, 92, 172), "plum3": (82, 52, 112),
}


def ramp(name):
    return (C[name + "1"], C[name + "2"], C[name + "3"])


R = {n: ramp(n) for n in ["sand", "wood", "grass", "water", "red", "gold", "stone", "skin",
                           "indigo", "pink", "teal", "tan", "slate", "plum"]}
R["paper"] = (C["paper"], C["cream"], C["sand1"])
R["dark"] = (C["stone3"], C["stone4"], C["ink"])
R["leaf"] = (C["grass2"], C["grass3"], C["grass4"])
R["hairk"] = ((92, 74, 96), (58, 44, 62), C["ink"])
R["hairb"] = ((150, 98, 64), (104, 64, 44), (66, 40, 34))
R["white"] = (C["paper"], C["stone1"], C["stone2"])


# ---------------------------------------------------------------- canvas
class Canvas:
    """A pixel grid where each shape remembers its part, so it can be shaded."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.col = [[None] * w for _ in range(h)]
        self.part = [[None] * w for _ in range(h)]
        self.ramps = {}
        self.n = 0

    def _new(self, rmp, flat=False):
        self.n += 1
        self.ramps[self.n] = (rmp, flat)
        return self.n

    def _fill(self, inside, rmp, flat=False, clip=None):
        pid = self._new(rmp, flat)
        base = rmp[1] if isinstance(rmp, tuple) and len(rmp) == 3 and isinstance(rmp[0], tuple) else rmp
        for y in range(self.h):
            for x in range(self.w):
                if inside(x + 0.5, y + 0.5) and (clip is None or clip(x, y)):
                    self.col[y][x] = base
                    self.part[y][x] = pid
        return pid

    def ell(self, cx, cy, rx, ry, rmp, flat=False, clip=None):
        return self._fill(lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1, rmp, flat, clip)

    def rect(self, x0, y0, x1, y1, rmp, flat=False, clip=None):
        """Inclusive pixel rect."""
        return self._fill(lambda x, y: x0 <= x - 0.5 <= x1 and y0 <= y - 0.5 <= y1, rmp, flat, clip)

    def poly(self, pts, rmp, flat=False, clip=None):
        def inside(x, y):
            c = False
            n = len(pts)
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 > y) != (y2 > y):
                    xi = x1 + (y - y1) * (x2 - x1) / (y2 - y1)
                    if x < xi:
                        c = not c
            return c
        return self._fill(inside, rmp, flat, clip)

    def px(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.col[y][x] = col
            self.part[y][x] = -1

    def hline(self, x0, x1, y, col):
        for x in range(x0, x1 + 1):
            self.px(x, y, col)

    def vline(self, x, y0, y1, col):
        for y in range(y0, y1 + 1):
            self.px(x, y, col)

    def filled(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h and self.col[y][x] is not None

    def shade(self, light=True):
        """Shadow on the lower right of each part, light on the upper left."""
        out = [row[:] for row in self.col]
        for y in range(self.h):
            for x in range(self.w):
                p = self.part[y][x]
                if p is None or p < 0:
                    continue
                rmp, flat = self.ramps[p]
                if flat:
                    continue

                def same(dx, dy):
                    xx, yy = x + dx, y + dy
                    return 0 <= xx < self.w and 0 <= yy < self.h and self.part[yy][xx] == p
                if not same(1, 1) or not same(1, 0) and not same(0, 1):
                    out[y][x] = rmp[2]
                elif not same(2, 2) and not same(1, 2):
                    out[y][x] = rmp[2]
                elif light and (not same(-1, -1) or not same(-2, -1) and not same(-1, -2)):
                    out[y][x] = rmp[0]
        self.col = out

    def outline(self, col=None, diagonal=False):
        col = col or C["ink"]
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.col[y][x] is not None:
                    continue
                nb = [(1, 0), (-1, 0), (0, 1), (0, -1)]
                if diagonal:
                    nb += [(1, 1), (-1, -1), (1, -1), (-1, 1)]
                if any(self.filled(x + dx, y + dy) and self.part[y + dy][x + dx] != -2 for dx, dy in nb):
                    add.append((x, y))
        for x, y in add:
            self.col[y][x] = col
            self.part[y][x] = -2

    def image(self):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for y in range(self.h):
            for x in range(self.w):
                c = self.col[y][x]
                if c is not None:
                    img.putpixel((x, y), c + (255,))
        return img


def flip(img):
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def over(base, top, ox=0, oy=0):
    b = base.copy()
    b.alpha_composite(top, (ox, oy))
    return b


def solid(w, h, col):
    return Image.new("RGBA", (w, h), col + (255,))


# ---------------------------------------------------------------- ground tiles
def grass_tile(seed, flowers=False):
    rnd = random.Random(seed)
    img = solid(16, 16, C["grass2"])
    # soft speckle
    for _ in range(10):
        x, y = rnd.randrange(16), rnd.randrange(16)
        img.putpixel((x, y), C["grass1"] + (255,))
    for _ in range(6):
        x, y = rnd.randrange(16), rnd.randrange(16)
        img.putpixel((x, y), C["grass3"] + (255,))
    # tufts: little V shapes
    spots = [(3, 4), (11, 2), (7, 10), (13, 12), (2, 13)]
    rnd.shuffle(spots)
    for (x, y) in spots[:3]:
        for dx, dy, c in [(0, 0, "grass3"), (2, 0, "grass3"), (1, 1, "grass3"), (0, -1, "grass1"),
                          (2, -1, "grass1"), (1, 2, "grass4")]:
            xx, yy = (x + dx) % 16, (y + dy) % 16
            img.putpixel((xx, yy), C[c] + (255,))
    if flowers:
        for (x, y), petal in zip([(4, 4), (11, 9), (5, 12)], ["red1", "gold1", "pink1"]):
            for dx, dy in [(0, -1), (-1, 0), (1, 0), (0, 1)]:
                img.putpixel((x + dx, y + dy), C[petal] + (255,))
            img.putpixel((x, y), C["paper"] + (255,))
            img.putpixel((x + 1, y + 1), C["grass4"] + (255,))
    return img


def tallgrass_tile():
    img = solid(16, 16, C["grass3"])
    for row_y in (0, 8):
        for bx in (0, 4, 8, 12):
            # one blade clump, 4 wide, 8 tall
            pts = [
                (1, 1, "grass1"), (2, 1, "grass1"),
                (0, 2, "grass2"), (1, 2, "grass1"), (2, 2, "grass2"), (3, 2, "grass1"),
                (0, 3, "grass2"), (1, 3, "grass2"), (2, 3, "grass2"), (3, 3, "grass2"),
                (0, 4, "grass2"), (1, 4, "grass2"), (2, 4, "grass3"), (3, 4, "grass2"),
                (0, 5, "grass3"), (1, 5, "grass2"), (2, 5, "grass3"), (3, 5, "grass3"),
                (0, 6, "grass4"), (1, 6, "grass3"), (2, 6, "grass4"), (3, 6, "grass4"),
                (0, 7, "leaf5"), (1, 7, "grass4"), (2, 7, "leaf5"), (3, 7, "leaf5"),
            ]
            off = 0 if (bx // 4 + row_y // 8) % 2 == 0 else 0
            for x, y, c in pts:
                img.putpixel((bx + x, row_y + y + off), C[c] + (255,))
            img.putpixel((bx + 1, row_y), C["grass1"] + (255,))
    return img


def fringe(img, side, rnd, col_main="grass2", col_edge="grass3", shade="sand2"):
    """Grass edge eating into a path tile on one side."""
    for i in range(16):
        depth = 2 + (1 if rnd.random() < 0.35 else 0)
        for d in range(depth + 1):
            if side == "n":
                x, y = i, d
            elif side == "s":
                x, y = i, 15 - d
            elif side == "w":
                x, y = d, i
            else:
                x, y = 15 - d, i
            if d < depth - 1:
                c = col_main
            elif d == depth - 1:
                c = col_edge
            else:
                c = shade
            img.putpixel((x, y), C[c] + (255,))


def path_tiles():
    out = []
    for mask in range(16):
        rnd = random.Random(100 + mask)
        img = solid(16, 16, C["sand1"])
        for _ in range(14):
            img.putpixel((rnd.randrange(16), rnd.randrange(16)), C["sand2"] + (255,))
        for _ in range(4):
            x, y = rnd.randrange(3, 13), rnd.randrange(3, 13)
            img.putpixel((x, y), C["paper"] + (255,))
            img.putpixel((x + 1, y), C["sand2"] + (255,))
            img.putpixel((x, y + 1), C["sand3"] + (255,))
            img.putpixel((x + 1, y + 1), C["sand3"] + (255,))
        # mask bit set = neighbour is path on that side (N=1, E=2, S=4, W=8)
        if not mask & 1:
            fringe(img, "n", rnd)
        if not mask & 2:
            fringe(img, "e", rnd)
        if not mask & 4:
            fringe(img, "s", rnd)
        if not mask & 8:
            fringe(img, "w", rnd)
        out.append(img)
    return out


def water_tiles(phase):
    out = []
    for mask in range(16):
        img = solid(16, 16, C["water2"])
        # deep speckle and wave glints that drift with the phase
        for (x, y) in [(3, 3), (11, 6), (6, 12), (13, 13)]:
            img.putpixel((x, y), C["water3"] + (255,))
            img.putpixel((x + 1, y), C["water3"] + (255,))
        waves = [(2, 5), (9, 2), (10, 10), (3, 13)]
        for (x, y) in waves:
            x = (x + phase * 2) % 16
            for dx, c in [(0, "water1"), (1, "water1"), (2, "paper"), (3, "water1")]:
                img.putpixel(((x + dx) % 16, y), C[c] + (255,))
            img.putpixel(((x - 1) % 16, y + 1), C["water1"] + (255,))
        # banks where the neighbour is land (N=1, E=2, S=4, W=8 means water there)
        foam = C["water1"] if phase == 0 else C["paper"]
        if not mask & 1:
            for x in range(16):
                img.putpixel((x, 0), C["grass3"] + (255,))
                img.putpixel((x, 1), C["water4"] + (255,))
                img.putpixel((x, 2), C["water3"] + (255,))
                if (x + phase) % 3:
                    img.putpixel((x, 3), foam + (255,))
        if not mask & 4:
            for x in range(16):
                img.putpixel((x, 15), C["sand2"] + (255,))
                img.putpixel((x, 14), C["sand1"] + (255,))
                if (x + phase) % 3:
                    img.putpixel((x, 13), foam + (255,))
        if not mask & 8:
            for y in range(16):
                img.putpixel((0, y), C["grass3"] + (255,))
                img.putpixel((1, y), C["water4"] + (255,))
                if (y + phase) % 3 and 2 < y < 14:
                    img.putpixel((2, y), foam + (255,))
        if not mask & 2:
            for y in range(16):
                img.putpixel((15, y), C["grass3"] + (255,))
                img.putpixel((14, y), C["water4"] + (255,))
                if (y + phase) % 3 and 2 < y < 14:
                    img.putpixel((13, y), foam + (255,))
        out.append(img)
    return out


# ---------------------------------------------------------------- objects on grass
def on_grass(cv, shadow=None):
    base = grass_tile(7)
    if shadow:
        x0, y0, x1, y1 = shadow
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                base.putpixel((x, y), C["grass3"] + (255,))
    return over(base, cv.image())


def tree_tile():
    cv = Canvas(16, 16)
    cv.rect(6, 11, 9, 14, R["wood"])
    cv.ell(8, 7, 7, 6.2, R["leaf"])
    cv.shade()
    # leafy highlight clusters
    for (x, y) in [(4, 4), (5, 3), (6, 3), (4, 5), (9, 4), (10, 5), (5, 8), (6, 9)]:
        cv.px(x, y, C["grass1"])
    for (x, y) in [(7, 6), (8, 7), (11, 8), (10, 10), (3, 8)]:
        cv.px(x, y, C["grass4"])
    cv.outline()
    return on_grass(cv, (4, 14, 12, 15))


def shrine_tile():
    cv = Canvas(16, 16)
    cv.rect(3, 12, 12, 14, R["stone"])
    cv.rect(5, 6, 10, 11, R["wood"])
    cv.poly([(1, 7), (15, 7), (12, 2), (4, 2)], R["red"])
    cv.shade()
    cv.hline(3, 12, 2, C["red1"])
    cv.rect(6, 8, 9, 10, (C["gold1"], C["gold2"], C["gold3"]), flat=True)
    cv.px(7, 8, C["paper"])
    cv.px(8, 9, C["gold1"])
    cv.hline(5, 10, 6, C["wood3"])
    cv.outline()
    return on_grass(cv, (2, 15, 13, 15))


def lantern_tile():
    cv = Canvas(16, 16)
    cv.rect(4, 13, 11, 14, R["stone"])
    cv.rect(6, 9, 9, 12, R["stone"])
    cv.rect(5, 5, 10, 8, R["stone"])
    cv.poly([(2, 5), (14, 5), (10, 1), (6, 1)], R["stone"])
    cv.shade()
    cv.rect(6, 6, 9, 7, R["gold"], flat=True)
    cv.px(7, 6, C["paper"])
    cv.px(8, 6, C["gold1"])
    cv.outline()
    return on_grass(cv, (3, 15, 12, 15))


def sign_tile():
    cv = Canvas(16, 16)
    cv.rect(7, 9, 8, 14, R["wood"])
    cv.rect(2, 3, 13, 9, R["wood"])
    cv.shade()
    for y in (5, 7):
        cv.hline(4, 11 if y == 5 else 9, y, C["wood3"])
    cv.outline()
    return on_grass(cv, (5, 15, 10, 15))


def chest_tile(opened):
    cv = Canvas(16, 16)
    if opened:
        cv.rect(2, 2, 13, 6, R["wood"])            # lid tipped back
        cv.rect(2, 7, 13, 14, R["wood"])
        cv.shade()
        cv.rect(3, 7, 12, 9, R["gold"], flat=True)  # treasure glow inside
        cv.hline(4, 11, 7, C["gold1"])
        cv.hline(3, 12, 6, C["wood3"])
        cv.rect(7, 10, 8, 12, R["gold"], flat=True)
    else:
        cv.rect(2, 4, 13, 14, R["wood"])
        cv.shade()
        cv.hline(2, 13, 8, C["wood3"])
        cv.rect(2, 4, 3, 14, R["gold"], flat=True)
        cv.rect(12, 4, 13, 14, R["gold"], flat=True)
        cv.rect(6, 7, 9, 10, R["gold"], flat=True)
        cv.px(6, 7, C["gold1"])
        cv.px(7, 8, C["ink"])
        cv.px(7, 9, C["ink"])
    cv.outline()
    return on_grass(cv, (2, 15, 14, 15))


def fence_tile():
    cv = Canvas(16, 16)
    bamboo = (C["grass1"], (150, 196, 96), C["grass3"])
    cv.rect(0, 5, 15, 6, (C["sand1"], C["sand2"], C["sand3"]))
    cv.rect(0, 10, 15, 11, (C["sand1"], C["sand2"], C["sand3"]))
    for x in (2, 7, 12):
        cv.rect(x, 2, x + 2, 14, bamboo)
    cv.shade()
    for x in (2, 7, 12):
        cv.hline(x, x + 2, 8, C["grass4"])
        cv.px(x + 1, 2, C["grass1"])
    cv.outline()
    return on_grass(cv, (0, 15, 15, 15))


def flowers_tile():
    return grass_tile(42, flowers=True)


def roof_tiles(edge):
    """Variant by horizontal neighbours: 0 single, 1 has left, 2 has right, 3 both."""
    out = []
    for v in range(4):
        img = solid(16, 16, C["slate2"])
        has_l, has_r = v & 1, v & 2
        for y in range(16):
            for x in range(16):
                row = y % 4
                if row == 3:
                    c = C["slate3"]
                elif row == 0:
                    c = C["slate1"]
                else:
                    c = C["slate2"]
                    if (x + (4 if (y // 4) % 2 else 0)) % 8 == 0:
                        c = C["slate3"]
                img.putpixel((x, y), c + (255,))
        if not edge:
            for x in range(16):  # ridge cap along the top
                img.putpixel((x, 0), C["ink"] + (255,))
                img.putpixel((x, 1), C["stone4"] + (255,))
                img.putpixel((x, 2), C["slate1"] + (255,))
        else:
            for x in range(16):  # wooden eave and its shadow
                img.putpixel((x, 12), C["wood1"] + (255,))
                img.putpixel((x, 13), C["wood2"] + (255,))
                img.putpixel((x, 14), C["wood3"] + (255,))
                img.putpixel((x, 15), C["ink"] + (255,))
        if not has_l:
            for y in range(16):
                img.putpixel((0, y), C["ink"] + (255,))
                img.putpixel((1, y), C["slate1"] + (255,))
        if not has_r:
            for y in range(16):
                img.putpixel((15, y), C["ink"] + (255,))
                img.putpixel((14, y), C["slate3"] + (255,))
        out.append(img)
    return out


def wall_tile():
    img = solid(16, 16, C["paper"])
    for y in range(16):
        for x in range(16):
            c = None
            if y <= 1:
                c = C["stone4"] if y == 0 else C["stone3"]   # shadow under the eave
            elif y in (2, 3):
                c = C["wood2"] if y == 2 else C["wood3"]
            elif y >= 13:
                c = C["stone2"] if y < 15 else C["stone3"]
                if (x + (y * 3)) % 6 == 0:
                    c = C["stone3"]
            elif x <= 1:
                c = C["wood2"] if x == 0 else C["wood1"]
            elif x in (7, 8) or y == 8:
                c = C["wood2"]
            elif x in (4, 11) or y in (6, 11):
                c = C["cream"]
            if c:
                img.putpixel((x, y), c + (255,))
    return img


def door_tile():
    img = solid(16, 16, C["indigo3"])
    for y in range(16):
        for x in range(16):
            c = None
            if y <= 1:
                c = C["stone4"] if y == 0 else C["stone3"]
            elif x <= 1 or x >= 14:
                c = C["wood2"] if x in (0, 15) else C["wood3"]
            elif y in (2, 3):
                c = C["wood2"]
            elif y <= 9:
                c = C["red2"]
                if x in (7, 8):
                    c = C["red3"]
                if y == 9:
                    c = C["red3"]
                if y == 4:
                    c = C["red1"]
            elif y >= 14:
                c = C["stone2"] if y == 14 else C["stone3"]
            if c:
                img.putpixel((x, y), c + (255,))
    # a simple round crest on the curtain
    for (x, y) in [(4, 6), (5, 5), (5, 7), (6, 6), (10, 6), (11, 5), (11, 7), (12, 6)]:
        img.putpixel((x, y), C["paper"] + (255,))
    return img


# ---------------------------------------------------------------- people
PEOPLE_STYLE = {
    "player": {"hair": R["hairk"], "cloth": R["indigo"], "pants": R["slate"], "belt": C["red2"],
               "topknot": True},
    "rival": {"hair": R["hairk"], "cloth": R["red"], "pants": R["dark"], "belt": C["gold1"],
              "spiky": True},
    "elder": {"hair": R["white"], "cloth": R["plum"], "pants": R["plum"], "belt": C["gold2"],
              "beard": True},
    "villager": {"hair": R["hairb"], "cloth": R["pink"], "pants": R["pink"], "belt": C["paper"],
                 "bun": True},
    "fisher": {"hair": R["hairb"], "cloth": R["teal"], "pants": R["tan"], "belt": C["wood3"],
               "hat": True},
}
PEOPLE_ORDER = ["player", "elder", "rival", "villager", "fisher"]
FRAMES = ["down0", "down1", "up0", "up1", "left0", "left1"]


def person(who, frame):
    st = PEOPLE_STYLE[who]
    cv = Canvas(16, 16)
    facing, step = frame[:-1], frame[-1] == "1"
    bob = 1 if step else 0
    # legs
    if facing in ("down", "up"):
        if step:
            cv.rect(5, 12, 7, 14, st["pants"])
            cv.rect(8, 12, 10, 13, st["pants"])
        else:
            cv.rect(5, 12, 7, 14, st["pants"])
            cv.rect(8, 12, 10, 14, st["pants"])
    else:
        if step:
            cv.rect(4, 12, 6, 14, st["pants"])
            cv.rect(9, 12, 11, 14, st["pants"])
        else:
            cv.rect(6, 12, 9, 14, st["pants"])
    # body
    if facing in ("down", "up"):
        cv.rect(4, 8 + bob, 11, 12, st["cloth"])
        cv.rect(3, 9 + bob, 3, 11 + bob, st["cloth"])
        cv.rect(12, 9 + bob, 12, 11 + bob, st["cloth"])
    else:
        cv.rect(5, 8 + bob, 10, 12, st["cloth"])
        cv.rect(7, 9 + bob, 9, 11 + bob, st["cloth"])  # arm
    # head
    hy = 4.6 + bob
    if facing == "left":
        cv.ell(7.6, hy, 4.8, 4.4, st["hair"])
        cv.ell(6.4, hy + 0.9, 3.4, 3.2, R["skin"], clip=lambda x, y: x <= 8 and y >= int(hy) - 1)
    elif facing == "down":
        cv.ell(8, hy, 5, 4.4, st["hair"])
        cv.rect(4, int(hy) - 0, 11, int(hy) + 3, R["skin"])
    else:
        cv.ell(8, hy, 5, 4.4, st["hair"])
    cv.shade()
    # extras drawn flat on top
    by = 11 + bob
    if facing in ("down", "up"):
        cv.hline(4, 11, by, st["belt"])
    else:
        cv.hline(5, 10, by, st["belt"])
    top = int(hy - 4.4)
    if facing == "down":
        ey = int(hy) + 1
        cv.px(6, ey, C["ink"]); cv.px(6, ey + 1, C["ink"])
        cv.px(9, ey, C["ink"]); cv.px(9, ey + 1, C["ink"])
        cv.px(5, ey + 2, C["pink1"]); cv.px(10, ey + 2, C["pink1"])
        cv.hline(4, 11, int(hy) - 1, st["hair"][1])   # fringe
        cv.px(5, int(hy), st["hair"][1]); cv.px(10, int(hy), st["hair"][1])
        cv.px(7, 9 + bob, C["skin2"]); cv.px(8, 9 + bob, C["skin2"])  # neck/collar
        cv.px(6, 8 + bob, C["paper"]); cv.px(9, 8 + bob, C["paper"])
        cv.px(3, 12 + bob - 1, C["skin2"]); cv.px(12, 12 + bob - 1, C["skin2"])
    elif facing == "left":
        ey = int(hy) + 1
        cv.px(4, ey, C["ink"]); cv.px(4, ey + 1, C["ink"])
        cv.px(4, ey + 2, C["pink1"])
        cv.hline(3, 7, int(hy) - 1, st["hair"][1])
        cv.px(8, 12 + bob - 1, C["skin2"])
    else:
        cv.vline(8, top + 2, int(hy) + 3, st["hair"][2])
        cv.px(3, 12 + bob - 1, C["skin2"]); cv.px(12, 12 + bob - 1, C["skin2"])
    if st.get("topknot"):
        tx = 9 if facing == "left" else 8
        cv.px(tx - 1, top - 1, st["hair"][1]); cv.px(tx, top - 1, st["hair"][1])
        cv.px(tx, top - 2, st["hair"][0])
        cv.px(tx - 1, top, C["red2"]); cv.px(tx, top, C["red2"])
    if st.get("spiky"):
        for sx in ((4, 7, 10) if facing != "left" else (6, 9, 11)):
            cv.px(sx, top - 1, st["hair"][1])
    if st.get("bun"):
        bx = 9 if facing == "left" else 8
        for dx in (-1, 0, 1):
            cv.px(bx + dx, top - 1, st["hair"][1])
        cv.px(bx, top - 2, st["hair"][1])
        cv.px(bx + 2 if facing != "left" else bx + 1, top, C["pink2"])
    if st.get("beard") and facing in ("down", "left"):
        bx0, bx1 = (5, 10) if facing == "down" else (3, 6)
        cv.hline(bx0, bx1, int(hy) + 3, C["paper"])
        cv.hline(bx0 + 1, bx1 - 1, int(hy) + 4, C["stone1"])
    if st.get("hat"):
        hy0 = top + 1
        cv.hline(2, 13, hy0 + 1, C["gold2"])
        cv.hline(4, 11, hy0, C["gold1"])
        cv.hline(6, 9, hy0 - 1, C["gold1"])
        cv.hline(2, 13, hy0 + 2, C["gold3"])
    cv.outline()
    img = cv.image()
    return img


# ---------------------------------------------------------------- spirits (40x40)
def eye(cv, x, y, h=4):
    for yy in range(y, y + h):
        cv.px(x, yy, C["ink"]); cv.px(x + 1, yy, C["ink"])
    cv.px(x, y, C["paper"])


def spirit_hinoko():
    cv = Canvas(40, 40)
    cv.ell(14, 35, 4, 2.6, (C["red2"], C["red3"], (110, 30, 40)))
    cv.ell(26, 35, 4, 2.6, (C["red2"], C["red3"], (110, 30, 40)))
    cv.ell(20, 30, 9, 6.5, R["red"])
    cv.ell(20, 31.5, 5.5, 4, R["paper"])
    cv.ell(9, 28, 3, 2.6, R["red"])
    cv.ell(31, 28, 3, 2.6, R["red"])
    cv.poly([(10, 15), (15, 13), (9, 5)], R["paper"])
    cv.poly([(30, 15), (25, 13), (31, 5)], R["paper"])
    cv.ell(20, 19, 12, 9.5, R["red"])
    cv.rect(18, 6, 21, 10, R["paper"])
    cv.ell(19.8, 3.6, 2.6, 3.4, R["gold"])
    cv.shade()
    cv.px(19, 3, C["paper"]); cv.px(20, 4, C["paper"]); cv.px(19, 4, C["gold1"])
    cv.px(21, 7, C["sand1"]); cv.px(21, 8, C["sand1"])  # wax drip
    cv.outline()
    eye(cv, 14, 17, 4); eye(cv, 24, 17, 4)
    cv.hline(13, 15, 15, C["red3"]); cv.hline(24, 26, 15, C["red3"])
    cv.hline(18, 22, 23, C["ink"]); cv.hline(19, 21, 24, C["ink"])
    cv.px(18, 24, C["paper"]); cv.px(22, 24, C["paper"])
    cv.px(11, 21, C["red1"]); cv.px(12, 21, C["red1"]); cv.px(28, 21, C["red1"]); cv.px(29, 21, C["red1"])
    return cv.image()


def spirit_kappachi():
    cv = Canvas(40, 40)
    shell = (C["grass2"], C["grass3"], C["grass4"])
    cv.ell(20, 28, 13.5, 9.5, shell)
    cv.ell(14, 36, 4, 2.2, R["gold"])
    cv.ell(26, 36, 4, 2.2, R["gold"])
    cv.ell(20, 28, 10, 8.5, R["teal"])
    cv.ell(20, 30, 6, 5.5, R["sand"])
    cv.ell(8.5, 27, 3, 2.6, R["teal"])
    cv.ell(31.5, 27, 3, 2.6, R["teal"])
    cv.ell(20, 15, 11.5, 9, R["teal"])
    cv.ell(20, 8.5, 9, 3.6, (C["teal2"], C["teal3"], (24, 70, 70)))
    cv.ell(20, 7.8, 6.5, 2.6, R["white"])
    cv.ell(20, 19.5, 4.2, 2.6, R["gold"])
    cv.shade()
    cv.hline(17, 23, 7, C["water2"]); cv.hline(18, 22, 8, C["water3"]); cv.px(18, 7, C["water1"])
    cv.hline(17, 23, 20, C["gold3"])
    for x in (12, 16, 24, 28):
        cv.px(x, 11, (24, 70, 70))
    for y in (26, 29, 32):
        cv.hline(17, 23, y, C["sand2"])
    cv.outline()
    eye(cv, 14, 13, 4); eye(cv, 24, 13, 4)
    return cv.image()


def spirit_tsuchimaru():
    cv = Canvas(40, 40)
    cv.ell(20, 35.5, 15, 4, R["stone"])
    cv.ell(32.5, 27, 4.5, 7, R["tan"])
    cv.ell(19, 27, 10.5, 8.5, R["tan"])
    cv.ell(19, 29, 6.5, 5.5, R["paper"])
    cv.ell(13, 33.5, 3, 2, R["tan"])
    cv.ell(25, 33.5, 3, 2, R["tan"])
    cv.ell(11, 8.5, 3.2, 3.2, (C["tan2"], C["tan3"], C["wood3"]))
    cv.ell(27, 8.5, 3.2, 3.2, (C["tan2"], C["tan3"], C["wood3"]))
    cv.ell(19, 16.5, 11.5, 9, R["tan"])
    mask = (C["tan3"], C["wood3"], (70, 44, 34))
    cv.ell(14, 16, 4, 3, mask, flat=True)
    cv.ell(24, 16, 4, 3, mask, flat=True)
    cv.ell(19, 20.5, 4.5, 3, R["paper"])
    cv.ell(17, 9, 5, 2.2, R["grass"])
    cv.ell(28, 22, 3, 2, R["grass"])
    cv.shade()
    for y in (24, 27, 30):
        cv.hline(31, 35, y, C["tan3"])
    cv.px(19, 19, C["ink"]); cv.px(20, 19, C["ink"]); cv.px(19, 20, C["ink"])
    cv.hline(18, 20, 22, C["tan3"])
    cv.px(16, 8, C["grass1"]); cv.px(15, 9, C["grass1"])
    cv.outline()
    eye(cv, 13, 15, 3); eye(cv, 23, 15, 3)
    return cv.image()


def spirit_takosuzume():
    cv = Canvas(40, 40)
    cv.poly([(20, 2), (36, 18), (20, 34), (4, 18)], R["paper"])
    cv.poly([(20, 4), (32, 16), (8, 16)], R["red"])
    cv.ell(20, 21, 3, 2.4, R["gold"])
    cv.shade()
    cv.vline(20, 22, 32, C["wood2"])
    cv.hline(6, 34, 18, C["wood2"])
    for (x, y) in [(11, 23), (29, 23), (14, 27), (26, 27)]:
        cv.px(x, y, C["red2"]); cv.px(x + 1, y, C["red2"])
    cv.outline()
    for ex in (14, 24):
        cv.rect(ex, 11, ex + 3, 15, R["white"], flat=True)
        cv.px(ex + 1, 12, C["ink"]); cv.px(ex + 2, 12, C["ink"])
        cv.px(ex + 1, 13, C["ink"]); cv.px(ex + 2, 13, C["ink"]); cv.px(ex + 1, 12, C["paper"])
    for i, (x, y) in enumerate([(20, 35), (21, 36), (22, 37), (22, 38), (21, 39)]):
        cv.px(x, y, C["ink"])
    for (x, y) in [(23, 36), (24, 35), (24, 37), (19, 38), (18, 37), (18, 39)]:
        cv.px(x, y, C["red2"])
    return cv.image()


def spirit_chochinbo():
    cv = Canvas(40, 40)
    cv.rect(18, 1, 21, 1, R["dark"])
    cv.rect(17, 2, 17, 3, R["dark"]); cv.rect(22, 2, 22, 3, R["dark"])
    cv.ell(20, 19, 11.5, 13, R["paper"], clip=lambda x, y: 7 <= y <= 31)
    cv.rect(13, 4, 26, 7, R["dark"])
    cv.rect(14, 31, 25, 34, R["dark"])
    cv.shade()
    for y in (10, 14, 26):
        for x in range(9, 32):
            if cv.part[y][x] is not None and cv.col[y][x] in (C["paper"], C["cream"], C["sand1"]):
                cv.px(x, y, C["sand2"])
    cv.outline()
    cv.ell(20, 17, 5, 4, R["white"], flat=True)
    cv.ell(21, 17.5, 2, 2.5, (C["ink"],) * 3, flat=True)
    cv.px(20, 16, C["paper"])
    cv.hline(14, 26, 22, C["ink"]); cv.px(13, 21, C["ink"]); cv.px(27, 21, C["ink"])
    cv.ell(23, 25.5, 2.6, 3.2, R["red"], flat=True)
    cv.vline(23, 24, 27, C["red3"])
    cv.hline(16, 23, 38, C["stone3"]); cv.hline(17, 22, 39, C["stone2"])
    return cv.image()


def spirit_kohaku():
    """The fox partner: amber coat, white chest, a tail with a flame tip."""
    cv = Canvas(40, 40)
    amber = ((255, 200, 120), (236, 146, 60), (170, 92, 40))
    cv.ell(31, 22, 6, 10, amber, clip=lambda x, y: y <= 30)
    cv.ell(32, 12, 4, 4.5, R["white"])
    cv.ell(14, 35, 3.2, 2.4, amber)
    cv.ell(24, 35, 3.2, 2.4, amber)
    cv.ell(19, 28, 8.5, 7.5, amber)
    cv.ell(19, 29.5, 4.5, 5, R["white"])
    cv.poly([(9, 4), (16, 10), (9, 14)], amber)
    cv.poly([(29, 4), (22, 10), (29, 14)], amber)
    cv.ell(19, 16, 10.5, 8.5, amber)
    cv.ell(19, 21, 5.5, 3.8, R["white"])
    cv.shade()
    cv.px(10, 7, C["pink2"]); cv.px(11, 9, C["pink2"]); cv.px(28, 7, C["pink2"]); cv.px(27, 9, C["pink2"])
    cv.px(33, 9, C["gold1"]); cv.px(32, 8, C["gold1"]); cv.px(31, 11, C["gold1"])
    cv.hline(17, 21, 10, C["red2"]); cv.px(19, 9, C["red2"]); cv.px(19, 11, C["red2"])  # forehead mark
    cv.outline()
    for ex in (13, 23):
        cv.hline(ex, ex + 2, 16, C["ink"]); cv.px(ex + 1, 17, C["ink"]); cv.px(ex, 15, C["ink"])
    cv.px(19, 20, C["ink"]); cv.px(18, 20, C["ink"]); cv.px(19, 22, C["ink"])
    cv.px(14, 19, C["pink1"]); cv.px(24, 19, C["pink1"])
    return cv.image()


def spirit_kurohebi():
    """A coiled serpent made of the Blight."""
    cv = Canvas(40, 40)
    body = ((150, 110, 190), (92, 62, 132), (52, 32, 82))
    cv.ell(20, 33, 15, 5.5, body)
    cv.ell(20, 26, 11, 5, body)
    cv.ell(22, 19, 7, 5.5, body)
    cv.ell(18, 10, 9, 6.5, body)
    cv.poly([(9, 12), (5, 16), (12, 14)], body)
    cv.shade()
    for (x, y) in [(10, 33), (16, 35), (24, 34), (30, 32), (14, 26), (22, 27), (27, 25), (20, 19), (25, 20)]:
        cv.px(x, y, (196, 160, 226)); cv.px(x + 1, y, (196, 160, 226))
    cv.outline()
    cv.hline(11, 13, 8, C["gold1"]); cv.px(12, 9, C["red2"])
    cv.hline(20, 22, 8, C["gold1"]); cv.px(21, 9, C["red2"])
    cv.hline(11, 23, 13, C["ink"])
    cv.px(13, 14, C["paper"]); cv.px(21, 14, C["paper"])
    cv.px(6, 17, C["red2"]); cv.px(5, 18, C["red2"]); cv.px(7, 18, C["red2"])
    return cv.image()


def samurai_back():
    """You, seen from behind in battle, katana drawn. 32x40."""
    cv = Canvas(32, 40)
    cv.rect(9, 30, 14, 38, R["slate"])
    cv.rect(17, 30, 22, 38, R["slate"])
    cv.poly([(6, 18), (25, 18), (27, 32), (4, 32)], R["indigo"])
    cv.ell(5, 23, 3, 5, R["indigo"])
    cv.ell(26, 22, 3, 5, R["indigo"])
    cv.ell(15.5, 11, 7.5, 7.5, R["hairk"])
    cv.shade()
    cv.hline(5, 26, 28, C["red2"]); cv.hline(5, 26, 29, C["red3"])
    cv.px(15, 2, R["hairk"][1]); cv.px(16, 2, R["hairk"][1]); cv.px(15, 3, C["red2"]); cv.px(16, 3, C["red2"])
    cv.vline(15, 6, 16, R["hairk"][2])
    cv.px(8, 13, C["skin2"]); cv.px(23, 13, C["skin2"])
    # katana held up to the right
    for i in range(14):
        cv.px(27 + i // 3, 22 - i, C["stone1"] if i % 2 else C["paper"])
    cv.rect(26, 22, 28, 25, R["wood"], flat=True)
    cv.hline(25, 29, 22, C["gold2"])
    cv.ell(27, 26, 2, 2, R["skin"], flat=True)
    cv.outline()
    return cv.image()


def bramble_tile():
    cv = Canvas(16, 16)
    thorn = ((150, 110, 160), (104, 70, 118), (62, 40, 76))
    cv.ell(5, 9, 5, 5, thorn)
    cv.ell(11, 8, 5, 5.5, thorn)
    cv.ell(8, 12, 6, 3.5, thorn)
    cv.shade()
    for (x, y) in [(3, 6), (7, 4), (12, 4), (14, 8), (2, 11), (9, 9), (5, 13), (12, 12)]:
        cv.px(x, y, C["paper"])
    cv.outline()
    return on_grass(cv, (2, 14, 14, 15))


def boulder_tile():
    cv = Canvas(16, 16)
    cv.ell(8, 9, 7, 6, R["stone"])
    cv.ell(6, 5, 3.5, 2, R["grass"])
    cv.shade()
    cv.px(5, 7, C["stone1"]); cv.px(6, 7, C["stone1"]); cv.hline(9, 11, 11, C["stone3"])
    cv.outline()
    return on_grass(cv, (2, 14, 14, 15))


def mist_tile():
    img = grass_tile(5)
    for y in range(16):
        for x in range(16):
            d = ((x - 7.5) ** 2 + (y - 7.5) ** 2) ** 0.5
            if (x + y) % 2 == 0 or d < 6:
                img.putpixel((x, y), (178, 150, 206, 255) if d < 5 else (146, 116, 182, 255))
    return img


SPIRITS = {
    "kohaku": spirit_kohaku,
    "hinoko": spirit_hinoko,
    "kappachi": spirit_kappachi,
    "tsuchimaru": spirit_tsuchimaru,
    "takosuzume": spirit_takosuzume,
    "chochinbo": spirit_chochinbo,
    "kurohebi": spirit_kurohebi,
}


# ---------------------------------------------------------------- font (white, tinted in game)
def font_sheet():
    img = Image.new("RGBA", (6 * len(art.FONT_ORDER), 8), (0, 0, 0, 0))
    for i, ch in enumerate(art.FONT_ORDER):
        for y, bits in enumerate(art.FONT[ch]):
            for x in range(5):
                if bits & (1 << (4 - x)):
                    img.putpixel((i * 6 + x, y), (255, 255, 255, 255))
    return img


# ---------------------------------------------------------------- big scenes
def dither_band(img, y0, y1, c_top, c_bot):
    for y in range(y0, y1):
        t = (y - y0) / max(1, (y1 - y0 - 1))
        for x in range(img.width):
            thr = ((x % 2) * 2 + (y % 2)) / 4 + 0.125
            img.putpixel((x, y), (c_bot if t > thr else c_top) + (255,))


def title_scene():
    img = Image.new("RGBA", (160, 144), C["gold1"] + (255,))
    bands = [C["gold1"], (255, 196, 110), C["red1"], (226, 110, 110), C["plum2"], C["plum3"]]
    bands = bands[::-1]
    h = 92 // (len(bands) - 1)
    for i in range(len(bands) - 1):
        dither_band(img, i * h, (i + 1) * h, bands[i], bands[i + 1])
    # sun
    for y in range(144):
        for x in range(160):
            if (x - 112) ** 2 + (y - 74) ** 2 <= 22 ** 2 and y < 92:
                col = C["paper"] if (y // 3) % 3 else (255, 220, 150)
                img.putpixel((x, y), col + (255,))
    # far mountains
    for x in range(160):
        top = int(70 + 10 * math.sin(x / 13) + 6 * math.sin(x / 5.3 + 1))
        for y in range(top, 100):
            img.putpixel((x, y), C["plum2"] + (255,))
    # near hills
    for x in range(160):
        top = int(88 + 6 * math.sin(x / 19 + 2) + 3 * math.sin(x / 7))
        for y in range(top, 144):
            img.putpixel((x, y), C["plum3"] + (255,))
    # ground
    for y in range(104, 144):
        for x in range(160):
            img.putpixel((x, y), (C["slate3"] if y > 106 else C["plum3"]) + (255,))
    # torii gate silhouette on the right
    gate = C["ink"]
    for x in range(118, 155):
        for y in (60, 61):
            img.putpixel((x, y), gate + (255,))
    for x in range(120, 153):
        img.putpixel((x, 59), gate + (255,))
    for x in range(121, 152):
        img.putpixel((x, 66), gate + (255,))
    for y in range(60, 106):
        for x in (126, 127, 145, 146):
            img.putpixel((x, y), gate + (255,))
    for x in range(135, 138):
        for y in range(61, 67):
            img.putpixel((x, y), gate + (255,))
    img.putpixel((117, 59), gate + (255,)); img.putpixel((155, 59), gate + (255,))
    # pine silhouette on the left
    for i, (cx, cy, rx) in enumerate([(18, 66, 12), (14, 76, 15), (20, 86, 18)]):
        for y in range(cy - 4, cy + 4):
            for x in range(cx - rx, cx + rx):
                if ((x - cx) / rx) ** 2 + ((y - cy) / 4.5) ** 2 <= 1:
                    img.putpixel((x, y), C["ink"] + (255,))
    for y in range(70, 106):
        img.putpixel((19, y), C["ink"] + (255,)); img.putpixel((20, y), C["ink"] + (255,))
    # logo
    logo = big_text("KIZUNA", 3)
    img.alpha_composite(logo, ((160 - logo.width) // 2, 12))
    return img


def big_text(s, scale):
    w = len(s) * 6 * scale + 2
    h = 7 * scale + 3
    fill = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for i, ch in enumerate(s):
        for y, bits in enumerate(art.FONT[ch]):
            for x in range(5):
                if bits & (1 << (4 - x)):
                    for sy in range(scale):
                        for sx in range(scale):
                            px, py = 1 + i * 6 * scale + x * scale + sx, 1 + y * scale + sy
                            # gradient: light top, gold middle, red bottom
                            t = (y * scale + sy) / (7 * scale)
                            col = C["paper"] if t < 0.3 else (C["gold1"] if t < 0.62 else C["gold2"])
                            fill.putpixel((px, py), col + (255,))
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # shadow
    for y in range(h):
        for x in range(w):
            if fill.getpixel((x, y))[3] and y + 2 < h and x + 1 < w:
                out.putpixel((x + 1, y + 2), C["red3"] + (255,))
    # outline
    for y in range(h):
        for x in range(w):
            if fill.getpixel((x, y))[3]:
                for dx, dy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < w and 0 <= yy < h and not fill.getpixel((xx, yy))[3]:
                        out.putpixel((xx, yy), C["ink"] + (255,))
    out.alpha_composite(fill)
    return out


def battle_scene():
    img = Image.new("RGBA", (160, 96), C["paper"] + (255,))
    dither_band(img, 0, 40, (214, 240, 250), C["paper"])
    for y in range(40, 96):
        for x in range(160):
            img.putpixel((x, y), C["cream"] + (255,))
    dither_band(img, 40, 50, C["paper"], C["cream"])
    # distant hills
    for x in range(160):
        top = int(36 + 4 * math.sin(x / 11) + 2 * math.sin(x / 4))
        for y in range(top, 42):
            img.putpixel((x, y), (200, 226, 170) + (255,))

    def platform(cx, cy, rx, ry):
        for y in range(96):
            for x in range(160):
                d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
                if d <= 1:
                    if d > 0.78:
                        col = C["grass3"] if y > cy else C["grass2"]
                    elif y < cy - ry * 0.4:
                        col = C["grass1"]
                    else:
                        col = C["grass2"]
                    img.putpixel((x, y), col + (255,))
                elif d <= 1.12 and y >= cy:
                    img.putpixel((x, y), C["grass4"] + (255,))
        rnd = random.Random(cx)
        for _ in range(int(rx)):
            x = int(cx + rnd.uniform(-rx * 0.8, rx * 0.8))
            y = int(cy + rnd.uniform(-ry * 0.5, ry * 0.5))
            img.putpixel((x, y), C["grass3"] + (255,))
            img.putpixel((x, y - 1), C["grass1"] + (255,))
    platform(118, 52, 34, 8)
    platform(44, 90, 40, 9)
    return img


# ---------------------------------------------------------------- tile list
def build_tiles():
    """Returns (names, images). Autotile groups get numbered names."""
    tiles = []
    tiles.append(("grass", grass_tile(1)))
    tiles.append(("grass2", grass_tile(2)))
    tiles.append(("grass3", grass_tile(3)))
    tiles.append(("tallgrass", tallgrass_tile()))
    tiles.append(("tree", tree_tile()))
    tiles.append(("wall", wall_tile()))
    tiles.append(("door", door_tile()))
    tiles.append(("shrine", shrine_tile()))
    tiles.append(("fence", fence_tile()))
    tiles.append(("sign", sign_tile()))
    tiles.append(("flowers", flowers_tile()))
    tiles.append(("lantern", lantern_tile()))
    tiles.append(("chest", chest_tile(False)))
    tiles.append(("chest_open", chest_tile(True)))
    tiles.append(("bramble", bramble_tile()))
    tiles.append(("boulder", boulder_tile()))
    tiles.append(("mist", mist_tile()))
    for i, t in enumerate(path_tiles()):
        tiles.append((f"path_{i}", t))
    for ph in (0, 1):
        for i, t in enumerate(water_tiles(ph)):
            tiles.append((f"water{ph}_{i}", t))
    for i, t in enumerate(roof_tiles(False)):
        tiles.append((f"roof_{i}", t))
    for i, t in enumerate(roof_tiles(True)):
        tiles.append((f"roof_edge_{i}", t))
    return tiles


# ================================================================ v3: indoor tiles, new people, new spirits
def _tile(fn):
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 255))
    for y in range(16):
        for x in range(16):
            c = fn(x, y)
            img.putpixel((x, y), c + (255,))
    return img


def floor_tile():
    def f(x, y):
        plank = y // 4
        seam = (x + plank * 6) % 16 == 0
        if y % 4 == 3:
            return C["wood3"]
        if seam:
            return C["wood3"]
        if (x * 7 + y * 3 + plank) % 11 == 0:
            return C["wood2"]
        return C["wood1"] if y % 4 == 0 else (190, 128, 76)
    return _tile(f)


def tatami_tile():
    rush1, rush2, rush3 = (214, 206, 140), (190, 180, 112), (150, 140, 84)
    def f(x, y):
        if y <= 1 or y >= 14:
            return (52, 82, 64) if y in (0, 15) else (74, 112, 86)   # cloth border
        if x == 0:
            return rush3
        return rush1 if (y + x // 8) % 2 == 0 else rush2
    return _tile(f)


def iwall_tile():
    def f(x, y):
        if y >= 13:
            return C["wood2"] if y < 15 else C["wood3"]
        if y <= 1:
            return C["wood3"] if y == 0 else C["wood2"]
        if x in (0, 15) or x == 8:
            return C["wood2"]
        if y in (5, 9):
            return C["wood2"]
        return C["paper"] if (x + y) % 7 else C["cream"]
    return _tile(f)


def counter_tile():
    def f(x, y):
        if y <= 4:
            return C["wood1"] if y == 1 else (C["wood3"] if y in (0, 4) else (190, 128, 76))
        if y >= 14:
            return C["wood3"]
        if x in (0, 7, 8, 15):
            return C["wood3"]
        return C["wood2"]
    return _tile(f)


def mat_tile():
    def f(x, y):
        base = floor_tile().getpixel((x, y))[:3]
        if 1 <= x <= 14 and 2 <= y <= 13:
            if x in (1, 14) or y in (2, 13):
                return C["red3"]
            return C["red2"] if (x + y) % 4 else C["red1"]
        return base
    return _tile(f)


def shelf_tile():
    jars = [C["indigo2"], C["teal2"], C["gold2"], C["red2"], C["plum2"], C["paper"]]
    def f(x, y):
        if x in (0, 15) or y in (0, 7, 15):
            return C["wood3"]
        row = 0 if y < 7 else 1
        slot = x // 3
        top = 2 if row == 0 else 9
        if top <= y <= top + 4 and x % 3 != 0:
            col = jars[(slot + row * 2) % len(jars)]
            return col
        return C["wood2"]
    return _tile(f)


def scroll_tile():
    def f(x, y):
        wall = iwall_tile().getpixel((x, y))[:3]
        if 4 <= x <= 11 and y in (2, 13):
            return C["wood3"]
        if 5 <= x <= 10 and 3 <= y <= 12:
            if x in (5, 10):
                return C["sand1"]
            if 7 <= x <= 8 and 4 <= y <= 10 and (y % 3 != 0):
                return C["ink"]
            if x == 7 and y == 11:
                return C["red2"]
            return C["paper"]
        return wall
    return _tile(f)


def pool_tile(phase=0):
    def f(x, y):
        if (x + y * 2 + phase * 3) % 9 == 0:
            return C["water1"]
        if (x * 3 + y + phase) % 13 == 0:
            return (230, 244, 250)       # steam glints
        return C["water2"] if (y + x // 4) % 3 else (124, 196, 236)
    return _tile(f)


def rock_tile():
    def f(x, y):
        d = abs(x - 7.5) + abs(y - 7.5)
        if (x * 5 + y * 3) % 7 == 0:
            return C["stone3"]
        if y >= 12:
            return C["stone4"]
        return C["stone2"] if d > 5 else C["stone1"]
    return _tile(f)


def pillar_tile():
    def f(x, y):
        floor = floor_tile().getpixel((x, y))[:3]
        if 4 <= x <= 11:
            if y >= 14:
                return C["stone3"]
            if x == 4:
                return C["red1"]
            if x == 11:
                return C["red3"]
            return C["red2"]
        if (3 <= x <= 12) and y >= 14:
            return C["stone2"]
        return floor
    return _tile(f)


PEOPLE_STYLE.update({
    "guard": {"hair": R["hairk"], "cloth": R["slate"], "pants": R["dark"], "belt": C["gold2"], "hat": True},
    "master": {"hair": R["white"], "cloth": R["paper"], "pants": R["indigo"], "belt": C["ink"],
               "topknot": True, "beard": True},
    "ronin": {"hair": R["hairk"], "cloth": R["tan"], "pants": R["slate"], "belt": C["ink"], "spiky": True},
    "student": {"hair": R["hairb"], "cloth": R["paper"], "pants": R["indigo"], "belt": C["indigo2"],
                "topknot": True},
    "keeper": {"hair": R["hairk"], "cloth": R["teal"], "pants": R["teal"], "belt": C["paper"], "bun": True},
    "merchant": {"hair": R["hairb"], "cloth": R["gold"], "pants": R["wood"], "belt": C["red2"]},
    "monk": {"hair": R["skin"], "cloth": R["gold"], "pants": R["red"], "belt": C["red3"]},
})
PEOPLE_ORDER += ["guard", "master", "ronin", "student", "keeper", "merchant", "monk"]


def spirit_ishikoma():
    """A little stone dog, moss on its back."""
    cv = Canvas(40, 40)
    cv.ell(31, 24, 4, 3, R["stone"])
    cv.ell(13, 35, 3.5, 2.4, R["stone"]); cv.ell(25, 35, 3.5, 2.4, R["stone"])
    cv.ell(20, 28, 11, 8, R["stone"])
    cv.ell(20, 21, 9, 3, R["leaf"])
    cv.poly([(9, 6), (15, 9), (11, 15)], R["stone"])
    cv.poly([(31, 6), (25, 9), (29, 15)], R["stone"])
    cv.ell(20, 15, 10, 8, R["stone"])
    cv.ell(20, 19.5, 5, 3.4, R["paper"])
    cv.shade()
    for (x, y) in [(14, 27), (24, 29), (19, 31), (27, 25)]:
        cv.hline(x, x + 2, y, C["stone3"])
    cv.px(17, 20, C["leaf5"]); cv.px(23, 20, C["leaf5"])
    cv.hline(16, 24, 22, C["red2"])
    cv.outline()
    eye(cv, 14, 13, 3); eye(cv, 24, 13, 3)
    cv.px(19, 18, C["ink"]); cv.px(20, 18, C["ink"])
    return cv.image()


def spirit_toribi():
    """A bird of ember feathers with a flame crest."""
    cv = Canvas(40, 40)
    cv.poly([(4, 18), (14, 22), (10, 30)], R["red"])
    cv.poly([(36, 18), (26, 22), (30, 30)], R["red"])
    cv.poly([(16, 32), (20, 39), (24, 32)], R["gold"])
    cv.ell(20, 25, 9, 9, R["red"])
    cv.ell(20, 27, 5.5, 6, R["gold"])
    cv.ell(20, 13, 7.5, 7, R["red"])
    cv.poly([(18, 7), (16, 1), (21, 5), (24, 0), (23, 7)], R["gold"])
    cv.poly([(18, 15), (22, 15), (20, 19)], R["gold"])
    cv.shade()
    cv.px(17, 2, C["paper"]); cv.px(23, 1, C["paper"])
    for y in (25, 28, 31):
        cv.hline(18, 22, y, C["gold3"])
    cv.outline()
    eye(cv, 15, 11, 3); eye(cv, 23, 11, 3)
    return cv.image()


def spirit_namazubo():
    """A round catfish with long whiskers and a lily pad hat."""
    cv = Canvas(40, 40)
    cv.poly([(32, 26), (39, 20), (39, 33)], R["water"])
    cv.ell(19, 26, 14, 10, R["water"])
    cv.ell(17, 30, 9, 5, R["paper"])
    cv.ell(16, 13, 8, 3, R["leaf"])
    cv.ell(22, 18, 3, 3, R["water"])
    cv.shade()
    for (x, y) in [(24, 21), (28, 24), (26, 28), (30, 30)]:
        cv.px(x, y, C["water1"])
    cv.px(14, 12, C["grass1"]); cv.px(15, 12, C["grass1"]); cv.px(19, 14, C["pink2"])
    cv.outline()
    eye(cv, 11, 21, 3); eye(cv, 20, 21, 3)
    cv.hline(13, 19, 27, C["ink"])
    for i in range(6):
        cv.px(11 - i, 27 + (i // 2), C["ink"]); cv.px(21 + i, 27 + (i // 2), C["ink"])
    return cv.image()


def spirit_kamaita():
    """A wind weasel with sickle tails."""
    cv = Canvas(40, 40)
    fur = ((236, 236, 220), (190, 196, 180), (126, 136, 126))
    cv.poly([(26, 26), (39, 12), (34, 26)], R["stone"])
    cv.poly([(28, 32), (39, 30), (30, 36)], R["stone"])
    cv.ell(19, 28, 9, 7, fur)
    cv.ell(13, 36, 3, 2, fur); cv.ell(24, 36, 3, 2, fur)
    cv.poly([(9, 8), (14, 11), (10, 15)], fur)
    cv.poly([(27, 8), (22, 11), (26, 15)], fur)
    cv.ell(18, 17, 9, 7, fur)
    cv.ell(18, 21, 4.5, 2.8, R["paper"])
    cv.shade()
    cv.hline(33, 37, 17, C["stone1"]); cv.hline(31, 35, 31, C["stone1"])
    for (x, y) in [(13, 25), (21, 30), (25, 26)]:
        cv.hline(x, x + 2, y, C["teal2"])
    cv.outline()
    eye(cv, 13, 15, 3); eye(cv, 21, 15, 3)
    cv.px(18, 20, C["ink"]); cv.px(17, 22, C["ink"]); cv.px(19, 22, C["ink"])
    return cv.image()


def spirit_tsukiusa():
    """The moon rabbit guardian of the sky castle."""
    cv = Canvas(40, 40)
    cv.ell(20, 20, 18, 18, ((236, 232, 255), (210, 204, 244), (176, 168, 226)), flat=True)
    cv.ell(15, 7, 3, 7, R["white"]); cv.ell(25, 7, 3, 7, R["white"])
    cv.ell(15, 7, 1.4, 5, R["pink"]); cv.ell(25, 7, 1.4, 5, R["pink"])
    cv.ell(20, 29, 9, 8, R["white"])
    cv.ell(14, 36, 3.5, 2, R["white"]); cv.ell(26, 36, 3.5, 2, R["white"])
    cv.ell(20, 18, 8.5, 7, R["white"])
    cv.ell(20, 30, 4.5, 4, R["gold"])
    cv.shade()
    cv.px(20, 12, C["gold1"]); cv.px(19, 13, C["gold1"]); cv.px(21, 13, C["gold1"]); cv.px(20, 14, C["gold1"])
    cv.outline()
    eye(cv, 15, 17, 3); eye(cv, 23, 17, 3)
    cv.px(20, 21, C["pink2"]); cv.px(13, 21, C["pink1"]); cv.px(27, 21, C["pink1"])
    return cv.image()


def spirit_magatsu():
    """The heart of the Blight: a storm mask with a cracked jewel."""
    cv = Canvas(40, 40)
    body = ((150, 110, 190), (92, 62, 132), (52, 32, 82))
    cv.ell(20, 22, 19, 17, ((70, 46, 102), (52, 32, 82), (30, 18, 50)), flat=True)
    cv.poly([(2, 10), (12, 14), (6, 22)], body)
    cv.poly([(38, 10), (28, 14), (34, 22)], body)
    cv.poly([(10, 4), (16, 10), (12, 2)], R["gold"])
    cv.poly([(30, 4), (24, 10), (28, 2)], R["gold"])
    cv.ell(20, 20, 12, 13, R["paper"])
    cv.ell(20, 9, 3, 3, R["red"])
    cv.shade()
    cv.vline(20, 6, 12, C["ink"]); cv.px(21, 8, C["ink"])
    for y in (27, 29):
        cv.hline(14, 26, y, C["red3"])
    cv.outline()
    for ex in (13, 23):
        cv.rect(ex, 16, ex + 3, 19, ((255, 230, 120),) * 3, flat=True)
        cv.hline(ex, ex + 3, 15, C["ink"])
        cv.px(ex + 1, 17, C["red3"]); cv.px(ex + 2, 17, C["red3"])
    cv.hline(16, 24, 24, C["ink"])
    for x in (16, 18, 20, 22, 24):
        cv.px(x, 25, C["paper"])
    return cv.image()


SPIRITS.update({
    "ishikoma": spirit_ishikoma,
    "toribi": spirit_toribi,
    "namazubo": spirit_namazubo,
    "kamaita": spirit_kamaita,
    "tsukiusa": spirit_tsukiusa,
    "magatsu": spirit_magatsu,
})

_build_tiles_v2 = build_tiles


def build_tiles():
    tiles = _build_tiles_v2()
    tiles += [("floor", floor_tile()), ("tatami", tatami_tile()), ("iwall", iwall_tile()),
              ("counter", counter_tile()), ("mat", mat_tile()), ("shelf", shelf_tile()),
              ("scroll", scroll_tile()), ("pool", pool_tile(0)), ("rock", rock_tile()),
              ("pillar", pillar_tile())]
    return tiles
