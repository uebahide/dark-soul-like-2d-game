# 血ぬれの怨骨（墓場の骸骨の、強くて凶悪な なかま）
# 使い方：python3 tools/art/monsters/fiend.py
#   assets/sprites/bone_fiend.png（体）と fiend_skull.png（投げる頭）を描き、tools/sprite_meta.json にコマの情報を書く。
#   そのあと godot --headless --path . --import と、builder の「-- assets」「-- enemies」。動きは scripts/enemies/skeleton_fiend.gd
# fig(Q(...)) の数字を変えると、かっこうが変わる：
#   lean＝体のかたむき、aF/eF＝手前の腕（肩・ひじ）、aB/eB＝奥の腕、lF/kF・lB/kB＝足、wep＝スコップの向き、
#   ext＝腕がのびる長さ、skr＝頭のかたむき、jaw＝口のひらき、head=0＝頭なし、bury＝土にうまる深さ
import sys,math,os,json
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,os.path.join(HERE,'..'))
from rig import *
W,H,G=200,128,118
BONE=((112,94,92),(196,184,162),(244,236,214)); DB=((72,58,66),(132,116,112),(174,158,146))
RUST=((84,60,60),(146,116,106),(222,204,186)); WD=((44,30,28),(82,58,44),(122,90,64)); RAG=((58,40,62),(98,72,96),(142,112,132)); BLK=((12,7,14),)*3
HAIR=((44,34,56),(80,64,92),(128,108,136)); BLOOD=(150,24,30); RED=((255,40,30),)*3
D=dict(x=70,lift=0,lean=44,sk=None,skr=0,jaw=0,aF=20,eF=25,aB=5,eB=20,lF=34,kF=-52,lB=-14,kB=-40,wep=70,ext=0,slash=None,glow=1,head=1,bury=0)
def Q(**k): d=dict(D);d.update(k);return d
def skull(c,x,y,r=0,jaw=0,glow=1,hair=1):
    # やせこけた長い顔。口は耳までさけて、とがった歯。くぼんだ目のおくに赤い光。r=回転、jaw=口のひらき
    a=math.radians(r); R=lambda dx,dy:(x+dx*math.cos(a)-dy*math.sin(a),y+dx*math.sin(a)+dy*math.cos(a))
    jaw=jaw*1.7+1.5
    if hair:      # うしろへたれる、ぬれた髪（回っても、いつも下へたれる）
        for i,(dx,dy,l) in enumerate(((-5,-3,15),(-6,0,19),(-4,2,14),(-2,-5,12))):
            q=R(dx,dy);e=(q[0]-3-i%2*2.5,q[1]+l);m=(q[0]-4,q[1]+l*.5)
            c.part([('limb',q,m,2.2,1.7),('limb',m,e,1.7,.6)],HAIR,True,.35)
    # 下あご
    c.part([('poly',[R(-2.5,3),R(-.5,3.4),R(1.6,6+jaw),R(7,5+jaw),R(6.4,7.6+jaw),R(.6,9+jaw)])],DB)
    # 口の中の闇
    c.part([('poly',[R(-1.4,3.4),R(6.6,4),R(6.4,5.4+jaw),R(1.6,6+jaw)])],BLK,False)
    # 頭
    c.part([('ell',R(-1,-1.6),6,5.6),('poly',[R(-3,-4),R(5,-3.6),R(7.6,.6),R(8,4),R(3,4.4),R(-2,4)])],BONE)
    # 上と下の とがった歯
    for i in range(4):
        q=R(1.6+i*1.8,4.4);c.px(*q,(236,222,186));c.px(*R(1.6+i*1.8,5.4),(206,190,150))
        if i%2: c.px(*R(1.6+i*1.8,6.2),(170,150,116))
        if i<3: c.px(*R(2.6+i*1.8,4.4+jaw),(206,190,150))
    # 目：深くくぼんで、下へくずれた形
    c.part([('poly',[R(1,-2.6),R(6,-1.6),R(6,1.2),R(3.6,2.6),R(1.4,1.4)])],BLK,False)
    c.part([('poly',[R(6.8,1.4),R(8,3),R(6.4,3)])],BLK,False)
    # 割れた頭と、ひび、血のあと
    c.part([('poly',[R(-4,-6.6),R(-1.6,-7.4),R(-2.4,-4.4)])],BLK,False)
    for k in((-2,-3.6),(-1.4,-2.8),(-2,-2),(-1.2,-1.2)): c.px(*R(*k),(60,40,42))
    for k in((3,3.2),(3,4)): c.px(*R(*k),BLOOD)
    if glow:
        e=R(4,.2);c.px(*e,(255,60,40));c.px(e[0]-1,e[1],(150,20,24));c.px(e[0]+1,e[1],(255,190,120))
def bone(c,p,q,w=1.9,r=BONE):
    c.part([('limb',p,q,w,w),('ell',p,w*.85,w*.85),('ell',q,w*.85,w*.85)],r)
def shovel(c,h,a):
    t=add(h,V(a,17)); bone(c,add(h,V(a,-9)),t,1.6,WD)
    n=V(a+90,1);d=V(a,1)
    P_=lambda u,v:(t[0]+d[0]*u+n[0]*v,t[1]+d[1]*u+n[1]*v)
    c.part([('poly',[P_(-1,-4),P_(5,-5),P_(13,-1.6),P_(8,-.4),P_(10,1.6),P_(5,4.6),P_(-1,4)])],RUST)
