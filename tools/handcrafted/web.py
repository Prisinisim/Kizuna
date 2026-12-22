# builds site/ : the engine files as they are, the new game file, icon and loading screen
import hashlib,os,re,shutil,subprocess,sys
from PIL import Image
H=os.path.expanduser('~/w/k2/'); K=os.path.expanduser('~/w/kz/'); O=H+'site/'
os.makedirs(O,exist_ok=True)
env=dict(os.environ,HOME='/tmp/hx')
G=os.path.expanduser('~/w/gd/Godot_v4.3-stable_linux.x86_64')
if '-n' not in sys.argv: print(subprocess.run([G,'--headless','--path',H+'proj','--export-pack','Web',O+'index.pck'],env=env,capture_output=True,text=True,timeout=110).stderr[-600:])
shutil.copy(H+'licenses.txt',O+'licenses.txt')
for f in ['index.js','index.wasm','index.audio.worklet.js','.nojekyll']: shutil.copy(K+f,O+f)
ic=Image.open(H+'icon-1024.png'); ic.resize((192,192),1).save(O+'index.icon.png'); ic.resize((180,180),1).save(O+'index.apple-touch-icon.png'); ic.resize((512,512),1).save(O+'icon-512.png')
Image.open('/tmp/load.png').convert('RGB').resize((900,900),1).save(O+'load.jpg',quality=80)
Image.open(H+'proj/art/logo.png').resize((650,280),1).save(O+'logo.webp',quality=88)
s=open(H+'page.html').read()
head=re.search(r'^html/head_include="(.*?)"\nhtml',open(H+'proj/export_presets.cfg').read(),re.S|re.M).group(1).replace('\\"','"')
sound=[x for x in re.findall(r'<script>.*?</script>',head,re.S) if 'audioSession' in x][0]
s=s.replace('<!--SOUND-->',sound)
s=s.replace('@WASM@',str(os.path.getsize(O+'index.wasm'))).replace('@PCK@',str(os.path.getsize(O+'index.pck'))).replace('@V@',hashlib.sha256(open(O+'index.pck','rb').read()).hexdigest()[:10])
open(O+'index.html','w').write(s)
print({f:os.path.getsize(O+f) for f in sorted(os.listdir(O))})
