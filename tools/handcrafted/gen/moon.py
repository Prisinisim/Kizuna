# The moon that falls into the river, and hangs over the kite: python3 moon.py
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
import numpy as np
g=np.random.default_rng(4); C=[]
while len(C)<17:
    d=g.normal(size=3); d/=np.linalg.norm(d); r=g.uniform(.10,.30)
    if all(np.arccos(np.clip(d@e,-1,1))>(r+q)*1.02 for e,q in C): C.append((d,r))
def f(P):
    n=np.linalg.norm(P,axis=1); u=P/(n[:,None]+1e-9); h=np.ones(len(P))
    for d,r in C:
        a=np.arccos(np.clip(u@d,-1,1))/r
        h-=np.where(a<1.35,.30*r*np.exp(-(a/.72)**4)-.10*r*np.exp(-((a-1.02)/.17)**2),0)
    return n-h
def col(V,N):
    u=V/np.linalg.norm(V,axis=1)[:,None]; c=np.tile(np.array([.98,.92,.72]),(len(V),1))
    for d,r in C:
        a=np.arccos(np.clip(u@d,-1,1))/r; k=np.clip(1.05-a,0,1)[:,None]**.6
        c=c*(1-k*.55)+np.array([.86,.76,.60])*k*.55
    return c
M=Model('moon'); M.ground=False; M.top=0
M.add('m',f,col,'plain',(-1.15,)*3,(1.15,)*3,80,2600,gloss=.1,emis=.42,ao=False)
M.save()
