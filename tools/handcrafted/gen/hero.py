"""The player, in pieces to choose from: faces, hair, clothes, things to wear, marks on the face.
All share one rig. Colours a player can choose are painted on neutral bases and carry a zone number; the game mixes in the chosen colour.
python3 hero.py [names]   names: f_*, h_*, o_*, x_*, mk_*"""
import os; os.environ.setdefault('Q','1')
import kit, chibi, body as B
_o=(B.sweep,B.clump,chibi.locks); FULL=_o
import cast
B.sweep,B.clump,chibi.locks=_o; cast.locks=chibi.locks
from kit import *
from chibi import *
from body import *
from cast import bangs,sides,nape,bun,headband,flowers,grin,folds,ROW,SPIKE,SWEEP,PART,BOWL,swp,coatf,around
SKIN,HAIR,COAT,TRIM,SASH,PANT,CORD,IRIS=range(1,9)
BASE=dict(skin='#fdd2b8',hair='#a8a4ac',coat='#b9b9b9',trim='#e8e8e8',sash='#b8b8b8',pant='#b7b7b7',cord='#b6b6b6')
CL=dict(coat='#b9b9b9',coat2='#7e7e82',trim='#e8e8e8',obi='#b8b8b8',pant='#b7b7b7',cord='#b6b6b6',strap='#b6b6b6')
ZN=dict(face=SKIN,neck=SKIN,arm=SKIN,hand=SKIN,mline=SKIN,brow=HAIR,eye=IRIS,dome=HAIR,locks=HAIR,pony=HAIR,bun=HAIR,puff=HAIR,braid=HAIR,tie=CORD,tt=CORD,buntie=CORD,coat=-1,sleeve=-1,crest=TRIM,band=TRIM,obi=SASH,cuffband=SASH,rope=-2,knot=CORD,cordtail=CORD,strap=CORD,pant=PANT,plate=CORD,lace=TRIM,flowers=TRIM,
 scarf=SASH,scarft=SASH,hband=SASH,bknot=SASH,btail=SASH,do=CORD,dorim=0,tassel=CORD,haori=COAT,collar=TRIM)
def zone(p,C):
    z=ZN.get(p['name'],0); m=C.mean(1)
    if p['name']=='tabi' and p['kind']=='skin': z=SKIN
    if z==-1: return np.where(m>.64,TRIM,COAT)
    if z==-2: return np.where(m>.64,0,CORD)
    return np.full(len(C),z)
HEADP={'face','mline','eye','lash','brow','grin','grinl'}
def base(nm):
    M=begin(nm); M.zone=zone; return M
def headless(M): M.info=dict(hand=(HA+norm(HA-EL)*.045).tolist(),kind='human')
# ---- faces
E=lambda ew=.200,eu=.245,el=.205:(.365,-.185,ew,eu,el)
FACE=dict(
 bright=dict(browt=-.05,browy=-.01),
 gentle=dict(eye=E(.208,.262,.215),tilt=-.012,browt=-.10,browy=.035,brow=.036,mouth=.085,mw=.115,cheek=1.10,lash=1.05),
 sharp=dict(eye=E(.206,.205,.175),tilt=.050,browt=.09,browy=-.055,brow=.050,mouth=.030,mw=.105,cheek=.88,chin=.92,nose=.66),
 sleepy=dict(eye=E(.204,.130,.190),tilt=-.004,round=3.2,browt=-.03,browy=.085,brow=.040,mouth=.026,mw=.090,cheek=1.04),
 cheery=dict(eye=E(.206,.262,.195),tilt=.004,browt=-.04,browy=.055,brow=.044,mouth=.095,mw=.150,cheek=1.08),
 graceful=dict(eye=E(.214,.225,.200),tilt=.036,browt=.0,browy=.02,brow=.030,mouth=.060,mw=.095,lash=1.28,cheek=.95,chin=.88,nose=.58))
def face(M,k,skin=True):
    h=head(M,HD0,.30,**{**dict(skin=BASE['skin'],hair=BASE['hair'],browc='#8f8b94',iris='hero',tris=4600),**FACE[k]})
    if k=='cheery': grin(M,h,.145,.115)
    return h
def f_(k):
    M=base('f_'+k); h=face(M,k); dome(M,h,BASE['hair']); neck(M); M.only=lambda p:p['name'] in HEADP or p['name']=='neck'; headless(M); return M
