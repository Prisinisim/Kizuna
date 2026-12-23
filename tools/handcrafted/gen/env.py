"""Places for the game: gates, lanterns, houses, fences, props. Handcrafted look, light meshes. python3 env.py [names]"""
import sys
from kit import *
P_=dict(red='#d8452b',blk='#2b2836',wood='#b07640',wood2='#7a4a2c',plas='#f3e6c8',thatch='#c79c56',thatch2='#8a6636',stone='#b3ab9c',moss='#7fae45',bark='#7d5a40',water='#2f7382',gold='#e0a63a',paper='#ffe6a8',rope='#dfc083',bamboo='#9cc054',rock='#a59a8b',tile='#40629e',indigo='#2747a0',white='#fbf7ee')
KM=dict(redw='plain',blk='plain',wood='wood',plas='plain',thatch='straw',stone='stone',rock='stone',bark='wood',gold='metal',rope='straw',bamboo='plain',tile='tile',lit='glow',cloth='cloth',plain='plain')
GL=dict(redw=.42,blk=.4,wood=.18,plas=.08,thatch=.08,stone=.10,rock=.10,bark=.05,gold=.6,rope=.1,bamboo=.38,tile=.45,lit=.1,cloth=.1,plain=.2)
class K_(Model):
    top=.30
    def a(s,name,f,col,mat,lo,hi,res=120,tris=600,gloss=None,emis=0,aor=.28,**k): s.add(name,f,P_.get(col,col) if isinstance(col,str) else col,KM[mat],lo,hi,res,tris,GL[mat] if gloss is None else gloss,emis,aor=aor,**k)
    def st(s,name,m,col,mat,emis=0,**k): s.raw(name,m,P_.get(col,col) if isinstance(col,str) else col,KM[mat],k.pop("gloss",GL[mat]),emis,aor=k.pop('aor',.2),**k)
def two(a,b,t): return lerp(np.tile(srgb(P_.get(a,a)),(len(t),1)),srgb(P_.get(b,b)),t)
def mossy(base,seed=0,amt=.85,lo=.42,hi=.60,fr=2.2): return lambda V,N: two(base,'moss',ss(.35,.85,N[:,1])*ss(lo,hi,fbm(V+seed,fr,3,seed+3))*amt)*(.86+.28*fbm(V,3.1,2,seed+1))[:,None]
def rope_(K,pts,r,col='rope',turns=9,n=70,three=3,j=None):
    p=spline(pts,n); T=np.gradient(p,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True); u=A(0,1,.01); x=np.cross(T,u); x/=np.linalg.norm(x,axis=1,keepdims=True); y=np.cross(x,T); prof=.45+.55*np.sin(np.linspace(0,np.pi,n))**.7
    for m in range(three):
        th=np.linspace(0,turns*2*np.pi,n)+m*2*np.pi/three; q=p+(np.cos(th)[:,None]*x+np.sin(th)[:,None]*y)*(r*.6*prof)[:,None]; K.st('rope%d'%m,sweep(q,r*.62,r*.62,n,seg=5,prof=prof,smooth=False),col,'rope')
def shide(K,x,y,z,s=.10,n=4,sg=1):
    """folded paper streamer: crisp zigzag of flat panels"""
    V=[];F=[]
    for i in range(n):
        ox=x+sg*s*.55*i; oy=y-s*1.05*i; w=s*.5; zz=z+.012*(i%2)+.01*i; b=len(V); sk=s*.28
        V+=[(ox-w,oy+sk*.5,zz),(ox+w,oy-sk*.5,zz),(ox+w,oy-s*1.15-sk*.5,zz+.012),(ox-w,oy-s*1.15+sk*.5,zz+.012)]; F+=[(b,b+2,b+1),(b,b+3,b+2),(b,b+1,b+2),(b,b+2,b+3)]
    V=np.array(V,float); N=np.tile(A(0,.25,.97),(len(V),1)); K.st('shide',(V,N,np.array(F)),'white','plas',ao=False)
def boxm(c,h,b):
    """a clean box with a small bevel, for flat boards"""
    c=np.array(c,float); h=np.array(h,float); V=[];N=[];F=[]
    def quad(a,b_,c_,d,n):
        i=len(V); V.extend([a,b_,c_,d]); N.extend([n]*4); q=np.cross(np.subtract(b_,a),np.subtract(c_,a))
        F.extend([(i,i+1,i+2),(i,i+2,i+3)] if np.dot(q,n)>0 else [(i,i+2,i+1),(i,i+3,i+2)])
    for ax in range(3):
        u,v=[(1,2),(2,0),(0,1)][ax]
        for s in(-1,1):
            n=np.zeros(3); n[ax]=s
            def pt(a_,b_,d=0):
                p=np.zeros(3); p[ax]=s*(h[ax]-d); p[u]=a_; p[v]=b_; return p
            U_,W_=h[u]-b,h[v]-b; quad(pt(-U_,-W_),pt(U_,-W_),pt(U_,W_),pt(-U_,W_),n)
        for su in(-1,1):
            for sv in(-1,1):
                n=np.zeros(3); n[u]=su*.7071; n[v]=sv*.7071; L=h[ax]-b
                def e(l,w):
                    p=np.zeros(3); p[ax]=l; p[u]=su*(h[u]-(b if w else 0)); p[v]=sv*(h[v]-(0 if w else b)); return p
                quad(e(-L,0),e(L,0),e(L,1),e(-L,1),n)
    return np.array(V)+c,np.array(N),np.array(F)
def torii(name='torii',W=1.45,H=2.9):
    K=K_(name); y0=lambda P:.12*(P[:,0]/W/1.5)**2; pil=[cyl((m*(W+.07),0,0),(m*(W-.06),H-.18,0),.155,.135,.03) for m in(-1,1)]
    bow=lambda f:(lambda P:f(P-np.stack([0*P[:,0],y0(P),0*P[:,0]],1)))
    K.a('pil',U(0,*pil),'red','redw',(-W-.4,-.02,-.3),(W+.4,H,.3),150,620)
    K.a('nuki',U(0,box((0,H-.72,0),(W+.42,.095,.062),.02),bow(box((0,H-.12,0),(W+.52,.088,.11),.02)),box((0,H-.42,0),(.09,.24,.058),.01)),'red','redw',(-W-.8,H-1,-.3),(W+.8,H+.4,.3),200,700)
    K.a('top',bow(lambda P:box((0,H+.05,0),(W+.74,.088,.185),.03)(P-np.stack([np.sign(P[:,0])*(P[:,1]-H)*.35,0*P[:,0],0*P[:,0]],1))),'blk','blk',(-W-1.1,H-.2,-.35),(W+1.1,H+.6,.35),200,420)
    K.a('foot',U(0,*[cyl((m*(W+.075),-.03,0),(m*(W+.07),.32,0),.20,.19,.02) for m in(-1,1)]),'blk','blk',(-W-.4,-.05,-.4),(W+.4,.4,.4),130,300)
    K.st('pl',boxm((0,H-.42,.085),(.20,.25,.028),.014),'gold','gold',ao=False)
    pf=box((0,H-.42,.10),(.17,.22,.026),.01); K.st('pb',boxm((0,H-.42,.10),(.165,.215,.026),.008),'#1d1a30','blk',ao=False)
    from atlas import CELL
    m,uv=patch(pf,0,H-.42,.155,.155,CELL['crestg'],8,1.,.006); K.raw('cr',m,'#ffffff','plain',.3,0,uv=uv,ao=False)
    yy=lambda x:H-1.02-.26*np.cos(x/(W-.1)*np.pi/2); rope_(K,[(x,yy(x),.06) for x in np.linspace(-W+.12,W-.12,9)],.085,turns=13,n=90)
    for x in(-.80,-.28,.28,.80): shide(K,x*W/1.45,yy(x)-.05,.10,.085,4,1 if x>0 else -1)
    for x in(-.54,0,.54): K.a('ts%d'%(x*10),U(.02,cyl((x,yy(x)-.02,.06),(x,yy(x)-.30,.07),.030,.066,.01),ell((x,yy(x)-.03,.06),.045)),'rope','rope',(x-.12,yy(x)-.4,-.1),(x+.12,yy(x)+.1,.2),40,130)
    return K
