# Kizuna game data, by Prisinisim. build.py writes this out as godot/data.gd.

TILE_ORDER = ["grass", "tallgrass", "path", "tree", "water", "roof", "roof_edge", "wall", "door",
              "shrine", "fence", "sign", "flowers", "lantern", "chest", "chest_open",
              "bramble", "boulder", "mist", "deepwater", "stones",
              "floor", "tatami", "iwall", "counter", "mat", "shelf", "scroll", "pool", "rock", "pillar"]

# Which tiles block walking.
SOLID = ["tree", "water", "roof", "roof_edge", "wall", "door", "shrine", "fence", "sign", "lantern",
         "chest", "chest_open", "bramble", "boulder", "mist", "deepwater",
         "iwall", "counter", "shelf", "scroll", "pool", "rock", "pillar"]

MAP_KEY = {
    ".": "grass", ",": "tallgrass", "=": "path", "T": "tree", "~": "water", "^": "roof", "R": "roof_edge",
    "#": "wall", "D": "door", "S": "shrine", "|": "fence", "s": "sign", "*": "flowers",
    "L": "lantern", "C": "chest", "B": "bramble", "O": "boulder", "M": "mist", "w": "deepwater",
    "f": "floor", "t": "tatami", "x": "iwall", "k": "counter", "m": "mat", "h": "shelf", "n": "scroll",
    "o": "pool", "r": "rock", "p": "pillar",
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
    "TTTT,,TOT..==..T...=====",
    "TTTT,,,....==....,,,TTTT",
    "TTTTTTTT...==...TTTTTTTT",
    "===O.......==.......TTTT",
    "TTTT,,,,...==...,,,,TTTT",
    "TTTT,,,,...==...,,,,TTTT",
    "TTTTTTTTT..==..TTTTTTTTT",
    "TTTTTTTTTBBBBBBTTTTTTTTT",
    "TTTTTTTTT..==..TTTTTTTTT",
    "TT*C*TT...s==...,,,,,,TT",
    "TTMMMTT....==...,,,,,,TT",
    "TT,,,,.....==....,,,,,TT",
    "==,,.......==......,,,TT",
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
    "TT..====================",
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
    {"name": "RING SHRINE ISLE", "from": 0, "wild": "", "music": "village"},
    {"name": "BAMBOO GROVE", "from": 10, "wild": "grove", "music": "route"},
    {"name": "ROUTE 1", "from": 26, "wild": "route", "music": "route"},
    {"name": "KOMORI VILLAGE", "from": 42, "wild": "", "music": "village"},
]

START = {"x": 11, "y": 52, "facing": "down"}       # in front of the village shrine
INTRO_START = {"x": 19, "y": 47, "facing": "down"}  # outside your house, the night the Blight comes

SIGNS = {
    "10,26": ["NORTH: BAMBOO GROVE.", "Thorns have grown over the road since the Blight came."],
    "3,28": ["WEST: ASH HOLLOW.", "Dry leaves there keep catching fire on their own."],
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
              "Each spirit can help on the road. Look at your TEAM to see how."],
     "texts": [
         ["story_done", ["ELDER SORA: The rings shine again, and the spirits trust people once more.",
                         "Offer a calmed spirit food it likes, and it may travel with you."]],
         ["kaito_beaten", ["ELDER SORA: Each of the five towns to the east keeps a dojo.",
                           "Their masters guard the other ring shards. Earn their trust in a duel.",
                           "Win a master's CREST and the guards will open the road to the next town."]],
     ]},
    {"id": "villager", "name": "HANA", "x": 8, "y": 47, "sprite": "villager", "facing": "down",
     "text": ["HANA: The Blight scares wild spirits. Calm one in battle and it runs back into the grass.",
              "Keep the food I gave you. Once the Blight is gone, spirits might trust you enough to stay."],
     "texts": [
         ["story_done", ["HANA: You did it! Wild spirits come right up to the fence now.",
                         "Kites love MOCHI, lanterns love INCENSE, and almost everyone loves ONIGIRI."]],
     ]},
    {"id": "guard_east", "name": "GUARD", "x": 21, "y": 46, "sprite": "guard", "facing": "down",
     "text": ["GUARD: The east road leads to TSURUGI TOWN.", "Walk safe out there."],
     "texts": [
         ["!kaito_beaten", ["GUARD: The east road is shut while the Blight is loose.",
                            "Bring the shrine's shard back from KAITO first."]],
     ]},
    {"id": "fisher", "name": "OLD JUN", "x": 6, "y": 35, "sprite": "fisher", "facing": "left",
     "text": ["OLD JUN: Smoke keeps drifting out of ASH HOLLOW, off to the west.",
              "Something in there is burning with a purple flame.",
              "And that purple fog by the old pond won't lift. A strong wind would clear it."]},
    {"id": "rival", "name": "KAITO", "x": 11, "y": 3, "sprite": "rival", "facing": "down",
     "text": ["KAITO: You followed me all the way here?"]},
    {"id": "blight", "name": "BLIGHT", "x": 19, "y": 49, "spirit": "chochinbo", "blighted": True,
     "facing": "down", "text": []},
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
    "tide_cut": {"name": "TIDE CUT", "ring": "water", "power": 90, "acc": 90},
    "inferno": {"name": "INFERNO", "ring": "fire", "power": 90, "acc": 90},
    "tempest": {"name": "TEMPEST", "ring": "wind", "power": 90, "acc": 90},
    "quake": {"name": "QUAKE", "ring": "earth", "power": 90, "acc": 90},
    "starfall": {"name": "STARFALL", "ring": "sky", "power": 90, "acc": 90},
}

