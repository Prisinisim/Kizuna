"""Sculpted heads. Units inside a head: 1 = half the head's height; face looks to +z."""
from kit import *
from atlas import CELL
def almond(cx,cy,w,hu,hl,tilt=.06,m=1,px=.12):
    """eye opening: returns field(x,y), upper(u), lower(u)"""
    up=lambda u:cy+tilt*(u/w)+hu*np.maximum(1-np.abs((u+px*w)/(w*(1+px)))**2.3,-1)*np.where(u<-px*w,1,1)
    dn=lambda u:cy+tilt*(u/w)-hl*np.maximum(1-np.abs((u-.15*w)/(w*(1+.15)))**2.2,-1)
    def f(P):
        u=(P[:,0]*m-cx); uc=np.clip(u,-w*1.02,w*1.02); y=P[:,1]; d=np.maximum(y-up(uc),dn(uc)-y); return np.maximum(d,np.abs(u)-w)*.75
    return f,up,dn
HD=dict(eye=(.335,-.17,.205,.150,.105),tilt=.035,brow=(.052,.050),browy=.0,browt=0.,jaw=1.,chin=1.,nose=1.,cheek=1.,skin='#eab593',skin2='#d9786a',hair='#1b1e33',iris='hero',mouth=.02,mw=.155,age=0.,lash=1.,lidc='#3a1c22',ears=1.,closed=False,lip='#b8605c')
def human(M,hd,hu,R=None,j='head',**kw):
    p={**HD,**kw}; R=np.eye(3) if R is None else R; hd=np.asarray(hd,float); ex,ey,ew,eu,el=p['eye']; J=p['jaw']
    W=lambda f:(lambda P:f((P-hd)@R/hu)*hu); L=lambda V:(V-hd)@R/hu; G=lambda V:np.asarray(V,float)*hu@R.T+hd
    # skull and face masses
    f0=U(.30,ell((0,.24,-.10),(.79,.76,.87)),ell((0,-.20,.18),(.655*J,.64,.56)))
    jaw=U(.10,*[cap((m*.44*J,-.46,.04),(m*.15,-.815,.42),.185,.150) for m in(-1,1)],ell((0,-.80,.44),(.20*p['chin'],.155,.16)))
    f1=U(.26,f0,jaw); f1=U(.20,f1,ell((0,.24,.34),(.58,.42,.42)),*[ell((m*.40*J,-.38,.40),(.24*p['cheek'],.20,.22)) for m in(-1,1)])
    f1=Sub(f1,U(.1,*[ell((m*ex,ey+.0,.93),(.27,.18,.24)) for m in(-1,1)]),.16)                     # sockets
    f1=U(.10,f1,*[tube([(m*.10,ey+eu+.10,.70),(m*ex,ey+eu+.155,.70),(m*(ex+.24),ey+eu+.10,.545)],[.030,.045,.02],9) for m in(-1,1)])   # brow bone
    ns=p['nose']; nose=U(.07,tube([(0,ey+.10,.655),(0,ey-.06,.745),(0,ey-.20,.835),(0,ey-.265,.875)],[.045*ns,.048*ns,.058*ns,.062*ns],10),*[ell((m*.062*ns,ey-.285,.775),(.052*ns,.044,.065)) for m in(-1,1)])
    f1=U(.085,f1,nose); f1=Sub(f1,U(0,*[ell((m*.040*ns,ey-.335,.815),(.022*ns,.014,.03)) for m in(-1,1)]),.02)
    my=-.585; mw=p['mw']; zf=lambda x,y:surf_z(f1,np.asarray(x,float),np.asarray(y,float),1.2)
    mx=np.linspace(-mw,mw,9); cu=p['mouth']; ml=np.stack([mx,my+cu*(np.abs(mx/mw)**2)*1.3-.012*np.exp(-(mx/.03)**2),0*mx],1); mz=zf(ml[:,0],ml[:,1])[:,2]
    ul=tube(np.c_[mx,ml[:,1]+.026+.010*np.cos(mx/mw*4.5)*(np.abs(mx)<mw*.7),mz-.018],[.006,.020,.031,.026,.031,.020,.006],18); ll=tube(np.c_[mx*.80,ml[:,1]-.036,mz-.020],[.006,.027,.036,.038,.036,.027,.006],18)
    f2=U(.035,f1,ul,ll); f2=Sub(f2,tube(np.c_[mx,ml[:,1],mz+.014],[.004,.013,.014,.014,.013,.004],18),.012); f2=Sub(f2,ell((0,my-.125,.78),(.13,.035,.05)),.07)
    f2=Sub(f2,cap((0,ey-.36,.87),(0,my+.055,.86),.016),.05)
    ears=[]
    if p['ears']:
        for m in(-1,1):
            Re=rot('y',m*-28)@rot('z',m*-8); e=ell((m*.775,-.13,-.02),(.075,.225,.145),Re); e=Sub(e,ell((m*.845,-.10,.03),(.055,.155,.09),Re),.04); e=U(.03,e,ell((m*.80,-.14,.075),(.035,.055,.03))); ears.append(e)
    f3=U(.05,f2,*ears) if ears else f2
    al=[almond(ex,ey,ew,eu,el,p['tilt'],m)[0] for m in(-1,1)]; _,up,dn=almond(ex,ey,ew,eu,el,p['tilt'])
    openf=lambda P:np.maximum(np.minimum(al[0](P),al[1](P)),.48-P[:,2])
    if p['closed']: skinf=f3
    else: skinf=Sub(f3,openf,.018)
    # upper lid: a soft fold that overhangs the eye, and a thin lower lid
    us=np.linspace(-ew*.99,ew*.99,13); lids=[]; lash=[]; low=[]; crease=[]
    for m in(-1,1):
        yu=up(us); q=surf_z(f2,m*(ex+us),yu,1.2); lids.append(tube(q+A(0,.018,-.006),[.012,.024,.030,.030,.026,.014],20)); 
        cq=surf_z(f2,m*(ex+us*1.03),yu+.058+.015*(1-(us/ew)**2),1.2); crease.append(tube(cq+A(0,0,.002),[.002,.009,.010,.010,.008,.002],20))
        yl=dn(us) if not p['closed'] else yu-.05; q2=surf_z(f2,m*(ex+us),yl,1.2); low.append(tube(q2+A(0,-.012,-.010),[.008,.015,.018,.016,.010],20))
        lk=p['lash']; t=np.linspace(0,1,13); wing=np.array([[m*(ex+ew*1.0+.045),up(ew)+.030,q[-1][2]-.045]]); pts=np.vstack([q+A(0,-.002,.013)+A(m*.0,.0,.0),wing]); lash.append(lock(pts,.026*lk,.017*lk,(0,1,.5),n=26,prof=(.25,.75,1.05,1.2,1.35,1.3,.9,.05)))
    if not p['closed']: skinf=Sub(U(.022,skinf,*lids,*low),U(0,*crease),.012)
    else: skinf=Sub(skinf,U(0,*[tube(surf_z(f2,m*(ex+us),ey-.03-.05*(1-(us/ew)**2)*(1),1.2),[.004,.012,.014,.012,.004],16) for m in(-1,1)]),.02)
    if p['age']:
        a=p['age']; gr=[]
        for m in(-1,1):
            q=surf_z(f2,np.array([m*.125,m*.20,m*.235]),np.array([ey-.27,ey-.36,my-.0]),1.2); gr.append(tube(q,[.006,.014*a,.006],12))
            q=surf_z(f2,np.array([m*(ex-.16),m*ex,m*(ex+.18)]),np.array([ey-el-.045,ey-el-.095,ey-el-.05]),1.2); gr.append(tube(q,[.004,.012*a,.004],12))
        for k in(0,1): q=surf_z(f2,np.linspace(-.28,.28,5),ey+.50+.10*k+.02*np.cos(np.linspace(-3,3,5)),1.2); gr.append(tube(q,[.003,.010*a,.003],12))
        skinf=Sub(skinf,U(0,*gr),.02)
    sk,s2,lip=srgb(p['skin']),srgb(p['skin2']),srgb(p['lip'])
    def col(V,N):
        l=L(V); C=np.tile(sk,(len(V),1)); a=lambda c,r:ss(1,0,np.linalg.norm((l*np.sign([1,1,1])-A(*c))/A(*r),axis=1)); ax=np.c_[np.abs(l[:,0]),l[:,1:]]; b=lambda c,r:ss(1,0,np.linalg.norm((ax-A(*c))/A(*r),axis=1))
        C=lerp(C,s2,.50*b((.40,-.40,.62),(.27,.20,.32))); C=lerp(C,s2,.34*a((0,ey-.27,.88),(.13,.11,.16))); C=lerp(C,s2,.55*b((.80,-.12,.03),(.13,.26,.2))); C=lerp(C,s2,.25*b((ex,ey+eu+.05,.68),(.27,.10,.2)))
        C=lerp(C,s2,.20*a((0,-.86,.55),(.22,.14,.2))); C=lerp(C,sk*.80,.5*ss(-.62,-.95,l[:,1])*ss(.3,-.1,l[:,2]))
        lp=np.minimum(ul(l),ll(l)); C=lerp(C,lip,.72*ss(.016,-.012,lp)*(np.abs(l[:,0])<mw*1.1)); C=lerp(C,srgb('#5a1f2a'),.85*ss(.014,.004,np.abs(l[:,1]-np.interp(l[:,0],mx,ml[:,1])))*(np.abs(l[:,0])<mw)*(l[:,2]>.6)*ss(.0,-.010,l[:,2]-np.interp(l[:,0],mx,mz)-.004))
        cr=U(0,*crease)(l); C=lerp(C,srgb('#8a4a48'),.55*ss(.014,.0,cr)*(l[:,2]>.3)); lo_=U(0,*low)(l); C=lerp(C,s2,.45*ss(.02,.0,lo_)*(l[:,2]>.3)); return C
    M.add('face',W(skinf),col,'skin',G((-1.0,-1.05,-.95)) if np.allclose(R,np.eye(3)) else hd-hu*1.4,G((1.0,1.05,1.05)) if np.allclose(R,np.eye(3)) else hd+hu*1.4,150,p.get('tris',4200),gloss=lambda V,N:.30+.35*ss(.016,-.01,np.minimum(ul(L(V)),ll(L(V)))),j=j,aor=.10*hu/.158)
    if not p['closed']:
        for i,m in enumerate((-1,1)):
            zc=surf_z(f2,np.array([m*ex]),np.array([ey]),1.2)[0,2]; eb=ell((m*(ex-.01),ey,zc-.31),(.33,.30,.285)); (V,N,F),uv=patch(eb,m*ex,ey+.01,.27,.2025,CELL[p['iris']],15,1.2); N=N*A(.7,.7,1); N/=np.linalg.norm(N,axis=1,keepdims=True)
            V2=G(V); shd=.42+.58*ss(up(m*V[:,0]-ex),up(m*V[:,0]-ex)-.13,V[:,1]); M.raw('eye',(V2,N@R.T,F),np.tile(shd[:,None],(1,3)),'eye',gloss=.95,j=j,uv=uv,ao=False)
        M.add('lash',W(U(0,*lash)),p['lidc'],'plain',G((-.75,ey-.1,.2)),G((.75,ey+.35,1.0)),120,900,gloss=.3,j=j,ao=False)
    bw,bh=p['brow']
    if bw:
        br=[]
        for m in(-1,1):
            t=np.linspace(0,1,8); x=m*(.115+.44*t); y=ey+eu+.155+p['browy']+.075*np.sin(t*2.2)-.03*t+p['browt']*(.5-t)*(-1); q=surf_z(f2,x,y,1.2); br.append(lock(q+A(0,0,.006),bw,.022,(0,.15,1),n=20,prof=(.55,1,1.05,.9,.6,.08)))
        M.add('brow',W(U(0,*br)),p.get('browc',p['hair']),'hair',G((-.75,ey,.1)),G((.75,ey+.6,1.0)),110,600,gloss=.3,j=j,ao=False)
    return dict(W=W,L=L,G=G,f=f2,H=lambda *v:G(np.asarray([v],float))[0],p=p,up=up)
