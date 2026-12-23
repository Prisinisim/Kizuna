import numpy as np
from PIL import Image, ImageFilter
N=192*4; y,x=np.mgrid[0:N,0:N]; x=(x-N/2+.5)/(N/2); y=(y-N/2+.5)/(N/2); r=np.hypot(x,y); aa=6/N
h=lambda s:np.array([int(s[i:i+2],16)/255 for i in(1,3,5)])
S=lambda a,b,v:(lambda t:t*t*(3-2*t))(np.clip((v-a)/(b-a),0,1))
def mix(c,d,k): return c*(1-k[...,None])+np.asarray(d)*k[...,None]
def blob(cx,cy,rr): return 1-S(rr-aa,rr+aa,np.hypot(x-cx,y-cy))
rng=np.random.default_rng(3); no=np.asarray(Image.fromarray((rng.random((24,24))*255).astype('u1')).resize((N,N),3))/255-.5
def disc(k):
    top,low,hill,hill2=[('#8fc3ee','#ffd9b0','#8dbb7a','#5f9a5c'),('#3f9be0','#bfe6f6','#6fb75a','#4a9348'),('#7a6bc0','#ff9d58','#a9604f','#74405a'),('#152258','#40599f','#22386c','#16264c'),('#5f7ea6','#a9c2d6','#5c9468','#467a56'),('#6d8fae','#b4cbd6','#7fa596','#5f8a7c')][k]
    c=mix(np.zeros((N,N,3))+h(top),h(low),S(-.7,.35,y+no*.10))
    sx,sy,sr,sc=[(.12,.20,.27,'#fff0b8'),(0,-.22,.27,'#fff3b0'),(-.10,.22,.31,'#ffe08a'),(.05,-.16,.34,'#fbf6da'),(9,9,.1,'#ffffff'),(.10,-.22,.24,'#fffdf2')][k]
    d=np.hypot(x-sx,y-sy); c=mix(c,h(['#ffd48a','#fff6c4','#ffc06a','#8fa8ee','#ffffff','#ffffff'][k]),np.exp(-np.maximum(d-sr,0)*5)*.75 if k!=3 else np.exp(-(d*2.2)**2)*.35)
    if k==1:
        a=np.arctan2(y-sy,x-sx); ray=(1-S(.10,.16,np.abs(((a/np.pi*5)%1)-.5)*1.0*d/.40))*S(sr+.05,sr+.07,d)*(1-S(sr+.15,sr+.17,d)); c=mix(c,h('#ffe278'),ray)
    if k==3:
        for i in range(16):
            a,b=rng.random()*6.28,rng.uniform(.3,.72); c=mix(c,(1,1,.95),blob(np.cos(a)*b,np.sin(a)*b-.12,rng.uniform(.014,.03)))
        m=blob(sx,sy,sr)*(1-blob(sx+.17,sy-.09,sr*.86)); c=mix(c,h(sc),m)
    else:
        c=mix(c,h(sc),blob(sx,sy,sr)); c=mix(c,(1,1,1),blob(sx-.08,sy-.09,sr*.45)*.35)
    c=mix(c,h(hill),S(-aa,aa,y-(.40+.10*np.sin(x*3.3+1)))); c=mix(c,h(hill2),S(-aa,aa,y-(.56-.09*np.sin(x*4.0+.4))))
    if k==4:   # a cloud, and drops
        cl=np.zeros((N,N)); sh=np.zeros((N,N))
        for cx,cy,rr in[(-.30,-.20,.20),(-.08,-.34,.27),(.20,-.26,.24),(.38,-.16,.16),(-.10,-.14,.20),(.12,-.13,.20)]: cl=np.maximum(cl,blob(cx,cy,rr)); sh=np.maximum(sh,blob(cx+.02,cy+.09,rr*.92)*cl)
        c=mix(c,h('#ffffff'),cl); c=mix(c,h('#b9cade'),cl*S(-.22,.04,y+no*.08)*.9)
        for cx,cy in[(-.34,.20),(-.06,.14),(.24,.20),(-.20,.46),(.08,.42),(.38,.44)]:
            u=(x-cx)+(y-cy)*.22; v=y-cy; w=.052*np.clip((v+.13)/.16,0,1); d1=np.where(v<.03,np.abs(u)-w,np.hypot(u,v-.03)-.052); c=mix(c,h('#e6f6ff'),(1-S(-aa,aa,d1))*S(-.14,-.12,v))
    if k==5:   # three soft bands
        for cy,x0,x1,w in[(-.02,-.42,.50,.078),(.20,-.56,.34,.082),(.42,-.34,.52,.082)]:
            yy=y-cy-.045*np.sin(x*7.5+cy*9); xx=np.clip(x,x0,x1); c=mix(c,h('#ffffff'),(1-S(w-aa,w+aa,np.hypot(x-xx,yy)))*.96)
    if k in(2,3):   # a lantern on the hill
        g=np.exp(-(np.hypot(x-.30,y-.46)*5)**2); c=mix(c,h('#ffb452'),g*.7); body=((x-.30)/.105)**2+((y-.46)/.13)**2; c=mix(c,h('#ffe3a0'),1-S(.85,1.1,body)); c=mix(c,h('#b3322a'),(np.abs(x-.30)<.07)*((np.abs(y-.325)<.022)|(np.abs(y-.595)<.022))*1.)
    c*= (1-.20*S(.55,.80,r))[...,None]
    # rim: cream enamel with a brown edge
    rim=S(.765-aa,.765+aa,r); lit=.5+.5*np.clip(-(x*.5+y*.85)/np.maximum(r,.01),-1,1)
    c=mix(c,h('#6b4a2c')*(.75+.5*lit)[...,None],rim); c=mix(c,h('#f7e6c2')*(.80+.24*lit)[...,None],S(.80-aa,.80+aa,r)); c=mix(c,h('#6b4a2c')*(.6+.4*lit)[...,None],S(.955-aa,.955+aa,r))
    a=1-S(.985-aa,.985+aa,r)
    im=Image.fromarray((np.dstack([np.clip(c,0,1),a])*255).astype('u1'),'RGBA'); return im.resize((192,192),3)
o=Image.new('RGBA',(1152,344))
for i in range(6):
    d=disc(i); o.paste(d,(i*192,0)); o.paste(d.resize((96,96),Image.BOX),(i*192,196)); o.paste(d.resize((48,48),Image.BOX),(i*192,294))
o.save('proj/art/hours.png'); b=Image.new('RGB',o.size,(120,160,90)); b.paste(o,(0,0),o); b.save('/tmp/hours.png')
