# Kizuna: Spirit Samurai

© 2026 Prisinisim. All rights reserved.

A handheld-style spirit RPG made in Godot 4.3, with a DS-style 3D world to walk around in.

The night the village shrine burns, a purple Blight starts turning spirits wild. You are a young samurai with a fox spirit, KOHAKU, and you set out to win back the five ring shards before your rival KAITO does.

## What makes it different

- **You fight too.** Your samurai stands beside your spirit. Foes pick a target each turn, and you choose STRIKE, GUARD or COUNTER. If you fall, the battle is lost.
- **Bond and Kizuna Strike.** Hits and good calls fill a BOND bar in battle. When it's full, you and your spirit land a KIZUNA STRIKE together.
- **Bond levels.** Each spirit also has a lasting BOND level (up to 10). It grows when you win fights together and when you share food from your BAG, and food a spirit likes counts double. Every level raises that spirit's stats by 3% and starts its BOND bar partly full.
- **Spirit tools.** Each ring opens the world: fire burns brambles, earth moves boulders, water raises stepping stones, wind blows away mist. Hidden chests wait behind them.
- **Befriend, don't catch.** Calm a wild spirit, then offer it food. The one it likes always works.
- **Guardians.** Blighted guardian spirits block each area. Free them and they join you.
- **Five towns, five dojos.** Komori, Tsurugi, Hotaru, Kawase, Fuuga and Tenku. Beat each dojo master for a crest and a ring shard, then face the Blight at the Komori shrine.
- **Spirits you can see.** Wild spirits wander the tall grass. Walk into one to battle it. Until the Blight is gone they only calm down and run off; after the story they can be befriended.
- **Shops and gear.** Buy and sell medicine, offerings and gear in town shops. Equip a blade, armor and a charm from the GEAR menu.
- **Spirit onsen.** Every town has a hot spring that restores fallen spirits, keeps your SPIRIT BOX and lets you travel to towns you've visited.

## Play in a browser

Play it at https://prisinisim.github.io/Kizuna/

The top folder of this repository is the finished browser build (index.html, index.js, index.wasm, index.pck and the icons), served by GitHub Pages from `main` and `/ (root)`. The build is single-threaded, so it works on GitHub Pages with no extra settings.

## Open and change the game

1. Install Godot 4.3 (standard version) and its export templates.
2. In Godot, choose Import and pick `godot/project.godot`.
3. Press F5 to play.
4. To make a new browser build: Project > Export > Web > Export Project, saving to `index.html` in the top folder of this repository.

The art, map and game data are made by the scripts in `tools/`. After changing `tools/data.py` or `tools/art_hd.py`, run `python3 tools/build.py` to rebuild `godot/assets/` and `godot/data.gd`.

## Controls

| Action | Touch | Keyboard |
| --- | --- | --- |
| Move | D-pad | Arrow keys or WASD |
| Talk, confirm | A | Z, Space or J |
| Cancel, run | B | X, Backspace or K |
| Menu | START | Enter or Esc |
| Fast text on or off | SELECT | Shift or Tab |

The game saves when you pray at a shrine, rest at an onsen, or choose SAVE in the menu. Music and sound volume are in OPTIONS, on the title screen and in the menu. Saves from chapter 1 carry over.

## Credits

Game design, art, music and code: Prisinisim