SPIRITS = {
    "kohaku": {"name": "KOHAKU", "ring": "sky", "hp": 48, "atk": 52, "def": 44, "spd": 60,
               "exp": 64, "likes": "onigiri", "awakens": "TENKO",
               "learn": [[1, "headbutt"], [1, "glare"], [4, "foxfire"], [9, "focus"], [13, "moon_dash"], [20, "starfall"]],
               "about": "A fox spirit with an amber tail. It chose you the night the shrine burned."},
    "hinoko": {"name": "HINOKO", "ring": "fire", "hp": 40, "atk": 54, "def": 40, "spd": 62,
               "exp": 62, "likes": "onigiri", "awakens": "KAENONI",
               "learn": [[1, "headbutt"], [1, "glare"], [5, "ember"], [9, "focus"], [12, "candle_flare"], [19, "inferno"]],
               "about": "A tiny oni whose candle horn never goes out."},
    "kappachi": {"name": "KAPPACHI", "ring": "water", "hp": 46, "atk": 44, "def": 58, "spd": 44,
                 "exp": 62, "likes": "onigiri", "awakens": "KAWATARO",
                 "learn": [[1, "headbutt"], [1, "glare"], [5, "splash_shot"], [9, "harden"], [12, "river_rush"], [19, "tide_cut"]],
                 "about": "A river imp. Its strength spills if the dish on its head runs dry."},
    "tsuchimaru": {"name": "TSUCHIMARU", "ring": "earth", "hp": 50, "atk": 48, "def": 52, "spd": 38,
                   "exp": 62, "likes": "mochi", "awakens": "IWADANUKI",
                   "learn": [[1, "headbutt"], [1, "harden"], [5, "pebble_toss"], [9, "glare"], [12, "moss_slam"], [19, "quake"]],
                   "about": "A mossy stone tanuki that naps on warm rocks."},
    "takosuzume": {"name": "TAKOSUZUME", "ring": "wind", "hp": 36, "atk": 42, "def": 36, "spd": 66,
                   "exp": 50, "likes": "mochi", "awakens": "TENKAZE",
                   "learn": [[1, "headbutt"], [5, "gust"], [8, "focus"], [12, "kite_dive"], [19, "tempest"]],
                   "about": "A paper kite that learned to fly on its own."},
    "chochinbo": {"name": "CHOCHINBO", "ring": "sky", "hp": 42, "atk": 46, "def": 44, "spd": 50,
                  "exp": 60, "likes": "incense", "awakens": "OBAKECHOCHIN",
                  "learn": [[1, "glare"], [1, "haunt"], [7, "focus"], [12, "candle_flare"], [21, "starfall"]],
                  "about": "An old paper lantern that woke up after a hundred years."},
    "kurohebi": {"name": "KUROHEBI", "ring": "sky", "hp": 60, "atk": 52, "def": 52, "spd": 50,
                 "exp": 90, "likes": "incense", "awakens": "???",
                 "learn": [[1, "headbutt"], [1, "glare"], [6, "haunt"], [10, "blight_fang"], [20, "starfall"]],
                 "about": "A serpent made of Blight. It whispers to anyone who wants power."},
    "ishikoma": {"name": "ISHIKOMA", "ring": "earth", "hp": 55, "atk": 56, "def": 62, "spd": 34,
                 "exp": 70, "likes": "mochi", "awakens": "KOMAINU",
                 "learn": [[1, "headbutt"], [1, "harden"], [1, "pebble_toss"], [10, "moss_slam"], [19, "quake"]],
                 "about": "A stone guardian dog that wandered off its shrine gate."},
    "toribi": {"name": "TORIBI", "ring": "fire", "hp": 44, "atk": 60, "def": 42, "spd": 66,
               "exp": 70, "likes": "onigiri", "awakens": "HOUOUBI",
               "learn": [[1, "ember"], [1, "glare"], [10, "candle_flare"], [14, "focus"], [20, "inferno"]],
               "about": "A firebird chick. Fireflies follow it home every night."},
    "namazubo": {"name": "NAMAZUBO", "ring": "water", "hp": 62, "atk": 54, "def": 54, "spd": 40,
                 "exp": 72, "likes": "onigiri", "awakens": "OONAMAZU",
                 "learn": [[1, "splash_shot"], [1, "harden"], [10, "river_rush"], [21, "tide_cut"]],
                 "about": "A sleepy catfish. When it yawns, the harbour shakes."},
    "kamaita": {"name": "KAMAITA", "ring": "wind", "hp": 44, "atk": 64, "def": 40, "spd": 74,
                "exp": 74, "likes": "mochi", "awakens": "KAMAITACHI",
                "learn": [[1, "gust"], [1, "focus"], [12, "kite_dive"], [22, "tempest"]],
                "about": "A weasel that rides the mountain wind with sickle claws."},
    "tsukiusa": {"name": "TSUKIUSA", "ring": "sky", "hp": 52, "atk": 54, "def": 50, "spd": 68,
                 "exp": 76, "likes": "mochi", "awakens": "GETTOUSA",
                 "learn": [[1, "headbutt"], [1, "glare"], [10, "moon_dash"], [16, "focus"], [24, "starfall"]],
                 "about": "A moon rabbit that pounds mochi on clear nights."},
    "magatsu": {"name": "MAGATSU", "ring": "sky", "hp": 96, "atk": 66, "def": 64, "spd": 58,
                "exp": 220, "likes": "", "awakens": "???",
                "learn": [[1, "blight_fang"], [1, "glare"], [1, "haunt"], [1, "starfall"]],
                "about": "The Blight itself, given a shape. It feeds on broken promises."},
}

