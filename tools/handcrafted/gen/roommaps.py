"""Light on the floor indoors: b shade, a warm light. -> proj/world/room_*.png (12 px a cell, 2 cells round)"""
import json,os,numpy as np
from PIL import Image,ImageFilter
H=os.path.expanduser('~/w/k2/'); d=json.load(open(H+'data.json')); T=d['tiles']; PX,PAD=12,2
LAMP=dict(dojo=[(1.45,2.4),(10.55,2.4),(1.5,12.4),(10.5,12.4)],onsen=[(1.5,5.5),(10.5,5.5),(1.4,1.6),(10.6,1.6)],shop=[(5.6,2.0),(8.5,3.4),(1.45,6.4)],home=[(1.4,3.2),(6.5,2.0)])
WIN=dict(dojo=[(4.5,.9),(7.5,.9)],onsen=[],shop=[(5.,.9)],home=[(4.,.9)])
for k in LAMP:
    M=d['areas']['tsurugi_'+k]['map']; h,w=len(M),len(M[0]); y,x=np.mgrid[0:(h+2*PAD)*PX,0:(w+2*PAD)*PX]; X=(x+.5)/PX-PAD; Y=(y+.5)/PX-PAD
    s=np.zeros(X.shape)
    for j,r in enumerate(M):
        for i,t in enumerate(r):
            t=T[t]
            if t in('counter','shelf','pillar','rock'):
                q=dict(counter=.52,shelf=.46,pillar=.20,rock=.40)[t]; cy=j+.5-(.1 if t=='shelf' else 0); s=np.maximum(s,(np.maximum(abs(X-i-.62)-q,abs(Y-cy-.10)-q*.75)<0)*.95)
    z0=.9 if k=='onsen' else 1.35
    s=np.maximum(s,np.maximum(Y<z0+.12,np.maximum(X<1.12,X>w-1.05))*.9)
    b=np.asarray(Image.fromarray((s*255).astype('u1')).filter(ImageFilter.GaussianBlur(2.6)),float)/255
    b=np.maximum(b,.75*np.asarray(Image.fromarray((s*255).astype('u1')).filter(ImageFilter.GaussianBlur(9)),float)/255); b=np.clip(b*.9,0,1)
    a=np.zeros(X.shape)
    for lx,ly in LAMP[k]: r=np.hypot(X-lx,Y-ly); a=np.maximum(a,.85*np.exp(-(r/1.35)**2)+.25*np.exp(-(r/2.8)**2))
    g=np.zeros(X.shape)
    for wx,wy in WIN[k]:   # soft panes of window light, slanting over the floor
        u=X-wx-(Y-wy)*.42; v=Y-wy-.9; pane=(abs(u)<.68)&(v>0)&(v<2.0)&(abs(np.mod(u/.34+.5,1)-.5)>.07)&(abs(np.mod(v/.5,1)-.5)<.44); g=np.maximum(g,pane*(1-.35*np.clip(v/2,0,1)))
    g=np.asarray(Image.fromarray((g*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.6)),float)/255
    out=np.zeros(X.shape+(4,)); out[...,1]=g; out[...,2]=b; out[...,3]=a
    Image.fromarray((np.clip(out,0,1)*255).astype('u1'),'RGBA').save(H+f'proj/world/room_{k}.png'); print(k,X.shape)
