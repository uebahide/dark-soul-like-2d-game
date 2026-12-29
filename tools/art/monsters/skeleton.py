# 墓場の骸骨（1体だけの専用の絵と動き）
# 使い方：python3 tools/art/monsters/skeleton.py
#   assets/sprites/bone_digger.png（体）と bone_skull.png（投げる頭）を描き、tools/sprite_meta.json にコマの情報を書く。
#   そのあと godot --headless --path . --import と、builder の「-- assets」「-- enemies」。動きは scripts/enemies/skeleton.gd
# fig(Q(...)) の数字を変えると、かっこうが変わる：
#   lean＝体のかたむき、aF/eF＝手前の腕（肩・ひじ）、aB/eB＝奥の腕、lF/kF・lB/kB＝足、wep＝スコップの向き、
#   ext＝腕がのびる長さ、skr＝頭のかたむき、jaw＝口のひらき、head=0＝頭なし、bury＝土にうまる深さ
import sys,math,os,json
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,os.path.join(HERE,'..'))
from rig import *
W,H,G=200,110,100
BONE=((116,104,96),(204,194,164),(250,244,218)); DB=((70,62,66),(132,122,110),(176,166,144))
RUST=((62,50,50),(124,104,92),(196,176,150)); WD=((50,34,26),(96,66,44),(136,98,64)); RAG=((52,34,46),(92,58,70),(130,88,92)); BLK=((16,11,20),)*3
D=dict(x=70,lift=0,lean=44,sk=None,skr=0,jaw=0,aF=20,eF=25,aB=5,eB=20,lF=34,kF=-52,lB=-14,kB=-40,wep=70,ext=0,slash=None,glow=1,head=1,bury=0)
def Q(**k): d=dict(D);d.update(k);return d
def skull(c,x,y,r=0,jaw=0,glow=1):
    # 大きな頭がい骨。r=回転
    a=math.radians(r); R=lambda dx,dy:(x+dx*math.cos(a)-dy*math.sin(a),y+dx*math.sin(a)+dy*math.cos(a))
    c.part([('poly',[R(-2,4+jaw),R(6,4+jaw),R(5,8+jaw),R(0,8+jaw)])],DB)
    c.part([('ell',(x,y),7.4,6.6),('poly',[R(-1,1),R(8,1),R(7,6),R(0,6)])],BONE)
    e=R(3.6,.6); c.part([('ell',e,2.3,2.4)],BLK,False)
    n=R(7,3); c.px(*n,(16,11,20))
    for k in(1.5,3.5,5.5): c.px(*R(k,5.6),(16,11,20))
    for k in((-3,-5),(-2,-3.6),(-3,-2.4)): c.px(*R(*k),(96,84,80))
    if glow:
        c.px(*e,(120,230,255));c.px(e[0]+1,e[1],(225,255,255));c.px(e[0],e[1]+1,(60,150,200))
def bone(c,p,q,w=1.9,r=BONE):
    c.part([('limb',p,q,w,w),('ell',p,w*.85,w*.85),('ell',q,w*.85,w*.85)],r)
def shovel(c,h,a):
    t=add(h,V(a,17)); bone(c,add(h,V(a,-9)),t,1.6,WD)
    n=V(a+90,1);d=V(a,1)
    P_=lambda u,v:(t[0]+d[0]*u+n[0]*v,t[1]+d[1]*u+n[1]*v)
    c.part([('poly',[P_(-1,-4),P_(6,-4.4),P_(11,0),P_(6,4.4),P_(-1,4)])],RUST)
