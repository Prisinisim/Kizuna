"""What a spirit wears once its tale takes shape: guardian (rope, plates, crest), wildfire (mane of flame),
trickster (scarf, festival mask, leaf). Fitted to each finished spirit by measuring its mesh."""
import os; os.environ.setdefault('Q','.62'); os.environ.setdefault('J','1')
import struct,json,sys
from kit import *
from body import rope,bell
from spirits import leafm
H_=lambda s:srgb(s)
Y=A(0,1,0)
def load(n):
    b=open(f'{OUT}/{n}.kzm','rb').read(); L=struct.unpack('<I',b[:4])[0]; h=json.loads(b[4:4+L]); V=np.frombuffer(b,'<f4',h['n']*3,4+L).reshape(-1,3).astype(float); J=np.frombuffer(b,'u1',h['n']*4,4+L+h['n']*(12+12+4+4)).reshape(-1,4); return h,V,J[:,0],J[:,1]/255.
# ring: centre, normal, joint. head: centre, size, joint. brow: height of the crest on the front of the head. mask: side of the head (x,y,z, yaw, roll, size)
C=dict(
 kohaku=dict(ring=((0,.475,.115),(0,.86,.50)),head=((0,.640,.215),.235),brow=.80,mask=((-.165,.835,.165),-38,24,.105),pad=.050,sh=1.,hot=0,leaf=(.03,.895,.20),box=.172),
 hinoko=dict(ring=((0,.445,.100),(0,.90,.44)),head=((0,.590,.135),.255),brow=.765,mask=((-.205,.745,.14),-44,24,.105),pad=.036,sh=.95,hot=1,leaf=None,box=.165),
 kappachi=dict(ring=((0,.372,.02),(0,1,.06)),head=((0,.570,.03),.255),brow=.700,mask=((-.215,.70,.13),-52,20,.105),pad=.022,sh=.95,hot=0,leaf=None),
 tsuchimaru=dict(ring=((0,.360,.05),(0,1,.10)),head=((0,.545,.075),.250),brow=.700,mask=((-.180,.715,.17),-42,22,.105),pad=.050,sh=1.,hot=0,leaf=None),
 takosuzume=dict(ring=((0,.395,.05),(0,1,.0)),head=((0,.52,.05),.20),brow=.640,mask=((-.125,.665,.10),-38,24,.090),pad=.016,sh=.8,hot=0,leaf=(.02,.72,.05),j='body',jh='body',box=.17),
 chochinbo=dict(ring=((0,.180,.0),(0,1,.0)),head=((0,.55,.0),.27),brow=.815,mask=((-.17,.80,.13),-40,18,.110),pad=.016,sh=1.,hot=0,leaf=None,j='body',jh='body',box=.30,ty=.02),
 ishikoma=dict(ring=((0,.465,.125),(0,.88,.48)),head=((0,.625,.165),.235),brow=.770,mask=((-.165,.80,.17),-42,22,.105),pad=.040,sh=1.,hot=0,leaf=(.02,.86,.17),box=.178),
 toribi=dict(ring=((0,.235,.0),(0,1,.0)),head=((0,.36,.0),.27),brow=.545,mask=((-.165,.555,.13),-42,24,.100),pad=.018,sh=.9,hot=1,leaf=None,j='body',jh='body',box=.26),
 namazubo=dict(ring=((0,.33,-.12),(0,.25,1)),head=((0,.36,.05),.30),brow=.590,mask=((-.20,.585,.13),-40,24,.105),pad=.018,sh=.9,hot=0,leaf=None,j='body',jh='body',box=.34),
 kamaita=dict(ring=((0,.585,.055),(0,1,.10)),head=((0,.735,.095),.205),brow=.855,mask=((-.150,.865,.12),-42,24,.092),pad=.040,sh=.85,hot=0,leaf=(.02,.925,.10)),
 tsukiusa=dict(ring=((0,.365,.04),(0,.97,.22)),head=((0,.520,.050),.235),brow=.690,mask=((-.185,.665,.12),-46,22,.100),pad=.028,sh=.9,hot=0,leaf=None))