# ---- hair
HR=BASE['hair']; CD=BASE['cord']
def down(y0,y1,k=1.): return lambda V:[('head',np.ones(len(V))),('hair',np.maximum(ss(HD0[1]+y0*.30,HD0[1]+y1*.30,V[:,1])*k,1e-4))]
def hr_ponytail(M,h): hair_hero(M,h,HR,CD)
def hr_spiky(M,h):
    of=dome(M,h,HR,front=.42); I=[]; rg=np.random.default_rng(11); c=A(0,.12,-.12)
    def on(d): d=norm(d); q=c+d*1.7; return [q:=q-d*evalf(of,q[None])[0]*.8 for _ in range(30)][-1]
    n=46
    for i in range(n):   # choppy tufts, all combed up and back, none quite alike
        y=1-(i+.6)/n*.86; a=i*2.39996; r=np.sqrt(max(0,1-y*y)); d=A(np.sin(a)*r,y,np.cos(a)*r)
        if d[2]>.50 and y<.60: continue
        p=on(d); lo=1-y; g=norm(d*(.55+.5*lo)+A(0,.62-.30*lo,0)+A(0,0,-.55)+rg.normal(0,.13,3)); l=(.66-.16*lo)*(.85+.35*rg.random()); w=.150*(.9+.25*rg.random()); f_=norm(d-g*(d@g)+1e-3)
        I.append(([p-d*.09-g*.06,p+g*l*.32+d*.055,p+g*l*.70+d*.04,p+g*l-d*.02],w,w*.55,f_,(.9,1.10,.58,.02)))
    F=[(0,-.02,.86,.18),(.10,.24,.84,.17),(-.10,-.24,.85,.17),(.24,.46,.74,.17),(-.24,-.46,.76,.17),(.40,.66,.60,.16),(-.40,-.66,.62,.16)]
    for x0,x1,yy,w in F: p=onto(of,x0*.9,yy-.10,-.02); I.append(([p,p+A((x1-x0)*.4,.15,.10),p+A((x1-x0)*.9,.33,.05),p+A((x1-x0)*1.3+.03,.50,-.10)],w,.09,norm(A(x1*.5,.35,1)),(.7,1.12,.85,.02)))
    locks(M,h,I+bangs(of,SPIKE)+sides(-.30,.16)+nape(.46),HR,of=of,n=11)
def hr_bob(M,h):
    of=dome(M,h,HR,front=.44); I=bangs(of,BOWL)
    for i,a in enumerate(np.linspace(-1,1,15)):   # an even curtain that curls in under the ears
        t=a*2.18+np.pi; s,c=np.sin(t),np.cos(t); w=lambda r,y:A(s*r*1.0,y,c*r*.98-.08); I.append(([w(.80,.72),w(1.08,.22),w(1.14,-.30),w(1.08,-.74),w(.90,-.95)],.24,.10,norm(A(s,.05,c)),(.6,1.05,1.1,1.0,.25)))
    locks(M,h,I,HR,of=of)
def hr_long(M,h):
    of=dome(M,h,HR,front=.44); locks(M,h,bangs(of,ROW)+sides(-.86,.17,False),HR,of=of); I=[]
    for i,a in enumerate(np.linspace(-1,1,11)):
        s,c=np.sin(a*1.62+np.pi),np.cos(a*1.62+np.pi); k=abs(a); I.append(([A(s*.80,.62,c*.80-.08),A(s*1.08,.02,c*1.04-.08),A(s*1.10,-.62,c*1.06-.05),A(s*.98,-1.35,min(c*1.02,-.30)-.02),A(s*(.80+.08*(i%2)),-2.02-.16*(i%2)+.28*k,min(c*.98,-.34)-.06)],.27,.11,norm(A(s,.05,c)),(.6,1.05,1.15,1.05,.72,.05)))
    locks(M,h,I,HR,name='locks',of=of,j=down(-.55,-1.7,.75),n=18)
def hr_twin(M,h):
    of=dome(M,h,HR,front=.42); I=[]; G=h['G']
    locks(M,h,bangs(of,ROW)+sides(-.52,.15,False)+nape(.42),HR,of=of)
    for m in(-1,1):
        k=A(m*.84,.34,-.58); M.add('tie',h['W'](U(0,torus(k,.150,.055,norm(A(m*.8,.25,-.5))),torus(k+A(m*.055,.018,-.035),.150,.050,norm(A(m*.8,.25,-.5))))),CD,'cloth',G(k-.32),G(k+.32),44,420,gloss=.3,j='head')
        for dx,dz,ln,wd in((0,0,1.,.25),(.14,.10,.93,.20),(-.06,-.16,.96,.20),(.10,-.12,1.08,.17),(.02,.17,.80,.17),(.20,-.02,.74,.15)):
            q=[A(-m*.06,0,.03),A(m*(.24+dx*.8),.20,-.12+dz*.5),A(m*(.48+dx),-.16*ln,-.18+dz),A(m*(.50+dx),-.82*ln,-.12+dz),A(m*(.34+dx*.6),-1.45*ln,.02+dz*.6)]
            I.append(([k+v for v in q],wd,wd*.66,[A(m*.3,1,.3),A(m*.8,.8,.3),A(m*1,.2,dz*3+.2),A(m*1,0,dz*3+.2),A(m*1,-.2,.2)],(.42,1,1.12,.95,.55,.03)))
    k1=A(0,.34,-.58); j=lambda V:[('head',np.ones(len(V))),('hair',np.maximum(ss(.0,1.6*.30,HD0[1]+.34*.30+.02-V[:,1])*.8,1e-4))]
    locks(M,h,I,HR,j=j,name='pony',n=15)
