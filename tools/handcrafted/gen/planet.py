# the little world on the loading screen: its painted ground and what stands on it
import numpy as np, json, random
from PIL import Image
N=2048
y,x=np.mgrid[0:N,0:N]; X=(x+.5)/N*2-1; Y=1-(y+.5)/N*2
r=np.hypot(X,Y); a=(np.degrees(np.arctan2(X,Y)))%360     # clockwise from the top
ph=np.degrees(np.arcsin(np.clip(r,0,1)))
def noise(f,s):
    g=np.random.default_rng(s).random((f+2,f+2)); u=(X+1)/2*f; v=(Y+1)/2*f; i=u.astype(int); j=v.astype(int); p=u-i; q=v-j
    p=p*p*(3-2*p); q=q*q*(3-2*q)
    return (g[j,i]*(1-p)+g[j,i+1]*p)*(1-q)+(g[j+1,i]*(1-p)+g[j+1,i+1]*p)*q
n1=noise(9,1)*.5+noise(23,2)*.3+noise(61,3)*.2; n2=noise(140,4)*.6+noise(330,5)*.4
c=lambda h:np.array([int(h[i:i+2],16) for i in(1,3,5)],float)
LAND=['#7fb04e','#c9a24a','#93c25c','#7fbf74','#c4b65a','#9cc7a0']   # Komori, Tsurugi, Hotaru, Kawase, Fuuga, Tenku
w=(a+(n1-.5)*34)%360; im=np.zeros((N,N,3)); tot=0
for i,h in enumerate(LAND):
    d=np.abs((w-i*60-30+180)%360-180); k=np.clip((36-d)/12,0,1)[...,None]; im+=c(h)*k; tot=tot+k
im/=np.maximum(tot,1e-3)
im*=(1+(n1-.5)[...,None]*.30+(n2-.5)[...,None]*.16)
def mix(col,k): 
    global im; k=np.clip(k,0,1)[...,None]; im=im*(1-k)+c(col)*k*(1+(n2-.5)[...,None]*.14)
# water: Kawase's lake and a river winding in to the middle
def blob(ang,p,rad,sq=1.):
    # distance on the ball from a spot
    A,P=np.radians(ang),np.radians(p); z=np.sqrt(np.clip(1-r*r,0,1)); d=np.degrees(np.arccos(np.clip(X*np.sin(A)*np.sin(P)+Y*np.cos(A)*np.sin(P)+z*np.cos(P),-1,1)))
    return rad+(n1-.5)*7-d
lake=np.maximum(blob(210,40,17),blob(222,52,9)); lake=np.maximum(lake,blob(30,14,6))
for t in np.linspace(0,1,26): lake=np.maximum(lake,blob(210+(30-210)*0+20*np.sin(t*6),30-t*30,3.2))
mix('#e6d29a',(lake+2.6)/1.2); mix('#49a9c4',lake/1.0); mix('#2f86b0',(lake-4)/6)
mix('#bfe9ee',np.clip(1-np.abs(lake-.9)/.45,0,1)*.7)
# the road round the world, and trails in from it
road=6.2-np.abs(ph-81)+(n1-.5)*4+(n2-.5)*1.2
def trail(ang,p0,p1,wd=2.3):
    d=((a-ang-6*np.sin(ph/9.)+180)%360-180)*np.sin(np.radians(np.clip(ph,1,90))); return np.where((ph>p0)&(ph<p1),wd-np.abs(d)+(n1-.5)*2-3.4*np.clip(1-(ph-p0)/7,0,1)**1.5,-9)
for q in[(28,34,80),(95,28,80),(150,34,80),(262,30,80),(318,30,80)]: road=np.maximum(road,trail(*q))
mix('#8f7a45',(road+1.3)/1.3*.6); mix('#e2bf85',road/1.0); mix('#efd4a0',(road-2.4)/3*.6)
Image.fromarray(np.clip(im,0,255).astype('uint8')).save('planet_ground.png')
# things: mesh, angle from the top (clockwise), degrees from the front pole, size, turn
O=[]; rnd=random.Random(5); put=lambda *q:O.append(list(q))
T=dict(maple=[1,1,1])
lands=[('bamboo1','bamboo2','bush1'),('maple1','maple2','rock2'),('cherry1','cherry2','bush2'),('pine1','reed','rock1'),('pine2','tall1','boulder'),('cherry2','pine2','bush3')]
busy=[]
def free(an,p,g):
    for A,P,G in busy:
        d=np.hypot(((an-A+180)%360-180)*np.sin(np.radians((p+P)/2)),p-P)
        if d<g+G: return False
    return True
