"""The game's own interface art: panels, buttons, icons, items and logo, packed in one sheet. Drawn at 3x."""
import sys,os,json,math,shutil
G='/mnt/project-files/art-directions/source/gen'; sys.path.insert(0,G)
import ui,skia,numpy as np
from ui import C,P,lg,rr,poly,shade,panel,rbtn,T,FN
OUT=os.path.expanduser('~/w/k2/proj/art/'); A=ui.S['A']; Q={}
def sheet(n,w,h,f,**kw):
    s=skia.Surface(w,h); c=s.getCanvas(); f(c); Q[n]=(s.makeImageSnapshot(),kw)
# ---- panels, stretched in the middle by the game: [pad outside, corner margin]
def pan(n,bg=None,r=36,line=None,**k):
    def f(c):
        if line: old=A['line']; A['line']=line
        panel(c,'A',30,24,200,200,r,bg=bg)
        if line: A['line']=old
    sheet(n,260,264,f,pad=[30,24,30,40],m=[30+r+4,24+r+4,30+r+4,40+r+4])
def grad(n,top,bot,line,under,r=50):
    def f(c):
        x,y,w,h=30,24,200,200
        c.drawRRect(rr(x,y+12,w,h,r),P('#3a2412',.35,blur=14)); c.drawRRect(rr(x,y+9,w,h,r),P(under)); c.drawRRect(rr(x,y,w,h,r),P(None,sh=lg(0,y,0,y+h,[top,bot])))
        c.drawRRect(rr(x+5,y+5,w-10,h-10,r-5),P('#ffffff',.5,w=5)); c.drawRRect(rr(x,y,w,h,r),P(line,w=4))
    sheet(n,260,264,f,pad=[30,24,30,40],m=[30+r+4,24+r+4,30+r+4,40+r+4])
pan('panel'); pan('panel_s',r=28)
grad('row','#fffaf0','#fbeccd','#d9b98a','#d3ae7c',28); grad('row_on','#fff3c4','#ffdf8a','#e0912c','#b86a1c',28)
grad('red','#f8674a','#d8432f','#8a2a1c','#7a2416',56); grad('gold','#ffd070','#eda234','#a8661a','#8a5216',56); grad('blue','#5b86d8','#2f55a8','#1f3a78','#1c3468',56)
grad('green','#9ad466','#5fae40','#3c7a28','#346a22',56); grad('dim','#d8cbb4','#b9a88c','#8f7d62','#857358',56)
def bigsheet(c): c.drawRRect(rr(24,30,212,300,70),P('#3a2412',.35,blur=14)); c.drawRRect(rr(24,24,212,300,70),P(None,sh=lg(0,24,0,250,['#fff6e2','#f7e2ba']))); c.drawRRect(rr(29,29,202,290,65),P('#ffffff',.7,w=5)); c.drawRRect(rr(24,24,212,300,70),P(A['line'],w=6))
sheet('sheet',260,260,bigsheet,pad=[24,24,24,0],m=[98,98,98,20])
def barb(c): c.drawRRect(rr(2,2,92,36,18),P('#5a3d28')); c.drawRRect(rr(2,2,92,36,18),P('#7a5638',w=3))
sheet('bar',96,40,barb,pad=[2,2,2,2],m=[21,18,21,18])
def barf(c): c.drawRRect(rr(0,0,64,28,14),P('#ffffff')); c.drawRRect(rr(0,14,64,14,7),P('#000000',.10)); c.drawRRect(rr(8,5,48,8,4),P('#ffffff',1.))
def barf(c):
    c.drawRRect(rr(0,0,64,28,14),P(None,sh=lg(0,0,0,28,['#ffffff','#dcdcdc'])))
