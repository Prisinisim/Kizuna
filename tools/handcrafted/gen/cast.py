"""The townspeople: one body and head builder, each person dressed, coiffed and expressed differently."""
import os; os.environ.setdefault('Q','.45')
import kit, chibi, body as B
from kit import *
from chibi import *
from body import *
_sw,_cl=B.sweep,B.clump
B.sweep=lambda P,w,t,n=40,*a,**k:_sw(P,w,t,max(3,int(n*.6)) if k.get('smooth',True) else n,*a,**{**k,'seg':max(5,int(k.get('seg',8)*.75))})
B.clump=lambda *a,n=16,m=10,**k:_cl(*a,n=max(7,int(n*.6)),m=max(6,int(m*.7)),**k)
_lk=chibi.locks
def locks(M,h,it,hair,**k): k['n']=k.get('n',10) if k.get('n',10)<11 else 11; k.setdefault('m',7); return _lk(M,h,it,hair,**k)
chibi.locks=locks
def swp(P,w,t,n=14,**k): return _sw(P,w,t,n,**k)
GREY='#e9e6ec'; BLK='#2b2632'; BRN='#54352a'
FT=9500
def hd_(M,**k): return head(M,HD0,k.pop('hu',.30),**{**dict(tris=FT,res=130),**k})
def bangs(of,rows,w0=.19):
    I=[]
    for x0,x1,y1,w,o in rows: I.append(([A(x0,1.01-.2*abs(x0),.06),onto(of,x0*.5+x1*.5,.74-.10*abs(x1),.05+o*.3),onto(of,x1*.98,.42+y1*.25,.075+o*.5),onto(of,x1*1.02+.05*np.sign(x1),y1,.03+o*.2)],w,.085,None,(.35,.85,1.1,1.05,.70,.03)))
    return I
def sides(ln=-.62,w=.17,back=True,x=1.):
    I=[]
    for m in(-1,1):
        I.append(([A(m*.62,.80,.30),A(m*1.0*x,.34,.40),A(m*1.04*x,-.18*(-ln/.62)**.5,.36),A(m*.96*x,ln,.42),A(m*.84*x,ln-.34,.50)],w,.09,norm(A(m,0,.55)),(.45,.9,1.1,1.05,.7,.03)))
        if back: I.append(([A(m*.74,.66,.04),A(m*1.10,.16,.10),A(m*1.12,-.30,.04),A(m*1.0,ln-.15,.10)],w*1.2,.09,norm(A(m,0,.1)),(.5,.95,1.1,.9,.03)))
    return I
def nape(ln=.75,n=6,w=.24): return [([A(a*.72,.10,-.98+.32*abs(a)),A(a*.92,-.36*ln/.75,-1.04+.36*abs(a)),A(a*.84,-ln-.09*(i%2),-.90+.30*abs(a))],w,.09,norm(A(a*.8,0,-1)),(.7,1.05,1.05,.7,.03)) for i,a in enumerate(np.linspace(-1,1,n))]
ROW=[(-.03,-.12,.20,.17,.07),(-.10,-.31,.27,.20,.10),(-.20,-.52,.17,.20,.09),(-.32,-.74,-.06,.18,.07),(.03,.05,.27,.13,.09),(.10,.22,.19,.19,.11),(.20,.46,.26,.20,.09),(.30,.68,.02,.19,.08),(.36,.86,-.14,.15,.05)]
SPIKE=[(-.02,-.05,.02,.20,.12),(-.12,-.30,.10,.21,.13),(-.24,-.56,-.02,.20,.11),(-.34,-.80,-.10,.17,.08),(.06,.14,.24,.17,.10),(.16,.36,.12,.21,.13),(.26,.60,.20,.19,.10),(.36,.84,-.04,.17,.07)]
SWEEP=[(.30,.02,.34,.20,.10),(.30,-.24,.24,.22,.12),(.30,-.48,.12,.22,.12),(.28,-.70,-.06,.20,.09),(.34,.32,.40,.17,.08),(.36,.60,.30,.18,.08),(.40,.84,.0,.17,.06)]
PART=[(-.02,-.30,.42,.22,.10),(-.04,-.58,.22,.22,.10),(-.08,-.82,-.10,.18,.07),(.02,.30,.42,.22,.10),(.04,.58,.22,.22,.10),(.08,.82,-.10,.18,.07)]
BOWL=[(x*.5,x,.16-.12*abs(x)**2,.21,.09) for x in np.linspace(-.82,.82,8)]
def bun(M,h,hair,c=(0,1.02,-.42),r=.34,pin='#d8362e',two=False,j='head',flower=True):
    G=h['G']; cs=[A(*c)] if not two else [A(-.52,.92,-.30),A(.52,.92,-.30)]
    for k in cs:
        q=lambda P,k=k:(lambda d:np.linalg.norm(d*A(1,1.12,1),axis=1)-r-.022*np.sin(np.arctan2(d[:,1],d[:,0])*2+np.linalg.norm(d[:,:2],axis=1)*22))(P-k-A(0,.12,0))
        M.add('bun',h['W'](q),hcol(h['L'],hair),'hair',G(k-.5),G(k+.62),54,900,gloss=.45,j=j,uv=lambda V,k=k:(lambda d:np.c_[np.arctan2(d[:,1],d[:,0])*.8,np.linalg.norm(d,axis=1)])(h['L'](V)-k))
        M.add('buntie',h['W'](torus(k+A(0,-.08,.02),r*.86,.05,norm(k-A(0,.1,-.1)))),pin,'cloth',G(k-.5),G(k+.5),44,420,j=j)
    if not two:
        k=cs[0]+A(0,.16,.02)
        M.raw('pin',swp([G(k+A(-.62,.14,.10)),G(k+A(.62,-.10,.10))],.0085,.0085,4,seg=6),'#e0a73c','metal',gloss=.6,j=j)
        for i in range(5*flower): a=i*1.2566; o=k+A(.66,-.10,.12); M.raw('petal',swp([G(o),G(o+A(np.cos(a)*.085,np.sin(a)*.085,.03)),G(o+A(np.cos(a)*.15,np.sin(a)*.15,.02))],.020,.008,5,up=(0,0,1),prof=(.4,1,.8),seg=6),'#f7a8b8' if pin!='#ffffff' else '#fff','cloth',j=j)
        M.add('pearl',h['W'](ell(k+A(.66,-.10,.17),.055)),'#ffd35c','metal',G(k+A(.5,-.3,0)),G(k+A(.8,.1,.35)),24,120,gloss=.6,j=j)
