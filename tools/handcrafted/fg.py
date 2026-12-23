# fg.py out.png foe:area:pal ... desktop fights in several lands, in parallel
import json,sys,subprocess
from PIL import Image
out=sys.argv[1]; import os; W,H=map(int,os.environ.get('WH','1280x720').split('x')); ps=[]
for i,a in enumerate(sys.argv[2:]):
    foe,ar,pal,hr=(a+':12.5').split(':')[:4]
    st=[["wait",40],["do","begin('komori',11,30)"],["wait",20],["key","a",20],["key","a",40],["until","g.mode=='world' and g.fade<=0.0 and g.tb==null",True],["do","rich()"],["do",f"g.day.set_hour({hr})"],["do",f"fight('{ar}','{pal}','{foe}','{'boss' if ar=='tenku' else 'wild'}',22)"],["wait",60]]+[["key","a",30]]*4+[["until","not g.menus.is_empty()",True],["wait",40],["shot",f"/tmp/fg{i}.png"]]
    json.dump({"w":W,"h":H,"touch":W<H,"q":2,"steps":st},open(f'/tmp/fg{i}.json','w'))
    ps.append(subprocess.Popen(['/root/w/k2/play.sh',f'/tmp/fg{i}.json',f'/tmp/hg_{i}'],stdout=subprocess.PIPE,text=True))
for p in ps:
    o=p.communicate()[0]
    if 'rror' in o: print(o[:800])
c=2 if W>H else 4; w=800 if W>H else 480; h=w*H//W; s=Image.new('RGB',(w*c,h*((len(ps)+c-1)//c)))
for i in range(len(ps)): s.paste(Image.open(f'/tmp/fg{i}.png').convert('RGB').resize((w,h),3),(i%c*w,i//c*h))
s.save(out)
