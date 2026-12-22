#!/bin/bash
cd ~/w/k2/proj; timeout 110 ~/w/gd/Godot_v4.3-stable_linux.x86_64 --headless --path . --import 2>&1 | grep -E "ERROR|at: |WARN" | grep -v "Failed to load\|gdscript.cpp" | awk '!s[$0]++' | head -${1:-30}
