# little pictures of every blade and hilt for the menus -> art/swords.webp (8x4 of 160) + swords.json
import json,os,subprocess
from PIL import Image,ImageFilter
H=os.path.expanduser('~/w/k2/'); O=["kohaku","hinoko","kappachi","tsuchimaru","takosuzume","chochinbo","kurohebi","ishikoma","toribi","namazubo","kamaita","tsukiusa"]
N=['bl_'+o for o in O]+['hl_'+o for o in O]+['lg_'+k for k in ['steam','mountain','river','kiln','string','swallowed','kizuna']]
def go(k):
    n=N[k::2]; o=[];v=[]
    for i,m in enumerate(n): x=i*20.; o.append(dict(m=m,p=[x,0,0],yaw=-22)); v.append(dict(eye=[x,.55,9],at=[x,.365,0],fov=8.4))
    json.dump(dict(w=640,h=640,look='day',alpha=True,shells=0,objs=o,views=v),open(f'/tmp/si{k}.json','w')); return subprocess.Popen([H+'shot.sh',f'/tmp/si{k}.json',f'/tmp/si{k}.png'])
for p in [go(0),go(1)]: p.wait()
def edge(c):
    a=c.getchannel('A'); d=a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1)); o=Image.new('RGBA',c.size,(74,44,28,255)); o.putalpha(d); o.alpha_composite(c); return o
A=Image.new('RGBA',(1280,640)); at={}; ims=[Image.open(f'/tmp/si{k}.png').convert('RGBA') for k in (0,1)]
for q,m in enumerate(N):
    c=ims[q%2].crop((q//2*640,0,q//2*640+640,640)).rotate(-45,Image.BICUBIC); c=edge(c.crop((50,50,582,582)).resize((320,320),Image.LANCZOS)).resize((160,160),Image.LANCZOS); A.paste(c,(q%8*160,q//8*160)); at[m]=[q%8,q//8]
A.save(H+'proj/art/swords.webp',quality=92,method=6); json.dump(at,open(H+'proj/art/swords.json','w'))
B=Image.new('RGB',A.size,(246,236,214)); B.paste(A,(0,0),A); B.save('/tmp/swords.png'); print(os.path.getsize(H+'proj/art/swords.webp'))
