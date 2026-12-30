# 武器の形を、1本ずつ描く。hero_parts.py が読みこんで使う。【装備・錬成担当のファイル】
# 形は「手もとから先への距離, 横のずれ」で書く（手もとが 0。先へ行くほど大きい）。
# poly＝多角形、limb＝太さのある線（はじめの太さ, おわりの太さ）、ell＝丸。R['blade'] は装備の tint の色に変わる。
import math
def mk(c,ha,a,s):
    r=math.radians(a);d=(math.sin(r),math.cos(r));sd=(math.cos(r),-math.sin(r))
    P=lambda l,w:(ha[0]+(d[0]*l+sd[0]*w)*s,ha[1]+(d[1]*l+sd[1]*w)*s)
    poly=lambda pts,ramp,sh=True:c.part([('poly',[P(*q) for q in pts])],ramp,sh,.36)
    limb=lambda p,q,w0,w1,ramp,sh=False:c.part([('limb',P(*p),P(*q),w0*s,w1*s)],ramp,sh,.38)
    ell=lambda p,rad,ramp:c.part([('ell',P(*p),rad*s,rad*s)],ramp)
    return poly,limb,ell
def grip(limb,R,l=-2.4): limb((l,0),(1,0),1.4,1.4,R['wood'])
def cutlass(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R)
    poly([(1.5,-1.5),(7,-2.6),(13,-2.8),(18,-1),(21.5,3.6),(17,2.6),(12,1.2),(7,1),(1.5,1.4)],R['blade'])
    limb((1.6,-2.6),(1.6,2.2),1.5,1.5,R['trim']);limb((1.6,-2.8),(-2.4,-2.4),1.2,1.2,R['trim']);limb((-2.4,-2.4),(-2.6,0),1.2,1.2,R['trim'])
def coral(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R)
    b=R['blade']
    limb((1.5,0),(19.5,.4),3.2,1.4,b,True)
    for l,w,x,y in((6,0,9.5,4.6),(11,0,14.5,4),(8,0,12,-4.6),(14,0,17.5,-3.4)):
        limb((l,w),(x,y),2,1.3,b,True)
    limb((1.6,-2.6),(1.6,2.6),1.6,1.6,R['trim'])
def trident(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);limb((-12,0),(21,0),1.3,1.3,R['wood'])
    b=R['blade'];poly([(20,-1.2),(28,-.9),(31,0),(28,.9),(20,1.2)],b)
    for k in(-1,1): poly([(19.5,0),(19.5,4.6*k),(27.5,5*k),(23,2.6*k),(21.6,1.2*k)],b)
    limb((19.6,-3.4),(19.6,3.4),1.5,1.5,R['trim'])
def anchor(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R,-4);b=R['blade']
    limb((1,0),(26,0),2.8,3.4,b,True);limb((5.5,-4.4),(5.5,4.4),1.8,1.8,R['trim'])
    poly([(28.5,0),(26.5,-5),(20.5,-8.4),(17.6,-7.6),(20,-5.6),(23,-2),(23,2),(20,5.6),(17.6,7.6),(20.5,8.4),(26.5,5)],b)
def fangdag(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R)
    poly([(1.5,-1.8),(6,-2.8),(10,-2),(13.5,2.6),(9,1.2),(6,1),(1.5,1.8)],R['blade'])
    poly([(1,1),(2,4.2),(6,5),(3.6,2.4),(3,1)],R['blade']);limb((1.4,-2.2),(1.4,2),1.4,1.4,R['trim'])
def thorn(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);b=R['blade']
    limb((1.5,0),(24.5,0),2.5,1.7,b,True)
    for l,k in((5,1),(9,-1),(13,1),(17,-1)): poly([(l-1.8,0),(l+2.6,3.6*k),(l+2.4,0)],b)
    for k in(-1,1): limb((1.5,0),(4,3.6*k),1.3,1,R['trim'])
def beetle(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R,-4);b=R['blade']
    poly([(1.5,-2.2),(8,-3.6),(16,-3),(20,-2.2),(26,-5.6),(24.4,-1),(24.4,1),(26,5.6),(20,2.2),(16,3),(8,3.6),(1.5,2.2)],b)
    limb((3,0),(18,0),.7,.7,((20,30,24),)*3);limb((1.6,-4),(1.6,4),1.7,1.7,R['trim'])
def amber(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);b=R['blade']
    poly([(1.5,-1.6),(6,-3.4),(9,-2),(12.5,-3.6),(16.5,-2.2),(24.5,0),(17,2.6),(12,1.8),(8.5,3.6),(6,2),(1.5,1.6)],b)
    limb((5,.4),(17,0),1,.7,((255,250,215),)*3);limb((1.6,-3),(1.6,3),1.6,1.6,R['trim'])
