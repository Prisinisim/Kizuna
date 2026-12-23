"""The other spirits. Each has its own shape and materials, with painted eyes set in real sockets."""
import os; os.environ.setdefault('Q','.62')
import kit
from kit import *
from atlas import CELL
from body import rope,bell
H_=lambda s:srgb(s)
def noise(l,f,s,a): return a*(noise3(l,f,s)-.5)
def flame(b,h,w,lean=0.,n=8,m=10):
    """a rounded flame drop as a clean mesh"""
    t=np.linspace(0,1,n+1); r=np.interp(t,[0,.10,.28,.5,.75,1],[.0,.62,1.,.80,.36,.0])*w; a=np.arange(m)/m*2*np.pi; V=[];
    for ti,ri in zip(t,r): V.append(A(*b)+np.stack([np.cos(a)*ri+lean*ti*ti*h,np.full(m,ti*h),np.sin(a)*ri],1))
    V=np.concatenate(V); i=np.arange(n*m).reshape(n,m); j=np.roll(i,-1,1); F=np.concatenate([np.stack([i,i+m,j],-1).reshape(-1,3),np.stack([j,i+m,j+m],-1).reshape(-1,3)]); N=normals(V,F); c=A(*b)+A(0,h*.4,0)
    if ((V-c)*N).sum()<0: N=-N; F=F[:,::-1]
    return V,N,F
def fcol(b,h,c0='#fff3b0',c1='#ffb52e',c2='#ff5a1e'):
    def f(V,N): t=(V[:,1]-b[1])/h; return lerp(lerp(np.tile(H_(c0),(len(V),1)),H_(c1),ss(.05,.45,t)),H_(c2),ss(.45,.95,t))
    return f
class Head:
    def __init__(s,M,hd,hu,j='head'): s.M=M; s.hd=A(*hd); s.hu=hu; s.j=j; s.W=lambda f:(lambda P:f((P-s.hd)/hu)*hu); s.L=lambda V:(V-s.hd)/hu; s.G=lambda V:np.asarray(V,float)*hu+s.hd
    def z(s,f,x,y): return surf_z(f,*np.broadcast_arrays(np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float))),1.9)
    def eyes(s,f,cell,ex=.385,ey=.05,ew=.20,eu=.215,el=.17,tl=.02,pu=2.2,rim='#2a130e',rw=.033,ball=(.37,.38,.34),dz=.335,yaw=20,lid=1.,zmin=.1,sock=True,sz=1.,low=True,single=False):
        up=lambda u:ey+tl*(u/ew)+eu*lid*np.maximum(1-np.abs((u+.10*ew)/(ew*1.10))**pu,0)**.62; dn=lambda u:ey+tl*(u/ew)-el*np.maximum(1-np.abs((u-.08*ew)/(ew*1.08))**pu,0)**.55; ms=(1,) if single else (-1,1)
        def of(m):
            def g(P): u=P[:,0]*m-ex; c=np.clip(u,-ew,ew); return np.maximum(np.maximum(P[:,1]-up(c),dn(c)-P[:,1]),np.abs(u)-ew)*.6
            return g
        opn=lambda P:np.maximum(np.min([of(m)(P) for m in ms],0),zmin-P[:,2]); a=np.linspace(0,np.pi,17); us=-np.cos(a)*ew; R=[]
        for m in ms:
            q=s.z(f,m*(ex+us),up(us)); t=s.z(f,m*(ex+ew*np.array([1.06,1.20])),ey+tl+np.array([.03,.06])); R.append(clump(np.vstack([q[:-1]+A(0,.004,.010),t+A(0,0,.010)]) if not single else q+A(0,.004,.01),rw,rw*.85,(0,.4,1),(.35,.8,1.05,1.15,1.15,1.0,.04) if not single else (.3,1,1.1,1,.3),n=18,m=7))
            if low: R.append(clump(s.z(f,m*(ex+us),dn(us))+A(0,-.004,.004),rw*.45,rw*.55,(0,-.2,1),(.7,1,1,1,.8),n=14,m=6))
            zc=s.z(f,m*ex,ey)[0,2]; eb=ell((m*(ex-.02 if not single else ex),ey,zc-dz),ball); (V,N,F),uv=patch(eb,m*ex,ey+.012,ew*1.32*sz,ew*1.32*sz,CELL[cell],13,1.9); ov=of(m)(V); keep=(ov<ew*.16)[F].any(1); F=F[keep]; V=V-A(0,0,1)*(np.maximum(ov,0)*2.2)[:,None];  sh=.55+.45*ss(.0,.12,up(np.clip(m*V[:,0]-ex,-ew,ew))-V[:,1]); s.M.raw('eye',(s.G(V),N,F),np.tile(sh[:,None],(1,3)),'eye',gloss=.95,j=s.j,uv=uv,ao=False)
        s.M.raw('rim',lin(join(R),s.hu,s.hd),rim,'plain',gloss=.45,j=s.j,ao=False); s.sock=lambda V:np.min([of(m)(V) for m in ms],0)
        return Sub(f,opn,.02) if sock else f
    def add(s,name,f,col,kind,lo,hi,res=120,tris=4000,**k): return s.M.add(name,s.W(f),col,kind,s.G(lo),s.G(hi),res,tris,j=k.pop('j',s.j),**k)
    def raw(s,name,ms,col,kind,**k): s.M.raw(name,lin(join(ms) if isinstance(ms,list) else ms,s.hu,s.hd),col,kind,j=k.pop('j',s.j),**k)
    def smile(s,f,xs,ys,w=.016,col='#4a2018'): 
        s.raw('smile',[clump(s.z(f,np.array(xs),np.array(ys))+A(0,0,.004),w,w,(0,0,1),(.15,.9,1.05,1.05,.9,.15),n=18,m=6)],col,'plain',gloss=.3,ao=False)
def rig(M,hd,legs,tail=None,body=(0,.36,0),nk=(0,.13,.05)):
    M.joint('body',body); M.joint('head',A(*hd)-A(*nk),'body')
    for n,a in legs: M.joint(n,a,'body')
    if tail: M.joint('tail1',tail[0],'body'); M.joint('tail2',tail[1],'tail1'); M.joint('tail3',tail[2],'tail2')
def limbw(legs,r=.085,y0=.24,y1=.30,extra=()):
    """legs: (name, pivot, end) ; weight by closeness to the limb below its pivot"""
    def w(V):
        o=[('body',np.ones(len(V)))]
        for n,a,b in legs:
            a,b=A(*a),A(*b); d=b-a; L=np.linalg.norm(d); d/=L; t=(V-a)@d; q=np.linalg.norm(V-a-np.clip(t,0,L*1.3)[:,None]*d,axis=1); o.append((n,ss(.0,.35*L,t)*ss(r*1.35,r*.95,q)))
        return o+[e(V) for e in extra]
    return w
def tailw(tp,k=(.28,.50,.52,.75)):
    tp=np.asarray(tp); n=len(tp)-1.
    def tw(V): i=np.argmin(((V[:,None]-tp[None])**2).sum(2),1)/n; return [('tail1',np.ones(len(V))),('tail2',ss(k[0],k[1],i)),('tail3',ss(k[2],k[3],i))]
    tw.i=lambda V:np.argmin(((V[:,None]-tp[None])**2).sum(2),1)/n; return tw
def tufts(tp,tr,n,l,seed=3,w=.036):
    r=np.random.default_rng(seed); tf=[]; T=np.gradient(tp,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); K=len(tp)-1
    for k in range(n):
        i=int(3+(k/n)**.8*(K-5)); a=k*2.4; u=norm(np.cross(T[i],A(1,.1,.2))); v=np.cross(T[i],u); o=np.cos(a)*u+np.sin(a)*v; R=np.interp(i/K,np.linspace(0,1,len(tr)),tr); p=tp[i]+o*R*.9; q=l*(1+.4*r.random()); tf.append(clump([p-T[i]*.05-o*.016,p,p+T[i]*q*.55+o*.004,p+T[i]*q-o*.012],w,.012,o,(.6,1,.8,.03),n=7,m=6))
    return join(tf)
def crystals(M,ps,col='#a45cff',j=None):
    for b,d,L in ps:
        d=norm(d); a=np.arange(6)/6*2*np.pi; x=norm(np.cross(d,A(.3,.5,1))); z=np.cross(d,x); w=L*.22; ring=lambda h,s:A(*b)+d*h+np.outer(np.cos(a),x)*s+np.outer(np.sin(a),z)*s; V=np.vstack([ring(-.02,w*.8),ring(L*.62,w),A(*b)+d*L]); F=[]
        for q in range(6): e=(q+1)%6; F+=[[q,6+q,e],[e,6+q,6+e],[6+q,12,6+e]]
        V2,N2,F2=flat(V,np.array(F))
        if ((V2-A(*b)-d*L*.3)*N2).sum()<0: N2=-N2; F2=F2[:,::-1]
        M.raw('cry',(V2,N2,F2),lambda V,N,b=A(*b),d=d,L=L:lerp(np.tile(H_(col),(len(V),1)),H_('#ecd2ff'),ss(.2,1.,(V-b)@d/L)),'crystal',gloss=.7,emis=.30,j=j,ao=False)
