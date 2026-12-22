#!/bin/bash
# shot.sh spec.json out.png
cd ~/w/k2/proj; xvfb-run -a -s "-screen 0 640x480x24" timeout ${TO:-60} ~/w/gd/Godot_v4.3-stable_linux.x86_64 --path . --rendering-driver opengl3 --audio-driver Dummy res://tool/stage.tscn -- $1 $2 2>&1 | grep -iE "error|warn|at:|print" | grep -v "V-Sync\|vsync" | head -${4:-12}