def hr_buns(M,h):
    of=dome(M,h,HR,front=.44); locks(M,h,bangs(of,PART)+sides(-.66,.16,True)+nape(.50),HR,of=of); bun(M,h,HR,r=.27,two=True,pin=CD)
def hr_knot(M,h):
    of=dome(M,h,HR,front=.56,back=-.55); locks(M,h,sides(-.34,.13,True)+nape(.50)+bangs(of,[(.06,.16,.30,.12,.07),(-.05,-.20,.36,.11,.06)]),HR,of=of); G=h['G']; k=A(0,1.0,-.34)
    M.add('tie',h['W'](U(0,*[torus(k+A(0,.02+.07*i,0),.135,.046,A(0,1,-.1)) for i in range(2)])),CD,'cloth',G(k-.4),G(k+.4),50,520,gloss=.3,j='head')
    q=lambda P:(lambda d:np.linalg.norm(d*A(1,1.10,1),axis=1)-.255-.018*np.sin(np.arctan2(d[:,1],d[:,0])*2+np.linalg.norm(d[:,:2],axis=1)*24))(P-k-A(0,.33,-.02))
    M.add('bun',h['W'](q),hcol(h['L'],HR),'hair',G(k-.4),G(k+.75),60,1100,gloss=.45,j='head',uv=lambda V:(lambda d:np.c_[np.arctan2(d[:,1],d[:,0])*.8,np.linalg.norm(d,axis=1)])(h['L'](V)-k))
    I=[([k+A(x*.3,.40,-.05),k+A(x*1.0,.68,-.10),k+A(x*1.9,.76,-.26),k+A(x*2.4,.60,-.42)],.12,.07,norm(A(x,.8,.4)),(.5,1,.8,.03)) for x in(-.14,.02,.17)]; locks(M,h,I,HR,name='pony')
def hr_swept(M,h):
    of=dome(M,h,HR,front=.40); locks(M,h,bangs(of,SWEEP)+sides(-.44,.17)+nape(.62)+[([A(.30,.98,.05),A(-.05,1.13,.06),A(-.48,1.03,.0),A(-.88,.72,-.08)],.24,.10,norm(A(-.3,1,.2)),(.4,1.1,1,.05)),([A(.34,.95,-.25),A(-.05,1.13,-.30),A(-.50,1.0,-.38),A(-.88,.62,-.42)],.24,.10,norm(A(-.3,1,-.2)),(.4,1.1,1,.05)),([A(.30,.98,.05),A(.62,.86,.02),A(.92,.55,.02),A(1.06,.16,.0)],.20,.09,norm(A(.6,1,.1)),(.4,1.1,1,.05))],HR,of=of)
def hr_braid(M,h):
    of=dome(M,h,HR,front=.44); locks(M,h,bangs(of,SWEEP)+sides(-.60,.16)+nape(.40,5),HR,of=of); G=h['G']
    P=np.array([A(-.30,-.42,-.92),A(-.74,-.76,-.62),A(-.98,-1.10,-.02),A(-.78,-1.42,.60),A(-.60,-1.86,.80),A(-.56,-2.36,.78)]); p=spline(P,11); I=[]
    j=lambda V:[('head',np.ones(len(V))),('torso',ss(HD0[1]-.80*.30,HD0[1]-1.45*.30,V[:,1]))]
    T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); out=np.array([norm(A(-1,.1,-.9)),*[norm(A(-1,.4,.1+.25*i)) for i in range(5)],*[norm(A(-.25,.2,1))]*5])
    for i in range(10):
        s=1. if i<7 else 1.-.13*(i-6); x=np.cross(T[i],out[i])
        for m in(-1,1): I.append(([p[i]+x*m*.17*s-T[i]*.03,p[i]+x*m*.12*s+T[i]*.10+out[i]*.05,p[i]-x*m*.02+T[i]*.27],.135*s,.115*s,out[i],(.45,1.1,1.05,.35)))
    locks(M,h,I,HR,name='braid',j=j,n=8,m=9); e=p[-1]
    M.add('tie',h['W'](torus(e+A(0,.06,0),.085,.045,A(0,1,0))),CD,'cloth',G(e-.25),G(e+.25),36,240,gloss=.3,j=j)
    locks(M,h,[([e+A(0,.05,0),e+A(x*.5,-.12,.03),e+A(x,-.34,.0)],.10,.07,norm(A(x,.1,1)),(.6,1.1,.8,.03)) for x in(-.09,0,.09)],HR,name='pony',j=j)
