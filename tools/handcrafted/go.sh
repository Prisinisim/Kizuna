#!/bin/bash
# import, stop on an error, then shoot: go.sh out.png WxH views...
cd ~/w/k2; e=$(bash imp.sh); [ -n "$e" ] && { echo "$e"; exit 1; }
timeout 80 python3 /tmp/shots.py "$@" 2>&1 | grep -v "ObjectDB\|cleanup" | tail -${TL:-12}