def leafm(p,d,up,L,w,n=9):
    d=norm(d); up=norm(A(*up)); x=norm(np.cross(d,up)); up=np.cross(x,d); V=[];F=[]; t=np.linspace(0,1,n)
    for ti in t:
        r=w*np.sin(np.pi*ti**.75)**.8*(1 if ti<1 else 0); c=A(*p)+d*L*ti+up*(.10*L*np.sin(ti*np.pi)); V+=[c-x*r+up*r*.30,c,c+x*r+up*r*.30]
    for i in range(n-1):
        a=i*3
        for k in(0,1): F+=[[a+k,a+k+1,a+k+3],[a+k+1,a+k+4,a+k+3]]
    V=np.array(V); F=np.array(F); N=normals(V,F); 
    if (N@up).mean()<0: N=-N; F=F[:,::-1]
    V=np.vstack([V,V-N*.002]); N=np.vstack([N,-N]); F=np.vstack([F,F[:,::-1]+len(V)//2]); return V,N,F
S={}
def spirit(n): return lambda f:S.__setitem__(n,f)
def collar(M,f,cn,nn,off,r,j='body',b=.024,c1='#e0392d',c2='#fffaf0',turns=10):
    a=np.linspace(0,2*np.pi,24); X=A(1,0,0); nn=norm(A(*nn)); Y=np.cross(nn,X); d=np.cos(a)[:,None]*Y+np.sin(a)[:,None]*X; q=A(*cn)+d*.05
    for _ in range(50): q=q-(evalf(f,q)-off)[:,None]*d*.8
    for m_,cc in rope(q,r,turns,1,2,90,seg=6): M.raw('collar',m_,c1 if cc==1 else c2,'cloth',gloss=.2,j=j,aor=.03)
    k=q[np.argmax(q[:,2])]; bell(M,k+A(0,-b*1.05,b*.8),b,j,'#d99a35')
@spirit('hinoko')
def _(M):   # a hearth cat: cream coat, a saddle of flame, soot on its paws, and two tails that burn like candles
    hd=A(0,.590,.135); hu=.255; CR,OR,RD,SO=H_('#fff1da'),H_('#f58a35'),H_('#e2502a'),H_('#4b3a40')
    legs=[('legFL',(.082,.28,.105),(.088,.04,.130)),('legFR',(-.082,.28,.105),(-.088,.04,.130)),('legBL',(.092,.27,-.135),(.100,.04,-.130)),('legBR',(-.092,.27,-.135),(-.100,.04,-.130))]
    tl={1:[(.030,.36,-.215),(.090,.37,-.330),(.195,.47,-.390),(.235,.63,-.350),(.175,.76,-.300)],-1:[(-.030,.36,-.215),(-.075,.35,-.335),(-.180,.41,-.420),(-.265,.53,-.400),(-.245,.66,-.340)]}; tr=[.050,.050,.046,.042,.030]
    M.joint('body',(0,.34,0)); M.joint('head',hd-A(0,.13,.05),'body'); [M.joint(n,a,'body') for n,a,b in legs]; M.joint('tail1',(0,.36,-.21),'body'); M.joint('tail2',tl[1][1],'tail1'); M.joint('tail3',tl[-1][1],'tail1')
    bd=U(.10,ell((0,.330,.075),(.138,.138,.130)),ell((0,.325,-.105),(.146,.142,.140)),cap((0,.38,.10),(0,.50,.12),.105,.10))
    for n,a,b in legs: bd=U(.045,bd,cap(a,b,.068,.050),ell(A(*b)+A(0,-.004,.022),(.056,.040,.066)))
    bd=smax2(bd,lambda P:.004-P[:,1])
    def lick(z): return .045*np.abs(((z*8.2)%1)-.5)*2-.045*np.abs(((z*8.2+.35)%2)/2-.5)   # tongues along the edge of the saddle
    def bc(V,N):
        n=noise(V,40,2,.014); C=np.tile(CR,(len(V),1)); y=V[:,1]+n; e=y-(.335+lick(V[:,2])*1.5+.05*ss(.04,.12,V[:,2])); on=(V[:,2]<.10)
        C=lerp(C,OR,ss(-.006,.006,e)*on); C=lerp(C,RD,ss(.045,.055,e+n)*on); return lerp(C,SO,ss(.105,.080,y+.03*np.sin(np.arctan2(V[:,0],V[:,2])*7)))
    M.add('body',bd,bc,'fur',(-.24,-.01,-.29),(.24,.64,.27),130,5200,gloss=.1,wind=lambda V:np.clip(.6*ss(.05,.16,V[:,1])+.10,0,1),j=limbw(legs,.082,extra=(lambda V:('head',ss(.47,.55,V[:,1]+.4*np.minimum(V[:,2]-.06,0))),)),aor=.07)
    for m,jn in((1,'tail2'),(-1,'tail3')):
        P=np.array(tl[m]); tp=spline(P,26); fr=lambda V,tp=tp:np.argmin(((V[:,None]-tp[None])**2).sum(2),1)/25.+noise(V,40,3,.05)
        tc=lambda V,N,fr=fr:(lambda t:lerp(lerp(lerp(np.tile(OR,(len(V),1)),RD,(np.abs((t*4.2)%1-.5)<.17)*(t<.66)*1.),CR,ss(.66,.70,t)),SO,ss(.90,.94,t)))(fr(V))
        jj=lambda V,jn=jn,fr=fr:[('tail1',np.ones(len(V))),(jn,ss(.16,.40,fr(V)))]
        M.add('tail%d'%m,tube(P,tr,20),tc,'fur',P.min(0)-.08,P.max(0)+.08,64,1050,gloss=.1,wind=lambda V:np.full(len(V),.8),j=jj,aor=.06)
        b=P[-1]+norm(P[-1]-P[-2])*.012; b[1]+=.004
        M.raw('fl%d'%m,flame(b,.200 if m>0 else .170,.056,.05*m),fcol(b,.200 if m>0 else .170),'glow',emis=1.0,j=jn,ao=False); M.raw('fi%d'%m,flame(b+A(0,.004,0),.105,.034,.03*m),'#fffbe0','glow',emis=1.6,j=jn,ao=False)
    h=Head(M,hd,hu); f=U(.3,ell((0,.06,-.08),(.96,.80,.82)),ell((0,-.24,.12),(.94,.56,.72))); f=U(.18,f,*[ell((m*.52,-.30,.30),(.36,.28,.36)) for m in(-1,1)]); f=Sub(f,U(.1,*[ell((m*.42,-.03,1.02),(.28,.30,.24)) for m in(-1,1)]),.2)
    zf=h.z(f,0,-.33)[0,2]; f=U(.07,f,*[ell((m*.105,-.37,zf-.02),(.150,.115,.10)) for m in(-1,1)],ell((0,-.50,zf-.09),(.12,.08,.09)))
    ear=lambda k,z,w:U(.05,*[lock([(m*(.50),.42,-.10+z),(m*.62,.80,-.10+z),(m*.735,1.20*k,-.13+z)],w,.13,(m*.35,0,1),prof=(1.2,.92,.42,.06),n=11) for m in(-1,1)])
    er=Sub(ear(1.,0,.32),ear(.94,.115,.205),.03)
    skn=h.eyes(f,'wild_gold',ex=.415,ey=-.01,ew=.215,eu=.225,el=.185,tl=.035,rim='#3a2026')
    edge=lambda l:(lambda ax,z,y:y-(.47-.62*ss(.15,-.55,z)+.13*np.abs(((ax*2.9+.5)%1)-.5)*2-.07))(np.abs(l[:,0]),l[:,2],l[:,1])   # the lit cap, with a flame-tongued edge
    fm=lambda l,s=1.:(lambda y:s*.125*np.clip(np.interp(y,[-.02,.03,.12,.25,.38,.50],[0,.62,1.,.70,.26,0]),0,1)-np.abs(l[:,0]-.018*np.sin(y*11)))(.0+(l[:,1]-.10)/s*1.0+(1-1/s)*.0)
    def hc(V,N):
        l=h.L(V); ax=np.abs(l[:,0]); y=l[:,1]; fr=l[:,2]>.3; C=np.tile(CR,(len(l),1)); e=edge(l)
        C=lerp(C,OR,ss(-.004,.004,e)); C=lerp(C,RD,ss(.13,.17,e)); C=lerp(C,CR,ss(.052,.044,np.clip(-fm(l),0,1))*fr*(y<.66))
        for q in(0,1): C=lerp(C,OR,ss(.004,-.004,np.abs(y+.13+.19*q-.25*(ax-.8))-.050*ss(.60,.86,ax))*(ax>.60)*(l[:,2]>-.45))   # stripes on the cheeks
        C=lerp(C,H_('#ffb09a'),.6*ss(1,0,np.sqrt(((ax-.60)/.22)**2+((y+.34)/.16)**2))*(l[:,2]>.2))
        C=lerp(C,H_('#ffc0a8'),ss(.55,.62,y)*(N[:,2]>.35)*ss(.17,.12,np.abs(ax-.615-.12*(y-.7)))*(l[:,2]>-.14)*(y<1.02)); return lerp(C,SO,ss(1.02,1.05,y))
    h.add('head',U(.06,skn,er),hc,'fur',(-1.35,-.95,-1.05),(1.35,1.35,1.15),150,7600,gloss=.1,wind=lambda V:(lambda l:np.clip((.55-.35*ss(.55,.85,l[:,2]))*ss(.02,.16,h.sock(l)+9*(l[:,2]<=.1))*(1-.8*ss(.03,-.02,-fm(l)-.03)*(l[:,2]>.3)),0,1))(h.L(V)),aor=.03)
    tf=[]   # fluffy cheeks
    for m in(-1,1):
        for k,(y,L) in enumerate(((-.16,.16),(-.36,.24),(-.54,.20))): o=A(m*(.84-.05*k),y,.10-.03*k); tf.append(clump([h.G(o-A(m*.16,-.04,0)),h.G(o+A(m*.08,-.02,.0)),h.G(o+A(m*L,-.09,-.03)),h.G(o+A(m*(L+.12),-.21,-.06))],.036,.024,(0,.1,1),(.9,1.15,.7,.04),n=10,m=8))
    M.furtris=9000; M.raw('cheek',join(tf),H_('#fff9ee'),'fur',gloss=.1,wind=lambda V:np.full(len(V),.35),j='head',aor=.04)
    for yy,w_,hh,cc,oo in((.10,.115,.44,'#dc3f22',.035),(.115,.060,.24,'#ffc23c',.050)):   # the flame on its brow
        P=np.array([h.z(f,.055*np.sin(t*6.3)*t,yy+hh*t)[0]+A(0,.35,1)*oo for t in np.linspace(0,1,9)]); h.raw('mark',[clump(P,w_,.012,(0,.4,1),(.25,.9,1.1,.72,.36,.03),n=18,m=10)],cc,'plain',gloss=.15,emis=.12,ao=False)
    zn=h.z(f,0,-.285)[0,2]; h.add('nose',U(.03,ell((0,-.270,zn+.015),(.070,.040,.045)),ell((0,-.300,zn+.015),(.030,.030,.040))),'#e8607a','plain',(-.2,-.45,zn-.15),(.2,-.1,zn+.2),30,240,gloss=.7)
    for m in(-1,1): h.smile(f,[0,m*.05,m*.12,m*.19,m*.235],[-.395,-.455,-.475,-.445,-.385],.016)
    wk=[]
    for m in(-1,1):
        for k,(y,dy) in enumerate(((-.30,.07),(-.40,-.03))): p=h.z(f,m*.50,y)[0]; wk.append(sweep([p,p+A(m*.26,dy*.6,.02),p+A(m*.50,dy*1.0-.02,-.06)],.012,.012,9,seg=5,prof=(1.2,.9,.15)))
    h.raw('whisk',wk,'#6a5258','plain',ao=False)
    collar(M,bd,(0,.445,.100),(0,.90,.44),.018,.018)
@spirit('kappachi')
def _(M):
    hd=A(0,.570,.03); hu=.255; ar=[('legFL',(.125,.345,.03),(.225,.225,.095)),('legFR',(-.125,.345,.03),(-.225,.225,.095))]; lg=[('legBL',(.078,.18,0),(.095,.03,.03)),('legBR',(-.078,.18,0),(-.095,.03,.03))]; T1,T2='#3fb79a','#23806f'
    M.joint('body',(0,.25,0)); M.joint('head',hd-A(0,.17,0),'body'); [M.joint(n,a,'body') for n,a,b in ar+lg]
    bd=U(.05,ell((0,.275,.0),(.145,.155,.125)),ell((0,.215,.015),(.155,.12,.14)))
    for n,a,b in ar: bd=U(.03,bd,tube([a,(A(*a)+A(*b))/2+A(0,-.012,0),b],[.046,.040,.040],7),*[tube([b,A(*b)+A(np.sign(b[0])*(.014+.014*k),-.030+.0*k,.018-.026*k)*1.4],[.030,.016],4) for k in(-1,0,1)])
    for n,a,b in lg: bd=U(.03,bd,cap(a,b,.064,.050),*[tube([A(*b)+A(0,-.004,-.01),A(*b)+A(k*.034,-.014,.085)],[.034,.021],5) for k in(-1,0,1)])
    bd=smax2(bd,lambda P:.004-P[:,1])
    def bc(V,N):
        b=np.sqrt((V[:,0]/.105)**2+((V[:,1]-.255)/.120)**2); C=lerp(np.tile(H_(T1),(len(V),1)),H_(T2),.55*ss(.16,.24,np.abs(V[:,0]))+.5*ss(.10,.02,V[:,1])); w=ss(1.04,.95,b)*(V[:,2]>.02); C=lerp(C,H_('#f3d79a'),w); return lerp(C,H_('#d9ae66'),w*ss(.12,.04,np.abs(((V[:,1]-.02)/.052)%1-.5)-.0)*.6)
    M.add('body',bd,bc,'skin',(-.31,-.01,-.19),(.31,.46,.20),110,3600,gloss=.55,j=limbw(ar+lg,.075),aor=.07)
    sc=A(0,.300,-.105); se=ell(sc,(.180,.190,.105)); 
    cs=[(0,.0)]+[(np.sin(a)*.105,np.cos(a)*.115) for a in np.arange(6)*np.pi/3+.0]; 
    def plates(P): d=np.stack([np.hypot(P[:,0]-x,P[:,1]-sc[1]-y) for x,y in cs],0); d.sort(0); return d[1]-d[0]
    sh=lambda P:smax(se(P)+.012*ss(.022,.0,plates(P)),P[:,2]+.070,.02); M.add('shell',sh,lambda V,N:lerp(lerp(np.tile(H_('#6b8f3a'),(len(V),1)),H_('#9fbf52'),.6*ss(.0,.09,plates(V))),H_('#4a5f28'),ss(.016,.004,plates(V))),'plain',(-.22,.07,-.24),(.22,.52,-.04),90,2200,gloss=.5,j='body',aor=.05)
    a=np.linspace(0,2*np.pi,25); M.raw('shellrim',sweep(np.c_[np.sin(a)*.178,sc[1]+np.cos(a)*.188,np.full(25,-.078)],.020,.016,25,seg=8,smooth=False,up=(0,0,1)),'#f1dfae','plain',gloss=.4,j='body',aor=.04)
    h=Head(M,hd,hu); f=U(.3,ell((0,.10,-.06),(.98,.82,.92)),ell((0,-.22,.10),(.92,.62,.80))); f=U(.2,f,*[ell((m*.50,-.30,.42),(.34,.28,.30)) for m in(-1,1)]); f=Sub(f,U(.1,*[ell((m*.44,.0,1.05),(.28,.30,.24)) for m in(-1,1)]),.2); f0=f
    bk=U(.05,ell((0,-.26,.92),(.255,.085,.22)),ell((0,-.225,.86),(.17,.11,.18))); bl=ell((0,-.365,.85),(.20,.060,.17)); nos=U(0,*[ell((m*.07,-.17,1.045),(.022,.018,.03)) for m in(-1,1)])
    skn=h.eyes(f,'wild_gold',ex=.42,ey=.05,ew=.205,eu=.215,el=.185,tl=.0,rim='#0f3a34')
    def hc(V,N): l=h.L(V); ax=np.abs(l[:,0]); C=lerp(np.tile(H_(T1),(len(l),1)),H_(T2),.5*ss(.3,-.6,l[:,2])); C=lerp(C,H_('#ff9d8a'),.6*ss(1,0,np.sqrt(((ax-.62)/.20)**2+((l[:,1]+.30)/.13)**2))*(l[:,2]>.2)); return lerp(C,H_('#8fe0c0'),.5*ss(-.35,-.7,l[:,1]))
    h.add('head',skn,hc,'skin',(-1.15,-1.0,-1.1),(1.15,1.1,1.15),130,4600,gloss=.55,aor=.03)
    h.add('beak',Sub(U(.02,bk,bl),nos,.02),lambda V,N:lerp(np.tile(H_('#ffc23c'),(len(V),1)),H_('#e08a1e'),ss(.0,-.12,h.L(V)[:,1]+.29)),'plain',(-.35,-.5,.5),(.35,-.05,1.25),56,900,gloss=.55,aor=.03)
    dish=Sub(ell((0,.90,-.06),(.56,.15,.56)),ell((0,1.04,-.06),(.46,.16,.46)),.03); h.add('dish',dish,lambda V,N:lerp(np.tile(H_('#fbfdff'),(len(V),1)),H_('#4a8fd0'),ss(.02,.012,np.abs(np.hypot(h.L(V)[:,0],h.L(V)[:,2]+.06)-.545))),'plain',(-.65,.7,-.7),(.65,1.12,.6),70,1200,gloss=.75,aor=.03)
    h.add('water',ell((0,.955,-.06),(.44,.035,.44)),'#6fd2f5','crystal',(-.5,.85,-.55),(.5,1.02,.45),50,400,gloss=.95,emis=.12)
    hr=[]
    for r_,(m,y0,L_,w) in enumerate(((17,.80,.50,.15),(13,.86,.36,.15))):
        for i in range(m):
            q=(i+.5*r_)/m*2*np.pi; d=A(np.sin(q),0,np.cos(q)); L2=L_*(.72 if d[2]>.4 else 1.15)*(1+.12*(i%2)); p=A(0,y0,-.06)+d*.48; hr.append(clump([p,p+d*.26+A(0,-.05,0),p+d*(.42 if d[2]<.4 else .36)+A(0,-.30*L2/.5,0),p+d*(.50 if d[2]<.4 else .44)+A(0,-.62*L2/.5,0)],w,.05,norm(d+A(0,.4,0)),(.8,1.1,.9,.04),n=9,m=7))
    h.raw('leafhair',hr,lambda V,N:lerp(np.tile(H_('#2c6b3c'),(len(V),1)),H_('#6fb04a'),ss(.3,.95,h.L(V)[:,1])),'plain',gloss=.35,aor=.05)
@spirit('tsuchimaru')
def _(M):
    hd=A(0,.545,.075); hu=.250; ar=[('legFL',(.110,.325,.07),(.150,.15,.125)),('legFR',(-.110,.325,.07),(-.150,.15,.125))]; lg=[('legBL',(.095,.17,-.02),(.115,.035,.03)),('legBR',(-.095,.17,-.02),(-.115,.035,.03))]; B1,B2,DK,CR=[H_(x) for x in('#a8713e','#7d4f2a','#4a2f24','#ffeccb')]
    tl=[(0,.17,-.13),(.09,.16,-.24),(.20,.24,-.30),(.25,.38,-.27),(.22,.49,-.20)]; tr=[.055,.095,.115,.100,.02]; tp=spline(tl,24)
    M.joint('body',(0,.25,0)); M.joint('head',hd-A(0,.15,.05),'body'); [M.joint(n,a,'body') for n,a,b in ar+lg]; M.joint('tail1',tl[0],'body'); M.joint('tail2',tl[2],'tail1'); M.joint('tail3',tl[3],'tail2')
    bd=U(.06,ell((0,.255,.0),(.170,.170,.150)),ell((0,.330,.03),(.130,.120,.115)))
    for n,a,b in ar: bd=U(.035,bd,cap(a,b,.058,.050),ell(A(*b)+A(0,-.02,.012),(.050,.042,.052)))
    for n,a,b in lg: bd=U(.04,bd,cap(a,b,.075,.055),ell(A(*b)+A(0,-.004,.030),(.060,.040,.080)))
    bd=smax2(bd,lambda P:.004-P[:,1])
    def bc(V,N):
        n=noise(V,36,2,.02); C=lerp(np.tile(B1,(len(V),1)),B2,.5*ss(.05,-.12,V[:,2])); b=np.sqrt((V[:,0]/.115)**2+((V[:,1]-.24)/.13)**2); C=lerp(C,CR,ss(1.08,.92,b+n*5)*(V[:,2]>.02)); C=lerp(C,DK,ss(.075,.050,V[:,1]+n)); return lerp(C,DK,ss(.20,.165,V[:,1]+n)*ss(.105,.125,np.abs(V[:,0]))*(V[:,2]>.05))
    M.add('body',bd,bc,'fur',(-.27,-.01,-.20),(.27,.48,.22),110,3000,gloss=.1,wind=lambda V:np.clip(.75*ss(.03,.14,V[:,1])+.1,0,1)*ss(-.16,-.05,V[:,2]),j=limbw(ar+lg,.08),aor=.07)
    r=np.random.default_rng(7); rk=[((-.0,.345,-.150),(.150,.135,.085)),((.095,.235,-.150),(.090,.100,.070)),((-.100,.225,-.145),(.085,.095,.070)),((.0,.435,-.095),(.085,.055,.065))]
    st=U(.012,*[Off(box(c,A(*s)*.86,.03,rot('z',r.uniform(-24,24))@rot('y',r.uniform(-20,20))),.008) for c,s in rk]); st_=lambda P:st(P)+.010*(noise3(P,22,3)-.5)
    M.add('stone',st_,lambda V,N:lerp(np.tile(H_('#9c9a94'),(len(V),1))*(.84+.32*noise3(V,40,2))[:,None],H_('#7fae3c')*(.8+.4*noise3(V,60,4))[:,None],ss(.05,.38,N[:,1]+noise(V,30,5,.8))),'stone',(-.23,.08,-.27),(.23,.53,.0),80,1900,gloss=.15,j='body',aor=.06)
    tw=tailw(tp)
    def tc(V,N): i=tw.i(V)+noise(V,34,5,.05); return lerp(np.tile(B1,(len(V),1)),DK,np.maximum((np.abs((i*3.1)%1-.5)<.20).astype(float),ss(.86,.90,i)))
    M.add('tail',tube(tl,tr,20),tc,'fur',np.min(tp,0)-.13,np.max(tp,0)+.13,64,1500,gloss=.1,wind=lambda V:np.ones(len(V)),j=tw,aor=.08); M.raw('tt',tufts(tp,tr,34,.07),tc,'fur',gloss=.1,wind=lambda V:np.ones(len(V)),j=tw,aor=.05)
    h=Head(M,hd,hu); f=U(.3,ell((0,.10,-.10),(.92,.74,.80)),ell((0,-.16,.10),(.90,.55,.66))); f=U(.22,f,*[ell((m*.62,-.24,.02),(.34,.32,.38)) for m in(-1,1)]); mz=U(.1,tube([(0,-.10,.48),(0,-.17,.82),(0,-.19,.98)],[.32,.21,.14],9),*[ell((m*.10,-.27,.86),(.135,.115,.17)) for m in(-1,1)]); f=U(.16,f,mz); f=Sub(f,U(.1,*[ell((m*.42,.05,1.0),(.25,.25,.28)) for m in(-1,1)]),.18); er=[]
    for m in(-1,1): er.append(Sub(ell((m*.64,.70,-.14),(.25,.27,.13)),ell((m*.65,.70,.0),(.16,.18,.08)),.03))
    f1=U(.07,f,*er); skn=h.eyes(f,'kohaku',ex=.375,ey=.06,ew=.185,eu=.195,el=.165,tl=-.02,rim='#1c100c'); skn=U(.07,skn,*er)
    def hc(V,N):
        l=h.L(V); ax=np.abs(l[:,0]); n=noise(l,9,2,.06); C=lerp(np.tile(B1,(len(l),1)),B2,.5*ss(.3,-.5,l[:,2])); C=lerp(C,H_('#c98d52'),.6*np.exp(-(ax/.22)**2)*ss(0,.4,l[:,1])); msk=np.sqrt(((ax-.46)/.34)**2+((l[:,1]-.02+.35*(ax-.42))/.235)**2)+n; C=lerp(C,DK,ss(1.06,.90,msk)*(l[:,2]>.0)); br=np.sqrt(((ax-.40)/.24)**2+((l[:,1]-.38+.22*(ax-.35))/.085)**2)+n; C=lerp(C,CR,ss(1.05,.85,br)*(l[:,2]>.1)); m_=np.sqrt((ax/.32)**2+((l[:,1]+.25)/.24)**2)+n; C=lerp(C,CR,ss(1.08,.92,m_)*(l[:,2]>.35)); C=lerp(C,CR,ss(-.44,-.54,l[:,1]+n)*ss(-.4,.0,l[:,2])); C=lerp(C,DK,ss(.72,.84,l[:,1]+n)*(ax>.4)); return lerp(C,H_('#d8a08a'),(np.hypot((ax-.65)/.15,(l[:,1]-.68)/.17)<1)*(N[:,2]>.3))
    def hw(V): l=h.L(V); ax=np.abs(l[:,0]); w=.70-.45*ss(.5,.85,l[:,2])+.35*ss(.6,.95,ax)*(l[:,1]<.3); return np.clip(w*ss(.02,.16,h.sock(l)+9*(l[:,2]<=.1))*(1-.9*(l[:,1]>.56)*(N_(l))),0,1)
    N_=lambda l:(np.hypot((np.abs(l[:,0])-.65)/.18,(l[:,1]-.70)/.20)<1)*(l[:,2]>-.12)
    h.add('head',skn,hc,'fur',(-1.15,-.85,-1.0),(1.15,1.05,1.2),130,4600,gloss=.1,wind=hw,aor=.03)
    h.add('nose',U(.04,ell((0,-.11,1.055),(.115,.075,.075)),ell((0,-.16,1.06),(.06,.06,.055))),'#241615','plain',(-.2,-.3,.9),(.2,.02,1.2),36,320,gloss=.75)
    for m in(-1,1): h.smile(f,[0,m*.06,m*.13,m*.19,m*.23],[-.325,-.355,-.345,-.31,-.26],.015)
    ruff=[]; rr=np.random.default_rng(4)
    for m in(-1,1):
        for q in range(16): row=q%2; a=np.radians(np.interp(q//2,[0,7],[18,-80])+row*6); p=A(m*(.10+.62*np.cos(a)*1.1),-.16+.60*np.sin(a)*.72,.16-.16*row); d=A(m*(np.cos(a)*.30+.03),np.sin(a)*.26-.08,-.14); g=norm(A(m*np.cos(a)*.7,.3+np.sin(a)*.4,.62)); ruff.append(clump([p-d*.4-g*.05,p+d*.2+g*.03,p+d*.66+g*.02,p+d],.11,.06,g,(.55,1,.85,.03),n=8,m=6))
    h.raw('ruff',ruff,hc,'fur',gloss=.1,wind=lambda V:np.full(len(V),.8),aor=.05)
    M.raw('leaf',join([leafm(h.G((-.02,.78,.12)),A(.75,.32,.35),(-.2,1,.1),.17,.052),leafm(h.G((-.04,.78,.10)),A(-.7,.42,.2),(.2,1,.1),.11,.036)]),lambda V,N:np.tile(H_('#6cbf3a'),(len(V),1)),'plain',gloss=.4,j='head',ao=False)
def smax2(a,g): return lambda P:smax(a(P),g(P),.01)
@spirit('takosuzume')
def _(M):
    c=A(0,.50,0); M.joint('body',c); M.joint('wingL',c+A(.12,.02,-.03),'body'); M.joint('wingR',c+A(-.12,.02,-.03),'body'); M.joint('tail1',c+A(0,-.40,-.08),'body'); M.joint('tail2',c+A(0,-.55,-.10),'tail1'); M.joint('head',c+A(0,.04,.02),'body')
    # the kite behind: a taut paper diamond with a painted sun
    w,hh=.40,.46; zz=lambda x,y:-.085-.13*(np.abs(x)/w)**1.5-.05*(np.abs(y)/hh)**2; k_=.90; ys=[(-hh*k_,-.20,'#fff6e2'),(-.20,-.178,'#2f5fb0'),(-.178,-.138,'#fff6e2'),(-.138,-.092,'#2f5fb0'),(-.092,.02,'#fff6e2'),(.02,hh*k_,'#e8412f')]; Vs=[];Fs=[];Cs=[]; nb=0
    def strip(L0,L1,c_):
        nonlocal nb
        m=len(L0); V=np.vstack([L0,L1]); V=np.c_[V[:,0]+c[0],V[:,1]+c[1],zz(V[:,0],V[:,1])+c[2]]; q=np.arange(m-1); F=np.concatenate([np.stack([q,q+1,q+m+1],1),np.stack([q,q+m+1,q+m],1)])+nb; Vs.append(V); Fs.append(F); Cs.append(np.tile(H_(c_),(2*m,1))); nb+=2*m
    f_=np.linspace(-1,1,17); X=lambda y:w*(k_-abs(y)/hh)
    for y0,y1,c_ in ys:
        sub=np.linspace(y0,y1,max(2,int((y1-y0)/.05)+1))
        for a_,b_ in zip(sub[:-1],sub[1:]): strip(np.c_[f_*X(a_),np.full(17,a_)],np.c_[f_*X(b_),np.full(17,b_)],c_)
    t=np.linspace(0,1,9); cr=[A(0,-1),A(1,0),A(0,1),A(-1,0),A(0,-1)]
    for a_,b_ in zip(cr[:-1],cr[1:]): L=(a_+(b_-a_)*t[:,None])*A(w,hh); strip(L,L*k_,'#fffdf6')
    V=np.vstack(Vs);F=np.vstack(Fs);C=np.vstack(Cs); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); fl=fn[:,2]<0; F[fl]=F[fl][:,::-1]; e=1e-3; x_,y_=V[:,0]-c[0],V[:,1]-c[1]; N=norm(np.c_[-(zz(x_+e,y_)-zz(x_-e,y_))/2/e,-(zz(x_,y_+e)-zz(x_,y_-e))/2/e,np.ones(len(V))])
    M.raw('kite',(np.vstack([V,V-N*.004]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+len(V)])),np.vstack([C,C*.94]),'cloth',gloss=.15,j='body',aor=.10,am=.7)
    B=lambda pts,r,k=8:sweep(pts,r,r,k,seg=6); M.raw('spar',join([B([c+A(0,hh+.02,zz(0,hh)-.012),c+A(0,0,zz(0,0)-.012),c+A(0,-hh-.01,zz(0,-hh)-.012)],.009),B([c+A(x_*w*1.03,0,zz(x_*w,0)-.02) for x_ in np.linspace(-1,1,7)],.009,12)]),'#c9963f','wood',gloss=.3,j='body')
    # the sparrow
    h=Head(M,c+A(0,.03,.03),.205); f=U(.25,ell((0,.16,.0),(.86,.80,.78)),ell((0,-.45,.02),(.90,.74,.80))); f=U(.15,f,*[ell((m*.48,-.02,.42),(.32,.27,.28)) for m in(-1,1)])
    skn=h.eyes(f,'bead',ex=.40,ey=.20,ew=.155,eu=.165,el=.15,tl=.0,rim='#1e120e',rw=.026,sz=.92); BR,CR=H_('#a55a2a'),H_('#fff4de')
    def hc(V,N):
        l=h.L(V); ax=np.abs(l[:,0]); n_=noise(l,9,2,.07); C=np.tile(CR,(len(l),1)); C=lerp(C,H_('#f3cfa0'),.7*ss(-.5,-1.05,l[:,1])); cap_=ss(.03,-.03,(.40+.18*ax**2*0-.30*np.exp(-(ax/.16)**2)+.10*ax)-l[:,1]+n_); C=lerp(C,BR,cap_); C=lerp(C,BR,ss(.05,-.25,l[:,2]+n_)*(l[:,1]>-.3)); C=lerp(C,H_('#7a3c1c'),.6*ss(-.05,-.5,l[:,2])); sp=np.hypot((ax-.63)/.13,(l[:,1]+.10)/.13)+n_; C=lerp(C,H_('#3a2420'),ss(1.06,.90,sp)*(l[:,2]>0)); b=np.sqrt((ax/.20)**2+((l[:,1]+.38)/.17)**2)+n_*1.4; return lerp(C,H_('#3a2420'),ss(1.05,.88,b)*(l[:,2]>.3))
    h.add('bird',skn,hc,'fur',(-1.05,-1.35,-.95),(1.05,1.1,1.0),110,3200,gloss=.1,wind=lambda V:np.clip(.6*ss(.02,.15,h.sock(h.L(V))+9*(h.L(V)[:,2]<.1)),0,1),aor=.03,j='body')
    z0=h.z(f,0,.02)[0,2]; h.raw('beak',[clump([A(0,.055,z0-.06),A(0,.045,z0+.10),A(0,-.03,z0+.24)],.135,.10,(0,1,.2),(1.1,.85,.05),n=9,m=9),clump([A(0,-.03,z0-.06),A(0,-.055,z0+.08),A(0,-.05,z0+.15)],.10,.05,(0,-1,.2),(1.1,.8,.05),n=7,m=8)],lambda V,N:lerp(np.tile(H_('#ffb02e'),(len(V),1)),H_('#d9781a'),ss(.0,-.06,h.L(V)[:,1])),'plain',gloss=.5,j='body')
    for m in(-1,1): h.raw('tuftc',[clump([A(m*.03,.88,.0),A(m*.10,1.10,-.04),A(m*.24,1.22,-.10)],.07,.05,(0,0,1),(1,.8,.05),n=8,m=6)],'#a55a2a','plain',j='body')
    for m,s in((1,'L'),(-1,'R')):
        fe=[]
        for k,(a,L_) in enumerate(((52,.23),(30,.27),(8,.27),(-14,.23),(-34,.17))): a=np.radians(a); d=A(m*np.cos(a),np.sin(a),-.10); p=c+A(m*.125,.03,-.02+.006*k); fe.append(clump([p,p+d*L_*.35,p+d*L_*.72,p+d*L_],.042,.012,(0,.1,1),(.6,1.05,1.1,.45),n=10,m=8))
        M.raw('wing'+s,join(fe),lambda V,N,m=m:(lambda t:lerp(lerp(np.tile(H_('#e8412f'),(len(V),1)),H_('#fff6e2'),(np.abs(t-.62)<.07).astype(float)),H_('#fff6e2'),(t>.86).astype(float)))(np.linalg.norm(V-c-A(m*.125,.03,0),axis=1)/.27),'cloth',gloss=.15,j='wing'+s,aor=.05)
    p=c+A(0,-hh,zz(0,hh)); tl=[p,p+A(.02,-.10,-.01),p+A(-.02,-.20,-.01),p+A(.03,-.30,.0)]; M.raw('string',sweep(tl,.005,.005,14,seg=5),'#fff6e2','cloth',j=lambda V:[('tail1',np.ones(len(V))),('tail2',ss(.10,.17,p[1]-V[:,1]))],ao=False)
    for k,q in enumerate(tl[1:]):
        for m in(-1,1): M.raw('bow',clump([q,q+A(m*.030,.018,0),q+A(m*.062,.010,0)],.024,.008,(0,0,1),(.3,1,.95),n=6,m=7),['#e8412f','#2f5fb0','#ffc23c'][k],'cloth',j='tail1' if k==0 else 'tail2',ao=False)
    M.info=dict(kind='loose',float=.22)
@spirit('chochinbo')
def _(M):
    c=A(0,.46,0); M.joint('body',c+A(0,.3,0)); M.joint('tongue',c+A(0,-.13,.26),'body'); M.joint('tassel',c+A(0,-.42,0),'body'); M.joint('handle',c+A(0,.36,0),'body')
    pr=lambda y:np.interp(y,np.linspace(-.33,.33,12),.262*np.sqrt(1-(np.linspace(-1,1,12)*.80)**2))
    rib=lambda y:.0085*np.abs(np.sin((y+.33)*np.pi/.066)); f0=lambda P:smax((np.hypot(P[:,0],P[:,2])-pr(P[:,1]-c[1])-rib(P[:,1]-c[1]))*.92,np.abs(P[:,1]-c[1])-.33,.01)
    h=Head(M,c,1.,'body'); 
    mx=np.linspace(-.20,.20,13); my=lambda x:-.125+.9*x*x+.012*np.sin(x*95)
    mo=lambda P:np.maximum(np.maximum(np.abs(P[:,1]-my(P[:,0]))-.030*np.sqrt(np.clip(1-(P[:,0]/.20)**2,0,1)),np.abs(P[:,0])-.20),-P[:,2]); f=Sub(lambda P:f0(P+c),lambda P:np.maximum(mo(P),.16-P[:,2]),.006)
    f_=lambda P:f(P)
    skn=h.eyes(f_,'wild_gold',ex=0.,ey=.085,ew=.115,eu=.105,el=.095,tl=0.,rim='#5a3422',rw=.014,ball=(.16,.16,.12),dz=.108,zmin=.05,single=True,sz=1.0)
    def lc(V,N):
        l=V-c; y=l[:,1]; C=lerp(np.tile(H_('#ffe6b0'),(len(V),1)),H_('#e8b468'),ss(.0,.34,np.abs(y))); C=C*(.90+.10*ss(.002,.0075,rib(y)))[:,None]; C=lerp(C,H_('#b98448'),.45*ss(.62,.80,noise3(l,7,3))); C=lerp(C,H_('#6a1c22'),ss(.004,-.004,mo(l))*1.); C=lerp(C,H_('#ff9d7a'),.55*ss(1,0,np.hypot((np.abs(l[:,0])-.175)/.05,(y-.0)/.035))*(l[:,2]>0)); return C
    M.add('lantern',lambda P:skn(P-c),lc,'cloth',c-A(.31,.36,.31),c+A(.31,.36,.31),150,6400,gloss=.2,emis=lambda V,N:.16*(1-.7*ss(.12,.34,np.abs(V[:,1]-c[1])))*(mo(V-c)>.0),j='body',aor=.05)
    for s in(-1,1): M.add('cap',cyl(c+A(0,s*.31,0),c+A(0,s*.375,0),.175,.155,.012),lambda V,N:np.tile(H_('#2a2430'),(len(V),1)),'plain',c+A(-.2,s*.34-.06,-.2),c+A(.2,s*.34+.06,.2),50,520,gloss=.6,j='body'); a=np.linspace(0,2*np.pi,25); M.raw('ring',sweep(np.c_[np.sin(a)*.178,np.full(25,c[1]+s*.318),np.cos(a)*.178],.008,.008,25,seg=6,smooth=False),'#e0a73c','metal',gloss=.6,j='body')
    M.raw('handle',sweep([c+A(-.14,.36,0),c+A(-.13,.47,0),c+A(0,.55,0),c+A(.13,.47,0),c+A(.14,.36,0)],.009,.009,18,seg=7,up=(0,0,1)),'#2a2430','plain',gloss=.6,j='handle',ao=False)
    t=c+A(0,-.13,.20); M.raw('tongue',clump([t,t+A(0,.012,.09),t+A(.012,-.06,.135),t+A(.028,-.17,.120),t+A(.022,-.23,.140)],.060,.022,[A(0,1,0),A(0,.7,1),A(0,.1,1),A(0,.1,1),A(0,.5,1)],(.8,1,1.05,1,.45),n=16,m=10),lambda V,N:lerp(np.tile(H_('#e8455a'),(len(V),1)),H_('#b82840'),ss(.010,.0,np.abs(V[:,0]-.012))*.6),'skin',gloss=.6,j='tongue',ao=False)
    tt=[clump([c+A(-.115+.046*i,-.098+.9*(-.115+.046*i)**2,.0),c+A(-.115+.046*i,-.130,.0)],.012,.01,(0,0,1),(1,.2),n=4,m=5) for i in range(6)]
    b=c+A(0,-.38,0); M.add('tk',ell(b+A(0,-.02,0),(.028,.026,.028)),'#e0392d','cloth',b-.06,b+.05,24,200,j='tassel'); M.raw('tas',join([clump([b+A(0,-.03,0),b+A(np.sin(a)*.018,-.08,np.cos(a)*.018),b+A(np.sin(a)*.026,-.15,np.cos(a)*.026)],.013,.010,A(np.sin(a),0,np.cos(a)),(.8,1,.7),n=6,m=5) for a in np.arange(9)/9*6.283]),'#e0392d','cloth',j='tassel',ao=False)
    q=h.z(f_,.12,-.0)[0]; M.info=dict(kind='loose',float=.14)
@spirit('kurohebi')
def _(M):
    from scipy.spatial import cKDTree
    c1,c2,c3=[H_(x) for x in('#5a45a0','#33246a','#d9c8f0')]; pts=[];rad=[];n=46
    for i in range(n):
        t=i/(n-1)
        if t<.70: u=t/.70; a=u*2*np.pi*2.35+.6; R=.62-.30*u; pts.append((R*np.sin(a),.17+.52*u**1.15,R*np.cos(a)*.92-.05)); rad.append(np.interp(u,[0,.12,.35,1],[.03,.11,.17,.165]))
        else:
            u=(t-.70)/.30; T=spline([pts[int(.70*(n-1))],(.20,.86,-.14),(.04,1.10,-.20),(-.02,1.36,-.06),(0,1.50,.12)],20); k=min(int(u*19),18); w=u*19-k; pts.append(tuple(T[k]*(1-w)+T[k+1]*w)); rad.append(np.interp(u,[0,.4,.8,1],[.165,.145,.12,.095]))
    pts=np.array(pts,float); bd=tube(pts,rad,120); hd=pts[-1]+A(0,.035,.055); M.joint('root',(0,.2,0)); M.joint('neck',(.10,.95,-.16),'root'); M.joint('neck2',(-.0,1.25,-.12),'neck'); M.joint('head',hd-A(0,.02,.10),'neck2')
    PS=spline(pts,700); TR=cKDTree(PS); TT=np.gradient(PS,axis=0); TT/=np.linalg.norm(TT,axis=1,keepdims=True); arc=np.r_[0,np.cumsum(np.linalg.norm(np.diff(PS,axis=0),axis=1))]; cen=A(0,0,-.05)
    def co(V):
        d,i=TR.query(V); o=V-PS[i]; o/=np.maximum(np.linalg.norm(o,axis=1,keepdims=True),1e-6); ot=PS[i]*A(1,0,1)-cen; ot/=np.maximum(np.linalg.norm(ot,axis=1,keepdims=True),1e-6); nk=ss(1.0,1.2,PS[i][:,1]); ref=ot*(1-nk[:,None])+A(0,0,1)*nk[:,None]; up=np.cross(TT[i],ref); up/=np.maximum(np.linalg.norm(up,axis=1,keepdims=True),1e-6); return arc[i],np.arctan2((o*up).sum(1),(o*ref).sum(1)),i
    def scl(V): s,a,i=co(V); u=s/.066; v=a/(2*np.pi)*16; r=np.mod(np.floor(u),2)*.5; return np.clip(1-(np.abs(np.mod(u,1)-.5)*1.25+np.abs(np.mod(v+r,1)-.5)),0,1),s,a
    def jw(V): s,a,i=co(V); t=i/699.; return [('root',np.ones(len(V))),('neck',ss(.72,.82,t)),('neck2',ss(.86,.95,t))]
    def bc(V,N):
        k,s,a=scl(V); C=lerp(np.tile(c1,(len(V),1)),c2,ss(.1,.95,N[:,1])*.55); C=lerp(C,c2,(np.mod(s/.60,1)<.22)*.6); C=C*(.62+.55*k**.7)[:,None]; nk=ss(.95,1.15,V[:,1]); C=lerp(C,c3,ss(.45,.7,N[:,2])*nk*ss(.13,.09,np.abs(V[:,0]))*(.8+.2*np.sign(np.sin(V[:,1]*120)))); return lerp(C,c3*.75,ss(-.2,-.7,N[:,1])*(1-nk)*.8)
    K=150; sg=22; ip=np.linspace(0,699,K); P0=np.stack([np.interp(ip,np.arange(700),PS[:,k]) for k in range(3)],1); T0=np.gradient(P0,axis=0); T0/=np.linalg.norm(T0,axis=1,keepdims=True); R0=np.interp(np.interp(ip,np.arange(700),arc)/arc[-1],np.r_[0,np.cumsum(np.linalg.norm(np.diff(pts,axis=0),axis=1))]/np.linalg.norm(np.diff(pts,axis=0),axis=1).sum(),rad)
    ot=P0*A(1,0,1)-cen; ot/=np.maximum(np.linalg.norm(ot,axis=1,keepdims=True),1e-6); nk=ss(1.0,1.2,P0[:,1])[:,None]; ref=ot*(1-nk)+A(0,0,1)*nk; ref=ref-(ref*T0).sum(1)[:,None]*T0; ref/=np.linalg.norm(ref,axis=1,keepdims=True); upv=np.cross(T0,ref); aa=np.linspace(0,2*np.pi,sg+1); V=[];N=[];UV=[]
    ar_=np.interp(ip,np.arange(700),arc); su=np.r_[0,np.cumsum(np.diff(ar_)/(.40*(R0[1:]+R0[:-1])/2+.004))]
    for a_i in range(K): o=np.cos(aa)[:,None]*ref[a_i]+np.sin(aa)[:,None]*upv[a_i]; V.append(P0[a_i]+o*R0[a_i]*1.0); N.append(o); UV.append(np.c_[np.full(sg+1,su[a_i]+10),aa/(2*np.pi)*16+10])
    V=np.vstack(V);N=np.vstack(N);UV=np.vstack(UV); q=np.arange(K*(sg+1)).reshape(K,sg+1); a_,b_,c_,d_=[x.ravel() for x in(q[:-1,:-1],q[:-1,1:],q[1:,:-1],q[1:,1:])]; F=np.concatenate([np.stack([a_,b_,c_],1),np.stack([b_,d_,c_],1)]); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]])
    if (fn*N[F[:,0]]).sum()<0: F=F[:,::-1]
    def bc2(V,N):
        s_,a=co(V)[:2]; C=lerp(np.tile(c1,(len(V),1)),c2,ss(.1,.95,N[:,1])*.45); band=ss(.10,.06,np.abs(np.mod(s_/.62,1)-.5)); C=lerp(C,c2*.8,band*.7); nk=ss(.95,1.15,V[:,1]); C=lerp(C,c3,ss(.35,.75,N[:,2])*nk); return lerp(C,c3*.8,ss(-.25,-.65,N[:,1])*(1-nk))
    M.raw('body',(V,N,F),bc2,'scale',gloss=.55,j=jw,uv=UV,aor=.14)
    hz=[]
    for m in(-1,1):
        for k,(b,o) in enumerate(((-6,[(0,-.03,-.02),(m*.20,.02,-.04),(m*.36,.18,-.06),(m*.42,.40,-.10)]),(-7,[(0,-.04,-.02),(m*.22,-.04,-.05),(m*.38,.06,-.08),(m*.47,.22,-.13)]),(-8,[(0,-.04,-.01),(m*.20,-.10,-.04),(m*.33,-.06,-.07),(m*.42,.04,-.11)]),(-9,[(0,-.02,0),(m*.16,-.12,-.03),(m*.25,-.13,-.05),(m*.31,-.09,-.08)]))): hz.append(clump([pts[b]+A(*q) for q in o],.105,.030,A(0,-.1,1),(1,1.15,.95,.12),n=14,m=10))
    M.raw('hood',join(hz),lambda V,N:lerp(np.tile(c1*.95,(len(V),1)),H_('#8a5ad0'),ss(.12,.40,np.abs(V[:,0]))*.8),'scale',gloss=.5,j='neck2',aor=.10)
    h=Head(M,hd,.20); f=U(.35,ell((0,.10,-.10),(.95,.62,1.0)),ell((0,-.05,.75),(.66,.40,.72)),*[ell((m*.60,.02,-.12),(.44,.42,.66)) for m in(-1,1)])
    bw=[lock([(m*.22,.42,.90),(m*.60,.62,.38),(m*.92,.62,-.35)],.24,.15,(0,1,0),prof=(.5,1,1,.3),n=9) for m in(-1,1)]; ml=lambda P:np.abs(P[:,1]+.17+.05*np.cos(P[:,2]*2.6)-.10*np.clip(-P[:,2],0,1))-.022; f=U(.10,f,*bw); f=Sub(f,lambda P:np.maximum(ml(P),-.25-P[:,2]),.03); 
    f=Sub(f,U(0,*[ell((m*.17,.12,1.42),(.05,.035,.07)) for m in(-1,1)]),.04)
    ey=[]; 
    for m in(-1,1):   # eyes on the sides of the head, under heavy brows
        R=rot('y',m*34); o=A(m*.58,.22,.56); e=ell(o,(.21,.215,.21),None); g=lambda P,R=R,o=o:e_((P@R.T)+o)
        e_=ell(o,(.21,.215,.21)); loc=lambda P,R=R,o=o:np.linalg.norm(P/.23,axis=1)*.23-.23; (V,N,F),uv=patch(loc,0,0,.21,.21,CELL['snake'],11,1.); V2=V@R.T+o; N2=N@R.T; h.raw('eye',(V2,N2,F),np.ones((len(V),3)),'eye',gloss=.95,uv=uv,ao=False)
        f=Sub(f,ell(o+A(m*.05,.0,.05),(.20,.19,.20)),.05); f=U(.02,f,ell(o-A(m*.02,.0,.02),(.21,.21,.21)))
    h.add('head',f,lambda V,N:(lambda l:lerp(lerp(np.tile(c1,(len(l),1)),c2,ss(.2,.9,N[:,1])*.6),c3,ss(-.12,-.24,l[:,1]+.05*np.cos(l[:,2]*2.6))))(h.L(V)),'scale',(-1.15,-.65,-1.3),(1.15,.95,1.65),130,5200,gloss=.62,aor=.05)
    hr=[clump([A(m*.42,.45,-.35),A(m*.90,1.15,-.80),A(m*.92,1.95,-1.05),A(m*.46,2.75,-.85)],.22,.20,(0,0,1),(1.1,.95,.65,.05),n=16,m=9) for m in(-1,1)]+[clump([A(m*.85,.20,-.55),A(m*1.45,.38,-1.0),A(m*1.95,.85,-1.2)],.15,.14,(0,0,1),(1.1,.8,.05),n=10,m=8) for m in(-1,1)]
    h.raw('horn',hr,lambda V,N:lerp(np.tile(H_('#3a2558'),(len(V),1)),H_('#e6c8fa'),ss(.6,2.2,np.linalg.norm(h.L(V)-A(0,.2,-.4),axis=1))),'plain',gloss=.6)
    h.raw('fang',[clump([A(m*.30,-.15,1.10),A(m*.31,-.38,1.17),A(m*.29,-.60,1.12)],.075,.07,(0,0,1),(1,.75,.05),n=7,m=7) for m in(-1,1)],'#fff4e4','plain',gloss=.6,ao=False)
    h.raw('tong',[clump([A(0,-.20,1.2),A(0,-.30,1.7),A(0,-.55,2.0)],.06,.035,(0,1,0),(1,1,.9),n=8,m=6)]+[clump([A(0,-.54,1.99),A(m*.10,-.62,2.18),A(m*.24,-.55,2.34)],.045,.03,(0,1,0),(1,.7,.05),n=6,m=5) for m in(-1,1)],'#e0304a','plain',gloss=.6,ao=False)
    r=np.random.default_rng(5); cr=[]
    for k,i in enumerate(np.linspace(200,650,15).astype(int)): o=PS[i]; up=norm(o*A(1,0,1)-cen+A(0,.75,0)) if o[1]<.9 else norm(A(0,.35,-1)); rr=np.interp(i/700,np.linspace(0,1,len(rad)),rad); t=norm(np.cross(up,A(.2,1,.3))); cr.append((o+up*rr*.82,up+t*r.uniform(-.5,.5),r.uniform(.11,.20)*(1.35 if k%3==0 else 1)))
    crystals(M,cr,j=jw); M.info=dict(kind='loose',coil=True)
