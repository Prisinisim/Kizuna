# app icon, touch icon and loading picture
import json,math,subprocess,os
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
H=os.path.expanduser('~/w/k2/')
y,h=.72,.40; d=h*1.04/math.tan(math.radians(9))
json.dump(dict(w=1024,h=1024,look='day',alpha=True,shells=24,objs=[dict(m='kohaku_sit',p=[0,0,0],yaw=14)],views=[dict(eye=[0,y+d*.12,d],at=[0,y,0],fov=18)]),open('/tmp/ic.json','w'))
print(subprocess.run([H+'shot.sh','/tmp/ic.json','/tmp/ic.png'],capture_output=True,text=True).stdout[-300:])
f=Image.open('/tmp/ic.png').convert('RGBA').crop((0,0,1024,1024))
yy,xx=np.mgrid[0:1024,0:1024]/1024.
t=np.clip(yy*1.1,0,1)[...,None]
bg=(1-t)*np.array([70,142,214])+t*np.array([186,224,242])
r=np.hypot(xx-.5,yy-.47); s=np.clip((.405-r)*180,0,1)[...,None]
sun=np.array([222,58,38])*(1-.25*yy[...,None])+np.array([255,150,90])*.22*(1-yy[...,None])
bg=bg*(1-s)+np.clip(sun,0,255)*s
im=Image.fromarray(np.clip(bg,0,255).astype('u1')).convert('RGBA')
f=f.resize((980,980),Image.LANCZOS); lay=Image.new('RGBA',(1024,1024)); lay.paste(f,(22,96),f)
sh=Image.new('RGBA',(1024,1024),(40,10,20,0)); sh.putalpha(lay.getchannel('A').filter(ImageFilter.GaussianBlur(22)).point(lambda v:int(v*.4)))
im.alpha_composite(sh,(0,16)); im.alpha_composite(lay)
im=im.convert('RGB'); im.save(H+'icon-1024.png'); im.resize((192,192),Image.LANCZOS).save(H+'proj/icon.png')
