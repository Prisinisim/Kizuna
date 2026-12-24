# Kizuna's songs: the tunes, their chords and who plays what. Everything here is written for the game.
import re,sys,numpy as np
from inst import *
import inst
NOTE=dict(C=0,D=2,E=4,F=5,G=7,A=9,B=11)
def nn(s):
    m=re.match(r'([A-G])([#b]?)(-?\d)$',s); return 12*(int(m[3])+1)+NOTE[m[1]]+{'#':1,'b':-1,'':0}[m[2]]
def tune(s):
    """'D5:1.5 r:.5 | ...' -> [(beat, midi, beats)]; every bar must hold four beats"""
    out=[];b=0
    for i,bar in enumerate(s.replace('\n',' ').strip().strip('|').split('|')):
        q=0
        for w in bar.split():
            a,d=w.split(':'); d=float(d)
            if a!='r': out.append((b+q,nn(a),d))
            q+=d
        assert abs(q-4)<1e-6,(i+1,bar,q); b+=4
    return out,b
def old(a):
    """the game's first tunes were written in eighths: -1 holds, 0 rests"""
    out=[];i=0
    while i<len(a):
        n=1
        if a[i]>0:
            while i+n<len(a) and a[i+n]==-1:n+=1
            out.append((i/2,a[i],n/2))
        i+=n
    return out,len(a)/2
Q={'':(0,4,7),'m':(0,3,7),'7':(0,4,7,10),'m7':(0,3,7,10),'M7':(0,4,7,11),'sus':(0,5,7),'5':(0,7,12),'6':(0,4,7,9),'9':(0,4,7,14),'m9':(0,3,7,14),'dim':(0,3,6,9)}
def chords(s):
    """'G | Em C | ...' one or two chords to a bar -> [(beat, beats, root pitch class, tones)]"""
    out=[];b=0
    for bar in s.strip().strip('|').split('|'):
        c=bar.split(); d=4/len(c)
        for x in c:
            m=re.match(r'([A-G][#b]?)(.*)$',x); r=(NOTE[m[1][0]]+(1 if '#' in m[1] else -1 if 'b' in m[1] else 0))%12
            out.append((b,d,r,Q[m[2]])); b+=d
    return out
def near(r,q,lo):
    """the chord's tones, laid close together just above lo"""
    return sorted(lo+((r+i-lo)%12) for i in q)
def shelf(x,f,g,kind):
    A=10**(g/40); w=2*np.pi*f/SR; c=np.cos(w); al=np.sin(w)/2*2**.5; q=2*A**.5*al; k=1 if kind=='low' else -1
    b=[A*((A+1)-k*(A-1)*c+q),k*2*A*((A-1)-k*(A+1)*c),A*((A+1)-k*(A-1)*c-q)]; a=[(A+1)+k*(A-1)*c+q,-k*2*((A-1)+k*(A+1)*c),(A+1)+k*(A-1)*c-q]
    return lfilter(np.array(b)/a[0],np.array(a)/a[0],x)
