"""Things for indoors, made of clean light meshes. python3 rooms.py [names]"""
from env import *
from env import K_
B=lambda c,h,b=.008: boxm(c,h,b)
def cylm(a,b,r0,r1=None,n=14,cap=True):
    a,b=A(*a),A(*b); r1=r0 if r1 is None else r1; d=norm(b-a); x=norm(np.cross(d,A(.31,.2,.9))); y=np.cross(d,x); t=np.arange(n)/n*2*np.pi; o=np.cos(t)[:,None]*x+np.sin(t)[:,None]*y; V=np.vstack([a+o*r0,b+o*r1]); N=np.vstack([o,o]); i=np.arange(n); j=(i+1)%n; F=np.vstack([np.stack([i,i+n,j],1),np.stack([j,i+n,j+n],1)])
    if np.dot(np.cross(V[F[0][1]]-V[F[0][0]],V[F[0][2]]-V[F[0][0]]),o[0])<0: F=F[:,::-1]
    ms=[(V,N,F)]
    if cap:
        for p,r,s in((a,r0,-1),(b,r1,1)):
            V=np.vstack([p[None],p+o*r]); F=np.stack([0*i,i+1,j+1],1); 
            if np.dot(np.cross(V[F[0][1]]-V[0],V[F[0][2]]-V[0]),d*s)<0: F=F[:,::-1]
            ms.append((V,np.tile(d*s,(n+1,1)),F))
    return join(ms)
def lathe(c,prof,n=18):
    """prof: list of (r,y)"""
    P=spline([(r,y,0) for r,y in prof],len(prof)*2); t=np.arange(n)/n*2*np.pi; V=np.vstack([A(*c)+np.stack([np.sin(t)*max(r,1e-3),0*t+y,np.cos(t)*max(r,1e-3)],1) for r,y,_ in P]); m=len(P); i=np.arange(m*n).reshape(m,n); a=i[:-1]; b=i[1:]; F=np.concatenate([np.stack([a,b,np.roll(a,-1,1)],-1).reshape(-1,3),np.stack([np.roll(a,-1,1),b,np.roll(b,-1,1)],-1).reshape(-1,3)]); N=normals(V,F); q=V-A(*c); 
    if (N*q*A(1,0,1)).sum()<0: N=-N; F=F[:,::-1]
    return V,N,F
def plank(c1='#c98d50',c2='#a56a38',f=5.): return lambda V,N: two(c1,c2,.55*noise3(V*A(1.2,1.2,1.2),f,4)+.25*ss(.4,-.6,N[:,1]))
R2={}
def room(n): return lambda f:R2.__setitem__(n,f)
@room('scroll')
def _(K):
    K.st('b',B((0,1.0,0),(.20,.46,.008),.003),lambda V,N:two('#a83a2a','#8a2c22',(np.abs(V[:,1]-1.)>.42)*1.),'cloth'); K.st('p',B((0,1.0,.010),(.155,.38,.006),.002),'#fbf3df','plas'); K.st('r',join([cylm((-.24,y,.01),(.24,y,.01),r,n=10) for y,r in((.53,.024),(1.47,.020))]),'wood2','wood'); K.st('e',join([cylm((s*.24,.53,.01),(s*.275,.53,.01),.030,n=10) for s in(-1,1)]),'gold','gold'); K.st('s',sweep([(-.12,1.47,.01),(0,1.60,.0),(.12,1.47,.01)],.006,.006,8,seg=5),'red','rope')
    from atlas import CELL
    m,uv=patch(lambda P:P[:,2]-.0165,0,1.02,.15,.20,CELL['kizuna'],4,.3,.003); K.raw('k',m,'#ffffff','plain',.05,uv=uv,ao=False)
