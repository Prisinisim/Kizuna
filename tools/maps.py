# Kizuna area maps, by Prisinisim. data.py pulls these in.
#
# Outdoor areas are drawn in 3D; indoor ones (dojos, onsen, shops) in 2D.
# Each town area is 24 wide and 40 tall: the town on top, its route below.
# You come in from the south edge and leave by the north edge.

W = 24
H = 40


def blank(w=W, h=H, fill="."):
    g = [["T"] * w for _ in range(h)]
    for y in range(h):
        for x in range(2, w - 2):
            g[y][x] = fill
    return g


def put(g, x, y, s):
    for i, ch in enumerate(s):
        g[y][x + i] = ch


def fill(g, x, y, w, h, ch):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            g[yy][xx] = ch


def house(g, x, y, w, door):
    put(g, x, y, "^" * w)
    put(g, x, y + 1, "R" * w)
    put(g, x, y + 2, "#" * w)
    g[y + 2][x + door] = "D"
    return (x + door, y + 2)


def road(g, x0, x1, y):
    for x in range(min(x0, x1), max(x0, x1) + 1):
        g[y][x] = "="


def vroad(g, x, y0, y1):
    for y in range(min(y0, y1), max(y0, y1) + 1):
        g[y][x] = "="


def rows(g):
    return ["".join(r) for r in g]


def town(g, flowers="*"):
    """The shared town plan: dojo and onsen up top, shop and a house below."""
    fill(g, 0, 0, W, 1, "T")
    vroad(g, 11, 0, H - 1)
    vroad(g, 12, 0, H - 1)
    doors = {}
    doors["dojo"] = house(g, 3, 2, 6, 3)          # door (6,4)
    doors["onsen"] = house(g, 15, 2, 5, 2)        # door (17,4)
    doors["shop"] = house(g, 3, 9, 4, 2)          # door (5,11)
    doors["home"] = house(g, 16, 9, 4, 1)         # door (17,11)
    road(g, 6, 10, 5)
    road(g, 13, 17, 5)
    road(g, 5, 10, 12)
    road(g, 13, 17, 12)
    g[6][8] = "s"      # dojo sign
    g[6][15] = "s"     # onsen sign
    g[13][7] = "s"     # shop sign
    g[1][9] = "L"
    g[1][14] = "L"
    g[7][3] = flowers
    g[7][4] = flowers
    g[7][19] = flowers
    g[7][20] = flowers
    g[14][3] = flowers
    g[14][20] = flowers
    put(g, 2, 16, "||||||||.")
    put(g, 13, 16, ".||||||||")
    g[16][10] = "."
    g[16][13] = "."
    return doors


# ---------------------------------------------------------------- Tsurugi Town, Route 2
def tsurugi():
    g = blank()
    doors = town(g)
    # Route 2: rocky foothills
    fill(g, 2, 18, 8, 4, ",")
    fill(g, 15, 19, 7, 5, ",")
    fill(g, 2, 26, 6, 6, ",")
    fill(g, 16, 30, 6, 5, ",")
    fill(g, 2, 35, 7, 3, ",")
    for (x, y) in [(9, 22), (14, 25), (9, 29), (14, 33), (8, 36), (15, 37), (20, 25), (3, 23)]:
        g[y][x] = "T"
    # a boulder seals a nook with a chest
    fill(g, 17, 25, 5, 1, "T")
    put(g, 17, 26, "TT.CT")
    put(g, 17, 27, "TTOTT")
    put(g, 17, 28, "TT..T")
    g[38][9] = "s"
    g[17][10] = "L"
    g[17][13] = "L"
    return rows(g), doors


# ---------------------------------------------------------------- Hotaru Town, Route 3
def hotaru():
    g = blank()
    doors = town(g, flowers="L")
    # Route 3: a dark firefly wood, thorns everywhere
    fill(g, 2, 18, 20, 21, ",")
    for y in range(18, 39):
        for x in range(2, 22):
            if (x * 7 + y * 13) % 9 == 0 and x not in (10, 11, 12, 13):
                g[y][x] = "T"
    vroad(g, 11, 17, 39)
    vroad(g, 12, 17, 39)
    fill(g, 13, 22, 1, 1, ".")
    # brambles hide a side clearing on the west
    fill(g, 2, 27, 6, 5, ".")
    put(g, 2, 26, "TTTTTTT")
    put(g, 2, 32, "TTTTTTT")
    for y in range(27, 32):
        g[y][8] = "T"
    g[29][8] = "B"
    g[29][9] = "."
    g[29][10] = "."
    g[28][3] = "C"
    g[30][5] = "L"
    g[38][14] = "s"
    return rows(g), doors


