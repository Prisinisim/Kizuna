"""Handcrafted heads: big round toy-like heads with real eye sockets, lids, a small nose and a warm mouth.
Units inside a head: 1 = half its height; face looks to +z."""
from kit import *
from atlas import CELL
HD=dict(eye=(.365,-.185,.200,.245,.205),tilt=.012,round=2.4,brow=.046,browy=-.035,browt=0.,cheek=1.,chin=1.,wide=1.,skin='#fdd2b8',skin2='#f07f6c',hair='#2b2430',iris='hero',mouth=.060,mw=.125,my=-.640,open=0.,age=0.,lash=.95,lidc='#2e1a1c',ears=1.,closed=False,lip='#b04a48',nose=.72,look=(0,0),tris=5200)
def head(M,hd,hu,j='head',**kw):
    p={**HD,**kw}; hd=np.asarray(hd,float); ex,ey,ew,eu,el=p['eye']; X=p['wide']
    W=lambda f:(lambda P:f((P-hd)/hu)*hu); L=lambda V:(V-hd)/hu; G=lambda V:np.asarray(V,float)*hu+hd
    # one soft mass: round cranium, full cheeks, small chin, a gentle dip at the eyes
    f1=U(.34,ell((0,.14,-.08),(.98*X,.87,.95)),ell((0,-.24,.12),(.90*X,.66,.82)))
    f1=U(.24,f1,ell((0,-.68,.36),(.40*p['chin'],.25,.36)),*[ell((m*.48*X,-.42,.46),(.34*p['cheek'],.28,.32)) for m in(-1,1)])
    f1=Sub(f1,U(.1,*[ell((m*ex,ey+.02,1.13),(.29,.32,.25)) for m in(-1,1)]),.20)
    f1=U(.12,f1,*[tube([(m*.13,ey+eu+.10,.80),(m*ex,ey+eu+.16,.79),(m*(ex+.24),ey+eu+.09,.63)],[.02,.036,.012],9) for m in(-1,1)])
    f0=f1; zf=lambda x,y,f=None:surf_z(f or f0,*np.broadcast_arrays(np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float))),1.5)
    n0=p['nose']; nz=zf(0,ey-.17)[0,2]; f1=U(.10,f1,ell((0,ey-.185,nz+.028),(.100*n0,.076*n0,.058)),tube([(0,ey+.02,nz-.045),(0,ey-.15,nz-.006)],[.012,.026],6))
    my,mw,cu=p['my'],p['mw'],p['mouth']; mx=np.linspace(-mw,mw,11); t=mx/mw; ly=my+cu*np.abs(t)**2.0; ml=zf(mx,ly,f1); op=p['open']
    f2=U(.06,f1,tube(ml[2:-2]+A(0,-.042,-.026),[.012,.024,.028,.024,.012],14))
    if op: f2=Sub(f2,Int(ell((0,my+cu*.7,ml[5,2]),(mw*.92,op,.09)),lambda P:P[:,1]-np.interp(P[:,0],mx,ly+cu*.35),.01),.012)
    else: f2=Sub(f2,tube(ml+A(0,0,.004),[.004,.013,.013,.013,.004],20),.014)
    if p['ears']:
        es=[]
        for m in(-1,1):
            Re=rot('y',m*-32)@rot('z',m*-8); e=ell((m*.965*X,-.22,-.02),(.075,.215,.150),Re); e=Sub(e,ell((m*1.035*X,-.20,.035),(.055,.145,.095),Re),.04); es.append(U(.03,e,ell((m*.985*X,-.25,.07),(.035,.05,.03))))
        f3=U(.05,f2,*es)
    else: f3=f2
    # eyes: rounded openings cut into the face; the eyeball sits a little behind the lids
    q=p['round']; tl=p['tilt']; up=lambda u:ey+tl*(u/ew)+eu*np.maximum(1-np.abs(u/ew)**q,0)**(1/q*.92); dn=lambda u:ey+tl*(u/ew)-el*np.maximum(1-np.abs(u/ew)**2.3,0)**.46
    def of(m):
        def g(P):
            u=P[:,0]*m-ex; c=np.clip(u,-ew,ew); return np.maximum(np.maximum(P[:,1]-up(c),dn(c)-P[:,1]),np.abs(u)-ew)*.6
        return g
    opn=lambda P:np.maximum(np.minimum(of(1)(P),of(-1)(P)),.40-P[:,2])
    a=np.linspace(0,np.pi,17); us=-np.cos(a)*ew; lids=[]; low=[]; lash=[]; cre=[]; lk=p['lash']
    for m in(-1,1):
        if p['closed']:
            yl=ey-.10+p.get('cdir',1)*.11*(1-(us/ew)**2); s=surf_z(f2,m*(ex+us),yl,1.5); lash.append(clump(s+A(0,0,.006),.030*lk,.024*lk,(0,.3,1),(.2,.8,1.05,.8,.2),n=18,m=8)); continue
        yu=up(us); s=surf_z(f2,m*(ex+us),yu,1.5); lids.append(tube(s+A(0,.012,-.004),[.012,.026,.034,.036,.034,.026,.012],22))
        c=surf_z(f2,m*(ex+us*1.02),yu+.070,1.5); cre.append(tube(c[3:-2]+A(0,0,.002),[.002,.008,.010,.008,.002],18))
        yl=dn(us); s2=surf_z(f2,m*(ex+us),yl,1.5); low.append(tube(s2+A(0,-.010,-.012),[.008,.018,.022,.018,.008],20))
        tip=surf_z(f2,np.array([m*(ex+ew*1.06),m*(ex+ew*1.27)]),np.array([ey+eu*.56,ey+eu*.80]),1.5)
        lash.append(clump(np.vstack([s[1:-4]+A(0,.004,.012),tip+A(0,0,.010)]),.036*lk,.026*lk,(0,.5,1),(.10,.55,.95,1.1,1.15,1.15,.9,.03),n=22,m=8))
    skinf=f3 if p['closed'] else Sub(U(.024,Sub(f3,opn,.02),*lids,*low),U(0,*cre),.012)
    if p['age']:
        g=[]; ag=p['age']
        for m in(-1,1):
            g.append(tube(zf([m*.17,m*.25,m*.27],[ey-.26,ey-.36,my+.02]),[.004,.014*ag,.004],12)); g.append(tube(zf([m*(ex-.14),m*ex,m*(ex+.16)],[ey-el-.06,ey-el-.10,ey-el-.06]),[.003,.011*ag,.003],12))
            for k in(0,1): g.append(tube(zf([m*(ex+ew+.07),m*(ex+ew+.16)],[ey-.03-.06*k,ey+.02-.12*k]),[.004,.009*ag],6))
        for k in(0,1): g.append(tube(zf(np.linspace(-.3,.3,5),ey+.52+.11*k+.02*np.cos(np.linspace(-3,3,5))),[.003,.011*ag,.003],12))
        skinf=Sub(skinf,U(0,*g),.02)
    sk,s2,lip=srgb(p['skin']),srgb(p['skin2']),srgb(p['lip'])
    def col(V,N):
        l=L(V); C=np.tile(sk,(len(V),1)); ax=np.c_[np.abs(l[:,0]),l[:,1:]]; b=lambda c,r:ss(1,0,np.linalg.norm((ax-A(*c))/A(*r),axis=1))
        C=lerp(C,s2,.58*b((.60*X,-.42,.66),(.30,.23,.45))); C=lerp(C,s2,.40*b((0,ey-.20,nz+.06),(.13,.11,.16))); C=lerp(C,s2,.60*b((1.0*X,-.20,.03),(.16,.28,.22)))
        C=lerp(C,s2,.16*b((ex,ey+eu+.06,.8),(.28,.12,.3))); C=lerp(C,s2,.18*b((0,-.86,.6),(.3,.14,.3)))
        d=np.abs(l[:,1]+.040-np.interp(l[:,0],mx,ly)); C=lerp(C,lip,.35*ss(.075,.0,d)*(np.abs(l[:,0])<mw*.75)*(l[:,2]>.5))
        if op: C=lerp(C,srgb('#8a2f38'),ss(.012,.045,np.interp(l[:,0],mx,ml[:,2])-l[:,2])*(np.abs(l[:,0])<mw*.95)*(l[:,1]<ly.max()+.03)*(l[:,1]>my+cu*.7-op*1.05)*(l[:,2]>.4))
        return C
    ext=1.12*max(X,1)+.06
    M.add('face',W(skinf),col,'skin',G((-ext,-1.05,-1.10)),G((ext,1.10,1.12)),p.get('res',150),p['tris'],gloss=.34,j=j,aor=.10*hu/.158)
    if not op: M.raw('mline',lin(clump(ml+A(0,.002,-.004),.0135,.012,(0,0,1),(.15,.9,1.1,1.1,.9,.15),n=16,m=6),hu,hd),lip*.40,'plain',gloss=.3,j=j,ao=False)
    if not p['closed']:
        for i,m in enumerate((-1,1)):
            zc=zf(m*ex,ey,f2)[0,2]; eb=ell((m*(ex-.01),ey,zc-.42),(.42,.46,.41)); gx,gy=p['look']; (V,N,F),uv=patch(eb,m*ex,ey+.012,.285,.300,CELL[p['iris']],15,1.5); uv[:,0]-=gx/AT[0]*250; uv[:,1]+=gy/AT[1]*190
            shd=.50+.50*ss(.0,.13,up(np.clip(m*V[:,0]-ex,-ew,ew))-V[:,1]); M.raw('eye',(G(V),N,F),np.tile(shd[:,None],(1,3)),'eye',gloss=.95,j=j,uv=uv,ao=False)
    M.raw('lash',lin(join(lash),hu,hd),p['lidc'],'plain',gloss=.35,j=j,ao=False)
    if p['brow']:
        br=[]
        for m in(-1,1):
            t=np.linspace(0,1,8); x=m*(.16+.40*t); y=ey+eu+.175+p['browy']+.075*np.sin(t*2.5)-.035*t-p['browt']*(.5-t); br.append(clump(surf_z(f2,x,y,1.5)+A(0,0,.004),p['brow'],.030,(0,.15,1),(.5,1,1.12,.95,.65,.04),n=16,m=8))
        M.raw('brow',lin(join(br),hu,hd),p.get('browc',p['hair']),'plain',gloss=.2,j=j,ao=False)
    return dict(W=W,L=L,G=G,f=f2,p=p,hu=hu,hd=hd)