@room('shelf')
def _(K):
    W=plank('#b5793f','#8a5429'); K.st('w',join([B((m*.46,.70,0),(.03,.72,.17)) for m in(-1,1)]+[B((0,y,0),(.45,.020,.165)) for y in(.10,.45,.80,1.15,1.45)]),W,'wood'); K.st('bk',B((0,.7,-.155),(.45,.69,.01)),'#7a4a28','wood',aor=.25)
    g=np.random.default_rng(5); C=['#d8452b','#3f6fae','#e8d2a0','#6d9a4a','#8a5a9a','#e0a63a','#f4ead2']
    for y in(.12,.47,.82,1.17):
        for i,x in enumerate((-.33,-.12,.10,.32)):
            c=C[g.integers(0,7)]; k=g.integers(0,4); h=g.uniform(.12,.185)
            if k==0 and True: K.st('j',B((x,y+.06,.03),(.085,.06,.10),.012),c,'plain',gloss=.3); K.st('jr',B((x,y+.062,.03),(.02,.063,.103),.004),'#f7ecd0','cloth')
            elif k==1 and True: K.st('j',join([cylm((x+d,y+.03+e,-.10),(x+d,y+.03+e,.13),.03,n=10) for d,e in((-.05,0),(.02,0),(-.015,.055))]),'#f4e6c4','plas'); K.st('jr',join([cylm((x+d,y+.03+e,.0),(x+d,y+.03+e,.03),.032,n=10,cap=False) for d,e in((-.05,0),(.02,0),(-.015,.055))]),c,'cloth')
            else: s=h/.2; K.st('j',lathe((x,y,.03),[(.0,0),(.05*s,0),(.085*s,.06*s),(.075*s,.13*s),(.038*s,.17*s),(.048*s,.2*s),(.0,.195*s)],14),lambda V,N,c=c:lerp(np.tile(srgb(c),(len(V),1)),srgb('#fff4dc'),(np.abs(V[:,1]-y-.09*s)<.012*s)*.8),'plain',gloss=.6)
@room('counter')
def _(K):
    K.st('c',join([B((-.5+(i+.5)/6,.36,0),(1/12,.36,.24),.008) for i in range(6)]),plank('#b87c42','#96602f'),'wood'); K.st('b',B((0,.10,.0),(.5,.05,.255),.006),'#6a3f24','wood'); K.st('t',B((0,.745,.01),(.5,.030,.31),.010),plank('#d9a562','#c08a4a',3.),'wood',gloss=.4)
@room('ware1')
def _(K): # a tray of rice balls and a little scale on the counter
    K.st('t',B((0,.012,0),(.17,.012,.11)),'#4a2a22','plain',gloss=.5)
    for i,(x,z) in enumerate(((-.10,.02),(0,-.01),(.10,.02))): V=ell((x,.075,z),(.050,.052,.038)); K.a('r%d'%i,V,'#fdfaf2','plas',(x-.07,.01,z-.06),(x+.07,.14,z+.06),24,120); K.st('n',B((x,.052,z+.031),(.022,.026,.010),.004),'#23382a','plain')
@room('ware2')
def _(K): K.st('v',lathe((0,0,0),[(0,0),(.06,0),(.10,.07),(.09,.15),(.045,.20),(.055,.235),(0,.23)]),'#3f7fae','plain',gloss=.7); K.st('w',lathe((.20,0,.04),[(0,0),(.045,0),(.06,.05),(.05,.09),(0,.085)]),'#f0d8a4','plain',gloss=.5); K.st('fl',join([clump([A(0,.2,0),A(x*.5,.34,z*.4),A(x,.42,z)],.010,.010,(0,0,1),(1,.8,.6),n=5,m=5) for x,z in((-.09,.02),(.0,.05),(.10,-.02))]),'#5f8f3a','cloth'); K.st('pt',join([clump([A(x,.42,z),A(x+np.sin(a)*.03,.44,z+np.cos(a)*.03),A(x+np.sin(a)*.055,.435,z+np.cos(a)*.055)],.020,.008,(0,1,0),(.4,1.1,.3),n=5,m=5) for x,z in((-.09,.02),(.0,.05),(.10,-.02)) for a in np.arange(5)*1.2566]),'#ff9db4','cloth')
@room('shoji')
def _(K):
    K.st('p',B((0,1.05,-.01),(.70,.55,.006),.002),'#fff2d2','lit',emis=.20,ao=False); K.st('f',join([B((s*.72,1.05,.01),(.035,.62,.03)) for s in(-1,1)]+[B((0,1.05+s*.585,.01),(.74,.035,.03)) for s in(-1,1)]+[B((x,1.05,.006),(.011,.55,.012),.003) for x in(-.42,-.14,.14,.42)]+[B((0,1.05+y,.006),(.70,.011,.012),.003) for y in(-.28,0,.28)]+[B((0,1.05,.012),(.022,.56,.02))]),'#6a3f24','wood',aor=.1)