def shelldag(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);b=R['blade']
    poly([(1.5,-1.4),(5,-4.2),(9,-4.4),(12.5,-2.4),(14.5,0),(12.5,2.4),(9,4.4),(5,4.2),(1.5,1.4)],b)
    for w in(-2.2,0,2.2): limb((3,w*.3),(11.5,w),.6,.6,((150,120,150),)*3)
    limb((1.4,-2),(1.4,2),1.4,1.4,R['trim'])
def pearl(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);limb((1.5,0),(25,0),2,1.2,R['blade'],True)
    ell((3,0),3,R['blade']);ell((-3,0),1.6,R['blade']);limb((5.4,-2.8),(5.4,2.8),1.2,1.2,R['trim'])
def abyss(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);b=R['blade']
    poly([(1.5,-1.6),(8,-3),(12,-.8),(16,-3),(23.5,.5),(17,1.4),(13,3.2),(8,1.4),(1.5,1.6)],b)
    for l,w in((6,-.4),(12,.8),(17.5,-.6)): c.px(*[(v) for v in (ha[0]+(math.sin(math.radians(a))*l+math.cos(math.radians(a))*w)*s,ha[1]+(math.cos(math.radians(a))*l-math.sin(math.radians(a))*w)*s)],(190,255,255))
    limb((1.6,-3.2),(3.4,0),1.3,1.3,R['trim']);limb((1.6,3.2),(3.4,0),1.3,1.3,R['trim'])
def mistd(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);b=R['blade']
    poly([(1.5,-1.4),(5,-2.6),(8,-.8),(11,-2.4),(15.5,1.2),(11,1.4),(8,2.6),(5,1),(1.5,1.4)],b);limb((1.4,-2),(1.4,2),1.3,1.3,R['trim'])
def petal(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);b=R['blade'];limb((3,0),(26,0),1.9,1,b,True)
    for w,l in((-3,3),(3,3),(-2,6),(2,6),(0,1)): ell((l,w),1.9,b)
    ell((3.6,0),1.3,((200,150,40),(250,210,90),(255,245,180)))
def heart(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R,-4);b=R['blade']
    poly([(1.5,-2),(7,-3.4),(12,-2.6),(17,-4),(23,-3),(29,0),(23,3.4),(17,2.8),(12,3.8),(7,2.8),(1.5,2)],b)
    limb((4,0),(22,0),.9,.7,((190,250,150),)*3)
    g=((40,110,40),(100,200,90),(200,250,170))
    poly([(9,3),(12,6.6),(14.5,3)],g);poly([(18,-3.4),(21.5,-6.6),(22.5,-2.8)],g);limb((1.6,-4),(1.6,4),1.8,1.8,R['trim'])