def onto(of,x,y,o):
    q=surf_z(of,np.array([float(x)]),np.array([float(y)]),1.8)[0]; return q+A(x*.10,0,o)
def hcol(L,hair,lo=.72,hi=.5):
    c=srgb(hair)
    def f(V,N): l=L(V); return np.tile(c,(len(V),1))*(lo+hi*ss(-.9,1.2,l[:,1])+.22*(noise3(l*A(7,1.,7),1,3)-.5))[:,None]
    return f
def dome(M,h,hair,back=-.62,front=.42,side=.30,grow=1.075,knot=(0,1.0,-.40),res=90,tris=1800,top=None):
    """smooth scalp of combed hair, grooves run to the knot"""
    W,L,G=h['W'],h['L'],h['G']; X=h['p']['wide']; b=ell((0,.18,-.10),(1.0*X*grow,.90*grow,.97*grow)); cut=ell((0,front-1.10,1.02),(.93*X,1.10,1.0)); k=np.asarray(knot,float)
    low=lambda P:back+(side-back)*ss(-.35,.45,P[:,2])-P[:,1]
    def f(P):
        d=smax(smax(b(P),-cut(P),.06),low(P)*.8,.08); d=d if top is None else smax(d,P[:,1]-top,.04); q=P-k; ph=np.arctan2(q[:,0],q[:,2]); return d+.013*np.abs(np.sin(ph*15))*ss(.12,.5,np.linalg.norm(q,axis=1))
    M.add('dome',W(f),hcol(L,hair),'hair',G((-1.25*X,-1.0,-1.25)),G((1.25*X,1.15,1.2)),res,tris,gloss=.45,j='head',aor=.05,uv=lambda V:(lambda q:np.c_[np.abs(np.arctan2(q[:,0],q[:,2]))*1.1,np.linalg.norm(q,axis=1)*.35])(L(V)-k)); return U(.05,b,h['f'])