@room('rack')
def _(K):
    K.st('f',join([B((s*.44,.42,0),(.03,.42,.045)) for s in(-1,1)]+[B((s*.44,.03,.0),(.045,.03,.16)) for s in(-1,1)]+[B((0,.80,-.02),(.44,.028,.02)),B((0,.14,-.02),(.44,.028,.02))]),'#5a2f1e','wood',gloss=.4)
    for y,c in((.28,'#d9a866'),(.46,'#c98d4a'),(.64,'#26222e')): p=[(-.56,y+.02,.07),(-.2,y+.0,.07),(.2,y-.0,.07),(.58,y+.035,.07)]; K.st('s',sweep(p,.020,.016,12,seg=7,prof=(1.1,1,1,.7)),c,'wood' if c[1]!='2' else 'plain',gloss=.5); K.st('g',cylm((-.24,y,.07),(-.225,y,.07),.040,n=12),'gold','gold'); K.st('pg',join([B((s*.44,y-.02,.055),(.022,.014,.05)) for s in(-1,1)]),'#5a2f1e','wood')
@room('drum')
def _(K):
    K.st('b',lathe((0,.0,0),[(.30,-.26),(.355,-.12),(.365,0),(.355,.12),(.30,.26)],24),'#a8342a','redw'); V,N,F=join(K.r[-1]['m'] if False else [lathe((0,.0,0),[(.30,-.26),(.355,-.12),(.365,0),(.355,.12),(.30,.26)],24)]); K.r.pop(); Rm=rot('x',90); K.st('b',((V@Rm.T)+A(0,.62,0),N@Rm.T,F),'#b03a2c','redw')
    K.st('h',cylm((0,.62,.255),(0,.62,.268),.285,n=26),'#f7ecd2','plas'); a=np.arange(18)/18*2*np.pi; K.st('n',join([cylm((np.sin(q)*.300,.62+np.cos(q)*.300,.262),(np.sin(q)*.300,.62+np.cos(q)*.300,.285),.016,n=6) for q in a]),'gold','gold'); t=np.linspace(0,2*np.pi,27); K.st('r',sweep(np.c_[np.sin(t)*.298,.62+np.cos(t)*.298,0*t+.258],.022,.022,26,seg=6,smooth=False),'#2a2430','plain')
    K.st('m',join([clump([A(np.sin(q)*.045,.62+np.cos(q)*.045,.2705),A(np.sin(q+.7)*.10,.62+np.cos(q+.7)*.10,.271),A(np.sin(q+1.9)*.115,.62+np.cos(q+1.9)*.115,.2705)],.036,.004,(0,0,1),(1.3,1,.1),n=9,m=5) for q in(0,2.094,4.189)]),'#b03a2c','plain'); K.st('st',join([B((s*.27,.16,0),(.035,.18,.20)) for s in(-1,1)]+[B((0,.05,s*.14),(.34,.03,.03)) for s in(-1,1)]),'#5a2f1e','wood')
