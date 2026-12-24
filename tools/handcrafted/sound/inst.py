# Kizuna's instruments, made from scratch: plucked strings, wood, bamboo flutes, soft strings and drums.
import numpy as np
from scipy.signal import lfilter, butter, sosfilt, fftconvolve
SR=44100
R=np.random.RandomState(7)
_c={}
def memo(f):
    def g(*a):
        k=(f.__name__,)+tuple(round(x,4) if isinstance(x,float) else x for x in a)
        if k not in _c: _c[k]=f(*a)
        return _c[k]
    return g
def hz(m): return 440.0*2**((m-69)/12)
def lp(x,f,o=2): return sosfilt(butter(o,min(f,SR*.45),'low',fs=SR,output='sos'),x)
def hp(x,f,o=2): return sosfilt(butter(o,f,'high',fs=SR,output='sos'),x)
def bp(x,a,b,o=2): return sosfilt(butter(o,[a,min(b,SR*.45)],'band',fs=SR,output='sos'),x)
def peak(x,f,q,g):
    w=2*np.pi*f/SR; A=10**(g/40); al=np.sin(w)/(2*q)
    b=[1+al*A,-2*np.cos(w),1-al*A]; a=[1+al/A,-2*np.cos(w),1-al/A]
    return lfilter(np.array(b)/a[0],np.array(a)/a[0],x)
def norm(x): return x/(np.abs(x).max()+1e-9)

def string(f,dur,t60,bright,pick,seed):
    """a plucked string: a burst running round a delay line that softens it on each turn"""
    n=int(dur*SR); r=np.random.RandomState(seed)
    P=SR/f; s=.5*(1-bright)               # s: how much the loop softens
    N=int(P-s-1e-6-.5); fr=P-s-N          # fractional part by a small all-pass-free linear mix
    g=10**(-3*P/(t60*SR))
    h=np.convolve([1-s,s],[1-fr,fr]) if fr<=1 else np.convolve([1-s,s],[0,2-fr,fr-1])
    # the fractional mix softens too: keep it gentle by brightening the burst
    a=np.zeros(N+len(h)); a[0]=1; a[N:N+len(h)]-=g*h/ h.sum()
    ex=np.zeros(n); m=int(P)+1; b=r.uniform(-1,1,m); b=lp(b,2200+9000*bright,1); b-=b.mean()
    ex[:m]=b
    d=max(1,int(P*pick)); ex[d:d+m]-=b[:max(0,min(m,n-d))]*.9
    y=lfilter([1],a,ex)
    k=int(.012*SR); y[-k*4:]*=np.linspace(1,0,k*4)
    return norm(y)
@memo
def koto(m,dur):
    f=hz(m); L=min(3.6,dur+1.6)
    y=string(f,L,3.2*(220/f)**.45,.80,.13,m)
    y=peak(peak(y,520,1.2,4),2600,1.0,3)
    t=np.arange(len(y))/SR
    y+=lp(R.uniform(-1,1,len(y)),3500)*np.exp(-t*220)*.10
    return norm(hp(y,90))
@memo
def shami(m,dur):
    f=hz(m); L=min(1.5,dur+.5)
    y=string(f,L,1.0*(330/f)**.4,.9,.09,m+50)
    t=np.arange(len(y))/SR
    y=peak(peak(y,900,1.4,6),3200,1.2,5)
    skin=sum(np.sin(2*np.pi*q*t)*np.exp(-t*d) for q,d in((280,40),(610,70)))*.25
    y=norm(y)+skin*np.exp(-t*30)+hp(R.uniform(-1,1,len(y)),2500)*np.exp(-t*300)*.3
    return norm(hp(y,160))
@memo
def nylon(m,dur):
    f=hz(m); L=min(3.0,dur+1.2)
    y=string(f,L,2.4*(220/f)**.4,.45,.21,m+90)
    return norm(hp(peak(peak(y,110,1.5,3),230,1.5,4),60))
@memo
def bass(m,dur):
    f=hz(m); L=min(2.2,dur+.4)
    y=string(f,L,1.8,.25,.28,m+130); t=np.arange(len(y))/SR
    y=norm(y)*.6+np.sin(2*np.pi*f*t)*np.exp(-t*2.0)*.7
    y*=np.minimum(1,t/.004)*np.minimum(1,np.maximum(0,(L-t))/.08)
    return norm(lp(y,1400))