sheet('fill',64,28,barf,pad=[0,0,0,0],m=[14,13,14,13])
def shine(c): c.drawRRect(rr(0,0,40,8,4),P('#ffffff',.55))
sheet('shine',40,8,shine,pad=[0,0,0,0],m=[5,3,5,3])
# ---- round buttons
def ic(c,k,x,y,r,col,bg=None):
    m=lambda a,b:(x+a*r,y+b*r); w=max(r*.17,4)
    L=lambda *pts,cl=False,ww=w:c.drawPath(poly([m(*q) for q in pts],cl),P(col,w=ww)); F=lambda *pts:c.drawPath(poly([m(*q) for q in pts]),P(col))
    def cv(*seg,fill=True,ww=w):
        p=skia.Path(); p.moveTo(*m(*seg[0]))
        for s in seg[1:]: p.cubicTo(*m(s[0],s[1]),*m(s[2],s[3]),*m(s[4],s[5]))
        c.drawPath(p,P(col) if fill else P(col,w=ww))
    if k=='drop': cv((0,-.92),(.15,-.45,.66,-.05,.66,.34),(.66,.76,.32,.94,0,.94),(-.32,.94,-.66,.76,-.66,.34),(-.66,-.05,-.15,-.45,0,-.92))
    elif k=='wind':
        cv((-.86,-.22),(-.2,-.22,.2,-.22,.36,-.22),(.86,-.22,.80,-.86,.36,-.80),(.16,-.76,.10,-.58,.14,-.46),fill=False,ww=w*1.2); cv((-.60,.12),(0,.12,.4,.12,.56,.12),(1.0,.12,.96,.72,.56,.66),(.40,.62,.34,.50,.38,.40),fill=False,ww=w*1.2); cv((-.86,.46),(-.5,.46,-.3,.46,-.12,.46),(.26,.46,.20,.94,-.12,.88),fill=False,ww=w*1.2)
    elif k=='rock': F((-.92,.72),(-.62,-.10),(-.20,-.36),(.10,-.02),(.34,-.58),(.70,-.20),(.94,.72))
    elif k=='star':
        F(*[(math.sin(i*math.pi/5)*(.92 if i%2==0 else .42),-math.cos(i*math.pi/5)*(.92 if i%2==0 else .42)) for i in range(10)])
    elif k=='heart': cv((0,.82),(-1.25,-.02,-.86,-.94,-.36,-.74),(-.16,-.66,-.05,-.50,0,-.36),(.05,-.50,.16,-.66,.36,-.74),(.86,-.94,1.25,-.02,0,.82))
    elif k=='coin': c.drawCircle(x,y,.78*r,P(col,w=w*1.2)); c.drawRect(skia.Rect.MakeXYWH(x-.24*r,y-.24*r,.48*r,.48*r),P(col,w=w))
    elif k=='run':
        c.drawCircle(x+.26*r,y-.70*r,.19*r,P(col)); L((.10,-.36),(-.14,.14),(.24,.40),(.10,.88),ww=w*1.4); L((-.14,.14),(-.40,.46),(-.82,.44),ww=w*1.4); L((-.62,-.06),(-.36,-.34),(.10,-.36),(.38,-.04),(.72,-.10),ww=w*1.2)
    elif k=='team':
        for a,b,s in((-.42,-.10,.78),(.42,-.10,.78),(0,.12,1.)): 
            if s==1. and bg: c.drawCircle(x+a*r,y+(b-.30)*r,.36*r,P(bg)); c.drawArc(skia.Rect.MakeXYWH(x-.62*r,y+.10*r,1.24*r,1.3*r),180,180,True,P(bg))
            c.drawCircle(x+a*r,y+(b-.30)*r,.28*r*s,P(col)); c.drawArc(skia.Rect.MakeXYWH(x+(a-.50*s)*r,y+(b+.06)*r,1.0*s*r,1.24*s*r),180,180,True,P(col))
    elif k=='x': L((-.56,-.56),(.56,.56),ww=w*1.7); L((.56,-.56),(-.56,.56),ww=w*1.7)
    elif k=='back': L((.30,-.66),(-.36,0),(.30,.66),ww=w*1.7)
    elif k=='next': L((-.30,-.66),(.36,0),(-.30,.66),ww=w*1.7)
    elif k=='down': F((-.60,-.30),(.60,-.30),(0,.52))
    elif k=='plus': L((0,-.62),(0,.62),ww=w*1.7); L((-.62,0),(.62,0),ww=w*1.7)
    elif k=='minus': L((-.62,0),(.62,0),ww=w*1.7)
    elif k=='check': L((-.66,.04),(-.18,.52),(.70,-.48),ww=w*1.8)
    elif k=='cog':
        for i in range(8): a=i*math.pi/4; L((math.cos(a)*.58,math.sin(a)*.58),(math.cos(a)*.84,math.sin(a)*.84),ww=w*1.7)
        c.drawCircle(x,y,.50*r,P(col,w=w*1.9))
    elif k=='book':
        L((0,-.50),(0,.70)); cv((0,-.50),(-.25,-.74,-.60,-.74,-.86,-.62),(-.86,-.2,-.86,.2,-.86,.56),(-.60,.44,-.25,.44,0,.70),fill=False); cv((0,-.50),(.25,-.74,.60,-.74,.86,-.62),(.86,-.2,.86,.2,.86,.56),(.60,.44,.25,.44,0,.70),fill=False)
    elif k=='armor': cv((-.30,-.80),(-.2,-.5,.2,-.5,.30,-.80),(.55,-.75,.8,-.6,.86,-.30),(.75,-.1,.62,-.06,.58,-.04),(.56,.3,.60,.6,.62,.84),(.2,.94,-.2,.94,-.62,.84),(-.60,.6,-.56,.3,-.58,-.04),(-.62,-.06,-.75,-.1,-.86,-.30),(-.8,-.6,-.55,-.75,-.30,-.80))
    elif k=='charm': L((0,-.92),(0,-.56)); F((-.46,-.30),(-.24,-.56),(.24,-.56),(.46,-.30),(.46,.86),(-.46,.86)); 
    elif k=='spring':
        for a in(-.42,0,.42): cv((a,-.86),(a+.22,-.60,a-.22,-.40,a,-.08),fill=False)
        cv((-.80,-.02),(-1.1,.60,-.4,.80,0,.80),(.4,.80,1.1,.60,.80,-.02),fill=False,ww=w*1.2)
    elif k=='box': L((-.76,-.30),(.76,-.30),(.76,.74),(-.76,.74),cl=True,ww=w*1.2); L((-.62,-.30),(-.44,-.72),(.44,-.72),(.62,-.30),ww=w*1.2); L((-.22,.10),(.22,.10),ww=w*1.4)
    elif k=='hand': cv((-.70,.20),(-.4,.0,-.2,.0,.0,.16),(.3,.2,.5,.2,.44,.36),(.3,.44,.1,.40,-.02,.40),(.3,.46,.6,.20,.84,.10),(1.0,.2,.6,.66,.2,.78),(-.1,.86,-.4,.70,-.70,.70)); c.drawCircle(x,y-.42*r,.30*r,P(col))
    elif k=='sound': F((-.86,-.26),(-.50,-.26),(-.08,-.62),(-.08,.62),(-.50,.26),(-.86,.26)); c.drawArc(skia.Rect.MakeXYWH(x-.30*r,y-.42*r,.84*r,.84*r),-50,100,False,P(col,w=w)); c.drawArc(skia.Rect.MakeXYWH(x-.50*r,y-.76*r,1.52*r,1.52*r),-50,100,False,P(col,w=w))
    elif k=='note': L((-.30,.56),(-.30,-.66),(.62,-.82),(.62,.40),ww=w*1.1); c.drawOval(skia.Rect.MakeXYWH(x-.80*r,y+.34*r,.56*r,.42*r),P(col)); c.drawOval(skia.Rect.MakeXYWH(x+.12*r,y+.18*r,.56*r,.42*r),P(col))
    elif k=='cam':
        L((-.86,-.38),(-.44,-.38),(-.26,-.68),(.26,-.68),(.44,-.38),(.86,-.38),(.86,.62),(-.86,.62),cl=True,ww=w*1.25); c.drawCircle(x,y+.10*r,.30*r,P(col,w=w*1.2))
    elif k=='eye':
        cv((-.92,.0),(-.5,-.62,.5,-.62,.92,0),(.5,.62,-.5,.62,-.92,0),fill=False,ww=w*1.2); c.drawCircle(x,y,.27*r,P(col))
    elif k=='frame':
        L((-.70,-.82),(.70,-.82),(.70,.82),(-.70,.82),cl=True,ww=w*1.2); L((-.44,-.54),(.44,-.54),(.44,.34),(-.44,.34),cl=True,ww=w*.8); F((-.40,.30),(-.10,-.12),(.08,.10),(.20,-.02),(.40,.30))
    elif k=='film':
        c.drawCircle(x,y,.36*r,P(col))
        for i in range(8): a=i*math.pi/4; L((math.cos(a)*.60,math.sin(a)*.60),(math.cos(a)*.88,math.sin(a)*.88),ww=w*1.1)
    else: ui.icon(c,k,x,y,r,col,bg)