@spirit('ishikoma')
def _(M):
    hd=A(0,.625,.165); hu=.235; ST=H_('#a9a8a6'); legs=[('legFL',(.092,.30,.115),(.098,.04,.140)),('legFR',(-.092,.30,.115),(-.098,.04,.140)),('legBL',(.098,.30,-.150),(.108,.04,-.155)),('legBR',(-.098,.30,-.150),(-.108,.04,-.155))]
    tl=[(0,.42,-.24),(0,.52,-.32),(0,.66,-.33),(0,.78,-.27)]; rig(M,hd,[(n,a) for n,a,b in legs],[tl[0],tl[1],tl[2]])
    bd=U(.10,ell((0,.365,.085),(.150,.150,.140)),ell((0,.355,-.12),(.142,.140,.135)),cap((0,.42,.12),(0,.54,.15),.12,.11))
    for n,a,b in legs: bd=U(.05,bd,cap(a,b,.074,.060),*[ell(A(*b)+A(k*.032,-.008,.045),(.026,.030,.034)) for k in(-1,0,1)],ell(A(*b)+A(0,-.004,.01),(.064,.040,.062)))
    bd=smax2(bd,lambda P:.004-P[:,1]); sw=[]   # carved swirls on the shoulders and hips
    for m in(-1,1):
        for z,y,r0 in((.115,.33,.062),(-.150,.32,.066)): t=np.linspace(0,1,26); a=t*2*np.pi*1.6; P=np.stack([np.full(26,m*.19),y+np.sin(a)*r0*(1-.75*t),z+np.cos(a)*r0*(1-.75*t)],1); [P.__setitem__(slice(None),P-np.stack([m*np.clip(evalf(bd,P),-.02,.05),0*t,0*t],1)*.8) for _ in range(25)]; sw.append(tube(P,[.010,.009,.006],26))
    bd=Sub(bd,U(0,*sw),.01); rough=lambda P:.0022*(noise3(P,24,3)-.5)
    def sc(V,N,g=0): C=np.tile(ST,(len(V),1))*(.93+.12*noise3(V,30,2))[:,None]; C=lerp(C,H_('#94918c'),.35*ss(.50,.72,noise3(V,9,4))); return lerp(C,H_('#7a9a44')*(.85+.3*noise3(V,60,6))[:,None],.85*ss(.42,.66,N[:,1]+noise(V,11,5,1.2)-.25-g))
    M.add('body',lambda P:bd(P)+rough(P),lambda V,N:sc(V,N),'stone',(-.23,-.01,-.29),(.23,.68,.32),130,4400,gloss=.2,j=limbw(legs,.09,extra=(lambda V:('head',ss(.52,.62,V[:,1])),)),aor=.07)
    tw=tailw(spline(tl,20)); tc=U(.02,*[lock([A(x*.35,.40,-.23),A(x,.55,-.33),A(x*1.3,h_,-.32+.0*x),A(x*.7,h_+.12,-.24)],.060,.050,(0,.2,-1),prof=(.7,1.1,.9,.05),n=9) for x,h_ in((0,.74),(-.07,.62),(.07,.62))]); M.add('tail',lambda P:tc(P)+rough(P),sc,'stone',(-.20,.33,-.42),(.20,.92,-.12),64,1300,gloss=.2,j=tw,aor=.05)
    h=Head(M,hd,hu); f=U(.25,ell((0,.10,-.06),(.88,.74,.80)),box((0,-.18,.52),(.46,.30,.42),.20)); f=U(.12,f,*[ell((m*.24,-.18,.86),(.25,.18,.18)) for m in(-1,1)],ell((0,-.46,.70),(.34,.13,.24))); f=Sub(f,U(.1,*[ell((m*.45,.10,.96),(.24,.22,.26)) for m in(-1,1)]),.15); f=U(.10,f,*[tube([(m*.12,.30,.72),(m*.38,.46,.72),(m*.72,.36,.50)],[.07,.12,.05],9) for m in(-1,1)])
    gm=tube(np.vstack([A(-.52,-.24,.62),A(-.36,-.33,.90),A(0,-.36,1.02),A(.36,-.33,.90),A(.52,-.24,.62)]),[.020,.03,.03,.03,.02],20); f=Sub(f,gm,.03); skn=h.eyes(f,'wild_gold',ex=.40,ey=.12,ew=.175,eu=.165,el=.150,tl=.02,rim='#3a3434'); cu=[]
    er=[Sub(lock([(m*.62,.52,-.10),(m*.92,.70,-.10),(m*1.12,.52,-.08)],.20,.10,(0,.2,1),prof=(.9,1,.1),n=9),lock([(m*.70,.52,.02),(m*.92,.64,.02),(m*1.04,.52,.02)],.10,.07,(0,.2,1),prof=(.9,1,.1),n=7),.03) for m in(-1,1)]
    h.add('head',lambda P:U(.05,skn,*er)(P)+.006*(noise3(P,6,3)-.5),lambda V,N:sc(V,N,.10),'stone',(-1.3,-.80,-1.0),(1.3,1.0,1.3),130,5000,gloss=.2,aor=.04)
    g=[]     # curled mane: rows of snail curls
    for row,(rr,zc,m_) in enumerate(((.98,-.10,11),(1.05,-.42,11),(.84,-.72,8))):
        for i in range(m_): a=np.linspace(-2.45,2.45,m_)[i]; o=A(np.sin(a)*rr,.10+np.cos(a)*rr*.86,zc); n_=norm(o-A(0,.0,-.35+.0*row)+A(0,0,.35)); g.append((o,n_,.205-.01*row,1 if a>0 else -1))
    def mane(P):
        D=np.full(len(P),9.)
        for o,n_,r,s in g:
            q=P-o; m=(np.abs(q)<.42).all(1)
            if not m.any(): continue
            q=q[m]; x=norm(np.cross(A(0,1,.2),n_)); y=np.cross(n_,x); u,v,w=q@x*s,q@y,q@n_; rh=np.hypot(u,v); a=np.arctan2(v,u); gr=np.abs(((rh/r*1.55-a/(2*np.pi))%1)-.5)*2; d=np.sqrt((rh/1.0)**2+(w*1.5)**2)-r+.030*ss(.35,.0,gr)*(rh<r*.95); D[m]=smin(D[m],d*.8,.02)
        return D
    h.add('mane',mane,lambda V,N:sc(V,N,-.05)*.96,'stone',(-1.4,-1.0,-1.1),(1.4,1.3,.35),120,5200,gloss=.2,aor=.05)
    h.add('nose',U(.05,ell((0,.02,1.02),(.19,.11,.10)),*[ell((m*.12,-.02,1.0),(.10,.08,.09)) for m in(-1,1)]),lambda V,N:sc(V,N,.9)*.62,'stone',(-.4,-.2,.8),(.4,.2,1.2),36,420,gloss=.35)
    h.raw('fang',[clump([A(m*.34,-.40,.86),A(m*.34,-.26,.91),A(m*.33,-.14,.90)],.055,.05,(0,0,1),(1,.8,.05),n=7,m=6) for m in(-1,1)],'#f4f1e6','plain',gloss=.4,ao=False)
    collar(M,bd,(0,.475,.125),(0,.88,.48),.022,.018)