def modal(f,L,parts,att=.001):
    t=np.arange(int(L*SR))/SR; y=0
    for r,a,d in parts:
        if f*r<SR*.42: y=y+a*np.sin(2*np.pi*f*r*t)*np.exp(-t*d)
    return y*np.minimum(1,t/att)*np.minimum(1,(L-t)/.02),t
@memo
def kalimba(m,dur):
    f=hz(m); k=(f/440)**.5
    y,t=modal(f,2.0,[(1,1,2.6*k),(2.0,.10,5*k),(5.42,.16,14*k),(9.1,.05,30)],.0015)
    y+=lp(R.uniform(-1,1,len(t)),1800)*np.exp(-t*160)*.22
    return norm(y)
@memo
def marimba(m,dur):
    f=hz(m); k=(f/440)**.7
    y,t=modal(f,1.3,[(1,1,5.5*k),(3.93,.30,16*k),(9.2,.10,40*k)],.001)
    y+=bp(R.uniform(-1,1,len(t)),300,2500)*np.exp(-t*260)*.4
    return norm(y)
@memo
def box(m,dur):
    f=hz(m)
    y,t=modal(f,2.6,[(1,1,2.2),(2.0,.22,3.4),(3.01,.18,5),(5.98,.10,9),(8.2,.04,16)],.001)
    return norm(y)
def flute(m,dur,prev=None,breath=.16,vib=1.0,bright=1.0,soft=1.0):
    """bamboo flute: leans up into the note, breath first, and a vibrato that opens late"""
    f=hz(m); rel=.14; L=dur+rel; n=int(L*SR); t=np.arange(n)/SR
    att=.045*soft if prev is None else .025
    scoop=-.55*np.exp(-t*26) if prev is None else (prev-m)*np.exp(-t*55)
    vd=np.clip((t-.28)/.5,0,1)*vib
    vr=5.1+.25*np.sin(2*np.pi*.7*t+m)
    ph=np.cumsum(vr)/SR*2*np.pi
    cents=scoop+vd*.16*np.sin(ph)
    p=2*np.pi*np.cumsum(f*2**(cents/12))/SR
    env=np.minimum(1,t/att)*np.where(t<dur,1,np.exp(-(t-dur)*30))
    env*=(.86+.14*np.exp(-t*3))*(1+vd*.10*np.sin(ph+.6))
    wob=lp(R.randn(n),9,1); wob=wob/(np.abs(wob).max()+1e-9)*.06
    e=env*(1+wob)
    y=np.sin(p)
    for h,a in((2,.34),(3,.20),(4,.07),(5,.045),(6,.02)):
        if f*h<14000: y=y+a*bright*np.sin(h*p+h)*e**(h*.5)
    nz=R.randn(n); nb=bp(nz,max(200,f*.85),f*2.3)*.9+bp(nz,2500,7500)*.28
    chiff=1+3.2*np.exp(-t*30)
    y=y*e+nb*breath*env*chiff
    y*=np.minimum(1,(L-t)/.02)
    return y/1.5
def strings(ms,dur,att=.35,rel=.5,bright=1.0):
    """a small bowed group, each player a hair off the others; returns two channels"""
    L=dur+rel; n=int(L*SR); t=np.arange(n)/SR; out=np.zeros((2,n))
    for m in ms:
        f=hz(m)
        for v in range(4):
            det=(-7,-2.5,3,8)[v]/1200; vr=4.7+.35*v
            c=det+np.minimum(1,t/.6)*.09/12*np.sin(2*np.pi*vr*t+v*2.1+m)
            p=2*np.pi*np.cumsum(f*2**c)/SR+v*1.7
            y=0
            for h in range(1,15):
                if f*h>9000: break
                y=y+np.sin(h*p)*h**-1.25*(1/(1+(f*h/(2100*bright))**2))
            pan=(.2,.75,.35,.9)[v] if m%2 else (.85,.3,.65,.1)[v]
            out[0]+=y*np.cos(pan*np.pi/2); out[1]+=y*np.sin(pan*np.pi/2)
    env=np.sin(np.minimum(1,t/att)*np.pi/2)**2*np.where(t<dur,1,np.cos(np.minimum(1,(t-dur)/rel)*np.pi/2)**2)
    return out*env/(4*max(1,len(ms))**.6)
