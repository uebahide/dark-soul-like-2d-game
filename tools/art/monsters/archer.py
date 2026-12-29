"""弓兵（archer）＝骨の弓の射手。頭に布をかぶせられた死体。自分のあばらと背骨で作った弓で、自分の背中にささった矢をぬいて撃つ"""
import os,sys;HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G=130,100,90;CX=56
SKIN=(172,164,142);ROT=(88,92,72);BONE=(226,212,182);MEAT=(140,40,42);CLOAK=(86,80,76);CLO2=(44,38,42);SACK=(178,154,116);SACK2=(110,74,52);BLK=(8,5,8);WOOD=(132,98,66);IRON=(150,146,148);FEA=(134,50,46)
P=lambda q,r:(q[0],q[1],r)
# x,h=腰、lean=前かがみ、nf/ff=手前・奥の足、b=弓を持つ手(肩から)、ba=弓の向き、dr=引きしぼり、hand=もう片方の手(Noneで弦)、hd=頭、n=背中の矢の数、ar=つがえた矢
D=dict(x=0,h=22,lean=8,nfx=-7,nfy=0,ffx=8,ffy=0,bx=13,by=7,ba=14,dr=0,hx=5,hy=13,s=0,hd=8,n=5,ar=0,eye=.4,cape=0,held=0,ha=0)
def Q(**k): d=dict(D);d.update(k);return d
def bone_arrow(A,tail,ang,L=21,fresh=1):
    a=math.radians(ang);R=lambda u,v=0:(tail[0]+u*math.cos(a)-v*math.sin(a),tail[1]+u*math.sin(a)+v*math.cos(a))
    A.put(WOOD,[[P(R(0),.55),P(R(L-3),.5)]],rad=.8,drop=.3)
    A.put(FEA,polys=[[R(0,0),R(-1.8,-1.5),R(.4,-1.2),R(2.2,-1.6),R(5,0)],[R(0,0),R(-1,1.5),R(1.4,1.1),R(3,1.5),R(5,0)]],rad=.8,lines=.2,drop=.2)
    A.put(IRON,polys=[[R(L-4,-1.6),R(L+1.4,0),R(L-4,1.6),R(L-3,0)]],rad=.8,drop=.2)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean'])
    T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))      # u=前、v=上
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=1.8,blot=.6,blotc=ROT,grit=.1),**k))
    mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.1);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    sho=T(1,20);neck=T(2,22.5);bh=(sho[0]+p['bx'],sho[1]+p['by']);ba=math.radians(p['ba']);dr=p['dr']
    B=lambda u,v:(bh[0]+u*math.cos(ba)+v*math.sin(ba),bh[1]+u*math.sin(ba)-v*math.cos(ba))     # 弓：u=前、v=上
    string=B(-4.5-dr*13,0)
    # 奥の足
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,G-1.6-fy);o=(hip[0]+(1.5 if far else -1),hip[1]);k=bend(o,f,12.2,12.2,-1)
        S_([[P(o,3.2),P(mid(o,k,.5),2.6),P(k,1.8)]],sh);S_([[P(k,1.9),P(mid(k,f,.35,-.4),2.1),P(f,1.15)]],sh);A.tint((226,214,186),.5,[[P(k,1.0)]*2],blur=.5)
        S_([[P(f,1.35),P((f[0]+2.6,f[1]+.4),1.1),P((f[0]+5,f[1]+.9),.7)]],sh)
        for t in(.35,.55,.75): q=mid(k,f,t);A.put(CLO2,[[P((q[0]-2.1,q[1]-.4),.55),P((q[0]+2.1,q[1]+.5),.55)]],shade=1.5*sh,drop=.4,rad=.8)
    # 背中のマント（奥）
    c=p['cape'];A.put(CLO2,polys=[[T(-3,21),T(2,20),T(1,2),T(-2,-10),T(-5-c*.5,-13),T(-6-c,-9),T(-8-c*1.4,-14),T(-9-c,-5),T(-7-c*.4,8)]],rad=2,lines=.18,ang=80)
    # 背中にささった矢
    for i in range(int(round(p['n']))):
        u,v,an=((-4,17,28),(-5,13,8),(-4,19.5,46),(-5.4,9.5,-6),(-3,21,62))[i];tip=T(u+3,v);L=15;r=math.radians(an);bone_arrow(A,(tip[0]-math.cos(r)*L,tip[1]-math.sin(r)*L),an,L)
    leg(p['ffx'],p['ffy'],True)
    # 弓を持つうで（奥）
    e=bend(sho,bh,9.4,9.4,1);S_([[P(add(sho,(1.5,.5)),2.3),P(mid(sho,e,.5),1.9),P(e,1.4)]],.6);S_([[P(e,1.5),P(mid(e,bh,.4),1.6),P(bh,1.0)]],.68)
    leg(p['nfx'],p['nfy'],False)
    # 胴：やせて、あばらの半分がぬき取られている
    S_([[P(T(0,0),3.7),P(T(.4,6),3.1),P(T(.8,13),4.4),P(T(.8,18),4.3),P(T(1,21),2.8)]],rad=3.2)
    A.tint((36,12,18),.95,polys=[[T(-1.5,17.6),T(4.4,17),T(4,9.6),T(-.6,9)]],blur=.35);A.tint(MEAT,.7,[[P(T(4.4,17.6),.7),P(T(4.6,10),.8)]],blur=.4)
    for i in(0,2): A.put(BONE,[[P(T(-1.6,16-i*2.6),.5),P(T(2,15.6-i*2.6),.6),P(T(4.6,14.4-i*2.6),.4)]],rad=1,drop=.4)
    for i in(1,): A.put(BONE,[[P(T(-1.6,16-i*2.6),.5),P(T(.4,15.6-i*2.6),.4)]],rad=1,drop=.4)     # 折れたあばら
    A.put(CLOAK,polys=[[T(-4,2.4),T(4,2.6),T(4.8,-4),T(3.2,-7.5),T(2.4,-4.6),T(.6,-10),T(-.8,-5.4),T(-2.6,-9.4),T(-5,-4)]],rad=2,lines=.2,ang=85,blot=.4,blotc=(46,34,36))
    A.put(WOOD,[[P(T(-4,2.6),.8),P(T(4.2,2.8),.8)]],rad=.8,shade=.7)
    # 弓：背骨の にぎりと、あばらを つないだ うで
    for s in(1,-1):
        A.put(BONE,[[P(B(.4,0),1.35),P(B(1.8+dr*-.6,s*6),1.25),P(B(.2-dr*2.6,s*12),1.0),P(B(-4-dr*3.4,s*16.5),.6),P(B(-3.6-dr*3.2,s*18.4),.35)]],rad=1.4,blot=.3,blotc=(130,80,54),drop=.4)
        for t in(3.4,8.6,13): A.put((120,46,42),[[P(B(2.4-t*.1-dr*t*.12-(t>10)*2,s*t),.4),P(B(-.6-t*.08-dr*t*.12-(t>10)*2.0,s*(t+.3)),.4)]],drop=.2,rad=.6)
        A.put((214,170,150),[[P(B(-4-dr*3.4,s*16.5),.24),P(string,.24)]],drop=0,rad=.5,shade=1.2)
    for v in(-3,-1,1,3): A.put(BONE,[[P(B(-.6,v),.8),P(B(1.9,v+.2),.65)]],rad=1,drop=.5,shade=.9)
    S_([[P(bh,1.6),P(B(1.6,.8),1.2)]],.8)
    if p['ar']: bone_arrow(A,string,p['ba'],22)
    # 弦を引くうで（手前）
    h=string if not p['s'] else (sho[0]+p['hx'],sho[1]+p['hy'])
    s0=T(-.6,19);e=bend(s0,h,9.4,9.4,1 if h[1]>s0[1]-3 else -1)
    S_([[P(s0,2.8),P(mid(s0,e,.5),2.2),P(e,1.6)]],1.05);S_([[P(e,1.7),P(mid(e,h,.4),1.8),P(h,1.1)]],1.1);S_([[P(h,1.55),P(add(h,(1.2,.8)),1.0)]],1.1)
    for t in(.4,.62,.84): q=mid(e,h,t);A.put(CLO2,[[P((q[0]-1.2,q[1]-1.3),.5),P((q[0]+1.0,q[1]+1.4),.5)]],shade=1.6,drop=.3,rad=.8)
    if p['held']: r=math.radians(p['ha']);bone_arrow(A,(h[0]-math.cos(r)*5,h[1]-math.sin(r)*5),p['ha'],20)
    # 肩の ぼろ布
    A.put(CLOAK,polys=[[T(-4.8,20),T(-1,24),T(4,22.6),T(6,19),T(4.6,16.5),T(3,18),T(1.2,14.6),T(-1,17.4),T(-3.4,13.6),T(-5.4,16.4)]],rad=2.2,lines=.2,ang=70,blot=.4,blotc=(48,36,38),drop=.6)
    # 頭：首にひもでしばった、しみだらけの布ぶくろ。片目の所だけ穴
    r=math.radians(p['hd']);n1=add(neck,(1.6,-3));R=lambda x,y:(n1[0]+x*math.cos(r)-y*math.sin(r),n1[1]+x*math.sin(r)+y*math.cos(r))
    S_([[P(neck,2.0),P(n1,1.8)]],.7)
    A.put(SACK,[[P(R(.4,.4),2.7),P(R(.4,-4),4.7),P(R(1.4,-6),4.5),P(R(-.6,-8.6),3.2)]],[[R(-3.4,-9),R(-4.6,-12.6),R(-1.6,-11.4),R(.4,-13),R(2,-10)]],rad=3.6,lines=.1,ang=80,blot=.45,blotc=SACK2,grit=.16)
    A.tint((60,40,36),.6,[[P(R(-3.4,-10),.3),P(R(-1.4,-6.6),.35),P(R(-2.2,-2),.25)],[P(R(1,-10),.25),P(R(1.2,-8),.3)]],blur=.25)
    A.tint((112,26,28),.85,[[P(R(3.2,-1.6),1.5),P(R(4.0,.4),1.0)],[P(R(4.2,-3.4),.8),P(R(4.0,.6),.6)]],blur=.7)      # 口のあたりの血
    A.tint(BLK,.8,[[P(R(1.6,-1.8),.3),P(R(5.2,-1.4),.35)]],blur=.15)
    for i in range(4): A.tint((50,34,30),.9,[[P(R(1.8+i*1.0,-2.7),.2),P(R(2+i*1.0,-.7),.2)]],blur=.08)          # ぬい目の口
    A.put(BLK,[[P(R(3.0,-5.4),1.75),P(R(4.1,-5.3),1.6)]],drop=0)
    A.put(WOOD,[[P(R(-2.4,.8),.7),P(R(3.4,1.2),.7)]],drop=.5,rad=.8,shade=.9);A.put(WOOD,[[P(R(2.6,1.2),.5),P(R(3.2,4),.45),P(R(2.4,6),.35)]],drop=.3,rad=.7)
    im=A.finish((1.0,.99,.97),.58)
    e=R(3.6,-5.4);o=p['eye'];col=(255,72,40) if o>.6 else (196,120,60);px(im,e,col)
    if o>.6: px(im,(e[0]+1,e[1]),(255,190,120));px(im,(e[0]-1,e[1]),(150,24,20))
    return Image.fromarray(im,'RGBA')
