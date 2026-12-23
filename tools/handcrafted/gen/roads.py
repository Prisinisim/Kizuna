"""One flowing road per place, with narrower side trails that branch off it.
Reads data0.json (the maps as first drawn), carves the roads into them and writes data.json and proj/data.gd.
bake.py paints the same curves on the ground."""
import json, os, sys, numpy as np
H=os.path.dirname(os.path.abspath(__file__)); K=H+'/../'
# main: the way the story goes. trails: (width, points). Points are in squares; 12 is the middle of the map.
TOWN=[(1.45,[(12,6.4),(10.4,5.9),(8,5.6),(6.7,5.5),(6.5,4.7)]),(1.45,[(12,6.4),(13.6,5.9),(15.6,5.6),(17.2,5.5),(17.5,4.7)]),(1.45,[(12,13.6),(10.4,12.9),(7.6,12.6),(5.8,12.5),(5.5,11.7)]),(1.45,[(12,13.6),(13.6,12.9),(15.6,12.6),(17.2,12.5),(17.5,11.7)])]
R={
 'komori':dict(main=[(12,52.5),(12,50),(12,46),(12,42),(12,39.5),(12.7,36.8),(12.9,34.2),(12.1,31.6),(11.2,29),(11.2,26.8),(12,24.5),(12.2,22.4),(12.7,20.6),(12.5,18.4),(12,16),(12,13),(12,9),(12,5.4)],
   trails=[(1.5,[(11.6,31.2),(9.9,30.3),(7.4,30.2),(5.0,29.9),(2.6,29.5),(0.5,29.5),(-4,29.5)]),       # Ash Hollow
           (1.5,[(12.5,21.8),(10.6,20.9),(8,20.7),(5.4,20.5),(3,20.5),(0.5,20.5),(-4,20.5)]),             # Kappa Pond
           (1.5,[(12.5,19.2),(14.2,18.2),(16.4,17.6),(19.5,17.5),(23.5,17.5),(28,17.5)]),                 # Mossy Quarry
           (1.0,[(11.6,18.8),(10.4,18.5),(9,18.5),(7.7,18.5)]),(1.0,[(5.6,30.0),(5.2,29),(4.6,28.4)]),
           (1.0,[(12.8,35.6),(10.6,35.4),(8.6,35.7),(7.2,35.6)]),(1.0,[(12.9,34.6),(14.4,34.5),(16.4,34.5)]),
           (1.7,[(12,48.6),(9.8,47.9),(7,47.7),(5,47.5),(4.6,46.7)]),(1.7,[(12,48.6),(14.4,47.8),(17,47.5),(20,47.5),(23.5,47.5),(28,47.5)]),(1.2,[(17.6,47.5),(19,47.3),(19.5,46.7)])],
   open=[(15,17)],signs={'9,51':'9,51','3,28':'9,28','10,26':'9,26'},new={'14,19':['EAST: MOSSY QUARRY.','Something in there keeps moving the old cut stones.'],'9,22':['WEST: KAPPA POND.','A boulder rolled onto the trail.'],'15,46':['EAST: TSURUGI TOWN.']},
   text={'3,28':['WEST: ASH HOLLOW.','Dry leaves there keep catching fire on their own.','A fire spirit must be close.'],'10,26':['NORTH: BAMBOO GROVE.','Thorns have grown over the road since the Blight came.','Fire would clear them. Try ASH HOLLOW, down the west trail.']},
   way={'9,28':['left','Ash Hollow'],'9,26':['up','Bamboo Grove'],'14,19':['right','Mossy Quarry'],'9,22':['left','Kappa Pond'],'15,46':['right','Tsurugi Town']},
   gates=[(1.45,28.35),(1.45,30.75),(22.5,16.3),(22.5,18.7),(1.3,19.3),(1.3,21.7)]),
 'komori_ash':dict(w=1.7,main=[(24,8.5),(19.5,8.5),(16,8.6),(12.6,8.4),(9.6,8.8),(7.6,8.0),(6.9,6.6),(5.6,5.3),(4.4,4.7),(3.6,4.4)],trails=[(1.0,[(8,8.6),(6,9),(5.2,10.2),(4.6,11.3),(4.0,11.6)]),(1.0,[(15.4,8.4),(14.8,7),(14.6,5.4),(14.6,3.6)])],open=[(14,2)][:0]),
 'komori_quarry':dict(w=1.7,main=[(-4,8.5),(0.5,8.5),(4,8.7),(6.6,9.5),(9,9.5),(10.9,8.6),(12.6,7.6),(14.4,7.7),(15.6,8.8),(15.6,10.4),(16.4,11.7)],trails=[(1.0,[(7.4,9.7),(7.8,11),(6.8,12.3),(4.4,12.5)])]),
 'komori_pond':dict(w=1.7,main=[(24,7.5),(19.5,7.5),(16.4,7.5),(14.4,7.9),(13.4,9.2),(11.8,10.5),(9.4,10.9),(7,10.6),(5.4,9.8)],trails=[(1.0,[(8,10.9),(7,11.4),(6.2,11.5)])]),
 'tsurugi':dict(main=[(12,44),(12,39),(11.6,36.8),(11.4,34.4),(12,31.8),(12.7,29.4),(12.6,26.8),(12,24.4),(11.9,21.6),(11.5,19.6),(12,17),(12,12),(12,6),(12,-5)],trails=TOWN+[(1.2,[(12.7,30.4),(14.2,29.6),(16.6,29.5),(18.6,29.3),(19.5,28.3)]),(1.2,[(12.3,25.2),(13.6,24.9),(15.0,24.9)]),(1.25,[(12.2,14.9),(14.5,14.9),(16.4,14.9),(18.2,15.0)])],new={'15,13':['EAST: Tetsu\'s forge.','Any two spirits, one blade.'],'14,30':['EAST: a blocked nook.','An earth spirit could shift that boulder.']},way={'15,13':['right','Tetsu\'s forge'],'14,30':['right','Boulder nook'],'9,38':['up','Tsurugi Town']}),
 'hotaru':dict(main=[(12,44),(12,39),(12.5,36.8),(12,34.3),(11.4,31.6),(11.3,29.2),(12,26.8),(12.8,24.8),(12,22.4),(11.6,19.8),(12,17),(12,12),(12,6),(12,-5)],trails=TOWN+[(1.2,[(11.3,30.2),(10,29.6),(8.5,29.5),(6,29.4),(4.6,28.8)])],way={'14,38':['up','Hotaru Town']},new={'9,31':['WEST: a hidden clearing.','Thorns cover the way in.']},wayn={'9,31':['left','Hidden clearing']}),
 'kawase':dict(main=[(12,44),(12,39),(11.5,36.6),(11.7,34.2),(12.1,31.8),(12,29),(12,26),(12,23),(12,21),(12.5,19),(12,17),(12,12),(12,6),(12,-5)],trails=TOWN+[],way={'9,38':['up','Kawase Port']}),
 'fuuga':dict(main=[(12,44),(12,39),(11.4,36.6),(11.5,34),(12,31.6),(12.7,29.2),(12.5,26.8),(11.7,24.4),(11.5,22.2),(12,20.2),(12.2,18.4),(12,17),(12,12),(12,6),(12,-5)],trails=TOWN+[(1.2,[(12.1,25.6),(13.4,24.7),(15.5,24.5),(18,24.5),(19.6,24.5)])],way={'9,38':['up','Fuuga Peak'],'14,26':['right','Misty hollow']},new={'14,26':['EAST: a misty hollow.','A strong wind could clear it.']}),
 'tenku':dict(main=[(12,44),(12,39),(12.5,36.6),(12.4,34.6),(12,32.8),(11.5,30.4),(11.4,28),(12,25.4),(12.2,22.6),(11.6,20),(12,17),(12,12),(12,6),(12,3.2)],trails=TOWN+[(1.2,[(11.5,31.6),(10,30.9),(7,30.8),(4.4,30.7),(3.5,30.0),(3.5,28)]),(1.2,[(12.1,26.2),(13.6,25.7),(15.9,25.6)])],way={'9,38':['up','Tenku Castle'],'9,32':['left','Sealed nook']},new={'9,32':['WEST: a sealed nook.','Thorns first, then a boulder.']}),
}
def curve(P,n=14):
    """a smooth line through all the points (centripetal enough for these gentle ones)"""
    P=np.array(P,float); Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); o=[]
    for i in range(1,len(Q)-2):
        a,b,c,d=Q[i-1:i+3]; t=np.linspace(0,1,n,endpoint=False)[:,None]; o.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return np.vstack(o+[P[-1:]])
