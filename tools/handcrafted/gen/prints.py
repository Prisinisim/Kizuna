"""Footprints for the spirit trails: seven shapes in one picture. Red is the dent, green the dust in it, blue the raised rim. They point right."""
import numpy as np, sys
from PIL import Image
S=128; SS=4; n=S*SS
y,x=np.mgrid[0:n,0:n]; X=(x+.5)/n*2-1; Y=(y+.5)/n*2-1
rng=np.random.default_rng(7)
def nz(f,s):
    r=np.random.default_rng(s).random((f+2,f+2)); im=Image.fromarray((r*255).astype('uint8')).resize((n,n),Image.BICUBIC); return np.asarray(im)/255.-.5
W1,W2=nz(9,1)*.05,nz(9,2)*.05
def el(cx,cy,rx,ry,a=0):
    a=np.deg2rad(a); u=(X+W1-cx)*np.cos(a)+(Y+W2-cy)*np.sin(a); v=-(X+W1-cx)*np.sin(a)+(Y+W2-cy)*np.cos(a); k=np.hypot(u/rx,v/ry); return (k-1)*min(rx,ry)
def seg(a,b,r0,r1):
    a,b=np.array(a),np.array(b); d=b-a; t=np.clip(((X+W1-a[0])*d[0]+(Y+W2-a[1])*d[1])/(d@d),0,1); return np.hypot(X+W1-a[0]-t*d[0],Y+W2-a[1]-t*d[1])-(r0+(r1-r0)*t)
def drop(cx,cy,r,tail): return np.minimum(el(cx,cy,r,r),seg((cx,cy),(cx-tail,cy),r*.8,r*.12))
U=lambda *a:np.minimum.reduce(a)
def lion():   # big round paw
    return U(el(-.20,0,.34,.40),el(-.40,-.20,.16,.18),el(-.40,.20,.16,.18),el(.16,-.46,.17,.15,-18),el(.40,-.17,.18,.155),el(.40,.17,.18,.155),el(.16,.46,.17,.15,18)),U(el(-.20,0,.2,.25))
def bird():
    return U(seg((-.25,0),(.62,0),.10,.055),seg((-.20,0),(.40,-.50),.10,.055),seg((-.20,0),(.40,.50),.10,.055),seg((-.22,0),(-.66,0),.085,.045)),U(el(.10,0,.12,.12),el(.45,-.30,.05,.05),el(-.45,.24,.06,.05))
def cat():
    t=[(.10,-.36),(.34,-.14),(.34,.14),(.10,.36)]
    return U(el(-.24,0,.24,.29),el(-.36,-.14,.12,.13),el(-.36,.14,.12,.13),*[el(a,b,.125,.105) for a,b in t]),U(*[seg((a+.10,b*1.06),(a+.34,b*1.32),.075,.015) for a,b in t])
def wax():
    return U(drop(.18,-.08,.24,.42),el(-.52,.26,.10,.10),el(.58,.24,.075,.075)),U(el(.20,-.08,.17,.17),el(-.52,.26,.06,.06))
def drag():
    q=np.abs(Y+W2*1.5)-.27*np.sqrt(np.clip(1-(X/.92)**2,0,1)); q=np.maximum(q,np.abs(X)-.92)
    w=[seg((-.80,s*.52),(.80,s*(.62)),.028,.028) for s in(-1,1)]; return U(q,*w),U(el(.35,.05,.09,.05),el(-.30,-.08,.12,.05),el(-.62,.1,.05,.04))
def weasel():
    t=[(.02,-.34),(.24,-.20),(.32,0),(.24,.20),(.02,.34)]
    return U(el(-.28,0,.17,.22),*[el(a,b,.085,.07) for a,b in t],seg((-.62,-.66),(.78,-.78),.012,.022),seg((-.30,.74),(.55,.66),.010,.018)),U(*[seg((a+.09,b*1.05),(a+.24,b*1.2),.035,.008) for a,b in t])
def rabbit():
    return U(el(.34,-.25,.38,.135),el(.34,.25,.38,.135),el(-.46,-.10,.15,.105),el(-.74,.10,.15,.105)),U(el(.44,-.25,.20,.06),el(.44,.25,.20,.06),el(-.46,-.1,.07,.05),el(-.74,.1,.07,.05))
out=np.zeros((S*2,S*4,4),'float32'); g=nz(40,5)
for i,f in enumerate([lion,bird,cat,wax,drag,weasel,rabbit]):
    d,a=f(); soft=lambda q,w:np.clip(.5-q/w,0,1)
    dent=soft(d,.06)*(1+.35*g); rim=np.clip(1-np.abs(d-.05)/.075,0,1)*(d>0); dust=soft(a,.11)*(1+.5*g)
    im=np.stack([dent,dust,rim,np.ones_like(d)],-1).clip(0,1).reshape(S,SS,S,SS,4).mean((1,3)); r,c=divmod(i,4); out[r*S:r*S+S,c*S:c*S+S]=im
Image.fromarray((out*255).astype('uint8')).convert('RGB').save(sys.argv[1])
