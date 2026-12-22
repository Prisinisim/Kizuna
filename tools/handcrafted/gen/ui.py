"""Phone UI and logo, one skin per direction. 1170x2532."""
import sys,os,glob,math,skia
W,H=1170,2532; FD=os.path.expanduser('~/w/fonts/node_modules/@fontsource/')
_t={}
def tf(n):
    if n not in _t:
        p=glob.glob(FD+n+'.woff'); t=skia.Typeface.MakeFromFile(p[0]) if p else None
        assert t,n
        _t[n]=t
    return _t[n]
FN=dict(A=dict(t='baloo-2/files/baloo-2-latin-800-normal',s='baloo-2/files/baloo-2-latin-600-normal',k='zen-maru-gothic/files/zen-maru-gothic-japanese-900-normal'),
        B=dict(t='kaisei-decol/files/kaisei-decol-latin-700-normal',s='shippori-mincho/files/shippori-mincho-latin-700-normal',k='yuji-boku/files/yuji-boku-japanese-400-normal'),
        C=dict(t='marcellus/files/marcellus-latin-400-normal',s='zen-maru-gothic/files/zen-maru-gothic-latin-700-normal',k='shippori-mincho/files/shippori-mincho-japanese-700-normal'))
def C(h,a=1.0): h=h.lstrip('#'); return skia.Color(int(h[0:2],16),int(h[2:4],16),int(h[4:6],16),int(255*a))
def P(col,a=1.0,w=None,blur=0,sh=None,mode=None):
    p=skia.Paint(AntiAlias=True,Color=C(col,a) if col else 0xFFFFFFFF)
    if w: p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeJoin(skia.Paint.kRound_Join); p.setStrokeCap(skia.Paint.kRound_Cap)
    if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle,blur))
    if sh: p.setShader(sh)
    return p
def lg(x0,y0,x1,y1,cols,pos=None): return skia.GradientShader.MakeLinear([skia.Point(x0,y0),skia.Point(x1,y1)],[C(c) if isinstance(c,str) else c for c in cols],pos)
def tw(s,f,sz,ls=0): F=skia.Font(tf(f),sz); return F.measureText(s)+ls*(len(s)-1)
def T(c,s,x,y,f,sz,p,al='l',ls=0):
    F=skia.Font(tf(f),sz); F.setEdging(skia.Font.Edging.kAntiAlias); F.setSubpixel(True); w=tw(s,f,sz,ls); x-={'l':0,'c':w/2,'r':w}[al]
    for ch in (s if ls else [s]):
        for q in (p if isinstance(p,list) else [p]): c.drawString(ch,x,y,F,q)
        x+=F.measureText(ch)+ls
    return w
def tpath(s,x,y,f,sz,al='c',ls=0):
    F=skia.Font(tf(f),sz); w=tw(s,f,sz,ls); x-={'l':0,'c':w/2,'r':w}[al]; o=skia.Path()
    for ch in s:
        g=F.textToGlyphs(ch); q=F.getPath(g[0])
        if q: q.offset(x,y); o.addPath(q)
        x+=F.measureText(ch)+ls
    return o
def rr(x,y,w,h,r): return skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(x,y,w,h),r,r)
def poly(pts,cl=True): p=skia.Path(); p.addPoly([skia.Point(*q) for q in pts],cl); return p
def notch(x,y,w,h,k): return poly([(x+k,y),(x+w-k,y),(x+w,y+k),(x+w,y+h-k),(x+w-k,y+h),(x+k,y+h),(x,y+h-k),(x,y+k)])
S={ 'A':dict(ink='#4a3220',sub='#8a6a4c',acc='#d8432f',acc2='#2f55a8',gold='#e9a63a',hp='#6bb84a',hp2='#e9a63a',bg='#fff4de',bg2='#f3dcb4',line='#b98a54'),
    'B':dict(ink='#24202c',sub='#6b5a50',acc='#c63a28',acc2='#27478f',gold='#c8952e',hp='#5c7d4a',hp2='#c63a28',bg='#f3e6c8',bg2='#e3cfa2',line='#24202c'),
    'C':dict(ink='#f6ead0',sub='#b8b6d8',acc='#ff8f5a',acc2='#7fb8ff',gold='#f0c878',hp='#7fe0b0',hp2='#ff8f5a',bg='#141a3c',bg2='#232c5e',line='#e6bd72')}