@room('dummy')
def _(K):
    K.st('p',join([cylm((0,0,0),(0,1.30,0),.035,n=9),cylm((-.36,.90,0),(.36,.90,0),.030,n=9)]),'wood2','wood'); K.st('b',lathe((0,.45,0),[(0,0),(.12,0),(.165,.12),(.17,.32),(.13,.50),(.06,.58),(0,.6)],16),lambda V,N:two('#d9b066','#b0843e',.5+.5*np.sin(np.arctan2(V[:,0],V[:,2])*18)),'thatch'); K.st('h',lathe((0,1.05,0),[(0,0),(.08,.01),(.135,.10),(.12,.20),(.05,.26),(0,.27)],16),'#e3bf7a','thatch'); K.st('t',join([cylm((0,y-.018,0),(0,y+.018,0),r,n=16,cap=False) for y,r in((.60,.172),(.84,.168),(1.07,.095))]),'#b8402c','cloth'); K.st('ft',join([B((0,.02,0),(.24,.02,.04)),B((0,.02,0),(.04,.02,.24))]),'wood2','wood')
@room('table')
def _(K):
    K.st('t',B((0,.27,0),(.46,.026,.32),.012),plank('#8a4a2a','#6a3420',3.),'wood',gloss=.6); K.st('l',join([B((x*.38,.12,z*.25),(.03,.13,.03)) for x in(-1,1) for z in(-1,1)]),'#5a2c1c','wood'); K.st('pot',lathe((-.08,.296,.02),[(0,0),(.06,0),(.095,.05),(.075,.11),(.03,.125),(.018,.15),(0,.155)]),'#3a5a4a','plain',gloss=.6); K.st('sp',clump([A(.0,.34,.02),A(.05,.36,.02),A(.075,.40,.02)],.018,.018,(0,0,1),(1.2,.8,.6),n=5,m=6),'#3a5a4a','plain',gloss=.6); K.st('hd',sweep([(-.15,.40,.02),(-.08,.48,.02),(-.01,.40,.02)],.008,.008,8,seg=5),'#8a5a34','wood')
    for x,z in((.18,.12),(.24,-.10)): K.st('cp',lathe((x,.296,z),[(0,0),(.028,0),(.040,.05),(.036,.052),(.026,.02),(0,.018)],12),'#f4ead2','plain',gloss=.6)
@room('futon')
def _(K):
    K.a('m',box((0,.03,0),(.46,.03,.86),.025),'#fbf6ea','cloth',(-.55,-.02,-1),(.55,.12,1),70,160); K.a('q',lambda P:box((0,.09,.24),(.45,.055,.60),.05)(P)-.008*np.sin(P[:,0]*13)*np.sin(P[:,2]*11),'#4f7fb0','cloth',(-.6,-.02,-.7),(.6,.25,1.),80,600); K.a('qf',box((0,.095,-.36),(.455,.058,.10),.045),'#f6ecd8','cloth',(-.6,-.02,-.6),(.6,.25,-.1),70,200); K.a('p',box((0,.12,-.66),(.24,.06,.13),.055),'#fffaf0','cloth',(-.4,0,-.9),(.4,.25,-.4),50,220)
    K.st('d',join([cylm((x,.1475,z),(x,.1505,z),.035,n=10) for x in(-.3,-.1,.1,.3) for z in(.0,.24,.48,.72)][::1]),'#f6ecd8','cloth',ao=False)
@room('bonsai')
def _(K):
    K.st('s',join([B((0,.30,0),(.20,.018,.15))]+[B((x*.16,.14,z*.11),(.018,.14,.018)) for x in(-1,1) for z in(-1,1)]),'#6a3a24','wood',gloss=.4); K.st('p',join([B((0,.355,0),(.15,.038,.10),.012)]),'#3f6f9a','plain',gloss=.6); K.a('so',ell((0,.39,0),(.135,.022,.085)),'moss','stone',(-.2,.3,-.2),(.2,.5,.2),30,80); K.st('t',sweep([(0,.38,0),(.06,.48,.01),(-.03,.60,.0),(.07,.72,.0)],.030,.030,12,seg=7,prof=(1.2,.9,.6,.3)),'#6a4a34','bark')
    for i,(c,r) in enumerate((((.09,.76,0),(.15,.075,.13)),((-.10,.62,.03),(.12,.06,.10)),((.16,.58,-.02),(.10,.05,.09)))): K.a('l%d'%i,lambda P,c=c,r=r:ell(c,r)(P)+.018*(noise3(P,26,3)-.5),lambda V,N:two('#2f6a34','#79b04a',ss(-.3,.9,N[:,1])),'cloth',A(*c)-A(*r)*1.3,A(*c)+A(*r)*1.3,44,420)