def fig(p):
    c=Canvas(W,H);g=G
    hip0=0
    def leg(a,k,L=11.5): kn=V(a,L);return kn,add(kn,V(a+k,L))
    kF,fF=leg(p['lF'],p['kF']);kB,fB=leg(p['lB'],p['kB'])
    hip=(p['x'],g-1-max(fF[1],fB[1])-p['lift']+p['bury'])
    u=lambda l:(math.sin(math.radians(p['lean']))*l,-math.cos(math.radians(p['lean']))*l)
    n=(math.cos(math.radians(p['lean'])),math.sin(math.radians(p['lean'])))
    sh=add(hip,u(18)); nk=add(hip,add(u(21),(3,2)))
    eB=add(sh,V(p['aB'],13));hB=add(eB,V(p['aB']+p['eB'],14))
    bone(c,sh,eB,1.5,DB);bone(c,eB,hB,1.4,DB)
    for k in(-38,-12,14,40):      # 長い かぎづめ
        m=add(hB,V(p['aB']+p['eB']+k,3.6));c.part([('limb',hB,m,1.1,.9),('limb',m,add(m,V(p['aB']+p['eB']+k*.4+26,4)),.9,.5)],DB,False,.35)
    for kn,ft,r in((kB,fB,DB),(kF,fF,BONE)):
        K=add(hip,kn);F=add(hip,ft);bone(c,hip,K,1.6,r);bone(c,K,F,1.5,r);c.part([('limb',F,add(F,(4.5,.3)),1.8,1.3)],r)
    # 背骨と、すきまの見える あばら
    c.part([('limb',hip,sh,1.9,2),('limb',sh,nk,2,1.7)],BONE)
    for l in(5,8.5,12,15.5,19):   # 背骨が、とげのようにつき出る
        q=add(hip,u(l));c.part([('poly',[add(q,u(-1.4)),add(q,u(1.4)),add(q,(-n[0]*5.2-u(1)[0]*1.5,-n[1]*5.2-u(1)[1]*1.5))])],DB,True,.35)
    for i,l in enumerate((7,10.4,13.8,17.2)):
        s=add(hip,u(l));w=(5,7.4,8.2,6)[i]
        e=add(s,(n[0]*w-u(1)[0]*1.5,n[1]*w-u(1)[1]*1.5)); c.part([('limb',s,e,1.5,1.2)],BONE,True,.4)
        b=add(s,(-n[0]*2.4,-n[1]*2.4)); c.part([('limb',s,b,1.4,1)],DB,False,.4)
    # 体にまきついた 死に装束の切れはし
    sw=-p['lean']*.05
    for i,(dx,l) in enumerate(((-4,13),(-1.4,9),(1.4,15),(4,8))): c.part([('poly',[add(hip,(dx-2.2,-2)),add(hip,(dx+2.2,-2)),add(hip,(dx+1.4+sw,l*.6)),add(hip,(dx-.4+sw,l)),add(hip,(dx-1.8+sw,l*.6))])],RAG)
    c.part([('limb',add(hip,u(4)),add(hip,add(u(9),(n[0]*6,n[1]*6))),2.4,1.6)],RAG,True,.4)
    if p['head']:
        s=p['sk'] or add(nk,(5,-4)); skull(c,s[0],s[1],p['skr'],p['jaw'],p['glow'])
    else:
        c.part([('ell',nk,1.8,1.8)],BONE)
        if p['sk']: skull(c,p['sk'][0],p['sk'][1],p['skr'],p['jaw'],p['glow'])
    eF=add(sh,V(p['aF'],13));hF=add(eF,V(p['aF']+p['eF'],14+p['ext']))
    shovel(c,hF,p['wep'])
    bone(c,sh,eF,1.7)
    if p['ext']>2:  # 腕の骨がはずれて のびる：青い光でつながる
        a=p['aF']+p['eF']; k=int((14+p['ext'])/6)
        for i in range(k): bone(c,add(eF,V(a,i*6+1.6)),add(eF,V(a,i*6+4)),1.8)
        for i in range(1,k): c.part([('ell',add(eF,V(a,i*6-.2)),1.1,1.1)],((190,24,30),)*3,False)
    else: bone(c,eF,hF,1.6)
    c.part([('ell',hF,1.9,1.9)],BONE)
    for i,l in enumerate((11,)): c.part([('poly',[add(sh,(-4+i*3,-2)),add(sh,(-.6+i*3,-2)),add(sh,(-1.6+i*3+sw,l*.6)),add(sh,(-3+i*3+sw*1.5,l))])],RAG,True,.4)
    if p['bury']>0: c.a[g+1:]=0
    c.outline()
    if p['bury']>0: c.a[g+1:]=0
    if p['slash']:
        a0,a1=p['slash'];R=math.dist(sh,hF)+26; c.slash(sh,a0,a1,R*.62,R,((120,34,40),(240,214,200)))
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
    c.outline();c.a[g+2:]=0;return c.img()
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
        for i in range(6): c.px(*add((72,G-12),V(i*60+k*20,5+k*5)),(190,24,30))
    c.outline();im.alpha_composite(c.img());return im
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
def save():
    root=os.path.join(HERE,'..','..','..');O=os.path.join(root,'assets','sprites');cols=8
    al=[];an={}
    for n,(fps,loop,fs) in frames().items(): an[n]=dict(start=len(al),n=len(fs),fps=fps,loop=loop);al+=fs
    im=Image.new('RGBA',(W*cols,H*((len(al)+cols-1)//cols)))
    for i,f in enumerate(al): im.paste(f,(i%cols*W,i//cols*H))
    im.save(os.path.join(O,'bone_fiend.png'))
    c=Canvas(34,34);skull(c,15,13,0,3,1,0);c.outline();c.img().save(os.path.join(O,'fiend_skull.png'))
    mp=os.path.join(root,'tools','sprite_meta.json');m=json.load(open(mp));m['bone_fiend']=dict(w=W,h=H,cols=cols,anims=an);json.dump(m,open(mp,'w'))
    print(len(al),'frames',im.size)
if __name__=='__main__': save()
