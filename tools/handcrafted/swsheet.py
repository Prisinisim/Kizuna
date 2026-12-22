import json,sys,subprocess,os,math
from PIL import Image
H=os.path.expanduser('~/w/k2/'); n=sys.argv[2:]; c=int(os.environ.get('C',8)); r=(len(n)+c-1)//c; cell=int(os.environ.get('S',200)); asp=2.0
yaw=int(os.environ.get('Y',-25)); o=[];v=[]
for i,m in enumerate(n):
    x=i*20.; o+= [dict(m=k,p=[x,0,0],yaw=yaw) for k in m.split('+')]; v.append(dict(eye=[x,.60,9],at=[x,.365,0],fov=8.4 if not m.startswith('hl') else 4))
    if m.startswith('hl'): v[-1]['at']=[x,.02,0]; v[-1]['eye']=[x,.5,9]
json.dump(dict(w=cell,h=int(cell*asp),look='day',alpha=False,shells=0,objs=o,views=v),open('/tmp/sws.json','w'))
print(subprocess.run([H+'shot.sh','/tmp/sws.json','/tmp/sws.png'],capture_output=True,text=True).stdout[-300:])
im=Image.open('/tmp/sws.png').convert('RGB'); h=int(cell*asp); A=Image.new('RGB',(c*cell,r*h))
for i in range(len(n)): A.paste(im.crop((i*cell,0,i*cell+cell,h)),(i%c*cell,i//c*h))
A.save(sys.argv[1])