PARTNER = "kohaku"
PARTNER_LEVEL = 5

def _w(*rows):
    return [{"spirit": a, "min": b, "max": c, "weight": d} for a, b, c, d in rows]


WILD = {
    "route": _w(("takosuzume", 2, 4, 60), ("chochinbo", 3, 5, 40)),
    "grove": _w(("takosuzume", 5, 7, 40), ("chochinbo", 5, 7, 35), ("hinoko", 6, 7, 25)),
    "route2": _w(("takosuzume", 9, 11, 25), ("chochinbo", 9, 11, 25), ("ishikoma", 10, 12, 30), ("tsuchimaru", 10, 12, 20)),
    "route3": _w(("hinoko", 13, 15, 35), ("toribi", 13, 15, 35), ("chochinbo", 13, 15, 30)),
    "route4": _w(("kappachi", 16, 18, 35), ("namazubo", 16, 18, 35), ("takosuzume", 16, 18, 30)),
    "route5": _w(("kamaita", 19, 21, 40), ("takosuzume", 19, 21, 30), ("ishikoma", 19, 21, 30)),
    "route6": _w(("tsukiusa", 22, 24, 30), ("kamaita", 22, 24, 25), ("chochinbo", 22, 24, 25), ("toribi", 22, 24, 20)),
    "after": _w(("kohaku", 26, 30, 5), ("kurohebi", 26, 30, 5), ("tsukiusa", 26, 30, 30), ("namazubo", 26, 30, 30),
                ("kamaita", 26, 30, 30)),
}
ENCOUNTER_CHANCE = 0.04  # per step in tall grass, beside the spirits you can see
BEFRIEND_CHANCE = 0.4    # with an offering it doesn't love
KAITO_TEAM = [{"spirit": "kurohebi", "lv": 11}]
KAITO_FINAL = [["kurohebi", 28], ["toribi", 27], ["kamaita", 27]]
BOSS = {"spirit": "magatsu", "lv": 30}

# You, the samurai, fighting beside your spirits.
SAMURAI = {"hp": 14, "hp_per_lv": 2, "def": 7, "def_per_lv": 1, "strike": 1, "strike_per_lv": 0.5}
# Chance a foe aims at you rather than your spirit.
AIM_AT_YOU = {"wild": 0.35, "guardian": 0.4, "duel": 0.45}

def _g(name, slot, rarity, about, **mul):
    d = {"name": name, "slot": slot, "rarity": rarity, "about": about}
    d.update(mul)
    return d


