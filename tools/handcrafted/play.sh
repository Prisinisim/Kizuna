#!/bin/bash
# play.sh steps.json [home]
mkdir -p ${2:-/tmp/khome}
cd ${PJ:-/root/w/k2/proj}; HOME=${2:-/tmp/khome} xvfb-run -a -s "-screen 0 2000x1400x24" timeout ${TO:-100} /root/w/gd/Godot_v4.3-stable_linux.x86_64 --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps ${FPS:-20} --resolution 400x400 res://tool/play.tscn -- $1 2>&1 | grep -iE "error|warn|at:|print" | grep -v "V-Sync\|vsync" | awk '!s[$0]++' | head -${4:-30}
