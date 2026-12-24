"""Light game models: SDF parts -> decimated meshes with colour, AO, material and joint data. One texture atlas for eyes and marks."""
import os
os.environ.setdefault("OMP_NUM_THREADS","1"); os.environ.setdefault("OPENBLAS_NUM_THREADS","1")
import numpy as np, json, zlib, struct, sys, hashlib, inspect, pickle
from sdf import *
import sdf as _s
import fast_simplification as fs
HERE=os.path.dirname(os.path.abspath(__file__)); OUT=os.path.join(HERE,'../raw'); os.makedirs(OUT,exist_ok=True)
Q=float(os.environ.get('Q','1'))
# kinds: 0 plain 1 cloth 2 hair 3 skin 4 fur 5 metal 6 wood 7 stone 8 straw 9 leaf(wind) 10 glow 11 water/crystal 12 eye
K0=dict(plain=0,cloth=1,hair=2,skin=3,fur=4,metal=5,wood=6,stone=7,straw=8,leaf=9,glow=10,crystal=11,eye=12,scale=13,tile=14)
AT=(2048,1024); WHITE=(8/AT[0],8/AT[1])
def proj(f,V,n=3,k=.9,clip=.02):
    for _ in range(n):
        d=evalf(f,V); g=grad(f,V,.0015); V=V-np.clip(d,-clip,clip)[:,None]*g*k
    return V
def _call(i): return _one(i)
def split(V,F,val,f=None):
    """cut the mesh along val=0; returns new verts/faces and nudged points for colouring each side cleanly"""
    d=val(V); d=np.where(np.abs(d)<1e-7,1e-7,d); s=d>0; m=s[F].all(1)|(~s[F]).all(1); keep=F[m]; X=F[~m]; V=list(V); E={}; new=[]
    def mid(a,b):
        k=(min(a,b),max(a,b))
        if k not in E: t=d[a]/(d[a]-d[b]); E[k]=len(V); V.append(V[a]*(1-t)+V[b]*t)
        return E[k]
    n0=len(V)
    for t in X:
        for r in range(3):
            a,b,c=t[r],t[(r+1)%3],t[(r+2)%3]
            if s[a]!=s[b] and s[a]!=s[c]: break
        p,q=mid(a,b),mid(a,c); new+=[(s[a],(a,p,q)),(s[b],(p,b,c)),(s[b],(p,c,q))]
    V=np.array(V); D={}; F2=[]; VV=list(V); sd=[0]*len(V)
    for side,t in new:
        o=[]
        for i in t:
            if i>=n0:
                if side:
                    if i not in D: D[i]=len(VV); VV.append(V[i]); sd.append(1)
                    i=D[i]
                else: sd[i]=-1
            o.append(i)
        F2.append(o)
    VV=np.array(VV); F=np.concatenate([keep,np.array(F2,int).reshape(-1,3)]); C=VV.copy(); sd=np.array(sd); i=np.where(sd!=0)[0]
    if len(i): g=grad(val,VV[i],.001); C[i]=VV[i]+g*sd[i][:,None]*.0012
    return VV,F,C
