# portraits for the menus: python3 faces.py  (renders at 4x4 and packs art/faces.png + faces.json)
import json,os,math,subprocess
from PIL import Image
H=os.path.expanduser('~/w/k2/')
C=dict(player=(1.19,.47),kohaku=(.76,.37),hinoko=(.70,.40),kappachi=(.58,.28),tsuchimaru=(.56,.30),takosuzume=(.58,.43),chochinbo=(.47,.52),kurohebi=(1.70,.47),ishikoma=(.64,.30),toribi=(.44,.46),namazubo=(.38,.50),kamaita=(.66,.34),tsukiusa=(.64,.38),magatsu=(1.52,.70),naobi=(1.52,.70))
o=[];v=[]
for i,(n,(y,h)) in enumerate(C.items()):
    x=i*30.; o.append(dict(m='kohaku_sit' if n=='kohaku' else n,p=[x,0,0],yaw=20)); d=h*1.04/math.tan(math.radians(9)); v.append(dict(eye=[x,y+d*.16,d],at=[x,y,0],fov=18))
json.dump(dict(w=512,h=512,look='day',alpha=True,shells=18,objs=o,views=v),open('/tmp/f.json','w'))
print(subprocess.run([H+'shot.sh','/tmp/f.json','/tmp/f.png'],capture_output=True,text=True).stdout[-600:])
im=Image.open('/tmp/f.png'); A=Image.new('RGBA',(1024,1024)); at={}
for i,n in enumerate(C): A.paste(im.crop((i*512,0,i*512+512,512)).resize((256,256),Image.LANCZOS),(i%4*256,i//4*256)); at[n]=[i%4,i//4]
A.save(H+'proj/art/faces.png',optimize=True); json.dump(at,open(H+'proj/art/faces.json','w')); import numpy as np
y,x=np.mgrid[0:1024,0:1024]; Y=y%256+.5-128; X=x%256+.5-128; m=np.clip(126-np.hypot(X,np.maximum(Y,0)),0,1); a=np.asarray(A).copy(); a[...,3]=(a[...,3]*m).astype('u1'); A=Image.fromarray(a); A.save(H+'proj/art/faces.png',optimize=True); B=Image.new('RGB',(1024,1024),(246,236,214)); B.paste(A,(0,0),A); B.save('/tmp/faces.png')
# the same portraits for spirits whose tale has taken shape -> art/tfaces.webp (6x6 of 192) + tfaces.json
F=[(n,f) for n in C if n not in('player','kurohebi','magatsu','naobi') for f in('guardian','wildfire','trickster')]
def part(k):
    o=[];v=[]
    for i,(n,f) in enumerate(F[k::3]):
        y,h=C[n]; y,h=(.70,.42) if n=='kohaku' else (y+.03,h*1.06); x=i*30.
        o+=[dict(m=n,p=[x,0,0],yaw=20),dict(m=f'w_{n}_{f}',p=[x,0,0],yaw=20)]; d=h*1.04/math.tan(math.radians(9)); v.append(dict(eye=[x,y+d*.16,d],at=[x,y,0],fov=18))
    json.dump(dict(w=384,h=384,look='day',alpha=True,shells=18,objs=o,views=v),open(f'/tmp/tf{k}.json','w')); return subprocess.Popen([H+'shot.sh',f'/tmp/tf{k}.json',f'/tmp/tf{k}.png'],stdout=subprocess.DEVNULL)
for p in [part(k) for k in range(3)]: p.wait()
A=Image.new('RGBA',(1152,1152)); at={}; ims=[Image.open(f'/tmp/tf{k}.png') for k in range(3)]
for q,(n,f) in enumerate(F): j=q//3; A.paste(ims[q%3].crop((j*384,0,j*384+384,384)).resize((192,192),Image.LANCZOS),(q%6*192,q//6*192)); at[n+'_'+f]=[q%6,q//6]
y,x=np.mgrid[0:1152,0:1152]; Y=y%192+.5-96; X=x%192+.5-96; m=np.clip(94-np.hypot(X,np.maximum(Y,0)),0,1); a=np.asarray(A).copy(); a[...,3]=(a[...,3]*m).astype('u1'); A=Image.fromarray(a); A.save(H+'proj/art/tfaces.webp',quality=90,method=6); json.dump(at,open(H+'proj/art/tfaces.json','w')); B=Image.new('RGB',A.size,(246,236,214)); B.paste(A,(0,0),A); B.save('/tmp/tfaces.png')