def locks(M,h,items,hair,j='head',name='locks',of=None,n=14,m=10,ao=True):
    """items: (points,width,thickness,face or None,profile)"""
    L,hu=h['L'],h['hu']; ms=[]
    for it in items:
        pts,w,th=it[0],it[1],it[2]; fc=it[3] if len(it)>3 else None; pr=it[4] if len(it)>4 and it[4] is not None else (.45,.95,1.1,1,.62,.02)
        if fc is None: fc=grad(of,spline(pts,8),.02)
        c=clump(pts,w,th,fc,pr,n,m); a=np.tile(np.arange(m)/m,n); v=np.repeat(np.linspace(0,1,n),m); uv=np.c_[(np.cos(a*2*np.pi)*.5+.5)*w*2.2+len(ms)*.317+.09*np.sin(v*5+len(ms)),v*.5+len(ms)*.21]; ms.append((*lin(c,hu,h['hd']),np.vstack([uv,uv[0],uv[-1]])))
    M.raw(name,join(ms),hcol(L,hair),'hair',gloss=.45,j=j,aor=.05,ao=ao,uv=np.concatenate([x[3] for x in ms]))
def topknot(M,h,hair,cord,cj='hair',k=(0,1.02,-.42),s=1.0):
    G=h['G']; k=np.asarray(k,float); pt=[]
    for dx,ln,wd,up in[(0,1.,.24,.0),(-.20,.92,.20,-.05),(.20,.96,.20,-.03),(.10,1.16,.17,-.14),(-.09,.80,.20,.08),(.02,.62,.22,.14),(-.24,.66,.14,-.18),(.26,.70,.14,-.2)]:
        q=[A(dx*.25,0,0),A(dx*.8,.38+up*.6,-.12),A(dx*1.3,.44+up,-.50*ln),A(dx*1.7+.03,.06+up,-.88*ln),A(dx*1.6+.06,-.52*ln+up,-1.0*ln)]
        pt.append(([k+v*s for v in q],wd*s,wd*.62*s,[A(dx*2,.5,.9),A(dx*2,1,0),A(dx*2,.9,-.6),A(dx*2,.2,-1),A(dx*2,-.2,-1)],(.42,1,1.15,1.0,.62,.03)))
    kk=G(k); jj=(lambda V:[('head',np.ones(len(V))),(cj,ss(.0,1.2*h['hu'],np.linalg.norm(V-kk,axis=1)))]) if cj else 'head'
    locks(M,h,pt,hair,j=jj,name='pony',n=16)
    M.add('tie',h['W'](U(0,*[torus(k+A(0,.03+.075*i,-.005-.02*i),.135+.012*(i==1),.046,A(0,1,-.25)) for i in range(3)])),cord,'cloth',G(k-.45),G(k+.45),60,800,gloss=.3,j='head')
    for m in(-1,1): M.raw('tt',sweep([G(k+A(m*.10,.10,.02)),G(k+A(m*.40,.24,.02)),G(k+A(m*.66,.02,-.10)),G(k+A(m*.80,-.42,-.16))],h['hu']*.080,h['hu']*.018,18,A(m*.3,.2,-1),prof=(.6,1,1,1.3),seg=8),cord,'cloth',j=jj)