@room('doormat')
def _(K): K.st('m',B((0,.012,0),(.92,.012,.42),.006),'#b03228','cloth'); K.st('e',join([B((0,.026,s*.34),(.83,.002,.012),.001) for s in(-1,1)]+[B((s*.82,.026,0),(.012,.002,.35),.001) for s in(-1,1)]),'#f0c768','cloth',ao=False)
@room('screen')
def _(K):   # bamboo screen behind the bath
    g=np.random.default_rng(1)
    for i in range(9): x=-.5+(i+.5)/9; h=1.75+.06*g.random(); K.st('b',cylm((x,0,0),(x,h,0),.052,n=9),lambda V,N,s=g.random():two('#9cc054','#c9b25c',.25+.6*s*noise3(V,2.5,3))*(1-.45*(np.abs(np.mod(V[:,1]/.42+s,1)-.5)>.485))[:,None],'bamboo'); K.st('n',join([cylm((x,y,0),(x,y+.018,0),.057,n=9,cap=False) for y in np.arange(.2+g.random()*.2,h,.45)]),'#7a8f3c','bamboo')
    K.st('r',join([cylm((-.5,y,.055),(.5,y,.055),.026,n=8,cap=False) for y in(.45,1.35)]),'#8a6a3c','bamboo'); K.st('t',join([cylm((x,y-.05,.03),(x,y+.05,.03),.040,n=8,cap=False) for x in(-.28,.28) for y in(.45,1.35)]),'#3a2a24','rope')
@room('noren')
def _(K):
    K.st('p',cylm((-.62,1.92,0),(.62,1.92,0),.018,n=8),'wood2','wood')
    for i in range(3): x=-.40+i*.40; V=[];n=7; xs=np.linspace(-.19,.19,7); G=np.array([[(x+u,1.90-.62*t,.02*np.sin(u*26+i)*t) for u in xs] for t in np.linspace(0,1,n)]).reshape(-1,3); k=np.arange(n*7).reshape(n,7); a,b,c,d=[q.ravel() for q in(k[:-1,:-1],k[:-1,1:],k[1:,:-1],k[1:,1:])]; F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,d],1)]); N=normals(G,F); s=1 if N[:,2].mean()>0 else -1; K.st('c',(np.vstack([G,G-A(0,0,.004)]),np.vstack([N*s,-N*s]),np.vstack([F if s>0 else F[:,::-1],(F if s<0 else F[:,::-1])+len(G)])),lambda V,N:two('#2747a0','#f4ead2',(V[:,1]<1.33)*1.),'cloth',ao=False)
    t=np.linspace(0,2*np.pi,25); K.st('o',sweep(np.c_[np.sin(t)*.13,1.62+np.cos(t)*.13,0*t+.024],.020,.005,24,seg=6,smooth=False,up=(0,0,1)),'#f4ead2','cloth',ao=False)