def hr_curls(M,h):
    of=dome(M,h,HR,front=.46,grow=1.10); G=h['G']; rg=np.random.default_rng(7); c=[]; n=96
    for i in range(n):
        y=1-2*(i+.5)/n; a=i*2.39996; r=np.sqrt(1-y*y); d=A(np.sin(a)*r,y,np.cos(a)*r); p=A(0,.30,-.16)+d*A(1.12,.98,1.06)
        if (p[2]>.30 and p[1]<.62) or p[1]<-.62 or (p[1]<-.15 and p[2]>.12): continue
        c.append((p,.235+.045*rg.random()))
    for x in np.linspace(-.72,.72,7): c.append((onto(of,x,.60-.16*abs(x)+.05*rg.random(),.05),.165+.03*rg.random()))
    C_=np.array([q for q,_ in c]); R_=np.array([r for _,r in c])
    def f(P):
        d=np.full(len(P),9.)
        for q,r in c: d=smin(d,np.linalg.norm(P-q,axis=1)-r,.035)
        return smin(d,ell((0,.24,-.16),(1.08,.96,1.00))(P),.03)+.012*np.sin(P[:,0]*30)*np.sin(P[:,1]*30)*np.sin(P[:,2]*30)
    f2=lambda P:smax(f(P),-(U(.0,ell((0,-.36,1.02),(.86,.80,1.0)))(P)),.05)
    def col(V,N): l=h['L'](V); i=np.argmin(np.linalg.norm(l[:,None]-C_[None],axis=2)-R_,1); t=np.clip(np.linalg.norm(l-C_[i],axis=1)/R_[i],0,1.4); return np.tile(srgb(HR),(len(V),1))*(.50+.62*ss(.55,1.02,t)+.10*l[:,1])[:,None]
    M.add('puff',h['W'](f2),col,'hair',G((-1.6,-1.,-1.6)),G((1.6,1.75,1.4)),120,5200,gloss=.35,j='head',aor=.06,uv=lambda V:h['L'](V)[:,:2]*1.6)
def hr_short(M,h):
    of=dome(M,h,HR,front=.44,back=-.50,grow=1.02); I=[]; c=A(.06,1.06,-.34)
    def on(p,o): d=norm(p-A(0,.10,-.10)); q=A(0,.10,-.10)+d*1.6; return [q:=q-d*(evalf(of,q[None])[0]-o)*.8 for _ in range(30)][-1]
    for r,(n,y0,y1,w,o) in enumerate(((13,.10,-.52,.23,.030),(12,.52,-.10,.24,.052),(9,.84,.36,.26,.066))):   # from the nape up, each layer over the last
        for i in range(n):
            a=(i+.5*(r%2))/n*2*np.pi; s_,z=np.sin(a),np.cos(a)
            if z>.34 and r<2: continue
            if z>.62 and r==2: continue
            e=y1-.05*(i%2)+(.30*max(0,z) if r==0 else 0); I.append(([on(A(s_*.75,y0+.34,z*.75-.1),o*.6),on(A(s_*.95,y0,z*.95-.1),o),on(A(s_*1.0,(y0+e)/2,z-.1),o+.01),on(A(s_*1.02+.05,e,z-.1),o-.01)],w,.085,None,(.4,1.0,1.1,.75,.03)))
    B=[(.16,-.04,.20,.20,.09),(.14,-.24,.13,.21,.11),(.12,-.46,.06,.21,.11),(.06,-.68,-.04,.19,.09),(.20,.16,.26,.19,.10),(.24,.38,.20,.20,.11),(.30,.60,.10,.20,.10),(.36,.82,-.06,.17,.07)]
    for m in(-1,1): I.append(([A(m*.80,.62,.30),A(m*1.03,.24,.32),A(m*1.03,-.06,.34),A(m*.97,-.34,.38)],.15,.07,norm(A(m,0,.4)),(.6,1,.9,.03)))
    locks(M,h,I+bangs(of,B),HR,of=of,n=12)
HAIRS=dict(ponytail=hr_ponytail,spiky=hr_spiky,bob=hr_bob,long=hr_long,twin=hr_twin,buns=hr_buns,knot=hr_knot,swept=hr_swept,braid=hr_braid,curls=hr_curls,short=hr_short)
def h_(k):
    M=base('h_'+k); h=face(M,'bright'); HAIRS[k](M,h); M.only=lambda p:p['name'] not in HEADP; headless(M); return M
# ---- clothes
def crest(M):
    """a flower mark sewn on the back, raised a little so it takes any colour"""
    f=coatf(M); g=lambda P:f(P*A(1,1,-1)); on=lambda x,y:surf_z(g,np.asarray(x,float),np.asarray(y,float),.4)*A(1,1,-1)+A(0,0,-.0015); c=(0,.655); R=[]; a=np.linspace(0,2*np.pi,33)
    R.append(sweep(on(c[0]+np.sin(a)*.0345,c[1]+np.cos(a)*.0345),.0032,.0016,33,A(0,0,-1),seg=6,smooth=False))
    for k in range(4):
        t=np.linspace(0,2*np.pi,17); u,v=np.sin(t)*.0072,.0150+np.cos(t)*.0095; b=k*np.pi/2+np.pi/4; R.append(sweep(on(c[0]+u*np.cos(b)+v*np.sin(b),c[1]-u*np.sin(b)+v*np.cos(b)),.0028,.0016,17,A(0,0,-1),seg=6,smooth=False))
    M.raw('crest',join(R),CL['trim'],'cloth',gloss=.12,j='torso',ao=False)
