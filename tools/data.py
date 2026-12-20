# Kizuna game data, by Prisinisim. build.py writes this out as godot/data.gd.

TILE_ORDER = ["grass", "tallgrass", "path", "tree", "water", "roof", "roof_edge", "wall", "door",
              "shrine", "fence", "sign", "flowers", "lantern", "chest", "chest_open",
              "bramble", "boulder", "mist", "deepwater", "stones"]

# Which tiles block walking.
SOLID = ["tree", "water", "roof", "roof_edge", "wall", "door", "shrine", "fence", "sign", "lantern",
         "chest", "chest_open", "bramble", "boulder", "mist", "deepwater"]

MAP_KEY = {
    ".": "grass", ",": "tallgrass", "=": "path", "T": "tree", "~": "water", "^": "roof", "R": "roof_edge",
    "#": "wall", "D": "door", "S": "shrine", "|": "fence", "s": "sign", "*": "flowers",
    "L": "lantern", "C": "chest", "B": "bramble", "O": "boulder", "M": "mist", "w": "deepwater",
}

# Ring Shrine Isle (rows 0-9), Bamboo Grove (10-25), Route 1 (26-41), Komori Village (42-57).
MAP = [
    "TTTTTTTTTTTTTTTTTTTTTTTT",
    "TTTTTTTTTTTTTTTTTTTTTTTT",
    "TTTTTT..L..S..L..TTTTTTT",
    "TTTTT...............TTTT",
    "TTTT****...==...****TTTT",
    "TTTT.......==.......TTTT",
    "TT~~~~.....==.....~~~~TT",
    "TT~~~~~~~~~ww~~~~~~~~~TT",
    "TT~~~~~~~~~ww~~~~~~~~~TT",
    "TT~~~~~~~~~ww~~~~~~~~~TT",
    "TT~~~~.....==.....~~~~TT",
    "TT.....,,,.==.,,,.....TT",
    "TTTTTTTTTTTOOTTTTTTTTTTT",
    "TTTTTTTTTT.==.TTTTTTTTTT",
    "TTTT,,,,,..==..,,,,,TTTT",
    "TTTT,,TTT..==..TTT,,TTTT",
    "TTTT,,TCT..==..T...,TTTT",
    "TTTT,,TOT..==..T....TTTT",
    "TTTT,,,....==....,,,TTTT",
    "TTTTTTTT...==...TTTTTTTT",
    "TTTT.......==.......TTTT",
    "TTTT,,,,...==...,,,,TTTT",
    "TTTT,,,,...==...,,,,TTTT",
    "TTTTTTTTT..==..TTTTTTTTT",
    "TTTTTTTTTBBBBBBTTTTTTTTT",
    "TTTTTTTTT..==..TTTTTTTTT",
    "TT*C*TT...s==...,,,,,,TT",
    "TTMMMTT....==...,,,,,,TT",
    "TT,,,,.....==....,,,,,TT",
    "TT,,.......==......,,,TT",
    "TT.....T...==...T.....TT",
    "TT~~~......==.........TT",
    "TT~~~~.....==....,,,,,TT",
    "TT~~~~.....==....,,,,,TT",
    "TT~~~......==....,,C,,TT",
    "TT.........==....,,,,,TT",
    "TT,,,,,....==.........TT",
    "TT,,,,,,...==...T..T..TT",
    "TT,,,,,,...==.........TT",
    "TT.........==...L.....TT",
    "TTTTTTTTT..==..TTTTTTTTT",
    "TTTTTTTTT..==..TTTTTTTTT",
    "TT||||||||.==.||||||||TT",
    "TT.........==.........TT",
    "TT.^^^^....==....^^^^.TT",
    "TT.RRRR....==....RRRR.TT",
    "TT.#D##....==....##D#.TT",
    "TT..================..TT",
    "TT**.......==.......**TT",
    "TT.....L...==...L.....TT",
    "TT.........==.........TT",
    "TT.......s.==.........TT",
    "TT.........==.........TT",
    "TT.......L.S..L.......TT",
    "TT*......**..**......*TT",
    "TT....................TT",
    "TT~~~~~~~~~~~~~~~~~~~~TT",
    "TTTTTTTTTTTTTTTTTTTTTTTT",
]