orig=ui.icon
ALL='sword shield counter flame moon focus head bag map menu talk paw knot excl drop wind rock star heart coin run team x back next down plus minus check cog book armor charm spring box hand sound note cam eye frame film'.split()
for k in ALL: sheet('i_'+k,96,96,lambda c,k=k:ic(c,k,48,48,42,'#ffffff','#b0b0b0'))
def rb(n,k,col,r=70):
    def f(c):
        q=ui.icon; ui.icon=lambda c,k2,x,y,rr_,cl,bg=None: ic(c,k2,x,y,rr_,cl,bg); rbtn(c,'A',r+18,r+12,r,k,col); ui.icon=q
    sheet('b_'+n,2*r+36,2*r+44,f,r=r,c=[r+18,r+12])
ui.icon=orig
_ic=ic
def ic(c,k,x,y,r,col,bg=None,_f=_ic):
    s=ui.icon; ui.icon=orig; _f(c,k,x,y,r,col,bg); ui.icon=s
rb('bag','bag',A['gold']); rb('menu','menu',A['acc2']); rb('talk','talk',A['acc'],116); rb('talk_off','talk','#b9a88c',116); rb('pal','paw',A['acc2'],78)
rb('strike','sword',A['acc'],98); rb('guard','shield',A['acc2'],98); rb('counter','counter',A['gold'],98)
rb('team','team',A['gold']); rb('run','run','#7a9a50'); rb('close','x',A['acc']); rb('back','back',A['acc2']); rb('next','next',A['acc2']); rb('plus','plus',A['gold'],50); rb('minus','minus',A['gold'],50)
rb('shutter','cam',A['acc'],116)
def ring(c): c.drawCircle(120,120,106,P('#ffd86a',.55,w=16,blur=8)); c.drawCircle(120,120,106,P('#fff0b0',w=9)); 
sheet('ring',240,240,ring,r=98,c=[120,120])
def base(c): c.drawCircle(180,180,165,P('#fff4de',.38)); c.drawCircle(180,180,165,P('#ffffff',.8,w=8))
def knob(c): c.drawCircle(100,108,80,P('#7a4a22',.6,blur=8)); c.drawCircle(100,100,78,P(None,sh=lg(0,40,0,180,['#fffaf0','#ecc98e']))); c.drawCircle(100,100,78,P('#b98a54',w=5)); c.drawCircle(100,100,68,P('#ffffff',.6,w=5))
sheet('stick',360,360,base,r=165,c=[180,180]); sheet('knob',200,200,knob,r=78,c=[100,100])
def disc(n,col): sheet(n,124,124,lambda c:(c.drawCircle(62,64,56,P('#3a2412',.25,blur=3)),c.drawCircle(62,62,56,P(None,sh=lg(0,6,0,118,[shade(col,1.15),shade(col,.88)]))),c.drawCircle(62,62,51,P('#ffffff',.4,w=4))),r=56,c=[62,62])
for n,k in dict(fire='#e2512f',water='#3a7ed0',wind='#35a08a',earth='#a8703c',sky='#7a55b8',red='#d8432f',blue='#2f55a8',gold='#e9a63a').items(): disc('d_'+n,k)
def key(c): c.drawRRect(rr(6,12,76,72,16),P('#8a6a4c')); c.drawRRect(rr(6,6,76,70,16),P('#fffaf0')); c.drawRRect(rr(6,6,76,70,16),P('#8a6a4c',w=4))
sheet('key',88,92,key,pad=[6,6,6,8],m=[26,24,26,30])
def tapring(c): c.drawCircle(48,48,38,P('#ffffff',.95,w=9)); c.drawCircle(48,48,38,P('#d8432f',.9,w=4)); c.drawCircle(48,48,9,P('#d8432f'))
sheet('tap',96,96,tapring)
# ---- things you carry: small painted objects with a brown outline
OL='#5a3420'
def ob(c,p,cols,box=None,w=7):
    b=p.getBounds(); c.drawPath(p,P(OL,w=w*2)); c.drawPath(p,P(None,sh=lg(0,b.top(),0,b.bottom(),cols)))