class Mix:
    def __init__(s,bpm,beats,swing=0.,seed=1,t60=1.7,wet=.2):
        s.b=60/bpm; s.beats=beats; s.n=int(round(beats*s.b*SR)); s.tail=int(5*SR); s.dry=np.zeros((2,s.n+s.tail)); s.wet=np.zeros((2,s.n+s.tail))
        s.r=np.random.RandomState(seed); s.sw=swing; s.t60=t60; s.w=wet; s.log=[]
    def at(s,beat):
        f=beat%1
        if s.sw and abs(f-.5)<.01: beat+=s.sw
        return beat*s.b
    def put(s,y,beat,vol,pan=.5,send=1.,loose=.005):
        t=s.at(beat)+s.r.normal(0,1)*loose; i=int(max(0,t)*SR)
        vol*=1+s.r.normal(0,.06)
        if y.ndim==1: y=np.array([y*np.cos(pan*np.pi/2),y*np.sin(pan*np.pi/2)])*1.414
        y=y[:,:s.n+s.tail-i]; s.dry[:,i:i+y.shape[1]]+=y*vol; s.wet[:,i:i+y.shape[1]]+=y*vol*send
    def line(s,ins,t,off,vol,pan=.5,send=1.,up=0,rng=None,long=1.):
        for b,m,d in t[0]:
            if rng and not rng[0]<=b<rng[1]: continue
            acc=1.12 if b%4==0 else 1.0 if b%1==0 else .86
            s.put(ins(m+up,d*s.b*long),off+b,vol*acc,pan,send); s.log.append((off+b,m+up))
    def blow(s,t,off,vol,pan=.45,send=1.3,up=0,rng=None,**k):
        pr=None;pe=-9
        for b,m,d in t[0]:
            if rng and not rng[0]<=b<rng[1]: continue
            leg=pr is not None and abs(pe-b)<.01 and abs(pr-m-up)<=5
            s.put(flute(m+up,d*s.b*.97,pr if leg else None,**k),off+b,vol,pan,send,.004); pr=m+up;pe=b+d; s.log.append((off+b,m+up))
    def pad(s,ch,off,vol,lo=55,send=1.,bright=1.,att=.35):
        for b,d,r,q in ch: s.put(strings(tuple(near(r,q,lo)),d*s.b,min(att,d*s.b*.4),.5,bright),off+b,vol,.5,send,0)
    def low(s,ch,off,vol,pat='x...x...',lo=36,ins=None):
        """bass: x root, o fifth, u octave, on eighths of each bar"""
        ins=ins or bass
        for b,d,r,q in ch:
            root=lo+((r-lo)%12)
            for i in range(int(d*2)):
                c=pat[(int(b*2)+i)%len(pat)]
                if c=='.': continue
                k=1
                while i+k<d*2 and pat[(int(b*2)+i+k)%len(pat)]=='.':k+=1
                m=root+{'x':0,'o':7 if 7 in q else 6,'u':12}[c]
                s.put(ins(m,k*.5*s.b*.95),off+b+i*.5,vol*(1.1 if i==0 else .9),.5,.25)
    def arp(s,ins,ch,off,vol,pat,lo=60,pan=.6,send=1.,step=.5):
        """chord notes picked one by one: digits climb the chord, '.' waits"""
        for b,d,r,q in ch:
            ts=near(r,q[:4],lo); ts=ts+[x+12 for x in ts]
            for i in range(int(d/step)):
                c=pat[(int(b/step)+i)%len(pat)]
                if c!='.': s.put(ins(ts[int(c)%len(ts)],step*s.b*1.5),off+b+i*step,vol*(1.1 if i%4==0 else .85),pan+.06*((i%3)-1),send)
    def strum(s,ins,ch,off,vol,pat='x...x.x.',lo=57,pan=.35,gap=.012):
        for b,d,r,q in ch:
            for i in range(int(d*2)):
                if pat[(int(b*2)+i)%len(pat)]=='x':
                    for j,m in enumerate(near(r,q,lo)): s.put(ins(m,s.b*.8),off+b+i*.5+j*gap/s.b,vol*(1-.08*j),pan,.8,.002)
    def beat(s,kind,off,bars,pat,vol,pan=.5,send=.6):
        """sixteenths: x loud, o soft, . rest"""
        pat=pat.replace(' ','')
        for k in range(bars*16):
            c=pat[k%len(pat)]
            if c!='.': s.put(drum(kind,k%5),off+k/4,vol*{'x':1.,'o':.5,'X':1.3}[c],pan,send,.003)
    def hit(s,kind,beat,vol,pan=.5,send=1.): s.put(drum(kind,0),beat,vol,pan,send,0)
    def done(s,loud=-16.,loop=True):
        w=room(s.t60); y=s.dry.copy()
        for c in range(2): y[c]+=s.w*fftconvolve(s.wet[c],w[c])[:s.n+s.tail]
        if loop: y[:,:s.tail]+=y[:,s.n:]; y=y[:,:s.n]         # what still rings goes round to the start
        y=np.array([hp(np.concatenate([c,c]) if loop else c,32) for c in y])[:,-s.n:] if loop else y
        # a small lift on top and a lighter floor, so it carries on a phone's speaker
        y=np.array([shelf(shelf(c,150,-3,'low'),2300,3.5,'high') for c in y])
        # gentle glue: a slow leveller, then a soft ceiling
        e=np.sqrt(sum(fftconvolve(np.concatenate([c[-SR:],c,c[:SR]])**2,np.hanning(int(.18*SR))/np.hanning(int(.18*SR)).sum(),'same')[SR:-SR] for c in y)/2)+1e-6
        ref=np.sqrt((y**2).mean()); g=np.where(e>ref*1.1,(e/(ref*1.1))**-.35,1); y=y*g
        y*=10**(loud/20)/np.sqrt((y**2).mean()); y=np.tanh(y*1.05)/1.05*.97
        return y