# ---------------------------------------------------------------- Kawase Port, Route 4
def kawase():
    g = blank()
    doors = town(g)
    # the harbour edge by the onsen
    fill(g, 20, 6, 2, 9, "~")
    # Route 4: river country
    fill(g, 2, 18, 20, 21, ".")
    fill(g, 2, 24, 20, 4, "~")
    vroad(g, 11, 17, 39)
    vroad(g, 12, 17, 39)
    # an island chest, reached by raised stones
    fill(g, 17, 25, 3, 2, ".")
    g[25][18] = "C"
    fill(g, 13, 25, 4, 1, "w")
    fill(g, 2, 19, 7, 4, ",")
    fill(g, 15, 19, 7, 4, ",")
    fill(g, 2, 29, 8, 6, ",")
    fill(g, 15, 30, 7, 6, ",")
    for (x, y) in [(9, 20), (14, 21), (10, 33), (14, 29), (5, 36), (18, 37)]:
        g[y][x] = "T"
    g[38][9] = "s"
    return rows(g), doors


# ---------------------------------------------------------------- Fuuga Peak, Route 5
def fuuga():
    g = blank()
    doors = town(g)
    # Route 5: high meadows in the wind, with Blight mist on the ledges
    fill(g, 2, 18, 20, 21, ",")
    for y in range(18, 39):
        for x in range(2, 22):
            if (x * 5 + y * 3) % 11 == 0 and x not in (10, 11, 12, 13):
                g[y][x] = "T"
            elif (x * 3 + y * 7) % 13 == 0 and x not in (10, 11, 12, 13):
                g[y][x] = "*"
    vroad(g, 11, 17, 39)
    vroad(g, 12, 17, 39)
    # a misty ledge in the east with a chest
    fill(g, 16, 22, 6, 1, "T")
    fill(g, 16, 23, 6, 3, ".")
    fill(g, 16, 26, 6, 1, "T")
    for y in range(23, 26):
        g[y][15] = "T"
    g[24][15] = "M"
    g[24][14] = "."
    g[24][13] = "="
    g[24][20] = "C"
    g[38][9] = "s"
    return rows(g), doors


# ---------------------------------------------------------------- Tenku Castle Town, Route 6
def tenku():
    g = blank()
    doors = town(g)
    # no road north: the castle wall
    put(g, 11, 0, "TT")
    put(g, 9, 1, "L.TT.L")
    # Route 6: moonlit cliffs; earth and fire both needed for a treasure
    fill(g, 2, 18, 20, 21, ".")
    vroad(g, 11, 17, 39)
    vroad(g, 12, 17, 39)
    fill(g, 2, 19, 8, 6, ",")
    fill(g, 14, 19, 8, 6, ",")
    fill(g, 2, 29, 8, 8, ",")
    fill(g, 14, 29, 8, 8, ",")
    for (x, y) in [(9, 26), (14, 27), (8, 33), (15, 34), (4, 26), (19, 27)]:
        g[y][x] = "T"
    fill(g, 2, 26, 3, 1, "T")
    put(g, 2, 27, "TCT")
    put(g, 2, 28, "TOT")
    g[29][3] = "B"
    g[38][9] = "s"
    return rows(g), doors


# ---------------------------------------------------------------- inside
def dojo():
    m = [
        "xxxxxxxxxxxx",
        "xxnxxxxxxnxx",
        "xttttttttttx",
        "xttttttttttx",
        "xpffffffffpx",
        "xffffffffffx",
        "xffffffffffx",
        "xpffffffffpx",
        "xffffffffffx",
        "xffffffffffx",
        "xpffffffffpx",
        "xffffffffffx",
        "xffffffffffx",
        "xxxxxmmxxxxx",
    ]
    return m


def shop():
    return [
        "xxxxxxxxxx",
        "xhhnxxnhhx",
        "xffffffffx",
        "xkkkkffffx",
        "xffffffffx",
        "xffffffhhx",
        "xffffffffx",
        "xxxxmmxxxx",
    ]


def onsen():
    return [
        "xxxxxxxxxxxx",
        "xnrrrrrrrrnx",
        "xroooooooorx",
        "xroooooooorx",
        "xrrrrrrrrrrx",
        "xffffffffffx",
        "xffffffffffx",
        "xffffffffffx",
        "xxxxxmmxxxxx",
    ]


def home():
    return [
        "xxxxxxxx",
        "xhnxxnhx",
        "xttttttx",
        "xttttttx",
        "xffffffx",
        "xxxmmxxx",
    ]