@memo
def drum(kind,v):
    r=np.random.RandomState(hash_(kind)+v)
    def T(L): return np.arange(int(L*SR))/SR
    if kind=='odaiko':
        t=T(1.5); f=58+26*np.exp(-t*26); p=2*np.pi*np.cumsum(f)/SR
        y=np.sin(p)*np.exp(-t*3.6)+.4*np.sin(p*1.59)*np.exp(-t*8)+.22*np.sin(p*2.3)*np.exp(-t*13)
        y+=lp(r.randn(len(t)),900)*np.exp(-t*70)*1.1
    elif kind=='taiko':
        t=T(.8); f=92+48*np.exp(-t*34); p=2*np.pi*np.cumsum(f)/SR
        y=np.sin(p)*np.exp(-t*7.5)+.45*np.sin(p*1.59)*np.exp(-t*13)+.25*np.sin(p*2.14)*np.exp(-t*20)
        y+=lp(r.randn(len(t)),1700)*np.exp(-t*95)*.9
    elif kind=='shime':
        t=T(.28); f=360+90*np.exp(-t*80); p=2*np.pi*np.cumsum(f)/SR
        y=np.sin(p)*np.exp(-t*30)+.5*np.sin(p*1.7)*np.exp(-t*40)+bp(r.randn(len(t)),700,6000)*np.exp(-t*60)*.9
    elif kind=='ka':
        t=T(.16); y=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in((830,1,60),(1410,.7,75),(2350,.4,110)))
        y+=hp(r.randn(len(t)),1500)*np.exp(-t*240)*.5
    elif kind=='wood':
        t=T(.18); y=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in((690,1,48),(1090,.5,70),(1980,.2,110)))
    elif kind=='wood2':
        t=T(.18); y=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in((920,1,52),(1470,.5,74),(2600,.2,120)))
    elif kind=='shaker':
        t=T(.12); y=bp(r.randn(len(t)),4200,11000)*np.minimum(1,t/.018)*np.exp(-t*42)
    elif kind=='bell':
        t=T(1.6); y=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in((2093,1,3.2),(3270,.5,4.5),(5111,.35,7),(7480,.15,11)))
    elif kind=='suzu':
        t=T(.5); y=0
        for i in range(5):
            o=r.uniform(0,.05); q=np.maximum(0,t-o); f=r.uniform(4200,8200)
            y=y+np.sin(2*np.pi*f*q)*np.exp(-q*r.uniform(12,22))*(t>=o)
    elif kind=='kane':
        t=T(.5); y=sum(a*np.sin(2*np.pi*f*t)*np.exp(-t*d) for f,a,d in((1730,1,14),(2690,.8,18),(4270,.6,24),(6130,.3,34)))
    elif kind=='swell':
        t=T(1.6); y=bp(r.randn(len(t)),2500,9000)*(t/1.6)**2.6; y*=np.minimum(1,(1.6-t)/.03)
    y=y*np.minimum(1,t/.0006)*np.minimum(1,(t[-1]-t+1e-4)/.01)
    return norm(y)
def hash_(s): return sum(ord(c)*(i+3) for i,c in enumerate(s))
def room(t60=1.7,pre=.016,dark=5200,seed=3):
    """the hall the band sits in: two different ears, the top fading first"""
    r=np.random.RandomState(seed); n=int((t60*1.15+pre)*SR); t=np.arange(n)/SR; out=[]
    for c in range(2):
        a=r.randn(n); y=lp(a,900,1)*10**(-3*t/t60)*1.5+bp(a,900,3000,1)*10**(-3*t/(t60*.75))+hp(lp(a,dark,1),3000,1)*10**(-3*t/(t60*.42))
        y[:int(pre*SR)]=0; e=int(.03*SR); k=int(pre*SR); y[k:k+e]*=np.linspace(0,1,e)
        for i in range(7):
            p=k+int(r.uniform(.001,.045)*SR); y[p]+=r.choice([-1,1])*r.uniform(4,9)*np.exp(-i*.2)
        out.append(hp(y,170,1))
    o=np.array(out); return o/np.sqrt((o**2).sum()/2)