THEME="""F#5:1.5 E5:.5 D5:1 A4:1 | B4:1.5 D5:.5 E5:2 | G5:1.5 F#5:.5 E5:1 B4:1 | D5:1 E5:3 |
F#5:1.5 A5:.5 B5:1 A5:1 | F#5:1.5 E5:.5 C#5:2 | B4:1 D5:1 G5:1 F#5:1 | E5:3 r:1"""
THEMEC="D | G | Em | Asus A | Bm | F#m | G | A"
THEMEB="""B5:2 A5:1 G5:1 | A5:1.5 E5:.5 E5:2 | A5:2 F#5:1 C#5:1 | D5:3 r:1 |
E5:1 F#5:1 G5:1 B5:1 | A5:1.5 G5:.5 D5:2 | E5:1.5 F#5:.5 E5:1 C#5:1 | D5:4"""
THEMEBC="G | A | F#m | Bm | Em | G | A | D"
def title():
    """the red cord: the tune of two friends"""
    A=tune(THEME);B=tune(THEMEB);ca,cb=chords(THEMEC),chords(THEMEBC); m=Mix(76,112,wet=.24,t60=2.1)
    intro=chords("D | Gsus | D | Asus")
    m.arp(koto,intro,0,.27,"0.2.4.3.",62); m.pad(intro,0,.16,57)
    m.line(koto,A,16,.30,.55,1.); m.arp(nylon,ca,16,.13,"0.2.3.2.",50,.32); m.low(ca,16,.24,"x.......")
    m.pad(ca,16,.07,57)
    m.blow(B,48,.20); m.pad(cb,48,.17,55); m.arp(koto,cb,48,.13,"0.2.4.2.",62,.64); m.low(cb,48,.27,"x...o...")
    m.blow(A,80,.21); m.line(koto,A,80,.16,.66,1.,up=-12); m.pad(ca,80,.19,55); m.arp(box,ca,80,.045,"..4...5.",74,.75); m.low(ca,80,.28,"x...o...")
    for b in(16,48,80): m.hit('bell',b,.05,.7)
    m.beat('odaiko',80,8,"o............... x...........o...",.16); m.hit('swell',76,.035)
    return m
def calm():
    """the same tune, small and close: thumb piano, soft guitar, a music box"""
    A=tune(THEME);B=tune(THEMEB);ca,cb=chords(THEMEC),chords(THEMEBC); m=Mix(92,96,wet=.17,seed=4)
    m.line(kalimba,A,0,.34,.5,.9); m.arp(nylon,ca,0,.15,"0.2.3.2.",50,.3); m.low(ca,0,.19,"x...o...")
    m.line(kalimba,B,32,.30,.5,.9); m.line(box,B,32,.06,.7,1.); m.strum(nylon,cb,32,.085,"x..x..x.",55); m.low(cb,32,.21,"x..x..o.")
    m.blow(A,64,.15,soft=1.4,breath=.2); m.line(kalimba,A,64,.15,.62); m.arp(nylon,ca,64,.14,"0.2.3.2.",50,.3); m.pad(ca,64,.07,57); m.low(ca,64,.21,"x...o...")
    m.beat('shaker',32,16,"o...x...o...x.o.",.045,.68); m.beat('wood',32,16,"........x.......",.05,.36)
    return m