def straw_hat(M,h,R=1.55,H=.64,y=.67,col='#dcb768',band='#8a3a2a',tip=True,flat_=False,z=-.06,rim=None):
    G=h['G']; c=A(0,y,z)
    def f(P):
        q=P-c; r=np.hypot(q[:,0],q[:,2]); t=np.clip(r/R,0,1); top=H*(1-t**(1.0 if not flat_ else 1.7)*1.0)*(1-.12*np.sin(t*np.pi)*(0 if flat_ else 1)); return np.maximum(np.maximum(q[:,1]-top,(top-.075-.05*(1-t))-q[:,1])*.72,r-R)+.008*np.sin(r*46)
    def cc(V,N):
        q=h['L'](V)-c; r=np.hypot(q[:,0],q[:,2]); a=np.arctan2(q[:,0],q[:,2]); C=np.tile(srgb(col),(len(V),1))*(.80+.16*np.sin(a*46+np.sin(r*18))+.20*noise3(q*A(6,2,6),2,3))[:,None]
        C=lerp(C,srgb(rim or col)*(1 if rim else .72),ss(R-.10,R-.07,r)); C=C*(.55+.45*ss(-.2,.3,N[:,1]))[:,None]; return C
    M.add('hat',h['W'](f),cc,'straw' if not flat_ else 'plain',G((-R-.1,y-.25,-R-.1+z)),G((R+.1,y+H+.15,R+.1+z)),110,2600,gloss=.12 if not flat_ else .55,j='head',aor=.10)
    if band:
        for m in(-1,1): M.raw('chin',swp([G((m*.86,y-.02,.18)),G((m*.99,-.30,.34)),G((m*.70,-.86,.52)),G((m*.05,-1.05,.62))],.0085,.004,14,up=(0,0,1),seg=6),band,'cloth',j='head',ao=False)
    if tip: M.add('tip',h['W'](U(.03,ell(c+A(0,H-.02,0),(.11,.09,.11)))),band or col,'plain',G(c+A(-.2,H-.2,-.2)),G(c+A(.2,H+.2,.2)),24,160,j='head')
def headband(M,h,col='#fbf3e2',tails=True,y=.40,mark=None,w=.038,of=None):
    f=of or h['f']; a=np.linspace(0,2*np.pi,34); G=h['G']; d=np.stack([np.sin(a),np.zeros(34),np.cos(a)],1); q=d*1.8+A(0,y,0)+d[:,2:3]*A(0,.06,0)
    for _ in range(60): q=q-(evalf(f,q)-.035)[:,None]*d*.8
    M.raw('band',swp([G(x) for x in q],w*.45,w,34,up=(0,1,0),seg=8,smooth=False),col,'cloth',gloss=.1,j='head',aor=.04)
    if tails:
        k=q[17]+A(0,0,-.03); M.add('bknot',h['W'](ell(k,(.13,.11,.09))),col,'cloth',G(k-.2),G(k+.2),24,160,j='head')
        for m in(-1,1): M.raw('btail',swp([G(k),G(k+A(m*.22,-.10,-.16)),G(k+A(m*.40,-.42,-.20)),G(k+A(m*.44,-.86,-.10))],.024,.006,12,up=(0,0,-1),seg=6,prof=(.6,1,1.05,1.2)),col,'cloth',j='hair',ao=False)