@spirit('toribi')
def _(M):
    hd=A(0,.36,.0); hu=.27; M.joint('body',(0,.10,0)); M.joint('wingL',(.22,.36,-.01),'body'); M.joint('wingR',(-.22,.36,-.01),'body'); M.joint('tail1',(0,.24,-.22),'body'); M.joint('crest',(0,.60,.0),'body'); RD,OR,GD=H_('#ee4a26'),H_('#ff8a2a'),H_('#ffd45a')
    h=Head(M,hd,hu,'body'); f=U(.3,ell((0,.30,.0),(.78,.74,.74)),ell((0,-.30,-.03),(.92,.76,.88))); f=U(.15,f,*[ell((m*.40,.14,.40),(.32,.26,.28)) for m in(-1,1)],lock([(0,-.35,-.7),(0,-.22,-1.0),(0,-.0,-1.22)],.32,.20,(0,1,0),prof=(1,.8,.2),n=7)); skn=h.eyes(f,'wild_gold',ex=.36,ey=.34,ew=.165,eu=.18,el=.155,tl=.01,rim='#3a120c',rw=.028)
    def hc(V,N): l=h.L(V); ax=np.abs(l[:,0]); n=noise(l,9,2,.10); C=lerp(np.tile(RD,(len(l),1)),OR,ss(.1,-.6,l[:,1])*.7); b=np.sqrt((ax/.62)**2+((l[:,1]+.42)/.55)**2)+n; C=lerp(C,GD,ss(1.10,.75,b)*(l[:,2]>.0)); C=lerp(C,H_('#ffb24a'),.8*ss(1,.2,np.hypot((ax-.52)/.22,(l[:,1]-.08)/.16))*(l[:,2]>0)); return lerp(C,H_('#fff0c0'),ss(1.05,.8,np.hypot((ax-.36)/.27,(l[:,1]-.34)/.28)+n)*(l[:,2]>.1)*.55)
    h.add('body',skn,hc,'fur',(-1.1,-1.15,-1.35),(1.1,1.15,1.0),120,4200,gloss=.1,wind=lambda V:np.clip(.75*ss(.02,.16,h.sock(h.L(V))+9*(h.L(V)[:,2]<.1)),0,1),aor=.04)
    z0=h.z(f,0,.16)[0,2]; h.raw('beak',[clump([A(0,.20,z0-.06),A(0,.19,z0+.10),A(0,.10,z0+.25)],.125,.10,(0,1,.2),(1.1,.85,.05),n=9,m=9),clump([A(0,.12,z0-.06),A(0,.09,z0+.07),A(0,.08,z0+.14)],.09,.05,(0,-1,.2),(1.1,.8,.05),n=7,m=8)],lambda V,N:lerp(np.tile(H_('#ffc436'),(len(V),1)),H_('#d97a16'),ss(.13,.08,h.L(V)[:,1])),'plain',gloss=.5)
    for x,w,hh,l in((0,.050,.24,0),(.045,.040,.17,.35),(-.045,.040,.17,-.35)): b=h.G((x*3,.96,-.04)); M.raw('crest',flame(b-A(0,.02,0),hh,w,l),fcol(b,hh,'#ffd84a','#ff8a26','#ff4a1a'),'glow',emis=.55,j='crest',ao=False)
    for m,s in((1,'L'),(-1,'R')):
        fe=[]
        for k,(a,L_) in enumerate(((-8,.24),(-28,.26),(-50,.25),(-72,.20))): a=np.radians(a); d=A(m*np.cos(a),np.sin(a),-.16); p=A(m*.215,.385-.012*k,-.01-.006*k); fe.append(clump([p,p+d*L_*.35,p+d*L_*.72,p+d*L_],.050,.018,(m*.5,.2,1),(.7,1.1,1.05,.10),n=10,m=8))
        M.raw('wing'+s,join(fe),lambda V,N,m=m:(lambda t:lerp(lerp(np.tile(RD,(len(V),1)),OR,ss(.3,.7,t)),GD,ss(.72,.98,t)))(np.linalg.norm(V-A(m*.215,.37,0),axis=1)/.25),'plain',gloss=.25,emis=lambda V,N,m=m:.18*ss(.6,1.,np.linalg.norm(V-A(m*.215,.37,0),axis=1)/.25),j='wing'+s,aor=.05)
    tf=[]
    for a,L_ in((0,.44),(24,.36),(-24,.36),(46,.26),(-46,.26)): a=np.radians(a); d=A(np.sin(a),0,0); p=A(np.sin(a)*.05,.27,-.24); tf.append(clump([p,p+d*L_*.3+A(0,.10,-.10),p+d*L_*.7+A(0,.24+L_*.12,-.17),p+d*L_*1.1+A(0,.30+L_*.42,-.13)],.040,.016,(0,.4,-1),(.5,.9,1.25,.04),n=13,m=8))
    M.raw('tail',join(tf),lambda V,N:(lambda t:lerp(lerp(np.tile(RD,(len(V),1)),OR,ss(.2,.55,t)),GD,ss(.6,.95,t)))((V[:,1]-.27)/.42),'plain',gloss=.25,emis=lambda V,N:.28*ss(.55,.95,(V[:,1]-.27)/.42),j='tail1',aor=.05)
    ft=[]
    for m in(-1,1):
        o=A(m*.075,.012,.03); ft.append(sweep([A(m*.072,.12,.0),o+A(0,.02,-.01)],.014,.014,4,seg=7)); ft+=[clump([o,o+A(k*.026,.004,.045),o+A(k*.036,-.002,.078)],.017,.014,(0,1,0),(1,.9,.3),n=6,m=6) for k in(-1,0,1)]
    M.raw('feet',join(ft),'#f0982a','plain',gloss=.4,j='body',aor=.04); M.info=dict(kind='loose',hop=.13)
