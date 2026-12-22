"""Lay out every place once: what stands where (json) and one painted map per place (r path, g water, b sun shadow, a lamp light)."""
import json, sys, os, struct, numpy as np, skia
from PIL import Image, ImageFilter
from multiprocessing import Pool
H=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,H); import roads; RAW=H+'/../raw/'; OUT=H+'/../proj/world/'; os.makedirs(OUT,exist_ok=True)
D=json.load(open(H+'/../data.json')); T=D['tiles']; PAD=8; PX=12; SUN=np.array([-.50,.70,.52]); SUN/=np.linalg.norm(SUN)
TH=dict( # tree mix (name, weight, tints), bush tints, roof style, noren
 komori=dict(t=[('cherry',.34,[(1,.74,.84),(1,.84,.92),(.96,.82,1)]),('tree',.56,[(.34,.62,.16),(.42,.68,.18),(.28,.54,.17)]),('pine',.10,[(.20,.46,.17)])]),
 komori_ash=dict(t=[('maple',.55,[(.85,.30,.07),(.70,.22,.06)]),('tree',.25,[(.62,.50,.14)]),('pine',.2,[(.24,.38,.15)])]),
 komori_quarry=dict(t=[('pine',.45,[(.20,.46,.17)]),('tree',.55,[(.34,.60,.16),(.44,.62,.18)])]),
 komori_pond=dict(t=[('tree',.6,[(.30,.60,.20),(.26,.54,.22)]),('cherry',.25,[(1,.86,.92),(.96,.84,1)]),('pine',.15,[(.18,.44,.20)])]),
 tsurugi=dict(t=[('maple',.60,[(.95,.20,.06),(1,.42,.08),(1,.62,.14)]),('pine',.28,[(.20,.44,.16)]),('tree',.12,[(.52,.62,.16)])]),
 hotaru=dict(t=[('bamboo',.72,[(.42,.68,.18),(.36,.62,.18)]),('tree',.28,[(.24,.52,.18)])]),
 kawase=dict(t=[('pine',.45,[(.17,.44,.20),(.20,.48,.20)]),('tree',.55,[(.28,.62,.22),(.34,.66,.24)])]),
 fuuga=dict(t=[('tree',.55,[(.46,.72,.20),(.38,.66,.20)]),('pine',.45,[(.24,.50,.18)])]),
 tenku=dict(t=[('cherry',.55,[(1,.92,.97),(.92,.86,1)]),('pine',.45,[(.16,.38,.24)])]))
ROOF=dict(tsurugi=[(.66,.36,.20),(.55,.32,.22)],hotaru=[(.72,.24,.17),(.33,.26,.27)],kawase=[(.22,.48,.70),(.20,.40,.60)],fuuga=[(.24,.52,.40),(.30,.50,.34)],tenku=[(.42,.34,.66),(.32,.30,.52)])   # the colour of tiled roofs
_m={}
def load(n):
    if n not in _m:
        b=open(RAW+n+'.kzm','rb').read(); hl=struct.unpack('<I',b[:4])[0]; hd=json.loads(b[4:4+hl]); o=4+hl; V=np.frombuffer(b,'<f4',hd['n']*3,o).reshape(-1,3); F=np.frombuffer(b,'<i4',hd['f'],len(b)-hd['f']*4).reshape(-1,3); _m[n]=(V,F)
    return _m[n]