def beard(M,h,col=GREY,ln=1.0,wide=1.,stache=True,cheek=1.):
    """a combed mass along the jaw, longer locks at the chin, a moustache"""
    f=h['f']; my=h['p']['my']; I=[]
    top=lambda x:np.interp(np.abs(x),[0,.17,.27,.50,.80,.95],[my-.15,my-.12,my+.02,my+.06,-.40+.12*cheek,-.10+.2*cheek])
    chin=U(.18,ell((0,-.86,.66),(.40*wide,.24+.06*ln,.22)),ell((0,-.98-.16*ln,.66),(.27*wide,.20+.16*ln,.15)))
    def m_(P):
        g=np.abs(P[:,0])*7+.8*np.sin(P[:,1]*5); d=smin(f(P)-.075,chin(P),.10); d=smax(d,(P[:,1]-top(P[:,0]))*.8,.07); d=smax(d,.02-P[:,2],.08); return d+.016*np.abs(np.sin(g*2.2))
    M.add('beard',h['W'](m_),hcol(h['L'],col),'hair',h['G']((-1.05,-1.9,-.1)),h['G']((1.05,.25,1.25)),90,3600,gloss=.4,j='head',aor=.05,uv=lambda V:(lambda q:np.c_[q[:,0]*1.3,q[:,1]*.4])(h['L'](V)))
    for i,x in enumerate(np.linspace(-.30,.30,5)*wide): r=A(x,-.92,.80-abs(x)*.4); L_=(.55+.55*(1-abs(x)/.31/wide))*ln; I.append(([r+A(0,.12,-.02),r+A(x*.1,-.25*L_,.06),r+A(-x*.3,-.62*L_,.05),r+A(-x*.8,-L_-.06,-.02+.04*(i%2))],.17,.09,norm(A(x*.6,.1,1)),(.5,1,1.1,.85,.5,.03)))
    locks(M,h,I,col,name='beardtip')
    if stache:
        S_=[]
        for m in(-1,1): S_.append(([onto(f,m*.02,my+.13,.04),onto(f,m*.17,my+.10,.085),onto(f,m*.34,my-.02,.07),onto(f,m*.47,my-.24,.09)],.085,.06,None,(.5,1.1,1,.7,.03)))
        locks(M,h,S_,col,name='stache',of=f)
def grin(M,h,w=.15,d=.13,dy=0.):
    """an open, laughing mouth as its own clean shape: dark inside, tongue, a line of teeth"""
    p=h['p']; my=p['my']+dy; cu=p['mouth']; n=17; t=np.linspace(-1,1,n); up_=my+cu*t*t; dn=my+cu-(d+cu)*np.sqrt(np.maximum(1-t*t,0)); V=[];C_=[]; R=7
    for r in range(R):
        k=r/(R-1); y=up_*(1-k)+dn*k; q=surf_z(h['f'],t*w,y,1.5)+A(0,0,.008); V.append(q); c=srgb('#fffdf6') if k<.20 else (srgb('#7a2430') if k<.55 else srgb('#e8707a')); C_.append(np.tile(c,(n,1)))
    V=np.concatenate(V); C_=np.concatenate(C_); i=np.arange(R*n).reshape(R,n); a,b,c,e=[x.ravel() for x in(i[:-1,:-1],i[:-1,1:],i[1:,:-1],i[1:,1:])]; F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,e],1)]); N=np.tile(norm(A(0,0,1)),(len(V),1)); G=h['G']
    M.raw('grin',(G(V),N,F),C_,'plain',gloss=.35,j='head',ao=False)
    e=np.vstack([surf_z(h['f'],t*w,up_,1.5),surf_z(h['f'],t[::-1][1:]*w,dn[::-1][1:],1.5)])+A(0,0,.008); M.raw('grinl',swp([G(x) for x in e],.0030,.0030,len(e),up=(0,0,1),seg=5,smooth=False),'#7a3430','plain',j='head',ao=False)
def coatf(M): return [p for p in M.p if p['name']=='coat'][0]['f']
def around(f,a,y,o):
    d=A(np.sin(a),0,np.cos(a)); q=d*.45+A(0,y,0)
    for _ in range(60): q=q-(evalf(f,q[None])[0]-o)*d*.75
    return q,grad(f,q[None],.004)[0]
def flowers(M,col,col2='#fff3c0',ys=(.17,.25,.34,.42),n=(9,8,7,6),r=.0175,pet=5):
    f=coatf(M); P=[];Cn=[]; rg=np.random.default_rng(5)
    for k,(y,m) in enumerate(zip(ys,n)):
        for i in range(m):
            a=(i+.5*(k%2)+rg.uniform(-.12,.12))/m*2*np.pi; q,g=around(f,a,y+rg.uniform(-.012,.012),.0035); u=norm(np.cross(A(0,1,0),g)); v=np.cross(g,u); s=r*rg.uniform(.8,1.15); th=np.linspace(0,2*np.pi,pet*4+1)[:-1]+rg.uniform(0,1); rr=s*(.72+.34*np.cos(th*pet)); V=np.vstack([q+g*.001,q+np.cos(th)[:,None]*u*rr[:,None]+np.sin(th)[:,None]*v*rr[:,None]]); K=len(th); F=np.stack([np.zeros(K,int),1+np.arange(K),1+(np.arange(K)+1)%K],1); P.append((V,np.tile(g,(K+1,1)),F))
            th2=th[::4]; V=np.vstack([q+g*.002,q+g*.0015+(np.cos(th2)[:,None]*u+np.sin(th2)[:,None]*v)*s*.28]); K=len(th2); Cn.append((V,np.tile(g,(K+1,1)),np.stack([np.zeros(K,int),1+np.arange(K),1+(np.arange(K)+1)%K],1)))
    M.raw('flowers',join(P),col,'cloth',j=skirtw(.6),ao=False); M.raw('fl2',join(Cn),col2,'cloth',j=skirtw(.6),ao=False)