# ---- 第1ワールド（10本）
BN=((122,100,72),(218,204,168),(252,246,224));DK=((26,18,24),)*3;HT=((255,112,28),)*3;HL=((255,224,120),)*3;GD=((132,92,34),(222,170,66),(255,236,156));GR=((14,58,50),(44,132,104),(150,240,196))
def bones(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);poly([(1.5,-1.6),(7,-2),(11,-1.5),(14.4,-2.2),(17,.2),(13.4,1.7),(9,1.4),(5,2.1),(1.5,1.6)],R['blade']);limb((1.6,-2.4),(1.6,2.4),1.8,1.8,BN);[ell((1.6,w),1.15,BN) for w in (-2.6,2.6)];ell((-3,0),1.4,BN);limb((6,1.7),(6,.5),.9,.6,DK);limb((10.6,-1.6),(10.6,-.4),.9,.6,DK)
def fang1(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);poly([(1.5,-1.7),(5,-2.5),(8.6,-1.8),(12.2,1.8),(8,1.2),(4.6,1.7),(1.5,1.6)],R['blade']);limb((1.5,-2),(1.5,2),1.5,1.5,((92,16,24),(180,40,44),(240,110,90)));ell((-2.8,0),1.1,BN)
def irons(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);poly([(1.6,-1.5),(15.6,-1.3),(18.5,0),(15.6,1.3),(1.6,1.5)],R['blade']);limb((3.4,0),(13.6,0),.8,.6,((66,70,84),)*3);limb((1.7,-3),(1.7,3),1.5,1.5,((52,54,62),(112,114,124),(182,186,196)));ell((-3,0),1.2,((52,54,62),(112,114,124),(182,186,196)))
def steels(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);poly([(1.6,-1.8),(6,-1.5),(17,-1.5),(20.5,0),(17,1.5),(6,1.5),(1.6,1.8)],R['blade']);limb((3.4,0),(14.6,0),.8,.6,((92,112,160),)*3);limb((1.7,0),(2.7,-3.8),1.5,1.2,R['trim']);limb((1.7,0),(2.7,3.8),1.5,1.2,R['trim']);ell((1.8,0),1,((70,130,230),)*3);ell((-3.1,0),1.3,R['trim'])
def silkr(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);limb((1.5,0),(23,0),1.6,.9,R['blade'],True);limb((2.6,-2.6),(2.6,2.6),1.1,1.1,R['trim']);limb((2.6,2.6),(-1.6,2.4),1.1,.9,R['trim']);[limb((l,-1.2),(l+1.8,1.2),.7,.7,((255,255,255),)*3) for l in (6,10,14)];ell((2.6,0),1.3,((46,38,54),)*3)
def magics(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R);poly([(1.6,-1.3),(6,-2.7),(10,-1.7),(14,-2.4),(19.5,0),(14.6,1.7),(10.6,2.6),(6,1.6),(1.6,1.3)],R['blade']);limb((4,0),(15,0),.9,.6,((240,212,255),)*3);limb((1.7,-3.2),(1.7,3.2),1.4,1.4,R['trim']);ell((1.7,0),1.3,((214,140,255),)*3)
def spiritb(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);limb((-4,0),(1,0),1.3,1.3,((26,30,44),(52,60,84),(110,124,150)));poly([(1.6,-.9),(9,-1.9),(16,-1.5),(22,1.6),(15,.6),(9,.3),(1.6,.9)],R['blade']);limb((5,-.9),(16.6,-.4),.8,.6,((236,255,250),)*3);limb((1.6,-1.7),(1.6,1.7),1.5,1.5,R['trim']);limb((-4,0),(-5,3),1,.6,((120,220,200),)*3)
def knights(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R,-4);poly([(1.8,-2.3),(20,-1.9),(24,0),(20,1.9),(1.8,2.3)],R['blade']);limb((4,0),(18,0),1.1,.8,((96,112,150),)*3);limb((4,0),(7,0),1.1,1,R['trim']);limb((1.8,-4.6),(1.8,4.6),1.8,1.8,R['trim']);[ell((1.8,w),1.2,R['trim']) for w in (-4.6,4.6)];ell((-4.4,0),1.6,R['trim'])
def embers(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R,-4);poly([(1.8,-2.2),(8,-3),(13,-2.2),(17,-3.1),(25,0),(18,2.8),(13,2.1),(8,3),(1.8,2.2)],R['blade']);limb((3.4,0),(9,.7),1.4,1.4,HT);limb((9,.7),(14,-.6),1.4,1.2,HT);limb((14,-.6),(21.6,0),1.2,1,HT);limb((8,.4),(8.6,2.2),1,.7,HT);limb((15,-.6),(16.4,-2.2),1,.7,HT);limb((5,.2),(18,-.2),.6,.6,HL);limb((1.8,-3.8),(1.8,3.8),1.9,1.9,((36,24,28),(82,58,54),(140,100,86)));ell((-4.4,0),1.4,HT)
def dragons(c,ha,a,s,R):
    poly,limb,ell=mk(c,ha,a,s);grip(limb,R,-4);poly([(1.8,-2.2),(12,-2.9),(20,-1.6),(26,1.4),(20.4,1.4),(18.6,3.2),(16.4,1.5),(13,3.4),(11,1.6),(7,3),(1.8,2.2)],R['blade']);limb((3,-1),(17,-1.2),1,.7,((190,255,226),)*3);[limb((1.8,.6*k),(3,3.6*k),2,1.4,BN) or limb((3,3.6*k),(6.4,4.8*k),1.4,.5,BN) for k in (-1,1)];ell((2,0),1.3,((255,180,50),)*3);ell((-4.4,0),1.5,BN)
# 装備の form の名前: (描く関数, 長さ)。長さは、ふったときの光の大きさにも使う
WEAPONS = {
    'bone_sword': (bones, 17),
    'fang_dagger': (fang1, 12),
    'iron_sword': (irons, 18.5),
    'steel_sword': (steels, 20.5),
    'silk_rapier': (silkr, 23),
    'magic_sword': (magics, 19.5),
    'spirit_blade': (spiritb, 22),
    'knight_sword': (knights, 24),
    'ember_sword': (embers, 25),
    'dragon_sword': (dragons, 26),
    'pirate_cutlass': (cutlass, 20),
    'shell_dagger': (shelldag, 14),
    'coral_sword': (coral, 19),
    'pearl_rapier': (pearl, 24),
    'anchor_blade': (anchor, 27),
    'abyss_blade': (abyss, 22),
    'sea_trident': (trident, 28),
    'venom_dagger': (fangdag, 13),
    'mist_dagger': (mistd, 14),
    'thorn_rapier': (thorn, 24),
    'petal_rapier': (petal, 25),
    'amber_sword': (amber, 22),
    'beetle_greatsword': (beetle, 25),
    'heartwood_sword': (heart, 28),
}
