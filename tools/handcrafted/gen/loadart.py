# the loading screen's pictures: python3 gen/loadart.py  (from /tmp/ld, made by planet.sh) -> loadart/*.webp
import os
import numpy as np
from PIL import Image
H=os.path.expanduser('~/w/k2/'); S='/tmp/ld/'; O=H+'loadart/'
p=Image.open(S+'planet.png'); p.resize((1500,1500),1).save(O+'world.webp',quality=80,method=6,alpha_quality=85)
def cut(c):   # a thin paper edge, so the walkers stand out from whatever passes behind them
    s=c.width; r=s*.013; a=np.asarray(c).astype(float); al=a[...,3]/255; m=int(r)+2; e=np.zeros_like(al); q=np.pad(al,m)
    for dy in range(-m,m+1):
        for dx in range(-m,m+1):
            k=min(1,max(0,r+.5-(dx*dx+dy*dy)**.5))
            if k: e=np.maximum(e,k*q[m+dy:m+dy+s,m+dx:m+dx+s])
    o=np.zeros_like(a); out=al+e*(1-al); o[...,3]=out*255; o[...,:3]=(a[...,:3]*al[...,None]+np.array([255,249,234])*(e*(1-al))[...,None])/np.maximum(out,1e-4)[...,None]; return Image.fromarray(o.clip(0,255).astype('u1'))
for n,s in dict(player=288,kohaku=240,hinoko=240,takosuzume=208,tsuchimaru=208,kappachi=208,tsukiusa=208,chochinbo=208).items():
    a=Image.open(S+n+'.png').convert('RGBA'); f=a.height; k=a.width//f; o=Image.new('RGBA',(s*k,s)); b=0
    for i in range(k): c=a.crop((i*f,0,i*f+f,f)); q=c.getbbox(); b=max(b,q[3]); o.paste(cut(c.resize((s,s),1)),(i*s,0))
    o.save(O+'w_'+n+'.webp',quality=82,method=6,alpha_quality=85); print(n,k,'feet at',round(b/f,3),a.getbbox(),os.path.getsize(O+'w_'+n+'.webp'))
print('all',sum(os.path.getsize(O+f) for f in os.listdir(O)))