def apron(M,col,trim,w=.105,y0=.20,y1=.515):
    f=coatf(M); nx,ny=13,11; x,y=np.meshgrid(np.linspace(-1,1,nx),np.linspace(1,0,ny)); yy=y0+(y1-y0)*y; xx=x*(w+.03*(1-y)); q=np.stack([xx.ravel(),yy.ravel(),np.full(nx*ny,.5)],1)
    for _ in range(60): q[:,2]=np.maximum(q[:,2]-(evalf(f,q)-.010)*.8,.05)
    q[:,2]=np.maximum(q[:,2],np.repeat(q[:,2].reshape(ny,nx).max(1)-.030,nx)); z=q[:,2].reshape(ny,nx); z[:]=(z+np.roll(z,1,1)*0+np.maximum.accumulate(z,0)*2)/3; q[:,2]=z.ravel()
    i=np.arange(nx*ny).reshape(ny,nx); a,b,c,e=[v.ravel() for v in(i[:-1,:-1],i[:-1,1:],i[1:,:-1],i[1:,1:])]; F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,e],1)]); N=normals(q,F); 
    if N[:,2].mean()<0: N=-N; F=F[:,::-1]
    M.raw('apron',(q,N,F),lambda V,N:lerp(np.tile(srgb(col),(len(V),1)),srgb(trim),(np.abs(y.ravel()-.10)<.06).astype(float)),'cloth',gloss=.1,j=skirtw(.5),aor=.05)
    e=[q[i[k,0]] for k in range(ny)]+[q[i[-1,k]] for k in range(1,nx)]+[q[i[k,-1]] for k in range(ny-2,-1,-1)]; M.raw('apronr',swp(e,.004,.004,len(e),up=(0,0,1),seg=5,smooth=False),col,'cloth',j=skirtw(.5),ao=False)
def bigbrows(M,h,col=GREY,ty=0.):
    p=h['p']; ex,ey,ew,eu,el=p['eye']; I=[]
    for m in(-1,1): I.append(([onto(h['f'],m*(ex-.20),ey+eu+.16+ty,.02),onto(h['f'],m*ex,ey+eu+.27+ty,.05),onto(h['f'],m*(ex+.22),ey+eu+.18+ty,.05),onto(h['f'],m*(ex+.34),ey+eu-.06+ty,.06)],.085,.055,None,(.5,1.1,1.05,.8,.03)))
    locks(M,h,I,col,name='bigbrow',of=h['f'],ao=False)
def held(M,m=-1):
    d=norm(HA-EL)*A(m,1,1); return HA*A(m,1,1)+d*.045
def staff(M,col='#8a5a34',H=1.18,top=None,m=-1,r=.0125):
    k=held(M,m); j='foreR' if m<0 else 'foreL'; x,z=k[0],k[2]+.012
    M.raw('staff',swp([A(x,.02,z),A(x,.45,z),A(x*1.0,H*.8,z),A(x*1.03,H,z-.01)],r,r,8,up=(0,0,1),seg=8,prof=(.8,1,1.05,1.2)),col,'wood',gloss=.25,j=j,aor=.03); return A(x*1.03,H,z-.01),j
def folds(c1,k=0):
    def f(V,C,cs):
        x,y,z=V[:,0],V[:,1],V[:,2]; a=np.arctan2(x,z); 
        if k==0: g=ss(.018,.012,np.abs(((a*3.2)%1)-.5)*.16)*0+ (np.hypot(((a*5+np.floor(y*13)*.5)%1-.5)*.8,(y*13)%1-.5)<.20)       # dots
        elif k==1: g=(np.abs((y*17)%1-.5)<.16)                                                                                   # stripes across
        elif k==2: g=(np.abs((a*6.0)%1-.5)<.13)                                                                                   # stripes down
        elif k==3: g=ss(.40,.12,y)*0+(np.abs(((y*14+np.abs(((a*7)%1)-.5)*1.0)%1)-.5)<.15)*(y<.47)                                  # waves at the hem
        else: g=((np.floor(a*5.5)+np.floor(y*13))%2)*(y<.44)
        return lerp(C,srgb(c1),np.clip(g.astype(float),0,1)*.95)
    return f
def make(name,fn,**kw):
    M=begin(name); h=fn(M)
    for p in M.p:
        if p['name'] in('obi','coat'): p['tris']=int(p['tris']*(2.4 if p['name']=='obi' else 1.4))
    B.neck(M,h['p']['skin']); M.info=dict(hand=held(M,1).tolist(),**kw); M.save()
C={}
def person(n): return lambda f:C.__setitem__(n,f)
SK2=dict(skin='#f3bf9c',skin2='#e0745a'); SKT=dict(skin='#e2a57e',skin2='#c9583c',lip='#96403a')
@person('elder')
def _(M):
    body(M,coat='#6a4a94',coat2='#46306a',under='#fbf5ea',trim='#f1e2c0',obi='#d9a441',robe=1.,sleeve=1.8,sword=False,guard=False,crest='crestg',rope=False,strap='#6a4a94',belly=.3)
    h=hd_(M,closed=True,age=1.,hair=GREY,browc=GREY,brow=0,mouth=.075,mw=.13,cheek=1.05,nose=.95,**SK2)
    of=dome(M,h,GREY,front=.60,res=70,tris=2400); locks(M,h,sides(-.50,.15)+nape(.70),GREY); bun(M,h,GREY,r=.25,pin='#6a4a94',flower=False); bigbrows(M,h); beard(M,h,ln=1.15)
    t,j=staff(M,H=1.20); M.raw('ring',swp(ringpts(0,.052,.052,17)@rot('x',90).T+t+A(0,.045,0),.0075,.0075,17,seg=6,smooth=False),'#e0a73c','metal',gloss=.6,j=j)
    for a in(-.6,.6): M.raw('ring2',swp(ringpts(0,.018,.018,11)@rot('x',90).T+t+A(np.sin(a)*.052,-.02,.0),.0035,.0035,11,seg=5,smooth=False),'#f3c55a','metal',gloss=.6,j=j)
    return h
