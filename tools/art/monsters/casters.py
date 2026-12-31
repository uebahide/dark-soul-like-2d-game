"""魔法を使う敵3種：癒やし手「血糸の看護尼」・魔術師「三つ火の魔導師」（ワールドごとに衣がかわる3枚）・召喚士「門を背おう召喚士」。
動きは scripts/enemies/ の blood_nurse.gd・three_fire_mage.gd・gate_summoner.gd。
使い方：python3 casters.py [healer|mage|summoner …]（なければ全部）／python3 casters.py show 出力先.png 名前"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from slim import *
W,H,G,CX=150,112,102,72
BLK=(8,6,12);GOLD=(214,168,84);GOLDD=(120,84,40);WOOD=(120,82,54);WOODD=(58,36,28);STE=(196,204,220);STD=(90,96,120);RED=(206,30,44);REDD=(96,12,28);SK=(176,160,150)
def star(q,r,n=8,k=.35,a=0): return [X(q,a+i*180/n,r if i%2==0 else r*k) for i in range(2*n)]
def robe(b,c,d,w0,w1,sh=1,back=0,n=7,rag=3,lines=.26):
    """腰から床までの衣。すそは ちぎれている"""
    A,T,p=b.A,b.T,b.p;f=p['fl'];g=b.G-1
    hem=[(b.hip[0]-w1-f*1.6+(2*w1+f*.6)*i/n,g-(i%2)*rag-(abs(i-n/2)<1)*1.) for i in range(n+1)]
    A.put(c,polys=[[T(-w0,6),T(-w0-1,0)]+hem+[T(w0+1,0),T(w0,6)]],rad=3,shade=sh,lines=lines,ang=88,blot=.5,blotc=d)
    for i in range(1,n,2): A.tint(d,.8,[[P(T(-w0+2*w0*i/n,2),.4),P((hem[i][0]+.6,hem[i][1]-2),1)]],blur=.6)
    return hem
# ───────── 癒やし手
WH=(214,206,196);WHD=(128,108,104);HAB=(62,54,72);HABD=(24,20,34)
def needle(A,h,an,l=30,sh=1):
    """かまのような 大きな ぬい針"""
    pts=[X(X(h,an,t*l-7),an-90,9*math.sin(t*math.pi*.5)**2*1.0) for t in [i/8 for i in range(9)]]
    A.put(STE,[[P(q,1.25-.95*i/8) for i,q in enumerate(pts)]],rad=1,shade=1.2*sh);A.put(STE,[[P(X(pts[0],an+180,1),1.7)]*2],rad=.9,shade=sh);A.put(BLK,[[P(X(pts[0],an+180,1),.7)]*2],rad=.4,drop=0)
    return pts
def healer(p):
    b=Body(p,W,H,G,CX);A,T,R=b.A,b.T,b.R;f=p['fl'];c=p['k']
    # 背中の糸車
    o=T(-10,13);r=11.5
    A.put(WOOD,[[P(X(o,a,r),1.5) for a in range(0,361,20)]],rad=1.2,shade=.75,blot=.5,blotc=WOODD)
    for a in range(0,180,45): A.put(WOOD,[[P(X(o,a+p['spin'],r),.8),P(X(o,a+180+p['spin'],r),.8)]],rad=.8,shade=.7)
    A.put(RED,[[P(X(o,a,7.4),2.3) for a in range(0,361,24)]],rad=1.8,shade=.9,lines=.8,ang=p['spin'],blot=.5,blotc=REDD);A.put(GOLD,[[P(o,1.9)]*2],rad=1.2)
    b.arm(1,HAB,HABD,SK)
    hem=robe(b,HAB,HABD,5.5,11.5)
    A.put(HAB,[[P(T(0,2),5.2),P(T(0,10),4.4),P(T(0,18),5),P(T(1,21),3.4)]],rad=3.4,lines=.2,ang=88,blot=.5,blotc=HABD)
    # 血のついた前かけ
    ap=[T(-1,15),T(6,15),T(6.4,3),(b.hip[0]+10.5-f*.6,G-9),(b.hip[0]+6-f*.8,G-6),(b.hip[0]+1-f*.9,G-10),T(-1.4,3)]
    A.put(WH,polys=[ap],rad=2,lines=.22,ang=88,blot=.55,blotc=WHD,shade=1.02);A.tint(RED,.75,[[P((b.hip[0]+5,G-20),2.6),P((b.hip[0]+7,G-14),1.5)],[P(T(3,8),1.4),P(T(4,5),.7)]],blur=.9)
    A.put(WHD,[[P(T(-5,3.4),.9),P(T(5.8,3.8),.9)]],rad=.8)
    # 白い大きな えり
    A.put(WH,polys=[[T(-6,20),T(-5,16.4),T(1,14.4),T(6.6,16.4),T(6,20.4),T(0,22)]],rad=1.8,lines=.15,ang=20,blot=.4,blotc=WHD)
    # 顔：黒い布と 赤い ぬい目
    A.put(HABD,[[P(R(0,-1),4.4),P(R(.6,2.6),3.6)]],rad=3,shade=1.25);A.put((40,34,50),polys=[[R(1,-3.4),R(4.8,-2.4),R(5,3.6),R(2,6),R(.4,3)]],rad=1.4,lines=.3,ang=85)
    for k in range(4): z=R(1.4+k*1.1,2.6-abs(k-1.5)*.5);A.tint(RED,1,[[P(add(z,(-.4,-1)),.32),P(add(z,(.4,1)),.32)]],blur=.1)
    A.tint(RED,1,[[P(R(1.2,2.6),.3),P(R(4.8,2.2),.3)]],blur=.1);A.tint((255,90,80),1,[[P(R(3.2,-1),.75)]*2],blur=.25)
    # つばさのような 白い頭巾
    A.put(WH,polys=[[R(-1,-5),R(-9,-10),R(-19,-7.6),R(-14,-4),R(-5,-1.4)]],rad=1.8,shade=.82,lines=.2,ang=10,blot=.4,blotc=WHD)
    A.put(WH,[[P(R(-1.6,-2.6),4.2),P(R(1.4,-3.8),3.2)]],polys=[[R(-5,-1),R(-4.6,6),R(-1.6,4),R(-.4,-1)]],rad=2.4,lines=.15,ang=80,blot=.4,blotc=WHD)
    A.put(WH,polys=[[R(-3,-5.4),R(4,-7.4),R(12,-12),R(19,-8.6),R(12,-5.6),R(5,-3.4)]],rad=1.8,lines=.2,ang=-14,blot=.35,blotc=WHD,shade=1.08)
    n=needle(A,b.hn,p['wa']);b.arm(0,HAB,HABD,SK,lambda e,h,s:A.put(WH,[[P(mid(e,h,.55),2.1),P(mid(e,h,.8),2)]],rad=1,shade=s,blot=.4,blotc=WHD))
    im=A.finish((1,.98,1.03),lift=.42);p['_']=dict(wheel=o,eye=X(n[0],p['wa']+180,1),hand=b.hf,tip=n[-1]);return Image.fromarray(im,'RGBA')
# ───────── 魔術師
CO=(52,58,104);COD=(20,20,48);CL=(116,52,70)
FI=(255,150,50);IC=(150,220,255);TH=(255,236,120)
def staff(A,h,an,sh=1):
    a=X(h,an+180,26);t=X(h,an,24);A.put(WOODD,[[P(a,.9),P(mid(a,t,.5,.6),1.2),P(t,1.1)]],rad=1,shade=1.25*sh,blot=.5,blotc=BLK)
    c=X(t,an,6);A.put(GOLD,[[P(X(c,x,6),.95) for x in range(0,361,20)]],rad=.9,shade=sh);A.put(GOLD,[[P(X(c,an-90,6),.9),P(X(c,an-60,11),.3)],[P(X(c,an+90,6),.9),P(X(c,an+60,11),.3)],[P(X(c,an,6),1),P(X(c,an,11.5),.3)]],rad=.8,shade=sh);return c
def mage(p):
    b=Body(p,W,H,G,CX);A,T,R=b.A,b.T,b.R;f=p['fl']
    A.put(COD,polys=[[T(-5,20),(b.hip[0]-13-f*2.6,G-12),(b.hip[0]-17-f*3.4,G-3),(b.hip[0]-9-f*2,G-6),(b.hip[0]-4,G-2),T(3,10)]],rad=2.6,shade=1.1,lines=.25,ang=80)
    b.arm(1,CO,COD,SK,lambda e,h,s:A.put(CO,polys=[[X(e,0,2.4),X(h,-60,2.6),X(h,100,8),X(e,110,4)]],rad=1.6,shade=s,lines=.3,ang=80,blot=.5,blotc=COD))
    robe(b,CO,COD,5,10.5,n=7,rag=4)
    A.put(CL,polys=[[T(1,4),T(5,4),(b.hip[0]+8-f*.6,G-6),(b.hip[0]+4.5-f*.8,G-3),(b.hip[0]+2-f*.8,G-8)]],rad=1.4,lines=.3,ang=88,blot=.5,blotc=COD)
    A.put(CO,[[P(T(0,2),4.8),P(T(0,10),3.9),P(T(.4,18),5.2),P(T(1,21),3.6)]],rad=3.2,lines=.2,ang=88,blot=.5,blotc=COD)
    A.put(GOLD,[[P(T(-4.6,4),1),P(T(5,4.4),1)],[P(T(2,18),.6),P(T(2.6,5),.6)]],rad=.8);A.put(CL,[[P(T(3.4,1),2.4),P(T(3.4,-2.4),2.4)]],rad=1.2,blot=.5,blotc=BLK);A.put(GOLD,[[P(T(3.4,-.6),.8)]*2],rad=.6)
    # 高い えり
    A.put(CO,polys=[[T(-6.6,17),T(-8.4,25),T(-3,23),T(3,20.4),T(7.4,24),T(7,17)]],rad=1.8,lines=.2,ang=70,blot=.4,blotc=COD,shade=1.12);A.put(GOLD,[[P(T(-6.8,17.4),.6),P(T(-8.4,24.8),.5)],[P(T(7,17.4),.6),P(T(7.4,23.8),.5)]],rad=.6)
    # 顔はない：帽子の下の やみに 三つの火
    A.put(BLK,[[P(R(.4,-.4),4.4),P(R(1,2.4),3.4)]],rad=2,shade=.8,drop=0)
    for (x,y),c in zip(((-.2,.8),(2.2,-1),(4,1.2)),(FI,TH,IC)): A.tint(c,1,[[P(R(x,y),1.05)]*2],blur=.35)
    A.put(COD,polys=[[R(-14,-1),R(-7,-4.6),R(4,-5.6),R(14,-2.6),R(8,-1.6),R(0,-2),R(-7,-.6)]],rad=1.6,shade=1.5,lines=.2,ang=5)
    A.put(CO,polys=[[R(-6.4,-3.6),R(-4,-10),R(-6,-16),R(-13,-21),R(-19-f,-19),R(-13,-24.5),R(-3,-22),R(2.6,-13),R(6,-4.4)]],rad=2.6,lines=.22,ang=75,blot=.5,blotc=COD,shade=1.1);A.put(GOLD,[[P(R(-6,-4.6),1.1),P(R(0,-6),1.2),P(R(5.6,-5),1.1)]],rad=.9)
    A.put(GOLD,polys=[star(R(1.6,-6),2.8,4)],rad=.7)
    c=staff(A,b.hn,p['wa']);b.arm(0,CO,COD,SK,lambda e,h,s:(A.put(CO,polys=[[X(e,-90,2.4),X(h,-80,2.8),X(h,95,9),X(e,100,4)]],rad=1.8,shade=s,lines=.3,ang=80,blot=.5,blotc=COD),A.put(GOLD,[[P(X(h,-80,2.6),.5),P(X(h,95,8.6),.5)]],rad=.5,shade=s)))
    im=A.finish((.98,.99,1.06),lift=.42);p['_']=dict(top=c,hand=b.hf,head=b.hc);return Image.fromarray(im,'RGBA')
# ───────── 召喚士
MO=(96,92,72);MOD=(40,36,32);GH=(110,255,200);IRON=(74,78,92)
def summoner(p):
    b=Body(p,W,H,G,CX);A,T,R=b.A,b.T,b.R;f=p['fl'];o=p['k'];tilt=p['lean']*.28
    # 背おった門
    B=T(-11,-8);D=lambda x,y:(B[0]+x*math.cos(math.radians(tilt))-y*math.sin(math.radians(tilt)),B[1]+x*math.sin(math.radians(tilt))+y*math.cos(math.radians(tilt)))
    arch=lambda w,h,top:[D(-w,0),D(-w,-h)]+[D(-w*math.cos(t),-h-top*math.sin(t)**.8) for t in [i*math.pi/10 for i in range(1,5)]]+[D(0,-h-top-2.5)]+[D(w*math.cos(t),-h-top*math.sin(t)**.8) for t in [i*math.pi/10 for i in range(4,0,-1)]]+[D(w,-h),D(w,0)]
    A.put(IRON,polys=[arch(13.5,34,13)],rad=2.4,blot=.5,blotc=(40,40,52),grit=.2,shade=.95);inner=arch(10,33,10.5)
    if o<.3:
        A.put(WOOD,polys=[inner],rad=1.6,blot=.6,blotc=WOODD,lines=.45,ang=90+tilt,shade=.9);A.tint(BLK,1,[[P(D(0,0),.5),P(D(0,-44),.5)]],blur=.1)
        for y in(-8,-28): A.put(IRON,[[P(D(-9.6,y),1),P(D(-1.6,y),.8)],[P(D(9.6,y),1),P(D(1.6,y),.8)]],rad=.8)
        A.put(GOLD,[[P(X(D(-3,-18),a,1.7),.5) for a in range(0,361,40)],[P(X(D(3,-18),a,1.7),.5) for a in range(0,361,40)]],rad=.5)
    else:
        A.put((14,34,40),polys=[inner],rad=.6,shade=1.1);A.tint(GH,.95,[[P(D(0,-6),4),P(D(0,-34),4.6)]],blur=3.4);A.tint((225,255,240),.9,[[P(D(0,-10),1.4),P(D(0,-32),1.8)]],blur=1.8)
        for s in(-1,1): A.put(WOOD,polys=[[D(s*10,0),D(s*10,-33),D(s*8.4,-39),D(s*(10+8*o),-43),D(s*(10+9*o),3)]],rad=1.4,blot=.6,blotc=WOODD,lines=.45,ang=90,shade=.8 if s<0 else 1.05)
    A.put(IRON,[[P(D(-13,-34),1.3),P(D(-15.4,-41),.4)],[P(D(13,-34),1.3),P(D(15.4,-41),.4)],[P(D(0,-48),1.4),P(D(0,-56),.4)]],rad=.9)
    b.arm(1,MO,MOD,(120,132,116))
    robe(b,MO,MOD,5.5,11.5,n=8,rag=5,lines=.4)
    A.put(MO,[[P(T(-.6,2),5),P(T(-1.6,10),5.2),P(T(-1,18),5.8),P(T(1,21),3.6)]],rad=3.6,lines=.36,ang=86,blot=.6,blotc=MOD)
    # くさりと 帯のかぎ
    for k in range(9): q=mid(T(-6,20),T(5,5),k/8);A.put(IRON,[[P(q,1)]*2],rad=.7,shade=1.5)
    for i,x in enumerate((-3,0,3)): q=T(x,1);e=(q[0]-f*.4,q[1]+6+i%2*2);A.put(GOLD,[[P(q,.5),P(e,.5)],[P(e,.5),P(add(e,(1.8,0)),.5)],[P(X(q,a,1.4),.4) for a in range(0,361,60)]],rad=.5)
    # しかの骨の面と 枝のような角
    for s,sh in((1,.65),(-1,1)):
        r=R(1-s*1.2,-5);m=R(-3-s*3.5,-13);e=R(1-s*5,-21);A.put((186,170,138),[[P(r,1.4),P(m,1.2),P(e,.4)],[P(mid(r,m,.6),1),P(R(5-s*2,-14),.35)],[P(m,1),P(R(-9-s*2,-17),.35)],[P(mid(m,e,.5),.8),P(R(5-s*4,-20.5),.3)]],rad=1,shade=sh,blot=.5,blotc=(110,86,62))
    A.put(MO,[[P(R(-1.6,-.6),4.9),P(R(-1.4,3),4.6)]],rad=2.8,lines=.36,ang=80,blot=.6,blotc=MOD)
    A.put((212,200,168),polys=[[R(-.6,-4),R(3.6,-4),R(6.6,1),R(9.4,6.4),R(7.4,8),R(4,6),R(1,3.4)]],rad=1.8,blot=.45,blotc=(130,108,80),grit=.16);A.put(BLK,[[P(R(3.4,-.6),1.3)]*2,[P(R(8,5.6),.5)]*2],rad=.5,drop=0);A.tint(GH,1,[[P(R(3.6,-.5),.8)]*2],blur=.25)
    # 呼び鈴
    h=b.hn;an=p['wa'];q=X(h,an,4);A.put(WOODD,[[P(h,1),P(q,1)]],rad=.8,shade=1.3);A.put(GOLD,polys=[[X(q,an-90,1.6),X(X(q,an,6),an-90,3),X(X(q,an,8.6),an-90,5),X(X(q,an,8.6),an+90,5),X(X(q,an,6),an+90,3),X(q,an+90,1.6)]],rad=1.6,blot=.4,blotc=GOLDD);A.put(GOLDD,[[P(X(q,an,9.6),1.2)]*2],rad=.8)
    b.arm(0,MO,MOD,(150,160,140),lambda e,h,s:A.put(MO,polys=[[X(e,-90,2.4),X(h,-80,2.4),X(h,100,7),X(e,100,4)]],rad=1.6,shade=s,lines=.4,ang=85,blot=.6,blotc=MOD))
    im=A.finish((1,1,1),lift=.42);p['_']=dict(bell=X(q,an,9),door=D(0,-20));return Image.fromarray(im,'RGBA')

def fallen(fn,k):
    """たおれる絵：姿を うしろへ かたむけながら、床へくずす"""
    def g(p):
        im=fn(p);a=k*78;piv=((CX-8)*HD,(G-2)*HD);r=im.rotate(a,Image.BICUBIC,center=piv);q=np.array(r).astype(float)
        if k>.5: q[...,3]*=(q[...,3]>90)
        y=np.array(Image.fromarray(q.astype('uint8'),'RGBA').getchannel('A'));low=np.nonzero(y.max(1)>100)[0].max();o=blank(W,H);o.alpha_composite(Image.fromarray(q.astype('uint8'),'RGBA'),(0,0),(0,max(0,low-G*HD+1)));return o
    return g
def moves(idle,walk,**more):
    """立つ4枚と歩く6枚は、もとの姿勢から作る"""
    I=[dict(idle,h=idle['h']+[0,.4,.8,.4][i],fl=idle['fl']+[0,.5,.2,-.5][i],hd=idle['hd']+[0,1,2,1][i]) for i in range(4)]
    Wk=[dict(walk,h=walk['h']+abs(math.sin(i/6*2*math.pi))*1.3,fl=walk['fl']+math.sin(i/6*2*math.pi)*1.1,na=(walk['na'][0]+math.sin(i/6*2*math.pi),walk['na'][1])) for i in range(6)]
    return dict(idle=(5,1,I),walk=(9,1,Wk),**more)
def ends(fn,h):
    d=dict(h,lean=10,hd=20,h=14)
    return [(fn,h)],[(fn,h),(fn,dict(d,h=13)),(fallen(fn,.45),d),(fallen(fn,.85),d),(fallen(fn,1),d)]
def make(fn,anims,h):
    a={n:(f,l,[(fn,p) for p in ps]) for n,(f,l,ps) in anims.items()};hu,de=ends(fn,h);a['hurt']=(9,0,hu+[(fn,dict(h,lean=0,hd=-4))]);a['death']=(8,0,de);return a
def _healer():
    i=Q(h=22,lean=5,na=(9,4),fa=(11,14),wa=62,fl=1.5,hd=6,spin=10);c=Q(h=22,lean=-4,na=(14,22),fa=(17,14),wa=-75,fl=-1,hd=-4,spin=40)
    a0=Q(h=19,lean=-8,na=(-5,17),fa=(11,14),wa=14,fl=0,hd=4,spin=20);a1=Q(h=17,lean=26,na=(20,14),fa=(6,12),wa=16,fl=5,hd=-6,x=5,spin=60);t0=Q(h=21,lean=-12,na=(-6,27),fa=(14,16),wa=-120,fl=-1,hd=2,spin=0);t1=Q(h=19,lean=18,na=(18,15),fa=(6,12),wa=30,fl=4,hd=0,x=3,spin=90)
    return moves(i,dict(i,lean=11,fl=3),heal=(8,1,[dict(c,spin=40+k*11.25,fl=-1+k%2*.6) for k in range(4)]),thrust=(12,0,[a0,a0,a1,dict(a1,x=6),dict(a0,x=2)]),throw=(10,0,[t0,t0,t1,dict(t1,x=2)])),Q(h=20,lean=-16,hd=-18,na=(12,14),fa=(12,20),wa=20,fl=-3)
def _mage(up=0):
    i=Q(h=22,lean=4,na=(11,12),fa=(12,8),wa=-84,fl=1.5,hd=3,y=up);c=Q(h=21,lean=10,na=(6,26),fa=(20,18),wa=-62,fl=3.5,hd=2,y=up);r=Q(h=21,lean=-4,na=(9,27),fa=(12,24),wa=-88,fl=-1,hd=-10,y=up)
    s0=Q(h=19,lean=-8,na=(-6,20),fa=(12,14),wa=-140,fl=0,hd=0,y=up);s1=Q(h=18,lean=22,na=(18,14),fa=(6,12),wa=-8,fl=5,hd=0,x=4,y=up)
    return moves(i,dict(i,lean=12,fl=4.5),raise_=(8,0,[dict(r,h=19,lean=6,na=(9,20)),r,dict(r,fl=.4)]),cast=(8,0,[dict(c,lean=-2,fa=(8,14)),c,dict(c,fl=4.4)]),slash=(12,0,[s0,s0,s1,dict(s1,x=5),dict(s0,x=2,lean=4)]),gone=(10,0,[dict(i,h=20,fl=3),dict(i,h=17,fl=5,lean=14,hd=12),dict(i,h=13,fl=7,lean=20,hd=20)])),Q(h=20,lean=-16,hd=-18,na=(12,14),fa=(12,20),wa=-60,fl=-3,y=0)
def _summoner():
    i=Q(h=19,lean=20,na=(11,8),fa=(9,4),wa=80,fl=1.5,hd=8,k=0);c=Q(h=20,lean=12,na=(13,29),fa=(14,16),wa=-70,fl=-1,hd=-6,k=0)
    s0=Q(h=18,lean=4,na=(-4,26),fa=(10,14),wa=-130,fl=0,hd=0,k=0);s1=Q(h=16,lean=32,na=(18,8),fa=(6,8),wa=40,fl=5,hd=4,k=0,x=4)
    return moves(i,dict(i,lean=25,fl=3),ring=(6,1,[dict(c,wa=-40),dict(c,wa=-100)]),open=(6,1,[dict(c,k=1,wa=-40),dict(c,k=1,wa=-100,fl=-.4)]),bash=(12,0,[s0,s0,s1,dict(s1,x=5),dict(s0,x=2,lean=14)])),Q(h=17,lean=-2,hd=-14,na=(12,14),fa=(12,18),wa=30,fl=-3,k=0)
CLOTH=dict(three_fire_mage=None,three_fire_sage=((36,96,104),(12,36,48),(150,120,70),(206,214,220)),three_fire_king=((108,44,104),(40,12,48),(226,190,110),(250,206,110)))
SHEETS=dict(blood_nurse=lambda:make(healer,*_healer()),three_fire_mage=lambda:make(mage,*_mage()),three_fire_sage=lambda:make(mage,*_mage()),three_fire_king=lambda:make(mage,*_mage(8)),gate_summoner=lambda:make(summoner,*_summoner()))
LIST=[]
def one(i): fn,p=LIST[i];return fn(dict(p))
if __name__=='__main__':
    import multiprocessing as mp
    ar=sys.argv[1:];show=ar[1] if ar[:1]==['show'] else None;names=ar[2:] if show else ar
    for n in names or SHEETS:
        if CLOTH.get(n): CO,COD,CL,GOLD=CLOTH[n]
        a=SHEETS[n]();a={k.strip('_'):v for k,v in a.items()};LIST[:]=[t for v in a.values() for t in v[2]];L=LIST
        with mp.get_context('fork').Pool() as pool: ims=pool.map(one,range(len(L)))
        if show:
            o=Image.new('RGB',(W*8*2,H*((len(L)+7)//8)*2),(52,54,66))
            for i,m in enumerate(ims): m=preview(m,2);o.paste(m,(i%8*W*2,i//8*H*2),m)
            o.save(show);continue
        it=iter(ims);sheet(os.path.join(HERE,'..','..','..'),n,{k:(f,l,[next(it) for _ in v]) for k,(f,l,v) in a.items()})
