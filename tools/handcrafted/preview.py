# private test copy: same build, engine file cut in two so each piece is small enough to host
import os,shutil
H=os.path.expanduser('~/w/k2/site/'); O='/home/user/kizuna-preview/'; os.makedirs(O,exist_ok=True)
for f in ['index.js','index.audio.worklet.js','index.icon.png','index.apple-touch-icon.png','load.jpg','logo.webp','licenses.txt']: shutil.copy(H+f,O+f)
def cut(n,ext,k):
    b=open(H+n,'rb').read(); s=-(-len(b)//k)
    for i in range(k): open(O+'%s%d.%s'%(ext,i,'bin'),'wb').write(b[i*s:i*s+s])
cut('index.wasm','engine',2); cut('index.pck','game',1)
s=open(H+'index.html').read()
s=s.replace('</title>','</title>\n<meta name="claude:search" content="Kizuna: Spirit Samurai, a playable test build of a handcrafted 3D role-playing game. Walk with a samurai and a fox spirit through Japanese-style towns, talk to people and fight turn-based battles by touch, mouse or keyboard. Bright toy-like look, creature-collecting adventure.">',1)
s=s.replace('<script src="index.js">','''<script>
(function () {
	const parts = { 'index.wasm': [['engine0.bin', 'engine1.bin'], 'application/wasm'], 'index.pck': [['game0.bin'], 'application/octet-stream'] }, plain = window.fetch;
	window.fetch = function (u, o) {
		const name = typeof u === 'string' ? u.split('?')[0].split('/').pop() : '';
		if (!parts[name]) return plain.call(this, u, o);
		const [files, type] = parts[name], got = files.map(function (f) { return plain(f).then(function (r) { if (!r.ok) throw new Error('Could not load ' + f); return r; }); });
		return got[0].then(function () {
			const body = new ReadableStream({ async start(c) {
				try { for (const p of got) { const rd = (await p).body.getReader(); for (;;) { const x = await rd.read(); if (x.done) break; c.enqueue(x.value); } } c.close(); } catch (e) { c.error(e); }
			} });
			return new Response(body, { status: 200, headers: { 'content-type': type } });
		});
	};
}());
</script>
		<script src="index.js">''')
open(O+'index.html','w').write(s); print({f:os.path.getsize(O+f) for f in os.listdir(O)})