def village():
    a=old([74,-1,76,79,81,-1,79,76,74,-1,71,74,76,-1,-1,0,79,-1,81,83,81,-1,79,76,74,76,79,76,74,-1,-1,0,71,-1,74,76,79,-1,76,74,76,-1,79,81,83,-1,-1,0,81,-1,79,76,79,-1,76,74,71,74,76,71,74,-1,-1,0])
    c=chords("G | Em7 | C6 | Dsus | G | Em | Am7 C | Dsus G")
    B=tune("E5:1.5 G5:.5 A5:2 | F#5:1.5 A5:.5 D5:2 | D5:1.5 F#5:.5 B5:1.5 A5:.5 | G5:3 r:1 | E5:1 G5:1 C6:1 B5:1 | A5:1.5 B5:.5 A5:1 F#5:1 | G5:2 D5:1 B4:1 | A5:1 G5:1 E5:1 D5:1")
    cb=chords("C | D | Bm | Em | C | D | G | Dsus"); m=Mix(104,128,.06,2,wet=.17)
    m.line(kalimba,a,0,.30,.5); m.strum(nylon,c,0,.085,"x...x.x.",55,.3); m.low(c,0,.25,"x...o...")
    m.line(koto,a,32,.22,.58); m.blow(a,32,.13,.42,soft=1.2); m.strum(nylon,c,32,.085,"x..x..x.",55,.3); m.low(c,32,.26,"x..xo...")
    m.blow(B,64,.19); m.pad(cb,64,.10,55); m.arp(koto,cb,64,.12,"0.2.4.2.",62,.66); m.low(cb,64,.27,"x..x..o.")
    m.line(kalimba,a,96,.27,.5); m.line(box,a,96,.045,.75); m.strum(nylon,c,96,.085,"x..x..x.",55,.3); m.arp(marimba,c,96,.09,"..2...3.",60,.7); m.low(c,96,.26,"x..xo...")
    m.beat('shaker',32,24,"o.o.x.o.o.o.x.oo",.05,.66); m.beat('wood',0,8,"............x...",.05,.35); m.beat('wood',32,24,"....x.......x.o.",.055,.35); m.beat('taiko',64,16,"x.........o.....",.10,.5,.5)
    for b in(32,64,96): m.hit('suzu',b,.05,.72)
    return m
def town():
    a=old([72,-1,76,-1,79,77,76,-1,74,-1,77,-1,76,-1,72,-1,69,-1,72,74,76,-1,74,72,74,-1,67,-1,72,-1,-1,0,72,-1,76,-1,79,81,79,-1,77,-1,76,74,72,-1,74,-1,76,-1,74,72,69,-1,71,-1,72,-1,-1,-1,0,-1,-1,0])
    c=chords("C | Dm C | Am | G C | C | F | Am G | C")
    B=tune("A5:1 G5:.5 F5:.5 C5:1 F5:1 | B5:1 A5:.5 G5:.5 D5:2 | G5:1 B5:1 G5:1 E5:1 | A5:1.5 G5:.5 E5:2 | F5:1 G5:.5 A5:.5 C6:1 A5:1 | G5:1 A5:.5 B5:.5 D6:2 | C6:1 G5:1 E5:1 C5:1 | D5:1.5 E5:.5 D5:2")
    cb=chords("F | G | Em | Am | F | G | C | G"); m=Mix(116,128,.09,3,wet=.14,t60=1.3)
    m.line(marimba,a,0,.33,.5); m.strum(nylon,c,0,.08,"..x...x.",57,.3); m.low(c,0,.26,"x.o.x.o.")
    m.line(shami,a,32,.20,.56); m.line(marimba,a,32,.17,.44); m.strum(nylon,c,32,.08,"..x...x.",57,.3); m.low(c,32,.27,"x.o.x.o.")
    m.blow(B,64,.18,vib=.8); m.strum(koto,cb,64,.06,"x..x..x.",60,.68); m.low(cb,64,.27,"x..xo.u."); m.pad(cb,64,.06,57)
    m.line(shami,a,96,.19,.58); m.blow(a,96,.12,.42); m.arp(marimba,c,96,.10,"0.2.3.2.",60,.7); m.low(c,96,.28,"x.o.x.u.")
    m.beat('shaker',0,32,"o.o.x.o.o.o.x.o.",.05,.66); m.beat('wood',0,32,"x..x..x...x.x...",.05,.34); m.beat('wood2',32,24,"......x.......x.",.045,.42)
    m.beat('taiko',32,24,"x.....o.x.......",.11,.5,.4); m.beat('ka',64,16,"....x.......x...",.045,.6)
    for b in range(0,128,32): m.hit('kane',b,.05,.7)
    return m
