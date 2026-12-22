"""Trees, bushes, grass and flowers: light meshes made of painted leaf clusters. python3 nature.py [names]"""
import sys, skia
from kit import *
from env import P_, two
# ---------------------------------------------------------------- the painted leaf sheet: 4x2 cells of 256
LC=dict(round=0,blossom=1,maple=2,pine=3,bamboo=4,solid=5,petal=6,ivy=7); LW,LH=1024,512
def leaf_sheet(path):
    S=skia.Surface(LW,LH); c=S.getCanvas(); c.clear(0); rng=np.random.default_rng(5)
    def g(v,h=0.): v=np.clip(v,0,1); return skia.Color(int(255*min(1,v*(1+h))),int(255*v),int(255*max(0,v*(1-h))),255)
    def leaf(kind,x,y,a,s,v,h):
        c.save(); c.translate(x,y); c.rotate(a); p=skia.Path(); hi=min(1,v*1.22)
        if kind=='round': p.moveTo(0,0); p.cubicTo(-s*.62,-s*.35,-s*.5,-s*1.05,0,-s*1.25); p.cubicTo(s*.5,-s*1.05,s*.62,-s*.35,0,0)
        elif kind=='bamboo': p.moveTo(0,0); p.cubicTo(-s*.26,-s*.5,-s*.2,-s*1.6,0,-s*2.3); p.cubicTo(s*.2,-s*1.6,s*.26,-s*.5,0,0)
        elif kind=='maple':
            for k,l in((-100,.62),(-52,.95),(0,1.2),(52,.95),(100,.62)):
                q=skia.Path(); q.moveTo(0,-s*.1); q.cubicTo(-s*.30*l,-s*.45*l,-s*.12,-s*.8*l,0,-s*1.15*l); q.cubicTo(s*.12,-s*.8*l,s*.30*l,-s*.45*l,0,-s*.1); q.transform(skia.Matrix.RotateDeg(k)); p.addPath(q)
        elif kind=='blossom':
            for k in range(5):
                q=skia.Path(); q.moveTo(0,0); q.cubicTo(-s*.62,-s*.35,-s*.42,-s*1.02,-s*.08,-s*.92); q.lineTo(0,-s*.80); q.lineTo(s*.08,-s*.92); q.cubicTo(s*.42,-s*1.02,s*.62,-s*.35,0,0); q.transform(skia.Matrix.RotateDeg(72*k)); p.addPath(q)
        c.drawPath(p,skia.Paint(AntiAlias=True,Shader=skia.GradientShader.MakeLinear([skia.Point(-s*.5,0),skia.Point(s*.5,-s)],[g(v*.80,h),g(hi,h)])))
        if kind in('round','bamboo'): c.drawLine(0,-s*.1,0,-s*(1.05 if kind=='round' else 2.0),skia.Paint(AntiAlias=True,Color=g(v*.74,h),StrokeWidth=s*.07))
        if kind=='blossom': c.drawCircle(0,0,s*.17,skia.Paint(AntiAlias=True,Color=skia.Color(255,120,140,255))); [c.drawCircle(s*.34*np.cos(t),s*.34*np.sin(t),s*.055,skia.Paint(AntiAlias=True,Color=skia.Color(255,214,206,255))) for t in np.arange(5)*1.257+.6]
        c.restore()
    for kind in('round','blossom','maple','pine','bamboo','petal','ivy'):
        i=LC[kind]; ox,oy=(i%4)*256+128,(i//4)*256+128; c.save(); c.clipRect(skia.Rect.MakeXYWH(ox-126,oy-126,252,252)); c.translate(ox,oy)
        if kind=='pine':
            for lay in range(3):
                for k in range(150):
                    a=rng.uniform(0,6.283); r0=rng.uniform(0,30); L=rng.uniform(70,118)*(1-.14*lay); v=.55+.17*lay+rng.uniform(-.1,.12); b=a+rng.uniform(-.35,.35); c.drawLine(np.cos(a)*r0,np.sin(a)*r0,np.cos(a)*r0*.3+np.cos(b)*L,np.sin(a)*r0*.3+np.sin(b)*L,skia.Paint(AntiAlias=True,Color=g(v,rng.uniform(-.1,.12)),StrokeWidth=rng.uniform(5,8),StrokeCap=skia.Paint.kRound_Cap))
        elif kind=='petal': leaf('blossom',0,24,0,96,.96,.02)
        else:
            K2='round' if kind=='ivy' else kind; n,R,s={'round':(64,84,34),'blossom':(46,86,27),'maple':(40,84,33),'bamboo':(40,60,31),'ivy':(26,86,30)}[kind]
            pts=[(rng.uniform(0,1)**.55*R,rng.uniform(0,6.283)) for _ in range(n)]; pts.sort(key=lambda t:-t[0])
            for j,(r,a) in enumerate(pts):
                t=j/n; v=.56+.36*t+rng.uniform(-.07,.07); hh=rng.uniform(-.06,.10)
                if kind=='blossom': v=.80+.18*t+rng.uniform(-.05,.05)
                hh=rng.uniform(-.06,.10) if kind!='blossom' else rng.uniform(-.02,.03)
                an=np.degrees(a)+90+rng.uniform(-50,50) if kind!='bamboo' else 180+rng.uniform(-62,62)
                leaf(K2,np.cos(a)*r*(.9),np.sin(a)*r*.9-(22 if kind=='bamboo' else 0),an,s*rng.uniform(.8,1.15),v,hh)
        c.restore()
    c.drawRect(skia.Rect.MakeXYWH(256,256,256,256),skia.Paint(Color=skia.ColorWHITE))
    im=S.makeImageSnapshot().toarray(colorType=skia.kRGBA_8888_ColorType).copy()
    # spread colour under the clear parts so edges never go dark
    from PIL import Image, ImageFilter
    a=im[...,3:4]/255.; rgb=im[...,:3]/255.; acc=rgb*a; w=a.copy()
    for r in(2,5,12,30):
        ac=np.stack([np.asarray(Image.fromarray((np.clip(rgb[...,k]*a[...,0],0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)))/255. for k in range(3)],-1); aw=np.asarray(Image.fromarray((a[...,0]*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)))[...,None]/255.
        m=w<.02; acc=np.where(m,ac,acc); w=np.where(m,aw,w)
    out=np.clip(acc/np.maximum(w,1e-3),0,1); Image.fromarray(np.dstack([(out*255).astype(np.uint8),im[...,3]])).save(path)
def luv(cell,u,v): i=LC[cell]; return np.stack([((i%4)+u)*256/LW,((i//4)+v)*256/LH],-1)
# ---------------------------------------------------------------- meshes. material: kind 9 = leaf (takes the plant's tint), else bark
class N_:
    def __init__(s,name): s.name=name; s.o=[]
    def add(s,V,N,F,C,kind=9,uv=None,wind=0.,gloss=.1):
        n=len(V); C=np.asarray(C,float); C=np.tile(C,(n,1)) if C.ndim==1 else C
        if C.shape[1]==3: C=np.c_[C,np.ones(n)]
        s.o.append((V,N,F,C,np.stack([np.full(n,gloss),np.zeros(n),np.full(n,(kind*16+8)/255.),np.zeros(n)+wind],1),np.zeros((n,4)),np.tile(luv('solid',.5,.5),(n,1)) if uv is None else uv))
    def save(s):
        r=[[] for _ in range(7)]; o=0
        for V,N,F,C,M,J,U in s.o:
            for i,x in enumerate((V,N,C,M,J,U,F+o)): r[i].append(x)
            o+=len(V)
        K=Model(s.name); K.write(s.name,[np.concatenate(x) for x in r])
def cards(M,cell,P,Nn,size,col,ctr,rng,wind=.3,tilt=.34,shn=None,flip=True,ao=None):
    """one square leaf cluster per point, facing roughly along Nn; lit as part of the whole crown"""
    n=len(P); Z=Nn+rng.normal(size=(n,3))*tilt; Z/=np.linalg.norm(Z,axis=1,keepdims=True); R=rng.normal(size=(n,3)); X=np.cross(R,Z); X/=np.linalg.norm(X,axis=1,keepdims=True); Y=np.cross(Z,X)
    if cell=='bamboo': Y=np.tile(A(0,1,0),(n,1))*1.-Z*Z[:,1:2]; Y/=np.linalg.norm(Y,axis=1,keepdims=True); X=np.cross(Y,Z)
    s=size*rng.uniform(.75,1.15,(n,1)); q=[(-1,-1),(1,-1),(1,1),(-1,1)]; V=np.stack([P+X*s*a*.5+Y*s*b*.5 for a,b in q],1).reshape(-1,3); uv=np.stack([np.tile(luv(cell,(a+1)/2*.98+.01,(1-b)/2*.98+.01),(n,1)) for a,b in q],1).reshape(-1,2)
    N=V-ctr; N=N/np.linalg.norm(N,axis=1,keepdims=True)*.75+np.repeat(Nn,4,0)*.45+A(0,.25,0); N/=np.linalg.norm(N,axis=1,keepdims=True)
    i=np.arange(n)[:,None]*4; F=np.concatenate([i+[0,1,2],i+[0,2,3]]); C=np.repeat(col,4,0) if np.ndim(col)==2 else np.tile(col,(4*n,1)); a=np.ones(4*n) if ao is None else np.repeat(ao,4)
    M.add(V,N,F,np.c_[C,a],9,uv,wind)
def blob(M,c,r,col,rng,sub=1,ao=.45):
    import itertools
    t=(1+5**.5)/2; V=np.array([(-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1)],float); V/=np.linalg.norm(V[0]); F=np.array([(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)])
    for _ in range(sub):
        VV=list(V); E={}
        def m(a,b):
            k=(min(a,b),max(a,b))
            if k not in E: v=(VV[a]+VV[b])/2; E[k]=len(VV); VV.append(v/np.linalg.norm(v))
            return E[k]
        F=np.array([x for a,b,c_ in F for x in((a,m(a,b),m(a,c_)),(b,m(b,c_),m(a,b)),(c_,m(a,c_),m(b,c_)),(m(a,b),m(b,c_),m(a,c_)))]); V=np.array(VV)
    N=V.copy(); W=c+V*r*(1+.0*rng.normal(size=(len(V),1))); M.add(W,N,F,np.c_[np.tile(col,(len(V),1)),ao+.25*np.clip(V[:,1],-1,1)],9)
def limb(M,pts,r0,r1,n=7,seg=7,col='bark',prof=None):
    V,N,F,*_=sweep(pts,r0,r0,n,seg=seg,prof=np.linspace(1,r1/r0,n) if prof is None else prof); fr=fbm(V*A(3,.8,3),2.2,3,5)
    M.add(V,N,F,np.c_[srgb(P_.get(col,col))*(.65+.6*fr)[:,None],ss(-.05,.35,V[:,1])*.4+.6],6)
def crown(M,cell,blobs,dens,size,col,rng,core=.80,wind=.3,dark=.36,ctr=None,lowcut=-.55):
    B=[(A(*c),A(*r)) for c,r in blobs]; ctr=np.mean([c for c,_ in B],0)-A(0,.25,0) if ctr is None else ctr; y0=min(c[1]-r[1] for c,r in B); y1=max(c[1]+r[1] for c,r in B); col=np.asarray(col)
    for c,r in B:
        blob(M,c,r*core,col*dark,rng); n=max(10,int(dens*(r[0]*r[2])**.5*max(r)*42)); i=np.arange(n)+.5; ph=np.arccos(1-2*i/n); th=np.pi*(1+5**.5)*i; d=np.stack([np.cos(th)*np.sin(ph),np.cos(ph),np.sin(th)*np.sin(ph)],1); d=d[d[:,1]>lowcut]; P=c+d*r
        ins=np.zeros(len(P),bool)
        for c2,r2 in B:
            if c2 is not c: ins|=(((P-c2)/(r2*.80))**2).sum(1)<1
        P,d=P[~ins],d[~ins]
        if not len(P): continue
        t=(P[:,1]-y0)/(y1-y0); C=col*(.72+.42*t+rng.uniform(-.09,.09,len(P)))[:,None]; Nn=d/r; Nn/=np.linalg.norm(Nn,axis=1,keepdims=True); cards(M,cell,P,Nn,size,C,ctr,rng,wind,ao=np.clip(.55+.5*t+.15*d[:,1],.3,1))
def broad(name,cell,seed,H=1.0,R=.95,col=(1,1,1),dens=2.1,size=.62,low=False,dark=.36,core=.80):
    M=N_(name); g=np.random.default_rng(seed); lean=g.uniform(-.12,.12,2); top=A(lean[0]*2,H+.35,lean[1]*2); limb(M,[(0,-.05,0),(lean[0]*.4,H*.35,lean[1]*.4),(lean[0],H*.75,lean[1]),top],.17,.09,8,8,prof=np.array([1.55,1.08,.95,.9,.86,.8,.7,.55]))
    for k in range(4): a=k*np.pi/2+.4; limb(M,[(np.cos(a)*.05,.16,np.sin(a)*.05),(np.cos(a)*.20,.05,np.sin(a)*.20),(np.cos(a)*.34,-.04,np.sin(a)*.34)],.07,.03,4,5)
    bl=[(top+A(0,.42,0),(R*.72,R*.60,R*.72))]; n=5
    for k in range(n):
        a=k*2*np.pi/n+g.uniform(-.25,.25); q=R*g.uniform(.52,.64); y=H+.38+g.uniform(-.14,.20); c=A(np.cos(a)*q+lean[0],y,np.sin(a)*q+lean[1]); rr=R*g.uniform(.46,.58); bl.append((c,(rr,rr*.80,rr))); limb(M,[(lean[0],H*.70,lean[1]),(np.cos(a)*q*.4+lean[0],H*.86,np.sin(a)*q*.4+lean[1]),c-A(0,.1,0)],.075,.035,5,5)
    crown(M,cell,bl,dens,size,col,g,core,dark=dark); return M
def pine(name,seed,H=2.6,R=.92):
    M=N_(name); g=np.random.default_rng(seed); b=g.uniform(-.18,.18); pts=[(0,-.05,0),(b*.7,H*.25,0),(-b*.5,H*.55,.05),(b*.4,H*.82,0),(0,H,0)]; limb(M,pts,.16,.05,10,8,prof=np.linspace(1.3,.35,10)); sp=spline(pts,41); bl=[]
    for k,(t,q) in enumerate(((.34,1.),(.50,.86),(.66,.70),(.82,.50),(.98,.34))):
        c=sp[int(t*40)]; m=3 if k<2 else(2 if k<4 else 1)
        for j in range(m):
            a=j*2*np.pi/m+k*1.3+g.uniform(-.2,.2); o=R*q*(.52 if m>1 else 0); e=c+A(np.cos(a)*o,.05,np.sin(a)*o); r=R*q*(.52 if m>1 else .85); bl.append((e,(r,.19,r)))
            if m>1: limb(M,[c-A(0,.08,0),(c+e)/2,e-A(0,.06,0)],.05,.025,4,5)
    for c,r in bl: crown(M,'pine',[(c,r)],2.6,.50,A(1,1,1)*(.86+.12*(c[1]/H)),g,.80,.12,.5,ctr=c-A(0,.55,0),lowcut=-.25)
    return M
def bamboo(name,seed,n=5,H=3.2):
    M=N_(name); g=np.random.default_rng(seed)
    for k in range(n):
        a=k*2.4+g.uniform(-.3,.3); r=.12+.30*(k/n)**.5; x,z=np.cos(a)*r,np.sin(a)*r; h=H*g.uniform(.78,1.08); b=A(np.cos(a),0,np.sin(a))*g.uniform(.10,.32); pt=lambda t:A(x,h*t,z)+b*t*t; m=8; prev=None; rr=.045*g.uniform(.85,1.15); cc=srgb(['#86ad45','#9cbc52','#76a040'][k%3])
        V=[];C=[]
        for i in range(m):
            for q,sc in((i/m+.004,1.18),(i/m+.02,.98),((i+1)/m-.006,.98)):
                p=pt(q); a_=np.linspace(0,2*np.pi,6,endpoint=False); V.append(p+np.stack([np.cos(a_),0*a_,np.sin(a_)],1)*rr*sc*(1-.35*q)); C.append(np.tile(np.r_[cc*(1.25 if sc>1 else .92),1],(6,1)))
        V=np.array(V); L=len(V); N=V-V.mean(1,keepdims=True); N/=np.linalg.norm(N,axis=2,keepdims=True); i=np.arange((L-1)*6).reshape(L-1,6); j=np.roll(i,-1,1); F=np.concatenate([np.stack([i,j,i+6],-1).reshape(-1,3),np.stack([j,j+6,i+6],-1).reshape(-1,3)]); M.add(V.reshape(-1,3),N.reshape(-1,3),F[:,::-1],np.concatenate(C),0,gloss=.35)
        P=[];D=[]
        for i in range(9):
            t=g.uniform(.42,1.0); aa=g.uniform(0,6.283); d=A(np.cos(aa),.15,np.sin(aa)); P.append(pt(t)+d*g.uniform(.12,.34)); D.append(d)
        P=np.array(P); cards(M,'bamboo',P,norm(np.array(D)),.60,np.tile(A(1,1,1),(len(P),1))*(.75+.32*P[:,1:2]/H),A(0,H*.5,0),g,.5,.35,ao=np.clip(.5+.5*P[:,1]/H,0,1))
    return M
def bush(name,cell,seed,R=.42,extra=None):
    M=N_(name); g=np.random.default_rng(seed); bl=[((0,R*.62,0),(R,R*.72,R))]+[((np.cos(a)*R*.7,R*.45,np.sin(a)*R*.7),(R*.62,R*.52,R*.62)) for a in(.4,2.6,4.5)]; crown(M,cell,bl,3.4,.40,(1,1,1),g,.85,.15,lowcut=-.2)
    if extra:
        P=[];D=[]
        for i in range(12): d=norm(g.normal(size=3)*A(1,.7,1)+A(0,.6,.25)); P.append(A(0,R*.5,0)+d*A(R*1.12,R*.85,R*1.12)); D.append(d)
        n0=len(M.o); cards(M,'petal',np.array(P),np.array(D),.13,srgb(extra),A(0,0,0),g,.15,.25); o=list(M.o[-1]); o[4]=o[4].copy(); o[4][:,2]=(0*16+8)/255.; M.o[-1]=tuple(o)
    return M
# grass is one cell of separate blades; each cell of the map gets one, turned
def grass(name,seed,n=110,h=(.10,.24),w=.030,tuft=.6,tall=False):
    M=N_(name); g=np.random.default_rng(seed); k=int(n*tuft); T=g.uniform(-.5,.5,(max(1,k//9),2)); p=np.vstack([T[g.integers(0,len(T),k)]+g.normal(size=(k,2))*.045,g.uniform(-.5,.5,(n-k,2))]); H=g.uniform(*h,n)*np.r_[np.full(k,1.25),np.full(n-k,.85)]
    a=g.uniform(0,6.283,n); f=g.uniform(-.9,.9,n); X=np.stack([np.cos(f),0*f,np.sin(f)],1); L=np.stack([np.cos(a),0*a,np.sin(a)],1)*(H*g.uniform(.15,.55,n))[:,None]; B=np.c_[p[:,0],np.zeros(n),p[:,1]]; W=w*g.uniform(.7,1.3,n)[:,None]*(1.5 if tall else 1)
    up=A(0,1,0); V=np.stack([B-X*W*.5,B+X*W*.5,B+L*.32+up*(H*.55)[:,None]+X*W*.42,B+L*.32+up*(H*.55)[:,None]-X*W*.42,B+L+up*(H*(.96))[:,None]],1); i=np.arange(n)[:,None]*5; F=np.concatenate([i+[0,1,2],i+[0,2,3],i+[3,2,4]]); tv=g.uniform(.86,1.14,(n,1)); hue=g.uniform(0,1,(n,1))
    c0=srgb('#4e8f2c'); c1=srgb('#79bf3c'); c2=srgb('#b4e060'); 
    if tall: c0,c1,c2=srgb('#0f4a44'),srgb('#1f7a62'),srgb('#4fb98a')   # wild grass: deep blue-green, nothing like the lawn
    C=np.stack([np.tile(c0,(n,1)),np.tile(c0,(n,1)),np.tile(c1,(n,1)),np.tile(c1,(n,1)),np.tile(c2,(n,1))*(.85+.3*hue)],1)*tv[:,None]; wi=np.tile([0,0,.35,.35,1.],n)*(H.repeat(5)/.3)*.5; N=np.tile(A(0,1,.0),(n*5,1))+np.repeat(L,5,0)*1.2; N/=np.linalg.norm(N,axis=1,keepdims=True)
    M.add(V.reshape(-1,3),N,F,np.c_[C.reshape(-1,3),np.ones(n*5)],9,wind=np.clip(wi,0,1))
    if tall:   # pale plumes on thin stalks, so a wild patch reads from far away
        for k in range(7):
            x,z=g.uniform(-.42,.42,2); y=g.uniform(.62,.84); lx,lz=g.uniform(-.10,.10,2)
            for q in(0.,1.571):
                X=A(np.cos(q),0,np.sin(q)); b=A(x,0,z); t=A(x+lx,y,z+lz); m=b+(t-b)*.70
                V=np.array([b-X*.008,b+X*.008,m+X*.008,m-X*.008]); M.add(V,np.tile(A(0,1,0),(4,1)),np.array([(0,1,2),(0,2,3)]),srgb('#4f9a78'),0,wind=np.array([0,0,.4,.4]))
                e=m+(t-m)*.45; V=np.array([m,e+X*.042,t+up*.05,e-X*.042]); M.add(V,np.tile(A(0,1,0),(4,1)),np.array([(0,1,2),(0,2,3)]),np.array([srgb('#d8b878'),srgb('#f2dca0'),srgb('#fff6d6'),srgb('#f2dca0')]),0,wind=np.array([.4,.5,.62,.5]))
    return M
def flower(name,col,seed,ctr='#ffd34a',n=5):
    M=N_(name); g=np.random.default_rng(seed)
    for k in range(n):
        x,z=g.uniform(-.38,.38,2); h=g.uniform(.16,.30); top=A(x+g.uniform(-.04,.04),h,z+.03); limb(M,[(x,0,z),(x,h*.6,z),top],.010,.008,4,4,'#5c9a3a'); r=.075*g.uniform(.8,1.2); m=5; nn=norm(A(g.uniform(-.3,.3),1,.55)); X=norm(np.cross(A(0,0,1),nn)); Y=np.cross(nn,X); V=[top+nn*.012]; C=[srgb(col)*.6]
        for i in range(m*2): a=i*np.pi/m; q=r*(1. if i%2==0 else .55); V.append(top+(X*np.cos(a)+Y*np.sin(a))*q+nn*(.02 if i%2==0 else 0)); C.append(srgb(col)*(1.0 if i%2==0 else .62))
        F=np.array([(0,1+i,1+(i+1)%(2*m)) for i in range(2*m)]); V=np.array(V); M.add(V,np.tile(nn,(len(V),1)),F,np.array(C),0,wind=.15); V2=np.array([top+nn*.016+(X*np.cos(a)+Y*np.sin(a))*r*.26 for a in np.arange(6)*np.pi/3]); M.add(V2,np.tile(nn,(6,1)),np.array([(0,i,i+1) for i in range(1,5)]),srgb(ctr),0,wind=.15)
    return M
def petals(name,seed,n=14):
    """fallen petals lying on the ground, one cell"""
    M=N_(name); g=np.random.default_rng(seed); p=g.uniform(-.5,.5,(n,2)); a=g.uniform(0,6.28,n); s=g.uniform(.022,.040,n); q=[(-1,0),(0,-.6),(1,0),(0,.6)]; V=np.stack([np.stack([p[:,0]+(u*np.cos(a)-v*np.sin(a))*s,np.full(n,.02),p[:,1]+(u*np.sin(a)+v*np.cos(a))*s],1) for u,v in q],1).reshape(-1,3); i=np.arange(n)[:,None]*4; F=np.concatenate([i+[0,2,1],i+[0,3,2]]); C=np.repeat(srgb('#ffd3de')*g.uniform(.86,1.1,(n,1)),4,0); M.add(V,np.tile(A(0,1,0),(4*n,1)),F,C,0); return M
def lily(name,seed):
    M=N_(name); g=np.random.default_rng(seed)
    for x,z,r in((-.12,.05,.20),(.20,-.12,.15),(.12,.24,.12)):
        a=np.linspace(.35,6.0,14)+g.uniform(0,6); V=np.vstack([[x,.03,z],np.stack([x+np.cos(a)*r,np.full(14,.025),z+np.sin(a)*r],1)]); F=np.array([(0,i+1,i) for i in range(1,14)]); M.add(V,np.tile(A(0,1,0),(15,1)),F,np.vstack([srgb('#8fce5a'),np.tile(srgb('#4f9f48'),(14,1))]),0,gloss=.5)
    return M
def reed(name,seed):
    M=N_(name); g=np.random.default_rng(seed)
    for k in range(9): x,z=g.uniform(-.3,.3,2); h=g.uniform(.45,.85); b=g.uniform(-.2,.2,2); limb(M,[(x,-.05,z),(x+b[0]*.3,h*.6,z+b[1]*.3),(x+b[0],h,z+b[1])],.018,.006,4,3,'#6aa644'); 
    for k in range(3): x,z=g.uniform(-.2,.2,2); limb(M,[(x,-.05,z),(x,.75,z)],.010,.010,3,4,'#7a9a4a'); limb(M,[(x,.62,z),(x,.86,z)],.035,.03,4,6,'#7a4a28')
    return M
R=dict(tree1=lambda:broad('tree1','round',1,1.05,1.0),tree2=lambda:broad('tree2','round',7,.85,.88),cherry1=lambda:broad('cherry1','blossom',3,1.0,1.06,size=.56,dens=2.9,dark=.80,core=.84),cherry2=lambda:broad('cherry2','blossom',12,.85,.90,size=.52,dens=2.9,dark=.80,core=.84),maple1=lambda:broad('maple1','maple',5,1.0,1.0),maple2=lambda:broad('maple2','maple',9,.80,.86),
 pine1=lambda:pine('pine1',2),pine2=lambda:pine('pine2',6,2.1,.80),bamboo1=lambda:bamboo('bamboo1',3),bamboo2=lambda:bamboo('bamboo2',8,4,2.7),bush1=lambda:bush('bush1','round',4),bush2=lambda:bush('bush2','round',8,.36,'#ff9cc0'),bush3=lambda:bush('bush3','round',11,.36,'#ffffff'),
 grass1=lambda:grass('grass1',1),grass2=lambda:grass('grass2',2),grass3=lambda:grass('grass3',3,90),tall1=lambda:grass('tall1',4,150,(.40,.70),.046,.60,True),tall2=lambda:grass('tall2',5,150,(.40,.70),.046,.60,True),
 fl_pink=lambda:flower('fl_pink','#ff9ab8',1),fl_white=lambda:flower('fl_white','#ffffff',2),fl_blue=lambda:flower('fl_blue','#7ea6ff',3,'#fff2a0'),fl_red=lambda:flower('fl_red','#ff5a48',4),petals1=lambda:petals('petals1',1),petals2=lambda:petals('petals2',2,9),lily=lambda:lily('lily',1),reed=lambda:reed('reed',1))
if __name__=='__main__':
    os.makedirs(HERE+'/../proj/art',exist_ok=True); leaf_sheet(HERE+'/../proj/art/leaf.png')
    for n in (sys.argv[1:] or R): R[n]().save()