def pth(*seg,cl=True):
    p=skia.Path(); p.moveTo(*seg[0])
    for s in seg[1:]: (p.lineTo if len(s)==2 else p.cubicTo)(*s)
    if cl: p.close()
    return p
def shp(f): p=skia.Path(); f(p); return p
def hl(c,p,a=.5,w=6): c.drawPath(p,P('#ffffff',a,w=w))
def item(n,f): sheet('t_'+n,160,160,f)
def f_herb(c):
    for a,k in((-38,0),(34,1),(-2,2)):
        c.save(); c.translate(80,128); c.rotate(a); p=pth((0,0),(-34,-30,-30,-78,0,-104),(30,-78,34,-30,0,0)); ob(c,p,['#b6e07a','#4f9a3a']); c.drawLine(0,-10,0,-84,P('#e4f7b8',.8,w=4)); c.restore()
    c.drawRRect(rr(58,112,44,22,9),P(OL)); c.drawRRect(rr(64,117,32,12,6),P('#d8432f'))
def f_salve(c):
    ob(c,shp(lambda p:p.addRRect(rr(28,58,104,78,26))),['#7fc4d8','#3a86a8']); ob(c,shp(lambda p:p.addRRect(rr(22,36,116,34,14))),['#fff3d6','#e4c48a']); c.drawRRect(rr(56,86,48,32,8),P('#fff6e0')); ic(c,'heart',80,102,12,'#d8432f'); hl(c,pth((42,84),(42,104),cl=False))
