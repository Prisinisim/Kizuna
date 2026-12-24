# small pictures of every face, hair, outfit and extra for the character maker -> art/look.webp (8 across, 160 each)
import json,os,math,subprocess
from PIL import Image
H=os.path.expanduser('~/w/k2/'); D=dict(skin='peach',face='bright',eyes='amber',hair='short',tone='bark',outfit='samurai',cloth='indigo',sash='red',wear='',mark='')
L=[]
for f in 'bright gentle cheery graceful sharp sleepy'.split(): L.append((dict(face=f),'face'))
for h in 'ponytail short spiky swept curls bob long twin braid buns knot'.split(): L.append((dict(hair=h),'hair'))
for o in 'samurai kimono traveler festival armor'.split(): L.append((dict(outfit=o),'body'))
for w in 'headband flower glasses scarf earrings'.split(): L.append((dict(wear=w,hair='bob' if w!='earrings' else 'knot'),w))
for m in 'freckles plaster scar fox'.split(): L.append((dict(mark=m),'face'))
V=dict(face=(1.03,.27,8),hair=(1.15,.52,24),body=(.44,.47,14),headband=(1.17,.42,16),flower=(1.22,.40,30),glasses=(1.07,.32,8),scarf=(.93,.38,14),earrings=(1.02,.30,34))
def part(k):
    objs=[];vs=[]
    for i,(l,v) in enumerate(L[k::4]):
        q={**D,**l}; x=i*30.; y,h,yaw=V[v]
        P=['o_'+q['outfit'],'f_'+q['face'],'h_'+q['hair']]
        if q['wear']: P.append('x_'+q['wear']+('_'+q['hair'] if q['wear'] in('headband','flower') else ''))
        if q['mark']: P.append('mk_%s_%s'%(q['mark'],q['face']))
        for p in P: objs.append(dict(m=p,p=[x,0,0],yaw=yaw,look=q))
        d=h*1.04/math.tan(math.radians(9)); vs.append(dict(eye=[x,y+d*.14,d],at=[x,y,0],fov=18))
    json.dump(dict(w=320,h=320,look='day',alpha=True,objs=objs,views=vs),open(f'/tmp/li{k}.json','w'))
    return subprocess.Popen([H+'shot.sh',f'/tmp/li{k}.json',f'/tmp/li{k}.png'])
for p in [part(k) for k in range(4)]: p.wait()
R=4; A=Image.new('RGBA',(1280,160*R)); ims=[Image.open(f'/tmp/li{k}.png') for k in range(4)]
for i in range(len(L)): j=i//4; A.paste(ims[i%4].crop((j*320,0,j*320+320,320)).resize((160,160),Image.LANCZOS),(i%8*160,i//8*160))
A.save(H+'proj/art/look.webp',quality=90,method=6); B=Image.new('RGB',A.size,(246,236,214)); B.paste(A,(0,0),A); B.save('/tmp/look.png'); print(len(L),os.path.getsize(H+'proj/art/look.webp'))
m=Image.new('L',(2048,2048)); from PIL import ImageDraw; d=ImageDraw.Draw(m); d.ellipse((16,16,2031,2031),fill=255); d.rectangle((0,0,2048,1024),fill=255); d.rectangle((0,0,15,2048),fill=0); d.rectangle((2032,0,2048,2048),fill=0)
m=m.resize((512,512),Image.LANCZOS).point(lambda v:255 if v>127 else 0); o=Image.new('RGBA',(512,512),(255,255,255,0)); o.putalpha(m); o.save(H+'proj/art/round.png',optimize=True)
