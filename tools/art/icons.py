"""経験値・宝箱・魔法の本の絵（48×48。画面では 24×24 の大きさで置く）。【装備・錬成担当のファイル】
使い方：python3 tools/art/icons.py  →  assets/icons/souls・chest・chest_open・book.png　　　python3 tools/art/icons.py /tmp/x.png  →  見本だけ
装備は gear_art.py、素材とお金は loot_art.py、魔法とサブ武器は spell_icons.py。道具は loot_art.py と同じ（大きく描いて縮める）。"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from loot_art import *
WD=(118,76,46);WDD=(58,34,24);BR=(196,148,62);BRD=(104,66,26)
def souls(A):      # 経験値：外は赤く、中は白い炎
    A.t((206,60,18),(12,16.4,5.4),(11.6,10,3.6),(13.4,2.2,.3),rad=4,drop=0,grit=0);A.t((214,70,20),(16,14.4,2.6),(18.2,8.4,.2),rad=2,drop=0,grit=0);A.t((206,60,18),(8,14.4,2.6),(6,9.4,.2),rad=2,drop=0,grit=0)
    A.glow((255,130,30),(12,16.4,4.2),(11.8,10.4,2.4),(13,5,.3),k=1,blur=.7);A.glow((255,204,80),(12,17,2.9),(12.2,11.6,1.3),(12.8,8.4,.2),k=1,blur=.5);A.glow((255,250,214),(12,17.8,1.6),(12.2,14.4,.6),k=1,blur=.4)
    for q in (((9,19),(8,15),(9.4,11.6)),((15,19),(16.4,15.4),(15.6,12.6)),((11,9),(11.6,6.4),(12.8,4.4))): fine(A,(255,232,150),*q,r=.14,k=.6)
    for x,y,r in ((17.6,5,.35),(7.4,5.8,.3),(19.4,10.4,.25)): A.t((255,170,60),(x,y,r),rad=.3,drop=0,grit=0)
def planks(A,y0,y1,x0=3.4,x1=20.6,seed=1):
    for y in np.arange(y0+2.6,y1-.4,2.6): fine(A,WDD,(x0,y),(x1,y),r=.18,k=.95);fine(A,(168,118,78),(x0,y+.42),(x1,y+.42),r=.1,k=.45)
    r=np.random.RandomState(seed)
    for i in range(26): x,y=r.uniform(x0,x1-3),r.uniform(y0,y1);fine(A,WDD if i%3 else (190,136,88),(x,y),(x+r.uniform(1,3.4),y+r.uniform(-.1,.1)),r=.1,k=.5)
def bands(A,y0,y1,xs=(5,19)):
    for x in xs: A.g(BR,(x-1,y0),(x+1,y0),(x+1,y1),(x-1,y1),rad=.6,blot=.35,blotc=BRD,drop=.6);studs(A,(236,196,110),(x,y0+1),(x,y1-1),r=.3)
def chest(A):
    A.g(WD,(3,10.6),(21,10.6),(20.6,20.8),(3.4,20.8),rad=.9,lines=.18,ang=0,blot=.4,blotc=WDD);planks(A,10.6,20.8)
    A.g(dk(WD,1.12),(3,10.8),(4,6.4),(6.6,4.4),(17.4,4.4),(20,6.4),(21,10.8),rad=2.2,lines=.18,ang=0,blot=.35,blotc=WDD,drop=.2);planks(A,4,10.6,5,19.4,3);bands(A,4.6,20.8)
    A.g(BR,(2.8,10),(21.2,10),(21.2,11.8),(2.8,11.8),rad=.6,blot=.35,blotc=BRD,drop=.8);fine(A,(255,236,170),(3.2,10.3),(20.8,10.3),r=.12,k=.8);studs(A,(236,196,110),(7.6,10.9),(16.4,10.9),r=.26)
    A.g(BR,(9.8,9.4),(14.2,9.4),(14,14),(12,15.4),(10,14),rad=.8,blot=.3,blotc=BRD,drop=.8);A.glow(BLK,(12,11.7,.75),k=1,blur=.08);A.glow(BLK,(12,12,.3),(12,13.6,.4),k=1,blur=.08);A.hl((10.4,9.9,.15),(13.6,9.9,.15),k=.9,blur=.05)
    A.t(BR,(3.6,20.6,.8),(20.4,20.6,.8),rad=.6,blot=.4,blotc=BRD)
def chest_open(A):
    A.g(dk(WD,.62),(4,2.8),(20,2.8),(20.8,8.8),(3.2,8.8),rad=1,lines=.2,ang=0,blot=.4,blotc=WDD);planks(A,2.6,8.8,4.4,19.6,5);bands(A,2.8,8.8);A.t(BR,(4,2.9,.6),(20,2.9,.6),rad=.5,blot=.3,blotc=BRD)
    A.g((26,18,20),(3.4,8.6),(20.6,8.6),(21,12.6),(3,12.6),rad=.4,drop=0);A.glow((150,96,40),(12,12.4,2.4),k=.5,blur=1.4)
    A.g(WD,(3,12.4),(21,12.4),(20.6,20.8),(3.4,20.8),rad=.9,lines=.18,ang=0,blot=.4,blotc=WDD);planks(A,12.4,20.8);bands(A,12.6,20.8)
    A.g(BR,(2.8,11.8),(21.2,11.8),(21.2,13.5),(2.8,13.5),rad=.6,blot=.35,blotc=BRD,drop=.8);fine(A,(255,236,170),(3.2,12.1),(20.8,12.1),r=.12,k=.8);A.g(BR,(10.2,12.6),(13.8,12.6),(13.6,15.6),(12,16.4),(10.4,15.6),rad=.7,blot=.3,blotc=BRD);A.glow(BLK,(12,14.2,.55),k=1,blur=.08)
    A.t(BR,(3.6,20.6,.8),(20.4,20.6,.8),rad=.6,blot=.4,blotc=BRD)
def book(A):       # 開いた魔法の本。字が光っている
    c=(104,60,170)
    for s in (-1,1): A.g(dk(c,.85),(12,7.4),(12+s*9.2,4.8),(12+s*9.2,19.8),(12,22.2),rad=.8,blot=.3,blotc=(48,26,90));studs(A,GOLD,(12+s*8.6,5.8),(12+s*8.6,19.2),r=.45)
    for s,k in ((-1,1.),(1,.86)):
        A.g(dk((176,158,124),k),(12,7.4),(12+s*8.2,5.2),(12+s*8.2,18.8),(12,21.2),rad=.5,drop=.3);A.g(dk((226,212,176),k),(12,6.6),(12+s*4,4.6),(12+s*8,4.8),(12+s*8,17.8),(12+s*4,17.8),(12,20.2),rad=1.6,blot=.3,blotc=(170,140,96),drop=.2,grit=.04)
        for i in range(5):
            y=8+i*2
            if s<0: fine(A,(92,64,52),(12+s*7,y-.9),(12+s*4,y-1),(12+s*(1.6+(i%3)*.5),y+.2),r=.13,k=.75)
    A.glow((200,120,255),(16.2,11.4,3.4),k=.45,blur=1.2)
    for r in (2.7,1.9): A.glow((120,40,190),*[(16.2+r*sn(a),11.4+r*1.15*cs(a),.16) for a in np.linspace(0,6.3,24)],k=.9,blur=.08)
    st=[(16.2+2.6*sn(i*4*math.pi/5),11.4-3*cs(i*4*math.pi/5)) for i in range(6)];[fine(A,(150,60,220),a,b,r=.14,k=.9) for a,b in zip(st,st[1:])]
    A.glow((255,240,255),(16.2,11.4,.6),k=1,blur=.3);A.t(dk(c,.8),(12,7,.5),(12,21.4,.5),rad=.5);A.t((190,40,60),(12.4,20,.5),(13.4,22.8,.35),rad=.4)
ALL=dict(      # souls（経験値）は exp_orb.py が書く
    chest=chest,chest_open=chest_open,book=book)
if __name__=='__main__':
    P={k:icon(draw(f)) for k,f in ALL.items()}
    if len(sys.argv)>1:
        o=Image.new('RGB',(4*300,300),(34,30,40))
        for i,m in enumerate(P.values()): m=m.resize((288,288),0);o.paste(m,(i*300+6,6),m)
        o.save(sys.argv[1])
    else: [m.save(os.path.join(HERE,'..','..','assets','icons',k+'.png')) for k,m in P.items()]
    print(len(P),'icons')
