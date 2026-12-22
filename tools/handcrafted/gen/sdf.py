"""Small signed-distance modeller: numpy SDFs -> smooth meshes with baked AO."""
import numpy as np
from skimage import measure
np.seterr(all='ignore')
A=lambda *v: np.array(v,float)
def norm(v): v=np.asarray(v,float); return v/np.linalg.norm(v)
def rot(ax,deg):
    a=np.radians(deg); c,s=np.cos(a),np.sin(a)
    return {'x':np.array([[1,0,0],[0,c,-s],[0,s,c]]),'y':np.array([[c,0,s],[0,1,0],[-s,0,c]]),'z':np.array([[c,-s,0],[s,c,0],[0,0,1]])}[ax]
def euler(x=0,y=0,z=0): return rot('y',y)@rot('x',x)@rot('z',z)
def frame(d,up=(0,1,0)):
    """matrix whose columns are x,y,z axes with y along d"""
    y=norm(d); u=np.asarray(up,float)
    if abs(np.dot(y,norm(u)))>.98: u=A(0,0,1)
    x=norm(np.cross(y,u)); z=np.cross(x,y); return np.stack([x,y,z],1)
# ---- ops
def smin(a,b,k):
    if k<=0: return np.minimum(a,b)
    h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def smax(a,b,k): return -smin(-a,-b,k)
def U(k,*fs):
    def f(P):
        d=fs[0](P)
        for g in fs[1:]: d=smin(d,g(P),k)
        return d
    return f
def Sub(a,b,k=0): return lambda P: smax(a(P),-b(P),k)
def Int(a,b,k=0): return lambda P: smax(a(P),b(P),k)
def Off(a,r): return lambda P: a(P)-r
def Shell(a,t): return lambda P: np.abs(a(P))-t
def Mirror(f): return lambda P: f(np.stack([np.abs(P[:,0]),P[:,1],P[:,2]],1))
def Xf(f,t=(0,0,0),R=None,s=1.0):
    t=np.asarray(t,float); R=np.eye(3) if R is None else R
    return lambda P: f((P-t)@R/s)*s
# ---- primitives
def ell(c,r,R=None):
    c=np.asarray(c,float); r=np.broadcast_to(np.asarray(r,float),(3,)); R=np.eye(3) if R is None else R
    def f(P):
        q=(P-c)@R; k0=np.linalg.norm(q/r,axis=1); k1=np.linalg.norm(q/(r*r),axis=1)
        return np.where(k1<1e-9,-r.min(),k0*(k0-1)/np.maximum(k1,1e-9))
    return f
def cap(a,b,ra,rb=None):
    a=np.asarray(a,float); b=np.asarray(b,float); rb=ra if rb is None else rb; ab=b-a; L=max(ab@ab,1e-12)
    def f(P):
        t=np.clip((P-a)@ab/L,0,1); return np.linalg.norm(P-a-t[:,None]*ab,axis=1)-(ra+(rb-ra)*t)
    return f
def box(c,h,r=0,R=None):
    c=np.asarray(c,float); h=np.asarray(h,float); R=np.eye(3) if R is None else R
    def f(P):
        q=np.abs((P-c)@R)-(h-r); return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-r
    return f
def cyl(a,b,ra,rb=None,r=0):
    """flat-capped cone"""
    a=np.asarray(a,float); b=np.asarray(b,float); rb=ra if rb is None else rb; d=norm(b-a); L=np.linalg.norm(b-a)
    def f(P):
        q=P-a; y=q@d; x=np.linalg.norm(q-y[:,None]*d,axis=1); R=ra+(rb-ra)*np.clip(y/L,0,1)
        dx=(x-R)/np.sqrt(1+((rb-ra)/L)**2)+r; dy=np.maximum(-y,y-L)+r
        return np.minimum(np.maximum(dx,dy),0)+np.hypot(np.maximum(dx,0),np.maximum(dy,0))-r
    return f
def torus(c,R0,r,n=(0,1,0)):
    c=np.asarray(c,float); n=norm(n)
    def f(P):
        q=P-c; y=q@n; x=np.linalg.norm(q-y[:,None]*n,axis=1); return np.hypot(x-R0,y)-r
    return f
def plane(p,n):
    p=np.asarray(p,float); n=norm(n); return lambda P:(P-p)@n