def route():
    a=old([76,-1,74,76,79,-1,76,-1,74,72,74,-1,69,-1,-1,0,72,-1,74,76,79,-1,81,-1,79,-1,76,74,76,-1,-1,0,81,-1,79,81,84,-1,81,-1,79,76,79,-1,74,-1,-1,0,76,79,81,79,76,-1,74,-1,72,-1,74,-1,76,-1,-1,0])
    c=chords("Am7 | G Am | F G | Am | F | Em G | F G | Am")
    B=tune("G5:1.5 E5:.5 C5:1 E5:1 | D5:1.5 G5:.5 B5:2 | C6:1 B5:.5 A5:.5 E5:2 | A5:1 G5:.5 F5:.5 C5:2 | E5:1 G5:1 C6:1 D6:1 | B5:1.5 A5:.5 G5:2 | A5:1 C6:1 A5:1 G5:.5 F5:.5 | G5:1 A5:1 B5:2")
    cb=chords("C | G | Am | F | C | G | F | G"); m=Mix(124,128,0,5,wet=.18)
    m.line(shami,a,0,.23,.55); m.arp(koto,c,0,.10,"0.2.3.2.",57,.32); m.low(c,0,.26,"x...o.x.")
    m.blow(a,32,.19); m.line(shami,a,32,.13,.6); m.arp(koto,c,32,.10,"0.2.3.2.",57,.32); m.low(c,32,.27,"x..xo.x."); m.pad(c,32,.07,55)
    m.blow(B,64,.20); m.pad(cb,64,.15,55); m.arp(koto,cb,64,.12,"02342432",60,.66); m.low(cb,64,.29,"x..xo.u.")
    m.line(koto,a,96,.24,.5); m.line(shami,a,96,.12,.62); m.pad(c,96,.10,55); m.arp(nylon,c,96,.09,"0.2.3.2.",52,.32); m.low(c,96,.28,"x..xo.x.")
    m.beat('taiko',0,8,"x.......o.......",.13,.5,.5); m.beat('taiko',32,24,"x.....o.x..o....",.16,.5,.5); m.beat('shime',32,24,"....o...x...o.o.",.045,.6); m.beat('odaiko',64,8,"x...............",.17); m.beat('shaker',0,32,"o.o.x.o.o.o.x.o.",.045,.68)
    for b in(32,64,96): m.hit('kane',b,.05,.7); m.hit('swell',b-2.6,.03)
    return m
def deep():
    """quiet, old places"""
    A=tune("E5:3 F5:1 | E5:1 C5:1 B4:2 | A4:1 B4:1 C5:1 E5:1 | B4:4 | E5:2 A5:2 | F5:1 E5:1 C5:2 | B4:1.5 C5:.5 A4:1 B4:1 | E4:4")
    c=chords("Am | F | Am | E5 | Am | F | E5 | Am"); B=tune("r:2 A4:1 B4:1 | C5:2 B4:1 A4:1 | E5:3 r:1 | F5:1 E5:1 B4:2 | r:2 C5:1 E5:1 | A5:2 F5:1 E5:1 | C5:1 B4:1 A4:2 | B4:4")
    cb=chords("Am | F | Am | E5 | F | F | Am | E5"); m=Mix(74,96,0,6,wet=.38,t60=3.2)
    m.pad(c,0,.12,52,bright=.6,att=.9); m.arp(koto,c,0,.14,"0...3...2.......",57,.6); m.blow(A,0,.17,breath=.28,soft=2.2)
    m.pad(cb,32,.12,52,bright=.6,att=.9); m.line(koto,B,32,.27,.48); m.arp(box,cb,32,.03,"......4.......3.",76,.8)
    m.pad(c,64,.13,52,bright=.6,att=.9); m.blow(A,64,.17,breath=.28,soft=2.2); m.arp(koto,c,64,.13,"0..2..3.....2...",57,.62)
    m.beat('odaiko',0,24,"x............... ................",.16,.5,1.); m.low(c,64,.16,"x.......")
    for b in(0,16,32,48,64,80): m.hit('bell',b+3,.03,.25+.5*(b%32>0))
    return m
