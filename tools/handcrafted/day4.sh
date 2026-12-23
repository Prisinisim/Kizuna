#!/bin/bash
# day4.sh out WxH area:x:y:dir  -> the four hours
o=$1; s=$2; shift 2; v=(); for a in "$@"; do for h in ${HH:-7.0 12.5 17.4 22.5}; do v+=("$a:g.day.set_hour($h)"); done; done
P=4 bash ~/w/k2/go.sh $o $s "${v[@]}"