GEAR = {
    "bamboo_katana": _g("BAMBOO KATANA", "blade", "RARE", "Your STRIKE hits 30% harder.", strike=1.3),
    "iron_katana": _g("IRON KATANA", "blade", "COMMON", "Your STRIKE hits 50% harder.", strike=1.5),
    "flame_katana": _g("FLAME KATANA", "blade", "RARE", "Your STRIKE hits 80% harder.", strike=1.8),
    "steel_katana": _g("STEEL KATANA", "blade", "COMMON", "Your STRIKE hits 70% harder.", strike=1.7),
    "moon_katana": _g("MOON KATANA", "blade", "LEGEND", "Your STRIKE hits 120% harder.", strike=2.2),
    "leather_do": _g("LEATHER DO", "armor", "COMMON", "You take 20% less damage.", guard=1.25),
    "stone_do": _g("STONE DO", "armor", "RARE", "You take 35% less damage.", guard=1.55),
    "lacquer_do": _g("LACQUER DO", "armor", "COMMON", "You take 30% less damage.", guard=1.45),
    "river_do": _g("RIVER DO", "armor", "RARE", "You take 40% less damage.", guard=1.7),
    "dragon_do": _g("DRAGON DO", "armor", "LEGEND", "You take half the damage.", guard=2.0),
    "kite_charm": _g("KITE CHARM", "charm", "RARE", "Your BOND fills 30% faster.", bond=1.3),
    "lucky_charm": _g("LUCKY CHARM", "charm", "COMMON", "You win 50% more MON.", mon=1.5),
    "scholar_charm": _g("SCHOLAR CHARM", "charm", "COMMON", "Your spirits gain 50% more EXP.", exp=1.5),
    "wind_charm": _g("WIND CHARM", "charm", "RARE", "Your BOND fills 60% faster.", bond=1.6),
}
GEAR_PRICE = {"iron_katana": 900, "steel_katana": 2400, "leather_do": 600, "lacquer_do": 1600,
              "dragon_do": 6000, "lucky_charm": 1200, "scholar_charm": 1500}
SLOTS = ["blade", "armor", "charm"]

START_ITEMS = {"herb": 2}
START_MON = 300
GIFT_ITEMS = {"onigiri": 3, "incense": 2, "mochi": 1}
ITEMS = {
    "herb": {"name": "HERB", "about": "Restores 20 HP to a spirit or to you.", "heal": 20, "price": 50},
    "salve": {"name": "SALVE", "about": "Restores 60 HP to a spirit or to you.", "heal": 60, "price": 150},
    "elixir": {"name": "ELIXIR", "about": "Fully restores a spirit or you.", "heal": 999, "price": 400},
    "bell": {"name": "SPIRIT BELL", "about": "Wakes a fallen spirit with half its HP.", "revive": True, "price": 300},
    "onigiri": {"name": "ONIGIRI", "about": "A rice ball. Offer it to a calmed spirit.", "offer": True, "price": 80},
    "incense": {"name": "INCENSE", "about": "Sweet smoke. Lantern spirits love it.", "offer": True, "price": 120},
    "mochi": {"name": "MOCHI", "about": "A soft rice cake. Kites and tanuki love it.", "offer": True, "price": 100},
}


# ---------------------------------------------------------------- the five towns
import maps  # noqa: E402


def _trainer(id, name, sprite, x, y, facing, team, before, after, sight=3, mon=None):
    return {"id": id, "name": name, "sprite": sprite, "x": x, "y": y, "facing": facing,
            "text": [after],
            "trainer": {"team": team, "sight": sight, "before": before, "after": after,
                        "mon": mon if mon is not None else 15 * sum(lv for _, lv in team)}}


def _guardian(id, spirit, lv, x, y, line):
    return {"id": id, "name": spirit.upper(), "x": x, "y": y, "spirit": spirit, "blighted": True,
            "lv": lv, "facing": "down", "text": [line]}


