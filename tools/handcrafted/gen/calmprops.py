"""Small things for the calm opening: a wooden practice sword, a rice ball, the red cord. python3 calmprops.py [names]"""
import sys
from env import *
def bokken(n='bokken'):
    K=K_(n); K.ground=False; K.top=0
    t=np.linspace(0,1,14); C=np.c_[-.055*t**2,-.115+.78*t,0*t]
    grain=lambda V,N:lerp(np.tile(srgb('#d9a765'),(len(V),1)),srgb('#b27c40'),(.5+.5*np.sin(V[:,0]*210+np.sin(V[:,1]*9)*1.6))*.55)
    K.st('st',sweep(C,.027,.037,36,A(1,0,0),seg=10,prof=(1.05,1.05,1,.98,.92,.80,.30)),grain,'wood',gloss=.35,aor=.03)
    for y in(-.085,-.055,-.025,.005,.035): K.st('w%d'%(y*1000),sweep([A(0,y-.011,0),A(0,y+.011,0)],.0325,.0425,3,A(1,0,0),seg=10,smooth=False),'#c8402e' if y>-.02 or y<-.03 else '#fbf3e2','cloth',ao=False)
    K.st('g',sweep([A(0,.062,0),A(0,.080,0)],.050,.064,3,A(1,0,0),seg=14,smooth=False),'#8a5a30','wood',ao=False); return K
def onigiri(n='onigiri'):
    K=K_(n); K.ground=False; K.top=.15
    def tri(P):
        x,y,z=P[:,0],P[:,1],P[:,2]; q=np.maximum(np.maximum(y*-1-.042,(y*.5+np.abs(x)*.866)-.044),-9); return smax(q,np.abs(z)-.030,.030)-.010
    rice=lambda P:tri(P)-.0025*np.sin(P[:,0]*260)*np.sin(P[:,1]*240)*np.sin(P[:,2]*250)
    K.a('r',rice,'#fffdf6','plain',(-.11,-.09,-.07),(.11,.12,.07),90,900,aor=.03)
    K.a('n',lambda P:smax(smax(tri(P)-.0045,np.abs(P[:,0])-.026,.004),P[:,1]+.004,.004),'#22382c','plain',(-.05,-.08,-.07),(.05,.02,.07),70,260,gloss=.3,ao=False); return K
def braid(n='braid'):
    """the red cord round a wrist, with a bow. the wrist runs along +y"""
    K=K_(n); K.ground=False; K.top=0; a=np.linspace(0,2*np.pi,25)
    for m in range(2):
        P=np.c_[np.cos(a)*(.047+.004*np.cos(a*7+m*np.pi)),.006*np.sin(a*7+m*np.pi),np.sin(a)*(.047+.004*np.cos(a*7+m*np.pi))]; K.st('c%d'%m,sweep(P,.0085,.0085,50,(0,1,0),seg=6,smooth=False),'#e8322a','cloth',ao=False)
    K.st('k',sweep([A(0,-.010,.054),A(0,.010,.054)],.012,.010,3,seg=8),'#ff5a44','cloth',ao=False)
    q=np.linspace(0,np.pi,12)
    for m in(-1,1):
        K.st('b%d'%m,sweep(np.c_[m*.050*np.sin(q),.020*np.sin(2*q)+.010*np.sin(q),.056+0*q],.0068,.0068,22,A(0,0,1),seg=6,smooth=False),'#e8322a','cloth',ao=False)
        K.st('e%d'%m,sweep([A(0,0,.056),A(m*.016,-.030,.062),A(m*.024,-.072,.058)],.0062,.0062,8,A(0,0,1),seg=6,prof=(1,1,1.5)),'#e8322a','cloth',ao=False)
    return K
S_={'bokken':bokken,'onigiri':onigiri,'braid':braid}
if __name__=='__main__':
    for n in(sys.argv[1:] or S_): S_[n](n).save()