@room('stool')
def _(K): K.st('s',join([B((0,.17,0),(.17,.018,.12))]+[B((s*.13,.08,0),(.016,.08,.10)) for s in(-1,1)]),'#d9a866','wood'); K.a('t',lambda P:box((0,.205,0),(.11,.018,.07),.015)(P),'#ffffff','cloth',(-.2,.15,-.15),(.2,.26,.15),36,100)
def ban(c,sym):
    def f(K):
        K.st('p',cylm((-.33,2.02,.02),(.33,2.02,.02),.020,n=8),'wood2','wood'); K.st('g',join([cylm((s*.33,2.02,.02),(s*.37,2.02,.02),.032,n=8) for s in(-1,1)]),'gold','gold')
        n=14; xs=np.linspace(-.27,.27,7); G=np.array([[(u,2.01-(1.25-.13*abs(u)/.27)*t,.02+.012*np.sin(u*13)*t) for u in xs] for t in np.linspace(0,1,n)]).reshape(-1,3); k=np.arange(n*7).reshape(n,7); a,b,cc,d=[q.ravel() for q in(k[:-1,:-1],k[:-1,1:],k[1:,:-1],k[1:,1:])]; F=np.concatenate([np.stack([a,cc,b],1),np.stack([b,cc,d],1)]); N=normals(G,F); s=1
        if N[:,2].mean()<0: N=-N; F=F[:,::-1]
        K.st('c',(G,N,F),lambda V,N:two(c,'#f0c768',((np.abs(V[:,0])>.25)|(V[:,1]>1.93))*1.),'cloth',ao=False); t=np.linspace(0,2*np.pi,31); C=A(0,1.42,.045); K.st('o',sweep(np.c_[np.sin(t)*.185,C[1]+np.cos(t)*.185,0*t+C[2]],.012,.004,30,seg=6,smooth=False,up=(0,0,1)),'#fff4dc','cloth',ao=False); z=(0,0,1); q=lambda *p:[A(x*.16,y*.16,0)+C for x,y in p]
        m=dict(earth=[clump(q((-.85,-.55),(-.1,.55),(.0,.62)),.02,.006,z,(1,1.4,1),n=7,m=5),clump(q((.0,.62),(.15,.45),(.85,-.55)),.02,.006,z,(1,1.4,1),n=7,m=5),clump(q((-.85,-.55),(0,-.6),(.85,-.55)),.02,.006,z,(1,1.3,1),n=7,m=5)],fire=[clump(q((0,-.75),(.42,-.2),(.02,.25),(.16,.85)),.055,.006,z,(.3,1.2,.8,.05),n=14,m=6),clump(q((-.05,-.7),(-.5,-.2),(-.28,.35)),.035,.006,z,(.4,1.2,.05),n=9,m=5)],water=[clump(q(*[(x,y0+.17*np.sin(x*5.2)) for x in np.linspace(-.85,.85,7)]),.016,.006,z,(.3,1.2,1.2,.3),n=18,m=5) for y0 in(-.38,0,.38)],wind=[clump(q(*[(x0+r*np.cos(a),y0+r*np.sin(a)) for a,r in zip(np.linspace(-1.6,4.2,9),np.linspace(.55,.12,9))]),.016,.006,z,(.2,1.3,1.1,.4),n=20,m=5) for x0,y0 in((.05,.25),)]+[clump(q((-.85,-.32),(-.2,-.30),(.05,-.30)),.016,.006,z,(.2,1.2,1),n=7,m=5),clump(q((-.6,-.62),(0,-.55),(.7,-.62)),.016,.006,z,(.2,1.2,.2),n=7,m=5)],sky=[clump(q(*[(-.10+.55*np.cos(a),.0+.62*np.sin(a)) for a in np.linspace(.9,5.4,9)]),.040,.006,z,(.05,.9,1.3,.9,.05),n=20,m=6)]+[clump(q((.45,.08),(.45,.30),(.45,.52)),.020,.006,z,(.05,1.2,.05),n=7,m=5),clump(q((.23,.30),(.45,.30),(.67,.30)),.020,.006,z,(.05,1.2,.05),n=7,m=5)])[sym]
        K.st('y',join(m),'#fff4dc','cloth',ao=False)
    return f
