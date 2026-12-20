# Kizuna: Spirit Samurai

© 2026 Prisinisim. All rights reserved.

A handheld-style monster RPG made in Godot 4.3, with a DS-style 3D world to walk around in. Bond with yokai spirits, follow the five rings, and duel your rival KAITO.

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

The game saves when you pray at the shrine.

## Credits

Game design, art, music and code: Prisinisim
