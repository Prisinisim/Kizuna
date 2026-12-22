"""Handcrafted people: chibi bodies with real clothes. One builder, dressed differently for each person."""
from kit import *
from chibi import *
from atlas import CELL
P0=dict(coat='#2747a0',coat2='#1a2f6e',trim='#fbf3e2',under='#fffaf0',pant='#3f4878',obi='#cf3329',cord='#e0392d',gold='#d99a35',straw='#d8b470',tabi='#fffaf2',skin='#fdd2b8',skin2='#f07f6c',
 robe=0.,sleeve=1.,sword=True,guard=True,crest='crestw',rope=True,wide=1.,apron=None,belly=0.,sandal=True,haori=None,s=1.,rolled=False,hu=.30,strap='#d8362e',pattern=None)
SH=A(.150,.722,0); EL=A(.238,.580,.012); HA=A(.292,.452,.055); HIP=A(.086,.40,0); KN=A(.092,.235,.012); AN=A(.090,.085,0)
def joints(M,hd,hair=True):
    M.joint('hips',(0,.44,0)); M.joint('torso',(0,.50,0),'hips'); M.joint('head',(0,.80,-.01),'torso')
    M.joint('hair',(0,hd[1]+.30,hd[2]-.12),'head')
    for s,m in(('L',1),('R',-1)): M.joint('arm'+s,SH*A(m,1,1),'torso'); M.joint('fore'+s,EL*A(m,1,1),'arm'+s)
    for s,m in(('L',1),('R',-1)): M.joint('leg'+s,HIP*A(m,1,1),'hips'); M.joint('shin'+s,KN*A(m,1,1),'leg'+s)
S=lambda m:'L' if m>0 else 'R'
def armw(m):
    def f(V):
        q=V*A(m,1,1); a=ss(.095,.185,q[:,0]+(.70-q[:,1])*.45); d=norm(HA-EL); b=ss(-.035,.045,(q-EL)@d); return [('torso',np.ones(len(V))),('arm'+S(m),a),('fore'+S(m),np.where(a>.99,b,0))]
    return f
def torsow(V): return [('hips',np.ones(len(V))),('torso',ss(.44,.60,V[:,1]))]
def skirtw(k=.55,kn=False):
    def f(V):
        lo=ss(.47,.30,V[:,1])*k; r=[('hips',np.ones(len(V))),('torso',ss(.47,.60,V[:,1]))]
        for m in(1,-1): r.append(('leg'+S(m),np.where(V[:,1]<.47,lo*ss(.0,.09,V[:,0]*m),0)))
        return r
    return f
def legw(m): 
    def f(V): return [('hips',np.ones(len(V))),('leg'+S(m),ss(.44,.33,V[:,1])*ss(-.05,.03,V[:,0]*m)),('shin'+S(m),np.where(V[:,1]<.30,ss(.265,.185,V[:,1]),0))]
    return f
def ringpts(y,rx,rz,n=28,a0=0,a1=2*np.pi,cz=0.): a=np.linspace(a0,a1,n); return np.c_[np.sin(a)*rx,np.full(n,y) if np.isscalar(y) else y,np.cos(a)*rz+cz]
def rope(P,r,turns,c1,c2,n=90,seg=7):
    """twisted two-colour cord along a path"""
    p=spline(P,n); T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); u=A(0,1,.01); X=np.cross(T,u); X/=np.linalg.norm(X,axis=1,keepdims=True); Z=np.cross(X,T); o=[]
    for k,c in((0,c1),(np.pi,c2)):
        a=np.linspace(0,turns*2*np.pi,n)+k; q=p+(np.cos(a)[:,None]*X+np.sin(a)[:,None]*Z)*r*.52; o.append((sweep(q,r*.62,r*.62,n,seg=seg,smooth=False),c))
    return o