def f_elixir(c):
    ob(c,pth((62,34),(98,34),(98,62),(98,70,132,82,132,112),(132,140,28,140,28,112),(28,82,62,70,62,62)),['#ffd9f0','#c04a9a']); c.save(); c.clipPath(pth((62,34),(98,34),(98,62),(98,70,132,82,132,112),(132,140,28,140,28,112),(28,82,62,70,62,62)),True); c.drawRect(skia.Rect.MakeXYWH(0,0,160,86),P('#fff6fb',.8)); c.restore(); ob(c,shp(lambda p:p.addRRect(rr(56,18,48,22,8))),['#d8a060','#9a6432']); ic(c,'star',84,110,18,'#fff0b0'); hl(c,pth((44,104),(44,118),cl=False))
def f_bell(c):
    ob(c,pth((80,34),(118,34,118,80,124,108),(130,122),(30,122),(36,108),(42,80,42,34,80,34)),['#ffe08a','#d8902c']); c.drawCircle(80,130,14,P(OL)); c.drawCircle(80,130,8,P('#ffe08a')); ob(c,shp(lambda p:p.addCircle(80,26,12)),['#f0674a','#b8321f'],w=5); c.drawLine(38,104,122,104,P('#a8661a',w=5)); hl(c,pth((58,62),(54,78,54,86,52,92),cl=False))