def panel(c,st,x,y,w,h,r=36,a=1.0,bg=None):
    s=S[st]
    if st=='A':
        c.drawRRect(rr(x,y+12,w,h,r),P('#3a2412',.35,blur=14)); c.drawRRect(rr(x,y+7,w,h,r),P('#a97a48')); c.drawRRect(rr(x,y,w,h,r),P(None,sh=lg(0,y,0,y+h,[bg or '#fffaf0',s['bg2'] if not bg else bg]))); c.drawRRect(rr(x+4,y+4,w-8,h-8,r-4),P('#ffffff',.75,w=5)); c.drawRRect(rr(x,y,w,h,r),P(s['line'],w=4))
    elif st=='B':
        c.drawRect(skia.Rect.MakeXYWH(x+7,y+9,w,h),P('#24202c',.30)); c.drawRect(skia.Rect.MakeXYWH(x,y,w,h),P(bg or s['bg'],.97)); c.drawRect(skia.Rect.MakeXYWH(x,y,w,h),P(s['line'],w=5)); c.drawRect(skia.Rect.MakeXYWH(x+11,y+11,w-22,h-22),P(s['line'],.55,w=2))
    else:
        q=notch(x,y,w,h,min(r,22)); c.drawPath(q,P('#05081c',.55,blur=18)); c.drawPath(q,P(None,sh=lg(0,y,0,y+h,[C(bg or '#243064',.86),C('#0d1232',.90)]))); c.drawPath(q,P(None,w=3,sh=lg(x,y,x+w,y+h,['#f6dca0','#8a6a3c','#f0c878'])))
def bar(c,st,x,y,w,h,v,col):
    s=S[st]
    if st=='A': c.drawRRect(rr(x,y,w,h,h/2),P('#5a3d28')); c.drawRRect(rr(x+5,y+5,(w-10)*v,h-10,h/2-5),P(col)); c.drawRRect(rr(x+12,y+8,max((w-10)*v-16,4),(h-10)*.32,6),P('#ffffff',.5))
    elif st=='B': c.drawRect(skia.Rect.MakeXYWH(x,y,w,h),P('#d3bf94')); c.drawPath(poly([(x,y),(x+w*v,y),(x+w*v-h*.6,y+h),(x,y+h)]),P(col)); c.drawRect(skia.Rect.MakeXYWH(x,y,w,h),P(s['ink'],w=4))
    else:
        c.drawRRect(rr(x,y,w,h,h/2),P('#050820',.8)); c.drawRRect(rr(x+3,y+3,(w-6)*v,h-6,h/2),P(col,.55,blur=9)); c.drawRRect(rr(x+3,y+3,(w-6)*v,h-6,h/2),P(col)); c.drawRRect(rr(x,y,w,h,h/2),P(s['gold'],.8,w=2.5))
