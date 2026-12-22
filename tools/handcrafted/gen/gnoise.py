import numpy as np, os
from PIL import Image
N=512; rng=np.random.default_rng(1); f=np.hypot(*np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N))
def band(lo,hi,p=1.): a=np.fft.ifft2(np.fft.fft2(rng.normal(size=(N,N)))*np.where((f>=lo)&(f<=hi),1/np.maximum(f,1)**p,0)).real; r=np.argsort(np.argsort(a.ravel())).reshape(N,N)/(N*N-1.); return r*.5+.5*np.clip((a-a.mean())/a.std()*.2+.5,0,1)
def worley(n,k=2):
    p=rng.uniform(0,N,(n,2)); y,x=np.mgrid[0:N,0:N].astype(np.float32); d=np.full((k,N,N),1e9,np.float32)
    for q in p:
        dx=np.abs(x-q[0]); dy=np.abs(y-q[1]); e=np.hypot(np.minimum(dx,N-dx),np.minimum(dy,N-dy)); 
        m=e<d[0]; d[1]=np.where(m,d[0],np.minimum(d[1],e)); d[0]=np.where(m,e,d[0])
    return d
big=band(2,24,1.3); fine=band(20,200,.8)
w=worley(420); peb=np.clip(1-w[0]/7.5,0,1)*(rng.random()*.0+1); sel=np.clip((band(4,20,1)-.5)*4,0,1); peb=peb*sel
c=worley(120); ca=np.clip(1-(c[1]-c[0])/16,0,1)**3
Image.fromarray((np.stack([big,fine,peb,ca],-1)*255).astype(np.uint8),'RGBA').save(os.path.dirname(os.path.abspath(__file__))+'/../proj/art/gnoise.png')