class Fit:
    def __init__(s,n):
        s.n=n; s.c=C[n]; s.h,s.V,s.j,_=load(n); jn=[q['name'] for q in s.h['joints']]; s.jb=s.c.get('j','body'); s.jh=s.c.get('jh','head')
        keep=[i for i,q in enumerate(jn) if q in('body','head')]; s.core=s.V[np.isin(s.j,keep)]
        s.cn,s.nn=A(*s.c['ring'][0]),norm(A(*s.c['ring'][1])); s.X=A(1,0,0); s.Z=norm(np.cross(s.X,s.nn)); s.Z=s.Z if s.Z[2]>0 or abs(s.Z[2])<.3 and s.Z[1]>0 else -s.Z
        a=np.linspace(0,2*np.pi,48,endpoint=False); q=s.core-s.cn; h=q@s.nn; m=np.abs(h)<.030; x=q[m]@s.X; z=q[m]@s.Z; r=np.hypot(x,z); an=np.arctan2(x,z); lim=s.c.get('box',.26); R=[]
        for t in a:
            d=np.abs((an-t+np.pi)%(2*np.pi)-np.pi); k=(d<.16)&(r<lim); R.append(r[k].max() if k.any() else np.nan)
        R=np.array(R); i=np.arange(48); ok=~np.isnan(R); R=np.interp(i,i[ok],R[ok],period=48) if ok.any() else np.full(48,.14)
        for _ in range(3): R=np.maximum(R,(np.roll(R,1)+np.roll(R,-1))/2)
        for _ in range(4): R=(np.roll(R,1)+R*2+np.roll(R,-1))/4
        s.a=a; s.R=R+s.c['pad']*.55
    def at(s,t,o=0.,h=0.):
        """a point around the neck: t=0 front, + to the spirit's left; o outward, h along the neck"""
        t=np.asarray(t,float); r=np.interp(t%(2*np.pi),np.r_[s.a,2*np.pi],np.r_[s.R,s.R[0]])+o; return s.cn+np.multiply.outer(np.sin(t)*r,s.X)+np.multiply.outer(np.cos(t)*r,s.Z)+np.multiply.outer(np.zeros_like(t)+h,s.nn)
    def out(s,t): return norm(np.sin(t)*s.X+np.cos(t)*s.Z)
    def front(s,x,y,jh=True):
        """how far forward the head reaches at (x,y)"""
        V=s.core; m=(np.abs(V[:,0]-x)<.03)&(np.abs(V[:,1]-y)<.03); return V[m][:,2].max() if m.any() else s.c['head'][0][2]+s.c['head'][1]*.8
def grid(P,th=.004,up=None):
    """a sheet from a grid of points, with a back"""
    n,m=P.shape[:2]; V=P.reshape(-1,3); i=np.arange(n*m).reshape(n,m); a,b,c,d=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,:-1].ravel(),i[1:,1:].ravel(); F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,d],1)]); N=normals(V,F)
    if up is not None and (N@np.asarray(up,float)).sum()<0: N=-N; F=F[:,::-1]
    return np.vstack([V+N*th/2,V-N*th/2]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+len(V)])
def flame(b,d,h,w,curl=(0,.35,0),n=9,m=8):
    """a rounded tongue of fire from b along d, curling up"""
    d=norm(A(*d)); t=np.linspace(0,1,n+1); r=np.interp(t,[0,.12,.32,.55,.8,1],[.35,.85,1.,.72,.30,.0])*w; c=A(*b)+np.outer(t*h,d)+np.outer(t**2*h,A(*curl)); T=np.gradient(c,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); X=np.cross(T,A(.13,.2,1.)); X/=np.linalg.norm(X,axis=1,keepdims=True); Z=np.cross(X,T); a=np.arange(m)/m*2*np.pi
    V=np.concatenate([c[i]+np.outer(np.cos(a),X[i])*r[i]+np.outer(np.sin(a),Z[i])*r[i] for i in range(n+1)]); i=np.arange(n*m).reshape(n,m); j=np.roll(i,-1,1); F=np.concatenate([np.stack([i,i+m,j],-1).reshape(-1,3),np.stack([j,i+m,j+m],-1).reshape(-1,3)]); N=normals(V,F); C=np.repeat(c,m,0)
    if ((V-C)*N).sum()<0: N=-N; F=F[:,::-1]
    return (V,N,F),np.repeat(t,m)