def icon(c,k,x,y,r,col,bgc=None):
    w=max(r*.17,4); L=lambda *pts,cl=False,ww=w:c.drawPath(poly([(x+a*r,y+b*r) for a,b in pts],cl),P(col,w=ww)); F_=lambda *pts:c.drawPath(poly([(x+a*r,y+b*r) for a,b in pts]),P(col))
    def pp(f,d): p=skia.Path(); d(p); c.drawPath(p,P(col) if f else P(col,w=w))
    m=lambda a,b:(x+a*r,y+b*r)
    if k=='sword': F_((-.38,.24),(.62,-.86),(.80,-.80),(.86,-.62),(-.24,.38)); L((-.62,.12),(-.12,.62),ww=w*1.15); L((-.42,.42),(-.78,.78),ww=w*1.35)
    elif k=='shield': pp(True,lambda p:(p.moveTo(*m(0,-.88)),p.cubicTo(*m(.3,-.66),*m(.55,-.62),*m(.76,-.62)),p.cubicTo(*m(.80,.2),*m(.45,.66),*m(0,.92)),p.cubicTo(*m(-.45,.66),*m(-.80,.2),*m(-.76,-.62)),p.cubicTo(*m(-.55,-.62),*m(-.3,-.66),*m(0,-.88))))
    elif k=='counter':
        c.drawArc(skia.Rect.MakeXYWH(x-.66*r,y-.66*r,1.32*r,1.32*r),-40,-250,False,P(col,w=w*1.15)); F_((.18,-.80),(.86,-.62),(.36,-.10))
        F_((-.30,.34),(.26,-.30),(.42,-.14),(-.14,.50))
    elif k=='flame': pp(True,lambda p:(p.moveTo(*m(.06,-.95)),p.cubicTo(*m(.12,-.45),*m(.72,-.18),*m(.64,.36)),p.cubicTo(*m(.58,.78),*m(.26,.94),*m(0,.94)),p.cubicTo(*m(-.34,.94),*m(-.66,.70),*m(-.64,.28)),p.cubicTo(*m(-.62,-.04),*m(-.40,-.16),*m(-.34,-.44)),p.cubicTo(*m(-.12,-.30),*m(-.08,-.16),*m(-.08,-.02)),p.cubicTo(*m(.10,-.28),*m(.14,-.60),*m(.06,-.95))))
    elif k=='moon': pp(True,lambda p:(p.moveTo(*m(.25,-.86)),p.cubicTo(*m(-.9,-.78),*m(-1.0,.72),*m(.1,.86)),p.cubicTo(*m(.45,.88),*m(.72,.66),*m(.82,.42)),p.cubicTo(*m(-.05,.62),*m(-.40,-.30),*m(.25,-.86))))
    elif k=='focus': c.drawCircle(x,y,.30*r,P(col)); [L((math.cos(a)*.52,math.sin(a)*.52),(math.cos(a)*.86,math.sin(a)*.86)) for a in [i*math.pi/4 for i in range(8)]]
    elif k=='head': c.drawArc(skia.Rect.MakeXYWH(x-.8*r,y-.8*r,1.6*r,1.6*r),130,190,False,P(col,w=w)); F_((.02,-.30),(.16,-.06),(.44,-.02),(.22,.16),(.28,.44),(.02,.30),(-.22,.44),(-.16,.16),(-.38,-.02),(-.10,-.06))
    elif k=='bag': pp(True,lambda p:(p.moveTo(*m(-.30,-.34)),p.cubicTo(*m(-.95,.05),*m(-.95,.88),*m(-.3,.88)),p.lineTo(*m(.3,.88)),p.cubicTo(*m(.95,.88),*m(.95,.05),*m(.30,-.34)))); L((-.42,-.40),(.42,-.40),ww=w*1.2); F_((-.28,-.54),(-.42,-.88),(-.1,-.74),(.1,-.90),(.2,-.74),(.44,-.86),(.28,-.54))
    elif k=='map': L((-.8,-.55),(-.28,-.75),(.28,-.55),(.8,-.75),(.8,.55),(.28,.75),(-.28,.55),(-.8,.75),cl=True); L((-.28,-.75),(-.28,.55)); L((.28,-.55),(.28,.75))
    elif k=='menu': [L((-.62,b),(.62,b),ww=w*1.2) for b in(-.48,0,.48)]
    elif k=='talk': pp(True,lambda p:(p.addRRect(rr(x-.82*r,y-.70*r,1.64*r,1.16*r,.4*r)),)); F_((-.45,.36),(-.50,.86),(.08,.40)); [c.drawCircle(x+a*r,y-.12*r,.11*r,P(bgc or '#ffffff')) for a in(-.38,0,.38)]
    elif k=='paw': [c.drawOval(skia.Rect.MakeXYWH(x+a*r-.17*r,y+b*r-.23*r,.34*r,.46*r),P(col)) for a,b in((-.62,-.08),(-.24,-.52),(.24,-.52),(.62,-.08))]; c.drawOval(skia.Rect.MakeXYWH(x-.46*r,y+.02*r,.92*r,.76*r),P(col))
    elif k=='knot': 
        for a in range(4): c.save(); c.translate(x,y); c.rotate(45+90*a); c.drawOval(skia.Rect.MakeXYWH(-.24*r,-.86*r,.48*r,.80*r),P(col,w=w)); c.restore()
        c.drawCircle(x,y,.16*r,P(col))
    elif k=='excl': L((0,-.70),(0,.16),ww=w*1.8); c.drawCircle(x,y+.62*r,.17*r,P(col))