hexr=lambda r,y0,y1,k=.02:(lambda P:smax(np.max([np.abs(P[:,0]*np.cos(t)+P[:,2]*np.sin(t)) for t in(0,np.pi/3,2*np.pi/3)],0)-r,np.abs(P[:,1]-(y0+y1)/2)-(y1-y0)/2,k))
def toro(name='toro'):
    K=K_(name); roof=lambda P:(lambda r,y:smax(smax(y-(.22-.38*r+.55*r*r),-(y-.35*r*r*.6),.02),r-.40,.02))(np.max([np.abs(P[:,0]*np.cos(t)+P[:,2]*np.sin(t)) for t in(0,np.pi/3,2*np.pi/3)],0),P[:,1]-1.24)
    hole=U(0,*[box((0,1.08,0),(.5,.10,.10),.01,rot('y',a)) for a in(30,90,150)])
    K.a('st',U(.015,hexr(.36,0,.10),hexr(.28,.10,.20),cyl((0,.2,0),(0,.78,0),.125,.11,.02),cyl((0,.46,0),(0,.52,0),.15,None,.02),hexr(.30,.78,.88),Sub(hexr(.21,.88,1.27),hole),roof,ell((0,1.52,0),(.075,.085,.075)),cyl((0,1.42,0),(0,1.47,0),.10,None,.02)),mossy('stone',2,.8),'stone',(-.5,-.02,-.5),(.5,1.7,.5),130,1700)
    K.a('lt',hexr(.155,.92,1.22),'#ffcf74','lit',(-.2,.9,-.2),(.2,1.25,.2),30,60,emis=.55); return K
def chochin(name='chochin'):
    K=K_(name); K.a('post',U(.0,cyl((0,-.05,0),(0,2.25,0),.055,.045,.01),box((.26,2.08,0),(.38,.032,.032),.01),box((.12,1.93,0),(.18,.022,.022),.008,rot('z',45))),'wood2','wood',(-.2,-.05,-.2),(.8,2.3,.2),120,420)
    c=A(.5,1.62,0); prof=lambda y:.215*np.sqrt(np.maximum(1-(y/.36)**2*.72,0)); f=lambda P:(lambda y,r:smax((r-prof(y)-.006*np.cos(y*2*np.pi/.055))*.8,np.abs(y)-.27,.02))(P[:,1]-c[1],np.hypot(P[:,0]-c[0],P[:,2]))
    K.a('lan',f,'#ffeec4','lit',c-.35,c+.35,100,1400,emis=.16,aor=.12)
    K.a('cap',U(0,cyl(c+A(0,.25,0),c+A(0,.31,0),.125,None,.01),cyl(c-A(0,.31,0),c-A(0,.25,0),.125,None,.01),cyl(c+A(0,.31,0),c+A(0,.47,0),.012,None)),'blk','blk',c-.4,c+A(.4,.5,.4),60,220)
    K.st('t',sweep([c-A(0,.31,0),c-A(0,.40,0),c-A(-.02,.55,0)],.024,.024,7,seg=6,prof=(.5,1,1.2)),'red','rope')
    from atlas import CELL
    for sg in(1,): m,uv=patch(f,.5,1.62,.13,.13,CELL['markr'],9,1.,.010); K.raw('m',m,'#ffffff','glow',.1,.16,uv=uv,ao=False)
    return K
def lantern(name='lantern'):
    """a small paper lantern on a stick, held out in front. origin: the hand"""
    K=K_(name); K.a('st',cyl((0,-.02,-.10),(0,.36,.46),.016,.012,.004),'wood2','wood',(-.1,-.1,-.2),(.1,.5,.6),60,60)
    c=A(0,.16,.44); prof=lambda y:.120*np.sqrt(np.maximum(1-(y/.17)**2*.70,0)); f=lambda P:(lambda y,r:smax((r-prof(y)-.004*np.cos(y*2*np.pi/.040))*.8,np.abs(y)-.125,.012))(P[:,1]-c[1],np.hypot(P[:,0]-c[0],P[:,2]-c[2]))
    K.a('lan',f,'#ffe6b0','lit',c-.2,c+.2,70,700,emis=.24,aor=.1)
    K.a('cap',U(0,cyl(c+A(0,.115,0),c+A(0,.145,0),.068,None,.006),cyl(c-A(0,.145,0),c-A(0,.115,0),.068,None,.006),cyl(c+A(0,.145,0),c+A(0,.20,0),.007,None)),'red','redw',c-.2,c+.25,60,160); return K