def spline(pts,n=20):
    """Catmull-Rom through pts"""
    p=np.asarray(pts,float); q=np.vstack([2*p[0]-p[1],p,2*p[-1]-p[-2]]); o=[]
    m=len(p)-1
    for t in np.linspace(0,m,n):
        i=min(int(t),m-1); u=t-i; a,b,c,d=q[i:i+4]
        o.append(.5*((2*b)+(-a+c)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u**3))
    return np.array(o)
def tube(pts,rad,n=18,smooth=True):
    """round tube through points with radius profile (list, interpolated)"""
    p=spline(pts,n) if smooth else np.asarray(pts,float); m=len(p)
    rad=np.interp(np.linspace(0,1,m),np.linspace(0,1,len(rad)),rad)
    segs=[cap(p[i],p[i+1],rad[i],rad[i+1]) for i in range(m-1)]
    def f(P):
        d=segs[0](P)
        for s in segs[1:]: d=np.minimum(d,s(P))
        return d
    return f
def lock(pts,w,th,face=(0,0,1),n=14,prof=(.55,1,.95,.7,.05)):
    """tapered flattened lock (hair, tufts, ribbon): elliptic section w x th"""
    p=spline(pts,n); W=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(prof)),prof)
    face=np.asarray(face,float); items=[]
    for i in range(n-1):
        d=p[i+1]-p[i]; y=norm(d); z=norm(face-(face@y)*y); x=np.cross(y,z); items.append((p[i],d,d@d,x,z,W[i],W[i+1]))
    def f(P):
        D=None
        for a,d,L,x,z,w0,w1 in items:
            q=P-a; t=np.clip(q@d/L,0,1); q=q-t[:,None]*d; s=(w0+(w1-w0)*t)
            k=np.sqrt((q@x/w)**2+(q@z/th)**2+((q@d)/np.sqrt(L)/th)**2); v=(k-s)*min(w,th)*.9
            D=v if D is None else np.minimum(D,v)
        return D
    return f
# ---- meshing
def evalf(f,P,ch=400000):
    if len(P)<=ch: return f(P)
    return np.concatenate([f(P[i:i+ch]) for i in range(0,len(P),ch)])
def grad(f,P,e):
    k=np.array([[1,-1,-1],[-1,-1,1],[-1,1,-1],[1,1,1]],float); g=np.zeros_like(P)
    for v in k: g+=v*evalf(f,P+v*e)[:,None]
    return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-12)
def mesh(f,lo,hi,res=120,ao=None,ao_r=.12,proj=2):
    lo=np.asarray(lo,float); hi=np.asarray(hi,float); h=(hi-lo).max()/res; k=4
    n=np.ceil((hi-lo)/h/k).astype(int)+1
    ax=[lo[i]+np.arange(n[i])*h*k for i in range(3)]
    C=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3)
    dc=evalf(f,C).reshape(n)
    N=(n-1)*k+1
    from scipy.ndimage import zoom
    near=np.abs(dc)<h*k*2.4
    # expand to cells
    cell=np.zeros(n-1,bool)
    for dx in(0,1):
        for dy in(0,1):
            for dz in(0,1): cell|=near[dx:n[0]-1+dx,dy:n[1]-1+dy,dz:n[2]-1+dz]
    fx=[np.minimum(np.arange(N[i])//k,n[i]-2) for i in range(3)]
    mask=cell[np.ix_(*fx)]
    # include far faces of near cells
    for a in range(3):
        m2=np.roll(mask,1,a); s=[slice(None)]*3; s[a]=0; m2[tuple(s)]=False; mask|=m2
    ni=[np.minimum((np.arange(N[i])+k//2)//k,n[i]-1) for i in range(3)]
    vol=np.sign(dc[np.ix_(*ni)])*h*k; vol[vol==0]=h
    idx=np.argwhere(mask); vol[mask]=evalf(f,lo+idx*h)
    V,F,_,_=measure.marching_cubes(vol,0)
    V=lo+V*h
    for _ in range(proj):
        d=evalf(f,V); g=grad(f,V,h*.4); V=V-np.clip(d,-h,h)[:,None]*g*.8
    Nn=grad(f,V,h*.9)
    # skimage orientation: make faces point outward
    fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])
    if (fn*Nn[F[:,0]]).sum()<0: F=F[:,::-1]
    return V,Nn,F.copy()
def bake_ao(scene,V,N,r=.14,steps=5,lo=.25):
    """AO from distance field: march along the normal and compare"""
    occ=np.zeros(len(V)); w=1.0; tot=0
    for i in range(1,steps+1):
        t=r*(i/steps)**1.4; d=evalf(scene,V+N*t); occ+=w*np.clip((t-d)/t,0,1); tot+=w; w*=.8
    return np.clip(1-occ/tot*1.15,lo,1)
def sweep(pts,w,t,n=40,up=(0,1,0),prof=None,seg=8,twist=0,closed=False,thp=None,smooth=True):
    """strip/tube mesh: superellipse section w (side) x t (up)"""
    p=spline(pts,n) if smooth else np.asarray(pts,float); n=len(p); T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)
    prof=np.ones(2) if prof is None else np.asarray(prof,float); W=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(prof)),prof)
    H=W if thp is None else np.interp(np.linspace(0,1,n),np.linspace(0,1,len(thp)),thp)
    u=np.asarray(up,float); a=np.linspace(0,2*np.pi,seg,endpoint=False); V=[];UV=[]
    for i in range(n):
        z=u-(u@T[i])*T[i]; z=z/max(np.linalg.norm(z),1e-6); u=z if twist==0 else u; x=np.cross(T[i],z)
        th=twist*i/(n-1); x,z=np.cos(th)*x+np.sin(th)*z,-np.sin(th)*x+np.cos(th)*z
        V.append(p[i]+np.outer(np.cos(a)*w*W[i],x)+np.outer(np.sin(a)*t*H[i],z))
    V=np.concatenate(V); F=[]
    for i in range(n-1):
        for j in range(seg):
            k=(j+1)%seg; a0,b0,c0,d0=i*seg+j,i*seg+k,(i+1)*seg+j,(i+1)*seg+k; F+=[[a0,c0,b0],[b0,c0,d0]]
    c1=len(V); V=np.vstack([V,p[0],p[-1]])
    for j in range(seg):
        k=(j+1)%seg; F.append([c1,j,k]); F.append([c1+1,(n-1)*seg+k,(n-1)*seg+j])
    F=np.array(F); return V,normals(V,F),F