idle=[Q(),Q(h=21.5,hd=12,ba=18,by=8),Q(h=21.2,hd=15,ba=20,by=8.4),Q(h=21.5,hd=11,ba=17,by=8)]
nock=[Q(ar=1,s=0,dr=.1,bx=15,by=4,ba=8,eye=.7),Q(ar=1,bx=17,by=1,ba=0,dr=.5,lean=2,nfx=-9,ffx=9,h=21,hd=0,eye=.8),Q(ar=1,bx=18,by=0,ba=0,dr=1,lean=-2,nfx=-10,ffx=10,h=20.4,hd=-2,eye=1),Q(ar=1,bx=18,by=.4,ba=0,dr=1,lean=-3,nfx=-10,ffx=10,h=20.2,hd=-2,eye=1)]
loose=[Q(bx=18,by=1,ba=4,dr=-.1,s=1,hx=-9,hy=3,lean=-4,nfx=-10,ffx=10,h=20.4,hd=-2,eye=1),Q(bx=17,by=4,ba=12,s=1,hx=-6,hy=8,lean=2,nfx=-8,ffx=9,h=21,eye=.6)]
sky=[Q(ar=1,bx=16,by=-4,ba=-34,dr=.5,lean=-8,nfx=-10,ffx=9,h=20.4,hd=-20,eye=.8),Q(ar=1,bx=17,by=-7,ba=-38,dr=1,lean=-12,nfx=-11,ffx=9,h=20,hd=-26,eye=1),Q(bx=17,by=-6,ba=-34,dr=-.1,s=1,hx=-8,hy=5,lean=-10,nfx=-11,ffx=9,h=20,hd=-26,eye=1)]
pull=[Q(s=1,hx=-10,hy=-4,lean=18,h=20,hd=22,n=5,by=10,ba=40,eye=.4),Q(s=1,hx=-13,hy=-7,lean=24,h=19,hd=30,n=5,by=11,ba=46,eye=.2),Q(s=1,hx=-17,hy=-10,lean=12,h=20,hd=-20,n=4,by=9,ba=36,held=1,ha=30,eye=1),Q(s=1,hx=-14,hy=-12,lean=6,h=21,hd=-10,n=4,by=8,ba=26,held=1,ha=10,eye=.8)]
stab=[Q(s=1,hx=-12,hy=-9,held=1,ha=8,lean=-10,h=20.6,nfx=-10,ffx=7,by=9,bx=6,ba=30,hd=-6,n=4,eye=1),Q(s=1,hx=18,hy=5,held=1,ha=12,lean=24,h=18,nfx=-14,ffx=13,by=8,bx=-4,ba=60,hd=6,n=4,eye=1,cape=5)]
hop=[Q(lean=22,h=17,nfx=-8,ffx=7,by=10,ba=30,eye=.8),Q(lean=-4,h=25,nfx=2,nfy=6,ffx=11,ffy=9,by=2,bx=16,ba=0,dr=.6,ar=1,eye=1,cape=-6,hd=0)]
empty=[Q(n=0,s=1,hx=5,hy=9,lean=16,h=17,nfx=-9,ffx=8,hd=26,by=11,ba=44,eye=.4),Q(n=0,s=1,hx=6,hy=7,lean=22,h=16,nfx=-9,ffx=8,hd=34,by=12,ba=50,eye=.2),Q(n=0,s=1,hx=13,hy=0,lean=-6,h=18,nfx=-9,ffx=8,hd=-30,by=10,ba=30,held=1,ha=-30,eye=1)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('ar','s','held','n') else a[k] for k in a}
walk=[Q(nfx=-9,ffx=9,h=21.4),Q(nfx=-3,nfy=3,ffx=3,h=22.4,by=6),Q(nfx=5,nfy=2,ffx=-4,h=22.2,ba=17),Q(nfx=9,ffx=-9,h=21.4),Q(nfx=3,ffx=-3,ffy=3,h=22.4,by=6),Q(nfx=-4,ffx=5,ffy=2,h=22.2,ba=17)]
hurt=[Q(lean=-20,h=20,x=-3,hd=-26,s=1,hx=-6,hy=12,by=12,bx=11,ba=44,eye=.2),Q(lean=-6,h=20.6,x=-1,hd=10,s=1,hx=-4,hy=12,by=9,ba=26)]
death=[hurt[0],Q(lean=14,h=14,hd=30,s=1,hx=4,hy=12,bx=12,by=12,ba=60,nfx=-10,ffx=6,eye=.2),Q(lean=52,h=7,x=4,hd=60,s=1,hx=10,hy=6,bx=15,by=6,ba=86,nfx=-14,ffx=-5,eye=0),Q(lean=80,h=4.5,x=6,hd=80,s=1,hx=14,hy=2,bx=17,by=1,ba=94,nfx=-19,ffx=-14,eye=0)]
ANIMS=dict(idle=(4,1,idle),walk=(8,1,walk),aim=(9,0,[nock[0],nock[1],M_(nock[1],nock[2]),nock[2],nock[3],nock[2],nock[3]]),loose=(8,0,[loose[0],loose[1],idle[0]]),
 sky=(8,0,[M_(nock[1],sky[0]),sky[0],M_(sky[0],sky[1]),sky[1],sky[1],sky[2],sky[2]]),pull=(8,0,[pull[0],pull[1],pull[2],pull[3]]),
 stab=(10,0,[pull[2],stab[0],stab[0],stab[0],stab[1],stab[1],M_(stab[1],pull[3])]),hop=(8,0,hop),
 empty=(5,1,[empty[0],empty[1],empty[0],dict(empty[1],hd=40)]),refill=(6,0,[empty[2],empty[2]]),hurt=(10,0,hurt),death=(8,0,death))
def save():
    # 背中の矢の数ごとに、同じ動きを作る（名前のうしろの _3〜_0 が、残りの矢の数。4本のときは何もつけない）
    al={}
    for n in(4,3,2,1,0):
        for k,(f,l,ps) in ANIMS.items(): al[k+('' if n==4 else '_%d'%n)]=(f,l,[fig(dict(p,n=n-(k in('aim','sky','stab')))) for p in ps]) if n or k not in('aim','sky','stab','pull') else al[k+'_1']
    sheet(os.path.join(HERE,'..','..','..'),'bone_archer',al,16)
    A=Parts(28,9);bone_arrow(A,(3,4),0,20);Image.fromarray(A.finish((1,.99,.97),.58),'RGBA').save(os.path.join(HERE,'..','..','..','assets','sprites','bone_arrow.png'))
if __name__=='__main__': save()