def lines(a):
    r=R[a]; return [(r.get('w',2.25),curve(r['main']))]+[(w,curve(p)) for w,p in r['trails']]
def near(L,x,y):
    """how far inside the nearest road a point is (positive = on it)"""
    b=-9.
    for w,C in L:
        A,B=C[:-1],C[1:]; d=B-A; t=np.clip(((np.array([x,y])-A)*d).sum(1)/np.maximum((d*d).sum(1),1e-9),0,1); b=max(b,w/2-np.sqrt(((A+d*t[:,None]-[x,y])**2).sum(1).min()))
    return b
def chk(a,n,t):
    if t not in('grass','flowers','tallgrass'): print('  !! sign',a,n,'stands on',t)
TALE=dict(guardian=(60,100,'tale_guardian',dict(fire='HEARTH WALL',water='TIDE WARD',wind='GALE CLOAK',earth='STONE OATH',sky='MOON SHELTER')),
 wildfire=(100,90,'tale_wildfire',dict(fire='BLUE INFERNO',water='BOILING SURGE',wind='BLAZING GALE',earth='MAGMA FALL',sky='COMET CRASH')),
 trickster=(65,100,'tale_trickster',dict(fire='WISP WALTZ',water='MIRROR SPLASH',wind='VANISHING CUT',earth='MUD SURPRISE',sky='NEW MOON TRICK')))   # what a spirit learns when its tale earns a title