def back_patch(f,cx,cy,w,h,cell,off=.002,n=14):
    g=lambda P:f(P*A(1,1,-1)); (V,N,F),uv=patch(g,cx,cy,w,h,cell,n,.6,off); return (V*A(1,1,-1),N*A(1,1,-1),F[:,::-1]),uv
def bell(M,c,r,j,gold):
    c=np.asarray(c,float); f=Sub(U(.004,ell(c,r),torus(c,r*.98,r*.10)),U(0,box(c-A(0,r*.75,0),(r*.10,r*.6,r*2)),ell(c+A(0,-r*.25,r*.95),r*.2)),.003); M.add('bell',U(.002,f,torus(c+A(0,r*1.1,0),r*.24,r*.09,A(0,0,1))),gold,'metal',c-r*1.4,c+r*1.6,40,520,gloss=.62,j=j)
def hand(M,m,skin,s=1.):
    d=norm(HA-EL); c=HA+d*.040; X=norm(np.cross(A(0,1,0),d)); R=np.stack([X,norm(np.cross(d,X)),d],1); mm=A(m,1,1)  # local: x side(out), y up-ish, z along the fingers
    at=lambda *v:c+R@(A(*v)*s)
    fs_=[tube([at(-.012,.030-.0195*i,.020),at(.012,.031-.0205*i,.048-.004*abs(i-1.2)),at(-.004,.029-.0195*i,.068-.007*abs(i-1.2))],[.0145*s,.0150*s,.0125*s],8) for i in range(4)]
    f=U(.018,ell(at(0,.0,.008),A(.027,.041,.040)*s,R),U(.007,*fs_)); f=U(.012,f,tube([at(-.012,.030,.002),at(-.034,.034,.026),at(-.032,.026,.048)],[.017*s,.0155*s,.0125*s],8),tube([HA-d*.05,at(0,0,-.01)],[.030,.028],5))
    g=lambda P:f(P*mm); lo=np.minimum((c-.11)*mm,(c+.11)*mm); hi=np.maximum((c-.11)*mm,(c+.11)*mm)
    s1,s2=srgb(skin),srgb('#ee8a74')
    def col(V,N): q=(V*mm-c)@R/s; return lerp(np.tile(s1,(len(V),1)),s2,.45*ss(.040,.075,q[:,2]))
    M.add('hand',g,col,'skin',lo,hi,64,820,gloss=.3,j='fore'+S(m),aor=.03)
def katana(M,a,d,L=.44,j=None,sheath=True,colr='#e0392d',gold='#d99a35',hilt=.15,blade=False,up=(0,1,0)):
    """sword: a = guard position, d = direction of the blade/scabbard, hilt goes the other way"""
    a=np.asarray(a,float); d=norm(d); n=norm(np.cross(np.cross(d,A(*up)),d)); cur=lambda t:a+d*(t*L)-n*(.045*t*t)
    if sheath:
        pts=[cur(t) for t in np.linspace(0,1,8)]; M.raw('saya',sweep(pts,.0135,.021,18,n,seg=10),'#2a2436','plain',gloss=.72,j=j,aor=.04); M.raw('koji',sweep([cur(.97),cur(1.02)],.0150,.0225,3,n,seg=10),gold,'metal',gloss=.6,j=j,ao=False)
        M.raw('koi',sweep([cur(.0),cur(.035)],.0155,.0235,3,n,seg=10),gold,'metal',gloss=.6,j=j,ao=False)
    if blade:
        q=[cur(t) for t in np.linspace(0,1.06,14)]; V=[];F=[]; m=len(q)
        for i,p in enumerate(q):
            w=.0165*(1 if i<m-3 else (m-1-i)/2.6+.02); V+=[p+n*w,p+np.cross(d,n)*.0048,p-n*w*1.15,p-np.cross(d,n)*.0048]
        for i in range(m-1):
            for k in range(4): l=(k+1)%4; x,y,z,w_=i*4+k,i*4+l,(i+1)*4+k,(i+1)*4+l; F+=[[x,z,y],[y,z,w_]]
        V2,N2,F2=flat(np.array(V),np.array(F)); C=np.tile(srgb('#f3f7fb'),(len(V2),1)); M.raw('blade',(V2,N2,F2),C,'metal',gloss=.80,emis=.10,j=j,ao=False)
    t=a-d*.004; M.raw('tsuba',sweep([a-d*.008,a+d*.003],.031,.036,3,n,seg=14),gold,'metal',gloss=.58,j=j,aor=.03)
    h=[a-d*.008-d*hilt*x-n*.012*x*x for x in np.linspace(0,1,6)]; hs=sweep(h,.0125,.0175,40,n,seg=10)
    def hc(V,N): x=-(V-a)@d; u=(V-a)@n; w=np.maximum(ss(.0055,.0030,np.abs(((x*1.0+u*.9)%.026)-.013)),ss(.0055,.0030,np.abs(((x*1.0-u*.9)%.026)-.013))); return lerp(np.tile(srgb(colr),(len(V),1)),srgb('#fbf3e2'),1-w)
    M.raw('tsuka',hs,hc,'cloth',gloss=.25,j=j,aor=.03); e=a-d*(hilt+.008)-n*.012; M.raw('kashira',sweep([e,e-d*.014],.0145,.0195,3,n,seg=10),gold,'metal',gloss=.6,j=j,ao=False)
