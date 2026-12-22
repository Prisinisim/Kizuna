"""The three spirit masks (kite, kappa, moon rabbit), worn on the side of the head, and the paper kite that carries you.
Each mask is modelled at the origin looking along +z, about .4 high."""
import os; os.environ.setdefault('Q','.8'); os.environ.setdefault('J','1')
import sys
from kit import *
Z=.20; H_=srgb
def face(R=(.80,.92,.62),chin=(.44,.40,.52),cy=-.42):
    a=lambda g:U(.12,ell((0,-.02,-.25),tuple(r+g for r in R)),ell((0,cy,-.10),tuple(r+g for r in chin)))
    s=Shell(a(0),.05); return (lambda P:smax(s(P),-P[:,2]-.12,.03)),a(.055)
def on(sf,x,y,off=.0): x,y=np.atleast_1d(np.asarray(x,float)),np.atleast_1d(np.asarray(y,float)); return surf_z(sf,x,y,1.6)+A(0,0,off)
def S(f): return lambda P:f(P/Z)*Z
def add(M,n,f,col,lo,hi,res=90,tris=2200,gloss=.45,kind='plain',**k): M.add(n,S(f),col,kind,A(*lo)*Z,A(*hi)*Z,res,tris,gloss=gloss,ao=False,**k)
def raw(M,n,m,col,gloss=.35,kind='plain',**k): V,N,F=m; M.raw(n,(V*Z,N,F),col,kind,gloss=gloss,ao=False,**k)
def line(sf,x,y,w,prof=(.3,1,1.15,1,.3),off=.012,n=14): return clump(on(sf,x,y,off),w,w*.7,(0,0,1),prof,n=n,m=6)
def tile(c,n): return np.tile(H_(c),(n,1))
def cord(M,c):   # a red cord tied at both sides
    for m in(-1,1): raw(M,'cord',tube_([(m*.74,.10,-.18),(m*.88,.02,-.40),(m*.84,-.16,-.62)],.045),c,.2,'cloth'); raw(M,'tie',ballm((m*.80,.08,-.16),.085),c,.2,'cloth')
def tube_(p,r):
    V,N,F=clump(p,r,r,(0,0,1),(1,1,1,1),n=10,m=7,bulge=1.6); return V,N,F
def ballm(c,r):
    f=ell(c,(r,r,r)); V,N,F=mesh(f,A(*c)-r*1.4,A(*c)+r*1.4,10); return V,N,F
def base(n): M=Model(n); M.ground=False; M.top=0; M.info={}; return M
INK='#33202a'
def cut_ell(cx,cy,rx,ry,m): return lambda V:1-np.hypot((V[:,0]/Z*m-cx)/rx,(V[:,1]/Z-cy)/ry)
def spot(sf,x,y,rx,ry,off=.0,h=.02):   # a round of paint, laid on as its own thin dome
    a=np.linspace(0,2*np.pi,25)[:-1]; rr=np.array([.0,.45,.8,1.]); P=[];F=[]
    for r in rr: P.append(on(sf,x+rx*r*np.cos(a),y+ry*r*np.sin(a),off+h*(1-r**4)-.004))
    P=np.vstack(P); k=len(a)
    for i in range(len(rr)-1):
        for j in range(k): p,q=i*k+j,i*k+(j+1)%k; F+=[(p,p+k,q+k),(p,q+k,q)]
    F=np.array(F); g=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]); F[g[:,2]<0]=F[g[:,2]<0][:,::-1]; g[g[:,2]<0]*=-1
    F=F[np.linalg.norm(g,axis=1)>1e-9]; N=np.zeros_like(P)
    g=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]])
    for c in range(3): np.add.at(N,F[:,c],g)
    N[:k]=N[:k].sum(0); return P,N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9),F
