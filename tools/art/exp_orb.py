"""経験値の しるし（青白い玉。落とし物 loot_drop.gd の orb と同じ見た目）。
使い方：python3 tools/art/exp_orb.py → assets/icons/souls.png・assets/ui/ember（名前は 前のまま）・assets/ui/find_souls"""
import os,math
from PIL import Image
import hd
A=os.path.join(hd.R,'assets')
def orb(w,h,r,glow,motes=True,rim=True):
    """w×h の絵。r＝玉の半径、glow＝光の半径"""
    S=8;W,H=w*S,h*S;im=Image.new('RGBA',(W,H));px=im.load();cx,cy=W/2,H/2;R=r*S;G=glow*S
    dots=[(cx+R*1.55,cy-R*1.05,R*.20),(cx-R*1.5,cy+R*1.0,R*.16),(cx-R*1.15,cy-R*1.35,R*.12)] if motes else []
    for y in range(H):
        for x in range(W):
            d=math.hypot(x+.5-cx,y+.5-cy);c=(0,0,0,0)
            if d<R:
                k=math.hypot(x+.5-cx+R*.22,y+.5-cy+R*.26)/R      # 左上が いちばん明るい
                a,b=((255,255,255),(196,226,255)) if k<.5 else ((196,226,255),(84,146,246))
                t=min(1,max(0,(k/.5 if k<.5 else (k-.5)/.7)))
                c=tuple(round(a[i]+(b[i]-a[i])*t) for i in range(3))+(255,)
            elif rim and d<R+S*1.1: c=(26,44,104,235)
            elif d<G: c=(92,160,255,round(150*(1-(d-R)/(G-R))**1.7))
            for dx,dy,dr in dots:
                if math.hypot(x-dx,y-dy)<dr: c=(214,234,255,255)
            px[x,y]=c
    # 色のにじみを ふせぐため、透明度を かけてから縮める
    return im.convert('RGBa').resize((w,h),Image.BOX).convert('RGBA')
if __name__=='__main__':
    orb(48,48,12,23).save(os.path.join(A,'icons/souls.png'))
    hd.save(orb(24,28,7.5,12,False),'ui/ember')
    hd.save(orb(32,32,8.5,15,False),'ui/find_souls')
    orb(16,16,4.5,7.5,False).save(os.path.join(A,'ui/find_souls.png'))
    orb(12,14,4,6,False).save(os.path.join(A,'ui/ember.png'))