def fcol(t,cs): a,b,c=[H_(x) for x in cs]; return lerp(lerp(np.tile(a,(len(t),1)),b,ss(.05,.42,t)),c,ss(.40,.92,t))
FIRE=('#fff2a8','#ff9a1c','#f0301e'); BLUE=('#f4fdff','#4fc4ff','#3a50f0')
GOLD='#e8b23c'; INK_='#27408f'
def model(f,k):
    M=Model(f'w_{f.n}_{k}'); M.joints=f.h['joints']; M.info={}; M.ground=False; M.top=0; return M
def guardian(f):
    M=model(f,'guardian'); s=f.c['sh']; a=np.linspace(0,2*np.pi,25); q=f.at(a,.010)
    for m_,cc in rope(q,.027*s,9,1,2,110,seg=7): M.raw('rope',m_,INK_ if cc==1 else '#fff6df','cloth',gloss=.25,j=f.jb,ao=False)
    fr=f.at(0.,.030); bell(M,fr+A(0,-.040*s,.012),.040*s,f.jb,GOLD)
    for m in(-1,1):   # three lacquered plates over each shoulder
        for i in range(3):
            t0=m*np.pi/2; u=np.linspace(-.52,.52,11); v=np.linspace(0,1,6); P=np.zeros((6,11,3)); D=f.out(t0)
            for vi,vv in enumerate(v):
                w=(1+.10*i)*(1-.0*vv); p=f.at(t0+u*w,.018+.012*i,0); P[vi]=p+np.outer(np.ones(11),D*(.036+.020*i+.016*vv)*s*1.1-Y*((.010+.052*i)+.066*vv)*s+Y*.030*s)-np.outer((u/.52)**2,D)*.018*s
            V,N,F=grid(P,.012*s,D+Y*.5); vv=np.tile(np.repeat(v,11),2); uu=np.tile(np.tile(np.abs(u)/.52,6),2); C_=lerp(np.tile(H_('#2f55c4'),(len(V),1)),H_(INK_),.55*(1-vv)); g=np.maximum(ss(.70,.82,vv),ss(.86,.93,uu)); M.raw('plate',(V,N,F),lerp(C_,H_(GOLD)*1.05,g),'plain',gloss=lambda V,N:np.full(len(V),.62),j=f.jb,ao=False)
        for x in(-.22,.22): M.raw('cord',sweep(np.array([f.at(m*np.pi/2+x*m,.055,.018),f.at(m*np.pi/2+x*m,.085+.02*s,-.02),f.at(m*np.pi/2+x*m,.120*s,-.085*s)]),.006,.006,8,seg=5),'#e0392d','cloth',j=f.jb,ao=False)
    y=f.c['brow']; hu=f.c['head'][1]; z=f.front(0,y)+.010+f.c['pad']*.25; o=A(0,y,z); hs=[clump([o+A(m*.010,.0,.0),o+A(m*.062,.018,-.004)*s,o+A(m*.108,.075,-.018)*s,o+A(m*.100,.165,-.030)*s],.022*s,.012,(0,.1,1),(.9,1.15,.95,.55,.04),n=16,m=8) for m in(-1,1)]
    M.raw('crest',join(hs),GOLD,'metal',gloss=.60,j=f.jh,ao=False); M.add('disc',U(.003,ell(o+A(0,.004,.004),(.036*s,.036*s,.014)),torus(o+A(0,.004,.008),.034*s,.007,A(0,0,1))),lambda V,N:lerp(np.tile(H_('#e0392d'),(len(V),1)),H_(GOLD),ss(.024*s,.029*s,np.hypot(V[:,0]-o[0],V[:,1]-o[1]-.004))),'metal',o-.06,o+.06,40,420,gloss=.6,j=f.jh,ao=False)
    return M