def rbtn(c,st,x,y,r,ic,col,label=None,ls=34):
    s=S[st]
    if st=='A':
        c.drawCircle(x,y+13,r,P('#3a2412',.35,blur=12)); c.drawCircle(x,y+8,r,P('#7a4a22')); d=lambda k:C(shade(col,k)); c.drawCircle(x,y,r,P(None,sh=lg(0,y-r,0,y+r,[shade(col,1.18),shade(col,.88)]))); c.drawCircle(x,y,r-5,P('#ffffff',.55,w=5)); c.drawOval(skia.Rect.MakeXYWH(x-r*.55,y-r*.86,r*1.1,r*.48),P('#ffffff',.25)); icon(c,ic,x,y+4,r*.52,'#5a2a14' if False else shade(col,.55),col); icon(c,ic,x,y,r*.52,'#fffaf0',col)
    elif st=='B':
        c.drawCircle(x+6,y+8,r,P('#24202c',.3)); c.drawCircle(x,y,r,P(col)); c.drawCircle(x,y,r,P(s['ink'],w=6)); c.drawCircle(x,y,r-13,P('#f3e6c8',.8,w=2.5)); icon(c,ic,x,y,r*.50,'#f8ecd0',col)
    else:
        c.drawCircle(x,y,r+4,P(col,.45,blur=20)); c.drawCircle(x,y,r,P(None,sh=skia.GradientShader.MakeRadial(skia.Point(x,y-r*.3),r*1.4,[C(shade(col,.62),.96),C('#0d1232',.96)]))); c.drawCircle(x,y,r,P(None,w=4,sh=lg(x-r,y-r,x+r,y+r,['#f8e2ac','#8a6a3c','#f0c878']))); c.drawCircle(x,y,r-12,P(col,.7,w=2)); icon(c,ic,x,y,r*.50,'#fff3d8',shade(col,.5))
    if label: tag(c,st,label,x,y+r+ls*1.18,ls)
def shade(h,k): h=h.lstrip('#'); return '#%02x%02x%02x'%tuple(max(0,min(255,int(int(h[i:i+2],16)*k+(max(0,k-1)*40)))) for i in(0,2,4))
def tag(c,st,t,x,y,sz):
    f=FN[st]['t']; o=dict(A='#4a2c18',B='#f6ecd2',C='#0a0e28')[st]; i=dict(A='#fffaf0',B='#24202c',C='#fbf0d6')[st]; T(c,t,x,y,f,sz,[P(o,w=sz*.26),P(i)],'c',1.5)
def knot(c,x,y,s,col,col2,w):
    """a tied cord: the Kizuna mark"""
    for cc,ww in((col2,w*1.5),(col,w)):
        for m in(-1,1):
            p=skia.Path(); p.moveTo(x,y); p.cubicTo(x+m*s*.5,y-s*.75,x+m*s*1.25,y-s*.55,x+m*s*1.05,y+s*.02); p.cubicTo(x+m*s*.9,y+s*.40,x+m*s*.35,y+s*.22,x,y); c.drawPath(p,P(cc,w=ww)); p=skia.Path(); p.moveTo(x,y); p.cubicTo(x+m*s*.15,y+s*.4,x+m*s*.5,y+s*.55,x+m*s*.42,y+s*1.05); c.drawPath(p,P(cc,w=ww))
        c.drawCircle(x,y,ww*.95,P(cc))