def kite():
    M=base('msk_kite'); sh,sf=face((.80,.84,.60),(.42,.34,.46))
    cap=lambda V:V[:,1]/Z-(.36+.55*np.abs(np.abs(V[:,0]/Z)-.36)**1.5-.10*np.exp(-(V[:,0]/Z/.12)**2)); ch=[cut_ell(.56,-.12,.13,.12,m) for m in(-1,1)]; bib=cut_ell(0,-.55,.12,.18,1)
    back=lambda c:lambda V,N:lerp(tile(c,len(V)),H_('#a98c62'),(V[:,2]/Z<-.09)*.6)
    add(M,'mask',sh,back('#fff7e6'),(-1.05,-1.05,-.35),(1.05,1.05,.75),110,2200)
    big=lambda P:U(.12,ell((0,-.02,-.25),(.80+.085,.84+.085,.60+.085)),ell((0,-.42,-.10),(.52,.42,.54)))(P)
    add(M,'cap',Int(Shell(big,.03),lambda P:smax(-P[:,2]-.12,-(P[:,1]-(.36+.42*np.abs(np.abs(P[:,0])-.36)**1.5-.10*np.exp(-(P[:,0]/.12)**2))),.03),.03),'#b5602c',(-1.1,.1,-.35),(1.1,1.15,.75),120,2200)
    raw(M,'cheek',join([spot(sf,m*.55,-.13,.125,.115) for m in(-1,1)]),'#4a2c22')
    add(M,'beak',U(.04,ell((0,-.15,.56),(.11,.075,.20),rot('x',16))),lambda V,N:lerp(tile('#f9b62f',len(V)),H_('#d97f16'),ss(-.16,-.21,V[:,1]/Z)*.8),(-.3,-.4,.2),(.3,.1,.95),44,500,.6)
    L=[]
    for m in(-1,1): e=np.linspace(-1,1,7); L.append(line(sf,m*.33+e*.15,.02+.12*(1-e*e),.048))
    raw(M,'eyes',join(L),INK)
    for x,h,t in((-.08,.34,24),(.08,.34,-24),(0,.42,0)): d=rot('z',t)@A(0,1,0); p=A(x,.76,-.05); raw(M,'crest',clump([p,p+d*h*.5,p+d*h+A(0,0,-.08)],.08,.05,(0,0,1),(.7,1.,.9,.5,.02),n=10,m=7),'#8c4520',.4)
    u=np.array([-1,-.86,-.6,-.35,-.12,0,.12,.35,.6,.86,1]); n=len(u)-1; P=[];C=[];F=[]   # the little paper kite behind the face, painted square by square
    for i in range(n):
        for j in range(n):
            q=[(u[i],u[j]),(u[i+1],u[j]),(u[i+1],u[j+1]),(u[i],u[j+1])]; uc,vc=(u[i]+u[i+1])/2,(u[j]+u[j+1])/2; k=len(P)
            for a_,b_ in q: P.append(((a_-b_)*.78,(a_+b_)*.80+.10,-.24-.10*abs(a_-b_)))
            e=max(abs(uc),abs(vc)); c='#fff7e6' if e>.86 else '#e23d2e' if uc>.12 and vc>.12 else '#2f62c4' if uc<-.12 and vc<-.12 else '#ffd042' if uc*vc<0 and min(abs(uc),abs(vc))>.12 else '#fff7e6'; C+=[H_(c)]*4; F+=[(k,k+1,k+2),(k,k+2,k+3)]
    P=np.array(P);F=np.array(F);N=np.tile(A(0,0,1.),(len(P),1)); raw(M,'paper',(np.vstack([P,P-A(0,0,.02)]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+len(P)])),np.vstack([np.array(C),np.array(C)*.8]),.2,'cloth')
    for a_,b_ in (((-1,-1),(1,1)),((-1,1),(1,-1))): raw(M,'rod',tube_([((q[0]-q[1])*.78,(q[0]+q[1])*.80+.10,-.29-.10*abs(q[0]-q[1])) for q in(a_,(0,0),b_)],.03),'#9a6a35',.3,'wood')
    cord(M,'#d8392b'); return M
def kappa():
    M=base('msk_kappa'); sh,sf=face((.86,.82,.62),(.54,.36,.50),-.34); bl=[cut_ell(.58,-.20,.15,.10,m) for m in(-1,1)]
    def col(V,N):
        C=lerp(tile('#4fcfb0',len(V)),H_('#2fae95'),ss(-.1,.8,V[:,1]/Z)*.6)
        return lerp(C,H_('#22786a'),(V[:,2]/Z<-.09)*.6)
    add(M,'mask',sh,col,(-1.08,-1.02,-.35),(1.08,1.02,.75),110,2600,.55); raw(M,'blush',join([spot(sf,m*.57,-.20,.14,.09) for m in(-1,1)]),'#ff9f8c')
    bk=U(.05,ell((0,-.28,.44),(.36,.14,.26)),ell((0,-.40,.38),(.28,.09,.20))); lip=lambda V:-.345-V[:,1]/Z; add(M,'beak',bk,lambda V,N:lerp(tile('#ffd042',len(V)),H_('#e89a1e'),(lip(V)>0)*.95),(-.5,-.6,.05),(.5,.02,.85),56,900,.6,cuts=(lip,))
    add(M,'dish',U(.03,Int(ell((0,.90,.02),(.52,.20,.44)),lambda P:P[:,1]-1.0,.03)),'#fff8e6',(-.7,.6,-.6),(.7,1.25,.65),56,600,.6)
    add(M,'water',ell((0,1.0,.02),(.43,.045,.35)),'#5cb8ee',(-.6,.9,-.5),(.6,1.12,.55),40,300,.95)
    for r,(n,dr,ln,off) in enumerate(((8,.02,.50,0),(9,.06,.38,8))):   # two rows of broad leaves
        for i,t in enumerate(np.linspace(-92,92,n)):
            d=A(np.sin(np.radians(t)),0,np.cos(np.radians(t))); p=A(0,.80+.02*r,0)+d*A(.42,0,.32); o=d*A(.86,0,.66); raw(M,'fringe',clump([p,A(0,.70,0)+o*(.92+dr),A(0,.74-ln*.75,0)+o*(1.07+dr),A(0,.70-ln*1.05,0)+o*(1.08+dr)],.19,.05,d,(.5,1.05,1.1,.75,.03),n=11,m=7),'#7cc241' if (i+r)%2 else '#5fa935',.35)
    L=[]
    for m in(-1,1): e=np.linspace(-1,1,7); L.append(line(sf,m*.36+e*.16,-.02+.12*(1-e*e),.050))
    raw(M,'eyes',join(L),INK); cord(M,'#2f62c4'); return M
