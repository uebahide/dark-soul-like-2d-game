"""試作：主人公のコマを2倍の細かさで作る → assets/hd/hero_<動き>.png（横にならべた帯）"""
import os,sys,numpy as np
from PIL import Image
here=os.path.dirname(os.path.abspath(__file__));art=os.path.join(here,'..','art');sys.path.insert(0,art)
import hero_rig as HR
from hero_rig import HDCanvas,LEVELS,ramp_levels,HK
D=int(os.environ.get('DENS','2'))
class HD2(HDCanvas):
    def flatten(s):
        if s.flat: return
        s.flat=True;K=HK//D;h,w=s.h*D,s.w*D
        rid=s.rid.reshape(h,K,w,K);val=s.val.reshape(h,K,w,K)
        best=np.zeros((h,w),np.int32);bestn=np.zeros((h,w),np.float32);tot=np.zeros((h,w),np.float32);bv=np.zeros((h,w),np.float32)
        for i in range(1,len(s.ramps)):
            m=(rid==i);n=m.sum(axis=(1,3)).astype(np.float32)
            if not n.any(): continue
            sv=(val*m).sum(axis=(1,3));tot+=n
            win=n>bestn;best[win]=i;bestn[win]=n[win];bv[win]=sv[win]/np.maximum(n[win],1)
        on=tot>=0.45*K*K
        lv=np.array(LEVELS,np.float32);q=np.abs(bv[...,None]-lv[None,None,:]).argmin(axis=2)
        s.a=np.zeros((h,w,4),np.uint8)
        for i in range(1,len(s.ramps)):
            r=s.ramps[i];sel=on&(best==i)
            if not sel.any(): continue
            if r[0]==r[2]: s.a[sel,:3]=r[1]
            else: s.a[sel,:3]=np.array(ramp_levels(r),np.uint8)[np.clip(q[sel],1,5) if r in s.mid else q[sel]]
            s.a[sel,3]=255
        s.w,s.h=w,h
    def px(s,x,y,c):
        if not s.flat: return super().px(x,y,c)
        x,y=int(round(x))*D,int(round(y))*D
        if 0<=x<s.w and 0<=y<s.h: s.a[y:y+D,x:x+D]=(*c,255)
    def slash(s,c,a0,a1,r0,r1,col):
        s.flatten();super().slash((c[0]*D,c[1]*D),a0,a1,r0*D,r1*D,col)
HR.HDCanvas=HD2
src=open(os.path.join(art,'chars.py')).read().split('\n')
g={'__file__':os.path.join(art,'chars.py')}
exec('\n'.join(src[:67]),g);exec('\n'.join(l for l in src[67:140] if l.startswith("pl['")),g)
PL,pl,draw=g['PL'],g['pl'],g['draw']
W,H,GROUND=128,96,88
out=os.path.join(here,'..','..','assets','hd')
for name in sys.argv[1:]:
    fps,loop,ps=pl[name];ims=[]
    for p in ps:
        q=dict(p);q['trail']=0
        ims.append(draw(PL,q,W,H,GROUND))
    strip=Image.new('RGBA',(W*D*len(ims),H*D))
    for i,im in enumerate(ims): strip.paste(im,(i*W*D,0))
    strip.save('%s/hero_%s.png'%(out,name));print(name,len(ims),strip.size)
