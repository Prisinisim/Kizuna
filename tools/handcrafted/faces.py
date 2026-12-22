# portraits for the menus: python3 faces.py  (renders at 4x4 and packs art/faces.png + faces.json)
import json,os,math,subprocess
from PIL import Image
H=os.path.expanduser('~/w/k2/')
C=dict(player=(1.19,.47),kohaku=(.76,.37),hinoko=(.68,.47),kappachi=(.58,.28),tsuchimaru=(.56,.30),takosuzume=(.58,.43),chochinbo=(.47,.52),kurohebi=(1.70,.47),ishikoma=(.64,.30),toribi=(.44,.46),namazubo=(.38,.50),kamaita=(.66,.34),tsukiusa=(.64,.38),magatsu=(1.52,.70))
o=[];v=[]
for i,(n,(y,h)) in enumerate(C.items()):
    x=i*30.; o.append(dict(m='kohaku_sit' if n=='kohaku' else n,p=[x,0,0],yaw=20)); d=h*1.04/math.tan(math.radians(9)); v.append(dict(eye=[x,y+d*.16,d],at=[x,y,0],fov=18))
json.dump(dict(w=512,h=512,look='day',alpha=True,shells=18,objs=o,views=v),open('/tmp/f.json','w'))
print(subprocess.run([H+'shot.sh','/tmp/f.json','/tmp/f.png'],capture_output=True,text=True).stdout[-600:])
im=Image.open('/tmp/f.png'); A=Image.new('RGBA',(1024,1024)); at={}
for i,n in enumerate(C): A.paste(im.crop((i*512,0,i*512+512,512)).resize((256,256),Image.LANCZOS),(i%4*256,i//4*256)); at[n]=[i%4,i//4]
A.save(H+'proj/art/faces.png',optimize=True); json.dump(at,open(H+'proj/art/faces.json','w')); import numpy as np
y,x=np.mgrid[0:1024,0:1024]; Y=y%256+.5-128; X=x%256+.5-128; m=np.clip(126-np.hypot(X,np.maximum(Y,0)),0,1); a=np.asarray(A).copy(); a[...,3]=(a[...,3]*m).astype('u1'); A=Image.fromarray(a); A.save(H+'proj/art/faces.png',optimize=True); B=Image.new('RGB',(1024,1024),(246,236,214)); B.paste(A,(0,0),A); B.save('/tmp/faces.png')