for n,c,s in(('tsurugi','#8a5a2c','earth'),('hotaru','#b8321f','fire'),('kawase','#1f6fa8','water'),('fuuga','#2f8a6a','wind'),('tenku','#5a3f9a','sky')): R2['ban_'+n]=ban(c,s)
def nob(n):
    def f(K):
        R2['ban_'+n](K); q=[r for r in K.r]; K.r=[]
        for r in q[2:]: r['m']=(r['m'][0]*A(1,1,1)+A(.30,.32,0),r['m'][1],r['m'][2]); c=r['col']; r['col']=(lambda V,N,c=c:c(V-A(.30,.32,0),N)) if callable(c) else c; K.r.append(r)
        K.st('p',join([cylm((0,0,0),(0,2.48,0),.026,n=9),cylm((-.02,2.34,.02),(.62,2.34,.02),.016,n=8)]),'wood2','wood'); K.st('g',lathe((0,2.46,0),[(0,0),(.035,.01),(.045,.045),(.02,.08),(0,.10)],10),'gold','gold'); K.a('st',ell((0,.02,0),(.13,.09,.12)),'rock','rock',(-.2,-.1,-.2),(.2,.2,.2),30,80)
    return f
for n in('tsurugi','hotaru','kawase','fuuga','tenku'): R2['nob_'+n]=nob(n)
@room('daruma')
def _(K): K.a('b',U(.05,ell((0,.17,0),(.16,.17,.155)),ell((0,.10,0),(.17,.11,.165))),lambda V,N:lerp(lerp(np.tile(srgb('#d43a28'),(len(V),1)),srgb('#fbeedd'),ss(.105,.095,np.hypot(V[:,0]*.9,V[:,1]-.21))*(V[:,2]>0)),srgb('#f0c050'),((np.abs(np.abs(V[:,0])-.09)<.012)&(V[:,1]<.10)&(V[:,2]>0))*.9),'plain',(-.2,-.02,-.2),(.2,.38,.2),70,900,gloss=.5); K.st('e',join([cylm((s*.045,.22,.12),(s*.045,.22,.148),.022,n=10) for s in(-1,1)]+[clump([A(s*.02,.255,.145),A(s*.05,.275,.14),A(s*.085,.255,.125)],.012,.008,(0,0,1),(.5,1.2,.2),n=6,m=5) for s in(-1,1)]+[clump([A(s*.012,.175,.150),A(s*.05,.165,.148),A(s*.075,.185,.135)],.010,.008,(0,0,1),(.8,1,.1),n=6,m=5) for s in(-1,1)]),'#221a1c','plain',ao=False)
# ---- Tetsu's forge
@room('anvil')
def _(K):
    K.st('log',lathe((0,0,0),[(.27,0),(.26,.08),(.245,.20),(.25,.34),(.262,.38),(.02,.385)],18),'#8a5a38','wood'); K.st('hoop',join([cylm((0,y-.018,0),(0,y+.018,0),.264,n=18,cap=False) for y in(.09,.29)]),'#3a3a44','gold',gloss=.4)
    f=U(.02,box((0,.42,0),(.17,.035,.11),.01),box((0,.49,0),(.10,.05,.07),.01),box((.02,.585,0),(.24,.052,.105),.012),cap((-.20,.592,0),(-.40,.618,0),.034),cyl((.02,.60,0),(.02,.634,0),.01,.01,.0))
    K.a('iron',U(.0,U(.03,box((0,.42,0),(.17,.035,.11),.01),box((0,.50,0),(.10,.06,.07),.01),box((.03,.585,0),(.23,.050,.105),.012),lambda P:smax(cap((-.18,.585,0),(-.42,.612,0),.055)(P),-(.0+P[:,0]+.47),.01))),'#5a6472','gold',(-.52,.36,-.2),(.34,.70,.2),110,900,aor=.05)
    K.st('hot',sweep([A(-.16,.650,.02),A(.0,.652,.0),A(.16,.650,-.03),A(.30,.655,-.05)],.030,.014,8,A(0,1,0),seg=6),lambda V,N:lerp(np.tile(srgb('#ffe27a'),(len(V),1)),srgb('#ff6a24'),ss(.0,.28,np.abs(V[:,0]-.05))),'lit',gloss=.3)
