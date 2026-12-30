"""試作：飢えた狼のコマを2倍の細かさで作る → assets/hd/wolf_<動き>.png"""
import os,sys
here=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(here,'..','art','monsters'))
import realistic as RL, wolf as WF
from PIL import Image
D=2
orig=RL.Art.finish
def fin(s,*a,**k):
    s.W*=D;s.H*=D
    try: return orig(s,*a,**k)
    finally: s.W//=D;s.H//=D
RL.Art.finish=fin
def px(im,q,col):
    x,y=int(q[0])*D,int(q[1])*D
    if 0<=x<im.shape[1] and 0<=y<im.shape[0]: im[y:y+D,x:x+D]=(*col,255)
WF.px=px
out=os.path.join(here,'..','..','assets','hd')
for name in sys.argv[1:]:
    f,l,ps=WF.ANIMS[name];ims=[WF.fig(p) for p in ps];w,h=ims[0].size
    strip=Image.new('RGBA',(w*len(ims),h))
    for i,im in enumerate(ims): strip.paste(im,(i*w,0))
    strip.save('%s/wolf_%s.png'%(out,name));print(name,len(ims),strip.size)
