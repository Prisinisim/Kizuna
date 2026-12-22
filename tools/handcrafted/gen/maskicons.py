# pictures of the three spirit masks for buttons and the gift card -> art/masks.webp (3 of 384)
import json,os,subprocess
from PIL import Image,ImageFilter
H=os.path.expanduser('~/w/k2/'); N=['msk_kite','msk_kappa','msk_rabbit']
o=[dict(m=m,p=[i*20.,0,0],yaw=-14) for i,m in enumerate(N)]; v=[dict(eye=[i*20.,.6,9],at=[i*20.,.12 if m=='msk_rabbit' else .06,0],fov=f) for i,(m,f) in enumerate(zip(N,[4.8,3.7,4.6]))]
json.dump(dict(w=768,h=768,look='day',alpha=True,shells=0,objs=o,views=v),open('/tmp/mi.json','w')); subprocess.run([H+'shot.sh','/tmp/mi.json','/tmp/mi.png'])
def edge(c):
    a=c.getchannel('A'); d=a.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(2)); o=Image.new('RGBA',c.size,(74,44,28,255)); o.putalpha(d); o.alpha_composite(c); return o
im=Image.open('/tmp/mi.png').convert('RGBA'); print(im.size); A=Image.new('RGBA',(1152,384))
def sq(c):
    x0,y0,x1,y1=c.getbbox(); r=max(x1-x0,y1-y0)/2+16; x,y=(x0+x1)/2,(y0+y1)/2; return c.crop(tuple(int(q) for q in (x-r,y-r,x+r,y+r)))
for i in range(3): A.paste(edge(sq(im.crop((i*768,0,i*768+768,768)))).resize((384,384),Image.LANCZOS),(i*384,0))
A.save(H+'proj/art/masks.webp',quality=90,method=6); B=Image.new('RGB',A.size,(246,236,214)); B.paste(A,(0,0),A); B.save('/tmp/masks.png'); print(os.path.getsize(H+'proj/art/masks.webp'))