@room('furnace')
def _(K):
    ho=ell((-.05,.40,.62),(.27,.27,.40)); body=U(.10,ell((0,.42,-.02),(.66,.66,.58)),ell((.0,.95,-.10),(.34,.40,.30)))
    K.a('base',U(.0,*[box((x,.09,z),(.17,.085,.13),.03) for x,z in((-.60,.30),(-.27,.54),(.12,.56),(.48,.42),(.68,.08),(.62,-.28),(-.70,-.05),(-.62,-.38),(-.25,-.58),(.15,-.58))]),mossy('stone',3,.7),'stone',(-.95,-.02,-.8),(.95,.3,.8),110,1300)
    K.a('clay',Sub(lambda P:np.maximum(body(P),-P[:,1]),ho,.05),lambda V,N:lerp(lerp(np.tile(srgb('#c98a5e'),(len(V),1))*(.86+.28*fbm(V,3.0,2,4))[:,None],srgb('#4a3430'),ss(.42,.24,np.linalg.norm((V-A(-.05,.42,.52))*A(1,1,.7),axis=1))*.85),srgb('#6a4a3c'),ss(1.05,1.35,V[:,1])*.6),'plas',(-.75,-.02,-.7),(.75,1.45,.7),110,2300,aor=.10)
    K.a('lip',lambda P:smax(np.abs(np.hypot((P[:,0]+.05)/1.0,(P[:,1]-.40))-.29)-.045,np.abs(P[:,2]-.50)-.05,.03),mossy('stone',5,.2),'stone',(-.5,0,.38),(.4,.8,.62),70,700)
    K.a('chim',U(.0,cyl((0,1.10,-.12),(0,1.78,-.12),.17,.145,.02),cyl((0,1.74,-.12),(0,1.84,-.12),.19,None,.02)),lambda V,N:np.tile(srgb('#9a6a50'),(len(V),1))*(.8+.35*(np.floor(V[:,1]*11)%2*.4+fbm(V,6.,2,9)*.6))[:,None],'stone',(-.3,1.0,-.45),(.3,1.95,.2),80,900)
    rg=np.random.default_rng(4); K.a('coal',U(.0,*[ell((-.05+x,.17+y,.40+z),(.07,.055,.06)) for x,y,z in zip(rg.uniform(-.19,.19,14),rg.uniform(-.02,.07,14),rg.uniform(-.12,.14,14))]),lambda V,N:lerp(np.tile(srgb('#ff7a1e'),(len(V),1)),srgb('#ffd95a'),ss(.35,.65,fbm(V,14,2,3))),'lit',(-.4,.02,.15),(.3,.35,.68),80,900,emis=.75)
    K.a('fire',ell((-.05,.36,.22),(.25,.26,.14)),lambda V,N:lerp(np.tile(srgb('#ff8a24'),(len(V),1)),srgb('#ffe88a'),ss(.5,.2,V[:,1])),'lit',(-.4,.0,0),(.4,.7,.5),40,260,emis=.8)
    K.st('bw',join([B((.86,.24,.18),(.13,.022,.24)),B((.86,.46,.18),(.13,.022,.24)),B((.86,.03,.18),(.10,.03,.20))]),'#8a5a38','wood'); K.a('bl',U(0,*[box((.86,.27+.045*i,.18),(.105 if i%2 else .125,.024,.20 if i%2 else .225),.02) for i in range(4)]),'#a8402c','cloth',(.6,.2,-.1),(1.1,.5,.5),70,500); K.st('nz',cylm((.80,.28,.10),(.55,.22,.10),.05,.03,n=10),'#3a3a44','gold')
if __name__=='__main__':
    for n in (sys.argv[1:] or R2): K=K_(n); R2[n](K); K.save()
