# Paired blades: python3 swords.py [names]. Grip at the origin, blade along +Y, edge toward +X.
# bl_<spirit> = the blade that spirit gives, hl_<spirit> = the hilt, lg_<k> = the seven legends, sw_<id> = ordinary swords.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
from body import *
import numpy as np
G=.085; S={}
_sw=sweep
def sweep(P,w,t,n=40,up=(0,1,0),**k):
    if np.ndim(w): k['prof']=np.asarray(w,float); w=1.
    if np.ndim(t): k['thp']=np.asarray(t,float); t=1.
    elif 'prof' in k and 'thp' not in k and w==1.: k['thp']=np.ones(2)
    return _sw(P,w,t,n,up,**k)
def sw(n):
    def d(f): S[n]=f; return f
    return d
def cr(P,n=6,closed=True):
    P=np.asarray(P,float); m=len(P); o=[]
    for i in range(m if closed else m-1):
        a,b,c,d=[P[(i+k)%m] if closed else P[min(max(i+k,0),m-1)] for k in(-1,0,1,2)]
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-3*c+d-a)*t**3))
    if not closed: o.append(P[-1])
    return np.array(o)
def psd(p,Q):
    Q=np.asarray(Q,float); d=np.full(len(p),9.); s=np.ones(len(p))
    for i in range(len(Q)):
        a,b=Q[i],Q[i-1]; e=b-a; w=p-a; t=np.clip((w@e)/(e@e+1e-12),0,1); q=w-t[:,None]*e; d=np.minimum(d,(q*q).sum(1))
        c1=p[:,1]>=a[1]; c2=p[:,1]<b[1]; c3=e[0]*w[:,1]>e[1]*w[:,0]; s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s)
    return s*np.sqrt(d)
def slab(Q,T=.013,k=.42,edge=.0022): return lambda P:smax(psd(P[:,:2],Q),np.abs(P[:,2])-np.minimum(T,edge-psd(P[:,:2],Q)*k),.003)
def rib(C,W):   # outline from a centre line and (left,right) half widths
    C=np.asarray(C,float); T=np.gradient(C,axis=0); T/=np.linalg.norm(T,axis=1)[:,None]; N=np.c_[T[:,1],-T[:,0]]; W=np.asarray(W,float); W=W if W.ndim==2 else np.c_[W,W]
    return np.concatenate([C+N*W[:,1:],(C-N*W[:,:1])[::-1]])