def o_samurai(M): body(M,**CL,crest=None); crest(M)
def o_kimono(M): body(M,**CL,crest=None,robe=.95,sleeve=1.9,guard=False); flowers(M,CL['trim'],'#f3b64a',ys=(.16,.24,.33,.43,.66),n=(9,8,7,6,4))
def o_traveler(M):
    body(M,**CL,crest=None,rolled=True,guard=False,rope=False,skin=BASE['skin']); f=coatf(M); g=lambda P:f(P)-.006; q=[]
    for x,y,z in((.115,.80,.0),(.085,.755,.09),(.0,.665,.13),(-.085,.585,.12),(-.15,.52,.04),(-.13,.53,-.07),(-.04,.63,-.13),(.06,.745,-.10),(.115,.80,.0)): q.append(A(x,y,z))
    q=spline(q,44)
    for _ in range(40): q=q-np.clip(evalf(g,q)-.010,-.03,.03)[:,None]*grad(g,q,.004)*.8
    n=grad(g,q,.004); V=sweep(q,.0125,.0052,len(q),up=(0,0,1),seg=8,smooth=False)
    M.raw('bstrap',clump(q,.0135,.0055,n,(1,1),n=60,m=8),'#7a4e2e','plain',gloss=.35,j='torso',aor=.04)
    c=A(-.205,.475,.015); bag=box(c,(.036,.052,.062),.022); M.add('bag',bag,'#8a5a34','plain',c-.11,c+.11,48,520,gloss=.35,j='hips',aor=.05)
    flap=lambda P:np.maximum(Off(bag,.008)(P),-(P[:,1]-c[1]+.004-.35*np.abs(P[:,2]-c[2]))); M.add('flap',flap,'#a06c40','plain',c-.11,c+.12,52,420,gloss=.35,j='hips',aor=.04)
    M.add('bclasp',ell(c+A(-.046,.004,0),(.008,.011,.011)),'#d99a35','metal',c-.09,c+.09,48,160,gloss=.6,j='hips',ao=False)
    M.add('roll',U(.004,cap((-.115,.60,-.180),(.115,.60,-.180),.046)),lambda V,N:lerp(np.tile(srgb(BASE['sash']),(len(V),1)),srgb(BASE['sash'])*.55,ss(.008,.004,np.abs(np.abs(V[:,0])-.062))),'cloth',(-.2,.52,-.26),(.2,.68,-.10),54,520,gloss=.1,j='torso',aor=.05)
ZN['roll']=SASH
def o_festival(M):
    body(M,**{**CL,'pant':'#b7b7b7'},crest=None,guard=False,rope=False,sleeve=1.5); crest(M); fz=coatf(M); Z=[]
    for y0,y1,n,w in((.405,.452,17,.0085),(.462,.462,17,.0045)):
        q=[around(fz,(i*.5/n*2+.0)*np.pi,y0 if i%2==0 else y1,.0030)[0] for i in range(2*n+1)]; g=[]
        for a_,b_ in zip(q[:-1],q[1:]):
            for t in(0,.5): p=a_*(1-t)+b_*t; g.append(around(fz,np.arctan2(p[0],p[2]),p[1],.0030)[0])
        g.append(q[-1]); V_=A(*g); u_=V_*A(1,0,1); Z.append(swp(V_,.0026,w,len(g),up=(0,1,0),seg=6,smooth=False))
    M.raw('band',join(Z),BASE['trim'],'cloth',gloss=.12,j=skirtw(.6),ao=False)
    k=A(0,.540,.0); f=coatf(M); q,g=around(f,0.0,.540,.024)
    M.add('knot',U(.006,ell(q,(.024,.020,.016)),*[torus(q+A(m*.036,.004,.002),.023,.0090,norm(A(.0,.12,1))) for m in(-1,1)]),BASE['cord'],'cloth',q-.08,q+.08,56,560,gloss=.2,j='torso',aor=.03)
    for m,l in((-1,.145),(1,.115)): M.raw('cordtail',sweep([q+A(m*.006,-.008,.004),q+A(m*.026,-.045,.014),q+A(m*.032,-l,.012)],.0115,.0050,12,(0,0,1),seg=8),BASE['cord'],'cloth',gloss=.15,j='torso',ao=False)
    # a round paper fan tucked in at the back
    c=A(.075,.635,-.185); R=rot('z',-24)@rot('x',10); L=lambda P:(P-c)@R
    M.add('fan',lambda P:(lambda l:smax(np.hypot(l[:,0],l[:,1]*1.06)-.072,np.abs(l[:,2])-.0045,.004))(L(P)),lambda V,N:(lambda l:lerp(np.tile(srgb('#fff6e2'),(len(V),1)),srgb('#d8362e'),(np.hypot(l[:,0],l[:,1])<.034).astype(float)))(L(V)),'plain',c-.11,c+.11,84,700,gloss=.2,j='torso',aor=.03)
    M.raw('fanh',sweep([c+R@A(0,-.060,0),c+R@A(0,-.150,0)],.0060,.0060,5,seg=7),'#c08a4a','wood',j='torso',ao=False)
