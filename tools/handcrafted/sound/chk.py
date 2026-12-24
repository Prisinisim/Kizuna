import sys,re,inspect; sys.path.insert(0,'.')
import songs; from songs import *
N='C C# D D# E F F# G G# A Bb B'.split()
import scipy.io.wavfile as W
from scipy.signal import welch
# 1. do the long notes of each tune sit in their chords?
src=inspect.getsource(songs)
P={}
class Spy(Mix):
    def line(s,ins,t,off,vol,*a,up=0,rng=None,**k): s.__dict__.setdefault('T',[]).append((t,off)) if not rng else 0
    def blow(s,t,off,vol,*a,up=0,rng=None,**k): s.__dict__.setdefault('T',[]).append((t,off)) if not rng else 0
    def pad(s,ch,off,vol,*a,**k): s.__dict__.setdefault('C',[]).append((ch,off))
    low=pad
    def strum(s,i,ch,off,vol,*a,**k): s.pad(ch,off,vol)
    def arp(s,i,ch,off,*a,**k): s.pad(ch,off,0)
    def put(s,*a,**k): pass
    def beat(s,*a,**k): pass
    def hit(s,*a,**k): pass
songs.Mix=Spy
for k,f in ALL.items():
    m=f(); seen=set(); bad=[]
    cs=[(o+b,d,r,q) for ch,o in m.C for b,d,r,q in ch]
    tot=0
    for (t,L),off in m.T:
        for b,n,d in t:
            tot+=1
            for cb,cd,r,q in cs:
                if cb<=off+b<cb+cd:
                    pcs=[(r+x)%12 for x in q]; pc=n%12
                    clash=pc not in pcs and (pc-1)%12 in pcs
                    if clash and (d>=1 or (off+b)%2==0) and (off+b,n) not in seen:
                        seen.add((off+b,n)); bad.append(f"bar{int((off+b)//4)+1}.{(off+b)%4:g} {N[pc]}({d}) on {N[r]}{q}")
    print(k,tot,'notes; rubs:',bad)
print()
for k in ALL:
    sr,y=W.read(f'out/{k}_loop.wav'); y=y.astype(float).mean(1)/32768; f,p=welch(y,sr,nperseg=8192)
    b=[(30,80),(80,160),(160,320),(320,640),(640,1280),(1280,2560),(2560,5120),(5120,10000),(10000,16000)]
    e=[10*np.log10(p[(f>=a)&(f<c)].sum()) for a,c in b]; print(f"{k:8}",' '.join(f"{x-max(e):6.1f}" for x in e))