@spirit('namazubo')
def _(M):
    hd=A(0,.36,.05); hu=.30; M.joint('body',(0,.34,0)); M.joint('tail1',(0,.32,-.26),'body'); M.joint('tail2',(0,.34,-.42),'tail1'); M.joint('finL',(.25,.24,.02),'body'); M.joint('finR',(-.25,.24,.02),'body'); M.joint('wsL',(.17,.32,.28),'body'); M.joint('wsR',(-.17,.32,.28),'body'); M.joint('pad',(0,.60,.02),'body')
    B1,B2,CR=H_('#4d9ad8'),H_('#2c659f'),H_('#fff0cc'); h=Head(M,hd,hu,'body'); f=U(.3,ell((0,.0,.0),(1.0,.76,.92)),ell((0,-.18,.30),(.98,.52,.66)),tube([(0,-.05,-.55),(0,-.05,-1.1),(0,.05,-1.55)],[.62,.36,.18],10)); f=U(.12,f,*[ell((m*.44,.42,.42),(.27,.25,.27)) for m in(-1,1)])
    lp=[(-.74,-.13,.62),(-.48,-.10,.90),(0,-.085,1.05),(.48,-.10,.90),(.74,-.13,.62)]; f=U(.05,f,tube(np.array(lp)+A(0,.06,-.03),[.05,.075,.08,.075,.05],16),tube(np.array(lp)+A(0,-.075,-.05),[.05,.08,.085,.08,.05],16)); f=Sub(f,tube(np.array(lp)+A(0,-.005,.05),[.015,.022,.022,.022,.015],18),.03)
    skn=h.eyes(f,'wild_blue',ex=.44,ey=.40,ew=.165,eu=.165,el=.13,tl=.0,rim='#1c3a5c',rw=.045,lid=.42,zmin=.3,ball=(.26,.26,.26),dz=.235)
    def hc(V,N): l=h.L(V); n=noise(l,7,2,.10); C=lerp(np.tile(B1,(len(l),1)),B2,.6*ss(.1,.75,l[:,1])+.4*ss(-.6,-1.3,l[:,2])); C=lerp(C,H_('#7cc0ee'),.6*ss(.60,.72,noise3(l,4.5,6))*(l[:,1]>.1)); C=lerp(C,CR,ss(-.02,-.10,l[:,1]+.10+n*.5+.12*np.clip(-l[:,2],0,2))); C=lerp(C,H_('#ff9f94'),.55*ss(1,.1,np.hypot((np.abs(l[:,0])-.76)/.16,(l[:,1]-.10)/.11))*(l[:,2]>.2)); return C
    h.add('body',skn,hc,'skin',(-1.15,-.95,-1.85),(1.15,.85,1.25),140,5200,gloss=.72,j=lambda V:[('body',np.ones(len(V))),('tail1',ss(-.20,-.36,V[:,2])),('tail2',ss(-.36,-.48,V[:,2]))],aor=.05)
    fc=lambda V,N:lerp(np.tile(B2,(len(V),1)),H_('#8fd0f0'),ss(.0,.16,np.abs(V[:,2]+.42)+.0))*(.86+.18*np.sign(np.sin(V[:,1]*130)))[:,None]
    M.raw('tailfin',join([clump([A(0,.375,-.40),A(0,.375+s*.09,-.52),A(0,.375+s*.21,-.62),A(0,.375+s*.26,-.68)],.075,.022,(1,0,0),(.6,1.2,1,.08),n=11,m=9) for s in(-1,1)]+[clump([A(0,.375,-.40),A(0,.375,-.60)],.07,.02,(1,0,0),(.9,.8),n=5,m=8)]),fc,'skin',gloss=.6,j='tail2',aor=.05)
    for m,s in((1,'L'),(-1,'R')):
        M.raw('fin'+s,join([clump([A(m*.24,.24,.04),A(m*(.36+.03*k),.21-.045*k,.03-.05*k),A(m*(.45+.0*k),.20-.075*k,-.0-.09*k)],.055,.018,(0,.8,.6),(.7,1.15,.25),n=9,m=8) for k in(0,1,2)]),lambda V,N:lerp(np.tile(B1,(len(V),1)),H_('#8fd0f0'),ss(.28,.44,np.abs(V[:,0]))),'skin',gloss=.6,j='fin'+s,aor=.05)
        o=h.G((m*.58,-.04,.86)); M.raw('ws'+s,join([sweep([o,o+A(m*.12,.05,.05),o+A(m*.24,-.03,.06),o+A(m*.33,.05,.02)],.013,.013,16,seg=6,prof=(1.1,.9,.6,.15)),sweep([o+A(-m*.05,-.07,.02),o+A(m*.02,-.14,.06),o+A(m*.09,-.20,.06),o+A(m*.13,-.17,.05)],.010,.010,12,seg=6,prof=(1.1,.9,.6,.15))]),H_('#3f82bd'),'skin',gloss=.5,j='ws'+s,ao=False)
    p=h.G((-.05,.80,-.06)); a=np.linspace(.22,2*np.pi-.22,27); rr=.150*(1+.03*np.sin(a*7)); V=[p+A(0,.012,0)]; V+=[p+A(np.sin(x+2.6)*r*q,.010+.020*q**3+.006*np.sin(x*5)*q,np.cos(x+2.6)*r*q) for q in(.5,1.) for x,r in zip(a,rr)]; V=np.array(V); F=[[0,1+i,2+i] for i in range(26)]+[t for i in range(26) for t in([1+i,28+i,2+i],[2+i,28+i,29+i])]; F=np.array(F); N=normals(V,F)
    if N[:,1].mean()<0: N=-N; F=F[:,::-1]
    M.raw('pad',(np.vstack([V,V-A(0,.012,0)]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+len(V)])),lambda V,N:lerp(np.tile(H_('#4fa845'),(len(V),1)),H_('#8fd45a'),(np.abs(np.sin(np.arctan2(V[:,0]-p[0],V[:,2]-p[2])*4.5))>.90)*.7),'plain',gloss=.45,j='pad',am=.6); q=p+A(.06,.018,.05); M.raw('lotus',join([clump([q,q+A(np.sin(x)*r*.6,.02+u*.5,np.cos(x)*r*.6),q+A(np.sin(x)*r,.03+u,np.cos(x)*r)],.020,.008,A(np.sin(x)*.4,1,np.cos(x)*.4),(.5,1.1,.05),n=6,m=6) for r,u,k in((.062,.022,8),(.040,.046,6)) for x in np.arange(k)/k*6.283+r*9]),lambda V,N:lerp(np.tile(H_('#fff2f6'),(len(V),1)),H_('#f58fb0'),ss(.02,.06,np.linalg.norm(V-q,axis=1))),'plain',gloss=.25,j='pad',ao=False); M.add('heart',ell(q+A(0,.026,0),.014),'#ffd23c','plain',q-.03,q+.06,16,80,j='pad',ao=False)
    M.info=dict(kind='loose',float=.16)