def logo(c,st,cx,y):
    f=FN[st]['t']
    if st=='A':
        sz=300; F=skia.Font(tf(f),sz); ls=6; w=tw('KIZUNA',f,sz,ls); x=cx-w/2; it=[]
        for i,ch in enumerate('KIZUNA'):
            a=(i-2.5); q=F.getPath(F.textToGlyphs(ch)[0]); m=skia.Matrix(); m.setRotate(a*2.6+(-1)**i*1.5,F.measureText(ch)/2,-sz*.32); q.transform(m); q.offset(x,y+a*a*5.5-14+(-1)**i*6); it.append(q); x+=F.measureText(ch)+ls
        al=skia.Path(); [al.addPath(q) for q in it]
        c.save(); c.translate(0,20); c.drawPath(al,P('#1b1c3c',.45,w=62,blur=18)); c.restore(); c.save(); c.translate(0,16); c.drawPath(al,P('#14204c',w=58)); c.restore(); c.drawPath(al,P('#243a80',w=54)); c.drawPath(al,P('#fff4dc',w=22))
        c.drawPath(al,P(None,sh=lg(0,y-sz*.68,0,y+30,['#ff8a4c','#e2412c','#b92a2a'],[0,.55,1]))); c.save(); c.clipPath(al,True); c.drawPath(al,P('#ffd9a0',.75,w=10)); c.drawOval(skia.Rect.MakeXYWH(cx-620,y-sz*.95,1240,sz*.55),P('#ffffff',.22)); c.restore()
        knot(c,cx,y+116,54,'#e2412c','#fff4dc',15); 
        for m in(-1,1): 
            for cc,ww in(('#fff4dc',24),('#e2412c',15)): p=skia.Path(); p.moveTo(cx+m*70,y+104); p.cubicTo(cx+m*180,y+66,cx+m*270,y+118,cx+m*395,y+70); c.drawPath(p,P(cc,w=ww))
    elif st=='B':
        k=tpath('絆',cx-150,y+95,FN['B']['k'],470,'c'); c.drawPath(k,P('#f3e6c8',.85,w=26)); c.drawPath(k,P('#1d1a24')); x0=cx+165; 
        c.drawRect(skia.Rect.MakeXYWH(x0-78,y-330,156,520),P('#c63a28')); c.drawRect(skia.Rect.MakeXYWH(x0-78,y-330,156,520),P('#24202c',w=6)); c.drawRect(skia.Rect.MakeXYWH(x0-64,y-316,128,492),P('#f3e6c8',.9,w=3))
        for i,ch in enumerate('KIZUNA'): T(c,ch,x0,y-242+i*79,f,82,P('#f8ecd0'),'c')
    else:
        T(c,'絆',cx,y-190,FN['C']['k'],150,[P('#ffcf80',.8,blur=26),P('#ffe9bd')],'c'); a=tpath('KIZUNA',cx,y+20,f,215,'c',22); c.drawPath(a,P('#ffb24a',.75,blur=30)); c.drawPath(a,P('#0c1030',.55,w=10,blur=6)); c.drawPath(a,P(None,sh=lg(0,y-140,0,y+20,['#fffbe8','#f6d488','#c98a3a'],[0,.55,1])))
        for m in(-1,1): c.drawLine(cx+m*70,y+84,cx+m*430,y+84,P(None,w=4,sh=lg(cx+m*70,0,cx+m*430,0,[C('#f0c878',1),C('#f0c878',0)])))
        knot(c,cx,y+80,30,'#f0c878','#3a2a20',5)
def title(c,st):
    c.drawRect(skia.Rect.MakeXYWH(0,0,W,900),P(None,sh=lg(0,0,0,900,[C(dict(A='#2a5a9c',B='#f0dfb4',C='#080c28')[st],dict(A=.28,B=.35,C=.22)[st]),C(dict(A='#2a5a9c',B='#f0dfb4',C='#080c28')[st],0)])))
    c.drawRect(skia.Rect.MakeXYWH(0,1950,W,582),P(None,sh=lg(0,1950,0,H,[C(dict(A='#3a2412',B='#f0dfb4',C='#060818')[st],0),C(dict(A='#3a2412',B='#e6d2a0',C='#060818')[st],dict(A=.55,B=.75,C=.75)[st])])))
    logo(c,st,W/2,dict(A=430,B=470,C=470)[st]); x,y=W/2,2290
    if st=='A': panel(c,st,x-290,y-92,580,140,70,bg='#e2492f'); T(c,'Tap to start',x,y+4,FN[st]['t'],68,[P('#7a1f14',w=12),P('#fffaf0')],'c')
    elif st=='B': panel(c,st,x-270,y-88,540,130); T(c,'Tap to start',x,y-2,FN[st]['t'],60,P('#24202c'),'c')
    else: T(c,'Tap to start',x,y,FN[st]['t'],66,[P('#ffb24a',.8,blur=16),P('#fff0cf')],'c',4); [c.drawLine(x+m*230,y-20,x+m*400,y-20,P('#f0c878',.8,w=3)) for m in(-1,1)]
