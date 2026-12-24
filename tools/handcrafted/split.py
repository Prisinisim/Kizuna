# split.py full.pck site/ : the game file in two parts. index.pck starts the game and holds everything up to the end of
# the calm day in Komori; rest.pck holds the other places, people and spirits. See later.gd for when the game waits for it.
import re,struct,sys
FULL,OUT=sys.argv[1],sys.argv[2]
# models nothing before the first night can show: people and spirits met on the road, what tales give, forged blades, masks, bigger towns
LATE=set('''bather bramble den furnace granny hiker ishikoma kamaita kappachi keeper kurohebi merchant monk moon namazubo naobi rival ronin
sailor shelf smith student student_g toribi tsukiusa house_th52 house_th63 house_ti52 house_ti63'''.split())
LATE_KIND=('bl_','hl_','lg_','m_','msk_','w_')
f=open(FULL,'rb').read()
assert f[:4]==b'GDPC'
fl,=struct.unpack('<I',f[20:24]); base,=struct.unpack('<Q',f[24:32]); n,=struct.unpack('<I',f[96:100]); p=100; L=[]
assert fl&1==0
for i in range(n):
    l,=struct.unpack('<I',f[p:p+4]); raw=f[p+4:p+4+l]; p+=4+l
    o,s=struct.unpack('<QQ',f[p:p+16]); L.append((raw.rstrip(b'\0').decode(),raw,o,s,f[p+16:p+36])); p+=36
def later(path,size):
    q=re.sub(r'^res://','',path)
    if q.startswith('mesh/'):
        m=re.sub(r'(_fur)?\.res$','',q[5:])
        return m in LATE or m.startswith(LATE_KIND)
    b=q.split('/')[-1]
    if q.startswith(('world/','.godot/imported/')):
        w=re.match(r'(tsurugi|hotaru|kawase|fuuga|tenku|komori_ash|komori_quarry|komori_pond)',b)
        if w: return True
        if b.startswith('map_') and not b.startswith('map_komori.'): return True
    if q.startswith('art/map_') and not b.startswith('map_komori.'): return True
    return False
def write(to,files):
    head=len(f[:96])+4+sum(4+len(r)+36 for _,r,*_ in files); at=(head+31)//32*32; tab=b''; out=[]; o=0
    for _,raw,ofs,s,x in files:
        tab+=struct.pack('<I',len(raw))+raw+struct.pack('<QQ',o,s)+x; d=f[base+ofs:base+ofs+s]; d+=b'\0'*(-len(d)%32); out.append(d); o+=len(d)
    h=bytearray(f[:96]); h[24:32]=struct.pack('<Q',at)
    b=bytes(h)+struct.pack('<I',len(files))+tab
    open(to,'wb').write(b+b'\0'*(at-len(b))+b''.join(out))
A=[x for x in L if not later(x[0],x[3])]; B=[x for x in L if later(x[0],x[3])]
write(OUT+'/index.pck',A); write(OUT+'/rest.pck',B)
print('first',len(A),sum(x[3] for x in A),' rest',len(B),sum(x[3] for x in B))
if '-v' in sys.argv:
    for x in sorted(A,key=lambda x:-x[3])[:70]: print(x[3]//1024,x[0].split('/')[-1][:60])
