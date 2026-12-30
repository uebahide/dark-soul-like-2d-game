# 血ぬれの怨骨（墓場の骸骨の、強くて凶悪な なかま）
# 使い方：python3 tools/art/monsters/fiend.py [bone_fiend|coral_fiend|root_fiend]（第1・第2・第3ワールドの なかま。なければ全部）
#   assets/sprites/bone_fiend.png（体）と fiend_skull.png（投げる頭）を描き、tools/sprite_meta.json にコマの情報を書く。
#   そのあと godot --headless --path . --import と、builder の「-- assets」「-- enemies」。動きは scripts/enemies/skeleton_fiend.gd
# fig(Q(...)) の数字を変えると、かっこうが変わる：
#   lean＝体のかたむき、aF/eF＝手前の腕（肩・ひじ）、aB/eB＝奥の腕、lF/kF・lB/kB＝足、wep＝スコップの向き、
#   ext＝腕がのびる長さ、skr＝頭のかたむき、jaw＝口のひらき、head=0＝頭なし、bury＝土にうまる深さ
#   骨の形・色・大きさは bones.py（STYLE は FIEND）
import sys,os;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
import bones as B
from realistic import sheet
from PIL import Image
ST=B.FIEND;W,H,G=ST['W'],ST['H'],ST['G']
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
    thr=[Q(aB=100,eB=60,lean=30),Q(aB=130,eB=50,sk=(78,58),lean=20,skr=-20,**hl),Q(aB=160,eB=40,sk=(64,50),lean=8,skr=-50,jaw=3,**hl),Q(aB=162,eB=40,sk=(63,50),lean=6,skr=-54,jaw=3,**hl),Q(aB=162,eB=40,sk=(63,50),lean=6,skr=-54,jaw=3,**hl),Q(aB=85,eB=5,lean=52,**hl),Q(aB=80,eB=5,lean=50,**hl)]
    grope=[Q(aB=60+(i%2)*45,eB=5+(i%2)*20,aF=20+(i%2)*25,lean=(30,20,26,14)[i],lF=(30,8,-22,0)[i],kF=(-30,-20,-20,-60)[i],lB=(-26,0,32,10)[i],kB=(-20,-60,-36,-20)[i],**hl) for i in range(4)]
    dig=[dirt(Image.new('RGBA',(W,H)),h) for h in(1,3,5,4,6)]+[dirt(fig(Q(bury=b,aF=150,eF=10,wep=185,aB=a,eB=20,lean=18)),7) for b,a in((40,120),(34,140),(30,150),(22,150),(12,140),(4,100))]+[fig(Q(lean=20,aF=60,wep=80,jaw=3))]*2
    low=Q(lean=70,lF=80,kF=-110,lB=40,kB=-110)
    F=lambda l:[fig(q) for q in l]
    crouch=dict(lean=78,lF=72,kF=-118,lB=34,kB=-116,aF=-50,eF=20,wep=-70,aB=50,eB=10,skr=-34,jaw=4)
    # 下から上への切り返し
    sweep=[Q(lean=60,aF=30,wep=20),Q(lean=66,aF=-10,wep=-30,jaw=2),Q(lean=66,aF=-14,wep=-34,jaw=2),
      Q(aF=70,eF=4,ext=24,wep=72,lean=54,slash=(44,72),jaw=4),Q(aF=112,eF=6,ext=24,wep=118,lean=30,slash=(50,118),jaw=4),Q(aF=116,eF=6,ext=24,wep=122,lean=28,jaw=4),Q(aF=90,eF=10,ext=10,wep=100,lean=34),Q()]
    # 頭がない間に、つめで引きさく
    claw=[Q(aB=150,eB=20,lean=14,**hl),Q(aB=165,eB=20,lean=6,**hl),Q(aB=95,eB=0,lean=58,lF=44,kF=-26,lB=-40,**hl),Q(aB=50,eB=0,lean=64,lF=44,kF=-26,lB=-40,**hl),Q(aB=46,eB=4,lean=56,lF=40,kF=-26,lB=-34,**hl)]
    up=lambda b,h:dirt(fig(Q(bury=b,aF=140,eF=20,wep=200,aB=150,eB=10,lean=26,jaw=4,skr=-26)),h)
    return dict(
      idle=(4,1,F([Q(),Q(lean=46,skr=3),Q(lean=47,skr=5,jaw=2),Q(lean=46,skr=2)])),
      walk=(7,1,F(walk)),
      buried=(1,1,[dirt(Image.new('RGBA',(W,H)),3)]),
      emerge=(11,0,dig),
      attack=(10,0,F(arm)),
      attack2=(10,0,F(bite)),
      throw=(8,0,F(thr)),
      headless=(6,1,F(grope)),
      attack3=(11,0,F(sweep)),
      claw=(11,0,F(claw)),
      tunnel=(10,1,[dirt(Image.new('RGBA',(W,H)),h) for h in(4,6,5,7)]),
      burst=(14,0,[dirt(Image.new('RGBA',(W,H)),11),up(34,12),up(16,10),up(2,6),up(0,4),fig(Q(lean=20,aF=130,eF=20,wep=200,aB=130,eB=10,jaw=4,skr=-26)),fig(Q(lean=34,jaw=3))]),
      crouch=(12,1,F([Q(**crouch),Q(**{**crouch,'x':71,'jaw':3})])),
      pounce=(8,1,F([Q(lean=74,lF=-50,kF=-30,lB=-70,kB=-10,aF=104,eF=10,wep=100,aB=110,eB=0,skr=-30,jaw=4,lift=6),Q(lean=78,lF=-56,kF=-24,lB=-66,kB=-14,aF=100,eF=10,wep=96,aB=104,eB=6,skr=-32,jaw=4,lift=6)])),
      stuck=(5,1,F([Q(lean=82,lF=60,kF=-90,lB=-20,kB=-50,aF=30,eF=10,wep=14,aB=36,eB=0,skr=16),Q(lean=78,lF=60,kF=-90,lB=-20,kB=-50,aF=34,eF=6,wep=14,aB=40,eB=0,skr=8,jaw=2)])),
      roar=(10,1,F([Q(lean=-6,skr=-40,jaw=5,aF=60,eF=30,wep=140,aB=70,eB=30),Q(lean=-10,skr=-44,jaw=5,aF=66,eF=30,wep=146,aB=76,eB=30)])),
      hurt=(10,0,F([Q(lean=0,skr=-24,jaw=3,aF=60,wep=110),Q(lean=20,skr=-10,aF=40,wep=90)])),
      hurt_nohead=(10,0,F([Q(lean=-6,aF=60,wep=110,**hl),Q(lean=14,aF=40,wep=90,**hl)])),
      death=(10,0,[pile(0),pile(.35),pile(.7),pile(1)]),
      rattle=(14,1,[pile(1,1,1),pile(1,1,-1)]),
      rise=(9,0,[pile(.7),pile(.4),fig(low),fig(Q(lean=54,lF=50,kF=-80)),fig(Q())]),
      shatter=(11,0,[shards(k) for k in range(5)]+[pile(1,head=0,spread=9)]))
def use(st): global ST,W,H,G;ST=st;W,H,G=st['W'],st['H'],st['G']
KIN=dict(bone_fiend=(B.FIEND,'fiend_skull'),coral_fiend=(B.CORAL,'coral_skull'),root_fiend=(B.ROOT,'root_skull'))      # 第1・第2・第3ワールド
def save(names):
  for n in names:
    use(KIN[n][0])
    root=os.path.join(HERE,'..','..','..');sheet(root,n,frames());B.head(ST,34 if n=='bone_fiend' else 46,15 if n=='bone_fiend' else 23,13 if n=='bone_fiend' else 26,3).save(os.path.join(root,'assets','sprites',KIN[n][1]+'.png'))
if __name__=='__main__': save(sys.argv[1:] or KIN)