def house(name,cells=4,door=1,roof='thatch',seed=0,noren='indigo',sign=False):
    """cells wide, 3 deep. origin: middle of the footprint; front wall faces +z"""
    K=K_(name); w=cells/2-.28; d=1.12; h=1.22; b=.22; dx=(door+.5)-cells/2; rng=np.random.default_rng(seed)
    K.a('found',box((0,.07,0),(w+.12,.15,d+.12),.05),'stone','stone',(-w-.3,-.1,-d-.3),(w+.3,.4,d+.3),80,200)
    K.a('wall',box((0,b+h/2,0),(w-.05,h/2,d-.05),0),'plas','plas',(-w-.1,b-.05,-d-.1),(w+.1,b+h+.1,d+.1),50,60)
    pw=.07; fr=[]; xs=sorted({-w,w,dx-.46,dx+.46}); xs=[x for x in xs if -w-.01<=x<=w+.01]
    for x in xs: fr.append(box((x,b+h/2,d),(pw,h/2+.05,pw),.012))
    for m in(-1,1): fr+=[box((m*w,b+h/2,z),(pw,h/2+.05,pw),.012) for z in(-d,0)]+[box((m*w,b+h*.55,0),(pw*.7,pw*.7,d),.01)]
    fr+=[box((0,b+.05,d),(w+.08,.06,pw*1.05),.01),box((0,b+h-.02,d),(w+.18,.075,pw*1.1),.01),box((0,b+h*.76,d),(w,.035,pw*.8),.008)]+[box((x,b+h-.02,0),(pw*1.1,.075,d+.16),.01) for x in(-w,w)]
    K.a('fr',U(0,*fr),lambda V,N:two('wood','wood2',.35+.5*noise3(np.floor(V*A(1.3,.0,1.3)+.5),1,3)),'wood',(-w-.3,-.02,-d-.3),(w+.3,b+h+.15,d+.3),190,900)
    K.a('ver',U(0,box((0,b-.02,d+.26),(w*.96,.035,.22),.01),*[cyl((x,0,d+.42),(x,b,d+.42),.04) for x in(-w*.88,0,w*.88)]),'wood','wood',(-w-.1,-.02,d-.1),(w+.1,b+.1,d+.6),120,260)
    pan=[]
    for a,c in((-w+.10,dx-.56),(dx+.56,w-.10)):
        n=max(1,round((c-a)/.95)) if c-a>.3 else 0
        for i in range(n): e=(c-a)/n; pan.append((a+e*(i+.5),e/2-.04))
    pc=[];lat=[]
    for cx,hw in pan:
        y0,hh=b+.40,h*.235; pc.append(box((cx,y0+hh,d-.02),(hw,hh,.02))); nn=max(2,round(hw*2/.20))
        for i in range(nn+1): lat.append(box((cx-hw+2*hw*i/nn,y0+hh,d+.012),(.013 if 0<i<nn else .03,hh,.016)))
        for j in range(4): lat.append(box((cx,y0+hh*2*j/3,d+.012),(hw+.03,.013 if 0<j<3 else .028,.018)))
        K.a('kb%d'%int(cx*100),box((cx,b+.22,d-.0),(hw+.02,.15,.015),.005),'wood','wood',(cx-hw-.1,b,d-.1),(cx+hw+.1,b+.5,d+.1),40,40)
    for m in(-1,1):
        pc.append(box((m*(w-.02),b+h*.5,-.52),(.03,h*.22,.30))); lat+=[box((m*(w+.01),b+h*.5,-.52-.30+.2*i),(.022,h*.22,.014)) for i in range(4)]+[box((m*(w+.01),b+h*.5+s*h*.22,-.52),(.03,.022,.34)) for s in(-1,0,1)]
    if lat: K.a('lat',U(0,*lat),'wood2','wood',(-w-.1,b,-d-.1),(w+.1,b+h,d+.1),230,1500)
    if pc: K.a('sho',U(0,*pc),'#fff6e0','lit',(-w-.1,b,-d-.1),(w+.1,b+h,d+.1),100,200,emis=.10)
    K.a('dark',box((dx,b+h*.37,d-.02),(.42,h*.38,.03)),lambda V,N:two('#3a2520','#6b4526',ss(.5,.1,np.abs(V[:,0]-dx))*.8*ss(b+.9,b,V[:,1])),'plain',(dx-.5,b-.05,d-.2),(dx+.5,b+h,d+.1),30,60,emis=.05)
    ov=.36; e=b+h+.02; pit=np.radians(43 if roof=='thatch' else 35); W2,D2=w+ov,d+.42; ry=e+np.tan(pit)*D2
    def solid(P,o=0):
        y=P[:,1]-e; s1=(np.abs(P[:,2])-D2)*np.sin(pit)+y*np.cos(pit); p2=np.radians(60); s2=(np.abs(P[:,0])-W2)*np.sin(p2)+y*np.cos(p2)
        if roof=='tile': s2=np.abs(P[:,0])-W2*.97
        return smax(s1-.07*(P[:,0]/W2)**2,s2,.20 if roof=='thatch' else .02)-o
    if roof=='thatch':
        TH=.26
        def rf(P): o=solid(P,.05); i=solid(P+A(0,TH*1.25,0)); d_=smax(o,-i,.05); d_=smax(d_,e-.10-P[:,1],.05); return d_+.012*(fbm(P*A(1,.4,1),7,2,4)-.5)*2
        rc=lambda V,N: two('thatch2','thatch',ss(-.35,.25,N[:,1]))*(.80+.40*fbm(V*A(1,.5,1),2.2,3,7))[:,None]
        rcm=lambda V,N: lerp(rc(V,N),srgb('#8f9048'),ss(.52,.74,fbm(V,2.6,3,seed+5))*ss(.2,.6,N[:,1])*.45)
        K.a('roof',rf,rcm,'thatch',(-W2-.2,e-.35,-D2-.2),(W2+.2,ry+.3,D2+.2),130,1900,aor=.35); rl=W2*.62
        K.a('ridge',cap((-rl,ry-.02,0),(rl,ry-.02,0),.17),lambda V,N:rc(V,N)*.9,'thatch',(-rl-.3,ry-.3,-.4),(rl+.3,ry+.3,.4),80,300); cr=[]
        for x in np.linspace(-rl*.85,rl*.85,4 if cells<5 else 6): cr+=[cap((x,ry-.22,-.26),(x,ry+.27,.10),.032),cap((x,ry-.22,.26),(x,ry+.27,-.10),.032)]
        cr.append(cap((-rl*1.02,ry+.155,0),(rl*1.02,ry+.155,0),.042)); K.a('chigi',U(0,*cr),'wood2','wood',(-rl-.2,ry-.4,-.4),(rl+.2,ry+.4,.4),140,520)
    else:
        # real rolled tiles: one swept ridge per row of tiles over a plain slab
        TH=.10; sl=lambda P:smax(solid(P,.0),-solid(P+A(0,TH*1.6,0)),.01)
        K.a('roof',lambda P:smax(sl(P),e-.08-P[:,1],.01),lambda V,N:two('tile','#26406e',.5+.5*(np.mod((D2-np.abs(V[:,2]))/np.cos(pit)/.24,1)>.86)),'tile',(-W2-.2,e-.25,-D2-.2),(W2+.2,ry+.2,D2+.2),110,300,aor=.3)
        nr=int(W2*2*.97/.215); ms=[]; cs=[]; L=D2/np.cos(pit); nt=int(L/.24)
        for sg in(1,-1):
            for i in range(nr+1):
                x=-W2*.95+W2*1.9*i/nr
                for t in range(nt+1):   # overlapping half-round tiles, each a little lower than the last
                    s0=min(L,L*(t+1)/(nt+1)+.02); s1=L*t/(nt+1); p0=A(x,e+s1*np.sin(pit)+.015+.028,sg*(D2-s1*np.cos(pit))); p1=A(x,e+s0*np.sin(pit)+.015+.002,sg*(D2-s0*np.cos(pit))); y=.07*(x/W2)**2/np.cos(pit); up=A(0,np.cos(pit),sg*np.sin(pit))
                    a=np.linspace(0,np.pi,6); V=[]; 
                    for q,r in((p0,.082),(p1,.070)): V.append(q+A(0,y,0)+np.outer(np.cos(a)*r,A(1,0,0))+np.outer(np.sin(a)*r*.75,up))
                    V.append(np.tile(p0+A(0,y,0),(1,1))); V=np.vstack(V); F=[]
                    for k in range(5): F+=[(k,6+k,k+1),(k+1,6+k,7+k)]
                    F+=[(12,k,k+1) for k in range(5)]; N=np.vstack([np.outer(np.cos(a),A(1,0,0))+np.outer(np.sin(a),up)]*2+[A(0,-.3,sg)[None]]); F=np.array(F)
                    fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); fl=(fn*N[F[:,0]]).sum(1)<0; F[fl]=F[fl][:,::-1]; ms.append((V,N,F)); cs.append(np.tile(srgb(P_['tile'])*rng.uniform(.82,1.16)*(1 if rng.random()>.10 else 1.25),(len(V),1)))
        m=join(ms); K.raw('tiles',m,np.vstack(cs),'tile',.5,aor=.10,am=.7)
        K.a('ridge',U(.01,box((0,ry-.02,0),(W2*.95,.09,.10),.03),cap((-W2*.97,ry+.09,0),(W2*.97,ry+.09,0),.075),*[ell((m*W2*.97,ry+.09,0),(.09,.19,.16)) for m in(-1,1)]),'tile','tile',(-W2-.2,ry-.3,-.4),(W2+.2,ry+.4,.4),120,520)
        K.a('gab',lambda P: np.maximum(np.maximum(np.abs(P[:,0])-(W2-.40),(np.abs(P[:,2])-D2)*np.sin(pit)+(P[:,1]-e)*np.cos(pit)+.20),e-.05-P[:,1]),'plas','plas',(-W2,e-.1,-d),(W2,ry,d),40,60)
    y=b+h*.76; K.a('rod',cap((dx-.46,y-.02,d+.10),(dx+.46,y-.02,d+.10),.018),'wood2','wood',(dx-.6,y-.1,d),(dx+.6,y+.1,d+.2),60,60)
    for i in range(3):
        x=dx-.29+.29*i; K.st('nor%d'%i,sweep([(x,y-.02,d+.10),(x+.01,y-.15,d+.125),(x-.005,y-.32,d+.105)],.138,.008,8,A(0,.0,1),seg=6),lambda V,N,y=y:two(noren,'#f4ead6',ss(.012,.006,np.abs(V[:,1]-(y-.27)))),'cloth')
    if sign: K.a('sgn',box((w-.45,b+h+.02,d+.30),(.30,.20,.03),.02),'wood','wood',(w-.9,b+h-.3,d+.2),(w,b+h+.3,d+.4),40,60)
    return K