# Tetsu's forge in Tsurugi Town, the spirit that Magatsu becomes, and who turns up after the story.
def forge(D,I):
    A=D['areas']['tsurugi']; M=A['map']
    for x,y in((18,14),(18,13),(19,13),(20,13),(19,14),(20,14)): assert T_(D,M[y][x]) in('grass','flowers'),(x,y,T_(D,M[y][x])); M[y][x]=I['block']
    A['npcs'].append(dict(id='tetsu',name='TETSU',x=17,y=14,sprite='smith',facing='down',text=['TETSU: Mind the sparks.']))
    A['npcs'].append(dict(id='rematch',name='KAITO',x=16,y=13,sprite='rival',facing='down',text=['KAITO: ...']))
    D['areas']['komori']['npcs'].append(dict(id='lastlight',name='MAGATSU',x=12,y=3,spirit='magatsu',blighted=True,lv=34,facing='down',text=['...']))
    S=D['spirits']; S['naobi']={**S['magatsu'],'name':'NAOBI','learn':[[1,'headbutt'],[1,'moon_dash'],[1,'glare'],[1,'starfall']],'hp':90,'atk':64,'def':62,'spd':60,'likes':'mochi','about':'What was under the mask all along. It keeps a light on for anyone who is late getting home.'}
    D['spirit_order'].append('naobi')
    S['hinoko'].update(awakens='KAENMATA',about='A hearth cat with a candle on each tail. Leave a door open on a cold night and it will keep your fire lit until morning.')
