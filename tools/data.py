# Kizuna game data, by Prisinisim. build.py writes this out as
# web/data.json and godot/data.gd so both versions share one source.

TILE_ORDER = ["grass", "tallgrass", "path", "tree", "water", "roof", "roof_edge", "wall", "door",
              "shrine", "fence", "sign", "flowers", "lantern", "chest", "chest_open"]

# Which tiles block walking.
SOLID = ["tree", "water", "roof", "roof_edge", "wall", "door", "shrine", "fence", "sign", "lantern",
         "chest", "chest_open"]

MAP_KEY = {
    ".": "grass", ",": "tallgrass", "=": "path", "T": "tree", "~": "water", "^": "roof", "R": "roof_edge",
    "#": "wall", "D": "door", "S": "shrine", "|": "fence", "s": "sign", "*": "flowers",
    "L": "lantern", "C": "chest",
}

# Route 1 (north, rows 0-17) and Komori Village (south, rows 18-33).
MAP = [
    "TTTTTTTTTTTTTTTTTTTTTTTT",
    "TTTTTTTTTTT==TTTTTTTTTTT",
    "TT,,,,,...s==...,,,,,,TT",
    "TT,,,,,....==...,,,,,,TT",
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

ROUTE_LAST_ROW = 17          # rows 0-17 are Route 1, the rest is the village
START = {"x": 11, "y": 28, "facing": "down"}

SIGNS = {
    "10,2": ["NORTH: KAZE TOWN.", "The road is still being built. Come back soon."],
    "9,27": ["KOMORI VILLAGE", "Where wandering spirits come to rest."],
}

DOORS = {
    "4,22": ["The door is shut.", "Someone inside is humming a quiet song."],
    "19,22": ["Your home.", "A note on the door says: Be brave, and be kind to the spirits."],
}

CHESTS = {
    "19,10": {"gear": "bamboo_katana"},
}

NPCS = [
    {"id": "elder", "name": "ELDER SORA", "x": 13, "y": 28, "sprite": "elder", "facing": "down",
     "text": ["Rest at the shrine whenever your spirits grow tired.",
              "The shrine also keeps a record of your journey."]},
    {"id": "villager", "name": "HANA", "x": 8, "y": 23, "sprite": "villager", "facing": "down",
     "text": ["Wild spirits hide in the tall grass north of the village.",
              "Weaken one first, then throw an OFUDA to bond with it."]},
    {"id": "fisher", "name": "OLD JUN", "x": 6, "y": 11, "sprite": "fisher", "facing": "left",
     "text": ["The pond is quiet today.", "They say a chest sits in the far grass to the east."]},
    {"id": "rival", "name": "KAITO", "x": 12, "y": 5, "sprite": "rival", "facing": "down",
     "text": ["KAITO: You again? Fine. Show me what your spirit can do!"]},
]

RINGS = ["water", "fire", "wind", "earth", "void"]
# CHART[attacker][defender] = multiplier (missing = 1)
CHART = {
    "water": {"fire": 2, "earth": 0.5},
    "fire": {"wind": 2, "water": 0.5},
    "wind": {"earth": 2, "fire": 0.5},
    "earth": {"water": 2, "wind": 0.5},
    "void": {},
}

MOVES = {
    "headbutt": {"name": "HEADBUTT", "ring": "void", "power": 35, "acc": 100},
    "haunt": {"name": "HAUNT", "ring": "void", "power": 45, "acc": 100},
    "glare": {"name": "GLARE", "ring": "void", "power": 0, "acc": 100, "effect": "foe_atk_down"},
    "focus": {"name": "FOCUS", "ring": "void", "power": 0, "acc": 100, "effect": "self_atk_up"},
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
    "hinoko": {"name": "HINOKO", "ring": "fire", "hp": 40, "atk": 54, "def": 40, "spd": 62,
               "exp": 62, "catch": 0.4, "awakens": "KAENONI",
               "learn": [[1, "headbutt"], [1, "glare"], [5, "ember"], [9, "focus"], [12, "candle_flare"]],
               "about": "A tiny oni whose candle horn never goes out."},
    "kappachi": {"name": "KAPPACHI", "ring": "water", "hp": 46, "atk": 44, "def": 58, "spd": 44,
                 "exp": 62, "catch": 0.4, "awakens": "KAWATARO",
                 "learn": [[1, "headbutt"], [1, "glare"], [5, "splash_shot"], [9, "harden"], [12, "river_rush"]],
                 "about": "A river imp. Its strength spills if the dish on its head runs dry."},
    "tsuchimaru": {"name": "TSUCHIMARU", "ring": "earth", "hp": 50, "atk": 48, "def": 52, "spd": 38,
                   "exp": 62, "catch": 0.4, "awakens": "IWADANUKI",
                   "learn": [[1, "headbutt"], [1, "harden"], [5, "pebble_toss"], [9, "glare"], [12, "moss_slam"]],
                   "about": "A mossy stone tanuki that naps on warm rocks."},
    "takosuzume": {"name": "TAKOSUZUME", "ring": "wind", "hp": 36, "atk": 42, "def": 36, "spd": 66,
                   "exp": 50, "catch": 0.8, "awakens": "TENKAZE",
                   "learn": [[1, "headbutt"], [5, "gust"], [8, "focus"], [12, "kite_dive"]],
                   "about": "A paper kite that learned to fly on its own."},
    "chochinbo": {"name": "CHOCHINBO", "ring": "void", "hp": 42, "atk": 46, "def": 44, "spd": 50,
                  "exp": 60, "catch": 0.5, "awakens": "OBAKECHOCHIN",
                  "learn": [[1, "glare"], [1, "haunt"], [7, "focus"]],
                  "about": "An old paper lantern that woke up after a hundred years."},
}

STARTERS = ["hinoko", "kappachi", "tsuchimaru"]

WILD = [
    {"spirit": "takosuzume", "min": 2, "max": 4, "weight": 70},
    {"spirit": "chochinbo", "min": 3, "max": 5, "weight": 30},
]
ENCOUNTER_CHANCE = 0.1   # per step in tall grass

# Kaito picks a spirit that is strong against yours.
RIVAL_TEAM = {"hinoko": "kappachi", "kappachi": "tsuchimaru", "tsuchimaru": "takosuzume"}
RIVAL_LEVEL = 4
RIVAL_RANK = 3

GEAR = {
    "bamboo_katana": {"name": "BAMBOO KATANA", "rarity": "RARE",
                      "about": "Your team deals 10% more damage.", "damage": 1.1},
}

START_ITEMS = {"ofuda": 5, "herb": 2}
ITEMS = {
    "ofuda": {"name": "OFUDA", "about": "A paper talisman. Throw it to bond with a weak wild spirit."},
    "herb": {"name": "HERB", "about": "Restores 20 HP in battle."},
}
