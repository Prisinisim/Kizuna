# Makes the browser build in the top folder from a full game file:
#   godot --headless --path godot --export-pack Web ../full.pck
#   python3 tools/page.py
# It splits full.pck in two (index.pck to start with, rest.pck for the lands further on), copies the music,
# and fills index.html with the file sizes the loading screen counts and marks so browsers fetch the new game.
import hashlib,os,re,shutil,subprocess,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
p=lambda *a: os.path.join(R,*a)
mark=lambda b,n: hashlib.sha256(b).hexdigest()[:n]
read=lambda *a: open(p(*a),'rb').read()
if os.path.exists(p('full.pck')):
    subprocess.run([sys.executable,p('tools','handcrafted','split.py'),p('full.pck'),p()],check=True); os.remove(p('full.pck'))
shutil.rmtree(p('music'),ignore_errors=True)
shutil.copytree(p('godot','music'),p('music'),ignore=shutil.ignore_patterns('*.import'))
s=open(p('tools','handcrafted','page.html')).read()
head=re.search(r'^html/head_include="(.*?)"\nhtml',open(p('godot','export_presets.cfg')).read(),re.S|re.M).group(1).replace('\\"','"')
s=s.replace('<!--SOUND-->',[x for x in re.findall(r'<script>.*?</script>',head,re.S) if 'audioSession' in x][0])
for k,v in {'@M@':mark(b''.join(read('music',f) for f in sorted(os.listdir(p('music')))),8),'@WASM@':str(len(read('index.wasm'))),
    '@PCK@':str(len(read('index.pck'))),'@V@':mark(read('index.pck'),10),'@REST@':str(len(read('rest.pck'))),'@RV@':mark(read('rest.pck'),10)}.items(): s=s.replace(k,v)
# the return counter: with no address in tools/counter/address.txt the game sends nothing
a=p('tools','counter','address.txt'); c=(open(a).read().split() if os.path.exists(a) else [])+['','']
s=s.replace('@CURL@',c[0]).replace('@CKEY@',c[1])
shutil.copy(p('tools','handcrafted','manifest.webmanifest'),p('manifest.webmanifest'))
open(p('index.html'),'w').write(s)
print('index.html is ready')