def fig(p):
    c=Canvas(W,H);g=G
    hip0=0
    def leg(a,k,L=9): kn=V(a,L);return kn,add(kn,V(a+k,L))
    kF,fF=leg(p['lF'],p['kF']);kB,fB=leg(p['lB'],p['kB'])
    hip=(p['x'],g-1-max(fF[1],fB[1])-p['lift']+p['bury'])
    u=lambda l:(math.sin(math.radians(p['lean']))*l,-math.cos(math.radians(p['lean']))*l)
    n=(math.cos(math.radians(p['lean'])),math.sin(math.radians(p['lean'])))
    sh=add(hip,u(15)); nk=add(hip,u(18))
    eB=add(sh,V(p['aB'],11));hB=add(eB,V(p['aB']+p['eB'],12))
    bone(c,sh,eB,1.8,DB);bone(c,eB,hB,1.7,DB)
    for k in(-30,0,30): c.part([('limb',hB,add(hB,V(p['aB']+p['eB']+k,3.6)),1.2,.8)],DB,False)
    for kn,ft,r in((kB,fB,DB),(kF,fF,BONE)):
        K=add(hip,kn);F=add(hip,ft);bone(c,hip,K,1.9,r);bone(c,K,F,1.8,r);c.part([('limb',F,add(F,(4.5,.3)),1.8,1.3)],r)
    # 背骨と、すきまの見える あばら
    c.part([('limb',hip,nk,2.1,2.1)],BONE)
    for i,l in enumerate((6,9.2,12.4,15.4)):
        s=add(hip,u(l));w=(5,6.6,7,5.4)[i]
        e=add(s,(n[0]*w-u(1)[0]*1.5,n[1]*w-u(1)[1]*1.5)); c.part([('limb',s,e,1.5,1.2)],BONE,True,.4)
        b=add(s,(-n[0]*2.4,-n[1]*2.4)); c.part([('limb',s,b,1.4,1)],DB,False,.4)
    c.part([('poly',[add(hip,(-4,-2)),add(hip,(4,-2)),add(hip,(5,5)),add(hip,(2,3)),add(hip,(0,8)),add(hip,(-2,4)),add(hip,(-5,7))])],RAG)
    if p['head']:
        s=p['sk'] or add(nk,(6,-3)); skull(c,s[0],s[1],p['skr'],p['jaw'],p['glow'])
    else:
        c.part([('ell',nk,1.8,1.8)],BONE)
        if p['sk']: skull(c,p['sk'][0],p['sk'][1],p['skr'],p['jaw'],p['glow'])
    eF=add(sh,V(p['aF'],11));hF=add(eF,V(p['aF']+p['eF'],12+p['ext']))
    shovel(c,hF,p['wep'])
    bone(c,sh,eF,2.1);
    if p['ext']>2:  # 腕の骨がはずれて のびる：青い光でつながる
        a=p['aF']+p['eF']; k=int((12+p['ext'])/6)
        for i in range(k): bone(c,add(eF,V(a,i*6+1.6)),add(eF,V(a,i*6+4)),1.8)
        for i in range(1,k): c.part([('ell',add(eF,V(a,i*6-.2)),.9,.9)],((120,230,255),)*3,False)
    else: bone(c,eF,hF,1.9)
    c.part([('ell',hF,2,2)],BONE)
    if p['bury']>0: c.a[g+1:]=0
    c.outline()
    if p['bury']>0: c.a[g+1:]=0
    if p['slash']:
        a0,a1=p['slash'];R=math.dist(sh,hF)+26; c.slash(sh,a0,a1,R*.62,R,((90,170,200),(225,250,255)))
    return c.img()
def pile(t,glow=1,shake=0,head=1,spread=0):
    # t=0 ばらばら直後（空中） … 1 地面の山
    c=Canvas(W,H);g=G;B=[(58,-2,8),(64,60,10),(74,95,9),(80,20,7),(86,80,10),(68,110,8),(78,-40,8)]
    for i,(x,a,l) in enumerate(B):
        y=lerp(g-10-(i*5)%24,g-2-(i%3)*2.2,t);aa=a+(1-t)*i*50+shake*(3 if i%2 else -3)
        x+=(i-3)*spread
        d=V(aa if t<1 else 90+(a%26-13)+shake*4,l/2);bone(c,(x-d[0]+(1-t)*0,y-d[1]),(x+d[0],y+d[1]),1.9,DB if i%2 else BONE)
    c.part([('poly',[(65,g-1),(80,g-1),(77,g-5),(70,g-6)])],RAG)
    shovel(c,(92,lerp(g-20,g-3,t)),90)
    if head: skull(c,72+shake,lerp(g-32,g-12,t),lerp(-60,-12,t)+shake*6,1 if shake else 0,glow)
    c.outline();return c.img()
def dirt(im,h):
    c=Canvas(W,H);g=G
    c.part([('poly',[(46,g+1),(54,g-h*.6),(64,g-h),(76,g-h*.9),(88,g-h*.5),(96,g+1)])],((36,30,34),(66,56,54),(98,84,74)));c.outline();c.a[g+2:]=0
    o=im.copy();o.alpha_composite(c.img());return o

def shards(k):
    # 頭がこわれて、かけらが飛びちる
    im=pile(1,head=0,spread=k*2.2);c=Canvas(W,H)
    for i in range(7):
        a=150+i*10+i*37%50;r=6+k*7+i%3*3;q=add((72,G-12+k*k*1.2),V(a if i%2 else -a,r))
        if q[1]<G: c.part([('poly',[add(q,(-2.4,1.6)),add(q,(0,-2.6)),add(q,(2.6,1.2))])],BONE)
    if k<3:
        for i in range(6): c.px(*add((72,G-12),V(i*60+k*20,5+k*5)),(120,230,255))
    c.outline();im.alpha_composite(c.img());return im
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
    root=os.path.join(HERE,'..','..','..');O=os.path.join(root,'assets','sprites');cols=8
    al=[];an={}
    for n,(fps,loop,fs) in frames().items(): an[n]=dict(start=len(al),n=len(fs),fps=fps,loop=loop);al+=fs
    im=Image.new('RGBA',(W*cols,H*((len(al)+cols-1)//cols)))
    for i,f in enumerate(al): im.paste(f,(i%cols*W,i//cols*H))
    im.save(os.path.join(O,'bone_digger.png'))
    c=Canvas(26,26);skull(c,11,11,0,3);c.outline();c.img().save(os.path.join(O,'bone_skull.png'))
    mp=os.path.join(root,'tools','sprite_meta.json');m=json.load(open(mp));m['bone_digger']=dict(w=W,h=H,cols=cols,anims=an);json.dump(m,open(mp,'w'))
    print(len(al),'frames',im.size)
if __name__=='__main__': save()