def fence(name='fence'):
    K=K_(name); r=np.random.default_rng(3); a=[cyl((x,0,0),(x,.60+.05*r.random(),0),.046,.043,.012) for x in np.arange(-.45,.5,.1)]
    K.a('b',U(0,*a),lambda V,N:two('bamboo','thatch',.35+.5*noise3(np.floor(V*A(10,0,0)+.5),1,2)),'bamboo',(-.6,-.02,-.1),(.6,.75,.1),110,900,aor=.12)
    K.a('h',U(0,*[cap((-.5,y,z),(.5,y,z),.026) for y in(.2,.45) for z in(-.055,.055)]),'thatch','bamboo',(-.55,0,-.12),(.55,.6,.12),90,220,aor=.12)
    K.a('rp',U(0,*[torus((x,.45,0),.075,.016,(1,0,0)) for x in(-.3,0,.3)]),'#4a2f24','rope',(-.4,.3,-.12),(.4,.6,.12),90,200,aor=.1); return K
def rock(name,seed,r,tris=420):
    K=K_(name); g=np.random.default_rng(seed); r=A(*r); f=ell((0,r[1]*.45,0),r); cuts=[(norm(g.normal(size=3)*A(1,.7,1)),g.uniform(.66,.86)) for _ in range(9)]
    def s(P):
        d=f(P)
        for n,k in cuts: d=smax(d,((P-A(0,r[1]*.45,0))@n)-k*np.linalg.norm(r*n),.08)
        return d+.04*(fbm(P,1.5/r.max(),3,seed)-.5)*r.max()*1.6
    K.a('r',s,mossy('rock',seed,.9),'rock',(-r[0]*1.25,-.02,-r[2]*1.25),(r[0]*1.25,r[1]*1.7,r[2]*1.25),60,tris); return K
def shrine(name='shrine'):
    K=K_(name); K.a('base',U(.01,box((0,.10,0),(.44,.12,.40),.03),box((0,.26,0),(.36,.07,.32),.02)),mossy('stone',5,.7),'stone',(-.6,-.02,-.6),(.6,.5,.6),70,260)
    K.a('body',U(0,box((0,.62,-.03),(.26,.30,.20),.01),*[box((m*.27,.62,.18),(.028,.32,.028),.005) for m in(-1,1)]),'wood','wood',(-.4,.3,-.4),(.4,1,.4),80,300)
    K.a('dr',U(0,*[box((m*.115,.60,.175),(.10,.20,.012),.004) for m in(-1,1)]),'red','redw',(-.3,.3,.1),(.3,.9,.3),60,90)
    # a small copy of the houses' roof: rows of round tiles, a lift at the corners, a tiled ridge with gold ends
    pit=np.radians(37); e=.92; W2,D2=.54,.52; ry=e+np.tan(pit)*D2; lift=lambda x:.085*(np.abs(x)/W2)**2.4; rng=np.random.default_rng(3)
    sf=lambda P,o=0:(np.abs(P[:,2])-D2)*np.sin(pit)+(P[:,1]-e-lift(P[:,0])-o)*np.cos(pit)
    K.a('roof',lambda P:smax(smax(sf(P),-sf(P,-.09),.01),np.abs(P[:,0])-W2,.015),lambda V,N:two('tile','#26406e',.65+0*V[:,0]),'tile',(-.62,.72,-.60),(.62,1.5,.60),110,420,aor=.2)
    K.a('fas',U(0,*[cap((m*W2,e-.02+lift(W2),sg*D2),(m*W2,ry-.03+lift(W2),0),.030) for m in(-1,1) for sg in(-1,1)],*[box((0,e-.045,sg*(D2-.05)),(W2*.86,.022,.022),.004) for sg in(-1,1)]),'red','redw',(-.7,.8,-.65),(.7,1.55,.65),110,420)
    ms=[]; cs=[]; nr=8; nt=4; L=D2/np.cos(pit)
    for sg in(1,-1):
        for i in range(nr+1):
            x=(-1+2*i/nr)*W2*.93; r0=.060
            for t in range(nt+1):
                s0=min(L,L*(t+1)/(nt+1)+.02); s1=L*t/(nt+1); y=lift(x)
                p0=A(x,e+s1*np.sin(pit)+y+.028,sg*(D2-s1*np.cos(pit)+(.03 if t==0 else 0))); p1=A(x,e+s0*np.sin(pit)+y+.004,sg*(D2-s0*np.cos(pit))); up=A(0,np.cos(pit),sg*np.sin(pit)); a=np.linspace(0,np.pi,6)
                V=np.vstack([q+np.outer(np.cos(a)*r,A(1,0,0))+np.outer(np.sin(a)*r*.8,up) for q,r in((p0,r0),(p1,r0*.84))]+[p0[None]]); F=[]
                for k in range(5): F+=[(k,6+k,k+1),(k+1,6+k,7+k)]
                F+=[(12,k,k+1) for k in range(5)]; N=np.vstack([np.outer(np.cos(a),A(1,0,0))+np.outer(np.sin(a),up)]*2+[A(0,-.3,sg)[None]]); F=np.array(F)
                fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); fl=(fn*N[F[:,0]]).sum(1)<0; F[fl]=F[fl][:,::-1]; ms.append((V,N,F)); cs.append(np.tile(srgb(P_['tile'])*rng.uniform(.80,1.18),(len(V),1)))
    K.raw('tiles',join(ms),np.vstack(cs),'tile',.4,aor=.08,am=.7)
    K.a('ridge',U(.01,box((0,ry+.0,0),(W2*.95,.06,.055),.02),cap((-W2*.98,ry+.075,0),(W2*.98,ry+.075,0),.045)),'tile','tile',(-.7,ry-.2,-.2),(.7,ry+.25,.2),110,260)
    K.a('ri',U(.008,*[ell((m*W2*.99,ry+.07,0),(.05,.10,.085)) for m in(-1,1)],*[cap((m*.30,ry+.02,-.10),(m*.34,ry+.27,.075),.017) for m in(-1,1)],*[cap((m*.30,ry+.02,.10),(m*.34,ry+.27,-.075),.017) for m in(-1,1)]),'gold','gold',(-.7,ry-.2,-.25),(.7,ry+.4,.25),110,420)
    rope_(K,[(x,.90-.09*np.cos(x/.3*1.57),.27) for x in np.linspace(-.29,.29,7)],.042,turns=6,n=36)
    for x in(-.14,.14): shide(K,x,.80,.30,.046,4,1 if x>0 else -1)
    K.a('bell',U(.005,ell((0,.74,.30),(.05,.052,.05)),torus((0,.735,.30),.050,.008)),'gold','gold',(-.1,.6,.2),(.1,.85,.4),40,160); K.a('box',U(0,box((0,.42,.40),(.17,.075,.075),.01),*[box((x,.50,.40),(.012,.012,.08),.002) for x in(-.12,-.06,0,.06,.12)]),'wood2','wood',(-.3,.3,.3),(.3,.6,.5),60,200); return K