def dojo():
    a=old([69,-1,-1,72,74,-1,76,-1,74,-1,72,-1,69,-1,-1,0,67,-1,-1,69,72,-1,74,-1,72,-1,69,-1,67,-1,-1,0,69,-1,76,-1,74,-1,72,74,76,-1,79,-1,76,-1,-1,0,74,-1,72,-1,69,-1,67,-1,69,-1,-1,-1,0,-1,-1,0])
    c=chords("Am | Dm Am | C | F | Am | C | Dm Em | Am"); m=Mix(96,96,0,7,wet=.2,t60=1.5)
    cb=chords("Am | F | G | Em | F | G | Am | E5"); B=tune("E5:2 A5:1.5 G5:.5 | A5:1 C6:1 A5:2 | B5:1.5 A5:.5 G5:1 D5:1 | E5:3 r:1 | F5:1 A5:1 C6:1 A5:1 | G5:1.5 A5:.5 B5:2 | C6:1 A5:1 E5:1 D5:1 | E5:4")
    m.line(shami,a,0,.27,.5,up=0); m.low(c,0,.25,"x...x.x."); m.blow(a,32-32,.0,rng=(0,0))
    m.blow(B,32,.20,breath=.24); m.pad(cb,32,.12,52); m.arp(shami,cb,32,.085,"0.0.2.0.",57,.62); m.low(cb,32,.27,"x...x.x.")
    m.blow(a,64,.19,breath=.24); m.line(shami,a,64,.18,.6); m.pad(c,64,.08,52); m.low(c,64,.27,"x..xx.x.")
    m.beat('odaiko',0,24,"x.........x.....",.20,.5,.6); m.beat('taiko',0,24,"....x..x....x.xo",.13,.45,.5); m.beat('shime',0,24,"o.xoo.x.o.xoo.xx",.045,.62); m.beat('ka',32,16,"..x...x...x...x.",.04,.35)
    for b in(0,32,64): m.hit('kane',b,.06,.7)
    return m
def battle():
    a=old([69,72,74,76,74,72,69,-1,76,79,81,79,76,74,72,-1,69,72,74,76,79,76,74,72,74,-1,72,-1,69,-1,-1,0,81,-1,79,76,79,-1,76,74,76,-1,74,72,74,-1,76,-1,81,79,76,79,76,74,72,74,72,-1,69,-1,67,-1,69,-1])
    c=chords("Am | C | G | Am | F | G | Am C | F Am")
    B=tune("C6:2 A5:1 F5:1 | D6:1.5 B5:.5 G5:2 | C6:1.5 G5:.5 E5:2 | A5:1 B5:1 C6:1 E5:1 | D6:1.5 A5:.5 F5:2 | C6:1 A5:1 G5:1 F5:1 | B5:1.5 G5:.5 D5:1 G5:1 | E5:1 G#5:1 B5:2")
    cb=chords("F | G | C | Am | Dm | F | G | E"); m=Mix(148,128,0,8,wet=.15,t60=1.3)
    m.line(shami,a,0,.25,.5); m.low(c,0,.28,"xxuxxxux"); m.arp(koto,c,0,.085,"02020202",57,.68)
    m.line(shami,a,32,.22,.52); m.blow(a,32,.15,.42,vib=.6); m.low(c,32,.28,"xxuxxxux"); m.pad(c,32,.09,55,att=.12)
    m.blow(B,64,.21); m.pad(cb,64,.17,55,att=.15,bright=1.2); m.arp(koto,cb,64,.11,"02342432",60,.66); m.low(cb,64,.30,"xxuxxxux")
    m.line(koto,a,96,.21,.45); m.line(shami,a,96,.20,.58); m.pad(c,96,.11,55,att=.12); m.low(c,96,.29,"xxuxxxux")
    m.beat('taiko',0,32,"x.....x.x...x...",.17,.5,.4); m.beat('shime',0,32,"o.o.x.o.o.o.x.oo",.055,.62); m.beat('odaiko',64,16,"x.......x.......",.17,.5,.5); m.beat('ka',32,24,"....x.......x...",.06,.36)
    for b in(0,32,64,96): m.hit('kane',b,.08,.7)
    m.beat('taiko',60,1,"x.x.x.x.xxxxXXXX",.13); m.beat('taiko',124,1,"x.x.x.x.xxxxXXXX",.13); m.hit('swell',61,.04)
    return m
