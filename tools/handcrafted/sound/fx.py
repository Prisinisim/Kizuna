# the game's small sounds, on the same instruments as the songs
import sys,os,wave,subprocess; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from songs import *
W=room(.9,.008,6000,11)
def T(L): return np.arange(int(L*SR))/SR
class F:
    def __init__(s,L): s.y=np.zeros(int(L*SR))
    def a(s,x,at=0,v=1.):
        i=int(at*SR); x=x[:len(s.y)-i]; s.y[i:i+len(x)]+=x*v; return s
    def out(s,peak=.8,wet=.12,cut=None):
        y=s.y+wet*fftconvolve(s.y,W[0])[:len(s.y)]
        y=hp(y,60); n=int(.03*SR); y[-n:]*=np.linspace(1,0,n); return y/np.abs(y).max()*peak
def N(L,a,b,env): t=T(L); return norm(bp(np.random.RandomState(int(a+b)).randn(len(t)),a,b))*env(t)
def sweep(L,f0,f1,k,d): t=T(L); f=f1+(f0-f1)*np.exp(-t*k); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*d)
def gust(L,lo,hi,mid=.45,q=2.,seed=1):
    t=T(L); r=np.random.RandomState(seed).randn(len(t)); e=np.sin(np.clip(t/L,0,1)**mid*np.pi)**q
    c=lo+(hi-lo)*e; out=np.zeros(len(t)); B=1024; z=None     # a band that opens and closes with the gust
    lo_=0.;ba=0.
    for i in range(len(t)):
        g=2*np.sin(np.pi*min(c[i],9000)/SR); lo_+=g*ba; h=r[i]-lo_-.55*ba; ba+=g*h; out[i]=ba
    return norm(out*e)