# Top row of each region, from the north.
REGIONS = [
    {"name": "RING SHRINE ISLE", "from": 0, "wild": ""},
    {"name": "BAMBOO GROVE", "from": 10, "wild": "grove"},
    {"name": "ROUTE 1", "from": 26, "wild": "route"},
    {"name": "KOMORI VILLAGE", "from": 42, "wild": ""},
]

START = {"x": 11, "y": 52, "facing": "down"}       # in front of the village shrine
INTRO_START = {"x": 19, "y": 47, "facing": "down"}  # outside your house, the night the Blight comes

SIGNS = {
    "10,26": ["NORTH: BAMBOO GROVE.", "Thorns have grown over the road since the Blight came."],
    "9,51": ["KOMORI VILLAGE", "Where wandering spirits come to rest."],
}

DOORS = {
    "4,46": ["The door is shut.", "HANA's family is sweeping up the ash inside."],
    "19,46": ["Your home.", "Your father's old practice sword still hangs by the door."],
}

CHESTS = {
    "3,26": {"gear": "kite_charm"},
    "7,16": {"gear": "bamboo_katana"},
    "19,34": {"item": "mochi", "n": 2},
}

# People, plus spirits you can see in the world. A guardian is a Blighted spirit
# that blocks your way; calm it and it joins you.
NPCS = [
    {"id": "elder", "name": "ELDER SORA", "x": 13, "y": 52, "sprite": "elder", "facing": "down",
     "text": ["ELDER SORA: Pray at the shrine to rest your spirits and record your journey.",
              "Each spirit can help on the road. Look at your TEAM to see how."]},
    {"id": "villager", "name": "HANA", "x": 8, "y": 47, "sprite": "villager", "facing": "down",
     "text": ["HANA: A calmed spirit may stay with you if you offer it something it likes.",
              "Kites love MOCHI, lanterns love INCENSE, and almost everyone loves ONIGIRI."]},
    {"id": "fisher", "name": "OLD JUN", "x": 6, "y": 35, "sprite": "fisher", "facing": "left",
     "text": ["OLD JUN: That purple fog by the old pond won't lift.",
              "A good strong wind would clear it. Something shines inside..."]},
    {"id": "rival", "name": "KAITO", "x": 11, "y": 3, "sprite": "rival", "facing": "down",
     "text": ["KAITO: You followed me all the way here?"]},
    {"id": "blight", "name": "BLIGHT", "x": 19, "y": 49, "spirit": "chochinbo", "blighted": True,
     "facing": "down", "text": []},
    {"id": "g_hinoko", "name": "HINOKO", "x": 20, "y": 30, "spirit": "hinoko", "blighted": True,
     "lv": 6, "facing": "down", "text": ["A Blighted HINOKO crackles with purple fire!"]},
    {"id": "g_tsuchimaru", "name": "TSUCHIMARU", "x": 17, "y": 20, "spirit": "tsuchimaru", "blighted": True,
     "lv": 8, "facing": "down", "text": ["A Blighted TSUCHIMARU stomps the ground!"]},
    {"id": "g_kappachi", "name": "KAPPACHI", "x": 16, "y": 10, "spirit": "kappachi", "blighted": True,
     "lv": 10, "facing": "down", "text": ["A Blighted KAPPACHI rises from the river!"]},
]