def area(a):
    A=D['areas'][a]; w,h=A['w'],A['h']; M=[[T[i] for i in r] for r in A['map']]; base=a if a in TH else a.split('_')[0]; th=TH[base]; near_=lambda x,y: M[min(max(y,0),h-1)][min(max(x,0),w-1)]; off=lambda x,y: near_(x,y) if near_(x,y)=='gap' or near_(x,y)=='water' and A.get('open') else 'tree'; g=np.random.default_rng(sum(map(ord,a))); tt=lambda x,y: M[y][x] if 0<=x<w and 0<=y<h else off(x,y)
    L=roads.lines(a) if a in roads.R else []; road=lambda x,y: roads.near(L,x,y) if L else -9.; gates=roads.R.get(a,{}).get('gates',[])
    I=[]; put=lambda n,x,z,yaw=0.,s=1.,t=(1,1,1),sh=True: I.append((n,round(float(x),3),round(float(z),3),round(float(yaw),1),round(float(s),3),*[round(float(c),3) for c in t],sh))
    W={'water','deepwater','stones'}; solid={'tree'}
    # trees: spread evenly over the forest cells, small ones at the edges, bushes to close the gaps
    cells=[(x,y) for y in range(-PAD+1,h+PAD-1) for x in range(-PAD+1,w+PAD-1) if tt(x,y)=='tree']; edge={c for c in cells if any(tt(c[0]+i,c[1]+j)!='tree' for i in(-1,0,1) for j in(-1,0,1))}
    pts=[]; order=[(c,k) for k in range(6) for c in cells]; g.shuffle(order); order.sort(key=lambda t:t[0] not in edge)
    names=[t[0] for t in th['t']]; wt=np.array([t[1] for t in th['t']]); wt/=wt.sum(); P=np.zeros((0,3))
    for (x,y),k in order:
        e=(x,y) in edge; px,py=x+.5+g.uniform(-.38,.38),y+.5+g.uniform(-.38,.38)
        if e:   # lean away from open ground
            dx=sum((tt(x+i,y+j)=='tree')*i for i in(-1,1) for j in(-1,0,1)); dy=sum((tt(x+i,y+j)=='tree')*j for j in(-1,1) for i in(-1,0,1)); px=x+.5+np.clip(dx,-1,1)*.18+g.uniform(-.14,.14); py=y+.5+np.clip(dy,-1,1)*.18+g.uniform(-.14,.14)
        alone=sum(tt(x+i,y+j)=='tree' for i in(-1,0,1) for j in(-1,0,1))==1; r=.95 if e else 1.32
        if len(P) and (((P[:,0]-px)**2+(P[:,1]-py)**2)<((P[:,2]+r)/2)**2).any(): continue
        if road(px,py)>-.62 or any((px-u)**2+(py-v)**2<.8 for u,v in gates): continue   # roads stay open, also past the edge of the map
        low=max(road(px,py-k) for k in(.7,1.1,1.5))>-.15   # a tall tree here would hide the road behind it
        P=np.vstack([P,[px,py,r]])
        if low: put('bush'+str(g.integers(1,4)),px,py,g.uniform(0,360),g.uniform(.95,1.25),np.array((.32,.62,.17))*g.uniform(.85,1.1)); continue
        i=g.choice(len(names),p=wt); n=names[i]; tn=th['t'][i][2]; t=np.array(tn[g.integers(len(tn))])*g.uniform(.88,1.10); s=g.uniform(.66,.84) if e else g.uniform(.95,1.22)
        if alone: s=1.0
        if n=='bamboo': s*=1.05
        put(n+str(g.integers(1,3)),px,py,g.uniform(0,360),s,t)
    for u,v in gates: put('toro',u,v,0,.95)
    for x,y in edge:
        if road(x+.5,y+.5)>-.5: continue
        if not len(P) or (((P[:,0]-x-.5)**2+(P[:,1]-y-.5)**2)>.42**2).all(): put('bush'+str(g.integers(1,4)),x+.5+g.uniform(-.1,.1),y+.5+g.uniform(-.1,.1),g.uniform(0,360),g.uniform(.95,1.25),np.array((.32,.62,.17))*g.uniform(.85,1.1))
    # built things
    for i,hs in enumerate(A['houses']):
        c=hs['x1']-hs['x0']+1; d=hs['door']-hs['x0']; kind='th' if (a=='komori' and i==0) or (a=='tsurugi' and i==3) or (a=='fuuga' and i in(1,3)) or (a=='hotaru' and i==3) or (a=='kawase' and i==2) else 'ti'; n='house_%s%d%d'%(kind,c,d)
        if not os.path.exists(RAW+n+'.kzm'): n='house_ti%d%d'%(c,d)
        rc=ROOF.get(base,[(.25,.385,.62)]); put(n,(hs['x0']+hs['x1']+1)/2,(hs['y0']+hs['y1']+1)/2-.05,t=rc[i%len(rc)])
        side=1 if hs['x0']<w/2 else -1; ex=(hs['x1']+1.0) if side>0 else hs['x0']; yy=hs['y1']+1
        if c==4: put('barrel',ex-side*.42 if False else (hs['x0']+.35 if side>0 else hs['x1']+.65),yy+.02,0,.9)
    if a=='komori': put('flag',9.8,47-.9,0,1.0)
    elif A['houses']:
        for i,hs in enumerate(A['houses'][:4]):
            y=hs['y1']+1.16; put('nob_'+a,*((hs['x0']-.12,y) if i in(1,3) else (hs['x1']+.62,y)),0,.86)
            if i==0: put('nob_'+a,hs['x0']-.12,y,0,.86)
    fr=None
    for y in range(h):
        for x in range(w):
            t=M[y][x]; cx,cz=x+.5,y+.5; hh=(x*7919+y*104729)%97/97
            if t=='fence':
                v=tt(x,y-1)=='fence' or tt(x,y+1)=='fence'; hz=tt(x-1,y)=='fence' or tt(x+1,y)=='fence'; put('fence',cx,cz,90 if v and not hz else 0); fr=y
            elif t=='lantern':
                if a.startswith('komori') and y<12 or hh<.28 and a!='komori': put('toro',cx,cz,0,.86)
                else: put('chochin',cx+(-.15 if x<w/2 else .15),cz,0 if x<w/2 else 180-35,.92)
            elif t=='shrine': put('shrine',cx,cz,0,1.35 if y<8 else 1.2)
            elif t=='sign': put('sign',cx,cz-.05,0,1.05)
            elif t=='water' and hh<.10 and all(tt(x+i,y+j) in W for i in(-1,0,1) for j in(-1,0,1)): put('lily',cx,cz,hh*3600,1.2,sh=False)
            elif t=='water' and .30<hh<.55 and (tt(x,y-1) not in W or tt(x-1,y) not in W or tt(x+1,y) not in W): put('reed',cx+(-.25 if tt(x-1,y) not in W else .25 if tt(x+1,y) not in W else 0),cz-(.3 if tt(x,y-1) not in W else 0),hh*3600,.9,sh=False)
            elif t=='grass':
                nb=[tt(x+i,y+j) for i,j in((0,1),(1,0),(-1,0),(0,-1))]
                if any(n in W for n in nb) and .60<hh<.78: put('rock1' if hh<.69 else 'rock2',cx+g.uniform(-.2,.2)+(.3 if nb[1] in W else -.3 if nb[2] in W else 0),cz+(.38 if nb[0] in W else -.38 if nb[3] in W else 0),hh*3600,.55)
            if t=='path' and tt(x+1,y)=='path' and tt(x-1,y) in W and tt(x+2,y) in W: put('bridge',x+1,cz)
    if fr is not None: put('torii',12.0,fr+.5,0,1.24)
    if a=='tsurugi': put('anvil',18.5,14.6,0,1.0); put('furnace',20.0,14.1,0,1.0); put('rack',18.5,13.35,0,.9)
    if a=='komori': put('torii',12.0,8.6,0,1.0); put('bench',5.7,49.35,0,1.0)
    # painted map
    WW,HH=(w+2*PAD)*PX,(h+2*PAD)*PX; S=4
    def mask(fn,r=.5):
        su=skia.Surface(WW,HH); c=su.getCanvas(); c.clear(0xff000000); c.scale(PX,PX); c.translate(PAD,PAD); pt=skia.Paint(AntiAlias=True,Color=0xffffffff)
        fn(c,pt); return np.asarray(su.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType))[...,0]/255.
    blur=lambda m,r: np.asarray(Image.fromarray((np.clip(m,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r*PX))).astype(float)/255
    cellset=lambda S_:(lambda c,p:[c.drawRect(skia.Rect.MakeXYWH(x,y,1,1),p) for y in range(-PAD,h+PAD) for x in range(-PAD,w+PAD) if ext(x,y) in S_])
    def ext(x,y):  # roads run on past the edge of the map
        X,Y=min(max(x,0),w-1),min(max(y,0),h-1)
        if (X,Y)!=(x,y): return 'path' if M[Y][X]=='path' and (X==x or Y==y) else off(x,y)
        return M[y][x]
    def draw(c,p):
        p.setStyle(skia.Paint.kStroke_Style); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
        for wd,C in L:
            q=skia.Path(); q.moveTo(*map(float,C[0])); [q.lineTo(*map(float,k)) for k in C[1:]]; p.setStrokeWidth(wd if wd>1.25 else wd*.78); c.drawPath(q,p)
        p.setStyle(skia.Paint.kFill_Style)
        for y in range(h):
            for x in range(w):
                if M[y][x]=='door' or M[y][x]=='path' and road(x+.5,y+.5)<-.3: c.drawRect(skia.Rect.MakeXYWH(x,y,1,1),p)
    path=blur(mask(draw),.13) if L else blur(mask(cellset({'path','door'})),.22)
    wm=mask(cellset(W)); from scipy.ndimage import distance_transform_edt as edt
    if wm.max()>0:
        b=blur(wm,.20)>.5; d=np.where(b,edt(b),-edt(~b))/PX; water=np.clip(.5+blur(np.clip(.5+d/4,0,1),.10)-.5,0,1)
    else: water=np.zeros_like(wm)
    sh=skia.Surface(WW,HH); c=sh.getCanvas(); c.clear(0xff000000); c.scale(PX,PX); c.translate(PAD,PAD); pt=skia.Paint(Color=0xffffffff,AntiAlias=False)
    lamp=np.zeros((HH,WW)); yy,xx=np.mgrid[0:HH,0:WW]/PX-PAD
    for n,x,z,yaw,s,*tq,sd in I:
        if n=='chochin' : r=np.radians(yaw); lx,lz=x+.5*s*np.cos(r),z-.5*s*np.sin(r); lamp+=np.exp(-((xx-lx)**2+(yy-lz)**2)/1.5)*.9
        if n=='toro': lamp+=np.exp(-((xx-x)**2+(yy-z)**2)/1.0)*.9
        if n.startswith('house'): lamp+=np.exp(-((xx-x)**2/3+(yy-z-1.9)**2/.7))*.55
        if n=='shrine': lamp+=np.exp(-((xx-x)**2+(yy-z-.6)**2)/1.2)*.6
        if not sd: continue
        V,F=load(n); r=np.radians(yaw); X=(V[:,0]*np.cos(r)+V[:,2]*np.sin(r))*s+x; Z=(-V[:,0]*np.sin(r)+V[:,2]*np.cos(r))*s+z; Y=np.maximum(V[:,1],0)*s; X=X-SUN[0]*Y/SUN[1]*.80; Z=Z-SUN[2]*Y/SUN[1]*.80; q=np.stack([X,Z],1)[F.reshape(-1)]
        for o in range(0,len(q),30000): k=q[o:o+30000]; c.drawVertices(skia.Vertices(skia.Vertices.kTriangles_VertexMode,[skia.Point(float(a_),float(b_)) for a_,b_ in k]),pt)
    s_=np.asarray(sh.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType))[...,0]/255.; foot=mask(lambda c,p:[c.drawRect(skia.Rect.MakeLTRB(q['x0']+.1,q['y0']+.3,q['x1']+.9,q['y1']+.75),p) for q in A['houses']]); s_=np.clip(np.maximum(blur(s_,.07),blur(foot,.35)*.8)+blur(blur(s_,.5),.5)*.25,0,1)
    im=np.stack([path,water,s_,np.clip(lamp,0,1)],-1); q=np.array([63,255,63,63]); im=np.round(np.round(im*q)/q*255).astype(np.uint8); Image.fromarray(im,'RGBA').save(OUT+a+'.png',optimize=True)
    ty={}; 
    for n,x,z,yaw,s,r,gg,b,_ in I: ty.setdefault(n,[]).append([x,z,yaw,s,r,gg,b])
    json.dump(dict(pad=PAD,px=PX,items=ty),open(OUT+a+'.json','w'),separators=(',',':')); tri=sum(len(load(n)[1])*len(v) for n,v in ty.items()); return a,len(I),tri,os.path.getsize(OUT+a+'.png'),os.path.getsize(OUT+a+'.json')
if __name__=='__main__':
    L=sys.argv[1:] or [a for a in D['areas'] if not D['areas'][a]['indoor']]
    with Pool(4) as p:
        for r in p.imap(area,L): print(*r)