def wildfire(f):
    M=model(f,'wildfire'); s=f.c['sh']; cs=BLUE if f.c['hot'] else FIRE; rg=np.random.default_rng(5); jb,jh=f.jb,f.jh
    def put(b,d,h,w,j,curl=(0,.35,0),e=.62):
        m_,t=flame(b,d,h,w,curl); M.raw('fl',m_,fcol(t,cs),'glow',emis=np.interp(t,[0,1],[e*1.25,e]).__getitem__ if False else (lambda V,N,t=t:np.interp(t,[0,1],[e*1.25,e])),j=j,ao=False,wind=lambda V,t=t:.45*t**2)
    for row,(k,h,o,up) in enumerate(((15,.165,.006,.45),(12,.215,-.010,1.0))):   # a burning mane
        for i in range(k):
            t=(i+.5*row)/k*2*np.pi; bk=.5-.5*np.cos(t); hh=h*s*(.62+.62*bk)*(.88+.24*rg.random()); d=f.out(t)*(1.05-.35*row)+Y*(up*(.25+.75*bk))-(Y*.45*(1-bk) if row==0 else 0); put(f.at(t,o,.010*row),d,hh,.041*s*(.85+.35*bk),jb)
    H=A(*f.c['head'][0]); hu=f.c['head'][1]; y=f.c['brow']; V=f.core
    for x,hh,l in((0,.24,0),(.058,.18,.32),(-.058,.18,-.32),(.108,.12,.6),(-.108,.12,-.6)):   # and a crest on the head
        zz=H[2]-hu*.10; m=(np.abs(V[:,0]-x*s)<.028)&(np.abs(V[:,2]-zz)<.05); ty=V[m][:,1].max() if m.any() else y+.05
        if f.n in('chochinbo','kappachi','namazubo'): zz=H[2]-hu*.62; ty=H[1]+hu*.74; x*=1.6
        put(A(x*s,ty-.018,zz),A(l,1,-.22),hh*s*1.05,.044*s,jh,(0,.1,-.25))
    fr=f.at(0.,.020); M.add('gem',ell(fr+A(0,-.012,.010),(.026*s,.030*s,.018)),cs[1],'crystal',fr-.06,fr+.06,36,260,gloss=.8,emis=.45,j=jb,ao=False)
    return M