def signp(name='sign'):
    K=K_(name); K.a('p',U(0,cyl((-.28,0,0),(-.28,.86,0),.040,None,.01),cyl((.28,0,0),(.28,.86,0),.040,None,.01)),'wood2','wood',(-.5,-.02,-.1),(.5,1,.1),60,160)
    K.a('b',box((0,.60,.045),(.40,.21,.028),.015),lambda V,N:two('#d8ab6c','#c08f50',noise3(V*A(0,9,0),1,4)),'wood',(-.5,.3,-.1),(.5,.9,.2),50,90); p=np.radians(28)
    K.a('r',lambda P:smax(smax((np.abs(P[:,2]-.03)-.17)*np.sin(p)+(P[:,1]-.90)*np.cos(p),-((np.abs(P[:,2]-.03)-.17)*np.sin(p)+(P[:,1]-.85)*np.cos(p)),.01),np.abs(P[:,0])-.48,.01),'thatch','thatch',(-.6,.7,-.3),(.6,1.1,.3),70,120)
    ms=[sweep([(x,.72,.078),(x+.005,.60,.080),(x-.003,.50,.078)],.014,.003,6,(0,0,1),seg=4,prof=(.8,1,.4)) for x in(-.22,-.10,.02,.14,.25)]; K.st('ink',join(ms),'#4a3226','plain',ao=False); return K
def den():
    """a snug hollow under a mossy mound: a round dark doorway with roots curling round it, a few stones, a mushroom"""
    K=K_('den'); hole=lambda P:np.maximum(np.hypot(P[:,0]*1.0,(P[:,1]-.21)*1.02)-.235,.02-P[:,2])
    lump=lambda P:smax(U(.12,ell((0,.17,-.06),(.50,.46,.42)),ell((-.27,.10,.04),(.26,.26,.28)),ell((.28,.08,.02),(.24,.24,.29)))(P)+.035*(fbm(P,4.2,2,3)-.5),-P[:,1]-.02,.02)
    earth=lambda V,N:two('#7a5a3c','#4a3323',ss(.45,.05,V[:,1])*.6+.4*noise3(V,9,2))
    top=mossy('#7a5a3c',2,1.,.30,.48,2.6)
    def col(V,N):
        c=top(V,N); r=np.hypot(V[:,0],V[:,1]-.21); return lerp(c,srgb('#1d1420'),ss(.265,.205,r)*(V[:,2]>.0))
    K.a('m',Sub(lump,hole,.03),col,'plain',(-.62,-.04,-.56),(.62,.74,.46),130,1500,gloss=.06)
    ar=[(.262*np.cos(t),.21+.255*np.sin(t),.37-.05*np.sin(t)) for t in np.linspace(-.25,np.pi+.25,9)]
    rope=lambda pts,r0,r1,nm,c='#8a5f3b':K.st(nm,sweep(spline(pts,40),r0,r1,40),c,'bark')
    rope(ar,.050,.038,'r0')
    rope([(-.60,.02,.20),(-.42,.20,.30),(-.27,.38,.34),(-.05,.50,.33),(.14,.55,.25)],.040,.018,'r1','#7b5333')
    rope([(.58,.02,.22),(.45,.12,.33),(.30,.24,.375),(.24,.40,.35),(.33,.53,.22)],.036,.014,'r2','#95683f')
    rope([(-.30,.0,.46),(-.24,.09,.41),(-.262,.20,.39)],.034,.028,'r3','#7b5333')
    K.a('s',U(.01,ell((-.36,.02,.40),(.10,.07,.09)),ell((.37,.02,.42),(.12,.08,.10)),ell((.50,.02,.32),(.07,.05,.07))),mossy('stone',5,.7),'stone',(-.6,-.03,.2),(.7,.14,.6),110,420)
    K.a('ms',U(.01,cyl((.44,.18,.16),(.46,.33,.18),.026,.020,.01),cyl((.36,.30,.10),(.36,.42,.11),.022,.016,.01)),'#f6ecd6','plas',(.3,.1,0),(.6,.5,.3),90,160)
    cap=lambda c,r:(lambda P:smax(ell(c,(r,r*.78,r))(P),c[1]-.008-P[:,1],.012))
    K.a('mc',U(0,cap((.46,.33,.18),.085),cap((.36,.42,.11),.062)),lambda V,N:lerp(srgb('#d8452b'),srgb('#fff3df'),(noise3(V,17,3)>.68).astype(float)),'plain',(.25,.2,0),(.65,.6,.35),110,420,gloss=.4)
    for i,(x,yy,z) in enumerate([(-.33,.40,.22),(-.16,.60,.05),(.05,.62,.10)]):
        K.a('f%d'%i,U(.004,*[ell((x+.030*np.cos(a),yy+.028*np.sin(a),z+.03),(.021,.021,.012)) for a in np.arange(5)*2*np.pi/5]),'#ffffff','plas',(x-.08,yy-.08,z-.04),(x+.08,yy+.08,z+.1),60,90); K.st('c%d'%i,sweep(A((x,yy,z+.036),(x,yy,z+.052)),.013,.006,3),'gold','plain')
    return K