# What each spirit can do on the road, by ring.
FIELD = {
    "fire": {"tile": "bramble", "about": "BURNS BRAMBLES",
             "hint": "Thick thorny brambles. A fire spirit could burn them away.",
             "use": "burns the brambles away!"},
    "earth": {"tile": "boulder", "about": "MOVES BOULDERS",
              "hint": "A huge mossy boulder. An earth spirit could shift it.",
              "use": "shoulders the boulder aside!"},
    "water": {"tile": "deepwater", "about": "RAISES STONES",
              "hint": "Old stepping stones sit just under the water. A water spirit could raise them.",
              "use": "raises the stepping stones!"},
    "wind": {"tile": "mist", "about": "BLOWS AWAY MIST",
             "hint": "A thick purple Blight mist. A strong wind could blow it away.",
             "use": "blows the mist away!"},
    "sky": {"tile": "", "about": "SENSES THE BLIGHT", "hint": "", "use": ""},
}

RINGS = ["water", "fire", "wind", "earth", "sky"]
# CHART[attacker][defender] = multiplier (missing = 1)
CHART = {
    "water": {"fire": 2, "earth": 0.5},
    "fire": {"wind": 2, "water": 0.5},
    "wind": {"earth": 2, "fire": 0.5},
    "earth": {"water": 2, "wind": 0.5},
    "sky": {},
}

MOVES = {
    "headbutt": {"name": "HEADBUTT", "ring": "sky", "power": 35, "acc": 100},
    "haunt": {"name": "HAUNT", "ring": "sky", "power": 45, "acc": 100},
    "foxfire": {"name": "FOXFIRE", "ring": "sky", "power": 45, "acc": 100},
    "moon_dash": {"name": "MOON DASH", "ring": "sky", "power": 70, "acc": 95},
    "blight_fang": {"name": "BLIGHT FANG", "ring": "sky", "power": 70, "acc": 95},
    "glare": {"name": "GLARE", "ring": "sky", "power": 0, "acc": 100, "effect": "foe_atk_down"},
    "focus": {"name": "FOCUS", "ring": "sky", "power": 0, "acc": 100, "effect": "self_atk_up"},
    "harden": {"name": "HARDEN", "ring": "earth", "power": 0, "acc": 100, "effect": "self_def_up"},
    "ember": {"name": "EMBER", "ring": "fire", "power": 40, "acc": 100},
    "candle_flare": {"name": "CANDLE FLARE", "ring": "fire", "power": 65, "acc": 95},
    "splash_shot": {"name": "SPLASH SHOT", "ring": "water", "power": 40, "acc": 100},
    "river_rush": {"name": "RIVER RUSH", "ring": "water", "power": 65, "acc": 95},
    "pebble_toss": {"name": "PEBBLE TOSS", "ring": "earth", "power": 40, "acc": 100},
    "moss_slam": {"name": "MOSS SLAM", "ring": "earth", "power": 65, "acc": 95},
    "gust": {"name": "GUST", "ring": "wind", "power": 40, "acc": 100},
    "kite_dive": {"name": "KITE DIVE", "ring": "wind", "power": 65, "acc": 90},
}