def make():
    S={}
    S['blip']=(F(.09).a(drum('wood',1),0,.8).a(marimba(84,.05),0,.35).out(.42,.03))
    S['select']=(F(.34).a(drum('wood2',1),0,.5).a(kalimba(81,.1),0,.7).a(kalimba(88,.2),.055,.8).out(.55,.08))
    S['bump']=(F(.22).a(sweep(.2,150,70,40,24)).a(N(.08,120,900,lambda t:np.exp(-t*70)),0,.5).out(.6,.04))
    S['hit']=(F(.45).a(gust(.12,900,5200,.7,1.4),0,.45).a(drum('taiko',2),.055,1.).a(drum('ka',1),.055,.55).a(N(.16,900,6500,lambda t:np.exp(-t*34)),.055,.6).out(.85,.08))
    h=F(1.5)
    for i,m in enumerate((74,78,81,86,90)): h.a(kalimba(m,.4),i*.07,.7).a(box(m+12,.6),i*.07+.02,.22)
    S['heal']=h.a(gust(.9,2500,8000,.6,2.,3),0,.10).out(.62,.22)
    c=F(1.9).a(N(.07,250,1400,lambda t:np.exp(-t*50)),0,.7).a(drum('ka',2),.02,.35)
    t=T(.22); c.a(np.sin(2*np.pi*np.cumsum(210+90*t/.22+14*np.sign(np.sin(2*np.pi*31*t)))/SR)*np.sin(np.pi*t/.22)*.22,.05)
    for i,m in enumerate((67,71,74,79,83)): c.a(koto(m,.5),.24+i*.075,.55).a(box(m+12,.7),.26+i*.075,.25)
    S['chest']=c.a(drum('suzu',1),.62,.25).out(.68,.2)
    S['whoosh']=F(.6).a(gust(.55,300,3600,.55,2.,5)).out(.55,.05)
    s=F(.75).a(N(.6,500,4200,lambda t:np.minimum(1,t/.012)*np.exp(-t*9)),0,.7)
    r=np.random.RandomState(4)
    for i in range(9): s.a(sweep(.09,r.uniform(420,900),r.uniform(1100,2100),-22 if 0 else 30,38),.05+r.uniform(0,.38),r.uniform(.2,.5))
    S['splash']=s.out(.6,.1)
    f=F(1.1); t=T(.85); g=hz(76)*2**(-(t/.85)**1.4*14/12); e=np.minimum(1,t/.03)*np.minimum(1,(.85-t)/.35); p=2*np.pi*np.cumsum(g)/SR
    f.a((np.sin(p)+.3*np.sin(2*p)+.16*np.sin(3*p))*e*.6+N(.85,700,2600,lambda q:1)*e*.10)
    S['faint']=f.a(drum('taiko',1),.72,.5).out(.6,.16)
    c=F(2.4)        # a new friend: the first notes of the red cord
    for at,m,d in((0,78,.3),(.27,76,.12),(.36,74,.2),(.54,81,.9)): c.a(kalimba(m,d),at,.8).a(koto(m-12,d),at,.35).a(box(m+12,d),at,.22)
    for m in(62,69,74): c.a(nylon(m,1.2),.54+.02*(m-62)/6,.35)
    S['catch']=c.a(drum('suzu',2),.54,.3).a(drum('bell',1),.56,.12).out(.7,.22)
    e=F(1.05)
    for i in range(7): e.a(drum('taiko',i%5),.0+[0,.12,.22,.31,.39,.46,.52][i],.35+.09*i)
    S['encounter']=e.a(drum('odaiko',1),.60,1.).a(drum('kane',1),.60,.4).a(shami(76,.3),.60,.4).a(shami(81,.3),.60,.4).out(.85,.12)
    l=F(1.7)
    for i,m in enumerate((69,71,74,76,78,81,83,86)): l.a(koto(m,.5),i*.045,.4+.03*i)
    for m in(74,78,81,86): l.a(kalimba(m,.8),.42,.4).a(box(m+12,.8),.42,.14)
    S['levelup']=l.a(drum('taiko',1),.42,.5).a(drum('suzu',1),.42,.25).out(.72,.2)
    S['shutter']=F(.16).a(N(.03,1800,9000,lambda t:np.exp(-t*160)),0,.9).a(N(.05,900,5200,lambda t:np.exp(-t*90)),.055,.8).a(drum('ka',1),.055,.3).out(.5,.02)
    S['shake']=F(.4).a(drum('suzu',3),0,.8).a(drum('wood',2),0,.35).out(.5,.08)
    # what each kind of strike sounds like
    S['blade']=F(.6).a(gust(.2,1800,8500,.55,1.6,8),0,.6).a(sum(np.sin(2*np.pi*f*T(.5))*np.exp(-T(.5)*d)*a for f,d,a in((3120,11,.5),(4710,15,.35),(6890,20,.2))),.085,.35).a(drum('taiko',1),.085,.7).a(N(.1,1500,8000,lambda t:np.exp(-t*50)),.085,.5).out(.8,.1)
    k=F(.95).a(gust(.75,250,2300,.4,1.5,9),0,.9).a(drum('taiko',2),.10,.7); r=np.random.RandomState(9)
    for i in range(26): k.a(N(.012,1200,7000,lambda t:np.exp(-t*420)),.08+r.uniform(0,.7)**1.2,r.uniform(.15,.5))
    S['fire']=k.out(.78,.08)
    w=F(.95).a(gust(.7,350,2900,.35,1.4,10),0,.7).a(sweep(.35,240,95,16,11),.05,.6)
    for i in range(14): w.a(sweep(.08,r.uniform(380,800),r.uniform(900,1900),32,40),.1+r.uniform(0,.55),r.uniform(.15,.4))
    S['water']=w.out(.75,.12)
    q=F(1.0).a(drum('odaiko',2),.02,1.).a(drum('taiko',3),.02,.5)
    for i in range(16): q.a(N(.05,150+r.uniform(0,300),900+r.uniform(0,900),lambda t:np.exp(-t*r.uniform(50,110))),.05+r.uniform(0,.5),r.uniform(.2,.6))
    S['earth']=q.out(.85,.06)
    S['wind']=F(.9).a(gust(.45,500,5200,.6,1.6,12),0,.8).a(gust(.45,700,6500,.6,1.6,13),.2,.8).a(drum('taiko',1),.32,.45).out(.7,.1)
    y=F(1.2).a(N(.35,900,9000,lambda t:np.exp(-t*16)*(np.sin(2*np.pi*47*t)>-.2)),0,.55).a(drum('odaiko',3),.03,.8)
    for i,m in enumerate((98,93,90)): y.a(box(m,.6),.02+i*.05,.3)
    S['sky']=y.out(.8,.16)
    S['ink']=F(1.0).a(sweep(.8,130,48,5,4.5),0,.9).a(gust(.8,140,900,.4,1.4,14),0,.6).a(flute(57,.4,breath=.8)[:int(.6*SR)],0,.18).out(.8,.2)
    return S