def body(M,**kw):
    c={**P0,**kw}; W=c['wide']; bl=c['belly']; long_=c['robe']; sl=c['sleeve']; cs={k:(srgb(v) if isinstance(v,str) and v.startswith('#') else v) for k,v in c.items()}
    core=U(.09,ell((0,.690,.002),(.150*W,.130,.116)),ell((0,.555,.006+bl*.02),(.146*W,.135,.122+bl*.035)),cap((-.125,.725,0),(.125,.725,0),.062))
    T=Off(core,.006)
    # skirt of the coat / long robe with soft folds
    y1=.375-(.375-.105)*long_; H=.60-y1; r0,r1=.138*W,(.196+.030*long_)*W
    def cone(off,flare=1.):
        def f(P):
            a=np.arctan2(P[:,0],P[:,2]); t=np.clip((.60-P[:,1])/H,0,1); r=np.hypot(P[:,0],P[:,2]*1.12); R=(r0+(r1-r0)*t**.85*flare+off+(.0075+.004*long_)*np.cos(a*11+.6)*t**1.3+.02*bl*t); return (r-R)*.92
        return f
    sk=lambda P:smax(np.maximum(cone(.004)(P),-cone(-.014)(P)),np.maximum(y1-P[:,1],P[:,1]-.60),.012)
    if not long_:   # front opening
        slit=lambda P:np.maximum(np.abs(P[:,0]-.012)-(.006+.10*np.clip(.56-P[:,1],0,1)),-P[:,2]); sk=Sub(sk,slit,.02); side=lambda P:np.maximum(np.maximum(np.abs(P[:,2]+.01)-(.004+.05*np.clip(.47-P[:,1],0,1)),.05-np.abs(P[:,0])),P[:,1]-.47); sk=Sub(sk,side,.012)
    nk=cap((0,.86,.02),(0,.745,.115),.070,.034); coat=Sub(U(.03,T,sk),nk,.012)
    fold=lambda P:.0045*np.sin(P[:,1]*62+P[:,0]*30)*ss(.10,.02,np.abs(P[:,1]-.60))*ss(.04,.12,np.abs(P[:,0]))
    coat_=lambda P:coat(P)+fold(P)
    hem=lambda V:ss(.0147,.0143,V[:,1]-y1)
    def ccol(V,N):
        C=np.tile(cs['coat'],(len(V),1)); C=lerp(C,cs['coat2'],.35*ss(.50,y1,V[:,1])); 
        if c['pattern'] is not None: C=c['pattern'](V,C,cs)
        C=lerp(C,cs['trim'],hem(V)*(1 if c['haori'] is None else 0)); return C
    M.add('coat',coat_,ccol,'cloth',(-.30*W,y1-.02,-.28),(.30*W,.82,.28),118,3400,gloss=.12,j=(skirtw(.35+.25*long_)),aor=.07,cuts=() if c['haori'] else (lambda V:V[:,1]-y1-.0145,))
    # inner collar, crossed bands
    of=lambda P:T(P)
    zz=lambda x,y,o:surf_z(of,np.array([float(x)]),np.array([float(y)]),.5)[0]+A(0,0,o)
    def lay(P,o,n=26):
        q=spline(P,n)
        for _ in range(30): q=q-np.clip(T(q)-o,-.03,.03)[:,None]*grad(T,q,.003)*.8
        return q,grad(T,q,.004)
    for m in(1,-1): q,g=lay([A(0,.80,-.075),A(m*.066,.80,-.02),A(m*.056,.785,.04),A(m*.028,.715,.10),A(-m*.004,.680,.12)],.006); M.raw('inner',clump(q,.020,.010,g,(1,1),n=20,m=8),cs['under'],'cloth',gloss=.1,j='torso',aor=.04)
    for i,m in enumerate((-1,1)): q,g=lay([A(0,.80,-.085),A(m*.080,.80,-.03),A(m*.080,.775,.04),A(m*.050,.690,.11),A(-m*.010,.625,.12),A(-m*.056,.560,.12)],.008+.005*i); M.raw('band',clump(q,.0235,.0125,g,(1,1),n=26,m=10,bulge=2.6),cs['trim'],'cloth',gloss=.1,j='torso',aor=.04)
    # sash
    ob=lambda P:smax(np.maximum(T(P)-.014,-(T(P)+.02)),np.abs(P[:,1]-.538)-.036,.010)+.0022*np.sin(P[:,1]*260)
    M.add('obi',ob,c['obi'],'cloth',(-.26*W,.48,-.24),(.26*W,.59,.24),76,1000,gloss=.16,j=torsow,aor=.05)
    if c['rope']:
        a=np.linspace(0,2*np.pi,26); d=np.stack([np.sin(a),np.zeros(26),np.cos(a)],1); q=d*.05+A(0,.540,0)
        for _ in range(40): q=q-(evalf(T,q)-.022)[:,None]*d*.8
        for m_,cc in rope(q,.0135,13,1,2,130): M.raw('rope',m_,cs['cord'] if cc==1 else cs['under'],'cloth',gloss=.2,j='torso',aor=.03)
        k=zz(.0,.540,.040); M.add('knot',U(.006,ell(k,(.021,.018,.015)),*[torus(k+A(m*.030,.004,.002),.019,.0072,norm(A(.0,.12,1))) for m in(-1,1)]),c['cord'],'cloth',k-.07,k+.07,56,560,gloss=.22,j='torso',aor=.03)
        for m,l in((-1,.135),(1,.100)): M.raw('cordtail',sweep([k+A(m*.006,-.008,.004),k+A(m*.022,-.040,.012),k+A(m*.026,-l*.75,.006),k+A(m*.032,-l,.010)],.0075,.0075,14,seg=7),c['cord'],'cloth',gloss=.2,j='torso',ao=False)
        bell(M,k+A(.034,-.118,.012),.0175,'torso',c['gold'])
    if not long_:
        def pleg(m): 
            def f(P):
                q=P*A(m,1,1); a=np.arctan2(q[:,0]-.088,q[:,2]); y=q[:,1]; t=np.clip((.42-y)/.30,0,1); R=np.interp(y,[.10,.13,.17,.24,.32,.42,.50],[.050,.062,.094,.112,.114,.106,.09])*(.94+.06*W)+.0052*np.cos(a*9)*ss(.0,.35,t)*ss(1.05,.75,t); r=np.hypot(q[:,0]-.088*W,q[:,2]*.97); return smax((r-R)*.80,np.maximum(.112-y,y-.50),.02)
            return f
        for m in(1,-1): 
            M.add('pant',pleg(m),lambda V,N,m=m:lerp(np.tile(cs['pant'],(len(V),1)),cs['pant']*.62,ss(.0,-.006,.0055*np.cos(np.arctan2(V[:,0]*m-.088,V[:,2])*9)-.001)*.6),'cloth',(min(m*-.05,m*.24),.09,-.17),(max(m*-.05,m*.24),.51,.17),72,1500,gloss=.1,j=legw(m),aor=.06)
            M.raw('cuffband',sweep(ringpts(.120,.056,.058,20,cz=0)+A(m*.088*W,0,0),.010,.0065,20,seg=6,smooth=False),cs['obi'],'cloth',j='shin'+S(m),ao=False)
    for m in(1,-1):
        o=A(m*.088*W,0,0); ft=U(.03,ell(o+A(m*.004,.058,.038),(.052,.040,.080)),cap(o+A(0,.13,-.012),o+A(0,.07,-.012),.046,.044)); gr=tube([o+A(-m*.012,.10,.085),o+A(-m*.014,.060,.125)],[.0035,.006],5); ft=Sub(ft,gr,.012); ft=smax_(ft,lambda P:.026-P[:,1])
        M.add('tabi',ft,c['tabi'] if c['tabi'] else c['skin'],'cloth' if c['tabi'] else 'skin',(o[0]-.07,.02,-.07),(o[0]+.07,.15,.13),56,620,gloss=.1,j='shin'+S(m),aor=.05)
        if c['sandal']:
            sd=lambda P,o=o:smax((np.hypot((P[:,0]-o[0]-m*.003)/.060,(P[:,2]-.030)/.100)-1)*.055,np.abs(P[:,1]-.0155)-.0125,.008); M.add('sole',sd,lambda V,N:cs['straw']*(.80+.28*ss(-.4,.4,np.sin(V[:,2]*260)))[:,None],'straw',(o[0]-.08,-.01,-.09),(o[0]+.08,.04,.15),52,420,gloss=.1,j='shin'+S(m),aor=.03)
            tp=surf_y(ft,o[0]-m*.013,.092); M.raw('strap',join([sweep([tp+A(0,-.012,.012),tp+A(0,.004,-.002),surf_y(ft,o[0]+s*.034,.040)+A(0,.003,0),A(o[0]+s*.053,.026,.000)],.0095,.0060,14,seg=6) for s in(-1,1)]),cs['strap'],'cloth',j='shin'+S(m),ao=False)
    # sleeves and hands
    for m in(1,-1):
        mm=A(m,1,1); d=norm(HA-EL); e2=HA-d*.030; ra=[.074,.080,.084+.006*sl,.078+.022*sl]
        if c['rolled']: e2=EL+d*.03; ra=[.074,.078,.082]
        pts=[SH*A(.80,1,1)+A(0,-.004,0),EL*.45+SH*.55,EL,e2] if not c['rolled'] else [SH*A(.80,1,1)+A(0,-.004,0),EL*.45+SH*.55,e2]
        sv=tube(pts,ra,12); inn=tube([e2-d*.05,e2+d*.06],[ra[-1]*.55,ra[-1]*.86],5); cutp=lambda P,m=m:((P*mm)-e2)@d
        f=lambda P,sv=sv,inn=inn,mm=mm:(lambda q:smax(smax(sv(q)+.0035*np.sin(q@d*80+q[:,2]*20)*ss(.03,.0,np.abs((q-EL)@d)),(q-e2)@d-.004,.012),-inn(q),.008))(P*mm)
        lo,hi=(SH-A(.10,.36,.15)),(HA+A(.14,.42,.13)); L_=np.minimum(lo*mm,hi*mm); H_=np.maximum(lo*mm,hi*mm)
        def scol(V,N,m=m): 
            q=((V*A(m,1,1))-e2)@d; C=np.tile(cs['coat'],(len(V),1)); 
            if c['pattern'] is not None: C=c['pattern'](V,C,cs)
            return lerp(C,cs['trim'],ss(-.0201,-.0199,q))
        M.add('sleeve',f,scol,'cloth',L_,H_,84,1500,gloss=.12,j=armw(m),aor=.06,cuts=(lambda V,m=m:((V*A(m,1,1))-e2)@d+.020,)); hand(M,m,c['skin'])
        if c['rolled']: M.add('arm',lambda P,mm=mm:cap(EL,HA,.040,.034)(P*mm),c['skin'],'skin',np.minimum((EL-.06)*mm,(HA+.06)*mm)-.03,np.maximum((EL-.06)*mm,(HA+.06)*mm)+.03,40,300,gloss=.3,j=armw(m))
    if c['crest']: (m_,uv)=back_patch(coat_,0,.655,.084,.063,CELL[c['crest']]); M.raw('crest',m_,np.ones((len(m_[0]),3)),'cloth',gloss=.12,j='torso',uv=uv,aor=.07)
    if c['guard']:
        for r in range(3):
            y=.752-.046*r; x=.176+.034*r; a=np.linspace(-1,1,7); P=[A(x+.018*(1-t*t)+.026,y-.022*t*t+.030,.074*t) for t in a]; V,N,F=sweep(P,.030,.0085,16,A(.75,.65,0),seg=8); M.raw('plate',(V,N,F),'#cf3a2c','plain',gloss=.55,j='armL',aor=.04)
            M.raw('platerim',sweep([p+A(.022,-.022,0) for p in P],.0055,.0055,16,A(.75,.65,0),seg=6),cs['gold'],'metal',gloss=.5,j='armL',ao=False)
            if r<2:
                for t in(-.7,-.25,.25,.7): b=A(x+.018*(1-t*t)+.046,y-.022*t*t+.018,.074*t); M.raw('lace',sweep([b,b+A(.022,-.026,0)],.0075,.004,4,A(.75,.65,0),seg=6),cs['trim'],'cloth',j='armL',ao=False)
    if c['sword']: katana(M,(.178,.535,.105),(.10,-.38,-.92),.40,j='hips',colr='#2747a0',gold=c['gold'],hilt=.125)
    if c['apron']:
        ap=lambda P:smax(np.maximum(np.minimum(T(P),cone(.004)(P))-.012,-(np.minimum(T(P),cone(.004)(P))-.004)),np.maximum(np.abs(P[:,0])-.105,np.maximum(.300-P[:,1],np.maximum(P[:,1]-.52,-P[:,2]))),.008); M.add('apron',ap,c['apron'],'cloth',(-.13,.28,0),(.13,.54,.30),60,700,gloss=.1,j=skirtw(.45),aor=.04)
    return c
def smax_(a,g): return lambda P:smax(a(P),g(P),.006)
def surf_y(f,x,z,y0=.25):
    P=np.array([[x,y0,z]],float)
    for _ in range(50): P[:,1]-=np.clip(f(P),-.02,.03)*.85
    return P[0]
HD0=A(0,1.105,.012)
def neck(M,skin='#fdd2b8'): M.add('neck',U(.03,cap((0,.90,.0),(0,.72,.0),.060),ell((0,.725,.040),(.075,.085,.080))),skin,'skin',(-.12,.62,-.1),(.12,.90,.15),44,420,j='torso',gloss=.3)
def begin(name,**kw):
    M=Model(name); joints(M,HD0); return M
def player(name='player'):
    M=begin(name); body(M); h=head(M,HD0,.30,browt=-.05,browy=-.01); hair_hero(M,h); neck(M); M.info=dict(hand=(HA+norm(HA-EL)*.045).tolist()); M.save()
if __name__=='__main__': player()