SPIRITS = {
    "kohaku": {"name": "KOHAKU", "ring": "sky", "hp": 48, "atk": 52, "def": 44, "spd": 60,
               "exp": 64, "likes": "onigiri", "awakens": "TENKO",
               "learn": [[1, "headbutt"], [1, "glare"], [4, "foxfire"], [9, "focus"], [13, "moon_dash"]],
               "about": "A fox spirit with an amber tail. It chose you the night the shrine burned."},
    "hinoko": {"name": "HINOKO", "ring": "fire", "hp": 40, "atk": 54, "def": 40, "spd": 62,
               "exp": 62, "likes": "onigiri", "awakens": "KAENONI",
               "learn": [[1, "headbutt"], [1, "glare"], [5, "ember"], [9, "focus"], [12, "candle_flare"]],
               "about": "A tiny oni whose candle horn never goes out."},
    "kappachi": {"name": "KAPPACHI", "ring": "water", "hp": 46, "atk": 44, "def": 58, "spd": 44,
                 "exp": 62, "likes": "onigiri", "awakens": "KAWATARO",
                 "learn": [[1, "headbutt"], [1, "glare"], [5, "splash_shot"], [9, "harden"], [12, "river_rush"]],
                 "about": "A river imp. Its strength spills if the dish on its head runs dry."},
    "tsuchimaru": {"name": "TSUCHIMARU", "ring": "earth", "hp": 50, "atk": 48, "def": 52, "spd": 38,
                   "exp": 62, "likes": "mochi", "awakens": "IWADANUKI",
                   "learn": [[1, "headbutt"], [1, "harden"], [5, "pebble_toss"], [9, "glare"], [12, "moss_slam"]],
                   "about": "A mossy stone tanuki that naps on warm rocks."},
    "takosuzume": {"name": "TAKOSUZUME", "ring": "wind", "hp": 36, "atk": 42, "def": 36, "spd": 66,
                   "exp": 50, "likes": "mochi", "awakens": "TENKAZE",
                   "learn": [[1, "headbutt"], [5, "gust"], [8, "focus"], [12, "kite_dive"]],
                   "about": "A paper kite that learned to fly on its own."},
    "chochinbo": {"name": "CHOCHINBO", "ring": "sky", "hp": 42, "atk": 46, "def": 44, "spd": 50,
                  "exp": 60, "likes": "incense", "awakens": "OBAKECHOCHIN",
                  "learn": [[1, "glare"], [1, "haunt"], [7, "focus"]],
                  "about": "An old paper lantern that woke up after a hundred years."},
    "kurohebi": {"name": "KUROHEBI", "ring": "sky", "hp": 60, "atk": 52, "def": 52, "spd": 50,
                 "exp": 90, "likes": "incense", "awakens": "???",
                 "learn": [[1, "headbutt"], [1, "glare"], [6, "haunt"], [10, "blight_fang"]],
                 "about": "A serpent made of Blight. It whispers to anyone who wants power."},
}

PARTNER = "kohaku"
PARTNER_LEVEL = 5

WILD = {
    "route": [
        {"spirit": "takosuzume", "min": 2, "max": 4, "weight": 60},
        {"spirit": "chochinbo", "min": 3, "max": 5, "weight": 40},
    ],
    "grove": [
        {"spirit": "takosuzume", "min": 5, "max": 7, "weight": 40},
        {"spirit": "chochinbo", "min": 5, "max": 7, "weight": 35},
        {"spirit": "hinoko", "min": 6, "max": 7, "weight": 25},
    ],
}
ENCOUNTER_CHANCE = 0.1   # per step in tall grass
BEFRIEND_CHANCE = 0.4    # with an offering it doesn't love

KAITO_TEAM = [{"spirit": "kurohebi", "lv": 11}]

# You, the samurai, fighting beside your spirits.
SAMURAI = {"hp": 14, "hp_per_lv": 2, "def": 7, "def_per_lv": 1, "strike": 1, "strike_per_lv": 0.5}
# Chance a foe aims at you rather than your spirit.
AIM_AT_YOU = {"wild": 0.35, "guardian": 0.4, "duel": 0.45}

GEAR = {
    "bamboo_katana": {"name": "BAMBOO KATANA", "rarity": "RARE",
                      "about": "Your STRIKE hits 30% harder.", "strike": 1.3},
    "kite_charm": {"name": "KITE CHARM", "rarity": "RARE",
                   "about": "Your BOND fills 30% faster.", "bond": 1.3},
}

START_ITEMS = {"herb": 2}
GIFT_ITEMS = {"onigiri": 3, "incense": 2, "mochi": 1}
ITEMS = {
    "herb": {"name": "HERB", "about": "Restores 20 HP to a spirit or to you, in battle."},
    "onigiri": {"name": "ONIGIRI", "about": "A rice ball. Offer it to a calmed spirit.", "offer": True},
    "incense": {"name": "INCENSE", "about": "Sweet smoke. Lantern spirits love it.", "offer": True},
    "mochi": {"name": "MOCHI", "about": "A soft rice cake. Kites and tanuki love it.", "offer": True},
}