def place(m,an,p,s,t,g): busy.append((an,p,g)); put(m,an,p,s,t)
# behind the road, on the skyline
sky=[('torii',7,96,.44,0),('house_th42',27,98,.30,-8),('bamboo1',40,97,.46,0),('bamboo2',47,97,.50,40),('bush1',53,96,.4,0),
 ('maple1',66,97,.44,0),('house_ti42',83,98,.31,8),('maple2',97,97,.46,60),('ban_tsurugi',107,95,.44,0),('andon',114,95,.4,0),
 ('cherry1',126,97,.50,0),('house_th52',144,99,.29,6),('cherry2',159,97,.46,80),('toro',170,95,.40,0),
 ('pine1',183,97,.44,0),('house_ti42',200,98,.29,-6),('sail',214,93,.46,20),('pine2',226,97,.46,0),
 ('ban_fuuga',238,95,.46,0),('pine1',249,97,.40,30),('house_ti52',267,98,.29,0),('maple1',283,97,.38,0),('bush2',291,96,.4,0),
 ('shrine',303,96,.54,0),('cherry1',318,97,.46,50),('pine2',334,97,.46,0),('chochin',347,95,.44,0)]
for q in sky: place(*q,4 if q[0][:3] in('hou','tor') else 3)
# in front of the road
for q in[('house_ti42',42,56,.27,14,9),('torii',96,58,.30,0,7),('house_ti52',126,50,.27,-16,10),('shrine',322,54,.42,0,7),('house_th42',160,56,.27,20,9),('house_th52',270,50,.27,-12,10),
 ('bridge',216,18,.26,96,4),('toro',22,64,.32,0,3),('toro',338,62,.32,0,3),('torii',246,62,.27,0,6),('chochin',146,64,.36,0,3),('sign',30,69,.36,0,3),('chest',12,38,.62,-10,6),('house_th42',350,24,.26,20,9),('namazubo_',0,0,0,0,0)][:-1]: place(*q)
def wet(an,p):
    s=np.sin(np.radians(p)); i=int((s*np.sin(np.radians(an))+1)/2*N); j=int((1-s*np.cos(np.radians(an)))/2*N); return lake[j,i]>-2.5, road[j,i]>-1.0
for m,g,s,cnt in[('T',5.2,.30,90),('S',3.2,.30,80),('grass',2.2,.40,420),('fl',2.0,.44,260)]:
    for _ in range(cnt):
        an=rnd.random()*360; p=np.degrees(np.arccos(rnd.uniform(np.cos(np.radians(70)),1))); w_,r_=wet(an,p); L=lands[int(an//60)]
        if w_ or r_ or not free(an,p,g): continue
        k={'T':L[rnd.random()<.5],'S':L[2],'grass':rnd.choice(['grass1','grass2','grass3']),'fl':rnd.choice(['fl_pink','fl_red','fl_white','fl_blue'])}[m]
        if m=='T' and k in('reed','tall1'): k='pine1'
        place(k,an,p,s*rnd.uniform(.85,1.2),rnd.random()*360,g)
for q in[('lily',206,40,.6,0),('lily',214,44,.5,60),('lily',216,36,.55,10),('namazu',0,0,0,0)][:3]: put(*q)
LEAF=dict(tree=(.33,.60,.16),pine=(.20,.47,.18),bamboo=(.42,.68,.19),bush=(.31,.60,.16),maple=(1.02,.36,.08),cherry=(1.08,.80,.91))
for q in O:
    for k,v in LEAF.items():
        if q[0].startswith(k): f=.92+.16*rnd.random(); q.append([c_*f for c_ in v])
json.dump(dict(R=3.6,half=5.1,objs=O),open('planet.json','w')); print(len(O))
