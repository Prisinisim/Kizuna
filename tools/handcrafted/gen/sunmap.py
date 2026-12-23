"""Sunlight worked out once for every place: which height the shade reaches at each spot, so that anything standing there can ask
whether the sun finds it. -> proj/world/<area>_s.png  r: height of the shade / 6, g: open sky and room round the feet, b: soft shade on the ground"""
import json,sys,os,struct,numpy as np
from PIL import Image
from numba import njit
from scipy.ndimage import gaussian_filter as G
from multiprocessing import Pool
H=os.path.dirname(os.path.abspath(__file__)); RAW=H+'/../raw/'; OUT=H+'/../proj/world/'; PX=20; TOP=6.
SUN=dict(day=(-.50,.70,.52),golden=(-.62,.60,.48),dusk=(-.55,.62,.55),moon=(.45,.76,.46)); MOOD=dict(hotaru='golden',tenku='dusk',hotaru_glade='moon')
LEAFY=('tree','cherry','maple','pine','bamboo','bush'); NONE=('lily','petals','fl_','grass','tall','step')
LA=np.asarray(Image.open(H+'/../proj/art/leaf.png').convert('RGBA'))[...,3]
_m={}
def load(n):
    if n not in _m:
        b=open(RAW+n+'.kzm','rb').read(); hl=struct.unpack('<I',b[:4])[0]; hd=json.loads(b[4:4+hl]); k=hd['n']; f=hd['f']; e=len(b)
        _m[n]=(np.frombuffer(b,'<f4',k*3,4+hl).reshape(-1,3).astype(np.float64),np.frombuffer(b,'<i4',f,e-f*4).reshape(-1,3).astype(np.int64),np.frombuffer(b,'<f4',k*2,e-f*4-k*8).reshape(-1,2).astype(np.float64))
    return _m[n]
@njit(cache=True)
def ras(Z,X,Y,Hh,F,U,A,leaf,lo,hi):
    h,w=Z.shape; ah,aw=A.shape
    for t in range(len(F)):
        a,b,c=F[t]; x0,x1,x2=X[a],X[b],X[c]; y0,y1,y2=Y[a],Y[b],Y[c]; d=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2)
        if abs(d)<1e-9: continue
        for y in range(max(0,int(np.ceil(min(y0,y1,y2)-.5))),min(h-1,int(np.floor(max(y0,y1,y2)-.5)))+1):
            for x in range(max(0,int(np.ceil(min(x0,x1,x2)-.5))),min(w-1,int(np.floor(max(x0,x1,x2)-.5)))+1):
                px=x+.5; py=y+.5; u=((y1-y2)*(px-x2)+(x2-x1)*(py-y2))/d; v=((y2-y0)*(px-x2)+(x0-x2)*(py-y2))/d; q=1-u-v
                if u<-1e-6 or v<-1e-6 or q<-1e-6: continue
                z=u*Hh[a]+v*Hh[b]+q*Hh[c]
                if z<lo or z>hi or z<=Z[y,x]: continue
                if leaf:
                    s=(u*U[a,0]+v*U[b,0]+q*U[c,0])%1.; r=(u*U[a,1]+v*U[b,1]+q*U[c,1])%1.
                    if A[min(int(r*ah),ah-1),min(int(s*aw),aw-1)]<110: continue
                Z[y,x]=z
def finish(S,foot,can,PX=PX):
    """soft edges that grow softer the higher the thing that throws them"""
    m=(S>.03).astype(np.float32); hh=G(S*m,.10*PX)/np.maximum(G(m,.10*PX),1e-3); lv=[G(m,s*PX) for s in(.018,.032,.065,.13)]; k=np.clip(hh/2.6,0,1)*3; soft=lv[0]*0
    for i in range(3): t=np.clip(k-i,0,1); soft=np.where((k>=i)&(k<=i+1),lv[i]*(1-t)+lv[i+1]*t,soft)
    room=1-np.clip(np.maximum(G(foot,.05*PX)*.55,G(foot,.16*PX)*.95),0,.62); sky=1-.40*np.clip(G(can,.60*PX),0,1)
    return np.stack([np.clip(S/TOP,0,1),np.clip(room*sky,0,1),np.clip(soft,0,1)],-1)
# the same place with the sun low on the other side (m: morning, and the moon) and low in the west (e: evening)
HOUR=dict(m=(.58,.62,.46),e=(-.70,.56,.44))
def area(job):
    a,when=job; PX=14 if when else 20; end='_'+when+'.png' if when else '_s.png'
    d=json.load(open(OUT+a+'.json')); w,h=[v*PX//d['px'] for v in Image.open(OUT+a+'.png').size]; P=d['pad']; s=np.array(HOUR[when] if when else SUN[MOOD.get(a,'day')]); sl=-s[[0,2]]/s[1]*.8
    S=np.zeros((h,w)); ft=np.full((h,w),-9.); cn=np.zeros((h,w))
    for n,L in d['items'].items():
        if n.startswith(NONE): continue
        V,F,U=load(n); lf=n.startswith(LEAFY)
        for it in L:
            x,z,r,sc=it[:4]; r=np.radians(r); X=(V[:,0]*np.cos(r)+V[:,2]*np.sin(r))*sc+x+P; Z=(-V[:,0]*np.sin(r)+V[:,2]*np.cos(r))*sc+z+P; Y=V[:,1]*sc
            ras(S,(X+sl[0]*Y)*PX,(Z+sl[1]*Y)*PX,Y,F,U,LA,lf,.02,99.); ras(ft,X*PX,Z*PX,Y,F,U,LA,False,-1.,.22)
            if Y.max()>1.: ras(cn,X*PX,Z*PX,Y,F,U,LA,False,.8,99.)
    im=(finish(S,(ft>-5).astype(np.float32),(cn>0).astype(np.float32),PX)*255+.5).astype(np.uint8); q=np.array([5,17,17] if when else [3,8,8]); im=np.minimum((im.astype(int)+q//2)//q*q,255).astype(np.uint8); Image.fromarray(im).save(OUT+a+end,optimize=True); return a,im.shape,os.path.getsize(OUT+a+end)//1024
if __name__=='__main__':
    A=[f[:-5] for f in sorted(os.listdir(OUT)) if f.endswith('.json')]; w=sys.argv[1] if len(sys.argv)>1 else ''; L=[(a,k) for a in A for k in(w if w else ['']) if not(k and a=='hotaru_glade')]   # sunmap.py me: the two extra hours
    with Pool(4) as p:
        for r in p.imap(area,L): print(*r,flush=True)
