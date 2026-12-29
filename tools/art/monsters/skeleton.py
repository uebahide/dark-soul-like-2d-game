# 墓場の骸骨（1体だけの専用の絵と動き）
# 使い方：python3 tools/art/monsters/skeleton.py
#   assets/sprites/bone_digger.png（体）と bone_skull.png（投げる頭）を描き、tools/sprite_meta.json にコマの情報を書く。
#   そのあと godot --headless --path . --import と、builder の「-- assets」「-- enemies」。動きは scripts/enemies/skeleton.gd
# fig(Q(...)) の数字を変えると、かっこうが変わる：
#   lean＝体のかたむき、aF/eF＝手前の腕（肩・ひじ）、aB/eB＝奥の腕、lF/kF・lB/kB＝足、wep＝スコップの向き、
#   ext＝腕がのびる長さ、skr＝頭のかたむき、jaw＝口のひらき、head=0＝頭なし、bury＝土にうまる深さ
#   骨の形・色・大きさは bones.py（STYLE は DIGGER）
import sys,os;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
import bones as B
from realistic import sheet
from PIL import Image
ST=B.DIGGER;W,H,G=ST['W'],ST['H'],ST['G']
fig=lambda p:B.fig(ST,p)
pile=lambda *a,**k:B.pile(ST,*a,**k)
dirt=lambda im,h:B.dirt(ST,im,h)
shards=lambda k:B.shards(ST,k)
D=dict(x=70,lift=0,lean=44,sk=None,skr=0,jaw=0,aF=20,eF=25,aB=5,eB=20,lF=34,kF=-52,lB=-14,kB=-40,wep=70,ext=0,slash=None,glow=1,head=1,bury=0)
def Q(**k): d=dict(D);d.update(k);return d
def frames():
    hl=dict(head=0)
    walk=[Q(lF=34,kF=-30,lB=-30,kB=-20),Q(lF=10,kF=-20,lB=0,kB=-70,lift=1,skr=-10,lean=40,jaw=2),Q(lF=-26,kF=-20,lB=36,kB=-36,skr=10,lean=48),Q(lF=0,kF=-70,lB=10,kB=-20,lift=1,skr=-8,lean=40,jaw=2)]
    arm=[Q(aF=60,wep=110,lean=34),Q(aF=130,eF=20,wep=190,lean=20),Q(aF=165,eF=20,wep=215,lean=12,jaw=2),Q(aF=168,eF=22,wep=218,lean=10,jaw=2),Q(aF=170,eF=22,wep=220,lean=10,jaw=2),
      Q(aF=92,eF=4,ext=24,wep=94,lean=52,slash=(170,94),jaw=3),Q(aF=68,eF=4,ext=24,wep=70,lean=58,slash=(120,70),jaw=3),Q(aF=66,eF=4,ext=24,wep=68,lean=58),Q(aF=66,eF=4,ext=24,wep=68,lean=58),Q(aF=60,eF=6,ext=12,wep=70,lean=52),Q()]
    bite=[Q(lean=28,skr=-16,jaw=2),Q(lean=18,skr=-28,jaw=4),Q(lean=18,skr=-28,jaw=4),Q(lean=62,skr=14,jaw=0,lF=46,kF=-40,lB=-34),Q(lean=62,skr=14,jaw=0,lF=46,kF=-40,lB=-34),Q(lean=50)]
    thr=[Q(aB=100,eB=60,lean=30),Q(aB=130,eB=50,sk=(76,54),lean=20,skr=-20,**hl),Q(aB=160,eB=40,sk=(66,50),lean=8,skr=-50,jaw=3,**hl),Q(aB=162,eB=40,sk=(65,50),lean=6,skr=-54,jaw=3,**hl),Q(aB=162,eB=40,sk=(65,50),lean=6,skr=-54,jaw=3,**hl),Q(aB=85,eB=5,lean=52,**hl),Q(aB=80,eB=5,lean=50,**hl)]
    grope=[Q(aB=60+(i%2)*45,eB=5+(i%2)*20,aF=20+(i%2)*25,lean=(30,20,26,14)[i],lF=(30,8,-22,0)[i],kF=(-30,-20,-20,-60)[i],lB=(-26,0,32,10)[i],kB=(-20,-60,-36,-20)[i],**hl) for i in range(4)]
    dig=[dirt(Image.new('RGBA',(W,H)),h) for h in(1,3,5,4,6)]+[dirt(fig(Q(bury=b,aF=150,eF=10,wep=185,aB=a,eB=20,lean=18)),7) for b,a in((40,120),(34,140),(30,150),(22,150),(12,140),(4,100))]+[fig(Q(lean=20,aF=60,wep=80,jaw=3))]*2
    low=Q(lean=70,lF=80,kF=-110,lB=40,kB=-110)
    F=lambda l:[fig(q) for q in l]
    return dict(
      idle=(4,1,F([Q(),Q(lean=46,skr=3),Q(lean=47,skr=5,jaw=2),Q(lean=46,skr=2)])),
      walk=(7,1,F(walk)),
      buried=(1,1,[dirt(Image.new('RGBA',(W,H)),3)]),
      emerge=(11,0,dig),
      attack=(10,0,F(arm)),
      attack2=(10,0,F(bite)),
      throw=(8,0,F(thr)),
      headless=(6,1,F(grope)),
      hurt=(10,0,F([Q(lean=0,skr=-24,jaw=3,aF=60,wep=110),Q(lean=20,skr=-10,aF=40,wep=90)])),
      hurt_nohead=(10,0,F([Q(lean=-6,aF=60,wep=110,**hl),Q(lean=14,aF=40,wep=90,**hl)])),
      death=(10,0,[pile(0),pile(.35),pile(.7),pile(1)]),
      rattle=(14,1,[pile(1,1,1),pile(1,1,-1)]),
      rise=(9,0,[pile(.7),pile(.4),fig(low),fig(Q(lean=54,lF=50,kF=-80)),fig(Q())]),
      shatter=(11,0,[shards(k) for k in range(5)]+[pile(1,head=0,spread=9)]))
def save():
    root=os.path.join(HERE,'..','..','..');sheet(root,'bone_digger',frames());B.head(ST,26,11,11,3).save(os.path.join(root,'assets','sprites','bone_skull.png'))
if __name__=='__main__': save()