@spirit('kamaita')
def _(M):
    hd=A(0,.735,.095); hu=.205; C1,C2,TL=H_('#f3ead8'),H_('#c2ad8c'),H_('#4fb8a8'); ar=[('legFL',(.085,.50,.055),(.165,.40,.155)),('legFR',(-.085,.50,.055),(-.165,.40,.155))]; lg=[('legBL',(.080,.19,-.02),(.095,.035,.02)),('legBR',(-.080,.19,-.02),(-.095,.035,.02))]
    tl=[(0,.17,-.12),(-.08,.13,-.24),(-.20,.20,-.33),(-.27,.38,-.33),(-.22,.56,-.26),(-.12,.66,-.22)]; tr=[.045,.065,.085,.090,.070,.012]; tp=spline(tl,28)
    M.joint('body',(0,.25,0)); M.joint('head',hd-A(0,.11,.05),'body'); [M.joint(n,a,'body') for n,a,b in ar+lg]; M.joint('tail1',tl[0],'body'); M.joint('tail2',tl[2],'tail1'); M.joint('tail3',tl[3],'tail2')
    bd=tube([(0,.13,-.05),(0,.27,-.055),(0,.42,.01),(0,.56,.05),(0,.68,.07)],[.115,.128,.108,.096,.085],16)
    for n,a,b in ar: bd=U(.03,bd,tube([a,(A(*a)+A(*b))/2+A(0,-.018,.0),b],[.044,.036,.036],7),ell(A(*b)+A(0,0,.01),(.038,.034,.040)))
    for n,a,b in lg: bd=U(.04,bd,cap(a,b,.074,.046),ell(A(*b)+A(0,-.004,.030),(.048,.036,.074)))
    bd=smax2(bd,lambda P:.004-P[:,1])
    def bc(V,N): n=noise(V,36,2,.02); C=lerp(np.tile(C2,(len(V),1)),C1,ss(-.02,.05,V[:,2]+n-.25*(np.abs(V[:,0])>.085)*0+(.03-.4*np.abs(V[:,0])))); st=(np.abs(((V[:,1]+.35*np.abs(V[:,0])+n*.3)/.085)%1-.5)<.15)*(V[:,2]<-.02)*(V[:,1]>.16)*(V[:,1]<.60); C=lerp(C,TL,st*.95); return lerp(C,H_('#6a5a4a'),ss(.055,.035,V[:,1]+n))
    M.add('body',bd,bc,'fur',(-.26,-.01,-.20),(.26,.80,.24),120,3400,gloss=.1,wind=lambda V:np.clip(.6*ss(.03,.14,V[:,1])+.12,0,1),j=limbw(ar+lg,.065,extra=(lambda V:('head',ss(.63,.70,V[:,1])),)),aor=.07)
    tw=tailw(tp); tc=lambda V,N:(lambda i:lerp(lerp(np.tile(C2,(len(V),1)),TL,(np.abs((i*4)%1-.5)<.16)*(i<.72)*.9),C1,ss(.74,.80,i)))(tw.i(V)+noise(V,34,5,.04)); M.add('tail',tube(tl,tr,22),tc,'fur',np.min(tp,0)-.11,np.max(tp,0)+.11,70,1700,gloss=.1,wind=lambda V:np.ones(len(V)),j=tw,aor=.08); M.raw('tt',tufts(tp,tr,36,.07),tc,'fur',gloss=.1,wind=lambda V:np.ones(len(V)),j=tw,aor=.05)
    h=Head(M,hd,hu); f=U(.3,ell((0,.10,-.10),(.80,.66,.78)),ell((0,-.12,.12),(.72,.46,.60))); mz=U(.1,tube([(0,-.06,.45),(0,-.13,.78),(0,-.15,.96)],[.30,.18,.11],9),*[ell((m*.09,-.21,.84),(.11,.09,.16)) for m in(-1,1)]); f=U(.18,f,mz); f=Sub(f,U(.1,*[ell((m*.38,.08,.94),(.24,.24,.28)) for m in(-1,1)]),.16)
    er=[Sub(ell((m*.58,.62,-.16),(.24,.24,.12)),ell((m*.59,.62,-.03),(.15,.15,.08)),.03) for m in(-1,1)]; skn=U(.07,h.eyes(f,'wild_teal',ex=.36,ey=.09,ew=.185,eu=.185,el=.150,tl=.05,rim='#2a2420'),*er)
    def hc(V,N): l=h.L(V); ax=np.abs(l[:,0]); n=noise(l,9,2,.07); C=lerp(np.tile(C2,(len(l),1)),C1,ss(.06,-.04,l[:,1]-.12+.25*ax*0+n)*ss(-.2,.1,l[:,2])); C=lerp(C,TL,ss(1.06,.90,np.sqrt((ax/.10)**2+((l[:,1]-.48)/.22)**2)+n)*(l[:,2]>.1)); C=lerp(C,TL,ss(1.1,.9,np.sqrt(((ax-.62)/.16)**2+((l[:,1]+.02+.5*(ax-.62))/.050)**2)+n)*(l[:,2]>.0)); return lerp(C,H_('#e8a898'),(np.hypot((ax-.59)/.14,(l[:,1]-.60)/.14)<1)*(N[:,2]>.3))
    h.add('head',skn,hc,'fur',(-1.0,-.75,-1.0),(1.0,.95,1.15),120,4000,gloss=.1,wind=lambda V:(lambda l:np.clip((.55-.35*ss(.5,.85,l[:,2]))*ss(.02,.16,h.sock(l)+9*(l[:,2]<=.1))*(1-.9*(l[:,1]>.45)*(np.abs(l[:,0])>.4)),0,1))(h.L(V)),aor=.03)
    h.add('nose',U(.04,ell((0,-.08,1.02),(.095,.065,.065))),'#3a2420','plain',(-.2,-.25,.9),(.2,.05,1.15),30,260,gloss=.75)
    for m in(-1,1): h.smile(f,[0,m*.05,m*.11,m*.17,m*.22],[-.255,-.285,-.280,-.25,-.19],.014)
    for m,s in((1,'L'),(-1,'R')):   # sickle blades that curve forward from the wrists
        o=A(m*.165,.40,.165); q=spline([o+A(-m*.01,-.01,-.0),o+A(m*.045,.095,.03),o+A(m*.115,.175,.035),o+A(m*.205,.195,.03),o+A(m*.285,.135,.035)],18); V=[];F=[]; k=len(q); T=np.gradient(q,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)
        for i,p in enumerate(q):
            w=np.interp(i/(k-1),[0,.2,.55,.85,1],[.010,.022,.027,.017,.001]); inn=norm(np.cross(T[i],A(0,.0,1))*m); side=np.cross(T[i],inn); V+=[p+inn*w*1.1,p+side*.008,p-inn*w*.8,p-side*.008]
        for i in range(k-1):
            for e in range(4): l_=(e+1)%4; x,y,z,w_=i*4+e,i*4+l_,(i+1)*4+e,(i+1)*4+l_; F+=[[x,z,y],[y,z,w_]]
        V=np.array(V); F=np.array(F); V2,N2,F2=flat(V,F); g=np.repeat(q,4,0)[F].reshape(-1,3)
        if ((V2-g)*N2).sum()<0: N2=-N2; F2=F2[:,::-1]
        M.raw('blade',(V2,N2,F2),lambda V,N,q=q:lerp(np.tile(H_('#eefafa'),(len(V),1)),H_('#5f8f9a'),(N[:,1]>.25)*.75),'metal',gloss=.75,emis=.02,j='legF'+s,ao=False)
        for r_,cc in rope([o+A(0,.010,-.035),o+A(m*.034,.020,-.01),o+A(m*.03,.015,.03),o+A(-m*.02,.0,.045),o+A(-m*.045,-.01,.0),o+A(0,.010,-.035)],.012,6,'#e0392d','#fffaf0',36,seg=5): M.raw('wrap',r_,cc,'cloth',j='legF'+s,ao=False)