def normals(V,F):
    fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V)
    for i in range(3): np.add.at(N,F[:,i],fn)
    # orient outward (closed-ish shapes)
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12); return N
def flat(V,F,smooth_deg=None):
    """split vertices per face for hard edges"""
    V2=V[F].reshape(-1,3); F2=np.arange(len(V2)).reshape(-1,3); fn=np.cross(V2[1::3]-V2[0::3],V2[2::3]-V2[0::3]); fn/=np.maximum(np.linalg.norm(fn,axis=1,keepdims=True),1e-12)
    return V2,np.repeat(fn,3,0),F2
def ik(a,b,l1,l2,pole):
    """elbow/knee position"""
    a=np.asarray(a,float); b=np.asarray(b,float); d=b-a; L=np.linalg.norm(d); L2=min(L,(l1+l2)*.999); y=d/L
    x=(l1*l1-l2*l2+L2*L2)/(2*L2); h=np.sqrt(max(l1*l1-x*x,0)); p=np.asarray(pole,float); p=p-(p@y)*y; p=p/max(np.linalg.norm(p),1e-9)
    return a+y*x+p*h
def srgb(h):
    if isinstance(h,str): h=h.lstrip('#'); c=np.array([int(h[i:i+2],16) for i in(0,2,4)])/255
    else: c=np.asarray(h,float)
    return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def lerp(a,b,t): t=np.asarray(t); return a*(1-t[...,None])+b*t[...,None]
def noise3(P,freq=1.0,seed=0):
    """value noise, cheap"""
    q=P*freq+seed*17.13; i=np.floor(q).astype(np.int64); f=q-i; f=f*f*(3-2*f)
    def h(a):
        n=(a[:,0]*374761393+a[:,1]*668265263+a[:,2]*2147483647+seed*1274126177)&0xffffffff; n=((n^(n>>13))*1274126177)&0xffffffff; return ((n^(n>>16))&0xffff)/65535.
    r=0
    for dx in(0,1):
        for dy in(0,1):
            for dz in(0,1):
                w=(f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1])*(f[:,2] if dz else 1-f[:,2]); r=r+w*h(i+np.array([dx,dy,dz]))
    return r
def fbm(P,freq,oct=4,seed=0):
    r=0;a=.5;t=0
    for o in range(oct): r=r+a*noise3(P,freq,seed+o); t+=a; a*=.5; freq*=2.03
    return r/t