def village(c,st):
    s=S[st]; f=FN[st]; y0=150
    # place + quest
    panel(c,st,40,y0,560,190); q=skia.Rect.MakeXYWH
    if st=='B': c.drawRect(q(64,y0+24,86,142),P(s['acc'])); T(c,'木',107,y0+88,f['k'],66,P('#f8ecd0'),'c'); T(c,'守',107,y0+154,f['k'],66,P('#f8ecd0'),'c'); tx=176
    elif st=='A': c.drawCircle(120,y0+95,56,P(s['acc'])); icon(c,'map',120,y0+95,34,'#fffaf0'); tx=198
    else: c.drawCircle(120,y0+95,52,P(s['gold'],w=3)); icon(c,'map',120,y0+95,32,s['gold']); tx=196
    T(c,'Komori Village',tx,y0+80,f['t'],52,P(s['ink'])); T(c,'Find Elder Genzo' if False else 'Meet the elder',tx,y0+142,f['s'],40,P(s['sub']))
    for i,k in enumerate(['bag','menu']): rbtn(c,st,W-112-i*172,y0+82,70,k,[s['gold'],s['acc2']][i] if st!='C' else ['#c98a3a','#4f6fd0'][i])
    # team strip
    y=y0+232
    for i,(n,v) in enumerate([('Kohaku',.86)]): panel(c,st,40,y,392,112,30); icon(c,'paw',98,y+56,34,s['acc'] if st!='C' else '#ff9f5a'); T(c,n+'  Lv 9',150,y+52,f['t'],38,P(s['ink'])); bar(c,st,150,y+66,250,26 if st!='B' else 22,v,s['hp'])
    # alert over the wild spirit
    # joystick and actions
    x,y=225,2235
    if st=='A': c.drawCircle(x,y,165,P('#fff4de',.38)); c.drawCircle(x,y,165,P('#ffffff',.8,w=8)); c.drawCircle(x+34,y+28,80,P('#7a4a22',.6,blur=8)); c.drawCircle(x+34,y+20,78,P(None,sh=lg(0,y-60,0,y+100,['#fffaf0','#ecc98e']))); c.drawCircle(x+34,y+20,78,P('#b98a54',w=5))
    elif st=='B': c.drawCircle(x,y,165,P('#f3e6c8',.55)); c.drawCircle(x,y,165,P('#24202c',w=7)); c.drawCircle(x,y,148,P('#24202c',.5,w=2.5)); c.drawCircle(x+34,y+20,76,P('#24202c')); icon(c,'knot',x+34,y+20,46,'#f3e6c8')
    else: c.drawCircle(x,y,165,P('#141a3c',.5)); c.drawCircle(x,y,165,P('#f0c878',.9,w=4)); c.drawCircle(x+34,y+20,80,P('#ffcf80',.5,blur=22)); c.drawCircle(x+34,y+20,72,P(None,sh=lg(0,y-60,0,y+90,['#ffe9bd','#b8792e'])))
    rbtn(c,st,W-190,2270,116,'talk',s['acc'] if st!='C' else '#e0683a','Talk',46); rbtn(c,st,W-420,2330,78,'paw',s['acc2'] if st!='C' else '#4f6fd0','Kohaku',36)
def alert(c,st,x,y):
    s=S[st]; r=44
    if st=='A': c.drawCircle(x,y+6,r,P('#7a4a22',.6)); c.drawCircle(x,y,r,P('#fffaf0')); c.drawCircle(x,y,r,P(s['acc'],w=7)); icon(c,'excl',x,y,r*.62,s['acc'])
    elif st=='B': c.drawCircle(x,y,r,P(s['acc'])); c.drawCircle(x,y,r,P(s['ink'],w=5)); icon(c,'excl',x,y,r*.62,'#f8ecd0')
    else: c.drawCircle(x,y,r+8,P('#7fe0b0',.6,blur=18)); c.drawCircle(x,y,r,P('#0d2a34',.95)); c.drawCircle(x,y,r,P('#7fe0b0',w=4)); icon(c,'excl',x,y,r*.62,'#dffff0')