def o_armor(M):
    body(M,**CL,crest=None,guard=True); W=lambda P:P
    core=U(.09,ell((0,.690,.002),(.150,.130,.116)),ell((0,.555,.006),(.146,.135,.122)),cap((-.125,.725,0),(.125,.725,0),.062))
    sl=lambda P:np.maximum(np.maximum(core(P)-.041,-(core(P)-.020)),smax(np.abs(P[:,1]-.648)-.072,(np.abs(P[:,0])*.55+P[:,1])-.790,.01))+.0035*np.cos((P[:,1]-.576)*2*np.pi/.036)
    M.add('do',sl,lambda V,N:np.tile(srgb(BASE['cord']),(len(V),1))*(.72+.28*ss(-.7,.6,np.cos((V[:,1]-.576)*2*np.pi/.036+np.pi)))[:,None],'plain',(-.24,.55,-.20),(.24,.75,.22),104,2300,gloss=.55,j='torso',aor=.05)
    for r in range(3):   # the other shoulder's plates
        y=.752-.046*r; x=-(.176+.034*r); a=np.linspace(-1,1,7); P=[A(x-.018*(1-t*t)-.026,y-.022*t*t+.030,.074*t) for t in a]; M.raw('plate',sweep(P,.030,.0085,16,A(-.75,.65,0),seg=8),BASE['cord'],'plain',gloss=.55,j='armR',aor=.04)
        M.raw('platerim',sweep([p+A(-.022,-.022,0) for p in P],.0055,.0055,16,A(-.75,.65,0),seg=6),'#d99a35','metal',gloss=.5,j='armR',ao=False)
        if r<2:
            for t in(-.7,-.25,.25,.7): b=A(x-.018*(1-t*t)-.046,y-.022*t*t+.018,.074*t); M.raw('lace',sweep([b,b+A(-.022,-.026,0)],.0075,.004,4,A(-.75,.65,0),seg=6),BASE['trim'],'cloth',j='armR',ao=False)
    co=lambda P:core(P)-.041; T=[]
    for r in range(3):
        y=.594+.036*r
        for k in range(16):
            t=(k+.5*(r%2)+.25)/16*2*np.pi; p0,n0=around(co,t,y+.011,.0045); p1,_=around(co,t,y-.011,.0045); T.append(swp([p0,(p0+p1)/2+n0*.002,p1],.0068,.0034,4,up=tuple(n0),seg=6))
    M.raw('lace',join(T),BASE['trim'],'cloth',j='torso',ao=False)
    q=[around(co,s,.706,.002)[0] for s in(-.36,.36)]
    for p in q: M.add('stud',ell(p,(.010,.010,.006)),'#d99a35','metal',p-.03,p+.03,30,120,gloss=.6,j='torso',ao=False)
OUT_=dict(samurai=o_samurai,kimono=o_kimono,traveler=o_traveler,festival=o_festival,armor=o_armor)
def o_(k):
    M=base('o_'+k); OUT_[k](M); mine={id(p) for p in M.p+M.r}; h=face(M,'bright'); dome(M,h,HR)
    for p in M.r: 
        if p['name']=='plate' : p['col']=BASE['cord']
    M.only=lambda p:id(p) in mine; headless(M); return M
# ---- things to wear
def hverts(h,k):
    """the finished hair, seen from the head"""
    import struct,json; b=open(f'{kit.OUT}/h_{k}.kzm','rb').read(); n=struct.unpack('<I',b[:4])[0]; hd=json.loads(b[4:4+n]); return h['L'](np.frombuffer(b,'<f4',hd['n']*3,4+n).reshape(-1,3).astype(float))
def x_headband(M,h,k): 
    H=hverts(h,k); H=H[H[:,1]>-.1]; a=np.linspace(0,2*np.pi,41)[:-1]; y=.50; R=[]; cap_=.42 if k=='curls' else .17; ang=np.arctan2(H[:,0],H[:,2]); rad=np.hypot(H[:,0],H[:,2])
    for t in a:
        d=A(np.sin(t),0,np.cos(t)); yy=y+.06*d[2]; r0=1/np.sqrt((d[0]/1.075)**2+(d[2]/1.043)**2)*np.sqrt(max(0,1-((yy-.18)/.968)**2))-.10*d[2]
        i=(np.abs(H[:,1]-yy)<.075)&(np.abs((ang-t+np.pi)%(2*np.pi)-np.pi)<.11)&(rad<r0+cap_); R.append(max(r0,np.percentile(rad[i],96) if i.any() else 0))
    R=np.array(R)
    for _ in range(2): R=np.maximum(R,(np.roll(R,1)+np.roll(R,-1))/2)
    R=(R*2+np.roll(R,1)+np.roll(R,-1))/4+.022; i=np.arange(41)%40; q=np.stack([np.sin(a[i])*R[i],y+.06*np.cos(a[i]),np.cos(a[i])*R[i]],1); G=h['G']
    M.raw('hband',swp([G(x) for x in q],.0165,.043,41,up=(0,1,0),seg=8,smooth=False),BASE['sash'],'cloth',gloss=.1,j='head',aor=.04)
    b=q[20]+A(0,0,-.03); M.add('bknot',h['W'](ell(b,(.13,.11,.09))),BASE['sash'],'cloth',G(b-.2),G(b+.2),24,160,j='head')
    for m in(-1,1): M.raw('btail',swp([G(b),G(b+A(m*.22,-.10,-.16)),G(b+A(m*.40,-.42,-.20)),G(b+A(m*.44,-.86,-.10))],.024,.006,12,up=(0,0,-1),seg=6,prof=(.6,1,1.05,1.2)),BASE['sash'],'cloth',j='hair',ao=False)
