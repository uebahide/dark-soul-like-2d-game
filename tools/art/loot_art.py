"""落とし物の絵：素材・お金。【装備・錬成担当のファイル】
使い方：python3 tools/art/loot_art.py  →  assets/icons/<素材>.png（48×48＝画面では24、持ち物と錬成所）と assets/sprites/loot.png（地面に落ちる小さい絵）
　　　　python3 tools/art/loot_art.py /tmp/x.png  →  見本だけ
loot.png は1コマ 40×40（画面では20）、横8コマ。素材の行は 45度ずつ回した8枚、お金の行（金・銀・銅と、沈んだ金貨 doubloon）は くるくる回る6枚＋寝たコマ2枚。
行のならびは ROWS（scripts/world/loot_table.gd も いっしょに書き出す）。大きさは SIZE（24ドットの絵を何倍に縮めるか）。
描き方の道具は tools/art/monsters/realistic.py の Parts（8倍の大きさで描いて、光をつけて縮める）。"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(HERE,'monsters'))
from realistic import *
N=24;sn,cs=math.sin,math.cos
WHITE=(255,255,255);BLK=(14,10,16);BONE=(214,200,164);BONED=(128,98,64);IRON=(112,112,118);RUST=(134,70,38);STEEL=(158,170,190);STEELD=(74,82,104);GOLD=(214,164,58);GOLDD=(122,78,24);GOLDL=(255,238,160);LEA=(134,88,54);LEAD=(66,38,24);CORD=(150,118,76);WOOD=(112,74,46)
def dk(c,k): return tuple(max(0,min(255,int(v*k))) for v in c)
def mixc(a,b,t): return tuple(int(x+(y-x)*t) for x,y in zip(a,b))
class I(Parts):
    def __init__(s): super().__init__(N,N)
    def t(s,c,*pts,**k): s.put(c,[list(pts)] if len(pts)>1 else [[pts[0],pts[0]]],**dict(dict(rad=1.6,drop=.5,grit=.1),**k))
    def g(s,c,*pts,**k): s.put(c,polys=[list(pts)],**dict(dict(rad=1.4,drop=.5,grit=.1),**k))
    def hl(s,*pts,c=WHITE,k=.8,blur=.2): s.tint(c,k,[list(pts)] if len(pts)>1 else [[pts[0],pts[0]]],blur=blur)
    def glow(s,c,*pts,k=.9,blur=.8): s.tint(c,k,[list(pts)] if len(pts)>1 else [[pts[0],pts[0]]],blur=blur)
def facets(A,c,faces):      # 面ごとに明るさのちがう、かたい石
    for k,pts in faces: A.g(dk(c,k),*pts,rad=.5,drop=.15,grit=.05)

# ---- こまかい描きこみ（48×48 で見える細さ。1ドット＝0.5）
def fine(A,c,*pts,r=.13,k=.7,blur=.06): A.glow(c,*[(x,y,r) for x,y in pts],k=k,blur=blur)
def etch(A,c,*pts,k=.75):      # ほった線：暗い線と、すぐ下の明るい線
    fine(A,dk(c,.35),*pts,k=k);fine(A,mixc(c,WHITE,.55),*[(x+.22,y+.34) for x,y in pts],k=k*.7)
def studs(A,c,*pts,r=.42):      # びょう：影・頭・光
    for x,y in pts: A.glow(dk(c,.25),(x+.12,y+.2,r*1.25),k=.75,blur=.08);A.glow(c,(x,y,r),k=1,blur=.06);A.glow(mixc(c,WHITE,.8),(x-.14,y-.16,r*.4),k=1,blur=.04)
def stitch(A,c,a,b,n=6,r=.13):  # ぬい目
    for i in range(n): u,v=(i+.2)/n,(i+.75)/n;fine(A,c,(a[0]+(b[0]-a[0])*u,a[1]+(b[1]-a[1])*u),(a[0]+(b[0]-a[0])*v,a[1]+(b[1]-a[1])*v),r=r,k=.85)
def nick(A,seed,n,x0,y0,x1,y1,c=BLK,l=1.4,ang=None,k=.4):   # 使いこんだ細かい傷
    r=np.random.RandomState(seed)
    for i in range(n): x,y=r.uniform(x0,x1),r.uniform(y0,y1);a=r.uniform(0,6.3) if ang is None else ang+r.uniform(-.3,.3);d=r.uniform(.4,1)*l;fine(A,c if i%3 else WHITE,(x,y),(x+d*cs(a),y+d*sn(a)),r=.1,k=k)
# ---------------------------------------------------------------- 第1ワールド
def bone(A):
    A.t(BONE,(6,18,2.1),(10,14,1.6),(14,10,1.6),(18,6,2.1),blot=.5,blotc=BONED,lines=.08,ang=135)
    for q in ((4.6,16.8,2.3),(7,19.6,2.4),(16.8,4.4,2.2),(19.6,7,2.3)): A.t(BONE,q,blot=.45,blotc=BONED)
    A.glow((90,54,40),(11,12.4,.35),(12.4,12.2,.35),(13,10.6,.3),k=.9,blur=.15);A.glow((120,40,30),(6,19,1.2),k=.45);A.hl((8,14.4,.4),(14.4,8.2,.4),k=.6);nick(A,3,9,8,9,16,16,(80,54,40),1.2,-.78,.6);studs(A,(120,88,64),(5,17),(18.6,6.4),r=.2)
def fang(A):
    A.t((226,212,176),(8.6,5.4,3.5),(10,10,3),(12.6,15,2),(17,20,.5),rad=2.6,blot=.35,blotc=BONED,lines=.1,ang=60)
    A.t((150,48,44),(6,4.8,2),(8.6,3.6,2.3),(11.6,4.4,1.7),rad=1.4,blot=.6,blotc=(80,16,20));A.glow((120,24,24),(10,7,.8),(10.4,9.6,.4),k=.7,blur=.4);A.hl((8.2,8,.5),(10.4,13,.5),(13,16.6,.3),k=.8)
    for i in range(4): fine(A,(120,84,54),(10.8+i*.7,8+i*.5),(12.4+i*.6,13+i),(15+i*.4,17.6+i*.4),k=.4)
    nick(A,4,7,5,3,12,5.4,(70,10,16),1,1.5,.7)
def pelt(A,c,d,inner,fur=True):
    A.g(c,(4,5),(8,3.4),(10,6),(14,5.6),(17,2.8),(20.6,5),(19,9),(20.4,13),(21,18),(17,18.6),(15,21.4),(11.4,19.4),(7,21.6),(5.6,17.6),(2.8,16),(4.8,11),rad=2.6,blot=.6,blotc=d,lines=.34 if fur else .05,ang=70)
    if fur:
        r=np.random.RandomState(4)
        for i in range(46): x,y=r.uniform(5,19),r.uniform(5,19);A.glow(mixc(c,WHITE,.3) if i%3==0 else d,(x,y,.18),(x+.5,y+1.8,.1),k=.65,blur=.1)
    A.g(inner,(21,18),(17,18.6),(15,21.4),(14.4,16.6),(18,14.6),rad=1.2,blot=.4,blotc=dk(inner,.6))
def hide(A): pelt(A,(122,84,54),(58,36,26),(190,150,120))
def silk(A):
    A.t((196,194,206),(9,15,4.6),(12,12,5.4),(15.4,8.8,4.4),rad=4,blot=.3,blotc=(120,116,140))
    r=np.random.RandomState(2)
    for i in range(20): o=i*.62-6;w=3.8+r.rand()*1.6;m=(12+o*.45,12-o*.45);A.t(mixc((236,236,246),(150,146,170),r.rand()),(m[0]-w*.75,m[1]-w*.75,.28),(m[0]+r.uniform(-.8,.8)+1,m[1]-1,.3),(m[0]+w*.75,m[1]+w*.75,.28),rad=.3,drop=.5)
    for q in (((6,18,.3),(4,20,.25),(5.6,22,.2)),((18,6,.3),(20.6,4.6,.25),(20,2,.2)),((14,17,.3),(17,19,.25),(20,18.4,.2))): A.t((226,226,240),*q,rad=.3,drop=.2)
def iron(A):
    A.g(IRON,(3.4,13),(8,8),(13,10.6),(15.4,16.4),(9,19.4),(4.4,17.6),rad=1.4,blot=.8,blotc=RUST,grit=.3);A.g(dk(IRON,1.15),(9.6,6),(17.6,3.6),(20.6,8.6),(16,12.6),(11.4,11),rad=1.3,blot=.6,blotc=RUST,grit=.3)
    A.g(BLK,(13.6,6.6),(16,6),(16.4,8.2),(14.4,8.8),rad=.3,drop=0);A.t(dk(IRON,.95),(13,21,1),(17,16.6,.9),(20.6,13.4,.7),rad=.8,blot=.7,blotc=RUST);A.t(IRON,(11.8,20,1),(14.2,22,1),rad=.8,blot=.5,blotc=RUST);A.hl((10.4,6.6,.25),(17,4.4,.25),k=.7);A.hl((4.4,13,.2),(8,9,.25),k=.5);nick(A,5,12,5,5,19,18,(44,34,36),1.8,None,.5);etch(A,IRON,(6,16.8),(9,17.6),(13,15.4));studs(A,(120,84,64),(7.4,12.4),(18.4,7.6),r=.3)
def steel(A):
    A.g(STEEL,(4,8.6),(12,3.8),(20.4,7),(19,12),(20.6,16.6),(14,18),(11.6,21),(6.4,17.4),rad=2.4,lines=.1,ang=20,blot=.4,blotc=STEELD);A.g(dk(STEEL,.7),(6,11),(12.6,7),(18.6,9.4),(17.6,12),(12,9.8),(7,13.4),rad=.6,drop=.2)
    for q in ((6.4,9.6),(12,5.6),(18.4,7.8)): A.t(GOLD,(*q,.9),rad=.6)
    A.hl((5,8.8,.3),(12,4.6,.35),(19.6,7.2,.3),k=.95);A.hl((9,15,.4),(15.6,13.4,.5),k=.55,blur=.4);A.glow(STEELD,(10,19,.3),(13,15.6,.3),(12.4,12.4,.2),k=.9,blur=.1);etch(A,STEEL,(5.4,10.4),(12,6.6),(19.2,9));nick(A,6,10,7,12,18,18,STEELD,1.8,.4,.6)
def magic(A,c=(128,66,214),l=(232,200,255)):
    facets(A,c,[(.75,((12,1.6),(17.4,8),(15.6,20.6),(12.4,22.4))),(1.1,((12,1.6),(7.4,8.4),(8.6,20),(12.4,22.4))),(1.5,((12,1.6),(14,8.6),(12.4,22.4),(10.6,9)))])
    facets(A,c,[(.7,((17.6,11.6),(21,15.4),(19,21.4),(16,20.6))),(1.2,((17.6,11.6),(16,20.6),(14.6,16))),(.9,((5.4,12.6),(8,16),(8,21.4),(4,20.6)))])
    A.glow(l,(12.2,11,.6),(12.4,18,.5),k=.7,blur=.7);A.hl((11.8,3,.2),(9.4,8.6,.25),(9.6,15,.2),k=.9);A.hl((17.4,12.6,.2),(16,17,.2),k=.7)
    for q in (((14,8.6),(17.4,8)),((14,8.6),(12,1.8)),((9.4,15),(11.4,18.6),(12.4,22)),((14.6,13),(16.4,14.6)),((5.6,13),(6.4,20.4)),((18.4,13),(18,20))): fine(A,l,*q,r=.11,k=.75)
    for x,y in ((11,6),(13.4,16.6),(6.4,17),(18.6,16.4)): A.hl((x,y,.16),k=1,blur=.04)
def drop_(A,c,l,cut=1.):   # しずく・霊
    A.t(c,(13.6,2.2,.5),(12.4,6.4,1.8),(11.6,11,4.2),(12,15.6,5.4),rad=4.4,grit=.02);A.glow(l,(12,15.4,2.6),k=.85,blur=1.4);A.glow(dk(c,.5),(8,18.6,.8),(12,20.6,.7),(16,18.6,.8),k=.6,blur=.7);A.hl((9.4,12.4,.7),(9,15,.6),k=.95,blur=.3);A.hl((14.8,18.2,.5),k=.7);[A.hl((x,y,.2),k=.9,blur=.05) for x,y in ((13.6,11.4),(10.6,18.6),(14.6,14),(13,5.4))]
def spirit(A):
    drop_(A,(70,176,166),(226,255,246))
    for u in (10.2,13.8): A.glow((20,70,74),(u,14.8,.8),(u,15.8,.7),k=.9,blur=.3)
    A.glow((20,70,74),(12,18.2,.6),k=.85,blur=.3)
def rock(A,c,d,crack,hot):
    A.g(c,(4,13.6),(7.6,6.6),(13.6,4),(19.6,8),(20.8,15),(15.6,20.4),(7.4,20),rad=3.2,blot=.6,blotc=d,grit=.35);A.g(dk(c,1.25),(7.6,6.6),(13.6,4),(15,8.4),(9.6,10.6),rad=.8,drop=.1,grit=.3);A.g(dk(c,.7),(20.8,15),(15.6,20.4),(14.6,14.6),(18.6,11.6),rad=.8,drop=.1,grit=.3)
    for q in crack: A.glow(hot[0],*[(x,y,1) for x,y in q],k=.9,blur=.6);A.glow(hot[1],*[(x,y,.4) for x,y in q],k=1,blur=.2)
    r=np.random.RandomState(8)
    for i in range(7): x,y=r.uniform(6.4,18),r.uniform(7,18.4);fine(A,hot[0],(x,y),(x+r.uniform(-1.2,1.2),y+r.uniform(.3,1.4)),r=.1,k=.8)
    nick(A,9,9,7,6,18,18,d,1.6,None,.7)
def ember(A): rock(A,(74,52,50),(32,22,28),[((6,12),(10,13),(12,10.6),(15.4,12)),((12,10.8),(12.6,6.4)),((10,13),(11,17.8)),((15.4,12),(16.4,16.6))],((255,96,20),(255,226,120)))
def scale_(A,c,l,n=1,dx=0,dy=0,k=1.):
    q=lambda x,y:(12+dx+(x-12)*k,12+dy+(y-12)*k);A.g(c,q(7,3.6),q(12,2),q(17,3.6),q(20.4,9),q(18,16.4),q(12,22.4),q(6,16.4),q(3.6,9),rad=3*k,blot=.4,blotc=dk(c,.45))
    for i in range(4): t=.86-i*.19;A.glow(dk(c,.42),*[(*q(12+8*t*sn(a),7+13.6*t*cs(a)),.32) for a in np.linspace(-1.35,1.35,9)],k=.75,blur=.2)
    A.glow(l,(*q(12,4),.6),(*q(12,18),.4),k=.6,blur=.4);A.hl((*q(6.4,6.6),.5),(*q(6,11.6),.4),k=.75,blur=.25)
    for a in np.linspace(-1.1,1.1,9): fine(A,dk(c,.5),q(12+2.4*sn(a),7+4*cs(a)),q(12+7.4*sn(a),7+12.4*cs(a)),r=.1,k=.4)
def scale(A): scale_(A,(44,120,96),(150,240,200))
# ---------------------------------------------------------------- 第2ワールド
def shell(A):
    c=(216,168,132)
    A.g(c,(12,20.6),(4.4,13.4),(3.2,8.6),(6.4,4.6),(12,3),(17.6,4.6),(20.8,8.6),(19.6,13.4),rad=3.4,blot=.4,blotc=(150,84,66))
    for i in range(7): a=-1.02+i*.34;A.glow((120,64,54),(12+sn(a)*2,19,.2),(12+sn(a)*9.6,19-cs(a)*14.4,.5),k=.7,blur=.25);A.hl((12+sn(a+.13)*3,18,.15),(12+sn(a+.13)*9,19-cs(a+.13)*13.4,.35),k=.4)
    A.g(c,(8,19),(16,19),(15,22),(9,22),rad=1);A.glow((244,214,196),*[(12+sn(a)*8.6,19-cs(a)*12.6,.4) for a in np.linspace(-1,1,9)],k=.5,blur=.3)
def seaweed(A,c=(52,112,62),d=(22,54,40)):
    for i,(x,h,b) in enumerate(((7,16,-2.6),(16.6,17,2.4),(10,19,-.6),(13.4,18,1.4))):
        A.t(dk(c,.8+.13*i),(12,22,1.1),(x,22-h*.35,1.8),(x+b*.6-1,22-h*.68,1.6),(x+b*1.2+.6,22-h,.4),rad=1.2,blot=.5,blotc=d);A.glow(mixc(c,(210,240,150),.5),(12,21,.2),(x,22-h*.35,.25),(x+b*.6-1,22-h*.68,.2),k=.7,blur=.15)
    for q in ((8,12,1.1),(15.6,10,1.2),(11.4,7.6,1)): A.t((116,138,60),q,rad=.9);A.hl((q[0]-.4,q[1]-.4,.3),k=.8)
def crabshell(A,c=(168,66,40)):
    A.g(c,(3,12),(4.4,7.6),(9,4.6),(15,4.6),(19.6,7.6),(21,12),(18,17.4),(12,19.6),(6,17.4),rad=4,blot=.55,blotc=(86,26,28),grit=.2)
    for s in (-1,1):
        for x,y in ((9,12),(8,7.6),(5,4.6)): A.t(dk(c,1.1),(12+s*x,y,1.2),(12+s*(x+1.4),y-2,.3),rad=.7)
    for x,y in ((8,9),(16,9),(12,8),(10,13),(14,13),(12,16.4),(6.6,12.6),(17.4,12.6)): A.t((214,120,76),(x,y,.8),rad=.7,drop=.3)
    A.glow((70,18,24),(8,11.4,.3),(12,10.6,.35),(16,11.4,.3),k=.8);A.hl((6.6,7.8,.5),(10,6,.5),k=.6,blur=.3)
def jelly(A):
    A.g((70,130,196),(3.6,18),(5.4,11.6),(9,7.6),(12.6,6),(17,8.4),(19.6,13),(20.8,18.4),(16,20.4),(8,20.4),rad=4.4,grit=.02);A.glow((190,232,255),(11,13,2.6),(14,15,2),k=.6,blur=1.4);A.glow((30,60,130),(6,18.6,.9),(12,19.6,.8),(18.6,18.2,.9),k=.7,blur=.6);A.hl((8.4,10.4,.9),(10.6,8.4,.7),k=.95,blur=.25);A.hl((16.6,16.6,.6),k=.7);A.glow((150,120,220),(13,12,.8),k=.6,blur=.5)
def coral(A,c=(196,60,72)):
    B=[((12,22,2),(12,16,1.8),(11.4,11,1.5)),((11.8,15,1.5),(7,12.4,1.3),(5.4,7.6,1)),((11.6,11.6,1.4),(14.6,7.6,1.2),(14,2.8,.9)),((12.2,17,1.4),(17,14,1.3),(19.4,9,1)),((6.6,11.4,1),(3.4,10.4,.9)),((13.8,8.6,1.1),(17.6,5.4,.8)),((11.2,11.6,1.2),(9,6.4,1),(9.4,3,.8)),((17.6,13.2,1),(21,13.4,.8))]
    for q in B: A.t(c,*q,rad=1.3,blot=.4,blotc=(110,24,48),grit=.3)
    for q in B: A.glow((255,206,196),(*q[-1][:2],.6),k=.8,blur=.3)
def coin(A,c=GOLD,d=GOLDD,l=GOLDL,skull=True):
    A.t(c,(12,12,9),rad=1.6,blot=.35,blotc=d,grit=.12);A.glow(d,*[(12+7.2*sn(a),12+7.2*cs(a),.35) for a in np.linspace(0,6.3,24)],k=.9,blur=.2);A.hl(*[(12+8.4*sn(a),12+8.4*cs(a),.3) for a in np.linspace(3,5.2,10)],c=l,k=.95)
    if skull:
        A.t(mixc(c,l,.3),(12,10.4,3.4),rad=1.2,drop=.6);A.g(mixc(c,l,.2),(10,12),(14,12),(13.6,16),(10.4,16),rad=.8,drop=.4)
        for x in (10.6,13.4): A.glow(dk(d,.5),(x,10.8,.9),k=1,blur=.2)
        A.glow(dk(d,.5),(12,13,.4),k=.9,blur=.1)
        for x in (11.2,12.8): A.glow(d,(x,14.4,.2),(x,16,.2),k=.9,blur=.1)
def doubloon(A): coin(A)
def pearl_(A,c,x,y,r,tint=(230,170,200)):
    A.t(c,(x,y,r),rad=r*.95,grit=.0,blot=0);A.glow(tint,(x+r*.3,y+r*.35,r*.35),k=.4,blur=1);A.glow((110,120,170),*[(x+r*.82*sn(a),y+r*.82*cs(a),r*.1) for a in np.linspace(-.9,1.2,8)],k=.6,blur=.5);A.hl((x-r*.36,y-r*.4,r*.2),k=1,blur=.3)
def pearl(A):
    A.g((120,104,110),(2.6,15),(6,19.6),(12,21.6),(18,19.6),(21.4,15),(17,16.6),(12,17.4),(7,16.6),rad=1.6,blot=.6,blotc=(60,50,66),grit=.3);A.glow((210,190,230),(5,16.6,.4),(12,18.8,.4),(19,16.6,.4),k=.7);pearl_(A,(224,220,226),12,11.4,6.4)
def mermaid(A):
    scale_(A,(30,128,142),(200,255,240),dx=-4.6,dy=2.4,k=.62);scale_(A,(46,110,170),(210,230,255),dx=4.6,dy=2.4,k=.62);scale_(A,(40,160,150),(255,220,250),dy=-1.6,k=.7)
def deeplight(A):
    A.t((52,58,84),(20,21,1.4),(18.6,14,1),(15.6,8.6,.9),(11.6,7.4,.9),rad=.9,blot=.4,blotc=(24,26,44));A.t((228,190,70),(9.4,12.4,5.2),rad=4.6,grit=0);A.glow((255,252,214),(9,12.6,2.6),k=1,blur=1.2);A.glow((130,84,20),*[(9.4+4.4*sn(a),12.4+4.4*cs(a),.5) for a in np.linspace(-1.2,1.4,8)],k=.6,blur=.6);A.hl((7.4,10,.7),k=1)
    for q in ((6,17.4,5,21),(9.6,18,9.8,22.4),(13,17,14.4,20.6)): A.t((190,150,70),(q[0],q[1],.5),(q[2],q[3],.2),rad=.4,drop=.2)
def seaking(A):
    pearl_(A,(44,96,200),12,10.6,7.6,(90,220,255));A.glow((170,230,255),(9.6,13.6,.5),(12.6,11.6,.7),(15.4,13,.5),k=.7,blur=.5)
    A.t(GOLD,(5,17,1),(8.4,20,1.3),(12,21,1.5),(15.6,20,1.3),(19,17,1),rad=1,blot=.4,blotc=GOLDD)
    for s in (-1,1): A.t(GOLD,(12+s*7,17,1),(12+s*8.6,12.4,.8),(12+s*7,8.6,.3),rad=.8,blot=.4,blotc=GOLDD)
    A.t(GOLD,(12,21,1.2),(12,17.6,.9),(12,15.4,.3),rad=.8)
def abyssiron(A):      # 深海の黒鉄：貝のついた黒い鉄のかたまり。割れ目が青く光る
    rock(A,(50,56,74),(18,22,38),[((7,13),(10.6,11.4),(13,13.6),(17.4,11)),((13,13.6),(13.6,18))],((30,120,220),(150,230,255)))
    for x,y,r in ((7.4,17,1.5),(17.6,16.4,1.3),(16.6,6.8,1.1)): A.t((168,160,150),(x,y,r),rad=r*.9,drop=.5);A.glow((60,54,64),(x,y,r*.4),k=.9,blur=.15)
    A.hl((8,7.4,.3),(13,5,.3),k=.8)
# ---------------------------------------------------------------- 第3ワールド
def glowstone(A):      # 光苔の石：割れた面から青緑の光、上にこけ
    A.g((92,92,88),(3.6,17),(5.4,10),(10,5.6),(16.6,6.4),(20.6,12),(19.6,18.6),(12.6,21.4),(6,20.6),rad=3,blot=.5,blotc=(48,48,54),grit=.35)
    A.g((40,190,150),(9,12.4),(13.4,9.8),(17.6,12.6),(16.8,17.4),(11.6,18.8),(8.6,16.4),rad=1.2,drop=.1,grit=.05);A.glow((210,255,230),(13,14.4,2),k=.9,blur=1.1);A.hl((10.6,12.6,.3),(13.4,10.8,.3),k=.9)
    for x,y,r in ((6.4,9.4,1.6),(9.4,6.4,1.7),(13,5.4,1.5),(17,7.2,1.4)): A.t((96,150,60),(x,y,r),rad=r*.9,blot=.4,blotc=(44,84,40));A.hl((x-.4,y-.6,.25),c=(210,255,150),k=.8)
def toadskin(A,c=(88,116,52)):
    pelt(A,c,(40,54,34),(178,168,120),False);r=np.random.RandomState(9)
    for x,y in ((8,8),(13,9),(17,7),(7,14),(11.6,14),(16.4,12.6),(10,18),(14.6,17)): R=r.uniform(.9,1.6);A.t(mixc(c,(190,180,90),.4),(x,y,R),rad=R*.9,drop=.6);A.hl((x-.4,y-.5,.3),k=.8)
def venom(A):
    for dx,dy,k in ((4.4,-1,.8),(-3,0,1.)):
        A.t(dk((220,206,172),k),(10+dx,5+dy,2.6),(11+dx,10+dy,2.1),(12.6+dx,15+dy,1.4),(12+dx,20+dy,.4),rad=2,blot=.4,blotc=BONED,lines=.1);A.t(dk((130,60,90),k),(8.4+dx,4+dy,1.6),(11.8+dx,4+dy,1.6),rad=1.2)
    A.glow((140,60,190),(9.4,14,.8),(9.2,18.6,.7),k=.8,blur=.4);A.t((150,70,205),(9,21,1.5),rad=1.1);A.hl((8.6,20.6,.4),k=1)
def spore(A):
    for x,y,r,h in ((16.6,12,3.6,8),(7,14,3,7),(11.6,8.4,5,13)):
        A.t((206,192,176),(x,y+h,1.1),(x-.3,y+1,1.2),rad=1.1,blot=.3,blotc=(120,96,96));A.g((132,74,140),(x-r,y+1.4),(x-r*.8,y-r*.5),(x,y-r*.95),(x+r*.8,y-r*.5),(x+r,y+1.4),(x,y+2.2),rad=r*.55,blot=.45,blotc=(70,34,84))
        for a,b in ((-.45,-.1),(.1,-.45),(.5,.05)): A.t((230,206,226),(x+a*r,y+b*r,.13*r+.1),rad=.4,drop=.2)
    for x,y in ((4,5),(19,4.4),(20.6,8),(3.4,9)): A.t((224,176,240),(x,y,.45),rad=.4,drop=0)
def thorn(A,c=(92,104,52)):
    A.t(c,(3,18,1.4),(8,15.6,1.5),(13,10,1.4),(20.6,6,1),rad=1.3,blot=.55,blotc=(62,42,34),lines=.15,ang=140)
    for x,y,a,l in ((5.6,17,-2.4,4.6),(8.6,15,.7,5),(11,12.4,-2.7,5),(14,9.6,.5,4.8),(16.6,7.8,-2.5,4.2),(19,6.8,.4,3.4)): A.t((148,92,66),(x,y,1.1),(x+sn(a)*l*.5,y+cs(a)*l*.5,.7),(x+sn(a+.3)*l,y+cs(a+.3)*l,.15),rad=.8,blot=.3,blotc=(80,30,30));A.hl((x+sn(a+.3)*l*.8,y+cs(a+.3)*l*.8,.25),k=.7)
def amber(A):
    A.g((206,112,22),(4,14),(6,8),(11,4),(17,5.4),(20.4,11),(18.6,17.6),(12.6,20.6),(6.6,18.8),rad=4.2,grit=.03);A.glow((255,206,96),(13.6,14.6,3),k=.75,blur=1.6);A.glow((110,40,10),(6,16,.9),(10,19.4,.8),(17,17.8,.8),k=.6,blur=.7)
    A.glow((60,24,8),(11.4,13,.55),(13.6,11.8,.45),k=.9,blur=.12);A.glow((60,24,8),(14.6,11.2,.4),k=.9,blur=.1)
    for a,b in ((-1.4,-1.8),(.4,-2),(-.2,1.9),(1.6,1.6)): A.glow((60,24,8),(12.6,12.3,.16),(12.6+a,12.3+b,.1),k=.8,blur=.08)
    A.hl((7.6,9,.7),(10.4,6.4,.6),k=.95,blur=.25)
def beetle(A,c=(30,84,70)):
    A.t((36,28,34),(12,5,2.6),rad=2);A.g(c,(12,5.4),(7,6.6),(4.4,11.4),(5.6,17.4),(11.6,22.4),rad=3.4,blot=.4,blotc=(60,30,86));A.g(c,(12,5.4),(17,6.6),(19.6,11.4),(18.4,17.4),(12.4,22.4),rad=3.4,blot=.4,blotc=(60,30,86))
    for s in (-1,1):
        for u in (2,4,6): A.glow((10,34,34),(12+s*u*.6,7,.2),(12+s*u,13,.25),(12+s*u*.5,20.4,.2),k=.8,blur=.15)
        A.glow((120,240,160),(12+s*4.6,9,.6),(12+s*5,13,.6),k=.55,blur=.6)
    A.hl((8,8.4,.5),(7,12,.4),k=.85)
def petal(A,c=(206,72,120)):
    A.g(dk(c,.75),(13,20.6),(17,18.6),(21,12),(19.4,6),(15,5.6),(12,11),rad=2.6,blot=.4,blotc=(120,20,60));A.g(c,(12.6,21.6),(6,19),(3,12.6),(4.6,5.4),(9.6,3),(13.6,8),(14.4,15),rad=3,blot=.4,blotc=(130,24,70))
    for x,y in ((5,7),(8.6,5),(11.4,8),(5,12)): A.glow((255,196,214),(12.4,20,.2),((12.4+x)/2+.6,(20+y)/2,.22),(x,y,.15),k=.6,blur=.2)
    A.glow((90,10,30),(12,20,1.4),k=.7,blur=.7);A.hl((5,8,.4),(8,4.6,.4),k=.7);A.t((190,220,240),(9,11,.9),rad=.8,drop=.3);A.hl((8.8,10.7,.3),k=1)
def mist(A):
    drop_(A,(140,136,190),(236,236,255))
    for r,a0 in ((5,0),(3,2.4)): A.glow((250,250,255),*[(12+r*(.3+a*.22)*cs(a+a0),14.6+r*(.3+a*.22)*sn(a+a0),.4) for a in np.linspace(0,3.2,10)],k=.6,blur=.35)
def leaf(A,c=(86,156,52)):
    A.g(c,(19.6,3.6),(20,11),(16,17.6),(8.6,19.6),(5,15.4),(6.6,8.6),(12.4,4.6),rad=2,blot=.35,blotc=(36,84,40));A.t(dk(c,.8),(3,22,.7),(7,17.6,.6),(12.4,11.4,.5),(18.6,4.8,.25),rad=.5)
    for t in (.2,.4,.6,.78):
        x,y=6+t*13,18.6-t*14
        for dx,dy in ((4.8,1),(-1.4,-4.6)): A.glow((226,255,160),(x,y,.28),(x+dx*(1.1-t*.5),y+dy*(1.1-t*.5),.12),k=.85,blur=.2)
    A.glow((236,255,190),(6.6,18,.35),(18.6,5,.25),k=.9,blur=.25)
def heartwood(A):
    A.g((104,62,42),(4,9),(9,4.6),(19.6,8.6),(20.6,14.6),(15,21),(5,16),rad=2,lines=.25,ang=25,blot=.5,blotc=(46,24,22));A.g((170,112,72),(4,9),(9,4.6),(12.6,10),(11.6,16.4),(5,16),rad=1.2,blot=.3,blotc=(110,60,40))
    for r in (3.6,2.4,1.2): A.glow((90,40,28),*[(8.4+r*.9*sn(a),10.8+r*1.25*cs(a),.22) for a in np.linspace(0,6.3,16)],k=.8,blur=.15)
    for q in (((12.6,10.6),(15.4,12),(18.6,11.4)),((12,14.6),(14.6,15.8),(16.4,18.4))): A.glow((255,70,40),*[(x,y,.8) for x,y in q],k=.9,blur=.5);A.glow((255,220,150),*[(x,y,.3) for x,y in q],k=1,blur=.15)
    A.glow((255,96,60),(8.4,10.8,.9),k=.95,blur=.6)
# ---------------------------------------------------------------- 錬成素材
def ingot_(A,c,l,seal=None):
    for dx,dy,k in ((-2.4,4.6,.72),(1.8,-1.6,1.)):
        q=lambda x,y:(x+dx,y+dy);A.g(dk(c,.62*k),q(3.4,13.4),q(17,13.4),q(19.4,17.6),q(1.4,17.6),rad=.8,grit=.15);A.g(dk(c,.8*k),q(17,13.4),q(20.4,8.4),q(22.4,12),q(19.4,17.6),rad=.8,grit=.15);A.g(dk(c,1.12*k),q(3.4,13.4),q(7,8.4),q(20.4,8.4),q(17,13.4),rad=.9,grit=.12,lines=.06,ang=0);A.hl((*q(4,13.1),.25),(*q(7.2,8.8),.25),(*q(20,8.8),.25),c=l,k=.8*k)
    etch(A,dk(c,1.1),(8.6,11.4),(18.4,11.4),(19.6,9.4),(9.8,9.4),(8.6,11.4)) if not seal else None;nick(A,7,8,4,14.6,18,20,dk(c,.3),1.8,0,.5)
    if seal: A.glow(seal,(12,9.4,.9),(15.6,9.4,.9),k=.75,blur=.4)
def hardbone(A):
    for y,k in ((7,.85),(12.4,1),(17.4,.9)): A.t(dk(BONE,k),(4.4,y+1.4,2.2),(12,y,1.9),(19.6,y-1.2,2.2),rad=1.8,blot=.4,blotc=BONED,lines=.08)
    for x in (8,15.6): A.t(CORD,(x,4,.9),(x+.8,12,1),(x,20.6,.9),rad=.7,lines=.4,ang=0,blot=.4,blotc=LEAD)
def roll_(A,c,d,band):
    A.t(c,(6,14.6,5),(15,11,5),rad=4.4,blot=.5,blotc=d,grit=.2);A.t(dk(c,.7),(16.6,10.4,5),rad=1.4,drop=.3);A.glow(d,*[(16.8+a*.62*cs(a),10.4+a*.7*sn(a),.35) for a in np.linspace(.6,6.8,24)],k=.95,blur=.15);A.t(band,(8,8.8,.8),(9.6,13,.9),(9.4,18.8,.8),rad=.7,blot=.3,blotc=LEAD);A.t(band,(9.4,18,.5),(12,20.6,.5),(11,22,.3),rad=.4);A.hl((5,11,.4),(12,8,.4),k=.35)
def crystal(A): magic(A,(150,84,232),(246,224,255));A.glow((255,255,255),(12.2,12,1),k=.9,blur=.8);A.t((90,72,84),(4,21,1.4),(12,22,1.6),(20,21.4,1.3),rad=1.2,grit=.3)
def core(A):
    scale_(A,(38,104,86),(120,220,180));A.t(BLK,(12,11.6,5.4),rad=.6,drop=0);A.t((226,84,20),(12,11.6,4.8),rad=3.6,grit=.05);A.glow((255,236,150),(12,12,2.2),k=1,blur=1);A.glow((120,20,10),(9,9,.4),(12,11,.4),(15.6,9.6,.4),k=.8,blur=.2)
    for a in range(6): A.t((52,140,112),(12+6.4*sn(a*1.047),11.6+6.4*cs(a*1.047),1.4),(12+4.6*sn(a*1.047),11.6+4.6*cs(a*1.047),.4),rad=.9)
def pouch(A,c=(232,216,206)):
    A.t(LEA,(12,15.4,6.4),(12,10,3.4),rad=5,blot=.55,blotc=LEAD,grit=.2);A.g(LEA,(8,3.4),(12,5),(16.4,3),(15,8),(9,8),rad=1.2,blot=.4,blotc=LEAD);A.t(CORD,(8.6,8.4,.8),(12,9,.8),(15.4,8.4,.8),rad=.6);A.t(CORD,(14.6,8.6,.5),(17.6,11.4,.5),(17,14,.3),rad=.4)
    A.t(c,(4.6,20.6,1.2),(8,21.6,1.5),(12,21.4,.9),rad=.8,grit=.5);A.t(c,(12,4.8,1.7),rad=1,grit=.5);A.hl((8.4,13,.7),k=.35,blur=.5)
def cloth(A,c=(44,124,150),d=(16,54,86)):
    for y,k in ((17,.75),(13.4,.88),(9.6,1.05)): A.g(dk(c,k),(3,y-1.6),(14,y-4.4),(21.4,y-.6),(21,y+3),(10.4,y+5),(3.4,y+2),rad=1.8,blot=.4,blotc=d,lines=.12,ang=15)
    A.glow((214,232,236),(3.6,11.2,.3),(10.4,14,.3),(21,12,.3),k=.8,blur=.15);A.glow((170,230,240),(8,8.6,.3),(13,7,.3),(17,9,.3),k=.7,blur=.3);pearl_(A,(224,220,226),10.6,13.6,1.5)
def shellplate(A): crabshell(A,(176,92,60));[A.t(STEEL,(x,y,1),rad=.7) for x,y in ((5.4,9.6),(18.6,9.6),(8,17),(16,17))];A.t(STEEL,(4,12.4,.9),(12,14.4,1),(20,12.4,.9),rad=.8)
def moonpearl(A): pearl_(A,(214,216,236),12,12,8.8,(140,160,240));A.glow((250,250,255),*[(12.6+5.4*sn(a),12+5.4*cs(a),.9*sn((a-3.4)/2.6*3.14)+.2) for a in np.linspace(3.4,6,12)],k=.9,blur=.4)
def heart_(A,c,d,glow,vein):
    A.g(c,(12,22.4),(5,15.6),(3,9.6),(5,5),(9,3.6),(12,6),(15,3.6),(19,5),(21,9.6),(19,15.6),rad=4,blot=.45,blotc=d);A.t(dk(c,.85),(10.6,5,1.3),(10,1.6,1),rad=1);A.t(dk(c,.85),(14,5,1.1),(15.6,2,.9),rad=1)
    for q in (((12,7),(10,11),(11,16)),((12,8),(15,12),(13.6,17)),((10,11),(6.6,12)),((15,12),(18,11))): A.glow(vein,*[(x,y,.35) for x,y in q],k=.85,blur=.25)
    A.glow(glow,(12,11.6,1.9),k=1,blur=1);A.hl((6.4,7,.6),(8,5.6,.5),k=.85)
def bottle(A,c,l):
    A.t((120,140,150),(12,15,6.6),rad=2,grit=0);A.t((130,150,160),(12,9,2.2),(12,5.4,2.1),rad=1.4,grit=0);A.t(c,(12,15.8,5.4),rad=4.4,grit=.03);A.glow(l,(12.8,17,2),k=.7,blur=1.2);A.t(l,(8,13.4,.4),(12,14,.4),(16,13.4,.4),rad=.3,drop=0);A.t(WOOD,(12,4.6,1.7),(12,2.4,1.9),rad=1.1,blot=.4,blotc=LEAD);A.t(CORD,(9.8,7.6,.6),(14.2,7.6,.6),rad=.5);A.hl((7.6,12.4,.7),(7.2,16,.6),k=.95,blur=.2);A.hl((16.4,18.4,.4),k=.6)
def spool(A):
    A.t(dk(WOOD,.9),(6,19.6,1.6),(18,19.6,1.6),rad=1.4,blot=.4,blotc=LEAD);A.t((72,108,56),(12,16,4.4),(12,8,4.4),rad=3.6,blot=.3,blotc=(34,54,34))
    for i in range(8): y=5.4+i*1.6;A.t(mixc((96,140,66),(170,180,96),(i%3)*.3),(7.4,y+.9,.55),(12,y+1.5,.6),(16.6,y+.2,.55),rad=.5,drop=.6)
    A.t(WOOD,(6,4,1.6),(18,4,1.6),rad=1.4,blot=.4,blotc=LEAD);A.t((150,170,86),(16.4,14,.4),(20,16,.4),(20.4,21,.3),rad=.4)
    for q in ((9,9,8,7.4),(14.6,12,16.2,10.6),(10,14,8.6,15.4)): A.t((150,90,64),(q[0],q[1],.6),(q[2],q[3],.15),rad=.5)
def gold(A):       # 持ち物のお金：重なった金貨
    for x,y,c,d,l in ((8,17.6,(176,176,186),(84,84,100),WHITE),(15.4,17.4,GOLD,GOLDD,GOLDL),(12,13.4,GOLD,GOLDD,GOLDL)):
        A.g(dk(c,.6),(x-6,y),(x+6,y),(x+5.6,y+2.4),(x,y+4.4),(x-5.6,y+2.4),rad=.8,lines=.3,ang=90);A.g(c,*[(x+6*sn(a),y+3*cs(a)) for a in np.linspace(0,6.28,20)],rad=1,blot=.3,blotc=d);A.glow(d,*[(x+4.2*sn(a),y+2*cs(a),.25) for a in np.linspace(0,6.28,16)],k=.8,blur=.15);A.hl(*[(x+5.4*sn(a),y+2.6*cs(a),.25) for a in np.linspace(3,5,8)],c=l,k=.9)
    B=I();coin(B);m=np.asarray(Image.fromarray(np.dstack([B.rgb.clip(0,255),B.a*255]).astype('uint8'),'RGBA').resize((88,88),Image.LANCZOS),'f');z=(slice(8,96),slice(80,168));k=m[...,3:]/255;A.rgb[z]=A.rgb[z]*(1-k)+m[...,:3]*k;A.a[z]=np.maximum(A.a[z],k[...,0])
ARROW=dict(bone=((232,216,172),(150,108,64),(96,66,42)),iron=(STEEL,(206,200,190),(150,48,44)),silk=((84,88,112),(226,226,240),(104,84,150)))      # 矢の種類：[矢じり, 羽の右, 羽の左]
def shaft(A,a,b,kind,k=1.):      # 矢1本：a＝羽のはし、b＝先
    d=np.hypot(b[0]-a[0],b[1]-a[1]);u=((b[0]-a[0])/d,(b[1]-a[1])/d);v=(-u[1],u[0]);P_=lambda t,o:(a[0]+u[0]*t+v[0]*o,a[1]+u[1]*t+v[1]*o)
    A.t(dk((150,106,64),k),P_(0,0)+(.62,),P_(d-3,0)+(.58,),rad=.6,blot=.3,blotc=LEAD)
    for o,c in ((1,ARROW[kind][1]),(-1,ARROW[kind][2])): A.g(dk(c,k),P_(.3,.3*o),P_(-.5,2.3*o),P_(4.4,2.2*o),P_(6.4,.4*o),rad=.5,drop=.3,lines=.3,ang=45)
    A.t(CORD,P_(6.6,0)+(.8,),P_(7.3,0)+(.8,),rad=.5,drop=.2);A.t(CORD,P_(d-4.4,0)+(.8,),P_(d-3.6,0)+(.8,),rad=.5,drop=.2)
    A.g(dk(ARROW[kind][0],k),P_(d,0),P_(d-3.2,1.9),P_(d-4.3,1.7),P_(d-3.5,0),P_(d-4.3,-1.7),P_(d-3.2,-1.9),rad=.5,drop=.3);fine(A,WHITE,P_(d-.3,0),P_(d-3.3,0),r=.2,k=.9)
    if kind=='silk':      # 矢じりの下に まいた糸と、たれた はし
        A.t((214,214,228),P_(d-8.2,0)+(.95,),P_(d-6,0)+(1.1,),rad=.9,drop=.3)
        for t in (8.2,7.3,6.4): fine(A,(120,116,146),P_(d-t,-1.3),P_(d-t+.5,1.3),r=.15,k=.8)
        A.t((226,226,240),P_(d-8,.8)+(.3,),P_(d-9.4,2)+(.25,),P_(d-11,1.8)+(.15,),rad=.3,drop=.2)
def arrow(A,kind): shaft(A,(3.6,20.4),(21.6,2.4),kind)
def arrows(A,kind):
    shaft(A,(8.2,21.4),(21.8,6.6),kind,.8);shaft(A,(2.6,15.8),(17.2,2.2),kind,.8);shaft(A,(3.6,20.4),(21.4,2.6),kind)
    A.t(LEA,(8.4,11.8,1),(12.4,15.8,1),rad=.9,blot=.4,blotc=LEAD);A.hl((9,11.8,.25),(12,14.6,.25),k=.5)
RAW=dict(bone=bone,fang=fang,hide=hide,silk=silk,iron=iron,steel=steel,magic=magic,spirit=spirit,ember=ember,scale=scale,shell=shell,seaweed=seaweed,crabshell=crabshell,jelly=jelly,coral=coral,doubloon=doubloon,pearl=pearl,mermaid=mermaid,deeplight=deeplight,seaking=seaking,abyssiron=abyssiron,toadskin=toadskin,venom=venom,spore=spore,thorn=thorn,amber=amber,beetle=beetle,petal=petal,mist=mist,leaf=leaf,heartwood=heartwood,glowstone=glowstone,**{"arrow_"+k:(lambda A,k=k:arrow(A,k)) for k in ARROW})
MADE=dict(hardbone=hardbone,leather=lambda A:roll_(A,LEA,LEAD,CORD),ingot=lambda A:ingot_(A,(118,120,130),WHITE),alloy=lambda A:ingot_(A,(150,166,196),WHITE,GOLD),crystal=crystal,dragoncore=core,shellpowder=pouch,seacloth=cloth,shellplate=shellplate,coralsteel=lambda A:ingot_(A,(190,84,92),(255,214,206)),goldbar=lambda A:ingot_(A,GOLD,GOLDL),moonpearl=moonpearl,seaheart=lambda A:heart_(A,(38,96,150),(18,40,90),(220,250,255),(130,230,255)),venomleather=lambda A:roll_(A,(92,112,52),(40,46,30),(150,96,190)),sporemed=lambda A:bottle(A,(150,96,176),(236,206,250)),thornthread=spool,amberorb=lambda A:pearl_(A,(224,128,26),12,12,8.8,(255,230,120)),beetlesteel=lambda A:ingot_(A,(44,104,88),(150,250,190),(120,70,170)),floweroil=lambda A:bottle(A,(206,76,116),(255,214,150)),heartstone=lambda A:heart_(A,(150,62,44),(70,26,26),(255,236,170),(255,170,80)),gold=gold)
ICON={"arrow_"+k:(lambda A,k=k:arrows(A,k)) for k in ARROW}      # 持ち物の絵だけ 別に描く物（落ちているのは1本、持ち物は たば）
SIZE=dict(arrow_bone=.76,arrow_iron=.76,arrow_silk=.76,hide=.78,toadskin=.76,fang=.56,pearl=.52,doubloon=.42,venom=.58,scale=.62,shell=.56,crabshell=.7,jelly=.58,seaking=.72,heartwood=.74,thorn=.72,bone=.68,petal=.56,amber=.56,ember=.6,abyssiron=.6,glowstone=.6)
ROWS=list(RAW)+['coin_gold','coin_silver','coin_copper']
HD=2      # 絵の細かさ。ゲームでは 1/HD の大きさで置く（画面での大きさは 24 と 20 のまま）
def finish(rgb,a,w,h,lift=.72):
    """大きい絵を w×h に縮めて、輪かくの光と影・くっきりを足し、色をしめて、ふちどりする"""
    B=lambda x,r:np.asarray(Image.fromarray(x.clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)),'f')
    q=a.shape[0]/h;e=B(a*255,q*.9)/255;gy,gx=np.gradient(e);rim=np.clip((gx*.6+gy)*q*1.5,-1,1)*a                  # 左上のふちは明るく、右下は暗く
    cl=np.stack([B(rgb[...,i]*a,q*1.3) for i in range(3)],-1)/np.maximum(B(a*255,q*1.3)/255,.05)[...,None]         # 細かい所を くっきり
    rgb=np.clip(rgb+(rgb-cl)*.26,0,255);rgb=np.clip(rgb*(1+np.minimum(rim,0)*.42)[...,None]+(np.maximum(rim,0)*34)[...,None],0,255)
    f=lambda x:np.asarray(Image.fromarray(x.astype('f')).resize((w,h),Image.BOX),'f')
    al=f(a);pm=np.stack([f(rgb[...,c]*a) for c in range(3)],-1);c=pm/np.maximum(al,.01)[...,None];on=al>.42;c=255*(np.clip((c-90)*1.22+94,0,255)/255)**lift;c=np.clip(np.round(c/6)*6,0,255)
    im=np.zeros((h,w,4),'uint8');im[on,:3]=c[on];im[on,3]=255;p=np.pad(on,1);ed=(p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:])&~on;im[ed]=(18,13,20,255);return Image.fromarray(im,'RGBA')
def draw(fn): A=I();fn(A);return A
def icon(A): return finish(A.rgb,A.a,N*HD,N*HD)
FLAT=('hide','toadskin','petal','leaf','silk')      # 平たい物：6・7コマめは 地面にぺたんと寝た絵
def world(A,size,ang,flat=0):
    """20×20（の HD 倍）のコマ。まわしてから縮める（ドットがくずれない）"""
    n=int(round(20*8/size));o=np.zeros((n,n,4),'f');z=(n-N*8)//2;L=np.dstack([A.rgb*A.a[...,None],A.a*255])
    s=max(0,z);d=max(0,-z);m=min(n,N*8);o[s:s+m,s:s+m]=L[d:d+m,d:d+m]
    if ang: o=np.stack([np.asarray(Image.fromarray(o[...,c]).rotate(ang,Image.BILINEAR),'f') for c in range(4)],-1)
    if flat:      # ななめ上から見た形に つぶす
        m=int(n*flat);q=np.zeros_like(o);q[(n-m)//2:(n-m)//2+m]=np.stack([np.asarray(Image.fromarray(o[...,c]).resize((n,m),Image.BOX),'f') for c in range(4)],-1);o=q
    a=np.clip(o[...,3]/255,0,1);return finish(o[...,:3]/np.maximum(a,.01)[...,None],a,20*HD,20*HD)
def coins(c,d,l,big=1.,skull=False):
    out=[]
    for i in range(8):
        im=np.zeros((160,160,4),'f');A=I();coin(A,c,d,l,skull);src=Image.fromarray(np.dstack([A.rgb.clip(0,255),A.a*255]).astype('uint8'),'RGBA').crop((20,20,172,172))
        w,h=[(56,56),(44,56),(24,56),(12,56),(28,56),(48,56),(60,28),(58,34)][i];t=[2,4,8,12,8,4,12,12][i];w,h,t=int(w*big),int(h*big),int(t*big)
        o=Image.new('RGBA',(160,160));f=src.resize((w,h),Image.LANCZOS);e=Image.fromarray((np.asarray(f,'f')*[.5,.46,.4,1]).astype('uint8'),'RGBA');x,y=80-w//2,80-h//2
        for k in range(t,-1,-1): o.paste(e,(x+(0 if i>5 else k),y+(k if i>5 else 0)),e)
        o.paste(f,(x,y),f);a=np.asarray(o,'f');out.append(finish(a[...,:3]*(1.25 if i in (1,6) else 1),a[...,3]/255,20*HD,20*HD))
    return out
KEEP=dict(jelly=[0],pearl=[0],spirit=[0],mist=[0])      # いつも この向きで止まる物
def table(rows):
    """コマごとの 絵の中心から下のはしまで（FOOT）と、寝て止まれる向き（REST）を Godot 用に書き出す"""
    foot,rest=[],[]
    for k,r in zip(ROWS,rows):
        b=[m.getbbox() for m in r];foot.append([(x[3]-10*HD-1)/HD for x in b]);h=[x[3]-x[1] for x in b];lo=min(h);rest.append(KEEP.get(k,[6,7] if k[:4]=='coin' or k=='doubloon' or k in FLAT else [i for i in range(8) if h[i]<=lo+HD]))
    o='class_name LootTable\n## tools/art/loot_art.py が書き出す表。手で直さない。\n## ROWS＝loot.png の行、FOOT＝絵の中心から下のはしまで、REST＝寝て止まれるコマ\n\n'
    o+='const ROWS: Array[String] = '+str(ROWS).replace("'",'"')+'\nconst FOOT := {\n'+''.join(f'\t"{k}": {v},\n' for k,v in zip(ROWS,foot))+'}\nconst REST := {\n'+''.join(f'\t"{k}": {v},\n' for k,v in zip(ROWS,rest))+'}\n'
    open(os.path.join(HERE,'..','..','scripts','world','loot_table.gd'),'w').write(o)
COIN=[(GOLD,GOLDD,GOLDL),((170,172,184),(80,82,98),WHITE),((176,104,64),(86,44,28),(255,206,160))]
if __name__=='__main__':
    P={k:draw(f) for k,f in {**RAW,**MADE}.items()};rows=[coins(GOLD,GOLDD,GOLDL,1.45,True) if k=='doubloon' else [world(P[k],SIZE.get(k,.64),-45*i if i<6 or k not in FLAT else (20,200)[i-6],.45 if i>5 and k in FLAT else 0) for i in range(8)] for k in RAW]+[coins(*c,.8) for c in COIN]
    if len(sys.argv)>1:
        o=Image.new('RGB',(13*76,4*76+20*3*5),(44,40,48))
        for i,k in enumerate(P): m=icon(P[k]).resize((72,72),0);o.paste(m,(i%13*76,i//13*76),m)
        for i,r in enumerate(rows):
            for j,c in enumerate((r[0],r[1],r[6])): m=c.resize((60,60),0);o.paste(m,((i%11*3+j)*30-10*0,304+i//11*62),m) if j==0 or i>29 else None
        o.save(sys.argv[1])
    else:
        for k in P: icon(draw(ICON[k]) if k in ICON else P[k]).save(os.path.join(HERE,'..','..','assets','icons',k+'.png'))
        im=Image.new('RGBA',(160*HD,20*HD*len(rows)))
        for i,r in enumerate(rows):
            for j,m in enumerate(r): im.paste(m,(j*20*HD,i*20*HD))
        save_small(im,os.path.join(HERE,'..','..','assets','sprites','loot.png'));table(rows);print(len(P),'icons',im.size)
