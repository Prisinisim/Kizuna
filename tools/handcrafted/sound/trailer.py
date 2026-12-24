"""the trailer's own music: the red cord tune, from two friends by the water to everyone playing. 112 beats a minute, so one bar is 2.143 s"""
from render import *
def trailer():
    A=tune(THEME);B=tune(THEMEB);ca,cb=chords(THEMEC),chords(THEMEBC); m=Mix(112,100,wet=.24,t60=2.2,seed=12)
    # bars 1-4: two friends
    m.line(koto,A,0,.31,.55,1.,rng=(0,16)); m.arp(nylon,ca[:5],0,.12,"0.2.3.2.",50,.32); m.line(box,A,0,.04,.72,1.,up=12,rng=(0,16)); m.pad(ca[:5],0,.06,57)
    # bars 5-6: the night
    n=chords("Em | F#sus F#"); m.pad(n,16,.19,45,bright=.6,att=.5); m.hit('odaiko',16,.34); m.hit('odaiko',20,.30); m.hit('bell',16,.05,.3)
    m.blow(tune("B4:3 C5:1 | B4:1.5 A#4:.5 C#5:2"),16,.17,breath=.3,soft=1.8)
    m.beat('taiko',22,1,"..o.x.o.xxxxXXXX"[8:]*1,.0); m.beat('taiko',20,1,"........xxxxXXXX",.17); m.hit('swell',21.2,.06)
    # bars 7-14: off you go, with the whole band
    bm=chords("Bm | G | D | A | Bm | G | Em | A"); T=tune("""F#5:1.5 A5:.5 B5:1 A5:1 | G5:1.5 F#5:.5 D5:2 | F#5:1.5 E5:.5 D5:1 A5:1 | A5:1 E5:3 |
    B5:1.5 A5:.5 F#5:1 D5:1 | G5:1.5 A5:.5 B5:2 | G5:1 F#5:1 E5:1 G5:1 | A5:2 C#6:2""")
    m.blow(T,24,.20); m.line(shami,T,24,.17,.6); m.pad(bm,24,.15,55,att=.12); m.arp(koto,bm,24,.11,"02342432",60,.36); m.low(bm,24,.29,"x..xo.x.")
    m.beat('taiko',24,8,"x.....o.x..o.o..",.18,.5,.5); m.beat('odaiko',24,8,"x...............",.2); m.beat('shime',40,4,"o.o.x.o.o.o.x.oo",.05,.62); m.beat('shaker',24,8,"o.o.x.o.o.o.x.o.",.045,.68)
    # bars 15-22: the high part
    m.blow(B,56,.21); m.line(koto,B,56,.20,.58); m.line(shami,B,56,.14,.42,up=-12); m.pad(cb,56,.21,55,att=.1,bright=1.25); m.arp(koto,cb,56,.10,"02342432",60,.68); m.low(cb,56,.31,"xxuxxxux")
    m.beat('taiko',56,8,"x..x..x.x..x.xx.",.18,.5,.5); m.beat('odaiko',56,8,"x.......x.......",.21); m.beat('shime',56,8,"o.xoo.x.o.xoo.xx",.05,.62); m.beat('ka',56,8,"....x.......x...",.055,.36)
    m.beat('taiko',84,1,"x.x.x.x.xxxxXXXX",.12)
    for b in(24,40,56,72): m.hit('kane',b,.08,.7); m.hit('swell',b-2.1,.04)
    # bar 23 on: home
    e=[(0,8,2,(0,4,7,14))]; m.pad(e,88,.22,50,att=.05); m.hit('odaiko',88,.36); m.hit('kane',88,.1,.7); m.hit('bell',88,.06,.3)
    m.line(koto,tune("F#5:1.5 E5:.5 D5:1 A4:1 | D5:4"),88,.27,.55); m.line(box,tune("F#5:1.5 E5:.5 D5:1 A4:1 | D5:4"),88,.06,.7,1.,up=12); m.low([(0,8,2,(0,4,7))],88,.28,"x.......")
    return m
m=trailer(); y=m.done(-15.5,loop=False); n=int(100*m.b*SR); y=y[:,:n]; k=int(2.5*SR); y[:,-k:]*=np.cos(np.linspace(0,np.pi/2,k))**1.5
wav('out/trailer.wav',y); print(y.shape[1]/SR,np.abs(y).max())
for i in range(25):
    a=y[:,int(i*4*m.b*SR):int((i+1)*4*m.b*SR)]; print(i+1,round(20*np.log10(np.sqrt((a**2).mean())+1e-9),1),end=' | ')