def trickster(f):
    M=model(f,'trickster'); s=f.c['sh']; jb,jh=f.jb,f.jh; TE,T2,CR=H_('#7a3fc0'),H_('#54258f'),H_('#ffe9b8')
    a=np.linspace(0,2*np.pi,49); w=np.array([-1,-.72,-.3,.3,.72,1.]); P=np.zeros((6,49,3))   # a soft scarf, rolled round the neck
    for i,h in enumerate(w): P[i]=f.at(a,.006+.024*s*np.sqrt(max(0,1-h*h*.96)),0)+np.outer(h*.036*s+.006*np.sin(a*5+i),f.nn)
    dots=lambda u,v:((np.hypot((u%1)-.5,(v%1)-.5)<.26)).astype(float)
    V,N,F=grid(P,.004,None); 
    if ((V[:len(V)//2]-f.cn)*N[:len(V)//2]).sum()<0: N=-N; F=F[:,::-1]
    uu=np.tile(np.tile(a/(2*np.pi)*15,6),2); vv=np.tile(np.repeat(w,49),2); C_=lerp(np.tile(TE,(len(V),1)),T2,.6*ss(.3,1.,np.abs(vv))); M.raw('scarf',(V,N,F),lerp(C_,CR,dots(uu,vv*.9+.5+.0*uu)*.95),'cloth',gloss=.15,j=jb,ao=False)
    ta=2.55; k=f.at(ta,.030); M.add('knot',ell(k,(.034*s,.030*s,.030*s)),TE,'cloth',k-.06,k+.06,36,260,j=jb,ao=False); D=f.out(ta)
    for q,(L,sd) in enumerate(((.30,.16),(.23,-.12))):   # its two ends stream out behind
        n=12; t=np.linspace(0,1,n); c=k+np.outer(t*L*s,norm(D+f.X*sd+A(0,-.15,0)))+np.outer(np.sin(t*4.2+q)*.022,Y)-np.outer(t**2*.10*s,Y); W=np.interp(t,[0,.2,1],[.018,.034,.046])*s; vv=np.linspace(-1,1,5); side=norm(np.cross(D,Y)); G=np.stack([c+np.outer(W*v,norm(side*.35+Y)) for v in vv],0); V,N,F=grid(G,.004); tt=np.tile(np.tile(t,5),2); v2=np.tile(np.repeat(vv,n),2); C_=lerp(np.tile(TE,(len(V),1)),T2,.35*np.abs(v2)); C_=lerp(C_,CR,np.maximum(dots(tt*L*17+.5,v2*.9+.5),ss(.90,.93,tt))); M.raw('tail',(V,N,F),C_,'cloth',gloss=.15,j=jb,ao=False,wind=lambda V,tt=tt:.75*tt**1.5)
    p,yw,rl,z=f.c['mask']; R=rot('y',yw)@rot('z',rl)@rot('x',-14); o=A(*p); W=lambda q:(np.asarray(q,float)*z)@R.T+o   # a festival mask, pushed up on the side of the head
    LO=lambda V:((V-o)@R)/z; sh=Shell(U(.10,ell((0,-.05,-.25),(.78,.92,.62)),ell((0,-.42,-.10),(.40,.42,.52))),.05); sh=smax_(sh,lambda P:-P[:,2]-.10); ea=[Sub(ell((m*.52,.86,-.05),(.24,.46,.11),rot('z',m*-16)),ell((m*.52,.84,.04),(.13,.30,.07),rot('z',m*-16)),.02) for m in(-1,1)]; sh=U(.05,sh,*ea)
    def mc(V,N): l=LO(V); ax=np.abs(l[:,0]); C_=np.tile(H_('#fffaf0'),(len(l),1)); C_=lerp(C_,H_('#e0392d'),(((np.hypot((ax-.52)/.12,(l[:,1]-.86)/.32)<1)&(l[:,2]>-.06))|(np.hypot(ax/.09,(l[:,1]-.46)/.26)<1)|(np.hypot((ax-.50)/.15,(l[:,1]+.36)/.10)<1)).astype(float)); return lerp(C_,H_('#b89f7a'),(l[:,2]<-.09)*.6)
    wf=lambda P:sh(((P-o)@R)/z)*z; M.add('mask',wf,mc,'plain',o-z*1.7,o+z*1.7,84,1900,gloss=.5,j=jh,ao=False)
    sf=U(.10,ell((0,-.05,-.25),(.83,.97,.67)),ell((0,-.42,-.10),(.45,.47,.57))); L=[]
    zz=lambda x,y:surf_z(sf,np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float)),1.5)
    for m in(-1,1): e=np.linspace(-1,1,7); L.append(clump(zz(m*.34+e*.17,.02+.11*(1-e*e)-.02)+A(0,0,.01),.045,.03,(0,0,1),(.3,1,1.2,1,.3),n=12,m=6))
    L.append(clump(zz(np.linspace(-.17,.17,7),-.58-.06*(1-np.linspace(-1,1,7)**2))+A(0,0,.01),.03,.03,(0,0,1),(.3,1,1,1,.3),n=12,m=6)); V,N,F=join(L); M.raw('face',(W(V),N@R.T,F),'#2a1a22','plain',gloss=.3,j=jh,ao=False)
    q=A(0,-.36,0); nz=zz(0,-.36)[0]; M.raw('nose',(lambda m_:(W(m_[0]),m_[1]@R.T,m_[2]))(clump([nz+A(-.05,0,.0),nz+A(0,.0,.04),nz+A(.05,0,.0)],.05,.05,(0,0,1),(.4,1,.4),n=8,m=7)),'#2a1a22','plain',gloss=.6,j=jh,ao=False)
    if f.c['leaf']:
        b=A(*f.c['leaf']); 
        for sd,l in((1,.115),(-1,.090)): V,N,F=leafm(b,A(sd*.8,.55,.15),(-sd*.4,1,.1),l*s,.030*s); M.raw('leaf',(V,N,F),lambda V,N:lerp(np.tile(H_('#5fc23a'),(len(V),1)),H_('#2f8a2a'),.4*(np.abs(V[:,0]-b[0])/.1)),'plain',gloss=.3,j=jh,ao=False)
    return M
def smax_(a,g): return lambda P:smax(a(P),g(P),.03)
def make(n,k): f=Fit(n); globals()[k](f).save()
if __name__=='__main__':
    ks=os.environ.get('K','guardian wildfire trickster').split()
    for n in sys.argv[1:] or C:
        for k in ks: make(n,k)