@spirit('tsukiusa')
def _(M):
    hd=A(0,.520,.050); hu=.235; WH,LV,PK=H_('#fdfbff'),H_('#cfc6ea'),H_('#f7a8b8'); ar=[('legFL',(.085,.325,.07),(.070,.235,.165)),('legFR',(-.085,.325,.07),(-.070,.235,.165))]; lg=[('legBL',(.095,.15,0),(.110,.035,.05)),('legBR',(-.095,.15,0),(-.110,.035,.05))]
    M.joint('body',(0,.22,0)); M.joint('head',hd-A(0,.14,.03),'body'); [M.joint(n,a,'body') for n,a,b in ar+lg]; M.joint('tail1',(0,.15,-.16),'body'); M.joint('tail2',hd+A(.08,.17,-.02),'head'); M.joint('tail3',hd+A(-.08,.17,-.02),'head')
    bd=U(.07,ell((0,.225,-.01),(.155,.160,.145)),ell((0,.330,.035),(.108,.105,.100)))
    for n,a,b in ar: bd=U(.03,bd,tube([a,(A(*a)*A(1.5,1,1)+A(*b))/2+A(0,-.02,0),b],[.044,.040,.036],7),ell(b,(.038,.034,.038)))
    for n,a,b in lg: bd=U(.05,bd,ell(A(*a)+A(np.sign(a[0])*.018,-.02,.0),(.070,.095,.100)),ell(A(*b)+A(0,-.002,.035),(.048,.034,.098)))
    bd=U(.03,bd,ell((0,.155,-.165),(.062,.060,.058))); bd=smax2(bd,lambda P:.004-P[:,1])
    bc=lambda V,N:lerp(np.tile(WH,(len(V),1)),LV,.65*ss(.05,-.16,V[:,2])*ss(.03,.2,V[:,1])*0+.7*ss(.10,.0,V[:,1])*.6)
    M.add('body',bd,bc,'fur',(-.23,-.01,-.25),(.23,.48,.24),110,3200,gloss=.1,wind=lambda V:np.clip(.75*ss(.02,.12,V[:,1])+.15,0,1),j=limbw(ar+lg,.075),aor=.07)
    h=Head(M,hd,hu); f=U(.3,ell((0,.08,-.06),(.88,.76,.80)),ell((0,-.18,.12),(.84,.54,.64))); f=U(.16,f,*[ell((m*.46,-.24,.36),(.34,.28,.30)) for m in(-1,1)],*[ell((m*.10,-.22,.66),(.17,.13,.15)) for m in(-1,1)]); f=Sub(f,U(.1,*[ell((m*.44,.04,1.0),(.25,.27,.26)) for m in(-1,1)]),.18); er=[];inn=[]
    for m in(-1,1): er.append(lock([(m*.30,.55,-.12),(m*.36,1.0,-.12),(m*.42,1.55,-.18),(m*(.40 if m>0 else .62),2.05,-.16 if m>0 else .02)],.22,.12,(m*.15,0,1),n=14,prof=(.75,1,1.05,.25))); inn.append(lock([(m*.31,.72,.01),(m*.365,1.0,.02),(m*.42,1.52,-.04),(m*(.41 if m>0 else .55),1.86,-.04 if m>0 else .08)],.125,.08,(m*.15,0,1),n=12,prof=(.6,1,1,.2)))
    ears=Sub(U(0,*er),U(0,*inn),.03); skn=h.eyes(f,'master',ex=.42,ey=.05,ew=.19,eu=.215,el=.185,tl=.0,rim='#3a2a4a'); i_=U(0,*inn)
    hc=lambda V,N:(lambda l:lerp(lerp(np.tile(WH,(len(l),1)),PK,.55*ss(1,.1,np.hypot((np.abs(l[:,0])-.60)/.20,(l[:,1]+.22)/.13))*(l[:,2]>.2)),PK,ss(.04,.0,i_(l))*(l[:,1]>.6)))(h.L(V))
    hj=lambda V:[('head',np.ones(len(V))),('tail2',ss(.75,1.3,h.L(V)[:,1])*(V[:,0]>0)),('tail3',ss(.75,1.3,h.L(V)[:,1])*(V[:,0]<0))]
    h.add('head',U(.08,skn,ears),hc,'fur',(-1.05,-.85,-1.0),(1.05,2.3,1.05),160,5200,gloss=.1,wind=lambda V:(lambda l:np.clip((.65-.35*ss(.45,.8,l[:,2]))*ss(.02,.16,h.sock(l)+9*(l[:,2]<=.1))*(1-.95*ss(.05,.0,i_(l)))*(1-.45*(l[:,1]>.7)),0,1))(h.L(V)),j=hj,aor=.03)
    z=h.z(f,0,-.10)[0]; h.raw('nose',[clump([z+A(-.07,.02,.0),z+A(0,.0,.02),z+A(.07,.02,0)],.045,.04,(0,0,1),(.4,1.1,.4),n=8,m=7)],'#f07f98','plain',gloss=.6,ao=False)
    for m in(-1,1): h.smile(f,[0,m*.05,m*.10,m*.155],[-.245,-.285,-.285,-.245],.014,'#7a4a6a')
    a=np.linspace(-2.2,2.2,15); q=h.z(f,-np.cos(a)*.10+.03,.46+np.sin(a)*.115)+A(0,0,.012); h.raw('moon',[clump(q,.042,.02,(0,0,1),(.05,.7,1.2,1.35,1.2,.7,.05),n=16,m=7)],'#ffd24a','metal',gloss=.5,emis=.25,ao=False)
    c=A(0,.245,.225); M.add('mochi',U(.01,ell(c,(.072,.064,.066))),lambda V,N:lerp(np.tile(H_('#ffd75e'),(len(V),1)),H_('#fff6c8'),ss(.0,.06,V[:,1]-c[1])),'skin',c-.10,c+.10,36,420,gloss=.55,emis=.22,j='body',aor=.04)
    collar(M,bd,(0,.385,.045),(0,.95,.3),.018,.013,b=.0185,c1='#6a5ac0',turns=9)