TOWNS = [
    {"id": "tsurugi", "name": "TSURUGI TOWN", "route": "ROUTE 2", "wild": "route2", "ring": "earth",
     "master": "MASTER IWAO", "crest": "EARTH CREST", "shard": "earth", "reward": "stone_do", "mon": 1500,
     "motto": "Earth is patient. Earth endures.",
     "students": [("KOTA", [["tsuchimaru", 12]]), ("MIO", [["ishikoma", 12], ["takosuzume", 11]])],
     "team": [["ishikoma", 14], ["tsuchimaru", 15]],
     "shop": ["herb", "salve", "bell", "onigiri", "incense", "mochi", "leather_do", "iron_katana"]},
    {"id": "hotaru", "name": "HOTARU TOWN", "route": "ROUTE 3", "wild": "route3", "ring": "fire",
     "master": "MASTER ENKA", "crest": "FIRE CREST", "shard": "fire", "reward": "flame_katana", "mon": 2000,
     "motto": "A small flame, fed well, lights a whole valley.",
     "students": [("REN", [["hinoko", 15]]), ("AOI", [["toribi", 15], ["chochinbo", 15]])],
     "team": [["hinoko", 17], ["toribi", 18]],
     "shop": ["herb", "salve", "bell", "onigiri", "incense", "mochi", "lacquer_do", "scholar_charm"]},
    {"id": "kawase", "name": "KAWASE PORT", "route": "ROUTE 4", "wild": "route4", "ring": "water",
     "master": "MASTER NAMI", "crest": "WATER CREST", "shard": "", "reward": "lucky_charm", "mon": 2500,
     "motto": "Water bends, and still wears down the mountain.",
     "students": [("SHO", [["kappachi", 18]]), ("RIN", [["namazubo", 18], ["kappachi", 18]])],
     "team": [["kappachi", 20], ["namazubo", 21]],
     "shop": ["herb", "salve", "elixir", "bell", "onigiri", "incense", "mochi", "steel_katana", "lucky_charm"]},
    {"id": "fuuga", "name": "FUUGA PEAK", "route": "ROUTE 5", "wild": "route5", "ring": "wind",
     "master": "MASTER HAYATE", "crest": "WIND CREST", "shard": "wind", "reward": "wind_charm", "mon": 3000,
     "motto": "The wind never asks the mountain to move.",
     "students": [("JUN", [["takosuzume", 21]]), ("SAKI", [["kamaita", 21], ["takosuzume", 21]])],
     "team": [["takosuzume", 23], ["kamaita", 24], ["toribi", 23]],
     "shop": ["herb", "salve", "elixir", "bell", "onigiri", "incense", "mochi", "steel_katana", "lacquer_do"]},
    {"id": "tenku", "name": "TENKU CASTLE", "route": "ROUTE 6", "wild": "route6", "ring": "sky",
     "master": "MASTER TSUKUYO", "crest": "SKY CREST", "shard": "sky", "reward": "moon_katana", "mon": 4000,
     "motto": "Above every storm, the moon is still there.",
     "students": [("HIRO", [["chochinbo", 24]]), ("YUKI", [["tsukiusa", 24], ["kamaita", 24]])],
     "team": [["chochinbo", 26], ["ishikoma", 26], ["tsukiusa", 27]],
     "shop": ["herb", "salve", "elixir", "bell", "onigiri", "incense", "mochi", "dragon_do", "scholar_charm"]},
]

# What's on each route, beyond its map.
ROUTE_EXTRAS = {
    "tsurugi": {
        "npcs": [
            _trainer("t2_gen", "RONIN GEN", "ronin", 10, 31, "right", [["chochinbo", 10], ["tsuchimaru", 11]],
                     "RONIN GEN: You walk like a fighter. Show me.", "RONIN GEN: Your spirits trust you. That's rare."),
            _trainer("t2_sai", "WANDERER SAI", "student", 13, 21, "left", [["takosuzume", 11], ["hinoko", 11]],
                     "SAI: Halt! Every traveller on this road owes me a duel.", "SAI: Fine, fine. Off you go."),
            _guardian("g_takosuzume", "takosuzume", 11, 15, 24, "A Blighted TAKOSUZUME is tangled in its own string!"),
            {"id": "t2_kid", "name": "KID", "x": 6, "y": 14, "sprite": "villager", "facing": "right",
             "text": ["KID: MASTER IWAO's spirits are made of rock.", "Water and wind beat earth, my brother says."]},
            {"id": "t2_old", "name": "OLD MAN", "x": 18, "y": 7, "sprite": "elder", "facing": "down",
             "text": ["OLD MAN: Wild spirits wander out of the grass now. You can see them coming.",
                      "Walk into one to fight it, or walk around it."]},
        ],
        "signs": {"9,38": ["NORTH: TSURUGI TOWN", "WEST: KOMORI VILLAGE"]},
        "chests": {"20,26": {"gear": "leather_do"}},
    },
    "hotaru": {
        "npcs": [
            _trainer("t3_ryo", "MONK RYO", "monk", 10, 22, "right", [["toribi", 14], ["chochinbo", 14]],
                     "MONK RYO: The fireflies told me you were coming.", "MONK RYO: Go in peace. And put out your sleeve."),
            _trainer("t3_aki", "RONIN AKI", "ronin", 13, 34, "left", [["hinoko", 15], ["ishikoma", 14]],
                     "RONIN AKI: These woods are mine after dark.", "RONIN AKI: ...Fine. They're yours after dark."),
            {"id": "t3_girl", "name": "LANTERN MAKER", "x": 18, "y": 14, "sprite": "keeper", "facing": "left",
             "text": ["LANTERN MAKER: MASTER ENKA's fire spirits are fast and fierce.",
                      "Water puts them out. Wind only makes them bigger."]},
        ],
        "signs": {"14,38": ["NORTH: HOTARU TOWN", "The firefly wood. Stay on the road."]},
        "chests": {"3,28": {"gear": "lucky_charm"}},
    },
    "kawase": {
        "npcs": [
            _trainer("t4_tomo", "FISHER TOMO", "fisher", 10, 21, "right", [["kappachi", 17], ["namazubo", 17]],
                     "FISHER TOMO: Something big's biting today!", "FISHER TOMO: Guess it was you."),
            _trainer("t4_ken", "RONIN KEN", "ronin", 13, 32, "left", [["toribi", 17], ["takosuzume", 18]],
                     "RONIN KEN: I've been waiting for a real fight.", "RONIN KEN: That was a real fight."),
            {"id": "t4_sailor", "name": "SAILOR", "x": 18, "y": 14, "sprite": "fisher", "facing": "left",
             "text": ["SAILOR: A boy with a black serpent came through here.",
                      "He broke into the dojo and took the shard. Heading north, he was."]},
        ],
        "signs": {"9,38": ["NORTH: KAWASE PORT", "Ferries are closed until the Blight lifts."]},
        "chests": {"18,25": {"gear": "river_do"}},
    },
    "fuuga": {
        "npcs": [
            _trainer("t5_sen", "MONK SEN", "monk", 10, 20, "right", [["kamaita", 20], ["takosuzume", 21]],
                     "MONK SEN: The wind is rough today. So am I.", "MONK SEN: The wind has turned in your favour."),
            _trainer("t5_kaito", "KAITO", "rival", 12, 31, "left", [["kurohebi", 22], ["toribi", 21]],
                     "KAITO: You again? I've got the Blight's power now. Real power!",
                     "KAITO: This isn't over. The last ring is mine!", sight=4, mon=1200),
            {"id": "t5_hiker", "name": "HIKER", "x": 17, "y": 14, "sprite": "ronin", "facing": "left",
             "text": ["HIKER: MASTER HAYATE's spirits hit first and hit fast.",
                      "Earth stands up to wind. Fire burns right through it."]},
        ],
        "signs": {"9,38": ["NORTH: FUUGA PEAK", "Mind the wind on the high meadow."]},
        "chests": {"20,24": {"gear": "scholar_charm"}},
    },
    "tenku": {
        "npcs": [
            _trainer("t6_jin", "RONIN JIN", "ronin", 10, 22, "right", [["kamaita", 23], ["ishikoma", 24]],
                     "RONIN JIN: Only the strong reach the castle.", "RONIN JIN: You're strong. Go on."),
            _trainer("t6_yuki", "STUDENT EMI", "student", 13, 33, "left", [["tsukiusa", 23], ["namazubo", 24]],
                     "EMI: I'm the castle's newest student. Watch this!", "EMI: I'm going to need more practice."),
            _guardian("g_tsukiusa", "tsukiusa", 23, 16, 25, "A Blighted TSUKIUSA thumps the ground in a rage!"),
            {"id": "t6_guard", "name": "CASTLE GUARD", "x": 13, "y": 1, "sprite": "guard", "facing": "down",
             "text": ["CASTLE GUARD: The castle is closed to visitors.",
                      "The Blight came out of the west. From the old Ring Shrine Isle, they say."]},
        ],
        "signs": {"9,38": ["NORTH: TENKU CASTLE", "The road ends at the castle walls."]},
        "chests": {"3,27": {"gear": "dragon_do"}},
    },
}