def x_flower(M,h,k):
    G=h['G']; c=A(-.84,.70,.46); H=hverts(h,k); n=norm(A(-.72,.42,.55)); d=H-c; t=d@n; i=(np.linalg.norm(d-t[:,None]*n,axis=1)<.19)&(t<.40)&(t>-.6); c=c+n*(np.percentile(t[i],97)-.015 if i.any() else 0); n=norm(A(-.72,.42,.55)); u=norm(np.cross(A(0,1,0),n)); v=np.cross(n,u); P=[]
    for i in range(5): a=i*1.2566+.3; d=u*np.cos(a)+v*np.sin(a); P.append(swp([G(c+d*.03),G(c+d*.15+n*.05),G(c+d*.29+n*.035)],.036,.010,7,up=tuple(n),prof=(.35,1.05,1.1,.62),seg=8))
    M.raw('petal',join(P),'#f7a3b8','cloth',gloss=.15,j='head',aor=.03); M.add('pearl',h['W'](ell(c+n*.06,.062)),'#ffd35c','cloth',G(c-.2),G(c+.25),30,160,j='head')
    P=[]
    for a in(2.6,3.9): d=u*np.cos(a)+v*np.sin(a); P.append(swp([G(c+d*.12-n*.03),G(c+d*.30-n*.01),G(c+d*.46-n*.04)],.026,.006,6,up=tuple(n),prof=(.4,1.1,.05),seg=6))
    M.raw('leaf',join(P),'#5f9f56','cloth',j='head',ao=False)
def x_glasses(M,h,k):
    G=h['G']; ex,ey=.365,-.185; f=h['f']; zc=surf_z(f,np.array([ex]),np.array([ey+.30]),1.5)[0,2]+.10; a=np.linspace(0,2*np.pi,33); R=[]
    for m in(-1,1): x,y=m*ex+np.cos(a)*.285,ey+.005+np.sin(a)*.285; R.append(swp([G(A(p,q,zc-.42*max(0,abs(p)-ex)**1.3)) for p,q in zip(x,y)],.0062,.0062,33,up=(0,0,1),seg=8,smooth=False))
    R.append(swp([G(A(x,ey+.05+.05*(1-(x/.09)**2),zc)) for x in np.linspace(-.088,.088,5)],.0056,.0056,6,up=(0,0,1),seg=8))
    for m in(-1,1): R.append(swp([G(A(m*.655,ey+.04,zc-.09)),G(A(m*.90,ey+.05,.56)),G(A(m*1.06,ey+.04,.10)),G(A(m*1.05,ey-.02,-.08))],.0056,.0056,8,up=(0,1,0),seg=6))
    M.raw('frame',join(R),'#4a3026','plain',gloss=.7,j='head',ao=False)
def x_scarf(M,h,k):
    f=U(.03,torus(A(0,.800,.004),.118,.045,norm(A(0,1,.10))),torus(A(0,.768,.012),.140,.040,norm(A(0,1,.16)))); g=lambda P:f(P*A(1,1,1.06))+.004*np.sin(np.arctan2(P[:,0],P[:,2])*9+P[:,1]*60)
    M.add('scarf',g,lambda V,N:np.tile(srgb(BASE['sash']),(len(V),1)),'cloth',(-.22,.68,-.21),(.22,.88,.22),84,1700,gloss=.1,j='torso',aor=.06)
    j=lambda V:[('torso',np.ones(len(V)))]
    for m,l in((-1,.30),(1,.24)): M.raw('scarft',clump([A(m*.030,.790,-.150),A(m*.060,.735,-.190),A(m*.085,.80-l*.62,-.205),A(m*.105,.80-l,-.225)],.040,.014,(0,.15,-1),(.55,1.0,1.1,1.15),n=14,m=10,bulge=2.6),BASE['sash'],'cloth',j=j,aor=.05)
def x_earrings(M,h,k):
    G=h['G']
    for m in(-1,1):
        e=A(m*1.03,-.46,.02); M.add('erball',h['W'](ell(e,.062)),'#e0a73c','metal',G(e-.15),G(e+.15),26,140,gloss=.6,j='head',ao=False); M.raw('tassel',swp([G(e+A(0,-.04,0)),G(e+A(0,-.14,0)),G(e+A(0,-.36,0))],.020,.020,6,up=(0,0,1),prof=(.45,1.0,1.15),seg=8),BASE['cord'],'cloth',j='head',ao=False)
