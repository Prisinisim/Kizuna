#!/bin/bash
# tcast.sh spirits... : build tale pieces and picture each spirit in its three forms -> /tmp/tcast.png
cd ~/w/k2/gen; [ -z "$NB" ] && { echo $@ | tr ' ' '\n' | xargs -P4 -n1 python3 tales.py 2>&1 | grep -iE "error|SKIP|line|Trace" ; }
python3 - $@ <<'P'
import json,sys
n=sys.argv[1:]
T=dict(guardian=[.93,.97,1.1],wildfire=[1.12,.86,.80],trickster=[1,1,1])
for q,m in enumerate(n):
    o=[]
    for i,k in enumerate(('',)+tuple(T)):
        for yaw,dx in((22,0),(160,2.6*1.0)):
            p=[(i-1.5)*.78+(0 if dx==0 else 3.12),0,0]; o.append(dict(m=m,p=p,yaw=yaw))
            if k: o.append(dict(m=f'w_{m}_{k}',p=p,yaw=yaw))
    json.dump(dict(w=1600,h=420,flen=.05,shells=12,objs=o,views=[dict(eye=[1.56,1.0,12],at=[1.56,.62,0],fov=7.8)]),open(f'/tmp/tc{q}.json','w'))
P
i=0; for m in $@; do ../shot.sh /tmp/tc$i.json /tmp/tc$i.png & i=$((i+1)); [ $((i%4)) = 0 ] && wait; done; wait
python3 -c "
from PIL import Image
n=$#; o=Image.new('RGB',(1600,420*n))
for r in range(n): o.paste(Image.open(f'/tmp/tc{r}.png').convert('RGB'),(0,420*r))
o.save('/tmp/tcast.png')"