@person('granny')
def _(M):
    body(M,coat='#7d6a8c',coat2='#5a4a68',trim='#efe0cf',obi='#b85a6a',robe=1.,sleeve=1.2,sword=False,guard=False,crest=None,rope=False,strap='#b85a6a',belly=.7,wide=1.04)
    h=hd_(M,closed=True,age=1.,hair=GREY,browc='#cfcad6',brow=.032,mouth=.09,mw=.15,cheek=1.12,chin=1.05,nose=.9,**SK2)
    of=dome(M,h,GREY,front=.52,res=70,tris=2400); locks(M,h,bangs(of,PART)+sides(-.42,.14,False),GREY,of=of); bun(M,h,GREY,c=(0,.92,-.55),r=.33,pin='#b85a6a'); flowers(M,'#c9b4d8',n=(9,8,0,0)); apron(M,'#f4ead6','#b85a6a'); return h
@person('rival')
def _(M):
    body(M,coat='#c23232',coat2='#7e1c28',trim='#2a2430',under='#f4ece0',pant='#2f2a3a',obi='#26222e',cord='#e0a73c',strap='#26222e',tabi='#2f2a3a',crest='crestg',guard=True)
    h=hd_(M,iris='rival',hair='#33262e',tilt=.045,browt=.11,browy=-.05,brow=.052,mouth=.022,mw=.095,cheek=.9,chin=.95,eye=(.365,-.185,.200,.215,.190))
    of=dome(M,h,'#33262e',front=.40,res=70,tris=2400); locks(M,h,bangs(of,SWEEP)+sides(-.66,.17)+nape(.8),'#33262e',of=of); topknot(M,h,'#33262e','#e0a73c','hair',k=(0,.98,-.50),s=1.12); return h
@person('kaito')   # Kaito before he left: the same clothes and hair, an open face
def _(M):
    body(M,coat='#c23232',coat2='#7e1c28',trim='#2a2430',under='#f4ece0',pant='#2f2a3a',obi='#26222e',cord='#e0a73c',strap='#26222e',tabi='#2f2a3a',crest='crestg',guard=False,sword=False)
    h=hd_(M,iris='rival',hair='#33262e',tilt=.0,browt=-.03,browy=.03,brow=.042,mouth=.10,mw=.15,cheek=1.03,chin=.95,eye=(.365,-.185,.205,.245,.205))
    of=dome(M,h,'#33262e',front=.40,res=70,tris=2400); locks(M,h,bangs(of,SWEEP)+sides(-.66,.17)+nape(.8),'#33262e',of=of); topknot(M,h,'#33262e','#e0a73c','hair',k=(0,.98,-.50),s=1.12); grin(M,h,.14,.11); return h
@person('villager')
def _(M):
    body(M,coat='#f08fa6',coat2='#cc5c7c',trim='#fff3e6',obi='#5fa05a',robe=.85,sleeve=1.8,sword=False,guard=False,crest=None,rope=False,strap='#d8506a')
    h=hd_(M,iris='villager',hair=BRN,browy=.0,brow=.036,mouth=.09,mw=.14,lash=1.1,eye=(.365,-.185,.205,.255,.205))
    of=dome(M,h,BRN,front=.44,res=70,tris=2400); locks(M,h,bangs(of,ROW)+sides(-.72,.18)+nape(.55),BRN,of=of); bun(M,h,BRN,r=.33); flowers(M,'#fff0f2'); grin(M,h); return h
@person('bather')
def _(M):
    body(M,coat='#8fc4d8',coat2='#5f9cb8',trim='#ffffff',obi='#f2f5f7',robe=.9,sleeve=1.3,sword=False,guard=False,crest=None,rope=False,tabi=None,strap='#3f7ea0')
    h=hd_(M,closed=True,cdir=1,hair='#3a2f38',brow=.04,mouth=.09,mw=.14,skin2='#f0705c',cheek=1.06)
    of=dome(M,h,'#3a2f38',front=.44,res=70,tris=2400); locks(M,h,bangs(of,BOWL)+sides(-.40,.15,False),'#3a2f38',of=of)
    t=lambda P:smax(np.abs(P-A(0,1.12,.05)).max(1)-.0-.30,np.abs(P[:,1]-1.10)-.11,.05); M.add('towel',h['W'](Off(box((0,1.10,.05),(.40,.085,.30),.06),.0)),lambda V,N:lerp(np.tile(srgb('#ffffff'),(len(V),1)),srgb('#6fb4d0'),ss(.035,.028,np.abs(np.abs(h['L'](V)[:,0])-.28))),'cloth',h['G']((-.6,.9,-.4)),h['G']((.6,1.35,.5)),50,500,j='head'); flowers(M,'#ffffff','#8fc4d8',pet=4); return h