def rabbit():
    M=base('msk_rabbit'); sh,sf=face((.80,.82,.62),(.46,.36,.50),-.36)
    ea=[Sub(ell((m*.36,1.16,-.08),(.20,.58,.11),rot('z',m*-13)),ell((m*.36,1.16,.05),(.105,.40,.07),rot('z',m*-13)),.02) for m in(-1,1)]; g=U(.06,sh,*ea)
    def inn(V):
        l=V/Z; x=np.abs(l[:,0])-.36; y=l[:,1]-1.16; c,s=np.cos(np.radians(13)),np.sin(np.radians(13)); a,b=x*c-y*s,x*s+y*c; return np.minimum(1-np.hypot(a/.115,b/.42),(l[:,2]+.10)*4)
    bl=[cut_ell(.54,-.20,.15,.10,m) for m in(-1,1)]
    def col(V,N):
        C=tile('#fdfaff',len(V)); C=lerp(C,H_('#ff9fb4'),(inn(V)>0).astype(float))
        return lerp(C,H_('#a79ac6'),((V[:,2]/Z<-.09)&(inn(V)<=0))*.6)
    add(M,'mask',g,col,(-1.05,-1.0,-.35),(1.05,1.85,.75),130,3400,.5,cuts=(inn,)); raw(M,'blush',join([spot(sf,m*.53,-.21,.14,.09) for m in(-1,1)]),'#ffa9b8')
    t=np.radians(np.linspace(65,295,12)); raw(M,'moon',clump(on(sf,.05+.15*np.cos(t),.46+.17*np.sin(t),.012),.055,.03,(0,0,1),(.05,.8,1.15,.8,.05),n=16,m=7),'#f5b82e',.7)
    L=[]
    for m in(-1,1):
        e=np.linspace(-1,1,7); L.append(line(sf,m*.34+e*.17,.05-.11*(1-e*e)+.03,.050)); L.append(line(sf,A(.0,.05,.12,.17)*m,A(-.36,-.41,-.40,-.34),.026,(1,1,1,.3)))
        for q in(.09,.17): L.append(line(sf,A(m*(.34+q),m*(.38+q*1.25)),A(-.02+q*.3,-.08+q*.35),.03,(1,1,.3),n=6))
    raw(M,'eyes',join(L),INK); raw(M,'nose',clump(on(sf,A(-.07,0,.07),A(-.25,-.29,-.25),.02),.06,.05,(0,0,1),(.4,1.1,.4),n=8,m=7),'#ff6f8c',.6)
    cord(M,'#7a52c8'); return M
