"""Builds Kizuna's art sheets and game data for the Godot project.

Run from anywhere:  python3 tools/build.py
Writes godot/assets/*.png and godot/data.gd, plus tools/preview.png to check by eye.
"""
import json
import os
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import art  # noqa: E402
import art_hd  # noqa: E402
import art_3d  # noqa: E402
import data  # noqa: E402

ROOT = os.path.dirname(HERE)
GODOT = os.path.join(ROOT, "godot")


def strip(images, w, h):
    img = Image.new("RGBA", (w * len(images), h), (0, 0, 0, 0))
    for i, im in enumerate(images):
        if im.size != (w, h):
            raise SystemExit(f"image {i} is {im.size}, expected {(w, h)}")
        img.alpha_composite(im, (i * w, 0))
    return img


def check_map(name, m):
    w = len(m[0])
    for i, row in enumerate(m):
        if len(row) != w:
            raise SystemExit(f"{name} row {i}: {len(row)} wide, expected {w}")
        bad = set(row) - set(data.MAP_KEY)
        if bad:
            raise SystemExit(f"{name} row {i}: unknown tiles {bad}")


def find_houses(m):
    houses = []
    for y, row in enumerate(m):
        for x, ch in enumerate(row):
            if ch == "D":
                x0 = x
                while x0 > 0 and row[x0 - 1] in "#D":
                    x0 -= 1
                x1 = x
                while x1 < len(row) - 1 and row[x1 + 1] in "#D":
                    x1 += 1
                y0 = y
                while y0 > 0 and m[y0 - 1][x] in "^R":
                    y0 -= 1
                houses.append({"x0": x0, "x1": x1, "y0": y0, "y1": y, "door": x})
    return houses


def game_data(tile_gfx):
    tile_id = {name: i for i, name in enumerate(data.TILE_ORDER)}
    areas = {}
    for name, a in data.AREAS.items():
        check_map(name, a["map"])
        b = dict(a)
        b["map"] = [[tile_id[data.MAP_KEY[c]] for c in row] for row in a["map"]]
        b["w"] = len(a["map"][0])
        b["h"] = len(a["map"])
        b["houses"] = [] if a["indoor"] else find_houses(a["map"])
        areas[name] = b
    return {
        "areas": areas,
        "start_area": data.START_AREA,
        "towns": data.TOWNS,
        "kaito_final": data.KAITO_FINAL,
        "boss": data.BOSS,
        "gear_price": data.GEAR_PRICE,
        "slots": data.SLOTS,
        "start_mon": data.START_MON,
        "tiles": data.TILE_ORDER,
        "tile_gfx": tile_gfx,
        "solid": [tile_id[t] for t in data.SOLID],
        "start": data.START,
        "intro_start": data.INTRO_START,
        "field": data.FIELD,
        "people": art_hd.PEOPLE_ORDER,
        "frames": art_hd.FRAMES,
        "spirit_order": list(art_hd.SPIRITS),
        "font": art.FONT_ORDER,
        "rings": data.RINGS,
        "chart": data.CHART,
        "moves": data.MOVES,
        "spirits": data.SPIRITS,
        "partner": data.PARTNER,
        "partner_level": data.PARTNER_LEVEL,
        "wild": data.WILD,
        "encounter_chance": data.ENCOUNTER_CHANCE,
        "befriend_chance": data.BEFRIEND_CHANCE,
        "kaito_team": data.KAITO_TEAM,
        "samurai": data.SAMURAI,
        "aim_at_you": data.AIM_AT_YOU,
        "gift_items": data.GIFT_ITEMS,
        "gear": data.GEAR,
        "items": data.ITEMS,
        "start_items": data.START_ITEMS,
    }


def main():
    tiles = art_hd.build_tiles()
    tile_names = [n for n, _ in tiles]
    tile_img = strip([im for _, im in tiles], 16, 16)
    people = [art_hd.person(w, f) for w in art_hd.PEOPLE_ORDER for f in art_hd.FRAMES]
    sprite_img = strip(people, 16, 16)
    spirit_img = strip([fn() for fn in art_hd.SPIRITS.values()], 40, 40)
    font = art_hd.font_sheet()
    title = art_hd.title_scene()
    battle = art_hd.battle_scene()
    samurai = art_hd.samurai_back()
    gd = game_data(tile_names)
    props_img, props_rects = art_3d.pack(art_3d.build_props())
    gd["props"] = props_rects

    out = os.path.join(GODOT, "assets")
    os.makedirs(out, exist_ok=True)
    tile_img.save(os.path.join(out, "tiles.png"))
    sprite_img.save(os.path.join(out, "sprites.png"))
    spirit_img.save(os.path.join(out, "spirits.png"))
    font.save(os.path.join(out, "font.png"))
    title.save(os.path.join(out, "title.png"))
    battle.save(os.path.join(out, "battle.png"))
    samurai.save(os.path.join(out, "samurai.png"))
    props_img.save(os.path.join(out, "props.png"))
    art_3d.house_side(3).save(os.path.join(out, "house_side.png"))
    art_3d.house_gable(3).save(os.path.join(out, "house_gable.png"))
    art_3d.roof(4, 3).save(os.path.join(out, "house_roof.png"))
    # one front per house, door position measured from the map
    for f in os.listdir(out):
        if f.startswith("house_front") and (f.endswith(".png") or f.endswith(".png.import")):
            os.remove(os.path.join(out, f))
    for name, a in gd["areas"].items():
        for i, hz in enumerate(a["houses"]):
            art_3d.house_front(hz["x1"] - hz["x0"] + 1, hz["door"] - hz["x0"]).save(
                os.path.join(out, f"house_front_{name}_{i}.png"))
    with open(os.path.join(GODOT, "data.gd"), "w") as f:
        f.write("# Generated by tools/build.py from tools/data.py. Edit that file, not this one.\n")
        f.write("extends RefCounted\n\nconst DATA = ")
        f.write(json.dumps(gd, indent=1))
        f.write("\n")

    prev = Image.new("RGBA", (400, 200), (60, 60, 60, 255))
    prev.alpha_composite(tile_img.crop((0, 0, min(400, tile_img.width), 16)), (0, 0))
    prev.alpha_composite(sprite_img.crop((0, 0, min(400, sprite_img.width), 16)), (0, 20))
    prev.alpha_composite(spirit_img, (0, 40))
    prev.alpha_composite(font, (0, 84))
    prev = prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST)
    prev.save(os.path.join(HERE, "preview.png"))
    print("built", len(tile_names), "tiles,", len(people), "sprite frames,", len(gd["areas"]), "areas")


if __name__ == "__main__":
    main()
