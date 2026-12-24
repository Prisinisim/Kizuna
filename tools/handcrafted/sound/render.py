import sys,os,time,subprocess,numpy as np,wave
sys.path.insert(0,os.path.dirname(__file__)); from songs import *
PRE=.1
def wav(p,y):
    w=wave.open(p,'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y,-1,1).T*32767).astype('<i2').tobytes()); w.close()
def one(k):
    t=time.time(); m=ALL[k](); y=m.done({'title':-18,'calm':-19,'deep':-20,'battle':-16.5,'boss':-16}.get(k,-18)); n=y.shape[1]; p=int(PRE*SR)
    os.makedirs('out',exist_ok=True); wav(f'out/{k}_loop.wav',y); z=np.concatenate([y[:,-p:],y,y[:,:p]],1); wav(f'out/{k}.wav',z)   # a little of each end on the other, so the loop never clicks
    subprocess.run(['ffmpeg','-y','-v','error','-i',f'out/{k}.wav','-c:a','libmp3lame','-b:a','96k','-joint_stereo','1',f'out/{k}.mp3'],check=True)
    seam=np.abs(y[:,0]-y[:,-1]).max(); steps=np.abs(np.diff(y,axis=1)).max()
    print(f"{k:8} {n/SR:6.2f}s rms {20*np.log10(np.sqrt((y**2).mean())):.1f} peak {np.abs(y).max():.2f} seam {seam:.3f}/{steps:.3f} mp3 {os.path.getsize(f'out/{k}.mp3')//1024}KB {time.time()-t:.1f}s",flush=True)
if __name__=='__main__':
    from multiprocessing import Pool
    ks=sys.argv[1:] or list(ALL)
    with Pool(3) as p: p.map(one,ks,1)