@person('fisher')
def _(M):
    body(M,coat='#4f8a5a',coat2='#2f5f40',trim='#e9dfc4',pant='#6a5138',obi='#d9a441',rope=False,sword=False,guard=False,crest=None,rolled=True,strap='#5a4630',skin='#e2a57e',tabi=None)
    h=hd_(M,iris='fisher',hair='#4a4650',browc='#4a4650',brow=.06,browy=.0,mouth=.07,mw=.15,age=.5,cheek=1.05,nose=.95,eye=(.365,-.185,.185,.200,.180),**SKT)
    dome(M,h,'#4a4650',front=.60,res=70,tris=1500,top=0.74); locks(M,h,sides(-.40,.15,True)+nape(.55),'#4a4650'); beard(M,h,'#4a4650',ln=.30,wide=.95); straw_hat(M,h); 
    k=held(M,-1); M.raw('rod',swp([k+A(0,-.20,.10),k,k+A(.0,.42,-.16),k+A(0,.86,-.26)],.0085,.0085,12,up=(1,0,0),seg=6,prof=(1.3,1.1,.8,.4)),'#b98a4a','wood',gloss=.3,j='foreR'); return h
@person('sailor')
def _(M):
    body(M,coat='#f4efe2',coat2='#cfc6b4',trim='#2f6f9a',pant='#2f6f9a',obi='#d8362e',rope=False,sword=False,guard=False,crest=None,rolled=True,strap='#2f6f9a',skin='#e2a57e',tabi=None,wide=1.05)
    h=hd_(M,iris='fisher',hair='#33262e',brow=.058,browy=.01,mouth=.10,mw=.17,cheek=1.0,**SKT)
    of=dome(M,h,'#33262e',front=.46,res=70,tris=2400); locks(M,h,bangs(of,SPIKE)+sides(-.30,.15)+nape(.5),'#33262e',of=of); headband(M,h,'#d8362e',of=of,y=.50); grin(M,h,.17,.15); return h
@person('guard')
def _(M):
    body(M,coat='#3f5a8a',coat2='#283d66',trim='#e9e2d0',pant='#3a3444',obi='#8a5a34',rope=False,sword=True,guard=True,crest='crestw',strap='#26222e',wide=1.05)
    h=hd_(M,iris='guard',hair=BLK,brow=.066,browy=-.02,browt=.03,mouth=-.02,mw=.11,cheek=1.0,chin=1.08,eye=(.365,-.185,.190,.205,.190),**SK2)
    dome(M,h,BLK,front=.60,res=70,tris=1500,top=0.66); locks(M,h,sides(-.36,.15,True)+nape(.5),BLK); straw_hat(M,h,R=1.36,H=.46,y=.585,col='#3a3040',band='#d8362e',flat_=True,rim='#d99a35',tip=False)
    t,j=staff(M,'#6a3a26',1.42); M.raw('spear',swp([t,t+A(0,.03,0),t+A(0,.09,0),t+A(0,.19,0)],.024,.006,8,up=(0,0,1),prof=(.35,1,.9,.04),seg=6),'#eef3f7','metal',gloss=.75,j=j,emis=.05); M.add('tassel',U(.01,ell(t+A(0,-.02,0),(.022,.030,.022)),ell(t+A(0,-.055,0),(.030,.035,.030))),'#d8362e','cloth',t-.12,t+.08,28,220,j=j); return h
@person('ronin')
def _(M):
    body(M,coat='#6d5a44',coat2='#463828',trim='#d8c8a4',pant='#38343c',obi='#8a3a2a',rope=False,guard=False,crest=None,strap='#3a3038',tabi='#4a4048',cord='#8a3a2a')
    h=hd_(M,iris='ronin',hair='#3a3236',brow=.060,browt=.05,browy=-.04,mouth=.015,mw=.11,cheek=.92,chin=1.05,eye=(.365,-.185,.195,.195,.185),**SK2)
    of=dome(M,h,'#3a3236',front=.42,res=70,tris=2400); locks(M,h,bangs(of,SPIKE)+sides(-.72,.19)+nape(.85),'#3a3236',of=of); topknot(M,h,'#3a3236','#d8c8a4','hair',k=(0,.92,-.62),s=.92)
    g=lambda P:h['W'](lambda q:q[:,0])(P); I=[]   # stubble tuft
    locks(M,h,[([onto(h['f'],x,-.84,.0),onto(h['f'],x*.8,-.92,.06),A(x*.5,-1.12,.92)],.09,.06,norm(A(x,0,1)),(.6,1,.7,.03)) for x in(-.08,.03,.11)],'#3a3236',name='goatee'); return h
@person('smith')
def _(M):
    body(M,coat='#3a4a63',coat2='#26324a',trim='#d8c8a4',pant='#3a3038',obi='#7a3a22',rope=False,sword=False,guard=False,crest=None,rolled=True,strap='#4a2c20',skin='#d4946a',tabi=None,wide=1.12,belly=1.06)
    h=hd_(M,iris='fisher',hair='#5a2a1c',browc='#5a2a1c',brow=.07,browy=-.01,mouth=.06,mw=.15,age=.45,cheek=1.10,chin=1.08,nose=1.05,wide=1.02,eye=(.365,-.185,.180,.180,.170),**SKT)
    of=dome(M,h,'#5a2a1c',front=.50,res=70,tris=2400); locks(M,h,sides(-.40,.16,True)+nape(.5),'#5a2a1c'); topknot(M,h,'#5a2a1c','#d8362e','hair',k=(0,.96,-.50),s=.95); headband(M,h,'#fbf3e2',of=of,y=.50); beard(M,h,'#6a3220',ln=.62,wide=1.05); bigbrows(M,h,'#5a2a1c',ty=-.10)
    apron(M,'#7a4a2c','#c98d4a',w=.115)
    k=held(M,-1); d=norm(A(-.05,.62,.55)); e=k+d*.30; M.raw('haft',swp([k-d*.10,k,k+d*.16,e],.0125,.0125,8,up=(1,0,0),seg=8),'#b98a4a','wood',gloss=.3,j='foreR'); x=A(1,0,0); u=norm(np.cross(x,d)); B=lambda P:np.stack([(P-e)@x,(P-e)@d,(P-e)@u],1)
    M.add('hammer',lambda P:box((0,0,0),(.045,.040,.082),.012)(B(P)),'#59626e','metal',e-.12,e+.12,40,420,gloss=.55,j='foreR',aor=.03); return h