def f_onigiri(c):
    p=pth((80,24),(100,24,142,100,138,120),(134,138,26,138,22,120),(18,100,60,24,80,24)); ob(c,p,['#ffffff','#ece4d4']); ob(c,shp(lambda q:q.addRRect(rr(54,92,52,46,6))),['#3c5a48','#22382c'],w=3); hl(c,pth((64,50),(54,66),cl=False),.9)
def f_incense(c):
    for i,(a,b) in enumerate(((62,-8),(80,0),(98,8))): c.drawLine(80+b*.3,120,a,48,P(OL,w=11)); c.drawLine(80+b*.3,120,a,48,P('#b86a8a',w=6)); c.drawCircle(a,48,7,P('#ff8a3c'))
    c.drawPath(pth((80,40),(100,28,60,20,82,6),cl=False),P('#ffffff',.8,w=7)); ob(c,pth((40,100),(120,100),(116,138),(44,138)),['#6ab0a0','#2f7a70']); c.drawLine(48,112,112,112,P('#ffe08a',w=5))
def f_mochi(c):
    ob(c,shp(lambda p:p.addOval(skia.Rect.MakeXYWH(20,76,120,58))),['#fff8ee','#f0dcc8']); ob(c,shp(lambda p:p.addOval(skia.Rect.MakeXYWH(38,44,84,50))),['#ffe4ea','#f4b4c4']); ob(c,pth((80,46),(94,24,112,26,116,30),(108,44,92,50,80,46)),['#a4d870','#4f9a3a'],w=4); hl(c,pth((54,66),(58,58,64,56,68,55),cl=False),.9)
for n in 'herb salve elixir bell onigiri incense mochi'.split(): item(n,globals()['f_'+n])
def katana(blade,edge,grip,guard,glow=None):
    def f(c):
        c.save(); c.translate(80,80); c.rotate(45)
        b=pth((-9,24),(-10,-20,-8,-60,8,-88),(10,-50,10,-10,9,24))
        if glow: c.drawPath(b,P(glow,.8,w=16,blur=9))
        ob(c,b,blade,w=6); c.drawPath(pth((4,-72),(6,-40,6,-10,5,20),cl=False),P(edge,.9,w=4)); ob(c,shp(lambda p:p.addRRect(rr(-9,28,18,54,7))),grip,w=6)
        for i in range(4): c.drawLine(-7,38+i*12,7,44+i*12,P('#ffffff',.45,w=4))
        ob(c,shp(lambda p:p.addRRect(rr(-22,20,44,13,6))),guard,w=5); c.restore()
    return f