XS=dict(headband=x_headband,flower=x_flower,glasses=x_glasses,scarf=x_scarf,earrings=x_earrings)
def x_(k):
    k,_,hr=k.partition('_')
    M=base('x_'+k+('_'+hr if hr else '')); body(M,**CL,crest=None); h=face(M,'bright'); dome(M,h,HR); mine={id(p) for p in M.p+M.r}; XS[k](M,h,hr); M.only=lambda p:id(p) not in mine; headless(M); return M
# ---- marks on the face, laid on each face's own cheeks
def mk_(k,fc):
    M=base('mk_%s_%s'%(k,fc)); h=face(M,fc); mine={id(p) for p in M.p+M.r}; f=h['f']; G=h['G']; on=lambda x,y,o=.004:surf_z(f,np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float)),1.5)+A(0,0,o); R=[]
    def dot(x,y,r):
        c=on(x,y)[0]; n=grad(f,c[None],.01)[0]; u=norm(np.cross(A(0,1,0),n)); v=np.cross(n,u); a=np.linspace(0,2*np.pi,9)[:-1]; V=np.vstack([c+n*.004,c+(np.cos(a)[:,None]*u+np.sin(a)[:,None]*v)*r]); F=np.array([[0,1+i,1+(i+1)%8] for i in range(8)]); return V,np.tile(n,(9,1)),F
    if k=='freckles':
        for m in(-1,1):
            for x,y,r in((.30,-.50,.021),(.42,-.545,.024),(.54,-.50,.020),(.37,-.60,.018),(.50,-.62,.021),(.22,-.545,.017)): R.append(dot(m*x,y,r))
        R.append(dot(.03,-.335,.016)); R.append(dot(-.06,-.30,.014)); M.raw('mark',lin(join(R),h['hu'],h['hd']),'#c9764f','skin',gloss=.3,j='head',ao=False); ZN['mark']=SKIN
    elif k=='fox':
        for m in(-1,1):
            for y,l,t in((-.44,.30,.05),(-.56,.27,-.04)): x=np.linspace(0,1,6); R.append(clump(on(m*(.48+l*x),y+t*x,.006),.034,.010,(m*.3,0,1),(.05,.8,1.1,1,.7,.04),n=12,m=8))
        for x in(0,): R.append(clump(on([x,x,x,x],np.array([.42,.50,.58,.66]),.006),.045,.010,(0,.2,1),(.04,1,1,.04),n=10,m=8))
        M.raw('mark2',lin(join(R),h['hu'],h['hd']),'#d23a2c','skin',gloss=.25,j='head',ao=False)
    elif k=='plaster':
        n=9; x=np.linspace(-.17,.17,n); P=on(x,-.345+.02*np.sin(x*8),.012); R.append(clump(P,.060,.014,(0,.1,1),(.9,1,1,1,.9),n=16,m=10,bulge=3)); M.raw('mark2',lin(join(R),h['hu'],h['hd']),'#f2dcb8','cloth',gloss=.1,j='head',ao=False)
        M.raw('mark2',lin(clump(P[3:6]+A(0,0,.004),.044,.014,(0,.1,1),(.9,1,.9),n=8,m=8,bulge=3),h['hu'],h['hd']),'#fff6e4','cloth',gloss=.1,j='head',ao=False)
    elif k=='scar':
        x=np.linspace(0,1,7); P=on(-(.62-.20*x),-.40-.26*x,.003); R.append(clump(P,.024,.008,(-.3,0,1),(.05,.9,1.1,.9,.05),n=14,m=8))
        for t in(.3,.62): c=A(-(.62-.20*t),-.40-.26*t,0); d=A(.052,.040,0); R.append(clump(on([c[0]-d[0],c[0],c[0]+d[0]],[c[1]-d[1],c[1],c[1]+d[1]],.003),.015,.007,(-.3,0,1),(.05,1,.05),n=7,m=7))
        M.raw('mark',lin(join(R),h['hu'],h['hd']),'#cf6a58','skin',gloss=.35,j='head',ao=False); ZN['mark']=SKIN
    M.only=lambda p:id(p) not in mine; headless(M); return M
MARKS=('freckles','fox','plaster','scar')
ALL=['f_'+k for k in FACE]+['h_'+k for k in HAIRS]+['o_'+k for k in OUT_]+['x_'+k for k in('glasses','scarf','earrings')]+['x_%s_%s'%(k,r) for k in('headband','flower') for r in HAIRS]+[f'mk_{m}_{f}' for m in MARKS for f in FACE]
def make(n):
    a,k=n.split('_',1)
    M=mk_(*k.split('_')) if a=='mk' else dict(f=f_,h=h_,o=o_,x=x_)[a](k)
    M.save()
if __name__=='__main__':
    for n in(sys.argv[1:] or ALL): make(n)
