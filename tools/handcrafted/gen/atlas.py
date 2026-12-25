"""Eyes, crests and marks painted once into one sheet."""
import skia, numpy as np, os
from kit import AT, HERE
CW,CH=256,192
S=skia.Surface(*AT); c=S.getCanvas(); c.clear(0xffffffff)
CELL={}; SW={}
def hx(h,a=1.): h=h.lstrip('#'); return skia.Color(int(h[0:2],16),int(h[2:4],16),int(h[4:6],16),int(255*a))
def mix(a,b,t): A=[int(a.lstrip('#')[i:i+2],16) for i in(0,2,4)]; B=[int(b.lstrip('#')[i:i+2],16) for i in(0,2,4)]; return '#%02x%02x%02x'%tuple(int(x+(y-x)*t) for x,y in zip(A,B))
def P(col,a=1.,w=None,blur=0,sh=None):
    k=dict(AntiAlias=True)
    if sh is None: k['Color']=hx(col,a) if isinstance(col,str) else col
    else: k['Shader']=sh
    if w: k.update(Style=skia.Paint.kStroke_Style,StrokeWidth=float(w),StrokeCap=skia.Paint.kRound_Cap)
    if blur: k['MaskFilter']=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,float(blur))
    return skia.Paint(**k)
def cell(name):
    i=len(CELL)+1; x,y=(i%8)*CW,(i//8)*CH
    if y+CH>AT[1]: raise SystemExit('atlas full')
    CELL[name]=(x+2,y+2,CW-4,CH-4); c.save(); c.clipRect(skia.Rect.MakeXYWH(x,y,CW,CH)); c.translate(x+CW/2,y+CH/2); return CELL[name]
def eye(name,iris='#3f6fd0',dark=None,light=None,pupil='round',r=(62,74),off=(0,2),scl='#f3f1f4',scl2='#aeb2cc',glow=False,pr=.42):
    """a painted eye: sclera, iris with depth, lid shadow and two catchlights"""
    cell(name); dark=dark or mix(iris,'#0b0a1c',.72); light=light or mix(iris,'#ffc27a',.60); rx,ry=r; ox,oy=off; SW[len(CELL)]=(iris,dark,light,'#%02x%02x%02x'%(int(rx*2),int(ry*2),dict(round=0,slit=80,oval=160)[pupil]))
    c.drawRect(skia.Rect(-128,-96,128,96),P(None,sh=skia.GradientShader.MakeLinear([skia.Point(0,-96),skia.Point(0,70)],[hx(scl2),hx(scl)],[0,.72])))
    for m in(-1,1): c.drawOval(skia.Rect(m*118-46,-70,m*118+46,80),P('#d98f8f',.35,blur=16))
    c.drawOval(skia.Rect(ox-rx-5,oy-ry-5,ox+rx+5,oy+ry+5),P(dark,.55,blur=5))
    o=skia.Rect(ox-rx,oy-ry,ox+rx,oy+ry); c.save(); p=skia.Path(); p.addOval(o); c.clipPath(p,True)
    c.drawRect(o,P(None,sh=skia.GradientShader.MakeLinear([skia.Point(0,oy-ry),skia.Point(0,oy+ry)],[hx(dark),hx(mix(iris,dark,.35)),hx(iris),hx(light)],[0,.34,.66,1])))
    g=np.random.default_rng(3)
    for i in range(70):
        a=g.uniform(0,6.283); r0,r1=g.uniform(.38,.55),g.uniform(.7,.98); q=light if g.random()<.6 else dark
        c.drawLine(ox+np.cos(a)*rx*r0,oy+np.sin(a)*ry*r0,ox+np.cos(a)*rx*r1,oy+np.sin(a)*ry*r1,P(q,.22,w=2.2))
    c.drawOval(skia.Rect(ox-rx*.74,oy+ry*.18,ox+rx*.74,oy+ry*.98),P(light,.55,blur=9))
    c.drawOval(o,P(dark,.95,w=9)); 
    if pupil=='round': c.drawOval(skia.Rect(ox-rx*pr,oy-ry*pr,ox+rx*pr,oy+ry*pr),P(mix(dark,'#050410',.75)))
    elif pupil=='slit': c.drawOval(skia.Rect(ox-rx*.20,oy-ry*.86,ox+rx*.20,oy+ry*.86),P('#08050c'))
    elif pupil=='oval': c.drawOval(skia.Rect(ox-rx*.46,oy-ry*.62,ox+rx*.46,oy+ry*.62),P(mix(dark,'#050208',.8)))
    c.drawRect(skia.Rect(-128,-96,128,oy-ry*.38),P('#0a0818',.42,blur=14)); c.restore()
    c.drawOval(skia.Rect(ox-rx*.62,oy-ry*.70,ox-rx*.62+rx*.62,oy-ry*.70+ry*.62),P('#ffffff')); c.drawOval(skia.Rect(ox+rx*.26,oy+ry*.34,ox+rx*.26+rx*.30,oy+ry*.34+ry*.26),P('#ffffff',.85))
    c.restore(); return CELL[name]
def bead(name,col='#1a1220',glow='#ffffff'):
    """round black bead eye"""
    cell(name); SW[len(CELL)]=('#2a2233','#05040a','#5a5066','#ffff00'); c.drawRect(skia.Rect(-128,-96,128,96),P(None,sh=skia.GradientShader.MakeLinear([skia.Point(0,-96),skia.Point(0,96)],[hx('#05040a'),hx(mix(col,'#ffffff',.25))])))
    c.drawOval(skia.Rect(-50,-62,-2,-14),P('#ffffff')); c.drawOval(skia.Rect(22,22,44,44),P('#ffffff',.8)); c.restore(); return CELL[name]
def crest(name,fg,bg):
    cell(name); c.drawRect(skia.Rect(-128,-96,128,96),P(bg)); c.scale(.17,.17); c.drawCircle(0,0,430,P(fg,w=46))
    for i in range(4): c.save(); c.rotate(90*i+45); c.drawOval(skia.Rect(-92,-300,92,-20),P(fg,w=44)); c.restore()
    c.save(); c.rotate(45); c.drawRect(skia.Rect(-42,-42,42,42),P(fg)); c.restore(); c.restore()
HU=dict(hero='#8a4a24',elder='#7d6a4a',rival='#c23a3e',villager='#5f8f4a',fisher='#3f93a8',guard='#8a6a3a',master='#7a4fb0',ronin='#9a7a2c',student='#4a86c8',keeper='#c0567e',merchant='#b8803a',monk='#6a5a4a')
for k,v in HU.items():
    if k in('elder','monk'): continue
    eye(k,v,r=(76,78),scl='#fffaf4',scl2='#c9bfc6')
eye('kohaku','#e8901c',dark='#4a1a08',light='#ffd878',pupil='oval',r=(92,86),off=(0,0),scl='#4a2214',scl2='#220d08')
eye('snake','#ffd42a',dark='#8a3a00',light='#fff7a0',pupil='slit',r=(112,92),off=(0,0),scl='#ffd42a',scl2='#c87a10')
eye('wild_gold','#f0b428',pupil='oval',r=(84,86),off=(0,0),scl='#f7ecd0',scl2='#b9a88c')
eye('wild_teal','#38c0b0',pupil='round',r=(84,86),off=(0,0),scl='#eef7f4',scl2='#9cb8b8')
eye('wild_red','#ff5a3a',dark='#5a0a14',pupil='slit',r=(96,88),off=(0,0),scl='#ffe0a0',scl2='#c86a3a')
eye('wild_blue','#58a0f0',pupil='round',r=(84,86),off=(0,0),scl='#f2f5fb',scl2='#a8b4d0')
bead('bead'); crest('crestw','#f4f2ec','#2747a0'); crest('crestr','#b8301f','#ffd9a0'); crest('crestg','#e8b64c','#1d1a30'); crest('markr','#c8371f','#ffeec4')
cell('kizuna'); c.drawRect(skia.Rect(-128,-96,128,96),P('#fbf3df')); c.save(); c.scale(1,.75)
for q in([(-44,-88),(-72,-56),(-42,-50)],[(-24,-68),(-70,-14),(-20,-20)],[(-32,-36),(-16,-8)],[(-48,-16),(-48,80)],[(-68,14),(-84,52)],[(-30,12),(-14,46)],[(22,-76),(35,-46)],[(78,-80),(61,-46)],[(14,-30),(84,-32)],[(2,14),(94,11)],[(48,-90),(48,88)]):
    pa=skia.Path(); pa.moveTo(*q[0]); [pa.lineTo(*z) for z in q[1:]]; k=P('#2a1c1c',w=13); k.setStrokeJoin(skia.Paint.kRound_Join); c.drawPath(pa,k)
c.restore(); c.restore()
eye('ash','#66707e',r=(76,78),scl='#fffaf4',scl2='#c9bfc6'); eye('night','#3a3448',light='#8a7aa8',r=(76,78),scl='#fffaf4',scl2='#c9bfc6')
# what the model shader needs to draw each eye itself, sharp at any size: iris, dark, light, then its width, height and pupil
for i,q in SW.items():
    for k,h in enumerate(q): c.drawRect(skia.Rect.MakeXYWH(i%8*256+k*64,768+i//8*64,64,64),P(h))
def out(p): S.makeImageSnapshot().save(p)
if __name__=='__main__':
    d=os.path.join(HERE,'../proj/art'); os.makedirs(d,exist_ok=True); out(d+'/atlas.png'); print(CELL)