def oni(M,free=False):
    # free: the same creature once the Blight has let go of it, white and gold, its mask mended
    PU,PD,MG=(H_('#fffaf0'),H_('#f6d79a'),H_('#ffb52e')) if free else (H_('#4a2a78'),H_('#1d1038'),H_('#c24aff')); M.joint('root',(0,.55,0)); M.joint('head',(0,1.10,.05),'root'); M.joint('armL',(.34,.95,.02),'root'); M.joint('armR',(-.34,.95,.02),'root')
    for k in range(6): a=k/6*6.283+.5; M.joint(f't{k}',(np.sin(a)*.22,.50,np.cos(a)*.18),'root')
    # a cloak of boiling shadow: heavy locks that sweep down and curl up at the ends
    core=U(.12,ell((0,1.0,-.02),(.36,.28,.26)),ell((0,.66,-.02),(.30,.34,.24)),ell((0,.36,-.02),(.18,.24,.15))); M.add('core',lambda P:core(P)+.02*np.sin(P[:,1]*26+np.arctan2(P[:,0],P[:,2])*3),lambda V,N:lerp(np.tile(PD,(len(V),1)),PU,ss(.3,1.1,V[:,1])),'scale',(-.42,.1,-.35),(.42,1.35,.32),80,2600,gloss=.4,j='root',aor=.12)
    rg=np.random.default_rng(3)
    for k in range(6):
        ls=[]
        for i in range(4):
            a=k/6*6.283+.5+(i-1.5)*.24; d=A(np.sin(a),0,np.cos(a)*.86); y0=1.02-.10*i+.05*rg.random(); e=.10+.10*rg.random(); ls.append(clump([d*.20+A(0,y0+.04,0),d*(.405+.012*i)+A(0,y0-.20,0),d*(.49+.02*i)+A(0,.44+.03*i,0),d*(.60+.03*i)+A(0,.17+.05*(i%2),0),d*(.84+.05*(i%2))+A(0,.09+e*.5,0),d*(1.0+.08*(i%2))+A(0,.24+e,0),d*(.94+.08*(i%2))+A(0,.38+e,0)],.112,.070,norm(d+A(0,.35,0)),(.5,1.0,1.15,1.05,.75,.38,.02),n=22,m=10))
        M.raw('cloak',join(ls),lambda V,N:lerp(lerp(np.tile(PU,(len(V),1)),PD,ss(.95,.45,V[:,1])),MG,ss(.55,.98,np.hypot(V[:,0],V[:,2]))*.95),'scale',gloss=.45,emis=lambda V,N:.24*ss(.65,1.0,np.hypot(V[:,0],V[:,2])),j=lambda V,k=k:[('root',np.ones(len(V))),(f't{k}',ss(.85,.45,V[:,1]))],aor=.12)
    mn=[]
    for i in range(15): a=np.linspace(-2.3,2.3,15)[i]; d=A(np.sin(a),np.cos(a)*.9,0); L_=.30+.12*np.cos(a)+.08*(i%2); p=A(0,1.32,-.07)+d*.15; mn.append(clump([p,p+d*L_*.5+A(0,.03,-.08),p+d*L_+A(np.sin(a)*.03,.10,-.10),p+d*L_*1.25+A(-np.sin(a)*.05,.20,-.06)],.085,.055,(0,.1,1),(.8,1.1,.75,.02),n=17,m=10))
    M.raw('mane',join(mn),lambda V,N:lerp(np.tile((PU if free else PD*1.3),(len(V),1)),MG,ss(.30,.62,np.linalg.norm(V-A(0,1.32,-.1),axis=1))*.8),'scale',gloss=.45,emis=lambda V,N:.25*ss(.36,.62,np.linalg.norm(V-A(0,1.32,-.1),axis=1)),j='head',aor=.10)
    M.add('skull',U(.06,ell((0,1.31,-.045),(.225,.250,.170)),ell((0,1.13,-.04),(.20,.16,.18))),lambda V,N:np.tile(PD,(len(V),1)),'scale',(-.3,.9,-.3),(.3,1.6,.2),60,900,gloss=.4,j='head',aor=.10)
    h=Head(M,A(0,1.31,.10),.255); IV=H_('#fffdf8' if free else '#f7efe0')
    f=U(.2,ell((0,.10,-.05),(.88,.92,.62)),ell((0,-.42,.05),(.66,.62,.52))); f=U(.10,f,*[ell((m*.42,-.20,.40),(.28,.22,.22)) for m in(-1,1)],tube([(0,.12,.52),(0,-.18,.68)],[.05,.10],6),*[tube([(m*.16,.47,.52),(m*.42,.49,.52),(m*.70,.36,.34)] if free else [(m*.12,.30,.55),(m*.42,.46,.52),(m*.70,.52,.30)],[.06,.10,.04],8) for m in(-1,1)]); f=Sub(f,U(.05,*[ell((m*.40,.05 if free else .08,.72),(.27,.225 if free else .17,.22)) for m in(-1,1)]),.10)
    mw=.045 if free else .085; mo=lambda P:np.maximum(np.abs(P[:,1]+.60-(.95 if free else .55)*P[:,0]**2)-mw*np.sqrt(np.clip(1-(P[:,0]/(.30 if free else .42))**2,0,1)),np.abs(P[:,0])-.42); f=Sub(f,lambda P:np.maximum(mo(P),.25-P[:,2]),.03); ck=lambda P:np.maximum(np.abs(P[:,0]-.20-.10*np.sin(P[:,1]*9)-.12*P[:,1])-.020*ss(.0,.9,P[:,1]),.02-P[:,1]); f=Sub(f,lambda P:np.maximum(ck(P),.1-P[:,2]),.01)
    skn=h.eyes(f,'kohaku' if free else 'wild_gold',ex=.40,ey=.05 if free else .08,ew=.215,eu=.185 if free else .12,el=.17 if free else .115,tl=.0 if free else .085,rim='#7a3a1c' if free else '#5a0f1c',rw=.042,sz=1.0)
    def mc(V,N): l=h.L(V); ax=np.abs(l[:,0]); C=np.tile(IV,(len(l),1)); C=lerp(C,H_('#d9c8b0'),.5*ss(.4,-.3,l[:,2]));  C=lerp(C,H_('#4a0f22'),ss(.02,-.01,mo(l))*(l[:,2]>.2)); return lerp(C,H_('#ffb21e' if free else '#6a1f7a'),ss(.022 if free else .012,-.004,ck(l))*(l[:,2]>.1))
    h.add('mask',skn,mc,'plain',(-1.0,-1.15,-.75),(1.0,1.15,.95),140,5600,gloss=.55,emis=lambda V,N:.5*ss(.01,-.004,ck(h.L(V)))*(h.L(V)[:,2]>.1),aor=.04)
    h.raw('mark',[clump(h.z(f,np.array([m*.66,m*.60,m*.60,m*.54]),np.array([-.06,-.20,-.36,-.50]))+A(0,0,.004),.062,.022,(m*.5,0,1),(.1,1,.9,.05),n=14,m=7) for m in(-1,1)]+[clump(h.z(f,np.array([m*.44,m*.40,m*.39]),np.array([-.12,-.24,-.36]))+A(0,0,.004),.035,.018,(m*.3,0,1),(.1,1,.05),n=9,m=6) for m in(-1,1)]+[clump(h.z(f,np.array([0,0,0]),np.array([.80,.64,.44]))+A(0,0,.004),.065,.022,(0,0,1),(.1,1,.05),n=10,m=7)],'#f2894a' if free else '#c4263a','plain',gloss=.5,ao=False)
    if not free: h.raw('teeth',[clump([A(x,-.555+.55*x*x+s*.0,.50-.2*x*x),A(x,-.60+.55*x*x-(.0 if s>0 else .0),.53-.2*x*x)],.055,.03,(0,0,1),(1,.7),n=4,m=6) for s in(1,) for x in np.linspace(-.27,.27,6)],'#ffe7a8','plain',gloss=.6,ao=False)
    h.raw('horn',[clump([A(m*.46,.78,.05),A(m*.86,1.10,.06),A(m*1.12,1.56,.04),A(m*.98,2.08,.10)],.155,.14,(0,0,1),(1.15,.95,.62,.04),n=14,m=9) for m in(-1,1)],lambda V,N:lerp(np.tile(H_('#5a2a1a'),(len(V),1)),H_('#ffc84a'),ss(.85,1.35,h.L(V)[:,1])),'metal',gloss=.55,aor=.04)
    for m,s in((1,'L'),(-1,'R')):
        o=A(m*.62,.72,.26); hz=U(.03,ell(o,(.075,.060,.080)),*[tube([o+A(k*.036,.01,.03),o+A(k*.056,.015,.115),o+A(k*.058,-.030,.180)],[.030,.024,.006],8) for k in(-1.15,-.35,.4,1.15)],tube([o+A(-m*.05,.0,.0),o+A(-m*.10,-.01,.07),o+A(-m*.075,-.03,.125)],[.030,.022,.006],7),tube([A(m*.36,.92,.04),A(m*.52,.86,.12),o],[.075,.055,.052],8))
        M.add('claw',hz,lambda V,N,o=o:lerp(np.tile((PU if free else PD*1.4),(len(V),1)),MG,ss(.10,.19,V[:,2]-o[2])),'scale',np.minimum(A(m*.28,.60,-.06),A(m*.82,.60,-.06)),np.maximum(A(m*.28,1.02,.48),A(m*.82,1.02,.48)),64,1500,gloss=.5,j='arm'+s,aor=.06)
    crystals(M,[((m*.24,1.12,.10),(m*.6,.8,.2),.15) for m in(-1,1)]+[((m*.33,1.02,.0),(m*.9,.6,-.1),.17) for m in(-1,1)]+[((m*.16,1.20,-.16),(m*.3,.9,-.6),.22) for m in(-1,1)],'#ffd97a' if free else '#b04aff','root'); M.info=dict(kind='loose',float=.10)
@spirit('magatsu')
def _(M): oni(M)
@spirit('naobi')
def _(M): oni(M,True)
def make(n): M=Model(n); M.info=dict(kind='beast'); S[n](M); M.furtris=getattr(M,'furtris',5000); M.save()
if __name__=='__main__':
    for n in (sys.argv[1:] or S): make(n)
