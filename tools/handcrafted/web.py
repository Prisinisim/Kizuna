# builds site/ : the engine files as they are, the new game file, icon and loading screen
import os,re,shutil,subprocess,sys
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
head=re.search(r'^html/head_include="(.*?)"\nhtml',open(H+'proj/export_presets.cfg').read(),re.S|re.M).group(1).replace('\\"','"')
s=open(K+'index.html').read()
i=s.index('<style>'); j=s.index('</head>')
css='''<style>
html,body,#canvas{margin:0;padding:0;border:0}
body{color:#4a2f1c;background:#1b1720;overflow:hidden;touch-action:none;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;overscroll-behavior:none}
#canvas{display:block;outline:none}
#status{position:fixed;inset:0;background:#9ccbe8 url(load.jpg) center/cover;display:flex;flex-direction:column;align-items:center;justify-content:flex-start;transition:opacity .5s}
#status.gone{opacity:0;pointer-events:none}
#status img{width:min(78vw,56vh,460px);margin-top:max(7vh,env(safe-area-inset-top))}
#bar{position:absolute;bottom:max(7vh,env(safe-area-inset-bottom));width:min(74vw,420px);height:22px;border-radius:13px;background:#fff6e2;border:3px solid #5d3a20;box-shadow:0 4px 0 #5d3a2055;overflow:hidden}
#bar i{display:block;height:100%;width:4%;border-radius:10px;background:linear-gradient(#ff8f4a,#e8452c);transition:width .25s}
#note{display:none;position:absolute;bottom:14vh;margin:0 24px;padding:14px 18px;border-radius:16px;background:#fff6e2;border:3px solid #5d3a20;font:600 16px/1.4 system-ui,sans-serif;text-align:center}
</style>
<link id="-gd-engine-icon" rel="icon" type="image/png" href="index.icon.png">
<link rel="apple-touch-icon" href="index.apple-touch-icon.png">
'''
s=s[:i]+css+re.sub(r'<style>.*?</style>','',head,flags=re.S)+s[j:]
b=s.index('<div id="status">'); e=s.index('<script src="index.js">')
s=s[:b]+'<div id="status"><img src="logo.webp" alt="Kizuna"><div id="bar"><i></i></div><div id="note"></div></div>\n\t\t'+s[e:]
c=s.index('(function () {\n\tconst statusOverlay'); e=s.index('</script>',c)
s=s[:c]+'''(function () {
	const st = document.getElementById('status'), bar = document.getElementById('bar'), fill = bar.firstChild, note = document.getElementById('note');
	function fail(err) {
		console.error(err);
		bar.style.display = 'none';
		note.style.display = 'block';
		note.textContent = err && err.message ? err.message : String(err || 'Something went wrong while loading.');
	}
	const missing = Engine.getMissingFeatures({ threads: GODOT_THREADS_ENABLED });
	if (missing.length) { fail('This browser can\\'t run the game. It is missing: ' + missing.join(', ')); return; }
	engine.startGame({ onProgress: function (now, all) { if (now > 0 && all > 0) fill.style.width = Math.max(4, now / all * 100) + '%'; } })
		.then(function () { st.classList.add('gone'); setTimeout(function () { st.remove(); }, 700); }, fail);
}());
		'''+s[e:]
s=re.sub(r'"index\.pck":\d+','"index.pck":%d'%os.path.getsize(O+'index.pck'),s)
open(O+'index.html','w').write(s)
print({f:os.path.getsize(O+f) for f in sorted(os.listdir(O))})