@person('hiker')
def _(M):
    body(M,coat='#c98a3a',coat2='#96601e',trim='#f4e6c4',pant='#4a5a44',obi='#4a5a44',rope=False,guard=False,sword=False,crest=None,strap='#6a4a2c',rolled=True,belly=.3)
    h=hd_(M,iris='ronin',hair=BRN,brow=.05,browy=.02,mouth=.10,mw=.17,cheek=1.08,**SK2)
    dome(M,h,BRN,front=.60,res=70,tris=1500,top=0.69); locks(M,h,sides(-.36,.16)+nape(.5),BRN); straw_hat(M,h,R=1.30,H=.55,y=.625,band='#4a5a44')
    M.add('pack',U(.02,box((0,.66,-.200),(.115,.115,.062),.03),cap((-.13,.80,-.200),(.13,.80,-.200),.040)),lambda V,N:lerp(np.tile(srgb('#7a5a3a'),(len(V),1)),srgb('#c8503a'),ss(.765,.770,V[:,1])),'cloth',(-.2,.5,-.3),(.2,.88,-.1),56,700,j='torso'); staff(M,'#a9793e',1.02); grin(M,h,.17,.15); return h
def stu(coat,coat2,obi,girl):
    def f(M):
        body(M,coat=coat,coat2=coat2,trim='#ffffff',pant='#4a5078',obi=obi,rope=False,sword=False,guard=False,crest='crestw' if coat[1]=='2' else None,strap=obi)
        hr='#4a3530' if girl else '#35303c'
        h=hd_(M,iris='student',hair=hr,brow=.036 if girl else .052,browy=.0,mouth=.08,mw=.13,lash=1.08 if girl else .9,eye=(.365,-.185,.205,.255,.210),cheek=1.06)
        of=dome(M,h,hr,front=.42,res=70,tris=2400); locks(M,h,bangs(of,BOWL if girl else SPIKE)+sides(-.62 if girl else -.34,.17)+nape(.75 if girl else .5),hr,of=of)
        if girl: bun(M,h,hr,r=.25,two=True,pin=obi)
        else: headband(M,h,'#fbf3e2',of=of,y=.50)
        if not girl: grin(M,h,.13,.11)
        k=held(M,-1); M.raw('bokken',swp([k+A(0,-.10,-.035),k,k+A(0,.24,.10),k+A(0,.44,.24)],.0125,.0165,12,up=(1,0,0),seg=8,prof=(1,1,.95,.6)),'#c99a5a','wood',gloss=.3,j='foreR'); return h
    return f
C['student']=stu('#f4f1ea','#c9d0e0','#3f7ec8',False); C['student_g']=stu('#f4f1ea','#e0ccd2','#d8506a',True)
@person('keeper')
def _(M):
    body(M,coat='#2f8f8a',coat2='#1c5f62',trim='#fff3e0',obi='#f08a3a',robe=.9,sleeve=1.0,sword=False,guard=False,crest='crestw',rope=False,strap='#f08a3a')
    h=hd_(M,iris='keeper',hair='#3d2a34',brow=.036,browy=.0,mouth=.09,mw=.14,lash=1.1,eye=(.365,-.185,.205,.245,.205))
    of=dome(M,h,'#3d2a34',front=.44,res=70,tris=2400); locks(M,h,bangs(of,SWEEP)+sides(-.66,.17)+nape(.55),'#3d2a34',of=of); bun(M,h,'#3d2a34',c=(0,.96,-.52),r=.32,pin='#f08a3a'); apron(M,'#fbf3e2','#f08a3a'); grin(M,h); return h
@person('merchant')
def _(M):
    body(M,coat='#e08a2e',coat2='#a85a18',trim='#2f3a5a',obi='#2f3a5a',robe=.92,sleeve=1.1,sword=False,guard=False,crest='crestg',rope=False,strap='#2f3a5a',belly=1.1,wide=1.08,pant='#5a4a44')
    h=hd_(M,iris='merchant',hair='#40302c',brow=.052,browy=.03,mouth=.11,mw=.18,cheek=1.16,chin=1.1,wide=1.02,nose=.95,**SK2)
    of=dome(M,h,'#40302c',front=.56,res=70,tris=2400); locks(M,h,sides(-.30,.14)+nape(.5),'#40302c'); topknot(M,h,'#40302c','#2f3a5a','hair',s=.72); headband(M,h,'#fbf3e2',of=of,y=.56,tails=True)
    locks(M,h,[([onto(h['f'],m*.02,-.50,.03),onto(h['f'],m*.16,-.51,.06),onto(h['f'],m*.30,-.50,.05),onto(h['f'],m*.40,-.40,.05)],.05,.04,None,(.6,1.1,1,.6,.03)) for m in(-1,1)],'#40302c',name='stache',of=h['f']); apron(M,'#2f3a5a','#fbf3e2'); grin(M,h,.17,.15,-.02); return h
