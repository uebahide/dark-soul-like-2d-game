"""死神（reaper）＝魂刈り。長すぎる三本目のうでを持つ、ういている亡者。鎌は人の背骨と あばらでできている。
胸のかごに、うばった魂の火を入れている（_1 のついた動きは、魂をうばったあと）。動きは scripts/enemies/reaper.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,CX,CY=230,186,106,100
CLO=(64,60,78);CLOD=(22,20,32);CLOL=(112,106,128);BONE=(216,204,176);BOND=(120,98,74);SKIN=(150,146,140);SKD=(82,74,84);BLK=(5,4,9);BLADE=(188,194,204);MEAT=(140,34,42);FIRE=(120,220,255);GOLD=(140,112,66)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,y=0,lean=6,sway=0,a1=70,e1=30,a2=100,e2=40,a3=20,e3=-30,sk=60,hd=6,jaw=.1,soul=0,wrap=0,sx=0,sy=0)
# sk＝鎌の柄の向き（手から刃のほうへ）。a1/e1＝手前のうで（鎌）、a2＝奥のうで（鎌）、a3＝長い三本目のうで
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);o=(CX+p['x'],CY+p['y']);a=math.radians(p['lean']);T=lambda u,v:(o[0]+v*math.sin(a)+u*math.cos(a),o[1]-v*math.cos(a)+u*math.sin(a))      # v＝上
    mid=lambda a_,b,t:(a_[0]+(b[0]-a_[0])*t,a_[1]+(b[1]-a_[1])*t);X=lambda q,an,l:(q[0]+math.cos(math.radians(an))*l,q[1]+math.sin(math.radians(an))*l)
    C=lambda t=(),polys=(),sh=1,**k:A.put(CLO,t,polys,shade=sh,**dict(dict(rad=4,lines=.32,ang=86,blot=.55,blotc=CLOD,grit=.1,drop=.4),**k));B=lambda t,sh=1,**k:A.put(BONE,t,shade=sh,**dict(dict(rad=1.1,blot=.55,blotc=BOND,drop=.5),**k))
    s=p['sway']
    # 背中の長い三本目のうで
    def bonearm(q,an,el,l1,l2,sh,r=1.5):
        e=X(q,an,l1);b=an-el;h=X(e,b,l2);A.put(SKIN,[[P(q,r+.6),P(mid(q,e,.5),r*.9),P(e,r+.5)]],rad=1.6,shade=sh,blot=.6,blotc=SKD);A.put(SKIN,[[P(e,r+.5),P(mid(e,h,.4),r),P(h,r*.8)]],rad=1.5,shade=sh,blot=.6,blotc=SKD);B([[P(e,r+.7)]*2],sh)
        return h,b
    def fingers(h,b,sh,l=9):
        for j in range(4): g=b+(j-1.5)*20;m=X(h,g,l*.55);t=X(m,g+26,l*.6);A.put(SKIN,[[P(h,.8),P(m,.75),P(t,.35)]],rad=.8,shade=sh,blot=.5,blotc=SKD,drop=.4);A.put(BLK,[[P(mid(m,t,.7),.4),P(X(t,g+30,1.6),.15)]],rad=.4,shade=2)
    h3,b3=bonearm(T(-3,27),p['a3'],p['e3'],25,27,.62,1.7);fingers(h3,b3,.7,12)
    # 奥のうで
    h2,b2=bonearm(T(6,25),p['a2'],p['e2'],15,15,.6)
    # 衣：下はちぎれて、けむりのように消える
    tail=[T(-10,4),T(-13+s*.4,-12),T(-17+s,-27),T(-13+s*1.4,-24),T(-15+s*2,-41),T(-9+s*1.5,-31),T(-7+s*2.2,-50),T(-2+s*1.4,-33),T(1+s*2,-45),T(4+s*1.2,-28),T(9+s*1.4,-37),T(9+s*.6,-18),T(11,-4),T(10,6)]
    C(polys=[tail],sh=.85,rad=5)
    for i in range(5): u=-9+i*4.4;A.tint(CLOD,.75,[[P(T(u,6),.7),P(T(u-.6+s*.5,-12),1),P(T(u-1+s*1.2,-27),.6)]],blur=.6);A.tint(CLOL,.35,[[P(T(u+1.8,5),.4),P(T(u+1.4+s*.5,-12),.5),P(T(u+1+s*1.1,-24),.3)]],blur=.3)
    C([[P(T(0,-1),9),P(T(0,12),9.6),P(T(1,24),10)]],rad=7,sh=.95)
    # 胸のあばらのかご
    A.put(BLK,polys=[[T(-3,5),T(-4.4,14),T(-2,22),T(5,22),T(9,14),T(7,5)]],rad=1,drop=0)
    if p['soul']: A.tint((40,120,190),.95,[[P(T(2.6,12),4),P(T(3,17),2.6)]],blur=1.4);A.tint(FIRE,.95,[[P(T(2.4,10.6),2.4),P(T(3+s*.1,18),.5)]],blur=.6);A.tint((235,252,255),.95,[[P(T(2.4,10.4),1.1),P(T(2.6,13.4),.4)]],blur=.3)
    for i in range(5): B([[P(T(-3.6+abs(i-2)*.5,6+i*3.6),.7),P(T(3,4.6+i*3.6),.8),P(T(8.4-abs(i-2)*.7,7+i*3.6),.65)]],rad=.8)
    B([[P(T(3.2,4),.8),P(T(3.4,22),.9)]],.9,rad=.8)
    if p['soul']: A.tint(FIRE,.75,[[P(T(2.4,10.6),2.2),P(T(3+s*.1,19),.6)]],blur=.9);A.tint((235,252,255),.8,[[P(T(2.4,10.4),.9),P(T(2.6,14),.3)]],blur=.3)
    # 頭：ずきんの中の、のびた しゃれこうべ
    r=math.radians(p['hd']);c=T(4,36);R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r))
    C([[P(R(-3,-1),8.6),P(R(-2,5),8.4),P(T(0,25),9.6)]],polys=[[R(-9,-5),R(-13,-13),R(-3,-10)]],rad=5);A.put(BLK,polys=[[R(-1,-6.6),R(5.6,-6),R(7.4,0),R(6.4,8),R(2,10),R(-2,6)]],rad=1,drop=0)
    B([[P(R(2.4,-2),4.2),P(R(3.4,-.4),3.8)],[P(R(3,2),3),P(R(4.6,5),2)]],.95,rad=2.8);j=p['jaw'];B([[P(R(1.6,5.4+j*2),1.1),P(R(4,8+j*5),1.3),P(R(6.2,7.4+j*5),.9)]],.85)
    A.tint(BLK,.97,[[P(R(2.2,-1.6),1.35),P(R(2.6,-1),1.2)],[P(R(5.8,-1.6),1.05),P(R(6,-1),.9)],[P(R(4.6,1.6),.6),P(R(4.8,2.4),.5)]],blur=.15)
    if j>.3: A.put(BLK,polys=[[R(2,5),R(6.4,4.8),R(6.2,6.6+j*5),R(3,7+j*4)]],rad=.6,drop=0)
    for i in range(4): A.tint(BLK,.8,[[P(R(2.8+i*1.1,4.2),.22),P(R(2.8+i*1.1,5.8),.22)]],blur=.06)
    C([[P(R(-1,-7.6),2.2),P(R(4,-7.6),1.9),P(R(7.6,-3),1.4)]],rad=1.8,sh=1.15,drop=.7)
    # 手前のうでと鎌
    e1=X(T(-3,26),p['a1'],15);b1=p['a1']-p['e1'];h1=X(e1,b1,15);k=p['sk'];K=lambda u,v:(h1[0]+u*math.cos(math.radians(k))-v*math.sin(math.radians(k)),h1[1]+u*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    B([[P(K(-26,0),.9),P(K(-8,.8),1.1),P(K(14,-.6),1.1),P(K(36,0),1.3)]],.9)
    for i in range(17): u=-24+i*3.7;A.put(BONE,polys=[[K(u-1.1,-1.5),K(u+.6,-2.6),K(u+1.3,-1.3),K(u+1.2,1.5),K(u-1,1.7)]],rad=.9,shade=.85+(i%2)*.2,blot=.5,blotc=BOND,drop=.3)
    bl=[K(33,-2),K(37,8),K(35,20),K(28,32),K(17,41),K(25,38),K(35,31),K(42,20),K(44,8),K(41,-3)];A.put(BLADE,polys=[[tuple(z) for z in spline(bl+bl[:1],5)]],rad=1.8,blot=.4,blotc=(96,92,104),drop=.6)
    A.tint((248,250,255),.8,[[P(K(36,-1),.35),P(K(38.4,9),.4),P(K(36,20.6),.4),P(K(29,32),.35),P(K(19,40),.25)]],blur=.1);A.tint(MEAT,.8,[[P(K(24,36.6),1.3),P(K(33,28),1.5),P(K(38,18),.7)]],blur=.6)
    for i in range(4): B([[P(K(37+i*.6,-1+i*5),.8),P(K(42+i*.4,2+i*5),.7),P(K(45-i*.6,6+i*5),.25)]],.85,rad=.7)      # 刃をかかえる あばら
    C([[P(T(-3,27),4.6),P(X(T(-3,26),p['a1'],8),3.9),P(X(T(-3,26),p['a1'],13),4.4)]],rad=3,sh=1.05,ang=p['a1']);A.put(SKIN,[[P(e1,2),P(mid(e1,h1,.4),1.6),P(h1,1.3)]],rad=1.4,blot=.6,blotc=SKD)
    for z in(h1,): [A.put(SKIN,[[P(add(z,(-1+i*.9,-1.8)),.6),P(add(z,(-.6+i*.9,1.8)),.5)]],rad=.6,shade=1.1,drop=.4) for i in range(3)]
    A.put(SKIN,[[P(h2,1.4),P(X(h2,b2,2),1.2)]],rad=1,shade=.7)
    im=A.finish(lift=.42)
    # 下のほうは すけて消える
    for y in range(H*HD):
        q=(y/HD-(o[1]+20))/34
        if q>0: im[y,:,3]=(im[y,:,3]*max(0,1-q*.85)).astype('uint8')
    e=R(2.4,-1.4);f=R(5.9,-1.4);c1=((255,90,70),(255,220,190)) if p['soul']<2 else ((120,220,255),(240,252,255));px(im,e,c1[1]);px(im,f,c1[0]);px(im,add(e,(-1,0)),c1[0])
    return Image.fromarray(im,'RGBA')
idle=[Q(y=[0,-1,-2,-1][i],sway=[0,-1.4,-2,-1][i],a3=20+[0,4,8,4][i],e3=-34-[0,4,8,4][i],sk=-62,a1=60,e1=70,a2=70,e2=50) for i in range(4)]
idle=[dict(p,sk=-68) for p in idle]
reap=[Q(lean=-6,a1=-150,e1=-20,a2=-120,e2=0,sk=-168,a3=60,e3=-10,sway=-2,jaw=.2,x=-3),Q(lean=-10,a1=-160,e1=-24,a2=-130,e2=0,sk=-184,a3=70,e3=0,sway=-3,jaw=.4,x=-4),Q(lean=22,a1=-6,e1=6,a2=10,e2=6,sk=-16,a3=150,e3=20,sway=-6,jaw=.9,x=5),Q(lean=28,a1=44,e1=6,a2=56,e2=6,sk=42,a3=160,e3=20,sway=-7,jaw=.7,x=6),Q(lean=18,a1=66,e1=10,a2=76,e2=8,sk=78,a3=150,e3=10,sway=-4,jaw=.3,x=4)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('soul',) else a[k] for k in a}
# 魂をつかむ（snatch）：長いうでをのばす
sn=[Q(lean=-8,a3=-130,e3=-60,sk=-70,a1=60,e1=70,a2=70,e2=50,jaw=.6,sway=-1),Q(lean=18,a3=8,e3=4,sk=-60,a1=70,e1=70,a2=80,e2=50,jaw=1,sway=-6,x=6),Q(lean=20,a3=10,e3=2,sk=-60,a1=70,e1=70,a2=80,e2=50,jaw=1,sway=-6,x=8)]
eat=[Q(lean=-4,a3=-30,e3=-110,sk=-70,a1=60,e1=70,a2=70,e2=50,jaw=1.3,soul=2),Q(lean=-8,a3=-40,e3=-130,sk=-70,a1=60,e1=70,a2=70,e2=50,jaw=.4,soul=2,hd=-10)]
rise=[Q(lean=0,y=22,a1=100,e1=20,a2=100,e2=20,sk=-90,sway=0,a3=100,e3=0),Q(lean=-4,y=10,a1=80,e1=40,a2=90,e2=30,sk=-80,a3=60,e3=-20,jaw=.5)]
hurt=[Q(lean=-18,a1=20,e1=30,sk=-100,a3=-60,e3=-40,jaw=1.1,sway=4,x=-5,hd=-14)];tired=[Q(lean=24+i*2,y=6+i,a1=96,e1=10,a2=100,e2=6,sk=70,a3=96,e3=-8,jaw=.7-i*.3,hd=22,sway=-1+i) for i in range(2)]
death=[dict(hurt[0]),Q(lean=-24,y=4,a1=-40,e1=20,sk=-140,a3=-90,e3=-20,jaw=1.4,sway=5,hd=-24),Q(lean=10,y=14,a1=80,e1=10,sk=60,a3=80,jaw=1,hd=20,sway=1),Q(lean=40,y=26,a1=90,e1=6,sk=40,a3=90,jaw=.8,hd=40,sway=0)]
BASE=dict(idle=(5,1,idle),reap=(12,0,[M_(idle[0],reap[0]),reap[0],reap[0],reap[1],reap[1],reap[1],reap[2],reap[3],reap[4],reap[4]]),snatch=(10,0,[M_(idle[0],sn[0]),sn[0],sn[0],sn[0],sn[0],sn[1],sn[2],sn[2],sn[1]]),rise=(8,0,rise+[idle[0]]),tired=(4,1,tired),hurt=(8,0,[hurt[0],hurt[0]]),death=(6,0,death))
ANIMS=dict(BASE);ANIMS['eat']=(5,1,eat)
for n,(f,l,ps) in BASE.items(): ANIMS[n+'_1']=(f,l,[dict(p,soul=1) for p in ps])
def save(): sheet(os.path.join(HERE,'..','..','..'),'soul_reaper',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[2],reap[0],reap[1],reap[2],reap[3],reap[4],sn[0],sn[1],eat[0],rise[0],tired[0],hurt[0],death[1],death[3],dict(idle[1],soul=1)]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