def bounds(Q,m=.012,z=.03): Q=np.asarray(Q); return (Q[:,0].min()-m,Q[:,1].min()-m,-z),(Q[:,0].max()+m,Q[:,1].max()+m,z)
CELLS=['']+['bl_'+q for q in 'kohaku hinoko kappachi tsuchimaru takosuzume chochinbo kurohebi ishikoma toribi namazubo kamaita tsukiusa'.split()]+['lg_'+q for q in 'steam mountain river kiln string swallowed kizuna'.split()]
def bl(M,name,Q,col,kind='metal',T=.013,k=.42,gloss=.7,emis=0,res=130,tris=1000,z=.03,f=None):
    """the blade itself: its colours are painted into a cell of art/blades.webp, so they stay crisp on a light mesh"""
    g=f or slab(Q,T,k); lo,hi=bounds(Q,.006,z); i=CELLS.index(M.name); cw,ch=102,512; n=3
    x,y=np.meshgrid((np.arange(cw*n)+.5)/(cw*n),(np.arange(ch*n)+.5)/(ch*n)); V=np.c_[lo[0]+x.ravel()*(hi[0]-lo[0]),hi[1]-y.ravel()*(hi[1]-lo[1]),0*x.ravel()]; N=np.tile([0.,0,1],(len(V),1))
    C=np.concatenate([col(V[a:a+40000],N[a:a+40000]) if callable(col) else np.tile(srgb(col),(len(V[a:a+40000]),1)) for a in range(0,len(V),40000)]); E=np.concatenate([emis(V[a:a+40000],N[a:a+40000]) for a in range(0,len(V),40000)]) if callable(emis) else np.full(len(V),1.)
    top=max(float(E.max()),1e-6); im=np.c_[np.clip(C,0,1),np.clip(E/top,.06,1)].reshape(ch,n,cw,n,4).mean((1,3)); im[...,:3]=np.where(im[...,:3]<.0031,im[...,:3]*12.92,1.055*np.maximum(im[...,:3],1e-6)**(1/2.4)-.055)
    np.save(os.path.expanduser('~/w/k2/raw/')+M.name+'_cell.npy',(np.clip(im,0,1)*255+.5).astype('u1'))
    uv=lambda V:np.c_[(i%10*102.4+.2+(V[:,0]-lo[0])/(hi[0]-lo[0])*cw)/1024,(i//10*512+(hi[1]-V[:,1])/(hi[1]-lo[1])*ch)/1024]
    M.add(name,g,np.array([1.,1,1])[None]*np.ones((1,3)) if False else (lambda V,N:np.ones((len(V),3))),kind,lo,hi,res,tris,gloss=gloss,emis=top if callable(emis) else emis,aor=.03,uv=uv); return g
def atlas():
    from PIL import Image
    A_=np.full((1024,1024,4),255,'u1')
    for i,n in enumerate(CELLS):
        if n: x=int(i%10*102.4+.2); A_[i//10*512:i//10*512+512,x:x+102]=np.load(os.path.expanduser('~/w/k2/raw/')+n+'_cell.npy')
    Image.fromarray(A_).save(os.path.expanduser('~/w/k2/proj/art/blades.webp'),lossless=False,quality=92,alpha_quality=90,exact=True)
def two(a,b,u): return lambda V,N:lerp(np.tile(srgb(a),(len(V),1)),srgb(b),u(V))
def ramp(cs,u):   # colour stops along u
    C=np.array([srgb(c) for _,c in cs]); X=[x for x,_ in cs]
    return lambda V,N:np.stack([np.interp(u(V),X,C[:,i]) for i in range(3)],1)
def ed(Q): return lambda V:-psd(V[:,:2],Q)          # how far in from the edge
def solid(c): return lambda V,N:np.tile(srgb(c),(len(V),1))
def tubeP(P,r,n=None,seg=8): P=np.asarray(P,float); P=np.c_[P,np.zeros(len(P))] if P.shape[1]==2 else P; return sweep(P,r,r,n or len(P)*2,A(0,0,1),seg=seg)
def grip(M,c='#e0392d',c2='#fbf3e2',gold='#d99a35',L=.180,r=(.0165,.0215),g=G,pom=True):
    y0=g-.006
    def hc(V,N): x=y0-V[:,1]; u=V[:,0]; w=np.maximum(ss(.0058,.0030,np.abs(((x+u*.9)%.030)-.015)),ss(.0058,.0030,np.abs(((x-u*.9)%.030)-.015))); return lerp(np.tile(srgb(c),(len(V),1)),srgb(c2),1-w)
    M.raw('tsuka',sweep([A(0,y0-L*t,0) for t in np.linspace(0,1,7)],r[0],r[1],36,A(1,0,0),seg=12),hc,'cloth',gloss=.25,aor=.03)
    M.raw('fuchi',sweep([A(0,g-.024,0),A(0,g-.004,0)],r[0]+.003,r[1]+.003,3,A(1,0,0),seg=12),gold,'metal',gloss=.6,ao=False)
    if pom: M.raw('kashira',sweep([A(0,y0-L+.006,0),A(0,y0-L-.010,0),A(0,y0-L-.016,0)],r[0]+.0025,r[1]+.0025,4,A(1,0,0),seg=12),gold,'metal',gloss=.6,ao=False)
    return y0-L-.014
def plate(M,name,Q,col,y=G,kind='metal',t=.009,gloss=.55,emis=0,res=80,tris=700):   # a guard: outline in the x,z plane
    Q=np.asarray(Q,float); f=lambda P:smax(psd(P[:,[0,2]],Q),np.abs(P[:,1]-y)-t,.006); M.add(name,f,col,kind,(Q[:,0].min()-.01,y-t-.01,Q[:,1].min()-.01),(Q[:,0].max()+.01,y+t+.01,Q[:,1].max()+.01),res,tris,gloss=gloss,emis=emis,aor=.03)
def circ(r,n=28,k=1.): a=np.linspace(0,2*np.pi,n,endpoint=False); return np.c_[np.cos(a)*r,np.sin(a)*r*k]
def cord(M,y,c,L=.10,sway=.03,z=0): M.raw('cord',tubeP([A(0,y+.004,z),A(sway*.5,y-L*.4,z),A(sway,y-L,z)],.0042,8,seg=6),c,'cloth',ao=False); return A(sway,y-L,z)
# ------------------------------------------------------------------ hilts
@sw('hl_kohaku')
def _(M):
    y=grip(M,'#e8842c'); plate(M,'tsuba',circ(.052,30,.80),'#e0a040')
    for m in(-1,1):
        E=[(m*.018,G),(m*.058,G),(m*.064,G+.062)]; M.add(f'ear{m}',lambda P,E=E:smax(psd(P[:,:2],E)-.004,np.abs(P[:,2])-.010,.006),two('#e8842c','#fff0d0',lambda V,E=E:ss(-.012,-.018,psd(V[:,:2],E))*(V[:,2]>0)),'plain',(-.08,G-.02,-.03),(.08,G+.09,.03),70,300,gloss=.3,aor=.03)
    e=cord(M,y,'#c8402e',.035,.008); T=[(e[0],e[1]),(e[0]+.028,e[1]-.04),(e[0]+.024,e[1]-.095),(e[0]-.012,e[1]-.135)]; C=cr(T,6,False); 
    M.raw('tail',sweep(np.c_[C,C[:,0]*0],np.interp(np.linspace(0,1,7),[0,.2,.55,.85,1],[.008,.022,.030,.018,.002]),np.interp(np.linspace(0,1,7),[0,.2,.55,.85,1],[.008,.022,.030,.018,.002]),18,A(0,0,1),seg=10),two('#ee8a30','#fff3dc',lambda V:ss(e[1]-.080,e[1]-.092,V[:,1]+.006*np.sin(np.arctan2(V[:,2],V[:,0]-e[0])*5))),'fur',gloss=.1)
@sw('hl_hinoko')
def _(M):
    y=grip(M,'#8a1f1a','#ffb347','#e8902c'); a=np.linspace(0,2*np.pi,48,endpoint=False); r=.046+.022*np.abs(np.sin(a*3))**.6
    M.add('flame',U(.008,*[cap((0,G,0),(np.cos(t)*.062,G+.010+.030*(k%2),np.sin(t)*.040),.012-.0) for k,t in enumerate(np.linspace(0,2*np.pi,8,endpoint=False))],ell((0,G,0),(.044,.014,.034))),ramp([(0,'#ffd84a'),(.55,'#ff7a22'),(1,'#d8301a')],lambda V:np.hypot(V[:,0],V[:,2]*1.4)/.075),'glow',(-.09,G-.04,-.07),(.09,G+.07,.07),80,900,emis=.55,gloss=.3,aor=.03)
    M.add('ember',lambda P:np.linalg.norm(P-A(0,y-.012,0),axis=1)-.024*(1-.35*np.clip((P[:,1]-y+.012)/.03,-1,1)),ramp([(-.03,'#ffe87a'),(.02,'#ff5a1c')],lambda V:V[:,1]-y+.012),'glow',(-.04,y-.05,-.04),(.04,y+.03,.04),50,300,emis=.8)
@sw('hl_kappachi')
def _(M):
    grip(M,'#2f8a5e','#e6f4d0','#5fae6a'); y=G-.006-.18-.014
    M.add('pad',lambda P:smax(smax(np.hypot(P[:,0],P[:,2]*1.2)-.066,np.abs(P[:,1]-G-.30*(P[:,0]**2+P[:,2]**2)*4*.5)-.006,.004),-(np.maximum(np.abs(np.arctan2(P[:,2],P[:,0]+.01))-.0,0)*np.hypot(P[:,0],P[:,2])*1.0-.010),.004),lambda V,N:lerp(np.tile(srgb('#4fae52'),(len(V),1)),srgb('#a8dc6a'),np.clip(ss(.10,.02,np.abs(np.sin(np.arctan2(V[:,2],V[:,0])*5)))*.7+ss(.055,.066,np.hypot(V[:,0],V[:,2]*1.2)),0,1)),'leaf',(-.09,G-.03,-.08),(.09,G+.04,.08),90,900,gloss=.5,aor=.03)
    c=A(0,y-.018,0)
    for k,(n,rr,tl) in enumerate(((7,.034,.5),(5,.022,1.0))):
        for i in range(n): a=2*np.pi*(i+.5*k)/n; d=A(np.cos(a)*np.cos(tl),-np.sin(tl),np.sin(a)*np.cos(tl)); M.add(f'pt{k}{i}',lambda P,d=d,rr=rr:(lambda q:np.sqrt((np.linalg.norm(q-np.outer(q@d,d),axis=1)/.42)**2+(q@d)**2)-rr*.62)(P-c-d*rr*.45),two('#ff9ac0','#fff0f4',lambda V,d=d:ss(.045,.0,(V-c)@d)),'plain',c-.06,c+.06,60,90,gloss=.4,aor=.02,ao=False)
    M.add('bud',ell(c+A(0,-.012,0),(.013,.013,.013)),'#ffd23c','plain',c-.04,c+.04,40,120,ao=False)
@sw('hl_tsuchimaru')
def _(M):
    y=grip(M,'#6a4526','#c9a46a','#8a6a4a'); Q=cr([(-.085,0),(-.045,.036),(.02,.040),(.060,.018),(.088,0),(.060,-.018),(.02,-.040),(-.045,-.036)],5)
    M.add('leaf',lambda P:smax(psd(P[:,[0,2]],Q),np.abs(P[:,1]-G+.012-.35*np.abs(P[:,2]))-.006,.004),lambda V,N:lerp(np.tile(srgb('#5aa03a'),(len(V),1)),srgb('#b8d86a'),np.maximum(ss(.004,.001,np.abs(V[:,2])),ss(.004,.001,np.abs((np.abs(V[:,2])*1.0+V[:,0])%.026-.013))*.7)),'leaf',(-.1,G-.04,-.06),(.1,G+.03,.06),90,800,gloss=.4,aor=.03)
    M.add('acorn',ell((0,y-.016,0),(.020,.026,.020)),two('#c98a3c','#7a4a24',lambda V:ss(y-.012,y-.006,V[:,1])),'wood',(-.04,y-.06,-.04),(.04,y+.02,.04),50,300,gloss=.6)
@sw('hl_takosuzume')
def _(M):
    y=grip(M,'#d8362e','#fff6e6','#e0a040'); Q=[(-.070,0),(0,.044),(.070,0),(0,-.044)]; plate(M,'kite',Q,lambda V,N:lerp(np.tile(srgb('#fff6e6'),(len(V),1)),srgb('#d8362e'),((V[:,0]*V[:,2])>0).astype(float)),kind='plain',t=.006,gloss=.35)
    for m,c in((-1,'#d8362e'),(1,'#2f5fae')):
        C=cr([(0,y+.004),(m*.018,y-.05),(m*.004,y-.10),(m*.040,y-.15),(m*.030,y-.20)],5,False); M.raw(f'rib{m}',sweep(np.c_[C,m*.006+0*C[:,0]],.0022,.012,20,A(1,0,0),seg=6),lambda V,N,c=c:lerp(np.tile(srgb(c),(len(V),1)),srgb('#fff6e6'),((V[:,1]*28)%1<.28).astype(float)),'cloth',ao=False)
@sw('hl_chochinbo')
def _(M):
    y=grip(M,'#2c2630','#c9a050','#2c2630'); M.add('ring',lambda P:smax(np.hypot(P[:,0],P[:,2]*1.25)-.054,np.abs(P[:,1]-G)-.009,.005),two('#2c2630','#e0a73c',lambda V:ss(.043,.047,np.hypot(V[:,0],V[:,2]*1.25))),'metal',(-.07,G-.03,-.06),(.07,G+.03,.06),70,500,gloss=.6)
    e=cord(M,y,'#d8362e',.045,.012); c=e-A(0,.034,0)
    M.add('lan',lambda P:ell(c,(.034,.036,.034))(P)+.0022*np.cos((P[:,1]-c[1])*620),ramp([(0,'#ffb84a'),(1,'#fff0b8')],lambda V:1-np.abs(V[:,1]-c[1])/.034),'glow',c-.05,c+.05,90,900,emis=.75,aor=.02); M.add('caps',U(0,cyl(c+A(0,.030,0),c+A(0,.042,0),.018,None,.002),cyl(c-A(0,.042,0),c-A(0,.030,0),.018,None,.002)),'#2c2630','plain',c-.06,c+.06,60,260,gloss=.5,ao=False)
@sw('hl_kurohebi')
def _(M):
    y=grip(M,'#2a1f3a','#8a5ad8','#5a4a78'); t=np.linspace(-.25,2*np.pi*1.32,40); C=np.c_[np.cos(t)*(.046+.012*t/8),G-.010+.0062*t,np.sin(t)*(.034+.010*t/8)]; r=np.interp(np.linspace(0,1,40),[0,.25,.88,1],[.003,.011,.013,.012])
    M.raw('snake',sweep(C,r,r,56,A(0,1,0),seg=10),lambda V,N:lerp(np.tile(srgb('#2a2140'),(len(V),1)),srgb('#9a62ff'),ss(.35,.75,np.sin(np.arctan2(V[:,2],V[:,0])*12)*.5+.5)*(N[:,1]>.1)),'scale',gloss=.7,aor=.02); h=C[-1]+A(-.004,.004,.004)
    M.add('head',U(.006,ell(h,(.020,.013,.017))),'#2a2140','scale',h-.04,h+.04,50,300,gloss=.7); M.add('eyes',U(0,*[ell(h+A(m*.012,.009,.010),(.0052,.0052,.0052)) for m in(-1,1)]),'#ffdf4a','glow',h-.03,h+.03,50,120,emis=.8,ao=False)
    M.add('gem',lambda P:np.abs(P-A(0,y-.014,0)).sum(1)-.030,'#a05aff','crystal',(-.04,y-.05,-.04),(.04,y+.03,.04),40,60,gloss=.9,emis=.3)
def spiral(c,r,turn,s,n=30): t=np.linspace(0,1,n); a=s*turn*2*np.pi*t; return np.c_[c[0]+np.cos(a)*r*(1-t*.82),c[1]+np.sin(a)*r*(1-t*.82)]
@sw('hl_ishikoma')
def _(M):
    y=grip(M,'#d8362e','#fff0d8','#9aa8a2'); M.add('bar',box((0,G,0),(.040,.011,.022),.008),'#a8b4ae','stone',(-.06,G-.03,-.04),(.06,G+.03,.04),50,240,gloss=.25)
    for m in(-1,1): M.raw(f'curl{m}',tubeP(np.array([(m*x,q) for x,q in spiral((.052,G+.012),.026,1.6,-1)][::1])[::-1]*1.,.0085,44,seg=8),'#b8c4bc','stone',gloss=.25,aor=.02)
    e=cord(M,y,'#d8362e',.030,.006); c=e-A(0,.018,0); M.add('bell',Sub(ell(c,(.024,.023,.024)),box(c-A(0,.016,0),(.05,.010,.0028),.001),.002),'#f0b23c','metal',c-.04,c+.04,70,500,gloss=.75)
def feather(P0,P1,w,bend=.0,n=9):
    P0,P1=np.asarray(P0,float),np.asarray(P1,float); d=P1-P0; L=np.linalg.norm(d); d=d/L; m=np.array([-d[1],d[0]]); t=np.linspace(0,1,n); C=P0+np.outer(t*L,d)+np.outer(np.sin(t*np.pi)*bend,m); W=w*np.interp(t,[0,.15,.5,.85,1],[.15,.65,1,.70,.05]); return rib(C,W)
@sw('hl_toribi')
def _(M):
    y=grip(M,'#b8281e','#ffd86a','#f0a832')
    for m in(-1,1):
        for k,(ex,ey,w) in enumerate(((.100,.060,.016),(.098,.026,.015),(.078,-.004,.013))):
            Q=feather((m*.010,G),(m*ex,G+ey),w,m*.010); f=slab(Q,.008,.5); M.add(f'w{m}{k}',lambda P,f=f,k=k:f(P-A(0,0,.004*(1-k))),ramp([(0,'#c8281e'),(.6,'#f2662a'),(1,'#ffd24a')],lambda V:np.abs(V[:,0])/.10),'plain',(-.13,G-.03,-.025),(.13,G+.09,.025),90,240,gloss=.35,ao=False)
    M.add('boss',ell((0,G,0),(.024,.018,.024)),'#ffc84a','metal',(-.04,G-.04,-.04),(.04,G+.04,.04),50,260,gloss=.7)
    e=cord(M,y,'#ffd24a',.02,.004); Q=feather((e[0],e[1]+.004),(e[0]+.03,e[1]-.095),.017,-.012); M.add('fe',slab(Q,.006,.5),ramp([(0,'#ffd24a'),(1,'#d8361e')],lambda V:(e[1]-V[:,1])/.09),'plain',*bounds(Q),80,260,gloss=.3,ao=False)
@sw('hl_namazubo')
def _(M):
    y=grip(M,'#26335e','#ffd23c','#3a4a7e'); M.add('drum',ell((0,G,0),(.050,.022,.040)),lambda V,N:lerp(np.tile(srgb('#2f3f74'),(len(V),1)),srgb('#ffd23c'),ss(.0045,.002,np.abs(np.abs(V[:,1]-G)-.009))),'plain',(-.07,G-.04,-.06),(.07,G+.04,.06),70,600,gloss=.6)
    for m in(-1,1): C=cr([(m*.040,G),(m*.080,G+.004),(m*.105,G+.040),(m*.092,G+.075),(m*.074,G+.066)],6,False); M.raw(f'wh{m}',sweep(np.c_[C,C[:,0]*0],np.linspace(.0095,.004,len(C)),np.linspace(.0095,.004,len(C)),30,A(0,0,1),seg=8),two('#2f3f74','#ffd23c',lambda V:ss(G+.045,G+.062,V[:,1])),'plain',gloss=.6,aor=.02)
    M.add('zap',slab([(-.006,y+.004),(.016,y+.004),(.006,y-.022),(.020,y-.022),(-.010,y-.070),(-.002,y-.034),(-.016,y-.034)],.007,.6),'#ffd23c','glow',(-.04,y-.09,-.03),(.04,y+.02,.03),70,200,emis=.6,ao=False)
@sw('hl_kamaita')
def _(M):
    y=grip(M,'#e8f0f2','#2f9a90','#7fd8d0')
    for k in range(3): a=2*np.pi*k/3; t=np.linspace(0,1,14); an=a+t*2.3; r=.018+.058*t; M.raw(f'sw{k}',sweep(np.c_[np.cos(an)*r,G+.012*np.sin(t*3),np.sin(an)*r*.8],np.interp(t,[0,.5,1],[.010,.010,.002]),np.interp(t,[0,.5,1],[.010,.010,.002]),20,A(0,1,0),seg=8),two('#7ff0e0','#ffffff',lambda V:ss(.03,.07,np.hypot(V[:,0],V[:,2]))),'plain',gloss=.6,aor=.02)
    e=cord(M,y,'#2f9a90',.02,.004); C=cr([(e[0],e[1]),(e[0]-.02,e[1]-.035),(e[0]-.008,e[1]-.075),(e[0]+.022,e[1]-.10)],6,False); w=np.interp(np.linspace(0,1,len(C)),[0,.3,.7,1],[.006,.019,.015,.001]); M.raw('tuft',sweep(np.c_[C,C[:,0]*0],w,w,20,A(0,0,1),seg=10),two('#ffffff','#5fd8cc',lambda V:ss(e[1]-.065,e[1]-.09,V[:,1])),'fur',gloss=.1)
@sw('hl_tsukiusa')
def _(M):
    y=grip(M,'#8a9ae0','#ffffff','#dfe6ff'); c=A(0,G+.004,0); M.add('moon',lambda P:smax(np.abs(np.hypot(P[:,0],P[:,2]*1.15)-.046)-.011,np.abs(P[:,1]-G)-.009,.006),'#fff3c0','glow',(-.07,G-.03,-.06),(.07,G+.03,.06),80,700,emis=.30,gloss=.4,aor=.03)
    for m in(-1,1): M.add(f'e{m}',lambda P,m=m:np.sqrt(((P[:,0]-m*.050-m*.18*(P[:,1]-G))/.013)**2+((P[:,1]-G-.046)/.050)**2+(P[:,2]/.010)**2)*.011-.011,two('#ffffff','#ffb0c8',lambda V,m=m:ss(.0075,.0045,np.abs(V[:,0]-m*.050-m*.18*(V[:,1]-G)))*(V[:,2]>.004)*ss(.040,.03,np.abs(V[:,1]-G-.046))),'plain',(m*.055-.05,G-.02,-.03),(m*.055+.05,G+.12,.03),70,300,gloss=.3,aor=.03)
    e=cord(M,y,'#8a9ae0',.022,.004); M.add('pom',lambda P:np.linalg.norm(P-e+A(0,.02,0),axis=1)-.024-.0015*np.sin(P[:,0]*400)*np.sin(P[:,1]*400),'#ffffff','fur',e-.06,e+.03,50,420)
# ------------------------------------------------------------------ blades
def curve(L,b,n=15,y0=G,pw=2.): t=np.linspace(0,1,n); return np.c_[-b*t**pw,y0+L*t]
@sw('bl_kohaku')
def _(M):
    t=np.linspace(0,1,17); C=np.c_[.030*np.sin(t*5.0)-.035*t,G+.62*t]; Q=rib(C,np.c_[np.interp(t,[0,.3,.68,.9,1],[.020,.026,.046,.026,.001]),np.interp(t,[0,.3,.68,.9,1],[.020,.026,.040,.026,.001])]); e=ed(Q)
    bl(M,'b',Q,lambda V,N:lerp(lerp(ramp([(0,'#c8601c'),(.5,'#f0902e'),(1,'#ffb347')],lambda V:(V[:,1]-G)/.62)(V,N),srgb('#fff4dc'),ss(.70,.72,(V[:,1]-G)/.62+.020*np.sin(V[:,0]*190))),srgb('#fffaf0'),ss(.007,.004,e(V))*.8),gloss=.75,emis=.10)
@sw('bl_hinoko')
def _(M):
    t=np.linspace(0,1,41); C=np.c_[.020*np.sin(t*15.)*(.3+t),G+.64*t]; Q=rib(C,np.interp(t,[0,.1,.8,1],[.024,.030,.024,.001])); e=ed(Q)
    bl(M,'b',Q,ramp([(0,'#fff0a0'),(.006,'#ffc83c'),(.013,'#ff6a1c'),(.020,'#8a2a1a'),(.026,'#3a2228')],e),gloss=.6,emis=lambda V,N:ss(.018,.004,e(V))*.8,res=150,tris=1700)
@sw('bl_kappachi')
def _(M):
    t=np.linspace(0,1,17); C=curve(.60,.03,17); Q=rib(C,np.interp(t,[0,.12,.45,.8,1],[.016,.024,.048,.028,.001])); e=ed(Q); cx=lambda V:np.interp(V[:,1],C[:,1],C[:,0])
    bl(M,'b',Q,lambda V,N:lerp(lerp(ramp([(0,'#d8ffe0'),(.010,'#6fd89a'),(.035,'#2f9a72')],e)(V,N),srgb('#d0ffd8'),np.maximum(ss(.0035,.001,np.abs(V[:,0]-cx(V))),.75*ss(.0030,.0012,np.abs((V[:,1]-np.abs(V[:,0]-cx(V))*1.1)%.062-.031)))),srgb('#ffffff'),0*V[:,0]),kind='crystal',gloss=.9,emis=.16,T=.014)
    M.add('drop',ell((-.024,G+.40,.016),(.009,.011,.006)),'#e8fff6','crystal',(-.05,G+.37,0),(0,G+.43,.03),40,120,gloss=.95,emis=.2,ao=False)
@sw('bl_tsuchimaru')
def _(M):
    Q=[(-.030,G),(.030,G),(.040,G+.08),(.058,G+.22),(.066,G+.40),(.060,G+.52),(.030,G+.585),(-.020,G+.60),(-.046,G+.555),(-.040,G+.40),(-.046,G+.25),(-.034,G+.10)]; e=ed(Q); cracks=[cr(p,5,False) for p in ([(-.02,G+.06),(.012,G+.13),(-.010,G+.21),(.020,G+.30),(.004,G+.39),(.026,G+.47)],[(-.010,G+.21),(-.034,G+.27)],[(.020,G+.30),(.050,G+.34)],[(.004,G+.39),(-.022,G+.46),(-.016,G+.53)])]
    def dk(V): return np.min([np.linalg.norm(V[:,:2]-p,axis=1) for c in cracks for p in cr(c,3,False)],0)
    gl=lambda V:ss(.0060,.0030,dk(V))
    def col(V,N): c=np.tile(srgb('#8a6a4c'),(len(V),1))*(.78+.5*fbm(V,16.,2,3))[:,None]; c=lerp(c,srgb('#c8b89a'),ss(.010,.004,e(V))*.8); c=lerp(c,srgb('#6fa03a'),ss(.10,.03,V[:,1]-G+.05*noise3(V*40.,2))*.95); return lerp(c,srgb('#ffcf4a'),gl(V))
    bl(M,'b',Q,col,kind='stone',T=.022,k=.9,gloss=.25,emis=lambda V,N:gl(V)*.7,res=150,tris=2200,z=.04)
@sw('bl_takosuzume')
def _(M):
    y=G-.01; cs=[('#d8362e','#fff6e6'),('#fff6e6','#2f5fae'),('#d8362e','#ffc83c')]; K=[]
    for h,w in ((.22,.050),(.23,.044),(.25,.034)): K.append((y,h,np.array([(0,y),(w,y+h*.42),(0,y+h),(-w,y+h*.42)]))); y+=h-.022
    F=[slab(q,.010,.40) for _,_,q in K]
    def col(V,N):
        D=np.stack([psd(V[:,:2],q) for _,_,q in K]); j=D.argmin(0); C=np.zeros((len(V),3))
        for k,(y0,h,q) in enumerate(K): m=j==k; v=V[m]; c=lerp(np.tile(srgb(cs[k][0]),(len(v),1)),srgb(cs[k][1]),((v[:,0]*(v[:,1]-y0-h*.42))>0).astype(float)); C[m]=lerp(c,srgb('#e8b04a'),np.maximum(ss(.0065,.0045,-D[k][m]),ss(.0030,.0018,np.minimum(np.abs(v[:,0]),np.abs(v[:,1]-y0-h*.42)))))
        return C
    bl(M,'k',np.concatenate([q for _,_,q in K]),col,kind='plain',gloss=.55,f=lambda P:np.min([g(P) for g in F],0))
@sw('bl_chochinbo')
def _(M):
    t=np.linspace(0,1,17); C=curve(.62,.03,17); Q=rib(C,np.interp(t,[0,.85,.93,1],[.030,.030,.022,.001])); f0=slab(Q,.022,1.0,.004); r=lambda V:np.abs((V[:,1]-G)%.052-.026)
    bl(M,'b',Q,lambda V,N:lerp(ramp([(0,'#ff9a3a'),(.4,'#ffc85a'),(1,'#fff2c0')],lambda V:(V[:,1]-G)/.62)(V,N),srgb('#4a2c22'),ss(.0195,.0215,r(V))),kind='glow',gloss=.35,emis=lambda V,N:.70*(1-ss(.0195,.0215,r(V))),res=170,tris=2600,z=.04,f=lambda P:f0(P)-.0035*ss(.017,.022,r(P))+.0015)
@sw('bl_kurohebi')
def _(M):
    t=np.linspace(0,1,41); C=np.c_[.026*np.sin(t*12.5)*(1-t*.35),G+.60*t]; Q=rib(C,np.interp(t,[0,.1,.85,1],[.022,.026,.022,.016])); Q=np.concatenate([Q[:41],[C[-1]+(.030,.055),C[-1]+(.003,.012),C[-1]+(-.030,.060)],Q[41:]]); e=ed(Q); cx=lambda V:np.interp(V[:,1],C[:,1],C[:,0])
    z=lambda V:np.abs((V[:,0]-cx(V))-.011*(2*np.abs((V[:,1]/.075)%1-.5)*2-1))
    bl(M,'b',Q,lambda V,N:lerp(lerp(np.tile(srgb('#251d38'),(len(V),1)),srgb('#a868ff'),ss(.0060,.0035,z(V))*(V[:,1]<G+.60)),srgb('#d8c0ff'),ss(.0060,.0030,e(V))),kind='metal',gloss=.85,emis=lambda V,N:np.maximum(ss(.0060,.0035,z(V))*(V[:,1]<G+.60)*.7,.12),res=160,tris=2000)
@sw('bl_ishikoma')
def _(M):
    Q=[(-.030,G),(.030,G),(.034,G+.30),(.036,G+.53),(.0,G+.60),(-.036,G+.53),(-.034,G+.30)]; e=ed(Q); sp=[spiral((0,G+.10+.135*k),.022,1.9,1 if k%2 else -1,36) for k in range(4)]; d=lambda V:np.min([np.linalg.norm(V[:,:2]-p,axis=1) for s in sp for p in s],0); f0=slab(Q,.020,1.1,.004)
    bl(M,'b',Q,lambda V,N:lerp(lerp(np.tile(srgb('#a4b0aa'),(len(V),1))*(.8+.4*fbm(V,20.,2,5))[:,None],srgb('#dfe8e2'),ss(.010,.004,e(V))),srgb('#3f8a78'),ss(.0052,.0030,d(V))),kind='stone',gloss=.35,emis=lambda V,N:ss(.0052,.003,d(V))*.35,res=170,tris=2600,z=.04,f=lambda P:f0(P)+.0025*ss(.0055,.002,d(P)))
@sw('bl_toribi')
def _(M):
    t=np.linspace(0,1,49); C=curve(.64,.07,49); w=np.interp(t,[0,.12,.5,.85,1],[.012,.034,.048,.032,.001]); saw=(t*9)%1; W=np.c_[w*(1-.26*(1-saw)*(t>.1)*(t<.95)),w*(1-.26*(1-((t*9+.45)%1))*(t>.1)*(t<.95))]; Q=rib(C,W); e=ed(Q); cx=lambda V:np.interp(V[:,1],C[:,1],C[:,0])
    bl(M,'b',Q,lambda V,N:lerp(lerp(ramp([(0,'#b8201c'),(.45,'#f0522a'),(.8,'#ff9a32'),(1,'#ffe07a')],lambda V:(V[:,1]-G)/.64)(V,N),srgb('#ffd86a'),.55*ss(.004,.0015,np.abs((V[:,1]-np.abs(V[:,0]-cx(V))*1.5)%.0237-.0118))),srgb('#fff2c8'),ss(.0055,.003,np.abs(V[:,0]-cx(V)))),kind='plain',gloss=.6,emis=.16,res=160,tris=2200,T=.012)
@sw('bl_namazubo')
def _(M):
    Q=[(-.026,G),(.030,G),(.062,G+.21),(.030,G+.20),(.070,G+.42),(.036,G+.41),(.040,G+.66),(-.030,G+.36),(.004,G+.37),(-.044,G+.15),(-.008,G+.16)]; e=ed(Q)
    bl(M,'b',Q,ramp([(0,'#fff6b0'),(.006,'#ffd23c'),(.0095,'#ffb41e'),(.0115,'#2a3a72'),(.03,'#3f55a0')],e),kind='plain',T=.020,k=.8,gloss=.75,emis=lambda V,N:ss(.0115,.0095,e(V))*.6,res=150,tris=1500,z=.04)
@sw('bl_kamaita')
def _(M):
    t=np.linspace(0,1,21); a=t*1.55; C=np.c_[-.42*(1-np.cos(a))*.62,G+.42*np.sin(a)*1.28+.06*t]; Q=rib(C,np.c_[np.interp(t,[0,.3,1],[.014,.012,.001]),np.interp(t,[0,.3,.7,1],[.016,.024,.020,.001])]); e=ed(Q)
    bl(M,'b',Q,lambda V,N:lerp(ramp([(0,'#ffffff'),(.0055,'#d8fff8'),(.0075,'#4fc8bc'),(.014,'#1f8f90'),(.02,'#187a80')],e)(V,N),srgb('#c8fff4'),.8*ss(.0022,.001,np.abs(e(V)-.0110))),gloss=.8,emis=.04,res=150,tris=1400,T=.010)
@sw('bl_tsukiusa')
def _(M):
    t=np.linspace(0,1,21); C=np.c_[-.115*(1-np.sqrt(np.maximum(1-(t*1.0-.18)**2,0)))*1.9,G+.62*t]; Q=rib(C,np.c_[np.interp(t,[0,.45,1],[.016,.020,.001]),np.interp(t,[0,.45,.8,1],[.016,.040,.026,.001])]); e=ed(Q); rg=np.random.default_rng(3); st=[(np.interp(y,C[:,1],C[:,0])+rg.uniform(-.010,.020),y) for y in np.linspace(G+.07,G+.50,9)]; d=lambda V:np.min([np.abs(V[:,0]-x)+np.abs(V[:,1]-y)-(.004+.004*(i%3==0)) for i,(x,y) in enumerate(st)],0)
    bl(M,'b',Q,lambda V,N:lerp(lerp(ramp([(0,'#fff6d0'),(.0065,'#ffe9a0'),(.0085,'#93a6f0'),(.020,'#5a70d8'),(.034,'#4356b8')],e)(V,N),srgb('#3a4aa8'),ss(.45,0,(V[:,1]-G)/.62)*.5),srgb('#fff3b0'),ss(.0015,-.0005,d(V))),gloss=.75,emis=lambda V,N:.10+.6*ss(.0015,-.0005,d(V)),res=150,tris=1500)
# ------------------------------------------------------------------ the seven legends
def puff(c,r,n,rg,sp=1.): return [ell(c+rg.normal(0,r*.55*sp,3)*A(1,.8,.6),(r*q,)*3) for q in rg.uniform(.55,1,n)]
@sw('lg_steam')
def _(M):
    y=grip(M,'#a8683a','#fff0d8','#e0a040',L=.20); L=.74; t=np.linspace(0,1,41); C=np.c_[.016*np.sin(t*9.)-.03*t*t,G+L*t]; w=np.interp(t,[0,.15,.6,.88,1],[.026,.038,.050,.030,.001]); Q=rib(C,np.c_[w*(1+.20*np.sin(t*34)*(t>.12)*(t<.93)),w*(1+.24*np.sin(t*26+1)*(t>.12)*(t<.93))]); e=ed(Q); cx=lambda V:np.interp(V[:,1],C[:,1],C[:,0]); sd=lambda V:ss(-.004,.004,V[:,0]-cx(V)-.006*np.sin(V[:,1]*60))
    hot=ramp([(0,'#fff0a0'),(.008,'#ffb02e'),(.022,'#ff5a1c'),(.04,'#d8301a')],e); wet=ramp([(0,'#f0fffb'),(.008,'#8af0d8'),(.022,'#2fb8a8'),(.04,'#1f7f98')],e)
    bl(M,'b',Q,lambda V,N:lerp(lerp(hot(V,N),wet(V,N),sd(V)[:,None] if False else sd(V)),srgb('#ffffff'),ss(.0060,.0025,np.abs(V[:,0]-cx(V)-.006*np.sin(V[:,1]*60)))),kind='crystal',gloss=.85,emis=.34,res=170,tris=2600,T=.016)
    # the bath bucket round its foot, and the steam that never leaves
    M.add('tub',Sub(cyl((0,G-.018,0),(0,G+.030,0),.056,.066,.004),cyl((0,G+.004,0),(0,G+.05,0),.048,.058,.004),.002),lambda V,N:lerp(np.tile(srgb('#c98a4a'),(len(V),1))*(.80+.30*(np.floor(np.arctan2(V[:,2],V[:,0])*3.2)%2))[:,None],srgb('#f0b84a'),ss(.0060,.004,np.abs(V[:,1]-G-.010))),'wood',(-.08,G-.03,-.08),(.08,G+.05,.08),90,1300,gloss=.35)
    M.add('water',cyl((0,G+.006,0),(0,G+.022,0),.050,.056,.002),'#8af0e0','crystal',(-.07,G-.01,-.07),(.07,G+.04,.07),60,300,gloss=.95,emis=.25,ao=False)
    rg=np.random.default_rng(7); P=[]
    for k,s in enumerate(np.linspace(.0,1,17)): a=s*9.5; P+=puff(A(np.cos(a)*(.078-.040*s)-.02*s,G+.055+.60*s,np.sin(a)*(.062-.028*s)),.020-.007*s,3,rg)
    M.add('steam',U(.012,*P),two('#ffffff','#d8f0f2',lambda V:.5+.5*np.sin(V[:,1]*50)),'plain',(-.13,G+.02,-.11),(.13,G+.72,.11),150,3400,gloss=.1,emis=.22,aor=.03)
    M.add('ember',ell((0,y-.014,0),(.022,.022,.022)),ramp([(-.02,'#8af0d8'),(-.002,'#fff'+'fff'),(.002,'#ffb02e'),(.02,'#ff5a1c')],lambda V:V[:,0]),'glow',(-.04,y-.05,-.04),(.04,y+.02,.04),50,300,emis=.5)
@sw('lg_mountain')
def _(M):
    y=grip(M,'#d8362e','#fff6e6','#e0a040',L=.20); rg=np.random.default_rng(5); segs=[(G+.035,.12,.050),(G+.175,.15,.062),(G+.350,.38,.074)]
    KQ=[]
    for k,(y0,h,w) in enumerate(segs):
        if k<2: Q=[(-w*.55,y0+.012),(.0,y0-.012),(w*.6,y0+.008),(w,y0+h*.55),(w*.78,y0+h*.92),(.1*w,y0+h),(-w*.7,y0+h*.90),(-w*.92,y0+h*.5)]
        else: Q=[(-w*.6,y0+.014),(0,y0-.014),(w*.66,y0+.010),(w,y0+.075),(w*.70,y0+.16),(w*.52,y0+.20),(w*.30,y0+.29),(.0,y0+h),(-w*.30,y0+.27),(-w*.55,y0+.17),(-w*.94,y0+.08)]
        KQ.append((y0,h,np.array(Q)))
        M.add(f'g{k}',cap((0,y0-.040,0),(0,y0+.0,0),.0075),'#ffe07a','glow',(-.02,y0-.06,-.02),(.02,y0+.02,.02),40,90,emis=.8,ao=False)
    F=[slab(q,.030,1.05,.004) for _,_,q in KQ]
    def col(V,N):
        D=np.stack([psd(V[:,:2],q) for _,_,q in KQ]); j=D.argmin(0); C=np.zeros((len(V),3))
        for k,(y0,h,q) in enumerate(KQ):
            m=j==k; v=V[m]; c=lerp(np.tile(srgb('#5f7290'),(len(v),1)),srgb('#93a8c4'),np.clip(fbm(v,18.,2,4)*1.2-.1,0,1)); c=lerp(c,srgb('#dfeaf6'),ss(.007,.004,-D[k][m])*.8)
            if k<2: c=lerp(lerp(c,srgb('#4f9434'),ss(.60,.64,(v[:,1]-y0)/h+.05*np.sin(v[:,0]*150))),srgb('#a8dc5a'),ss(.80,.84,(v[:,1]-y0)/h+.04*np.sin(v[:,0]*190)))
            else: r=v[:,1]-y0-.215+.026*np.abs(((v[:,0]+.01)*30)%1-.5)*2; c=lerp(lerp(c,srgb('#ffffff'),ss(-.002,.002,r)),srgb('#c8dcf4'),ss(-.002,.002,r)*ss(.003,.0,v[:,0]+.004*np.sin(v[:,1]*70))*.75)
            C[m]=c
        return C
    bl(M,'rock',np.concatenate([q for _,_,q in KQ]),col,kind='stone',gloss=.35,res=170,tris=2600,z=.045,f=lambda P:np.min([g(P) for g in F],0))
    for x,yy,s in((-.036,G+.168,.7),(.028,G+.162,.8),(-.044,G+.340,1.),(.042,G+.336,.8),(-.012,G+.342,.8)):
        for q in range(3): M.raw(f'p{x}{q}',sweep([A(x,yy+.012*q*s,.006),A(x,yy+(.012*q+.026)*s,.006)],np.array([.016-.004*q,.001])*s,np.array([.016-.004*q,.001])*s,2,A(1,0,0),seg=8,smooth=False),['#2f7a46','#3a8f50','#4aa35a'][q],'leaf',ao=False)
    Q=[(-.082,0),(0,.050),(.082,0),(0,-.050)]; plate(M,'kite',Q,lambda V,N:lerp(np.tile(srgb('#fff6e6'),(len(V),1)),srgb('#d8362e'),((V[:,0]*V[:,2])>0).astype(float)),kind='plain',t=.007,gloss=.4)
    s=np.linspace(0,1,60); a=s*4*2*np.pi; R=.060+.030*np.sin(s*3.); M.raw('string',tubeP(np.c_[np.cos(a)*R,G+.02+.44*s,np.sin(a)*.052],.0030,90,seg=5),'#fff6e6','cloth',emis=.15,ao=False)
    for m,c in((-1,'#d8362e'),(1,'#ffc83c')): C=cr([(0,y+.004),(m*.022,y-.06),(m*.004,y-.12),(m*.050,y-.18),(m*.036,y-.25)],5,False); M.raw(f'rib{m}',sweep(np.c_[C,m*.006+0*C[:,0]],.0024,.015,22,A(1,0,0),seg=6),lambda V,N,c=c:lerp(np.tile(srgb(c),(len(V),1)),srgb('#fff6e6'),((V[:,1]*24)%1<.28).astype(float)),'cloth',ao=False)
@sw('lg_river')
def _(M):
    y=grip(M,'#1f5f8a','#d8f4ff','#cfe0ff',L=.20); L=.76; t=np.linspace(0,1,31); C=np.c_[.022*np.sin(t*7.5)-.05*t*t,G+.03+L*t]; w=np.interp(t,[0,.2,.55,.85,1],[.022,.034,.046,.028,.001]); Q=rib(C,w); e=ed(Q); cx=lambda V:np.interp(V[:,1],C[:,1],C[:,0]); mc=A(np.interp(G+.47,C[:,1],C[:,0]),G+.47)
    md=lambda V:np.linalg.norm(V[:,:2]-mc,axis=1); cres=lambda V:ss(.0255,.0235,md(V))*ss(.0195,.0215,np.linalg.norm(V[:,:2]-mc-A(.011,.006),axis=1)); rip=lambda V:sum(ss(.0022,.0008,np.abs(md(V)-r)) for r in(.036,.050,.068,.092))
    flow=lambda V:ss(.0030,.0010,np.abs((V[:,0]-cx(V)-.012*np.sin(V[:,1]*48))%.022-.011))
    bl(M,'b',Q,lambda V,N:lerp(lerp(lerp(ramp([(0,'#ffffff'),(.007,'#b8f0ff'),(.018,'#4fb4ea'),(.045,'#1f5fb0')],e)(V,N),srgb('#a8e4ff'),flow(V)*.55),srgb('#eafaff'),np.clip(rip(V),0,1)*.85),srgb('#fff6c8'),cres(V)),kind='crystal',gloss=.97,emis=lambda V,N:.10+.8*cres(V),res=170,tris=2400,T=.017)
    # the bowl of the moon that holds it, and drops that never fall
    M.add('ring',lambda P:smax(np.abs(np.hypot(P[:,0],P[:,1]-G-.012)-.052)-.0085*np.clip(1.5-(P[:,1]-G-.012)/.052,.15,2),np.abs(P[:,2])-.013,.006),'#fff3c0','glow',(-.09,G-.07,-.03),(.09,G+.09,.03),100,900,emis=.45,gloss=.5,aor=.02)
    for i in range(9): a=i*2.4; s=.10+.07*i; p=A(np.cos(a)*(.075-.004*i)-.05*s*s,G+s,np.sin(a)*.045); r=.0065+.004*((i*7)%3)/2; M.add(f'd{i}',lambda P,p=p,r=r:np.linalg.norm((P-p)*A(1,.8,1),axis=1)-r*(1-.4*np.clip((P[:,1]-p[1])/r/1.4,-1,1)),'#d8f6ff','crystal',p-.02,p+.02,34,80,gloss=.97,emis=.3,ao=False)
    e2=cord(M,y,'#cfe0ff',.03,.006); M.add('pearl',ell(e2-A(0,.016,0),(.019,.019,.019)),'#fffaf0','eye' if False else 'plain',e2-.05,e2+.02,50,300,gloss=.95,emis=.2)
@sw('lg_kiln')
def _(M):
    y=grip(M,'#5a2a1c','#ffb060','#8a4a2c',L=.20); L=.72; t=np.linspace(0,1,13); C=curve(L,.05,13); Q=rib(C,np.c_[np.interp(t,[0,.2,.6,.88,1],[.034,.046,.054,.040,.008]),np.interp(t,[0,.2,.6,.88,1],[.036,.052,.072,.048,.004])]); e=ed(Q)
    rg=np.random.default_rng(12); pts=np.array([(np.interp(yy,C[:,1],C[:,0])+rg.uniform(-.045,.062),yy) for yy in np.linspace(G,G+L,34)])
    def gap(V):
        d=np.linalg.norm(V[:,None,:2]-pts[None],axis=2); d.partition(1,axis=1); return d[:,1]-d[:,0]
    f0=slab(Q,.030,1.3,.006); gl=lambda V:ss(.0095,.0045,gap(V))
    bl(M,'b',Q,lambda V,N:lerp(lerp(np.tile(srgb('#b8623c'),(len(V),1))*(.72+.5*fbm(V,14.,2,3))[:,None],srgb('#5a2a22'),ss(.035,.0,V[:,1]-G)*.6),ramp([(0,'#ff5a1c'),(.5,'#ffb02e'),(1,'#fff3b0')],lambda V:ss(.0095,.0,gap(V)))(V,N),gl(V)),kind='stone',gloss=.45,emis=lambda V,N:gl(V)*.95,res=190,tris=4200,z=.05,f=lambda P:f0(P)+.0060*ss(.0095,.002,gap(P)))
    M.add('mouth',lambda P:smax(np.abs(np.hypot(P[:,0]/1.25,P[:,2])-.046)-.012,np.abs(P[:,1]-G)-.020,.012),lambda V,N:np.tile(srgb('#8a4a2c'),(len(V),1))*(.8+.4*fbm(V,20.,2,1))[:,None],'stone',(-.09,G-.05,-.08),(.09,G+.05,.08),90,1100,gloss=.5)
    M.add('core',ell((0,G+.004,0),(.046,.012,.036)),'#ffe07a','glow',(-.07,G-.03,-.06),(.07,G+.04,.06),50,260,emis=.95,ao=False)
    # tanuki ears of clay and a flame tail
    for m in(-1,1): M.add(f'ear{m}',U(.006,ell((m*.070,G+.026,0),(.020,.024,.013))),two('#8a4a2c','#ffb060',lambda V,m=m:ss(.010,.006,np.hypot(V[:,0]-m*.070,V[:,1]-G-.026))*(V[:,2]>.006)),'stone',(m*.07-.04,G-.02,-.03),(m*.07+.04,G+.07,.03),50,260,gloss=.4,aor=.02)
    M.add('fl',U(.008,ell((0,y-.018,0),(.022,.022,.018)),cap((.004,y-.03,0),(-.006,y-.066,0),.010),cap((-.012,y-.024,0),(-.024,y-.046,0),.006),cap((.014,y-.024,0),(.024,y-.050,0),.006)),ramp([(-.07,'#d8301a'),(-.04,'#ff7a22'),(-.01,'#ffe87a')],lambda V:V[:,1]-y),'glow',(-.05,y-.09,-.04),(.05,y+.02,.04),70,600,emis=.8,ao=False)
@sw('lg_string')
def _(M):
    y=grip(M,'#3a4a9a','#ffe9a8','#e8c25a',L=.20); L=.78; t=np.linspace(0,1,19); C=curve(L,.045,19); Q=rib(C,np.interp(t,[0,.5,.9,1],[.017,.021,.015,.001])); e=ed(Q)
    bl(M,'b',Q,lambda V,N:lerp(ramp([(0,'#ffffff'),(.0045,'#dfe8ff'),(.0060,'#4a5ac8'),(.02,'#26317a')],e)(V,N),srgb('#ffe9a8'),ss(.88,.93,(V[:,1]-G)/L)),gloss=.9,emis=.2,res=150,tris=1100,T=.012)
    tip=A(C[-1][0],C[-1][1]-.035,0); M.add('moon',lambda P:Sub(lambda q:smax(np.linalg.norm(q[:,:2]-tip[:2]-A(-.004,0),axis=1)-.062,np.abs(q[:,2])-.012,.010),lambda q:np.linalg.norm(q[:,:2]-tip[:2]-A(.026,.014),axis=1)-.050,.004)(P),'#fff0b0','glow',tip-A(.08,.08,.03),tip+A(.08,.08,.03),110,900,emis=.6,gloss=.4,aor=.02)
    # a big kite for a guard; its string winds up the blade with stars tied in it
    Q2=[(0,G-.055),(.090,G+.020),(0,G+.145),(-.090,G+.020)]; ym=G+.020
    M.add('kite',lambda P:slab(Q2,.007,.4)(P-A(0,0,-.004)),lambda V,N:lerp(lerp(lerp(np.tile(srgb('#d8362e'),(len(V),1)),srgb('#fff6e6'),((V[:,0]*(V[:,1]-ym))>0).astype(float)),srgb('#fff0b0'),ss(.0245,.0225,np.linalg.norm(V[:,:2]-A(0,ym+.004),axis=1))),srgb('#e8a83c'),ss(.007,.004,ed(Q2)(V))),'plain',(-.11,G-.07,-.03),(.11,G+.17,.03),130,900,gloss=.5,aor=.03)
    s=np.linspace(0,1,80); a=s*5*2*np.pi; cx=np.interp(G+.10+.58*s,C[:,1],C[:,0]); SP=np.c_[cx+np.cos(a)*(.050-.016*s),G+.10+.58*s,np.sin(a)*(.040-.012*s)]; M.raw('string',tubeP(SP,.0030,120,seg=5),'#ffe9a8','glow',emis=.5,ao=False)
    for i in range(7):
        p=SP[int(8+i*10.5)]; q=np.array([(np.cos(k*np.pi/5+np.pi/2)*(.017 if k%2==0 else .0075),np.sin(k*np.pi/5+np.pi/2)*(.017 if k%2==0 else .0075)) for k in range(10)]); M.add(f'st{i}',lambda P,p=p,q=q:slab(q,.005,.6)(P-p),['#fff3b0','#ffffff','#bcd0ff'][i%3],'glow',p-.024,p+.024,44,90,emis=.7,ao=False)
    C2=cr([(0,y+.004),(.026,y-.06),(.004,y-.12),(.050,y-.18),(.030,y-.26)],5,False); M.raw('tail',sweep(np.c_[C2,0*C2[:,0]],.0024,.014,24,A(1,0,0),seg=6),lambda V,N:lerp(np.tile(srgb('#3a4a9a'),(len(V),1)),srgb('#ffe9a8'),((V[:,1]*24)%1<.28).astype(float)),'cloth',ao=False)
@sw('lg_swallowed')
def _(M):
    y=grip(M,'#2a1f3a','#b89aff','#6a5a98',L=.20); L=.72; t=np.linspace(0,1,25); C=np.c_[-.115*(1-np.sqrt(np.maximum(1-(t-.18)**2,0)))*1.8,G+L*t]; Q=rib(C,np.c_[np.interp(t,[0,.45,1],[.016,.020,.001]),np.interp(t,[0,.45,.8,1],[.018,.040,.026,.001])]); e=ed(Q)
    bl(M,'b',Q,ramp([(0,'#fff8dc'),(.010,'#fff0b8'),(.014,'#cdd6ff'),(.034,'#7f92e8')],e),gloss=.8,emis=.28,res=150,tris=1300)
    s=np.linspace(0,1,90); a=.4+s*3.05*2*np.pi; cx=np.interp(G-.02+.60*s,C[:,1],C[:,0]); R=np.interp(s,[0,.2,.8,1],[.052,.054,.046,.052]); SP=np.c_[cx+np.cos(a)*R,G-.02+.60*s,np.sin(a)*R*.72]; r=np.interp(s,[0,.12,.5,.9,1],[.003,.012,.018,.016,.014])
    zz=lambda V:ss(.30,.60,np.sin(V[:,1]*150+np.arctan2(V[:,2],V[:,0])*3)*.5+.5)
    M.raw('snake',sweep(SP,r,r,150,A(0,1,0),seg=10),lambda V,N:lerp(np.tile(srgb('#1f182e'),(len(V),1)),srgb('#9a5aff'),ss(.80,.92,np.sin(V[:,1]*120+2*np.sin(np.arctan2(N[:,2],N[:,0])*3))*.5+.5)),'scale',gloss=.8,emis=.10,aor=.02)
    h=SP[-1]+A(0,.030,0); hx=A(C[-1][0]*.55,h[1]+.035,.0)
    M.add('head',Sub(U(.014,ell(h+A(-.004,.010,0),(.036,.034,.032)),cap(h+A(.004,.02,.0),h+A(.030,.066,0),.018),cap(h+A(-.016,.014,0),h+A(-.040,.052,0),.015)),ell(h+A(-.004,.060,0),(.026,.036,.04)),.006),lambda V,N:lerp(np.tile(srgb('#241b36'),(len(V),1)),srgb('#d8486a'),ss(.032,.026,np.linalg.norm((V-h-A(-.004,.060,0))/A(1,1.35,1.4),axis=1))),'scale',h-A(.08,.05,.06),h+A(.08,.12,.06),110,1500,gloss=.8,aor=.03)
    M.add('eyes',U(0,*[ell(h+A(.026,.030,m*.017),(.0085,.0095,.006)) for m in(-1,1)],*[ell(h+A(-.026,.026,m*.017),(.0085,.0095,.006)) for m in(-1,1)]),'#ffdf4a','glow',h-.06,h+.08,80,400,emis=.9,ao=False)
    M.add('ball',ell(h+A(-.005,.062,0),(.023,.023,.023)),lambda V,N:lerp(np.tile(srgb('#fff6d0'),(len(V),1)),srgb('#e0d0a0'),ss(.45,.65,fbm(V,60.,2,2))),'glow',h-.0,h+.11,60,500,emis=.85,ao=False)
    M.add('gem',lambda P:np.abs(P-A(0,y-.016,0)).sum(1)-.034,'#c9a8ff','crystal',(-.05,y-.06,-.05),(.05,y+.03,.05),40,60,gloss=.95,emis=.45)
@sw('lg_kizuna')
def _(M):
    y=grip(M,'#e0392d','#fff8e8','#f0b84a',L=.21); L=.80; t=np.linspace(0,1,21); C=curve(L,.07,21,G+.02); Q=rib(C,np.c_[np.interp(t,[0,.2,.7,.92,1],[.022,.024,.026,.018,.001]),np.interp(t,[0,.2,.7,.92,1],[.024,.032,.038,.026,.001])]); e=ed(Q); cx=lambda V:np.interp(V[:,1],C[:,1],C[:,0])
    line=lambda V:ss(.0045,.0025,np.abs(V[:,0]-cx(V)+.006+.007*np.sin(V[:,1]*42)))
    bl(M,'b',Q,lambda V,N:lerp(ramp([(0,'#fff6dc'),(.0085,'#fff0c8'),(.0105,'#ffc850'),(.016,'#ffb02e'),(.030,'#ff9a2a')],e)(V,N),srgb('#fffbe8'),line(V)),gloss=.8,emis=lambda V,N:.16+.6*line(V),res=170,tris=1800,T=.015)
    # two tails cross to make the guard: one amber, one white and gold
    for m,(c1,c2) in((1,('#ef8a2e','#fff3dc')),(-1,('#ffffff','#ffcf5a'))):
        P=cr([(-m*.020,G-.026),(m*.030,G-.012),(m*.080,G+.010),(m*.104,G+.060),(m*.078,G+.105)],6,False); w=np.interp(np.linspace(0,1,len(P)),[0,.25,.6,.88,1],[.010,.019,.027,.015,.001]); M.raw(f'tail{m}',sweep(np.c_[P,m*.010+0*P[:,0]],w*.9,w,36,A(0,0,1),seg=12),two(c1,c2,lambda V,m=m:ss(G+.052,G+.066,V[:,1]+.006*np.sin(V[:,0]*300))),'fur',gloss=.12,emis=.06,aor=.03)
    M.add('boss',lambda P:smax(np.hypot(P[:,0],P[:,1]-G)-.026,np.abs(P[:,2])-.026,.010),lambda V,N:lerp(np.tile(srgb('#f0b84a'),(len(V),1)),srgb('#e0392d'),ss(.0165,.0145,np.hypot(V[:,0],V[:,1]-G))),'metal',(-.05,G-.05,-.05),(.05,G+.05,.05),70,600,gloss=.75)
    # the red thread, up the blade, with a bead for each ring
    s=np.linspace(0,1,70); a=s*3.4*2*np.pi+.6; yy=G+.075+.50*s; xx=np.interp(yy,C[:,1],C[:,0]); SP=np.c_[xx+np.cos(a)*.044,yy,np.sin(a)*.026]; M.raw('thread',tubeP(SP,.0046,130,seg=6),'#e8322a','cloth',gloss=.4,emis=.25,ao=False)
    for i,c in enumerate(('#ff6a2a','#3f9af0','#4fd0a0','#e0a040','#a88aff')): k=int(np.argmin(np.abs(a-(np.pi/2+2*np.pi*(.0+i*.68)-0)))); k=int(6+i*14.3); p=SP[k]; p=p+A(0,0,.004*np.sign(p[2])); M.add(f'bead{i}',lambda P,p=p:np.linalg.norm(P-p,axis=1)-.0135,c,'crystal',p-.022,p+.022,40,160,gloss=.95,emis=.45,ao=False)
    e2=cord(M,y,'#e8322a',.03,.0); 
    for m in(-1,1): M.raw(f'bow{m}',tubeP(np.c_[[m*.030*np.sin(q)*(1) for q in np.linspace(0,np.pi,12)],[e2[1]+.010+.018*np.sin(2*q) for q in np.linspace(0,np.pi,12)]],.0048,24,seg=6),'#e8322a','cloth',ao=False); M.raw(f'end{m}',tubeP([(0,e2[1]+.006),(m*.012,e2[1]-.030),(m*.018,e2[1]-.075)],.0046,8,seg=6),'#e8322a','cloth',ao=False); M.add(f'tas{m}',cap((m*.018,e2[1]-.080,0),(m*.019,e2[1]-.105,0),.0085),'#f0b84a','cloth',(m*.018-.02,e2[1]-.12,-.02),(m*.018+.02,e2[1]-.06,.02),36,120,ao=False)
def wide(M):   # a little broader than a real sword, so that its shape reads from far away
    k={'bl':1.28,'lg':1.14}.get(M.name[:2])
    if not k: return
    b=M.build
    def f():
        R=b(); R[0]=R[0]*A(k,1,1); N=R[1]*A(1/k,1,1); R[1]=N/np.linalg.norm(N,axis=1)[:,None]; return R
    M.build=f
if __name__=='__main__':
    for n in (sys.argv[1:] or S): M=Model(n); M.ground=False; M.top=0; S[n](M); wide(M); M.save()
    atlas()