class Model:
    zone=None; only=None   # zone(part,colours): which colour of a person's own look a dot takes; only(part): build just these
    ground=True; top=.42; topd=np.array([-.22,.72,.66])
    def __init__(s,name): s.name=name; s.p=[]; s.r=[]; s.joints=[]; s.info={}
    def add(s,name,f,col,kind,lo,hi,res=100,tris=1500,gloss=.2,emis=0,j=None,ao=True,wind=0,bump=None,aor=.10,uv=None,am=1.0,cuts=()):
        s.p.append(dict(cuts=cuts,name=name,f=f,col=col,kind=kind,lo=np.asarray(lo,float),hi=np.asarray(hi,float),res=res,tris=tris,gloss=gloss,emis=emis,j=j,ao=ao,wind=wind,bump=bump,aor=aor,uv=uv,am=am)); return f
    def raw(s,name,VNF,col,kind,gloss=.2,emis=0,j=None,uv=None,ao=True,wind=0,aor=.10,am=1.0): s.r.append(dict(name=name,m=VNF,col=col,kind=kind,gloss=gloss,emis=emis,j=j,uv=uv,ao=ao,wind=wind,aor=aor,am=am))
    def joint(s,name,piv,parent=None): s.joints.append(dict(name=name,p=list(map(float,piv)),parent=-1 if parent is None else [j['name'] for j in s.joints].index(parent))); return len(s.joints)-1
    def scene(s):
        fs_=[(p['f'],p['lo'],p['hi']) for p in s.p if p['ao']]
        def f(P):
            d=np.full(len(P),9.)
            for g,lo,hi in fs_:
                m=((P>lo-.12)&(P<hi+.12)).all(1)
                if m.any(): d[m]=np.minimum(d[m],g(P[m]))
            return np.minimum(d,P[:,1]) if s.ground else d
        return f
    def build(s):
        O=[]; sc=s.scene(); jn=[j['name'] for j in s.joints]
        def fin(V,N,F,p,uv=None,Vc=None):
            col=p['col']; C=col(V if Vc is None else Vc,N) if callable(col) else (np.asarray(col,float) if isinstance(col,np.ndarray) and col.ndim==2 else np.tile(srgb(col),(len(V),1))); a=bake_ao(sc,V+N*.002,N,p['aor']) if p['ao'] else np.ones(len(V))
            a=1-(1-a)*p.get('am',1.0)
            if p['ao'] and s.top:   # soft shadow from the sky in front of and above (bangs on the brow, chin on the neck)
                t0=p['aor']; o=np.zeros(len(V)); q=V+N*t0*.12
                for t in (.8,1.3,2.,2.9): o=np.maximum(o,np.clip(1-evalf(sc,q+s.topd*t0*t)/(t0*t*.36),0,1)*(1.2-.22*t))
                a=a*(1-s.top*np.clip(o,0,1)*ss(.0,.45,N@norm(s.topd)))
            k=np.full(len(V),(K0[p['kind']]*16+8)/255.); g=p['gloss'](V,N) if callable(p['gloss']) else np.full(len(V),float(p['gloss'])); e=p['emis'](V,N) if callable(p['emis']) else np.full(len(V),float(p['emis'])); w=p['wind'](V) if callable(p['wind']) else np.full(len(V),float(p['wind']))
            j=p['j']; J=np.zeros((len(V),4))
            if j is None: pass
            elif isinstance(j,str): J[:,0]=jn.index(j); J[:,1]=1
            else:
                r=j(V); 
                for nm,wt in r:   # later entries override where weight>0
                    m=wt>0; J[m,0]=jn.index(nm); J[m,1]=wt[m]
            if s.zone is not None: J[:,2]=s.zone(p,C)/255.
            O.append((V,N,F,np.c_[C,a],np.stack([g,np.minimum(e/4,1),k,w],1),J,np.tile(np.array(WHITE),(len(V),1)) if uv is None else uv))
        def one(i):
            O.clear()
            if s.only is not None and not s.only(s.p[i] if i<len(s.p) else s.r[i-len(s.p)]): return None
            if i>=len(s.p): p=s.r[i-len(s.p)]; V,N,F=p['m']; fin(V,N,F,p,p['uv']); return O[0]
            p=s.p[i]
            try: V,N,F=mesh(p['f'],p['lo'],p['hi'],int(p['res']*Q**.5))
            except ValueError as e: print('SKIP',s.name,p['name'],str(e)[:50]); return None
            T=int(p['tris']*Q)
            if len(F)>T: V,F=fs.simplify(V.astype(np.float32),F.astype(np.int64),target_count=T,agg=4); V=proj(p['f'],V.astype(float),2)
            Vc=V
            if p['cuts']:
                for q in p['cuts']: V,F,Vc=split(V,F,q) if Vc is V else (lambda a:(a[0],a[1],a[2]))(split(V,F,q))
            N=grad(p['f'],V,max((p['hi']-p['lo']).max()/p['res']*.6,.0015))
            if p['bump'] is not None: N=p['bump'](V,N)
            fin(V,N,F.astype(np.int64),p,None if p['uv'] is None else p['uv'](V),Vc); return O[0]
        global _one; _one=one
        import multiprocessing as mp
        n=len(s.p)+len(s.r); w=int(os.environ.get('J','4'))
        if w>1:
            with mp.get_context('fork').Pool(w) as po: R=po.map(_call,range(n),chunksize=1)
        else: R=[one(i) for i in range(n)]
        O=[x for x in R if x is not None]
        o=0; r=[[] for _ in range(7)]
        for V,N,F,C,M,J,U in O:
            for i,x in enumerate((V,N,C,M,J,U,F+o)): r[i].append(x)
            o+=len(V)
        return [np.concatenate(x) for x in r]
    def save(s):
        R=s.build(); s.write(s.name,R); M=R[3]; fur=(np.abs(M[:,2]*255-72)<2)&(M[:,3]>0)
        if fur.any():   # the furry part again on its own, for the soft shells drawn over it
            F=R[6]; F=F[fur[F].all(1)]; u=np.unique(F); mp_=np.zeros(len(M),int); mp_[u]=np.arange(len(u)); s.write(s.name+'_fur',thin([x[u] for x in R[:6]]+[mp_[F]],int(getattr(s,'furtris',8500))))
    def write(s,name,R):
        V,N,C,M,J,U,F=R
        hd=dict(n=len(V),f=int(F.size),joints=s.joints,info=s.info,lo=V.min(0).tolist(),hi=V.max(0).tolist())
        cs=lambda x:(np.clip(x,0,1)*255+.5).astype(np.uint8)
        l=C.copy(); l[:,:3]=np.where(C[:,:3]<=.0031308,C[:,:3]*12.92,1.055*np.maximum(C[:,:3],1e-9)**(1/2.4)-.055)
        J2=np.stack([J[:,0]/255.,J[:,1],J[:,2],J[:,3]],1); b=json.dumps(hd,default=float).encode(); b+=b' '*(-len(b)%4)
        open(f'{OUT}/{name}.kzm','wb').write(struct.pack('<I',len(b))+b+V.astype('<f4').tobytes()+N.astype('<f4').tobytes()+cs(l).tobytes()+cs(M).tobytes()+cs(J2).tobytes()+U.astype('<f4').tobytes()+F[:,::-1].astype('<i4').tobytes())
        print(name,'verts',len(V),'tris',len(F),flush=True)