def hair_hero(M,h,hair='#2d2733',cord='#d8362e',cj='hair'):
    """samurai topknot in combed locks: parted bangs, side locks, a tuft tied with a red cord"""
    of=dome(M,h,hair); I=[]; s=lambda x,y,o:onto(of,x,y,o)
    B=[(-.03,-.12,.20,.17,.07),(-.10,-.31,.27,.20,.10),(-.20,-.52,.17,.20,.09),(-.32,-.74,-.06,.18,.07),(.03,.05,.27,.13,.09),(.10,.22,.19,.19,.11),(.20,.46,.26,.20,.09),(.30,.68,.02,.19,.08),(.36,.86,-.14,.15,.05)]
    for x0,x1,y1,w,o in B: I.append(([A(x0,1.01-.2*abs(x0),.06),s(x0*.5+x1*.5,.74-.10*abs(x1),.05+o*.3),s(x1*.98,.42+y1*.25,.075+o*.5),s(x1*1.02+.05*np.sign(x1),y1,.03+o*.2)],w,.085,None,(.35,.85,1.1,1.05,.70,.03)))
    for m in(-1,1):
        I.append(([A(m*.62,.80,.30),A(m*1.0,.34,.40),A(m*1.04,-.18,.36),A(m*.96,-.62,.42),A(m*.80,-1.02,.52)],.17,.09,norm(A(m,0,.55)),(.45,.9,1.1,1.05,.7,.03)))
        I.append(([A(m*.74,.66,.04),A(m*1.10,.16,.10),A(m*1.12,-.36,.04),A(m*1.0,-.80,.10)],.20,.09,norm(A(m,0,.1)),(.5,.95,1.1,.9,.03)))
    for i,a in enumerate(np.linspace(-1,1,6)): I.append(([A(a*.72,.10,-.98+.32*abs(a)),A(a*.92,-.36,-1.04+.36*abs(a)),A(a*.84,-.80-.09*(i%2),-.90+.30*abs(a))],.24,.09,norm(A(a*.8,0,-1)),(.7,1.05,1.05,.7,.03)))
    locks(M,h,I,hair,of=of); topknot(M,h,hair,cord,cj)
def neck(M,hd,hu,skin='#efbb95'):
    M.add('neck',U(.05,cap(hd+A(0,-.5,-.03),hd+A(0,-.1,-.03),.085),ell(hd+A(0,-.47,-.02),(.21,.09,.14))),skin,'skin',hd-A(.26,.60,.2),hd+A(.26,.0,.16),50,500,j='head')
if __name__=='__main__':
    M=Model('t_head'); hu=.30; hd=A(0,1.13,0); M.joint('head',hd-A(0,.2,0)); M.joint('hair',hd+A(0,.3,-.1),'head'); M.ground=False
    h=head(M,hd,hu); hair_hero(M,h); neck(M,hd,hu); M.save()
