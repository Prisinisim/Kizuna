#!/bin/bash
cd ~/w/k2/proj; timeout 110 ~/w/gd/Godot_v4.3-stable_linux.x86_64 --headless --path . -s res://tool/pack.gd -- "$@" 2>&1 | grep -iE "error|packed|at:" | head