TOWN_FOLK = {
    "home": {"name": "GRANNY", "sprite": "elder",
             "text": ["GRANNY: Tea? No? Well, sit a while at least.",
                      "Spirits get tired too. The ONSEN brings fallen ones back."]},
}

START_AREA = "komori"


# Side paths off KOMORI. Each guardian waits in its own corner of the woods.
SIDE_AREAS = {
    "komori_ash": {
        "name": "ASH HOLLOW", "wild": "route",
        "map": [
            "TTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTT",
            "TT,,,,TTTTTTT....TTT",
            "TT,,,.,,TTTT......TT",
            "TT,,..,,,..T..,,..TT",
            "TTT...,,,.....,,,.TT",
            "TTT*.T....TT..,,..TT",
            "TT,,.T..,,TT....s..T",
            "TT,,....,,,..=======",
            "TTTT..TT,,,,..TT..TT",
            "TT....TT..,,..TT..TT",
            "TT.C..TTT.....,,..TT",
            "TT*...TTTT..,,,,*.TT",
            "TTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTT",
        ],
        "guardian": ("g_hinoko", "hinoko", 6, 3, 3, "A Blighted HINOKO crackles with purple fire!"),
        "chests": {"3,11": {"item": "herb", "n": 2}},
        "signs": {"16,7": ["ASH HOLLOW", "The leaves here are black and still warm."]},
        "exit": ("19,8", 1, 29, "right"), "enter": (18, 8, "left"),
    },
    "komori_quarry": {
        "name": "MOSSY QUARRY", "wild": "grove",
        "map": [
            "TTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTT",
            "TT....TTTT,,,,TTTTTT",
            "TT.**...TT,,,,,..TTT",
            "TT......TT..,,,...TT",
            "TTTT,,......TT....TT",
            "TTTT,,,,....TT,,..TT",
            "TT..,,,TT.......,.TT",
            "======TTTT..s.,,,,TT",
            "TTT...====..TT,,,.TT",
            "TTT..TT..,,,TT....TT",
            "TT...TT..,,,,..TT.TT",
            "TT.C.....TTTT.....TT",
            "TTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTT",
        ],
        "guardian": ("g_tsuchimaru", "tsuchimaru", 8, 16, 12, "A Blighted TSUCHIMARU stomps the ground!"),
        "chests": {"3,12": {"item": "onigiri", "n": 2}},
        "signs": {"12,8": ["MOSSY QUARRY", "Old cut stone, slowly turning green."]},
        "exit": ("0,8", 22, 17, "left"), "enter": (1, 8, "right"),
    },
    "komori_pond": {
        "name": "KAPPA POND", "wild": "grove",
        "map": [
            "TTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTT",
            "TTT,,,,....TTTTTTTTT",
            "TT,,,...~~~~...,,TTT",
            "TT,,..~~~~~~~...,,TT",
            "TT...~~~~~~~~~...,TT",
            "TT*..~~~~~~~~~.....T",
            "TT...~~~~~~~~~======",
            "TT,,..~~~~~~~..TT.TT",
            "TT,,,..~~~~~..s.T.TT",
            "TTT,,,.......,,,..TT",
            "TTTT.C..TT..,,,,..TT",
            "TTTTTTTTTTTTTTTTTTTT",
            "TTTTTTTTTTTTTTTTTTTT",
        ],
        "guardian": ("g_kappachi", "kappachi", 10, 4, 9, "A Blighted KAPPACHI rises from the pond!"),
        "chests": {"5,11": {"item": "salve", "n": 1}},
        "signs": {"14,9": ["KAPPA POND", "People say a little river spirit lives here."]},
        "exit": ("19,7", 1, 20, "right"), "enter": (18, 7, "left"),
    },
}
SIDE_ENTRANCES = {"0,29": "komori_ash", "23,17": "komori_quarry", "0,20": "komori_pond"}