item('bamboo_katana',katana(['#d8e48a','#9ab84a'],'#f4facb',['#8a5a34','#6a4022'],['#c8a050','#8a6428']))
item('iron_katana',katana(['#d4dae0','#9aa4b0'],'#ffffff',['#4a4a5a','#2c2c3a'],['#8a7a6a','#5a4c40']))
item('flame_katana',katana(['#ffd27a','#e2512f'],'#fff3c0',['#8a2a1c','#5a1a12'],['#ffd070','#c8842c'],'#ff8a3c'))
item('steel_katana',katana(['#eaf4ff','#a8bcd4'],'#ffffff',['#2f55a8','#1f3a78'],['#ffd070','#c8842c']))
item('moon_katana',katana(['#f4ecff','#a48ae0'],'#ffffff',['#4a3a8a','#2c2260'],['#fff0b0','#d8a84a'],'#c8b0ff'))
def dou(cols,cord,trim):
    def f(c):
        for m in(-1,1): ob(c,pth((80+m*30,40),(80+m*62,44),(80+m*68,84),(80+m*40,80)),cols)
        ob(c,pth((50,34),(66,48,94,48,110,34),(118,60),(114,104),(46,104),(42,60)),cols)
        for i in range(3): ob(c,pth((46+i*24,108),(66+i*24,108),(68+i*24,138),(44+i*24,138)),cols,w=5)
        for y in(64,80,96): c.drawLine(52,y,108,y,P(cord,w=6)); [c.drawLine(x,y-5,x,y+5,P('#ffffff',.35,w=3)) for x in(64,80,96)]
        c.drawCircle(80,54,8,P(trim))
    return f
item('leather_do',dou(['#c88a50','#8a5a30'],'#5a3420','#ffd070')); item('stone_do',dou(['#b4bcae','#747e70'],'#5a8a40','#a4d870')); item('lacquer_do',dou(['#f0674a','#a82c1c'],'#ffd070','#ffe08a')); item('river_do',dou(['#7fc4e8','#2f6ab0'],'#eaf6ff','#ffffff')); item('dragon_do',dou(['#5a4a8a','#2a2050'],'#ffc84a','#ff6a4a'))
def charm(cols,ick,icol):
    def f(c):
        c.drawPath(pth((80,44),(60,10,100,10,80,44),cl=False),P(OL,w=13)); c.drawPath(pth((80,44),(60,10,100,10,80,44),cl=False),P('#ffd070',w=7))
        ob(c,pth((60,40),(100,40),(118,60),(118,140),(42,140),(42,60)),cols); c.drawPath(pth((52,66),(52,130),(108,130),(108,66)),P('#ffffff',.5,w=3.5)); ic(c,ick,80,98,20,icol); c.drawCircle(80,44,8,P('#fff0c0'))
    return f
item('kite_charm',charm(['#8ad0f0','#3a86c0'],'wind','#ffffff')); item('lucky_charm',charm(['#ffd070','#d88a24'],'coin','#7a3a10')); item('scholar_charm',charm(['#b89ae8','#6a4ab0'],'star','#fff0b0')); item('wind_charm',charm(['#8adcb8','#2f8a6c'],'wind','#ffffff'))
def shard(c):
    c.drawPath(pth((80,18),(122,70),(80,144),(38,70)),P('#9ae0ff',.9,w=20,blur=10)); ob(c,pth((80,18),(122,70),(80,144),(38,70)),['#d8f6ff','#3a86d0']); c.drawPath(pth((80,18),(94,70),(80,144),(66,70)),P('#ffffff',.45)); c.drawLine(38,70,122,70,P('#ffffff',.6,w=4))
item('shard',shard)
# ---- logo on its own
s=skia.Surface(1300,560); c=s.getCanvas(); ui.logo(c,'A',650,330); s.makeImageSnapshot().save(OUT+'logo.png')
# ---- pack
it=sorted(Q.items(),key=lambda a:-a[1][0].height()); W=1536; x=y=rowh=0; pos={}
for n,(im,kw) in it:
    if x+im.width()+4>W: x=0; y+=rowh+4; rowh=0
    pos[n]=(x,y); x+=im.width()+4; rowh=max(rowh,im.height())
H=y+rowh; s=skia.Surface(W,H); c=s.getCanvas(); d={}
for n,(im,kw) in Q.items(): a,b=pos[n]; c.drawImage(im,a,b); d[n]=dict(r=[a,b,im.width(),im.height()],**({'k':kw} if kw else {}))
s.makeImageSnapshot().save(OUT+'ui.png'); json.dump(d,open(OUT+'ui.json','w'),separators=(',',':')); print(W,H,len(d))