def birds(L=26):
    n=int(L*SR); y=np.zeros(n+SR); r=np.random.RandomState(21)
    air=lp(r.randn(n+SR),650,1)*(.6+.4*np.sin(2*np.pi*np.arange(n+SR)/n*2)); y+=air/np.abs(air).max()*.05
    def chirp(f0,f1,d):
        t=T(d); f=f0+(f1-f0)*np.sin(t/d*np.pi/2); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/d)**1.3
    for b in range(9):          # small birds, near and far, each with a phrase of its own
        at=b*L/9+r.uniform(0,1.4); far=r.uniform(.15,.7); kind=b%4; base=r.uniform(2700,4300)
        for i in range(r.randint(3,8)):
            d=[.06,.11,.16,.05][kind]; z=[chirp(base,base*1.35,d),chirp(base*1.2,base*.85,d),chirp(base*.8,base*1.05,d),chirp(base*1.3,base*1.32,d)][kind]
            p=int((at+i*[.12,.2,.34,.085][kind])*SR); 
            if p+len(z)<len(y): y[p:p+len(z)]+=z*.22*far*r.uniform(.7,1)
    # a bush warbler, the one people listen for in spring: a long held note, then a quick turn
    for at in(6.2,18.9):
        t=T(.75); z=np.sin(2*np.pi*(1580*t+np.sin(2*np.pi*5*t)*.02))*np.minimum(1,t/.25)*np.minimum(1,(.75-t)/.03)*.12
        p=int(at*SR); y[p:p+len(z)]+=z
        for k,(a,b_,d) in enumerate(((1500,2900,.09),(3000,1900,.10),(1900,2600,.12))): z=chirp(a,b_,d)*.15; p=int((at+.79+k*.11)*SR); y[p:p+len(z)]+=z
    y+=.5*fftconvolve(y,room(1.4,.02,4500,8)[0])[:len(y)]
    y[:SR]+=y[n:]; return y[:n]
def crickets(L=16):
    n=int(L*SR); t=np.arange(n)/SR; r=np.random.RandomState(5); y=np.zeros(n)
    for f,rate,duty,v,ph in((4310,1.25,.42,.09,0),(3720,.875,.5,.07,.4),(4980,2.0,.3,.035,.7),(2890,.5,.35,.045,.2)):   # whole turns in the loop
        g=((t*rate+ph)%1); e=np.sin(np.clip(g/duty,0,1)*np.pi)**.6*(g<duty); y+=np.sin(2*np.pi*round(f*L)/L*t)*e*(.5+.5*np.sin(2*np.pi*round(28*L)/L*t))*v
    air=lp(r.randn(n+SR),420,1); air[:SR]=air[:SR]*np.linspace(0,1,SR)+air[n:]*np.linspace(1,0,SR); y+=air[:n]/np.abs(air).max()*.05
    return y
def rain(L=12):
    n=int(L*SR); m=n+SR; r=np.random.RandomState(33); a=r.randn(m)
    y=norm(bp(a,500,7500))*.30+norm(bp(r.randn(m),90,420))*.10
    y*=1+.12*np.sin(2*np.pi*np.arange(m)/n*3)
    for i in range(520):        # single drops on leaves and puddles, near and far
        d=r.uniform(.012,.05); t=T(d); f=r.uniform(900,3600); z=np.sin(2*np.pi*(f*t+(r.uniform(-.3,1.2)*f)*t*t*4))*np.exp(-t*r.uniform(70,220))*r.uniform(.03,.30)**1.3
        p=r.randint(0,m-len(z)); y[p:p+len(z)]+=z
    k=np.linspace(0,1,SR); y[:SR]=y[:SR]*np.sqrt(k)+y[n:]*np.sqrt(1-k); return y[:n]
def embers(L=14):
    n=int(L*SR); m=n+SR; r=np.random.RandomState(44)
    y=norm(lp(r.randn(m),260,2))*.22*(1+.35*lp(r.randn(m),1.5,1)/.004*.02)+norm(bp(r.randn(m),300,2200))*.05
    for i in range(330):        # wood that snaps, near and far
        d=r.uniform(.004,.03); t=T(d); z=r.randn(len(t))*np.exp(-t*r.uniform(120,700))*r.uniform(.05,.8)**2
        p=r.randint(0,m-len(z)); y[p:p+len(z)]+=z*.6
    y=lp(y,7000,1); k=np.linspace(0,1,SR); y[:SR]=y[:SR]*np.sqrt(k)+y[n:]*np.sqrt(1-k); return y[:n]
def wav(p,y,ch=1):
    w=wave.open(p,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y,-1,1)*32767).astype('<i2').tobytes()); w.close()
if __name__=='__main__':
    os.makedirs('out/sfx',exist_ok=True); S=make(); tot=0
    for k,y in S.items():
        wav(f'out/sfx/{k}.wav',y); tot+=len(y)*2
        f=np.fft.rfftfreq(len(y),1/SR); p=np.abs(np.fft.rfft(y))**2; print(f"{k:10}{len(y)/SR:.2f}s rms {20*np.log10(np.sqrt((y**2).mean())):.0f} centre {int((f*p).sum()/p.sum())}Hz start {abs(y[0]):.3f}")
    print(tot//1024,'KB')
    for k,y in(('birds',birds()),('crickets',crickets()),('rain',rain()),('embers',embers())):
        y=norm(y)*.5; p=int(.1*SR); z=np.concatenate([y[-p:],y,y[:p]]); wav(f'out/{k}.wav',z); subprocess.run(['ffmpeg','-y','-v','error','-i',f'out/{k}.wav','-b:a','56k',f'out/{k}.mp3'],check=True); print(k,len(y)/SR,os.path.getsize(f'out/{k}.mp3')//1024,'KB seam',abs(y[0]-y[-1]))