def sail():
    """a paper kite with a bamboo frame, a little over a step wide, held overhead (origin where the hands are)"""
    M=base('sail'); n=15; u=np.linspace(-1,1,n); v=np.linspace(-1,1,n); U_,V_=np.meshgrid(u,v); wd=np.interp(V_,[-1,-.35,.25,1],[.30,.62,1.0,.62])
    X=U_*wd*.86; Zz=-V_*.50; Y=.46+.10*(1-(U_*.95)**2)+.035*V_-.05*np.abs(U_)**3
    G=np.stack([X,Y,Zz],2); i=np.arange(n*n).reshape(n,n); a,b,c,d=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,:-1].ravel(),i[1:,1:].ravel(); F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,d],1)]); P=G.reshape(-1,3); N=normals(P,F)
    if N[:,1].sum()<0: N=-N; F=F[:,::-1]
    # finer paint than the mesh: split into many small faces
    def paint(U1,V1):
        C=tile('#fff3da',len(U1)); 
        C=lerp(C,H_('#2f62c4'),(V1>.70).astype(float)); C=lerp(C,H_('#2f62c4'),(V1<-.72).astype(float)); return lerp(C,H_('#e23d2e'),(np.abs(U1)>.90).astype(float))
    u=np.array([-1,-.9,-.75,-.6,-.4,-.2,0,.2,.4,.6,.75,.9,1]); vv=np.array([-1,-.86,-.72,-.5,-.25,0,.25,.5,.70,.85,1]); U_,V_=np.meshgrid(u,vv); wd=np.interp(V_,[-1,-.35,.25,1],[.30,.62,1.0,.62]); G=np.stack([U_*wd*.86,.46+.10*(1-(U_*.95)**2)+.035*V_-.05*np.abs(U_)**3,-V_*.50],2)
    i=np.arange(U_.size).reshape(U_.shape); a,b,c,d=i[:-1,:-1].ravel(),i[:-1,1:].ravel(),i[1:,:-1].ravel(),i[1:,1:].ravel(); F=np.concatenate([np.stack([a,c,b],1),np.stack([b,c,d],1)]); P=G.reshape(-1,3); N=normals(P,F)
    if N[:,1].sum()<0: N=-N; F=F[:,::-1]
    fc=(U_.ravel()[F].mean(1),V_.ravel()[F].mean(1)); C=np.repeat(paint(*fc),3,0); P=P[F].reshape(-1,3); N=N[F].reshape(-1,3); F=np.arange(len(P)).reshape(-1,3); M.raw('paper',(np.vstack([P+N*.004,P-N*.004]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+len(P)])),np.vstack([C,C*.8]),'cloth',gloss=.15,ao=False)
    B='#9a6a35'; T=lambda p,r=.014:M.raw('rod',tube_(p,r),B,'wood',gloss=.3,ao=False)
    y=lambda u,v:.46+.10*(1-(u*.95)**2)+.035*v-.05*abs(u)**3+.012
    for r1,c,o in((.36,'#e23d2e',.006),(.23,'#ffd257',.011),(.10,'#e23d2e',.016)):   # the sun, painted on both faces
        a=np.linspace(0,2*np.pi,33)[:-1]; P=[(0,.06*0)]+[(r1*q*np.cos(t),r1*q*np.sin(t)) for q in(.5,1) for t in a]; P=np.array(P)
        w=lambda v:np.interp(v,[-1,-.35,.25,1],[.30,.62,1.0,.62]); x3=P[:,0]*.86; v3=P[:,1]*1.25+.10; u3=x3/.86/w(v3); m=32
        F=[(0,1+(j+1)%m,1+j) for j in range(m)]+[t for j in range(m) for t in((1+j,1+(j+1)%m,33+(j+1)%m),(1+j,33+(j+1)%m,33+j))]
        F=np.array(F)[:,::-1]; Q=np.stack([x3,y(u3,v3)-.012,-v3*.50],1); N=normals(Q,F); N,F=(-N,F[:,::-1]) if N[:,1].sum()<0 else (N,F)
        M.raw('sun',(np.vstack([Q+N*o,Q-N*o]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+len(Q)])),c,'cloth',gloss=.15,ao=False)
    T([(0,y(0,-1),.52),(0,y(0,0),0),(0,y(0,1),-.52)]); T([(u*.86,y(u,.25),-.125) for u in np.linspace(-1,1,9)]); T([(u*.62*.86,y(u,1)-.01,-.49) for u in np.linspace(-1,1,7)])
    for m in(-1,1): M.raw('string',tube_([(m*.52,y(.6,.25)-.02,-.12),(m*.24,.0,.0)],.008),'#f3e6c8','cloth',ao=False)
    M.raw('bar',tube_([(-.33,0,0),(0,0,0),(.33,0,0)],.016),B,'wood',ao=False)
    for m in(-1,0,1):   # paper tails streaming behind
        t=np.linspace(0,1,14); c=np.stack([m*.17+.05*np.sin(t*7+m),.40-.10*t+.05*np.sin(t*9+m*2),.50+t*.55],1); w=np.interp(t,[0,.2,1],[.02,.035,.012]); Gq=np.stack([c+np.outer(w*v,A(1,0,0)) for v in(-1,0,1)],0); q=np.arange(42).reshape(3,14); a,b,cc,d=q[:-1,:-1].ravel(),q[:-1,1:].ravel(),q[1:,:-1].ravel(),q[1:,1:].ravel(); F=np.concatenate([np.stack([a,cc,b],1),np.stack([b,cc,d],1)]); P=Gq.reshape(-1,3); N=normals(P,F)
        M.raw('tail',(np.vstack([P+N*.002,P-N*.002]),np.vstack([N,-N]),np.vstack([F,F[:,::-1]+42])),{-1:'#2f62c4',0:'#e23d2e',1:'#ffd257'}[m],'cloth',ao=False,wind=lambda V,t=t:np.tile(np.tile(t,3),2)*.8)
    return M
if __name__=='__main__':
    for n in sys.argv[1:] or ['kite','kappa','rabbit','sail']: globals()[n]().save()
