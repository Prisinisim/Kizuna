from heads import *
def hair_hero(M,h,hu,hair,cord,trim='#d9dcec',cj='hair'):
    """layered bangs, side locks, tied-back ponytail"""
    W,L,G,f=h['W'],h['L'],h['G'],h['f']; z=A(0,0,1)
    cap_=ell((0,.27,-.13),(.865,.835,.93)); cut=ell((0,-.62,.95),(.80,1.33,.88)); cut2=box((0,-1.42,.2),(2,.80,2),0); base=Sub(Sub(cap_,cut,.08),cut2,.2)
    r=np.random.default_rng(5); g=[]
    def sh(x,y,o):  # point just outside the skull along its front
        q=surf_z(U(.2,f,ell((0,.27,-.13),(.85,.82,.91))),np.array([x]),np.array([y]),1.5)[0]; return q+A(x*.12,.0,o)
    # bangs: root at the parting, sweep over the brow, taper to points
    B=[(-.02,-.10,-.10,.26,.15),(-.08,-.30,-.02,.27,.18),(-.16,-.48,-.12,.25,.17),(-.26,-.66,-.30,.24,.13),(.06,.13,.05,.21,.12),(.12,.34,-.04,.28,.18),(.20,.54,-.16,.25,.15),(.30,.70,-.34,.23,.12)]
    for i,(x0,x1,y1,w,o) in enumerate(B):
        a=A(x0,.98-.35*abs(x0),.30); b=sh((x0*.45+x1*.55),.52,.14+o*.3); c=sh(x1,(y1+.52)*.45,.115+o*.25); d=sh(x1*1.02+.035*np.sign(x1),y1-.02,.05); g.append(lock([a,b,c,d],w,.085,norm(A(x1*.8,.35,1)),n=16,prof=(.5,.95,1.05,.85,.5,.04)))
    for m in(-1,1):
        g.append(lock([A(m*.55,.72,.42),A(m*.84,.25,.42),A(m*.83,-.35,.36),A(m*.66,-.98,.42)],.20,.10,norm(A(m,0,.55)),n=16,prof=(.6,1,1.05,.8,.45,.04)))
        g.append(lock([A(m*.62,.66,.18),A(m*.93,.12,.14),A(m*.90,-.42,.08),A(m*.80,-.80,.12)],.21,.10,norm(A(m,0,.1)),n=14,prof=(.7,1,1,.7,.05)))
    for i,a in enumerate(np.linspace(-1,1,7)):
        g.append(lock([A(a*.62,.25,-.86+.25*abs(a)),A(a*.80,-.35,-.93+.30*abs(a)),A(a*.72,-.80-.10*(i%2),-.74+.22*abs(a))],.20,.09,norm(A(a*.8,0,-1)),n=12,prof=(.9,1,.85,.5,.04)))
    grv=lambda P:.012*np.sin(np.arctan2(P[:,0],P[:,2]+.13)*34+3*P[:,1])*ss(1.05,.5,P[:,1])
    hf=lambda P:U(.055,base,*g)(P)+grv(P)
    pb=A(.0,1.02,-.55); pt=[]
    for i,(dx,ln,wd) in enumerate([(0,1.,.25),(-.17,.88,.19),(.17,.92,.19),(.07,1.12,.16),(-.09,.76,.20),(.0,.62,.24)]):
        pt.append(lock([pb,pb+A(dx*.7,.36,-.20),pb+A(dx*1.3,.30-.05*i%.1,-.62*ln),pb+A(dx*1.6+.08,-.45*ln,-1.02*ln),pb+A(dx*1.3+.12,-1.35*ln,-.98*ln),pb+A(dx*1.0+.10,-1.95*ln,-.72*ln)],wd,wd*.7,A(0,.3,-1),n=20,prof=(.45,.95,1.1,1,.65,.04)))
    pf=lambda P:U(.06,*pt)(P)+.014*np.sin(P[:,0]*42+P[:,1]*3)
    def hc(V,N): l=L(V); C=np.tile(srgb(hair),(len(V),1)); return C*(.72+.55*ss(-.9,1.1,l[:,1])+.18*(noise3(l*A(9,1.2,9),1,3)-.5))[:,None]
    M.add('hair',W(hf),hc,'hair',G((-1.15,-1.15,-1.15)),G((1.15,1.35,1.2)),150,4600,gloss=.45,j='head',aor=.06)
    jj=(lambda V:[('head',np.ones(len(V))),(cj,ss(.0,1.5,np.linalg.norm(L(V)-pb,axis=1)))]) if cj else 'head'
    M.add('pony',W(pf),hc,'hair',G(pb+A(-.75,-2.15,-1.5)),G(pb+A(.75,.75,.4)),130,2600,gloss=.45,j=jj,aor=.06)
    M.add('tie',W(U(0,*[torus(pb+A(0,.06+.075*k,-.03-.05*k),.155+.012*(k==1),.045,A(0,.85,-.5)) for k in range(3)])),cord,'cloth',G(pb-.4),G(pb+.4),60,700,gloss=.3,j='head')
    for m in(-1,1): M.raw('tt',sweep([G(pb+A(m*.10,.12,-.08)),G(pb+A(m*.42,.22,-.10)),G(pb+A(m*.55,-.25,-.35)),G(pb+A(m*.50,-.80,-.50))],hu*.075,hu*.016,18,A(m*.3,.2,-1),prof=(.6,1,1,1.25),seg=8),cord,'cloth',j=jj)
if __name__=='__main__':
    M=Model('t_head'); hu=.158; hd=A(0,1.42,0); M.joint('head',hd-A(0,.1,0)); M.joint('hair',hd+A(0,.16,-.08),'head'); M.ground=False
    h=human(M,hd,hu); hair_hero(M,h,hu,'#20243f','#d8323a')
    nk=U(.02,cap(hd+A(0,-.24,-.028),hd+A(0,-.08,-.018),.052,.050),ell(hd+A(0,-.27,-.02),(.13,.045,.075))); M.add('neck',nk,'#e0a985','skin',hd-A(.16,.34,.12),hd+A(.16,.0,.1),60,500,j='head')
    M.save()
