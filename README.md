# Kizuna: Spirits of Komori

© 2026 Prisinisim. All rights reserved.

A spirit RPG made in Godot 4.3, set in a handcrafted 3D world of clay, paper and painted wood. Play it on a phone by touch, or on a computer with keyboard and mouse.

The night the village shrine burns, a purple Blight starts turning spirits wild. You are a young samurai with a fox spirit, KOHAKU, and you set out to win back the five ring shards before your rival KAITO does.

It opens on one calm day beside your best friend, before everything changes.

## What makes it different

- **Make yourself.** Choose a face, hair, eyes, clothes and more before you begin, and change them later.
- **You fight too.** Your samurai stands beside your spirit. Foes pick a target each turn, and you choose STRIKE, GUARD or COUNTER. If you fall, the battle is lost.
- **Bond and Kizuna Strike.** Hits and good calls fill a BOND bar in battle. When it's full, you and your spirit land a KIZUNA STRIKE together.
- **Bond levels.** Each spirit also has a lasting BOND level (up to 10). It grows when you win fights together and when you share food from your BAG, and food a spirit likes counts double. Every level raises that spirit's stats by 3% and starts its BOND bar partly full.
- **Spirit tools.** Each ring opens the world: fire burns brambles, earth moves boulders, water raises stepping stones, wind blows away mist. Hidden chests wait behind them.
- **Befriend, don't catch.** Calm a wild spirit, then offer it food. The one it likes always works.
- **Guardians.** Blighted guardian spirits block each area. Free them and they join you.
- **Five towns, five dojos.** Komori, Tsurugi, Hotaru, Kawase, Fuuga and Tenku. Beat each dojo master for a crest and a ring shard, then face the Blight at the Komori shrine.
- **Spirits you can see.** Wild spirits wander the tall grass. Walk into one to battle it. Until the Blight is gone they only calm down and run off; after the story they can be befriended.
- **Paired blades.** Any two spirits that trust you can forge a sword that only that pair makes. Boss spirits make legendary pairs with strikes of their own.
- **Living tales.** How you fight beside a spirit shapes the form it grows into.
- **Spirit masks.** Spirits that trust you deeply carve you a mask of their face. Swim, glide, or see hidden trails. Press F, or tap the mask button.
- **Shops and gear.** Buy and sell medicine, offerings and gear in town shops. Equip a blade, armor and a charm from the GEAR menu.
- **Spirit onsen.** Every town has a hot spring that restores fallen spirits, keeps your SPIRIT BOX and lets you travel to towns you've visited.

## Play in a browser

Play it at https://prisinisim.github.io/Kizuna/

The top folder of this repository is the finished browser build (index.html, index.js, index.wasm, index.pck and the icons), served by GitHub Pages from `main` and `/ (root)`. The build is single-threaded, so it works on GitHub Pages with no extra settings. The game comes in two parts: `index.pck` holds the title, the character maker and the calm opening, and `rest.pck` holds the rest of the world and loads while you play. The first part, with the engine, is about 26 MB to download, and the rest is about 18 MB more. The songs in `music/` load one at a time, when they are needed.

The earlier pixel-art version is kept on the `pixel-version` branch.

## Open and change the game

1. Install Godot 4.3 (standard version) and its export templates.
2. In Godot, choose Import and pick `godot/project.godot`.
3. Press F5 to play.
4. To make a new browser build, export the whole game to `full.pck` in the top folder: `godot --headless --path godot --export-pack Web ../full.pck`. Then run `python3 tools/page.py`, which splits it into `index.pck` and `rest.pck`, copies the songs, and rebuilds `index.html` with the new sizes. `index.html` is our own loading screen (made from `tools/handcrafted/page.html`), so don't export over it.

The game data in `godot/data.gd` is made by the scripts in `tools/` (`tools/data.py`, `tools/maps.py`, `tools/build.py`). The sculpted characters, spirits, towns and painted buttons are made by the scripts in `tools/handcrafted/`, and the music and sounds by the ones in `tools/handcrafted/sound/`.

## Controls

| Action | Touch | Mouse | Keyboard |
| --- | --- | --- | --- |
| Move | Drag anywhere, or tap a spot | Click a spot | Arrow keys or WASD |
| Run | Drag further | | Hold Shift |
| Talk, confirm | Tap it | Click it | Z, Space or J |
| Back | Back button | Right click | X, Backspace or K |
| Menu | Menu button | Menu button | Enter or Esc |
| Bag | Bag button | Bag button | B or I |
| Moves in a fight | Tap a card | Click a card | 1 to 4, or arrows and Z |

The game saves by itself as you play, and when you pray at a shrine, rest at an onsen, or choose SAVE in the menu. You can keep three journeys side by side. A save lives in the browser it was made in, so OPTIONS can also make a backup code, a line of text that brings a journey back on any device. Music and sound volume are in OPTIONS, on the title screen and in the menu.

## On a phone's home screen

On a phone, the title screen and OPTIONS offer **Add to home screen**. The game then opens from its own icon and fills the screen, with no browser bars. Its name and icons are in `manifest.webmanifest`. On iPhone the home screen copy keeps its own saves, so bring a journey over with a backup code.

## Privacy

Journeys stay on the player's device. If the return counter is switched on, the game adds one to a day's total when someone first plays, and again if they come back the next day or within a week. It sends no name, no ID and nothing about the player or their device. Players can switch it off in OPTIONS, under Privacy, and browsers that ask sites not to track are left out. How to switch it on and read it: `tools/counter/README.md`.

## Credits

Game design, art, music and code: Prisinisim
