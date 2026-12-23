#!/bin/bash
# bot.sh style w h outdir every max seed [home]
mkdir -p $4 ${8:-/tmp/hbot_$1}; rm -f ${8:-/tmp/hbot_$1}/.local/share/godot/app_userdata/Kizuna/*.json
cd ${PJ:-/root/w/k2/proj}; HOME=${8:-/tmp/hbot_$1} xvfb-run -a -s "-screen 0 2000x1400x24" timeout ${TO:-3000} /root/w/gd/Godot_v4.3-stable_linux.x86_64 --path . --rendering-driver opengl3 --audio-driver Dummy --fixed-fps ${FPS:-15} --resolution 400x400 res://tool/bot.tscn -- $1 $2 $3 $4 $5 $6 $7 2>&1 | grep --line-buffered -iE "error|warn|at:|print" | grep --line-buffered -v "V-Sync\|vsync" > $4/log.txt
