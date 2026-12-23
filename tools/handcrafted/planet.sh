#!/bin/bash
mkdir -p /tmp/khome
cd ~/w/k2/proj; HOME=/tmp/khome xvfb-run -a timeout 110 /root/w/gd/Godot_v4.3-stable_linux.x86_64 --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 200x200 res://tool/planet.tscn -- "$@" 2>&1 | grep -iE "error|at:|print" | head -20
