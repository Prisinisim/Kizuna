# Rebuilds index.html after a new index.pck: fills in the file sizes the loading screen counts with,
# and a new version mark so browsers fetch the new game. Run from anywhere: python3 tools/page.py
import hashlib,os,re
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
p=lambda *a: os.path.join(R,*a)
s=open(p('tools','handcrafted','page.html')).read()
head=re.search(r'^html/head_include="(.*?)"\nhtml',open(p('godot','export_presets.cfg')).read(),re.S|re.M).group(1).replace('\\"','"')
sound=[x for x in re.findall(r'<script>.*?</script>',head,re.S) if 'audioSession' in x][0]
s=s.replace('<!--SOUND-->',sound)
s=s.replace('@WASM@',str(os.path.getsize(p('index.wasm')))).replace('@PCK@',str(os.path.getsize(p('index.pck'))))
s=s.replace('@V@',hashlib.sha256(open(p('index.pck'),'rb').read()).hexdigest()[:10])
open(p('index.html'),'w').write(s)
print('index.html is ready')