def _door_warp(area, x, y):
    return {"to": area, "x": x, "y": y, "facing": "up"}


def build_areas():
    areas = {}
    areas["komori"] = {
        "map": MAP, "indoor": False, "regions": REGIONS, "npcs": NPCS, "signs": SIGNS, "doors": DOORS,
        "chests": CHESTS, "roam": [{"wild": "grove", "n": 2}, {"wild": "route", "n": 2}],
        "warps": {"23,47": {"to": "tsurugi", "x": 11, "y": 38, "facing": "up", "need": "kaito_beaten",
                            "block": "GUARD: Not yet! The east road is shut."}},
        "travel": {"x": 11, "y": 52, "name": "KOMORI VILLAGE"},
    }
    for key, aid in SIDE_ENTRANCES.items():
        a = SIDE_AREAS[aid]
        ex, ey, ef = a["enter"]
        areas["komori"]["warps"][key] = {"to": aid, "x": ex, "y": ey, "facing": ef}
        gid, sp, lv, gx, gy, line = a["guardian"]
        wkey, bx, by, bf = a["exit"]
        areas[aid] = {
            "map": a["map"], "indoor": False, "npcs": [_guardian(gid, sp, lv, gx, gy, line)],
            "signs": a["signs"], "doors": {}, "chests": a["chests"],
            "warps": {wkey: {"to": "komori", "x": bx, "y": by, "facing": bf}},
            "regions": [{"name": a["name"], "from": 0, "wild": a["wild"], "music": "route"}],
            "roam": [{"wild": a["wild"], "n": 2}],
        }
    builders = {"tsurugi": maps.tsurugi, "hotaru": maps.hotaru, "kawase": maps.kawase,
                "fuuga": maps.fuuga, "tenku": maps.tenku}
    for i, t in enumerate(TOWNS):
        tid = t["id"]
        rows, doors = builders[tid]()
        prev = TOWNS[i - 1]["id"] if i > 0 else "komori"
        nxt = TOWNS[i + 1]["id"] if i + 1 < len(TOWNS) else None
        warps = {}
        back = {"to": prev, "x": 11, "y": 1, "facing": "down"} if prev != "komori" else \
            {"to": "komori", "x": 22, "y": 47, "facing": "left"}
        warps["11,39"] = back
        warps["12,39"] = back
        if nxt:
            fwd = {"to": nxt, "x": 11, "y": 38, "facing": "up", "need": "crest_" + tid,
                   "block": "GUARD: The north road is for those who hold the " + t["crest"] + "."}
            warps["11,0"] = fwd
            warps["12,0"] = fwd
        ex = ROUTE_EXTRAS[tid]
        npcs = list(ex["npcs"])
        if nxt:
            npcs.append({"id": tid + "_gate", "name": "GUARD", "x": 13, "y": 1, "sprite": "guard", "facing": "down",
                         "text": ["GUARD: Safe travels. The road north is open to you."],
                         "texts": [["!crest_" + tid, ["GUARD: I can't let you north without the " + t["crest"] + ".",
                                                      "Win it at the dojo. " + t["master"] + " is waiting."]]]})
        d = doors
        area_doors = {
            "%d,%d" % d["dojo"]: _door_warp(tid + "_dojo", 5, 12),
            "%d,%d" % d["onsen"]: _door_warp(tid + "_onsen", 5, 7),
            "%d,%d" % d["shop"]: _door_warp(tid + "_shop", 4, 6),
            "%d,%d" % d["home"]: _door_warp(tid + "_home", 3, 4),
        }
        signs = {
            "8,6": [t["name"].split()[0] + " DOJO. " + t["master"] + ".", t["motto"]],
            "15,6": ["SPIRIT ONSEN", "Fallen spirits rest and recover here. Rest, save and travel."],
            "7,13": [t["name"].split()[0] + " SHOP", "Gear, medicine and offerings. We buy too!"],
        }
        signs.update(ex["signs"])
        areas[tid] = {
            "map": rows, "indoor": False, "npcs": npcs, "signs": signs, "doors": area_doors,
            "chests": ex["chests"], "warps": warps, "town": tid,
            "regions": [{"name": t["name"], "from": 0, "wild": "", "music": "town"},
                        {"name": t["route"], "from": 17, "wild": t["wild"], "music": "route"}],
            "roam": [{"wild": t["wild"], "n": 3}],
            "travel": {"x": d["onsen"][0], "y": d["onsen"][1] + 1, "name": t["name"]},
        }

        def out(door):
            return {"to": tid, "x": door[0], "y": door[1] + 1, "facing": "down"}

        # the dojo
        dojo_npcs = []
        for k, (sname, team) in enumerate(t["students"]):
            sx, sy, sf = (2, 8, "right") if k == 0 else (9, 5, "left")
            dojo_npcs.append(_trainer(tid + "_s%d" % k, "STUDENT " + sname, "student", sx, sy, sf, team,
                                      "STUDENT " + sname + ": You want to face the master? Face me first!",
                                      "STUDENT " + sname + ": The master is waiting at the back.", sight=8))
        dojo_npcs.append({"id": tid + "_master", "name": t["master"], "x": 5, "y": 2, "sprite": "master",
                          "facing": "down", "text": [t["master"] + ": " + t["motto"]],
                          "master": {"town": tid, "team": t["team"], "crest": t["crest"], "shard": t["shard"],
                                     "ring": t["ring"], "reward": t["reward"], "mon": t["mon"]}})
        areas[tid + "_dojo"] = {
            "map": maps.dojo(), "indoor": True, "npcs": dojo_npcs, "signs": {}, "doors": {}, "chests": {},
            "warps": {"5,13": out(d["dojo"]), "6,13": out(d["dojo"])},
            "regions": [{"name": t["name"].split()[0] + " DOJO", "from": 0, "wild": "", "music": "dojo"}],
        }
        areas[tid + "_onsen"] = {
            "map": maps.onsen(), "indoor": True, "signs": {}, "doors": {}, "chests": {},
            "npcs": [{"id": tid + "_keeper", "name": "ONSEN KEEPER", "x": 3, "y": 5, "sprite": "keeper",
                      "facing": "down", "text": [], "onsen": True},
                     {"id": tid + "_bather", "name": "BATHER", "x": 8, "y": 6, "sprite": "villager",
                      "facing": "left", "text": ["BATHER: Ahh... Spirits love the warm water too.",
                                                 "The keeper can also send you to any town you've visited."]}],
            "warps": {"5,8": out(d["onsen"]), "6,8": out(d["onsen"])},
            "regions": [{"name": "SPIRIT ONSEN", "from": 0, "wild": "", "music": "town"}],
        }
        areas[tid + "_shop"] = {
            "map": maps.shop(), "indoor": True, "signs": {}, "doors": {}, "chests": {},
            "npcs": [{"id": tid + "_clerk", "name": "CLERK", "x": 2, "y": 2, "sprite": "merchant",
                      "facing": "down", "text": [], "shop": t["shop"]}],
            "warps": {"4,7": out(d["shop"]), "5,7": out(d["shop"])},
            "regions": [{"name": t["name"].split()[0] + " SHOP", "from": 0, "wild": "", "music": "town"}],
        }
        folk = TOWN_FOLK["home"]
        areas[tid + "_home"] = {
            "map": maps.home(), "indoor": True, "signs": {}, "doors": {}, "chests": {},
            "npcs": [{"id": tid + "_granny", "name": folk["name"], "x": 4, "y": 2, "sprite": folk["sprite"],
                      "facing": "down", "text": folk["text"]}],
            "warps": {"3,5": out(d["home"]), "4,5": out(d["home"])},
            "regions": [{"name": "HOUSE", "from": 0, "wild": "", "music": "town"}],
        }
    return areas


AREAS = build_areas()