def chest(name,opened=False):
    """a proper treasure chest: planked wood, a round lid, broad gold bands with rivets, corner caps, a big lock"""
    K=K_(name); w,d,h=.40,.27,.31; G='#dc9a2c'; W1,W2=('#a8602c','#7c4120')
    pl=lambda q,n:np.abs(((q*n+.5)%1)-.5)     # distance from the seam between two planks
    side=lambda P:np.where(np.abs(P[:,2])>d-.03,pl((P[:,1]-.02)/h,3),np.where(np.abs(P[:,0])>w-.03,pl((P[:,1]-.02)/h,3),.5))
    wc=lambda V,N:lerp(two(W1,W2,noise3(np.floor((V[:,1]-.02)/h*3)[:,None]*A(0,1,0)+V*A(.8,0,.8),2.3,4)),srgb('#4a2413'),.85*ss(.07,.02,side(V)))
    bb=lambda P:box((0,h/2+.02,0),(w,h/2,d),.03)(P)+.010*ss(.08,.0,side(P))*(P[:,1]<h)
    if opened: b0=bb; bb=Sub(b0,box((0,h,0),(w-.05,h-.07,d-.05),.01),.008); wc0=wc; wc=lambda V,N:lerp(wc0(V,N),srgb('#a82229'),((np.abs(V[:,0])<w-.040)&(np.abs(V[:,2])<d-.040)).astype(float))
    K.a('b',bb,wc,'wood',(-.6,-.03,-.45),(.6,.5,.45),110,900,gloss=.3)
    R=rot('x',-74) if opened else np.eye(3); o=A(0,h+.022,-d); T=lambda f:Xf(f,o,R); ky=.92
    arch=lambda r,x:(lambda P:smax(np.hypot(P[:,1]/ky,P[:,2]-d)-r,np.abs(P[:,0])-x,.022)*.9)
    ang=lambda P:np.arctan2(P[:,2]-d,P[:,1]/ky)/np.pi; lc=lambda V:(V-o)@R
    lid=lambda P:smax(arch(d,w)(P)+.010*ss(.10,.0,pl(ang(P),5))*(np.hypot(P[:,1]/ky,P[:,2]-d)>d-.03),-P[:,1],.012)
    if opened: lid=Sub(lid,lambda P:arch(d-.045,w-.045)(P),.01)
    lo,hi=((-.6,.15,-.95),(.6,1.15,.45)) if opened else ((-.6,.2,-.45),(.6,.75,.45))
    def ld(V,N):
        q=lc(V); s=np.floor(ang(q)*5+.5); c=lerp(two('#b86c33','#8c4c25',noise3(np.stack([q[:,0]*1.8,s*3.7,0*s],1),1.7,4)),srgb('#4a2413'),.85*ss(.09,.03,pl(ang(q),5)));
        return lerp(c,srgb('#b3262c'),((np.hypot(q[:,1]/ky,q[:,2]-d)<d-.030)&(np.abs(q[:,0])<w-.03)).astype(float)*opened)
    K.a('l',T(lid),ld,'wood',lo,hi,120,1300,gloss=.3)
    # gold: bands over lid and body, rims, corner caps
    B=(-.205,.205); g=[box((x,h/2+.02,0),(.042,h/2+.004,d+.016),.010) for x in B]+[box((0,.045,0),(w+.014,.030,d+.014),.010),box((0,h-.005,0),(w+.016,.026,d+.016),.010)]
    g+=[box((m*(w-.018),h/2+.02,q*(d-.018)),(.040,h/2+.004,.040),.012) for m in(-1,1) for q in(-1,1)]
    K.a('m',Sub(U(0,*g),box((0,h/2+.06,0),(w-.03,h/2+.05,d-.03),0),.004),G,'gold',(-.6,-.03,-.45),(.6,.5,.45),130,1500,aor=.12)
    gl=[(lambda P,x=x:np.maximum(arch(d+.018,9)(P),np.abs(P[:,0]-x)-.042)) for x in B]+[(lambda P,m=m:np.maximum(arch(d+.016,9)(P),np.abs(P[:,0]-m*(w-.012))-.030)) for m in(-1,1)]+[lambda P:np.maximum(arch(d+.016,w+.016)(P),np.abs(P[:,1]-.024)-.024)]
    gu=Sub(U(0,*gl),arch(d-.020,w-.05),.004); K.a('m2',T(lambda P:np.maximum(gu(P),-P[:,1])),G,'gold',lo,hi,130,1700,aor=.12)
    rv=[(x,y,d+.018) for x in B for y in(.10,.17,.24)]+[(m*(w-.02),y,d+.020) for m in(-1,1) for y in(.10,.24)]; K.a('rv',U(0,*[ell(p,(.013,.013,.010)) for p in rv]),'#ffd873','gold',(-.6,0,.2),(.6,.4,.4),110,620,aor=.05)
    rl=[(x,np.cos(t)*(d+.018)*ky,d+np.sin(t)*(d+.018)) for x in B for t in(-1.05,-.35,.35,1.05)]; K.a('rl',T(U(0,*[ell(p,.013) for p in rl])),'#ffd873','gold',lo,hi,120,620,aor=.05)
    for m in(-1,1): K.a('hd%d'%m,U(.004,torus((m*(w+.030),h*.52,0),.052,.012,A(1,0,.0)),box((m*(w+.012),h*.52+.052,0),(.018,.018,.030),.006)),G,'gold',(m*(w+.03)-.06,.05,-.1),(m*(w+.03)+.06,.36,.1),44,300)
    # the lock: a round shield with a keyhole, and the hasp on the lid
    y=h-.045; sh=U(.02,cyl((0,y,d+.010),(0,y,d+.046),.082,.076,.010),box((0,y+.045,d+.026),(.060,.045,.016),.010)); K.a('lk',U(0,sh,torus((0,y,d+.046),.066,.008,A(0,0,1))),'#f0b43e','gold',(-.13,y-.12,d-.03),(.13,y+.12,d+.09),60,640,gloss=.7,aor=.08)
    K.a('kh',U(0,cyl((0,y+.012,d+.02),(0,y+.012,d+.052),.022,None,.002),box((0,y-.022,d+.036),(.010,.030,.016),.002)),'#2a1410','plain',(-.05,y-.08,d-.01),(.05,y+.06,d+.08),36,160,ao=False)
    if not opened: K.a('hs',box((0,h+.050,d+.016),(.034,.050,.022),.010),'#f0b43e','gold',(-.08,h-.03,d-.05),(.08,h+.13,d+.08),36,120,gloss=.7)
    return K
def bridge(name='bridge'):
    """one cell long, two cells wide, running along z; deck slightly raised"""
    K=K_(name); K.a('deck',lambda P:smax(np.abs(P[:,1]-.13)-.05+.012*(np.abs(np.mod(P[:,2]/.20+.5,1)-.5)>.43),smax(np.abs(P[:,0])-1.02,np.abs(P[:,2])-.5,.005),.01)*.7,lambda V,N:two('wood','wood2',.6*noise3(np.floor(V/.20+A(0,0,.5))*A(0,0,1),1,6)),'wood',(-1.15,0,-.55),(1.15,.3,.55),110,320)
    rl=[]
    for m in(-1,1): rl+=[box((m*1.02,.62,0),(.045,.045,.5),.0),box((m*1.02,.40,0),(.026,.026,.5),.0),box((m*1.02,.08,0),(.07,.10,.5),0),cyl((m*1.02,0,0),(m*1.02,.74,0),.062,None,.01)]
    K.a('rail',U(0,*rl),'red','redw',(-1.2,-.1,-.501),(1.2,.9,.501),150,700,aor=.15); K.a('cap',U(0,*[U(.02,ell((m*1.02,.82,0),(.065,.09,.065)),cyl((m*1.02,.71,0),(m*1.02,.75,0),.08,None,.01)) for m in(-1,1)]),'gold','gold',(-1.2,.6,-.2),(1.2,1,.2),130,360); return K
def step(name='step'):
    K=K_(name); K.a('s',lambda P:smax(np.hypot(P[:,0]*1.05,P[:,2]*1.15)-.40+.05*(fbm(P*A(1,0,1),4,2,3)-.5)*2,np.abs(P[:,1]-.02)-.09,.05),mossy('stone',8,.5),'stone',(-.5,-.02,-.5),(.5,.2,.5),50,200); return K