def thin(R,T):
    """fewer triangles for the hair shells; colours and joints come from the nearest original point"""
    from scipy.spatial import cKDTree
    V,F=R[0],R[6]
    if len(F)<=T: return R
    V2,F2=fs.simplify(V.astype(np.float32),F.astype(np.int64),target_count=T,agg=5); t=cKDTree(V+R[1]*.004); i=t.query(V2+normals(V2.astype(float),F2)*.004)[1]
    return [V2.astype(float)]+[x[i] for x in R[1:6]]+[F2.astype(np.int64)]
def surf_z(f,x,y,z0=1.0,n=60):
    """front surface height at (x,y), marching along -z"""
    P=np.stack([x,y,np.full(len(x),z0)],1).astype(float)
    for _ in range(n): P[:,2]-=np.clip(evalf(f,P),-.02,.05)*.85
    return P
def patch(f,cx,cy,w,h,cell,n=16,z0=1.0,off=0.0,mask=None):
    """front-projected grid patch on surface f, uv into atlas cell (x,y,w,h px); mirrored if w<0"""
    u,v=np.meshgrid(np.linspace(-1,1,n),np.linspace(1,-1,n)); P=surf_z(f,cx+u.ravel()*abs(w),cy+v.ravel()*h,z0); N=grad(f,P,.003); P=P+N*off
    a,b,c,d=[q.ravel() for q in (lambda i:(i[:-1,:-1],i[:-1,1:],i[1:,:-1],i[1:,1:]))(np.arange(n*n).reshape(n,n))]
    F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,d],1)]); uv=np.stack([(cell[0]+cell[2]*(u.ravel()*np.sign(w)+1)/2)/AT[0],(cell[1]+cell[3]*(1-v.ravel())/2)/AT[1]],1); return (P,N,F),uv

def clump(pts,w,th,face,prof=(.5,.95,1.1,1,.6,.02),n=16,m=10,bulge=1.6,lean=0.):
    """one combed lock as a clean mesh: lens section, pointed end"""
    p=spline(pts,n); T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); W=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(prof)),prof); face=np.asarray(face,float)
    if face.ndim==1: face=np.tile(face,(n,1))
    else: face=np.stack([np.interp(np.linspace(0,1,n),np.linspace(0,1,len(face)),face[:,i]) for i in range(3)],1)
    a=np.linspace(0,2*np.pi,m,endpoint=False); ca,sa=np.cos(a),np.sin(a); V=[]
    for i in range(n):
        z=face[i]-(face[i]@T[i])*T[i]; z/=max(np.linalg.norm(z),1e-6); x=np.cross(T[i],z); r=np.where(sa>0,1.0,.45)
        V.append(p[i]+np.outer(ca*w*W[i]+lean*w*W[i]*sa,x)+np.outer(np.sign(sa)*np.abs(sa)**(1/bulge*1.6)*r*th*W[i]**.75,z))
    V=np.concatenate(V); i=np.arange((n-1)*m).reshape(n-1,m); j=np.roll(i,-1,1); F=np.concatenate([np.stack([i,i+m,j],-1).reshape(-1,3),np.stack([j,i+m,j+m],-1).reshape(-1,3)]); c=len(V); V=np.vstack([V,p[0],p[-1]]); k=np.arange(m); l=(k+1)%m
    F=np.concatenate([F,np.stack([np.full(m,c),k,l],1),np.stack([np.full(m,c+1),(n-1)*m+l,(n-1)*m+k],1)]); N=normals(V,F)
    ctr=np.vstack([np.repeat(p,m,0),p[0]-T[0]*.01,p[-1]+T[-1]*0-T[-1]*.01]); 
    if ((V-ctr)*N).sum()<0: F=F[:,::-1]; N=-N
    return V,N,F
def join(ms):
    o=0;V=[];N=[];F=[]
    for v,n,f,*_ in ms: V.append(v);N.append(n);F.append(f+o);o+=len(v)
    return np.concatenate(V),np.concatenate(N),np.concatenate(F)
def lin(m,s,t): return m[0]*s+np.asarray(t),m[1],m[2]
