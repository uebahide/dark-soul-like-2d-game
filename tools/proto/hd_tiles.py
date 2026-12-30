"""試作：森の地面の絵を2倍の細かさで作る → assets/hd/"""
import sys,os,inspect,numpy as np
from PIL import Image
here=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(here,'..','art'))
import env_real as E, env_nature as N
OUT=os.path.join(here,'..','..','assets','hd')
ident=lambda c:c
E.down=ident;N.down=ident
def save(c,name,step=6):
    c=np.round(np.clip(c,0,255)/step)*step
    Image.fromarray(np.clip(c,0,255).astype('uint8')).save('%s/%s.png'%(OUT,os.path.basename(name)),optimize=True)
E.save=save;N.save=save
src=inspect.getsource(N.cap_grass)
src=src.replace(".reshape(H,k,W,k,3).mean((1,3))",".reshape(H*2,k//2,W*2,k//2,3).mean((1,3))").replace("A[...,0].reshape(H,k,W,k)","A[...,0].reshape(H*2,k//2,W*2,k//2)").replace("np.arange(H)[:,None]>4","np.arange(H*2)[:,None]>8").replace("'%s/tiles/real/%s_cap.png'%(R,name)","'%s/%s_cap.png'%(OUT,name)")
assert src.count('H*2')==3
N.OUT=OUT;exec(src,N.__dict__)
N.forest_tiles()
for n in('forest_wall','forest_rock','forest_cap'): print(n,Image.open('%s/%s.png'%(OUT,n)).size)