# Places only a spirit mask can reach: a swim, a glide, or a trail behind moonlit bushes.
CH={'.':'grass',',':'flowers','w':'tallgrass','_':'path','T':'tree','~':'water','^':'gap','v':'veil','C':'chest','S':'shrine','!':'sign'}
ISLE="""~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~
~~~~..T.~~~~~~~~~..~~~~~
~~~.ww..,~~~~~~~.,..~~~~
~~~.wwwT.~~~~~~~.C.~~~~~
~~~~.ww..~~~~~~~~~~~~~~~
~~~~~..~~~~~~~~~~~~~~~~~
~~~~~~~~~~...~~~~~~~~~~~
~~~~~~~~~..T..~~~~~~~~~~
~~~~~~~~.,.S.,.~~~~~~~~~
~~~~~~~~~..,..~~~~~~~~~~
~~~~~~~~~~~~~~~~~..~~~~~
~~~..T~~~~~~~~~.Tww.~~~~
~~.,...~~~~~~~~.www,~~~~
~~~.C.~~~~~~~~~~.ww~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~
~~~~~~~~~~~~~~~~~~~~~~~~"""
SHELF="""^^^^^^^^^^^^^^^^^^^^^^^^
^^^^T..^^^^^^^T..^^^^^^^
^^^.ww..^^^^^..C.^^^^^^^
^^^.www..^^^^,..,^^^^^^^
^^^.,ww.^^^^^^^..^^T..^^
^^^^...^^^^^^^^^^^...,.^
^^^^^^^^^^^^^^^^^^.ww.!^
^^^^^^^^^^^^^^^^^^.ww..^
^^^^...^^^^^^^^^^^Tww..^
^^^..T..^^^^^^^^^^^,...^
^^^,.S..^^^...^^^^^^..^^
^^^.....^^T.ww.,^^^^^^^^
^^^^.,.^^^.www.C^^^^^^^^
^^^^^^^^^^^..T.^^^^^^^^^
^^^^^^^^^^^^^^^^^^^^^^^^
^^^^^^^^^^^^^^^^^^^^^^^^"""
GLADE="""TTTTTTTTTTTTTTTTTTTT
TTTTTTT....TTTTTTTTT
TTTTT..,,....TTTTTTT
TTTT.,.~~~~.,.TTTTTT
TTT..,~~~~~~,..TTTTT
TTT.,.~~~~~~.,.TTTTT
TTT..,~~~~~~...wwTTT
TTT.,..~~~~.,..wwwTT
TTTT...,....,...wTTT
TTTvv..,,.,_________
TTCvTT......wwwTTTTT
TTTTTTT..T..wwTTTTTT
TTTTTTTTTTTTTTTTTTTT
TTTTTTTTTTTTTTTTTTTT"""
SECRET={'kawase_isle':('LILY ISLES',ISLE,'isle',3,{'17,4':{'gear':'tide_charm'},'4,14':{'item':'elixir','n':2}},{'23,%d'%y:dict(to='kawase',x=1,y=25 if y<9 else 26,facing='right') for y in range(3,15)},{}),
 'fuuga_shelf':('CLOUD SHELF',SHELF,'shelf',3,{'15,2':{'gear':'cloud_charm'},'15,12':{'mon':3000}},{},{'22,6':['CLOUD SHELF','The wind carries a kite about eight steps.','Look for an island straight ahead before you leap.']}),
 'hotaru_glade':('MOONLIT GLADE',GLADE,'glade',2,{'2,10':{'gear':'moon_charm'}},{'19,9':dict(to='hotaru',x=2,y=15,facing='right')},{})}
R['hotaru_glade']=dict(w=1.5,main=[(24,9.5),(19.5,9.5),(16,9.5),(13.6,9.3),(11.4,9.6)],trails=[])
WILD=dict(isle=[('namazubo',17,20,40),('kappachi',17,20,40),('ishikoma',17,20,20)],shelf=[('kamaita',20,23,40),('takosuzume',20,23,30),('toribi',20,23,30)],glade=[('tsukiusa',23,26,35),('chochinbo',23,26,35),('hinoko',23,26,20)])
SLEEP={'kawase_isle':[('namazubo',5,13),('kappachi',12,8)],'fuuga_shelf':[('kamaita',5,3),('takosuzume',13,11)],'hotaru_glade':[('kurohebi',12,5),('chochinbo',8,1)],'tsurugi':[('ishikoma',2,23)],'tenku':[('toribi',21,26)],'komori':[('chochinbo',8,33)]}
CHARM=dict(tide_charm=dict(name='TIDE CHARM',slot='charm',rarity='RARE',about='Bond fills 40% faster and your spirits gain 40% more EXP.',bond=1.4,exp=1.4),cloud_charm=dict(name='CLOUD CHARM',slot='charm',rarity='RARE',about='Your BOND fills 80% faster.',bond=1.8),moon_charm=dict(name='MOON CHARM',slot='charm',rarity='RARE',about='Your spirits gain twice the EXP.',exp=2.0))
def secret_lands(D,I):
    for a,(nm,m,wild,n,ch,wp,sg) in SECRET.items():
        rows=m.split('\n'); w=len(rows[0]); assert all(len(q)==w for q in rows),(a,[len(q) for q in rows]); regs=[dict(name=nm,**{'from':0},wild=wild,music='route')]
        D['areas'][a]=dict(map=[[I[CH[c]] for c in q] for q in rows],indoor=False,npcs=[],signs=sg,doors={},chests=ch,warps=wp,regions=regs,roam=[dict(wild=wild,n=n)],w=w,h=len(rows),houses=[],way={},secret=True)
        for k in ch: x,y=map(int,k.split(',')); assert rows[y][x]=='C',(a,k,rows[y][x])
    for k,L in WILD.items(): D['wild'][k]=[dict(spirit=s,min=a,max=b,weight=c) for s,a,b,c in L]
    D['gear'].update(CHARM)
