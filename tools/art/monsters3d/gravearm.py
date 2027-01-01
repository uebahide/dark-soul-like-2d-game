# 地面からのびる死人のうで（ボスの かねの攻撃）→ assets/sprites/grave_arm.png
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import ghand as H
from m3 import *
def draw(q):
    H.draw(dict(q,mound=0,wob=0,arm=1,eye=0));KIT=H.KIT
    KIT.put({})
if __name__=='__main__': run('grave_arm_',dict(_arm=(1,0,[dict(e1=(-4,22),e2=(3,35),w=(0,48),a=-90,sp=1.,cu=.42,vs=1.,eye=0,sink=0,mound=0,wob=0,arm=1)])),draw,H.build,H.SIZE,k=.80,spp=60,clip=lambda q:181,extra=lambda im,n,i:small(im,'grave_arm',68,116,c=(95,181-58)))