@person('monk')
def _(M):
    body(M,coat='#e2852e',coat2='#b25a18',under='#fbf1dc',trim='#fbf1dc',obi='#7a3a22',robe=1.,sleeve=1.7,sword=False,guard=False,crest=None,rope=False,strap='#7a3a22',belly=.4,tabi=None)
    h=hd_(M,closed=True,hair='#6a5a52',brow=.05,mouth=.075,mw=.13,cheek=1.08,**SK2)
    a=np.linspace(0,2*np.pi,23)[:-1]; P=np.c_[np.sin(a)*.158,.742-.075*np.cos(a)*(np.cos(a)>0)-.03*np.cos(a),np.cos(a)*.152+.014]
    M.add('beads',lambda q:np.min([np.linalg.norm(q-p,axis=1) for p in P],0)-.0175,'#6a3420','wood',(-.19,.60,-.17),(.19,.80,.21),90,2400,gloss=.5,j='torso',aor=.03)
    M.add('dots',h['W'](lambda q:np.min([np.linalg.norm(q-p,axis=1) for p in [surf_z(h['f'],np.array([x]),np.array([y]),1.5)[0] for x,y in((-.09,.66),(.09,.66),(-.09,.82),(.09,.82))]],0)-.028),'#c98a68','skin',h['G']((-.2,.5,.2)),h['G']((.2,1.,1.)),50,200,j='head',ao=False)
    t,j=staff(M,H=1.24); M.raw('ring',swp(ringpts(0,.048,.048,17)@rot('x',90).T+t+A(0,.042,0),.007,.007,17,seg=6,smooth=False),'#e0a73c','metal',gloss=.6,j=j); return h
def mst(coat,coat2,obi,hair,style,iris,**hk):
    def f(M):
        body(M,**{**dict(coat=coat,coat2=coat2,trim='#fbf3e2',obi=obi,robe=.95,sleeve=1.8,sword=True,guard=False,crest='crestg',rope=True,cord=obi,strap=obi),**hk.pop('b',{})})
        h=hd_(M,**{**dict(iris=iris,hair=hair,brow=.05,browt=.03,mouth=.03,mw=.11),**hk}); style(M,h,hair,obi); return h
    return f
def st_earth(M,h,hr,ob): of=dome(M,h,hr,front=.62,res=70,tris=2400); locks(M,h,sides(-.40,.17)+nape(.7),hr); topknot(M,h,hr,ob,'hair',s=.85); beard(M,h,hr,ln=.55,wide=1.1)
def st_fire(M,h,hr,ob):
    of=dome(M,h,hr,front=.40,res=70,tris=2400); locks(M,h,bangs(of,SWEEP)+sides(-.80,.20)+nape(1.0),hr,of=of); topknot(M,h,hr,ob,'hair',k=(0,1.0,-.40),s=1.35)
def st_water(M,h,hr,ob): of=dome(M,h,hr,front=.44,res=70,tris=2400); locks(M,h,bangs(of,PART)+sides(-.95,.20)+nape(1.25,7,.26),hr,of=of); bun(M,h,hr,r=.26,pin=ob)
def st_wind(M,h,hr,ob):
    of=dome(M,h,hr,front=.42,res=70,tris=2400); locks(M,h,bangs(of,SPIKE)+sides(-.60,.18)+nape(.8),hr,of=of); headband(M,h,ob,of=of,y=.48)
def st_sky(M,h,hr,ob):
    flowers(M,'#ffd76a','#fff6d0',ys=(.15,.22,.31),n=(10,7,5),r=.0125,pet=4); of=dome(M,h,hr,front=.44,res=70,tris=2400); locks(M,h,bangs(of,BOWL)+sides(-1.05,.20)+nape(1.45,8,.26),hr,of=of); G=h['G']
    a=np.linspace(-2.5,2.5,17); M.raw('moon',swp([G(A(np.sin(x)*.22,1.16-np.cos(x)*.22,.42)) for x in a],.012,.012,17,up=(0,0,1),seg=6,smooth=False,prof=(.1,.8,1.2,1.4,1.2,.8,.1)),'#ffd76a','metal',gloss=.65,j='head',emis=.15)
C['m_earth']=mst('#7a5a34','#4e3820','#5f8f3a','#5a4638',st_earth,'guard',b=dict(wide=1.12,belly=.5),age=.6,brow=.07,cheek=1.05,chin=1.1,eye=(.365,-.185,.185,.185,.18),**SK2)
C['m_fire']=mst('#d4552a','#7e1c1c','#f0a83a','#7a2620',st_fire,'rival',tilt=.05,browt=.08,lash=1.15,mouth=.05)
C['m_water']=mst('#2f7fb8','#1c4f86','#8fe0e0','#2b3f5a',st_water,'student',lash=1.15,brow=.036,browt=-.02,mouth=.07,browy=.0)
C['m_wind']=mst('#5fae8a','#2f7a62','#f4efd8','#d8d4c4',st_wind,'fisher',browc='#a8a494',brow=.05,mouth=.08,browy=.0,b=dict(robe=0.,pant='#e4e0d0'))
C['m_sky']=mst('#3a3478','#231d50','#ffd76a','#c9c4e6',st_sky,'master',browc='#9a92c8',lash=1.15,brow=.034,browt=-.03,mouth=.06,b=dict(sword=False))
if __name__=='__main__':
    for n in (sys.argv[1:] or C): make(n,C[n])