def secret_doors(D,I):
    def put(a,t,cells):
        for x,y in cells: D['areas'][a]['map'][y][x]=I[t]
    def box(x0,x1,y0,y1): return [(x,y) for y in range(y0,y1+1) for x in range(x0,x1+1)]
    A=D['areas']
    put('kawase','water',box(0,1,24,27)); A['kawase']['warps'].update({'0,%d'%y:dict(to='kawase_isle',x=22,y=8,facing='left') for y in range(24,28)}); A['kawase']['open']=True; A['kawase_isle']['open']=True
    put('kawase','sign',[(9,23)]); A['kawase']['signs']['9,23']=['WEST: open water.','Fishermen talk of islands out there, past where any boat goes.']
    put('fuuga','gap',box(0,1,15,21)+box(2,2,17,19)); A['fuuga']['glide']={'left':dict(to='fuuga_shelf',x=22,y=7)}; A['fuuga_shelf']['glide']={'right':dict(to='fuuga',x=3,y=18)}
    put('fuuga','sign',[(4,17)]); A['fuuga']['signs']['4,17']=['WEST: only sky.','On clear days you can see islands in the clouds.','You would need wings, or a very good kite.']
    put('hotaru','veil',[(0,15),(1,15)]); A['hotaru']['warps']['0,15']=dict(to='hotaru_glade',x=18,y=9,facing='left')
    put('komori','veil',[(6,40),(6,41),(5,41),(4,41)]); put('komori','chest',[(3,41)]); A['komori']['chests']['3,41']={'item':'elixir','n':1}
    put('komori_pond','grass',box(8,10,5,6)); put('komori_pond','chest',[(9,5)]); A['komori_pond']['chests']['9,5']={'item':'incense','n':3}
    put('komori_quarry','gap',box(4,5,2,4)); put('komori_quarry','chest',[(2,3)]); A['komori_quarry']['chests']['2,3']={'mon':1200}
    put('tenku','gap',box(17,18,25,28)+box(19,21,25,25)+box(19,21,28,28)); put('tenku','grass',box(19,21,26,27)); put('tenku','chest',[(20,27)]); A['tenku']['chests']['20,27']={'item':'elixir','n':3}
    solid={T_(D,i) for i in D['solid']}
    for a,L in SLEEP.items():
        for s,x,y in L: t=T_(D,A[a]['map'][y][x]); assert t not in solid and t!='path',(a,s,x,y,t); A[a]['npcs'].append(dict(id=f'z_{a}_{s}',name=s.upper(),x=x,y=y,spirit=s,asleep=True,facing='down',text=['...']))