def slab(name='slab'):
    K=K_(name); r=np.random.default_rng(4); 
    fs=[box((x+.0,.0,z),(sx/2-.018,.045,sz/2-.018),.018) for x,z,sx,sz in((-.30,-.25,.40,.5),(.20,-.25,.60,.5),(-.17,.25,.66,.5),(.33,.25,.34,.5))]; K.a('s',U(0,*fs),lambda V,N:two('stone','#c9c2b4',noise3(np.floor(V*A(3,0,2)),1,3)),'stone',(-.6,-.01,-.6),(.6,.1,.6),80,360); return K
def bench(name='bench'):
    K=K_(name); K.a('b',U(0,box((0,.28,0),(.62,.03,.20),.01),*[box((m*.48,.13,z),(.035,.14,.035),.005) for m in(-1,1) for z in(-.13,.13)]),'wood','wood',(-.8,-.02,-.3),(.8,.4,.3),90,240); K.a('c',box((0,.318,0),(.44,.014,.17),.01),'red','cloth',(-.6,.25,-.3),(.6,.4,.3),60,60); return K
def barrel(name='barrel'):
    K=K_(name); K.a('b',lambda P:smax(np.hypot(P[:,0],P[:,2])-.23-.035*np.cos((P[:,1]-.27)/.27*1.4)+.006*(np.abs(np.mod(np.arctan2(P[:,2],P[:,0])/(2*np.pi)*14,1)-.5)>.44),np.abs(P[:,1]-.27)-.27,.02),'#c08b50','wood',(-.35,-.02,-.35),(.35,.6,.35),80,420); K.a('h',U(0,*[torus((0,y,0),r,.018) for y,r in((.10,.243),(.44,.243))]),'#5a4030','rope',(-.35,0,-.35),(.35,.6,.35),80,240); return K
def koi(name='flag'):
    K=K_(name); K.a('p',cyl((0,0,0),(0,2.5,0),.032,.025,.005),'wood2','wood',(-.1,-.02,-.1),(.1,2.6,.1),70,60)
    K.a('t',box((.20,2.40,0),(.22,.018,.018),.004),'wood2','wood',(-.1,2.3,-.1),(.5,2.5,.1),40,40)
    from atlas import CELL
    n=10; V=[];F=[];uv=[]; ce=CELL['crestw']
    for i in range(n):
        y=2.36-1.5*i/(n-1)
        for x in(.03,.39): V.append((x,y,.0)); uv.append(((ce[0]+ce[2]*(.1 if x<.1 else .9))/AT[0],(ce[1]+ce[3]*np.clip((i/(n-1)-.15)/.32,.02,.98))/AT[1]))
    for i in range(n-1): a=2*i; F+=[(a,a+2,a+1),(a+1,a+2,a+3),(a,a+1,a+2),(a+1,a+3,a+2)]
    V=np.array(V,float); K.raw('f',(V,np.tile(A(0,.2,.98),(len(V),1)),np.array(F)),'#ffffff','cloth',.1,uv=np.array(uv),ao=False,wind=lambda V:np.clip((2.36-V[:,1])/1.5*.4+(V[:,0]-.03)*.6,0,1)); return K
# ---- indoors
def shelf(name='shelf'):
    K=K_(name); K.a('w',U(0,*[box((m*.46,.70,0),(.03,.72,.17),.005) for m in(-1,1)],*[box((0,y,0),(.46,.022,.17),.004) for y in(.12,.50,.88,1.26,1.40)],box((0,.7,-.15),(.46,.7,.015))),'wood','wood',(-.6,-.02,-.25),(.6,1.5,.25),100,420)
    g=np.random.default_rng(2); jr=[]
    for y in(.142,.522,.902):
        for i,x in enumerate((-.32,-.12,.09,.31)):
            c=['#d8452b','#3f6fae','#e8d2a0','#6d9a4a','#8a5a9a','#e0a63a'][g.integers(0,6)]; k=g.integers(0,3); hh=g.uniform(.07,.11)
            f=U(.01,ell((x,y+hh,.02),(.075,hh,.075)),cyl((x,y+hh*1.7,.02),(x,y+hh*2.1,.02),.045,None,.008)) if k<2 else box((x,y+.07,.02),(.075,.07,.10),.015); K.a('j%d%d'%(i,int(y*10)),f,c,'plain',(x-.1,y-.02,-.12),(x+.1,y+.28,.15),30,110,gloss=.45,aor=.12)
    return K
def scroll(name='scroll'):
    K=K_(name); K.a('b',box((0,1.0,0),(.20,.46,.008)),'#b8452f','cloth',(-.3,.4,-.1),(.3,1.6,.1),40,40); pf=box((0,1.0,.006),(.155,.38,.008)); K.a('p',pf,'#fbf3df','plas',(-.3,.4,-.1),(.3,1.6,.1),40,40)
    K.a('r',U(0,cap((-.235,.53,.01),(.235,.53,.01),.024),cap((-.235,1.47,.01),(.235,1.47,.01),.020)),'wood2','wood',(-.3,.4,-.1),(.3,1.6,.1),70,140)
    from atlas import CELL
    m,uv=patch(pf,0,1.0,.15,.20,CELL['kizuna'],6,.3,.003); K.raw('k',m,'#ffffff','plain',.05,uv=uv,ao=False); return K
def counter(name='counter'):
    K=K_(name); K.a('c',U(0,box((0,.36,0),(.5,.36,.24),.0)),lambda V,N:two('wood','wood2',.7*(np.abs(np.mod(V[:,0]/.166+.5,1)-.5)>.44)),'wood',(-.501,-.02,-.35),(.501,.8,.35),80,200); K.a('t',box((0,.75,0),(.5,.035,.30),.0),'#cf9a58','wood',(-.501,.6,-.4),(.501,.9,.4),50,60); return K
def pillar(name='pillar'):
    K=K_(name); K.a('p',U(.01,cyl((0,0,0),(0,2.0,0),.13,None,.01)),'red','redw',(-.3,-.02,-.3),(.3,2.1,.3),70,160); K.a('b',U(.01,cyl((0,-.02,0),(0,.14,0),.20,.18,.02),cyl((0,1.84,0),(0,2.02,0),.18,.20,.02)),'blk','blk',(-.3,-.03,-.3),(.3,2.1,.3),70,220); return K
def lampstand(name='andon'):
    K=K_(name); K.a('l',box((0,.42,0),(.115,.22,.115),.01),'#ffe9b4','lit',(-.2,.1,-.2),(.2,.8,.2),40,60,emis=.45); fr=[box((x*.125,.40,z*.125),(.014,.36,.014),.003) for x in(-1,1) for z in(-1,1)]+[box((0,y,s*.125),(.13,.014,.014),.003) for y in(.19,.65) for s in(-1,1)]+[box((s*.125,y,0),(.014,.014,.13),.003) for y in(.19,.65) for s in(-1,1)]; K.a('f',U(0,*fr),'#5a3526','wood',(-.2,-.02,-.2),(.2,.8,.2),90,400); return K
def bucket(name='bucket'):
    K=K_(name); K.a('b',Sub(cyl((0,0,0),(0,.24,0),.15,.18,.01),cyl((0,.05,0),(0,.3,0),.13,.16)),'#d3a064','wood',(-.3,-.02,-.3),(.3,.4,.3),60,300); K.a('h',torus((0,.16,0),.172,.012),'#7a5030','rope',(-.3,0,-.3),(.3,.4,.3),60,120); return K
