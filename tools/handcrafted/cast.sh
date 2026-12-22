#!/bin/bash
# cast.sh names... : build, pack, picture sheet /tmp/cast.png
cd ~/w/k2/gen; export J=1; [ -z "$NB" ] && { echo $@ | tr ' ' '\n' | xargs -P4 -n${N:-2} python3 ${F:-cast.py} 2>&1 | grep -iE "error|SKIP|line" ; ../pack.sh $@; }
python3 - $@ <<'P'
import json,sys
n=sys.argv[1:]; c=5; r=(len(n)+c-1)//c; open('/tmp/crows','w').write(str(r))
for q in range(r):
    g=n[q*c:q*c+c]; json.dump(dict(w=1600,h=660,flen=.05,shells=14,objs=[dict(m=m,p=[(i-2)*.72,0,0],yaw=-6*(i-2)+(14 if i%2 else -14)) for i,m in enumerate(g)],views=[dict(eye=[0,1.0,7],at=[0,.80,0],fov=13.2)]),open(f'/tmp/c{q}.json','w'))
P
R=$(cat /tmp/crows); for r in $(seq 0 $((R-1))); do ../shot.sh /tmp/c$r.json /tmp/c$r.png & done; wait
python3 -c "
from PIL import Image
R=$R; o=Image.new('RGB',(1600,660*R))
for r in range(R): o.paste(Image.open(f'/tmp/c{r}.png').convert('RGB'),(0,660*r))
o.save('/tmp/cast.png')"