def T_(D,i): return D['tiles'][i]
def carve():
    D=json.load(open(K+'data0.json'));
    for f,(pw,ac,ef,N) in TALE.items():
        for r,n in N.items(): D['moves'][f'{f}_{r}']=dict(name=n,ring=r,power=pw,acc=ac,tale=ef)
    T=D['tiles']; T.append('block'); D['solid'].append(len(T)-1); 
    for n in('gap','veil'): T.append(n); D['solid'].append(len(T)-1)
    I={n:i for i,n in enumerate(T)}   # block: something stands here; gap: open sky; veil: a trail hidden behind bushes
    forge(D,I); secret_lands(D,I)
    for a,r in R.items():
        A=D['areas'][a]; M=A['map']; L=lines(a); w,h=A['w'],A['h']; ppl={(n['x'],n['y']) for n in A['npcs']}; warps={tuple(map(int,k.split(','))) for k in A['warps']}
        was=[[T[t] for t in q] for q in M]
        for x,y in r.get('open',[]): M[y][x]=I['path']
        for y in range(h):
            for x in range(w):
                t=T[M[y][x]]; g=np.linspace(.12,.88,4); cov=np.mean([near(L,x+i,y+j)>0 for i in g for j in g]); m=near(L,x+.5,y+.5)
                edge=x<2 or x>w-3 or y<1 or y>h-2
                if t=='path' and cov<.40 and (x,y) not in warps and not (a=='kawase' and 23<=y<=28): M[y][x]=I['grass']
                elif t in('grass','flowers','tallgrass') and cov>=.40: M[y][x]=I['path']
                elif t=='tree' and cov>=.62 and not edge: M[y][x]=I['path']; print(a,'tree opened',x,y)
                elif t=='tallgrass' and m>-.62: M[y][x]=I['grass']     # the road never brushes wild grass
        for k,n in r.get('signs',{}).items():
            if k!=n:
                x,y=map(int,k.split(',')); M[y][x]=I['grass']; A['signs'][n]=r.get('text',{}).get(k,A['signs'][k]); del A['signs'][k]; x,y=map(int,n.split(',')); chk(a,n,T[M[y][x]]); M[y][x]=I['sign']
        for n,t in r.get('new',{}).items():
            x,y=map(int,n.split(',')); chk(a,n,T[M[y][x]] if (x,y) not in ppl else 'person'); M[y][x]=I['sign']; A['signs'][n]=t
        A['way']={**r.get('way',{}),**r.get('wayn',{})}
        for k in A['way']: assert k in A['signs'],(a,k)
        # single leftover squares of wild grass look like mistakes
        for y in range(h):
            for x in range(w):
                if T[M[y][x]]=='tallgrass' and sum(0<=x+i<w and 0<=y+j<h and T[M[y+j][x+i]]=='tallgrass' for i,j in((0,1),(1,0),(0,-1),(-1,0)))==0 and sum(T[M[q][p_]]=='path' for q in range(max(0,y-1),min(h,y+2)) for p_ in range(max(0,x-1),min(w,x+2))): M[y][x]=I['grass']
        # patches that lost ground to the road grow back on their far side
        goal=int(.9*sum(q.count('tallgrass') for q in was)); have=sum(1 for q in M for t in q if T[t]=='tallgrass')
        while have<goal:
            best=None
            for y in range(1,h-1):
                for x in range(1,w-1):
                    if T[M[y][x]] not in('grass','flowers') or (x,y) in ppl or near(L,x+.5,y+.5)>-.95: continue
                    N=[T[M[y+j][x+i]] for i in(-1,0,1) for j in(-1,0,1)]
                    if any(t in('sign','chest','lantern','door','path','shrine','boulder','mist','bramble') for t in N): continue
                    c=sum(T[M[y+j][x+i]]=='tallgrass' for i,j in((0,1),(1,0),(0,-1),(-1,0)))
                    if c and (best is None or c>best[0]): best=(c,x,y)
            if not best: break
            M[best[2]][best[1]]=I['tallgrass']; have+=1
        # nothing may close: everything reachable before is reachable now (obstacles count as open)
        solid={T[i] for i in D['solid']}-{'bramble','boulder','mist','deepwater'}
        def reach(M_):
            s=[(11,min(h-3,50)) if a=='komori' else next(iter(warps))]; seen=set(s)
            while s:
                x,y=s.pop()
                for i,j in((0,1),(1,0),(0,-1),(-1,0)):
                    q=(x+i,y+j)
                    if 0<=q[0]<w and 0<=q[1]<h and q not in seen and M_[q[1]][q[0]] not in solid: seen.add(q); s.append(q)
            return seen
        n=[[T[t] for t in q] for q in M]; lost=reach(was)-reach(n); lost={q for q in lost if n[q[1]][q[0]]!='sign'}; print(a,'lost',lost,'wild squares',sum(q.count('tallgrass') for q in was),'->',sum(q.count('tallgrass') for q in n))
        # and no gate may open: with every obstacle closed, the reachable part stays the same apart from opened trees
        solid|={'bramble','boulder','mist','deepwater'}; more=reach(n)-reach(was); print('   newly open without help',sorted(more))
    secret_doors(D,I)
    json.dump(D,open(K+'data.json','w')); s=json.dumps(D,indent=1)
    open(K+'proj/data.gd','w').write('# The world and its rules, as data. Made by tools/handcrafted/gen/roads.py.\nextends RefCounted\n\nconst DATA = '+s+'\n')
    return D
if __name__=='__main__': carve()