def boss():
    a=old([69,70,69,67,69,-1,76,-1,75,74,75,74,72,-1,70,-1,69,70,69,67,69,-1,77,-1,76,74,72,70,69,-1,-1,0,81,-1,80,81,84,-1,81,-1,80,-1,77,-1,76,-1,74,-1,76,77,76,74,72,70,69,67,69,-1,64,-1,69,-1,-1,0])
    c=chords("Am | Bb5 | Am | F E5 | Am | G#dim | F Gm | A5")
    B=tune("D5:1 F5:1 A5:2 | C6:1.5 B5:.5 A5:2 | Bb5:1.5 A5:.5 F5:1 D5:1 | E5:1 G#5:1 B5:2 | A5:1.5 F5:.5 D5:1 F5:1 | C6:1.5 A5:.5 F5:2 | B5:1.5 G#5:.5 E5:2 | E5:1 F5:1 G#5:1 B5:1")
    cb=chords("Dm | Am | Bb | E | Dm | F | E | E"); m=Mix(160,128,0,9,wet=.19,t60=1.8)
    m.line(shami,a,0,.26,.5); m.low(c,0,.30,"xxxuxxxu"); m.pad(c,0,.10,45,att=.1)
    m.line(shami,a,32,.22,.55); m.blow(a,32,.15,.42,breath=.3,vib=.6); m.low(c,32,.30,"xxxuxxxu"); m.pad(c,32,.14,45,att=.1); m.arp(koto,c,32,.08,"02020202",57,.7)
    m.blow(B,64,.21,breath=.28); m.pad(cb,64,.20,50,att=.12,bright=1.3); m.arp(shami,cb,64,.075,"00200020",57,.66); m.low(cb,64,.31,"xxuxxxux")
    m.line(shami,a,96,.22,.56); m.line(koto,a,96,.17,.44,up=12); m.pad(c,96,.17,45,att=.1,bright=1.2); m.low(c,96,.31,"xxxuxxxu")
    m.beat('odaiko',0,32,"x.....x...x.....",.23,.5,.6); m.beat('taiko',0,32,"x..x..x.x..x..xx",.15,.45,.5); m.beat('shime',32,24,"o.xoo.x.o.xoo.xx",.055,.64); m.beat('ka',64,16,"....x.......x...",.06,.36)
    for b in(0,32,64,96): m.hit('kane',b,.08,.7); m.hit('bell',b,.03,.3)
    m.beat('odaiko',62,1,"x.x.x.xx........",.17); m.beat('taiko',124,1,"x.x.x.x.xxxxXXXX",.14); m.hit('swell',61.3,.05)
    return m
def ending():
    """the red cord again, with everyone playing"""
    A=tune(THEME);B=tune(THEMEB);ca,cb=chords(THEMEC),chords(THEMEBC); m=Mix(80,112,0,10,wet=.24,t60=2.2)
    intro=chords("D | G | Bm | Asus"); m.pad(intro,0,.14,55); m.arp(koto,intro,0,.15,"0.2.4.3.",62); m.arp(box,intro,0,.04,"4...5...",74,.75)
    m.blow(A,16,.20); m.pad(ca,16,.15,55); m.arp(koto,ca,16,.14,"0.2.4.2.",62,.64); m.low(ca,16,.27,"x...o...")
    m.blow(B,48,.19); m.line(kalimba,B,48,.15,.6); m.pad(cb,48,.18,55); m.arp(koto,cb,48,.13,"02342432",62,.66); m.low(cb,48,.29,"x..xo..."); m.arp(nylon,cb,48,.09,"0.2.3.2.",50,.3)
    m.blow(A,80,.20); m.line(koto,A,80,.20,.58); m.line(box,A,80,.05,.75,1.,up=12); m.pad(ca,80,.22,55,bright=1.2); m.arp(nylon,ca,80,.10,"02342432",50,.3); m.low(ca,80,.30,"x..xo.x.")
    m.beat('taiko',48,16,"x.....o.x.......",.13,.5,.6); m.beat('odaiko',80,8,"x.......o.......",.17); m.beat('shaker',48,16,"o.o.x.o.o.o.x.o.",.045,.68); m.beat('wood',48,16,"....x.......x...",.045,.35)
    for b in(16,48,80): m.hit('bell',b,.05,.7); m.hit('suzu',b,.05,.3); m.hit('swell',b-1.9,.035)
    return m
ALL=dict(title=title,calm=calm,village=village,town=town,route=route,deep=deep,dojo=dojo,battle=battle,boss=boss,ending=ending)