def battle(c,st):
    s=S[st]; f=FN[st]
    panel(c,st,40,150,790,182); 
    if st=='B': T(c,'黒',96,236,f['k'],70,P(s['ink']),'c'); T(c,'蛇',96,308,f['k'],70,P(s['ink']),'c'); tx=150
    else: c.drawCircle(122,241,54,P('#5a3a9c' if st=='A' else '#3a2a78')); icon(c,'moon',122,241,32,'#fff4dc'); tx=200
    T(c,'Kurohebi',tx,226,f['t'],58,P(s['ink'])); T(c,'Lv 11',796,224,f['t'],44,P(s['sub']),'r'); bar(c,st,tx,252,800-tx,44,.62,'#a45cd8' if st!='B' else '#6a4a98')
    rbtn(c,st,W-112,240,74,'menu',s['acc2'] if st!='C' else '#4f6fd0')
    # allies and bond
    y=1700
    if st=='A': c.drawRRect(rr(-20,y+60,W+40,900,70),P('#fff0d2',.93)); c.drawRRect(rr(-20,y+60,W+40,900,70),P(s['line'],w=6))
    elif st=='B': c.drawRect(skia.Rect.MakeXYWH(0,y+60,W,900),P('#f3e6c8',.95)); c.drawLine(0,y+60,W,y+60,P(s['ink'],w=7)); c.drawLine(0,y+74,W,y+74,P(s['ink'],w=2.5))
    else: c.drawRect(skia.Rect.MakeXYWH(0,y-120,W,960),P(None,sh=lg(0,y-120,0,y+220,[C('#080c24',0),C('#080c24',.88)])))
    for i,(n,v,h) in enumerate([('You',.74,'31/42'),('Kohaku',.88,'29/33')]):
        x=40+i*560; panel(c,st,x,y,530,136,34); icon(c,['sword','paw'][i],x+66,y+68,38,[s['acc2'],s['acc']][i]); T(c,n,x+126,y+60,f['t'],44,P(s['ink'])); T(c,h,x+498,y+58,f['s'],36,P(s['sub']),'r'); bar(c,st,x+126,y+80,372,32,v,s['hp'])
    yb=y+178; T(c,'Bond',52,yb+38,f['t'],44,P(s['acc'] if st!='C' else s['gold'])); bar(c,st,178,yb+4,952,42,1.0,s['gold'] if st!='A' else '#f07a3c'); 
    # stances
    ys=yb+186
    for i,(k,l,cc) in enumerate([('sword','Strike',s['acc'] if st!='C' else '#e0523a'),('shield','Guard',s['acc2'] if st!='C' else '#4f6fd0'),('counter','Counter',s['gold'] if st!='C' else '#c98a3a')]): rbtn(c,st,195+i*390,ys,98,k,cc,l,44)
    # techniques
    yt=ys+182
    for i,(k,l) in enumerate([('flame','Foxfire'),('head','Headbutt'),('focus','Focus')]):
        x=40+i*368; panel(c,st,x,yt,352,100,34); icon(c,k,x+58,yt+50,30,s['acc'] if st!='C' else '#ff9f5a'); T(c,l,x+104,yt+66,f['t'],42 if st!='B' else 40,P(s['ink']))
    # the bond attack
    ym=yt+128; x=40; w=W-80; h=118
    if st=='A': panel(c,st,x,ym,w,h,58,bg='#e2492f'); T(c,'Kizuna Strike',W/2+20,ym+82,f['t'],70,[P('#7a1f14',w=13),P('#fff4dc')],'c',2); icon(c,'knot',W/2-300,ym+58,44,'#ffe2a0'); icon(c,'knot',W/2+340,ym+58,44,'#ffe2a0')
    elif st=='B': c.drawRect(skia.Rect.MakeXYWH(x,ym,w,h),P(s['acc'])); c.drawRect(skia.Rect.MakeXYWH(x,ym,w,h),P(s['ink'],w=6)); c.drawRect(skia.Rect.MakeXYWH(x+11,ym+11,w-22,h-22),P('#f3e6c8',.9,w=2.5)); T(c,'絆',W/2-300,ym+92,f['k'],92,P('#f8ecd0'),'c'); T(c,'Kizuna Strike',W/2+40,ym+80,f['t'],64,P('#f8ecd0'),'c',2)
    else: q=notch(x,ym,w,h,26); c.drawPath(q,P('#ff9f4a',.6,blur=26)); c.drawPath(q,P(None,sh=lg(x,0,x+w,0,['#7a2a3a','#d8653a','#7a2a3a']))); c.drawPath(q,P(None,w=4,sh=lg(x,ym,x+w,ym+h,['#fff0c8','#c98a3a','#fff0c8']))); T(c,'Kizuna Strike',W/2,ym+80,f['t'],68,[P('#ffcf80',.7,blur=14),P('#fff6e0')],'c',5)
if __name__=='__main__':
    # ui.py scene style in.png out.png [alertx alerty]
    n,st,i,o=sys.argv[1:5]; s=skia.Surface(W,H); c=s.getCanvas(); im=skia.Image.open(i); c.drawImageRect(im,skia.Rect.MakeWH(W,H),skia.SamplingOptions(skia.CubicResampler.Mitchell()),skia.Paint())
    globals()[dict(hero='title').get(n,n)](c,st)
    if len(sys.argv)>6: alert(c,st,float(sys.argv[5]),float(sys.argv[6]))
    s.makeImageSnapshot().save(o)