def cushion(name='cushion'):
    K=K_(name); K.a('c',lambda P:box((0,.05,0),(.27,.05,.27),.045)(P)+.0,'#c8402c','cloth',(-.35,-.01,-.35),(.35,.15,.35),50,160); return K
def bramble(name='bramble'):
    K=K_(name); g=np.random.default_rng(9); ms=[]
    for i in range(13):
        a=g.uniform(0,6.28); r=g.uniform(.15,.45); p0=A(np.cos(a)*r,0,np.sin(a)*r); b=a+g.uniform(1.8,4.2); p2=A(np.cos(b)*.45,0,np.sin(b)*.45); m=(p0+p2)/2+A(g.uniform(-.1,.1),g.uniform(.45,.85),g.uniform(-.1,.1)); pts=[p0,p0*.6+m*.4+A(0,.1,0),m,p2*.6+m*.4+A(0,.1,0),p2]; ms.append(sweep(pts,.036,.036,14,seg=5,prof=(1.2,1,.8,.9,.5)))
        q=spline(pts,12)
        for k in range(1,11):
            v=norm(g.normal(size=3)+A(0,.3,0)); ms.append(sweep([q[k],q[k]+v*.05,q[k]+v*.11],.018,.018,3,seg=4,prof=(1,.6,.05),smooth=False))
    K.st('v',join(ms),lambda V,N:two('#5a3a4a','#8a5560',ss(.2,.8,V[:,1])),'bark',aor=.2); lv=[]
    for i in range(46): c=A(g.uniform(-.46,.46),g.uniform(.08,.72),g.uniform(-.46,.46)); d=norm(g.normal(size=3)+A(0,.4,.2)); s=norm(np.cross(d,g.normal(size=3))); n=np.cross(s,d); l=.13; V=np.array([c-d*l,c+s*l*.5+n*.02,c+d*l,c-s*l*.5+n*.02]); lv.append((V,np.tile(norm(n+A(0,.6,.3)),(4,1)),np.array([(0,1,2),(0,2,3),(0,2,1),(0,3,2)])))
    K.st('l',join(lv),lambda V,N:two('#3f7a3a','#7fae45',noise3(np.floor(V*7),1,3)),'cloth',ao=False,wind=.25); bs=[(c:=A(g.uniform(-.4,.4),g.uniform(.3,.75),g.uniform(-.4,.4)),ell(c,.045))[1] for _ in range(7)]; K.a('be',U(0,*bs),'#c02a4a','plain',(-.5,.2,-.5),(.5,.9,.5),70,220,gloss=.6); return K
def wagasa(name='wagasa_r',main='#c92f2a',ring='#fbf1dc',core='#8e1f22',edge='#8e1f22'):
    """a paper umbrella. origin: the hand; it stands along +y"""
    K=K_(name); H=.98; R=.74; n=22; m=n*2; prof=[(.035,.0),(.09,-.012),(.24,-.050),(.38,-.095),(.40,-.102),(.54,-.150),(.56,-.157),(.70,-.215),(.735,-.232)]
    def skin(off,flip):
        V=[];C=[]
        for r,y in prof:
            for k in range(m): a=k*2*np.pi/m; dip=(k%2)*.020*(r/R)**1.3; q=r*(1-(k%2)*.035*(r/R)); V.append((np.cos(a)*q,H+y-dip-off,np.sin(a)*q))
        F=[]
        for i in range(len(prof)-1):
            for k in range(m): a=i*m+k; b=i*m+(k+1)%m; c=a+m; d=b+m; F+=[(a,c,b),(b,c,d)] if flip else [(a,b,c),(b,d,c)]
        V=np.array(V,float); F=np.array(F); fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); s=np.sign(fn[:,1].mean())
        if (s>0)==flip: F=F[:,::-1]; fn=-fn
        N=np.zeros_like(V); [np.add.at(N,F[:,j],fn) for j in range(3)]; N/=np.linalg.norm(N,axis=1,keepdims=True); return V,N,F
    def col(k): 
        def f(V,N):
            r=np.hypot(V[:,0],V[:,2]); c=np.tile(srgb(main),(len(V),1)); c[(r>.355)&(r<.548)]=srgb(ring); c[r<.12]=srgb(core); c[r>.715]=srgb(edge); a=np.arctan2(V[:,2],V[:,0])*n/(2*np.pi); return c*(k*(1.0-.16*(np.abs(a-np.round(a))>.25)))[:,None]
        return f
    K.st('top',skin(0,False),col(1.0),'cloth',ao=False,gloss=.34); K.st('in',skin(.014,True),col(.74),'cloth',ao=False)
    ribs=[]
    for k in range(n):
        a=k*2*np.pi/n; d=A(np.cos(a),0,np.sin(a)); ribs.append(sweep([d*r+A(0,H+y-.024,0) for r,y in(prof[1],prof[4],prof[8])],.008,.007,3,seg=3,smooth=False)); ribs.append(sweep([A(0,H-.34,0)+d*.03,d*.40+A(0,H-.118,0)],.006,.006,2,seg=3,smooth=False))
    K.st('ribs',join(ribs),'#d8b36a','bamboo',ao=False); K.a('st',U(.0,cyl((0,-.16,0),(0,H-.02,0),.016,None,.003),cyl((0,H-.38,0),(0,H-.31,0),.034,None,.006)),'#9a6a3c','wood',(-.1,-.25,-.1),(.1,H,.1),80,90)
    K.a('cap',U(.0,cyl((0,H-.012,0),(0,H+.03,0),.055,.03,.008),cyl((0,H,0),(0,H+.075,0),.013,None,.003),cyl((0,-.18,0),(0,-.08,0),.022,None,.005)),'#2b2836','blk',(-.12,-.25,-.12),(.12,H+.2,.12),110,160); return K
R={'torii':torii,'den':lambda n:den(),'wagasa_r':wagasa,'wagasa_b':lambda n:wagasa(n,'#2f56a8','#fbf1dc','#1d2f66','#1d2f66'),'wagasa_y':lambda n:wagasa(n,'#e9b53c','#fff6df','#a8542a','#a8542a'),'wagasa_v':lambda n:wagasa(n,'#7d5aa6','#fbeef2','#4a3170','#4a3170'),'toro':toro,'chochin':chochin,'lantern':lantern,'fence':fence,'shrine':shrine,'sign':signp,'chest':lambda n:chest(n),'chest_open':lambda n:chest(n,True),'bridge':bridge,'step':step,'slab':slab,'bench':bench,'barrel':barrel,'flag':koi,'bramble':bramble,
 'rock1':lambda n:rock(n,3,(.20,.16,.18),220),'rock2':lambda n:rock(n,8,(.30,.22,.26),280),'boulder':lambda n:rock(n,5,(.52,.52,.48),520),
 'pillar':pillar,'andon':lampstand,'bucket':bucket,'cushion':cushion}
for rf in('thatch','tile'):
    for c,dr in((4,1),(4,2),(5,2),(6,3)): R['house_%s%d%d'%(rf[:2],c,dr)]=lambda n,c=c,dr=dr,rf=rf:house(n,c,dr,rf,seed=c*7+dr,noren='indigo' if rf=='thatch' or c==6 else 'red',sign=c==5)
if __name__=='__main__':
    for n in(sys.argv[1:] or R): R[n](n).save()
