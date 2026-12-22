"""Kohaku: a small amber fox with a real muzzle, cheek ruffs, cupped ears and a full tail."""
from kit import *
from atlas import CELL
OR,OD,CR,DK=srgb('#f07d22'),srgb('#d05a12'),srgb('#fffaf0'),srgb('#4a2820')
def almond(ex,ey,ew,eu,el,tl):
    up=lambda u:ey+tl*(u/ew)+eu*np.maximum(1-np.abs((u+.12*ew)/(ew*1.12))**2.2,0)**.62; dn=lambda u:ey+tl*(u/ew)-el*np.maximum(1-np.abs((u-.1*ew)/(ew*1.1))**2.2,0)**.55
    return up,dn
def fox_head(M,hd,hu,j='head',look=(0,0),closed=False,open_=0.):
    hd=np.asarray(hd,float); W=lambda f:(lambda P:f((P-hd)/hu)*hu); L=lambda V:(V-hd)/hu; G=lambda V:np.asarray(V,float)*hu+hd
    ex,ey,ew,eu,el,tl=.385,.050,.198,.215,.165,.022
    sk=U(.30,ell((0,.14,-.12),(.84,.70,.74)),ell((0,-.10,.12),(.80,.54,.60)))
    sk=U(.22,sk,*[ell((m*.60,-.22,-.02),(.35,.34,.40)) for m in(-1,1)])                       # cheeks
    mz=U(.12,tube([(0,-.10,.45),(0,-.15,.80),(0,-.175,1.08)],[.36,.215,.135],12),*[ell((m*.105,-.265,.94),(.135,.115,.20)) for m in(-1,1)])
    jw=tube([(0,-.44,.40),(0,-.425,.72),(0,-.385,.99)],[.24,.150,.085],10)
    f1=U(.20,sk,mz); f1=U(.07,f1,jw)
    f1=Sub(f1,U(.1,*[ell((m*(ex+.03),ey+.02,.98),(.25,.25,.30)) for m in(-1,1)]),.18)
    f1=U(.10,f1,*[tube([(m*.13,ey+.23,.62),(m*ex,ey+.31,.60),(m*(ex+.26),ey+.24,.42)],[.02,.045,.015],9) for m in(-1,1)])
    # smile: from under the nose, round the muzzle and up into the cheek
    zf=lambda x,y,f=f1:surf_z(f,*np.broadcast_arrays(np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float))),1.8)
    sx=np.array([0,.045,.105,.165,.215,.265]); sy=np.array([-.330,-.362,-.368,-.345,-.305,-.245]); 
    ln=[]
    for m in(-1,1): ln.append(clump(zf(m*sx,sy)+A(0,0,.004),.0155,.016,(0,0,1),(.7,1,1.05,1,.75,.1),n=18,m=6))
    ln.append(clump(zf([0,0,0],[-.235,-.285,-.335])+A(0,0,.004),.012,.012,(0,0,1),(.9,.9,.9),n=5,m=6))
    f2=Sub(f1,U(0,*[tube(zf(m*sx,sy),[.012,.016,.016,.008],14) for m in(-1,1)]),.02)
    up,dn=almond(ex,ey,ew,eu,el,tl)
    def of(m):
        def g(P): u=P[:,0]*m-ex; c=np.clip(u,-ew,ew); return np.maximum(np.maximum(P[:,1]-up(c),dn(c)-P[:,1]),np.abs(u)-ew)*.6
        return g
    opn=lambda P:np.maximum(np.minimum(of(1)(P),of(-1)(P)),.22-P[:,2]); a=np.linspace(0,np.pi,17); us=-np.cos(a)*ew; rim=[]; hi=[]
    for m in(-1,1):
        if closed: s=zf(m*(ex+us),ey-.05+.10*(1-(us/ew)**2),f2); rim.append(clump(s+A(0,0,.02),.036,.03,(0,.2,1),(.2,.9,1.1,.9,.2),n=18,m=8)); continue
        s=zf(m*(ex+us),up(us),f2); t=zf(m*(ex+ew*np.array([1.06,1.20])),ey+tl+np.array([.030,.060]),f2); rim.append(clump(np.vstack([s[:-1]+A(0,.004,.010),t+A(0,0,.010)]),.033,.028,(0,.4,1),(.35,.8,1.05,1.15,1.15,1.0,.04),n=24,m=8))
        s=zf(m*(ex+us),dn(us),f2); rim.append(clump(s+A(0,-.004,.004),.015,.018,(0,-.2,1),(.7,1,1,1,.8),n=18,m=7))
    ears=[]; tuft=[]; earf=[]
    for m in(-1,1):
        b,md,tp=A(m*.47,.56,-.16),A(m*.60,.98,-.17),A(m*.665,1.43,-.16); fc=norm(A(m*.20,.10,1))
        e=lock([b-A(m*.02,.12,0),b+A(m*.02,.12,0),md,tp],.335,.155,fc,n=16,prof=(.92,1.05,.98,.68,.12)); i=lock([b+A(m*.01,-.02,.135),b+A(m*.03,.2,.15),md+A(0,.02,.13),tp+A(-m*.012,-.16,.07)],.235,.135,fc,n=14,prof=(.9,1.05,.92,.55,.08))
        ears.append(Sub(e,i,.035)); earf.append((b,md,tp,i))
        for q,(dx,h,w,dz) in enumerate([(-.16,.46,.085,.03),(-.08,.60,.095,.06),(.01,.66,.095,.05),(.10,.54,.085,.03),(.17,.38,.075,.01),(-.12,.30,.09,.09),(.04,.36,.10,.10)]):
            r=b+A(m*(dx),-.05,.06); tuft.append((r,[r,r+A(m*.02,h*.45,.075+dz),r+A(m*(.04-dx*.35),h,.02+dz)],w,.045,fc))
    earS=U(0,*ears); f3=U(.09,f2,earS); skin=f3 if closed else Sub(f3,opn,.02)
    def pal(l,N=None):
        ax=np.abs(l[:,0]); x,y,z=l[:,0],l[:,1],l[:,2]; C=np.tile(OR,(len(l),1)); C=lerp(C,OD,.55*ss(.35,.85,y)*ss(.3,-.5,z)); C=lerp(C,srgb('#f9973a'),.55*np.exp(-((ax)/.32)**2)*ss(.0,.4,y)*ss(-.1,.4,z))
        n=.030*np.sin(ax*31)+.03*(noise3(l,9,2)-.5)                                                   # ragged edge of the white
        edge=np.interp(ax,[0,.09,.17,.24,.40,.58,.80,1.1],[-.40,-.06,.02,-.02,-.135,-.11,.02,.10])+n*.6; w=ss(.030,-.030,y-edge)*ss(-.42,-.18,z); w=np.maximum(w,ss(-.42,-.52,y+n)*ss(-.6,-.35,z))
        br=ss(1.,.55,np.sqrt(((ax-.255)/.085)**2+((y-.345-.15*(ax-.25))/.050)**2))*(z>.1); C=lerp(C,CR,np.maximum(w,br*.95))
        C=lerp(C,srgb('#d98d6a'),.30*ss(.10,.0,np.abs(y+.36))*ss(.6,.9,z)*(ax<.2)); er=ss(.62,.74,y-.0*ax); C=lerp(C,DK,er*ss(1.10,1.24,y+n)); return C
    def col(V,N):
        l=L(V); C=pal(l); inn=np.minimum(earf[0][3](l),earf[1][3](l)); C=lerp(C,srgb('#8a4638'),ss(.030,.004,inn)*ss(.5,.62,l[:,1])*ss(-.2,.2,N[:,2])); 
        if not closed: e=np.minimum(of(1)(l),of(-1)(l)); C=lerp(C,srgb('#3a1c14'),ss(.030,.004,e)*(l[:,2]>.2)*.9)
        return C
    def ln_(V):   # hair length: short on the muzzle and round the eyes, long on the cheeks
        l=L(V); ax=np.abs(l[:,0]); z=l[:,2]; w=.62-.46*ss(.55,.85,z)+.50*ss(.55,.95,ax)*ss(.35,-.1,l[:,1])+.35*ss(-.35,-.6,l[:,1])*ss(.5,.1,z)
        w=w*ss(.02,.16,np.minimum(of(1)(l),of(-1)(l))*(z>.1)+9*(z<=.1)); inn=np.minimum(earf[0][3](l),earf[1][3](l)); w=w*(1-ss(.03,.0,inn)*(l[:,1]>.5)*.95); w=np.where(l[:,1]>.7,w*.65,w); w=w*ss(.0,.05,np.min([U(0,*[tube(zf(m*sx,sy),[.012,.012],10) for m in(-1,1)])(l)],0)); return np.clip(w,.0,1)
    M.add('head',W(skin),col,'fur',G((-1.2,-1.0,-1.0)),G((1.2,1.55,1.3)),165,6500,gloss=.1,wind=ln_,j=j,aor=.09*hu/.2)
    # cheek ruffs and ear fluff in combed tufts
    rf=[]
    rr=np.random.default_rng(4)
    for m in(-1,1):
        for q in range(26):    # three rows that sweep back and down from the cheek
            row=q%3; t=(q//3)/8.; an=np.interp(t,[0,1],[28,-88])+rr.uniform(-6,6)+row*5; a=np.radians(an); rad=.66-.07*row
            r=A(m*(.06+rad*np.cos(a)*1.10),-.13+rad*np.sin(a)*.72,.24-.16*row-.10*np.cos(a)); d=A(m*(np.cos(a)*.34+.04),np.sin(a)*.30-.10,-.16-.05*row)*rr.uniform(.85,1.15)*(1.05 if q%2 else .85)
            q_=norm(A(m*np.cos(a)*.7,.30+np.sin(a)*.4,.62)); rf.append(lin(clump([r-d*.45-q_*.05,r+d*.20+q_*.030,r+d*.66+q_*.02,r+d+A(0,-.03,0)],.115,.062,q_,(.55,1,.88,.52,.02),n=9,m=7),hu,hd))
    for x in(-.24,-.12,0,.12,.24): r=A(x,-.54,.24); rf.append(lin(clump([r+A(0,.1,.02),r+A(0,-.05,.05),r+A(x*.3,-.18,.02)],.10,.06,(0,-.2,1),(.7,1,.7,.02),n=8,m=7),hu,hd))
    M.raw('ruff',join(rf),lambda V,N:pal(L(V))*(.92+.12*noise3(L(V),6,4))[:,None],'fur',gloss=.1,wind=lambda V:np.full(len(V),.85),j=j,aor=.05)
    M.raw('earfluff',join([lin(clump(p,w,t,f,(.7,1,.85,.5,.02),n=9,m=7),hu,hd) for _,p,w,t,f in tuft]),lambda V,N:np.tile(CR,(len(V),1))*(.80+.22*ss(.5,1.0,L(V)[:,1]))[:,None],'fur',gloss=.1,wind=lambda V:np.full(len(V),.30),j=j,aor=.05,am=.7)
    M.raw('smile',lin(join(ln),hu,hd),'#4a2018','plain',gloss=.3,j=j,ao=False); M.raw('rim',lin(join(rim),hu,hd),'#2a130e','plain',gloss=.45,j=j,ao=False)
    ns=U(.05,ell((0,-.105,1.185),(.128,.080,.085)),ell((0,-.165,1.20),(.075,.070,.070))); ns=Sub(ns,U(0,*[ell((m*.062,-.150,1.275),(.030,.022,.03)) for m in(-1,1)]),.02); M.add('nose',W(ns),'#2b1b1e','plain',G((-.2,-.3,1.0)),G((.2,.05,1.36)),44,520,gloss=.72,j=j,am=.5)
    if not closed:
        for m in(-1,1):
            zc=zf(m*ex,ey,f1)[0,2]; R=rot('y',m*20); eb=ell((m*(ex-.02),ey,zc-.335),(.37,.38,.34)); (V,N,F),uv=patch(eb,m*ex,ey+.015,.262,.262,CELL['kohaku'],15,1.6); uv[:,0]+=(-look[0]+m*4)/AT[0]; uv[:,1]+=look[1]/AT[1]
            keep=(of(m)(V)<.016)[F].any(1)&(of(m)(V)<.03)[F].all(1); F=F[keep]; sh=.55+.45*ss(.0,.12,up(np.clip(m*V[:,0]-ex,-ew,ew))-V[:,1]); M.raw('eye',(G(V),N,F),np.tile(sh[:,None],(1,3)),'eye',gloss=.95,j=j,uv=uv,ao=False)
    return dict(W=W,L=L,G=G,f=f2,pal=pal)
def shide(p,j,s=1.,yaw=0.,sg=1):
    """folded paper streamer: a zigzag of slanted panels with crisp folds, seen from both sides"""
    V=[];N=[];F=[]; R=rot('y',yaw); w=.036*s
    for k in range(4):
        x=sg*w*.50*k; y=-w*.98*k; z=.004*k+.007*(k%2); sk=w*.26; h=w*1.06
        q=np.array([(x-w*.5,y+sk*.5,z),(x+w*.5,y-sk*.5,z),(x+w*.5,y-h-sk*.5,z+.007),(x-w*.5,y-h+sk*.5,z+.007)])
        for sd in(1,-1):
            a=len(V); nn=norm(A(sg*(.35 if k%2 else -.28),.22 if k%2 else .45,.9))*sd
            for v in q: V.append(R@(v+A(0,0,.0008*sd))+p); N.append(R@nn)
            F+=[[a,a+2,a+1],[a,a+3,a+2]] if sd>0 else [[a,a+1,a+2],[a,a+2,a+3]]
    return np.array(V),np.array(N),np.array(F)
def fox_body(M,sit=False):
    from body import rope,bell
    if not sit:
        hd=A(0,.640,.215); chest=A(0,.365,.105); hip=A(0,.350,-.150); core=U(.10,ell(chest,(.120,.130,.125)),ell((0,.352,-.02),(.104,.105,.16)),ell(hip,(.116,.122,.118)),cap((0,.40,.13),(0,.56,.185),.108,.10))
        legs=[('legFL',(.070,.30,.125),(.072,.17,.120),(.070,.04,.130)),('legFR',(-.070,.30,.125),(-.072,.17,.120),(-.070,.04,.130)),('legBL',(.076,.31,-.165),(.086,.17,-.185),(.080,.04,-.165)),('legBR',(-.076,.31,-.165),(-.086,.17,-.185),(-.080,.04,-.165))]
        tl=[(0,.40,-.225),(.035,.42,-.335),(.11,.50,-.43),(.20,.645,-.455),(.245,.81,-.395),(.205,.935,-.31)]; tr=[.045,.075,.108,.122,.092,.015]; cn=A(0,.485,.150); nn=norm(A(0,.93,.36))
    else:
        hd=A(0,.720,.120); core=U(.11,ell((0,.40,.045),(.122,.17,.120)),ell((0,.20,-.075),(.168,.150,.165)),cap((0,.46,.05),(0,.62,.10),.108,.10)); 
        for m in(-1,1): core=U(.05,core,ell((m*.125,.130,-.010),(.070,.115,.125)),ell((m*.135,.035,.085),(.044,.034,.075)))
        legs=[('legFL',(.066,.34,.110),(.070,.18,.145),(.066,.04,.150)),('legFR',(-.066,.34,.110),(-.070,.18,.145),(-.066,.04,.150))]
        tl=[(.02,.10,-.20),(.14,.10,-.29),(.29,.17,-.27),(.36,.33,-.20),(.35,.48,-.15),(.30,.57,-.11)]; tr=[.05,.085,.118,.122,.090,.015]; cn=A(0,.560,.075); nn=norm(A(0,.96,.28))
    M.joint('body',(0,.36,0)); M.joint('head',hd-A(0,.13,.07),'body')
    for n,a,b,c_ in legs: M.joint(n,a,'body')
    M.joint('tail1',tl[0],'body'); M.joint('tail2',tl[2],'tail1'); M.joint('tail3',tl[3],'tail2')
    f=core; 
    for n,a,b,c_ in legs: a,b,c_=A(*a),A(*b),A(*c_); fr='F' in n[3]; L_=U(.03,tube([a,b,c_],[.068 if fr else .080,.050,.043],9),ell(c_+A(0,-.004,.022),(.050,.036,.062))); f=U(.045,f,L_)
    toes=U(0,*[tube([A(*c_)+A(x,.026,.085),A(*c_)+A(x,.002,.092),A(*c_)+A(x,-.02,.088)],[.004,.006,.004],5) for *_,c_ in legs for x in(-.016,.016)]); f=Sub(f,toes,.010); f=smax2(f,lambda P:.004-P[:,1])
    def pal(V):
        x,y,z=V[:,0],V[:,1],V[:,2]; n=.020*(noise3(V,38,2)-.5)+.012*np.sin(x*150)*np.sin(z*90); C=np.tile(OR,(len(V),1)); C=lerp(C,OD,.45*ss(.42,.50,y)*ss(.1,-.1,z)); 
        ch=np.sqrt((x/.085)**2+((y-(.40 if not sit else .43))/.17)**2); C=lerp(C,CR,ss(1.05,.85,ch+n*8)*ss(.10,.17,z+(.03 if sit else 0)))
        if not sit: C=lerp(C,CR,ss(.285,.255,y+n)*ss(.09,.06,np.abs(x))*ss(.19,.23,y)*ss(-.20,-.15,z))
        else: C=lerp(C,DK,ss(.075,.050,y+n)*ss(.02,.05,z)*ss(.09,.10,np.abs(x)))
        fz=.06 if sit else -9; C=lerp(C,DK,ss(.155 if not sit else .165,.110,y+n)*(z>fz)*((np.abs(x)<.105) if sit else 1)); return C
    def fl(V): y=V[:,1]; return ss(.004,.045,np.abs((V-cn)@nn+.004))*np.clip(.62*ss(.02,.16,y)+.14+.35*ss(.09,.0,np.abs(V[:,0]))*ss(.09,.16,V[:,2])*ss(.28,.36,y),0,1)
    def w(V):
        r=[('body',np.ones(len(V))),('head',ss(.50,.60,V[:,1]+(V[:,2]-.18)*.3) if not sit else ss(.58,.68,V[:,1]))]
        for n,a,b,c_ in legs:
            a=A(*a); d=np.linalg.norm(V-np.stack([np.full(len(V),a[0]),np.minimum(V[:,1],a[1]),np.interp(V[:,1],[c_[1],b[1],a[1]],[c_[2],b[2],a[2]])],1),axis=1); r.append((n,ss(.31,.19,V[:,1])*ss(.115,.085,d)))
        return r
    M.add('body',f,lambda V,N:pal(V),'fur',(-.24,-.01,-.30),(.24,.66,.32),120,3600,gloss=.1,wind=fl,j=w,aor=.07)
    tp=spline(tl,30); tb=tube(tl,tr,22); 
    def tw(V): i=np.argmin(((V[:,None]-tp[None])**2).sum(2),1)/29.; return [('tail1',np.ones(len(V))),('tail2',ss(.28,.50,i)),('tail3',ss(.52,.75,i))]
    def tc(V,N): i=np.argmin(((V[:,None]-tp[None])**2).sum(2),1)/29.; n=.10*(noise3(V,34,5)-.5)+.02*np.sin(np.arctan2(V[:,0],V[:,2]+.4)*9); C=lerp(np.tile(OR,(len(V),1)),OD,.4*ss(.1,.4,i)*ss(.7,.4,i)); return lerp(C,CR,ss(.62,.68,i+n))
    M.add('tail',tb,tc,'fur',np.min(tp,0)-.15,np.max(tp,0)+.15,70,1900,gloss=.1,wind=lambda V:np.full(len(V),1.),j=tw,aor=.08)
    # loose tufts that break up the tail's outline
    r=np.random.default_rng(3); tf=[]; T=np.gradient(tp,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)
    for k in range(52):
        i=int(4+(k/51)**.8*24); a=k*2.4; u=norm(np.cross(T[i],A(1,.1,.2))); v=np.cross(T[i],u); o=np.cos(a)*u+np.sin(a)*v; R_=np.interp(i/29,np.linspace(0,1,len(tr)),tr); p=tp[i]+o*R_*.90; l=.075+.03*r.random(); e=min(i+4,29); in_=(tp[e]-tp[i])*.5; tf.append(clump([p-T[i]*.05-o*.016,p,p+T[i]*l*.55+o*.004+in_*.0,p+T[i]*l-o*.012],.036,.012,o,(.6,1,.8,.03),n=8,m=7))
    M.raw('tailtuft',join(tf),tc,'fur',gloss=.1,wind=lambda V:np.full(len(V),1.),j=tw,aor=.05)
    # chest ruff
    cf=[]
    for k in range(15):
        a=(k%5-2)*.42; row=k//5; p=A(np.sin(a)*.085,(.46 if not sit else .52)-.055*row,0); q=surf_z(f,p[:1],p[1:2],.5)[0]; g=grad(f,q[None],.01)[0]; cf.append(clump([q-g*.008+A(0,.02,0),q+g*.014+A(0,-.022,0),q+g*.012+A(np.sin(a)*.012,-.070,0)],.030,.014,g,(.7,1.05,.8,.03),n=8,m=7))
    M.raw('chest',join(cf),lambda V,N:np.tile(CR,(len(V),1)),'fur',gloss=.1,wind=lambda V:np.full(len(V),.6),j='body',aor=.05)
    fox_head(M,hd,.215)
    # cord collar, bell and paper streamers
    a=np.linspace(0,2*np.pi,26); X=A(1,0,0); Y=np.cross(nn,X); d=np.cos(a)[:,None]*Y+np.sin(a)[:,None]*X; q=cn+d*.07
    for _ in range(40): q=q-(evalf(f,q)-.034)[:,None]*d*.8
    for m_,cc in rope(q,.0165,11,1,2,120,seg=7): M.raw('collar',m_,'#e0392d' if cc==1 else '#fffaf0','cloth',gloss=.2,j='body',aor=.03)
    b=q[np.argmax(q[:,2])]; bell(M,b+A(0,-.030,.022),.028,'body','#d99a35')
    for m in(-1,1): k=q[np.argmin(np.abs(q[:,0]-m*.075)+(q[:,2]<b[2]-.08)*9)]; M.raw('shide',shide(k+A(m*.004,-.010,.030),'body',1.,m*34,m),'#ffffff','plain',gloss=.1,j='body',ao=False)
    M.info=dict(sit=sit)
def smax2(a,g): return lambda P:smax(a(P),g(P),.01)
if __name__=='__main__':
    import sys
    for n,s in(('kohaku',False),('kohaku_sit',True)):
        if len(sys.argv)<2 or n in sys.argv[1:]: M=Model(n); fox_body(M,s); M.save()
