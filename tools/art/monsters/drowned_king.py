"""沈んだ都の王（boss_w2_king）。町といっしょに海にしずみ、いまも頭と両肩に その町をのせて立っている王。大剣は、大聖堂の塔。
外とうは海の水でできていて、中に町の人たちがういている。第2形態（_2）は、腰から下が うずまく水になる。動きは scripts/enemies/drowned_king.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=400,250,236,176
SK=(128,146,140);SKD=(44,56,78);AR=(96,112,120);ARD=(26,34,54);ARL=(190,176,128);GOLD=(204,160,84);GLD=(92,56,42);BLK=(5,7,14);ROCK=(116,116,118);ROD=(40,42,60);ROOF=(74,92,112);RFD=(22,30,50);WIN=(255,214,120);WA=(44,110,140);WAD=(10,34,66);WAL=(140,226,232);DEAD=(170,190,182);DED=(66,86,104);BE=(70,112,96);BED=(22,46,54);ST=(170,176,176);STD=(62,66,84);RED=(255,84,60);CY=(130,240,255);BONE=(214,206,180)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=56,lean=6,t=0.,r=(46,50),sw=-50,l=(-34,44),lf=(-20,0),rf=(24,0),j=.15,g=.5,two=0,win=.6,glow=0.,hd=0,al=1.,dead=0.,capew=0.,melt=0.,both=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));two=p['two'];EY=RED if two else CY
    M=lambda tt=(),polys=(),sh=1,**k:A.put(AR,tt,polys,shade=sh,**dict(dict(rad=6,blot=.5,blotc=ARD,grit=.24,drop=.6),**k))
    Go=lambda tt,sh=1,r=1.6:A.put(GOLD,tt,rad=r,shade=sh,blot=.5,blotc=GLD,grit=.18,drop=.4)
    def house(o,an,w_,h_,kind,sh=1,lit=1):
        """町の建物。kind 0=家 1=塔 2=鐘の塔"""
        b=math.radians(an);R=lambda x,y:(o[0]+x*math.cos(b)-y*math.sin(b),o[1]+x*math.sin(b)+y*math.cos(b))
        A.put(ROCK,polys=[[R(-w_/2,3),R(-w_/2,-h_),R(w_/2,-h_),R(w_/2,3)]],rad=1.8,shade=sh,blot=.5,blotc=ROD,grit=.3,drop=.55)
        rh=w_*(.7 if kind==0 else 1.5);A.put(ROOF,polys=[[R(-w_/2-1.4,-h_+.6),R(0,-h_-rh),R(w_/2+1.4,-h_+.6)]],rad=1.8,shade=sh*1.05,blot=.5,blotc=RFD,grit=.2,drop=.5)
        n=max(1,int(h_//7));on=p['win']*lit
        for z in range(n):
            for u in((-w_*.22,w_*.22) if w_>8 else (0,)):
                q=R(u,-h_+4.4+z*6.4);A.put(BLK,[[P(add(q,(0,-.9)),1.3),P(add(q,(0,1)),1.3)]],rad=.4,drop=0)
                if on>.15 and (z*3+int(u*7)+int(o[0]))%4!=0: A.put(EY if two else WIN,[[P(add(q,(0,-.6)),.8),P(add(q,(0,.8)),.8)]],rad=.4,shade=.8+.7*on,drop=0)
        if kind==2: q=R(0,-h_+5);A.put(BLK,[[P(q,3)]*2],rad=1,drop=0);Go([[P(add(q,(w*.8,-1)),1.4),P(add(q,(w*1.1,1.6)),2.1)]],1.15,1)
        if kind: Go([[P(R(0,-h_-rh),.9),P(R(0,-h_-rh-5),.6)]],1.1,.6)
    def sword(h,an,sh=1):   # 塔の大剣
        R=lambda x,y:(lambda b:(h[0]+x*math.cos(b)-y*math.sin(b),h[1]+x*math.sin(b)+y*math.cos(b)))(math.radians(an))
        if p['glow']>0: A.tint(CY,.55*p['glow'],[[P(R(14,0),13),P(R(100,0),9)]],blur=8)
        A.put(GLD,[[P(R(-20,0),2.6),P(R(8,0),2.8)]],rad=2,shade=sh,drop=.4);Go([[P(R(-22,0),4)]*2],sh,2.4)
        A.put(ROCK,polys=[[R(8,-9),R(30,-9),R(34,-6),R(34,6),R(30,9),R(8,9)]],rad=2.6,shade=sh,blot=.5,blotc=ROD,grit=.28,drop=.6)
        for u in(-4.4,4.4): A.put(BLK,[[P(R(14,u),2),P(R(25,u),2)]],rad=.6,drop=0);A.put(CY if p['glow']>.4 else WIN,[[P(R(15,u),1),P(R(24,u),1)]],rad=.5,shade=1.2,drop=0)
        A.put(ST,polys=[[R(32,-9),R(44,-7.6),R(98,-4),R(118,0),R(98,4),R(44,7.6),R(32,9)]],rad=3.2,shade=sh*1.06,blot=.4,blotc=STD,grit=.16,drop=.6);A.tint((250,255,255),.6,[[P(R(40,-3.6),1),P(R(108,-.8),.6)]],blur=.4);A.tint(STD,.8,[[P(R(38,0),1),P(R(106,0),.5)]],blur=.3)
        for z in range(4): x=44+z*13;A.put(ROCK,polys=[[R(x,-6.8+z*.8),R(x+3,-11+z),R(x+7,-6.2+z*.8)]],rad=1,shade=sh,drop=.3);A.put(ROCK,polys=[[R(x,6.8-z*.8),R(x+3,11-z),R(x+7,6.2-z*.8)]],rad=1,shade=sh*.9,drop=.3)
        Go([[P(R(32,-13),2),P(R(34,0),3),P(R(32,13),2)]],sh,2);A.put(BE,[[P(R(20,8),2),P(add(R(22,10),(2*w,12)),1.4),P(add(R(22,10),(3*w,21)),.5)]],rad=1.2,shade=sh,blot=.5,blotc=BED,drop=.3)
    # 水の外とう
    cw=p['capew'];cp=[T(-24,66),T(18,68),T(10,30),(hip[0]+2,G-22),(hip[0]-8-6*w,G-4),(hip[0]-30-5*w-cw*.6,G-2),(hip[0]-58+4*w-cw,G-5),(hip[0]-50-cw*.8,G-40),T(-40,30)]
    A.put(WA,polys=[cp],rad=16,shade=.86,blot=.5,blotc=WAD,lines=.35,ang=78,drop=.4);A.tint(WAL,.45,[[P(T(-34,56),3),P((hip[0]-46-cw*.7,G-44),2.4),P((hip[0]-54-cw,G-10),1.4)],[P(T(-22,50),1.6),P((hip[0]-26-cw*.4,G-40),1.6),P((hip[0]-30-cw*.5,G-8),1)]],blur=1.4)
    for i,(u,v,s) in enumerate(((-30,42,.9),(-40,20,1.),(-26,8,.85),(-46,-6,.95),(-30,-22,.9))):
        c=(hip[0]+u-cw*.5*(1-v/70)+2*math.sin(t+i),hip[1]-v+2*math.cos(t*1.2+i));A.put(DEAD,[[P(c,3.4*s),P(add(c,(0,4*s)),2.4*s)],[P(add(c,(0,7*s)),3*s),P(add(c,(1*s,14*s)),2*s)]],rad=2.4,shade=.66,blot=.5,blotc=DED,drop=.25)
        for z in(-1,1): A.put(BLK,[[P(add(c,(z*1.4*s,-.2)),.75*s)]*2],rad=.3,drop=0);A.put(DEAD,[[P(add(c,(z*2*s,7*s)),1.2*s),P(add(c,(z*7*s,1*s-3*math.sin(t+i))),.8*s)]],rad=.8,shade=.64,drop=.1)
        A.put(BLK,[[P(add(c,(0,3*s)),.8*s)]*2],rad=.3,drop=0)
    # 奥のうで
    s=T(-18,60);h=(hip[0]+p['l'][0],hip[1]-p['l'][1]) if not p['both'] else (hip[0]+p['r'][0]-X((0,0),p['sw'],12)[0],hip[1]-p['r'][1]-X((0,0),p['sw'],12)[1]);k=ik(s,h,28,27,1)
    M([[P(s,9),P(mid(s,k,.6),7),P(k,6)]],sh=.62);A.put(SK,[[P(k,6),P(h,4.6)]],rad=4,shade=.66,blot=.5,blotc=SKD,drop=.5);Go([[P(mid(k,h,.5,-1),6),P(mid(k,h,.62,1),6)]],.66)
    A.put(SK,[[P(h,5)]*2],rad=3.4,shade=.7,blot=.5,blotc=SKD,drop=.4);[A.put(SK,[[P(h,1.9),P(X(h,20+z*28+(p['l'][1]>60)*-90,8),1.3),P(X(X(h,20+z*28+(p['l'][1]>60)*-90,8),40+z*24+(p['l'][1]>60)*-90,6),.7)]],rad=1.2,shade=.74,drop=.3) for z in range(4)]
    # 足 か うず
    if two:
        for z in range(9):
            u=z/8;y=hip[1]+4+(G-8-hip[1])*u;r=22-7*math.sin(u*3.14)+16*u*u;o_=5*math.sin(t+z*.9);A.put(WA,[[P((hip[0]+o_-r,y+3*math.sin(t+z)),4.4),P((hip[0]+o_,y+5),6.6),P((hip[0]+o_+r,y-3*math.sin(t+z)),4.4)]],rad=5,shade=.82+.05*z,blot=.5,blotc=WAD,drop=.45);A.tint(WAL,.75,[[P((hip[0]+o_-r*.8,y-1),1),P((hip[0]+o_,y+1.4),1.4),P((hip[0]+o_+r*.7,y-4),.8)]],blur=.5)
        for z in range(9): q=(hip[0]-38+z*9.5+3*math.sin(t+z),G-3-4*abs(math.sin(t*1.5+z)));A.put(WAL,[[P(q,2.6-z%3*.5)]*2],rad=1.4,shade=1.05,drop=.1)
    else:
        for f,s_,sh,ux in((p['rf'],-1,.64,9),(p['lf'],-1,.95,-9)):
            o=T(ux,0);fo=(CX+p['x']+f[0],G-6-f[1]);k=ik(o,add(fo,(-2,-5)),28,26,s_);M([[P(o,11),P(mid(o,k,.6),8.4),P(k,7.6)],[P(k,7.4),P(add(fo,(-2,-6)),5.6)]],sh=sh);Go([[P(add(k,(-4,-3)),2.4),P(add(k,(5,1)),3.4),P(add(k,(-3,5)),2)]],sh);M([[P(add(fo,(-7,1)),5),P(add(fo,(4,1)),5),P(add(fo,(14,3)),2.8)]],sh=sh,rad=4)
            A.put(BONE,[[P(add(fo,(-3,-12)),1.8)]*2],rad=1.2,shade=sh,drop=.3)
    # 胴：ふくれた王の体とよろい
    M([[P(T(0,2),17),P(T(2,22),20),P(T(0,44),21),P(T(0,60),17)]],rad=15);A.put(SK,[[P(T(6,24),13),P(T(7,12),11)]],rad=10,blot=.55,blotc=SKD,grit=.12,drop=.5);A.tint((90,60,110),.5,[[P(T(2,22),2),P(T(9,28),1.6),P(T(14,20),1.2)],[P(T(4,12),1.6),P(T(12,10),1.2)]],blur=1)
    for z in range(4): M([[P(T(-16,50-z*8),2.6),P(T(2,47-z*8),3),P(T(18,51-z*8),2.6)]] if z<2 else [[P(T(-17,50-z*8),2.4),P(T(-9,48-z*8),2)]],sh=1.1,rad=2)
    Go([[P(T(-18,1),4),P(T(0,-2),5),P(T(18,2),4)]],1,3);A.put((60,200,190),[[P(T(1,-2),3.6)]*2],rad=2,shade=1.2,drop=.4)
    if not two: 
        for z in range(5): q=T(-14+z*7,-4);M(polys=[[add(q,(-4,0)),add(q,(4,0)),add(q,(3+w,20-abs(z-2)*2)),add(q,(-3+w,20-abs(z-2)*2))]],sh=.95,rad=2,drop=.5)
    # 肩の町（奥）
    for u,v,an,ww,hh,kd in((-30,64,-24,9,13,0),(-23,69,-14,8,25,1)): house(T(u,v),an+p['lean'],ww,hh,kd,.78)
    A.put(ROCK,[[P(T(-28,62),9),P(T(-14,68),7)]],rad=6,shade=.86,blot=.5,blotc=ROD,grit=.3,drop=.5)
    # 頭
    n=T(5,66);hd=math.radians(p['hd']+p['lean']*.6);o=T(9,80);R=lambda x,y:(o[0]+x*math.cos(hd)-y*math.sin(hd),o[1]+x*math.sin(hd)+y*math.cos(hd));A.put(SK,[[P(n,10),P(R(-2,2),10)]],rad=7,shade=.8,blot=.5,blotc=SKD,drop=.4)
    A.put(SK,[[P(R(-3,-4),12),P(R(4,-1),10.6),P(R(6,7+4*p['j']),6.6)]],rad=8,blot=.5,blotc=SKD,grit=.12,drop=.5)
    A.tint(SKD,.8,[[P(R(3,-3),3.4)]*2,[P(R(11,-3),2.8)]*2],blur=1);A.put(SK,[[P(R(-1,-7.4),2),P(R(6,-6.4),2.4),P(R(13,-7),1.8)]],rad=1.8,shade=1.1,drop=.4);A.put(SK,[[P(R(8,-4),1.8),P(R(11,2),2.4)]],rad=1.8,shade=1.1,drop=.4)
    if p['dead']<.7: [(A.put(BLK,[[P(R(z,-2.8),1.9)]*2],rad=.5,drop=0),A.put(EY,[[P(R(z+.4,-2.8),1.1)]*2],rad=.6,shade=1.4,drop=0),A.tint(EY,.4,[[P(R(z,-2.8),3)]*2],blur=1.4)) for z in(3.6,11)]
    A.put(BLK,[[P(R(4,7),1.6),P(R(8,8+5*p['j']),1.6+2.6*p['j']),P(R(12,7),1.4)]],rad=.6,drop=0)
    for z in range(9): q=R(-6+z*2.4,9+4*p['j']+(z in(0,8))*-3);e=add(q,(3*math.sin(t+z*.7)+(z-4)*1.2,20+z%3*6));A.put(BE,[[P(q,2.8),P(mid(q,e,.5,2*math.sin(t*1.2+z)),2.4),P(e,.5)]],rad=1.6,blot=.5,blotc=BED,grit=.12,drop=.45)
    # かんむり＝町
    Go([[P(R(-13,-10),3),P(R(0,-13),3.6),P(R(14,-10),2.8)]],1.05,2.4)
    b=math.degrees(hd)
    for x,y,an,ww,hh,kd in((-13,-12,-18,8,10,0),(12,-13,14,7,9,0),(-7,-14,-9,8,20,1),(7,-15,8,7,17,1),(0,-15,0,11,27,2)): house(R(x,y),an+b,ww,hh,kd)
    # 肩の町（手前）
    A.put(ROCK,[[P(T(12,67),7),P(T(27,62),9)]],rad=6,blot=.5,blotc=ROD,grit=.3,drop=.6)
    for u,v,an,ww,hh,kd in((34,62,28,8,11,0),(21,69,8,8,15,1),(29,66,18,10,10,0)): house(T(u,v),an+p['lean'],ww,hh,kd)
    for z,(u,v) in enumerate(((14,62),(24,56),(-22,57))): q=T(u,v);A.put(BE,[[P(q,2.4),P(add(q,(2*w,10)),1.8),P(add(q,(3*math.sin(t+z),20)),.5)]],rad=1.3,blot=.5,blotc=BED,drop=.35)
    # 手前のうでと 大剣
    s=T(19,56);h=(hip[0]+p['r'][0],hip[1]-p['r'][1]);k=ik(s,h,27,27,1);sword(h,p['sw']);M([[P(s,10),P(mid(s,k,.6),8),P(k,6.6)]]);A.put(SK,[[P(k,6.4),P(h,5)]],rad=4.4,blot=.5,blotc=SKD,drop=.5);Go([[P(mid(k,h,.45,-2),6.4),P(mid(k,h,.6,2),6.4)]])
    A.put(SK,[[P(h,5.6)]*2],rad=3.6,blot=.5,blotc=SKD,drop=.5);[A.put(SK,[[P(X(h,p['sw']+90,-4+z*2.6),2),P(X(X(h,p['sw'],3),p['sw']+90,-4+z*2.6),1.6)]],rad=1.2,shade=1.06,drop=.3) for z in range(4)]
    m=p['melt']
    if m>0:   # 泡になって消える
        for z in range(int(50*m)): u=z*2.399;q=(hip[0]+math.cos(u)*(8+z*.9),hip[1]-30+math.sin(u)*(20+z*1.3)-20*m);r=2+z%4*1.3;A.put(WAL,[[P(q,r)]*2],rad=r*.8,shade=.9,blot=.3,blotc=WA,drop=.2);A.put((250,255,255),[[P(add(q,(-r*.3,-r*.3)),r*.3)]*2],rad=.4,drop=0)
    im=A.finish((1.,1.,1.03),lift=.42).copy();im[(int(G)+4)*HD:]=0
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=56+S(c(i,4)),r=(40,26+S(c(i,4))),sw=38,l=(-30,30)) for i in range(4)]
walk=[Q(t=c(i,6),h=56+2*abs(S(c(i,6))),lf=(-2+22*C(c(i,6)),max(0,9*S(c(i,6)))),rf=(4-22*C(c(i,6)),max(0,-9*S(c(i,6)))),r=(40+3*S(c(i,6)),26),sw=36,l=(-30-6*C(c(i,6)),30),capew=6,lean=9) for i in range(6)]
cut=[Q(r=(16,72),sw=-120,lean=-2,l=(10,60)),Q(r=(-4,92),sw=-150,lean=-10,x=-4,j=.6,both=1,t=1),Q(r=(-6,94),sw=-156,lean=-11,x=-5,j=.7,both=1,t=1.4),Q(r=(50,20),sw=16,lean=20,x=10,j=.9,capew=14,both=1,t=2,rf=(38,0)),Q(r=(46,16),sw=34,lean=20,x=12,capew=18,both=1,t=3,rf=(38,0)),Q(r=(42,20),sw=36,lean=12,x=6,both=1,rf=(34,0))]
up=[Q(r=(-20,8),sw=150,lean=14,x=2,l=(-10,30)),Q(r=(-26,10),sw=162,lean=16,x=2,both=1,j=.6,t=1),Q(r=(52,60),sw=-20,lean=2,x=10,both=1,j=.9,capew=14,t=2,rf=(36,0)),Q(r=(32,82),sw=-70,lean=-6,x=10,both=1,j=.7,capew=16,t=3,rf=(36,0)),Q(r=(34,70),sw=-50,lean=2,x=6,t=3)]
guard=[Q(r=(36,40),sw=-86+[0,1,0,-1][i],lean=2,l=(26,54),both=1,glow=.9+.3*S(c(i,4)),win=1,t=c(i,4),g=1,h=53,lf=(-26,0),rf=(28,0)) for i in range(4)]
rip=[Q(r=(20,54),sw=-20,lean=-4,glow=1.4,j=.8,both=1,win=1),Q(r=(62,48),sw=2,lean=22,x=20,glow=1.4,j=1,both=1,capew=26,rf=(46,0),lf=(-26,0),h=50,t=1),Q(r=(64,46),sw=4,lean=23,x=22,glow=.8,j=.8,both=1,capew=28,rf=(46,0),lf=(-26,0),h=50,t=2),Q(r=(48,40),sw=20,lean=12,x=10,both=1,t=2)]
stab=[Q(r=(30,96),sw=80,lean=-4,both=1,win=.8),Q(r=(32,112),sw=88,lean=-8,both=1,j=.7,win=1,t=1,h=58),Q(r=(34,48),sw=90,lean=14,both=1,j=1.,win=1,h=48,t=2,capew=12),Q(r=(34,46),sw=90,lean=15,both=1,j=.6,win=.8,h=47,t=3,capew=8)]
toll=[Q(r=(38,30),sw=40,l=(-40,92),hd=-10+[0,8][i%2],win=1.3,j=.9,lean=-4,t=i*1.6) for i in range(4)]
swirl=[Q(r=(50,60),sw=-30+[0,-8,0,8][i],l=(-50,70),lean=-6,j=1,win=1.2,t=c(i,4)*1.,h=62,capew=10*S(c(i,4))) for i in range(4)]
tired=[Q(r=(30,20),sw=62,lean=26+[0,2,0,-2][i],hd=20,l=(8,12),win=.05,j=.6,h=46,t=c(i,4),lf=(-24,0),rf=(28,0)) for i in range(4)]
roar=[Q(r=(50,64),sw=-40,l=(-50,74),lean=-8,hd=-14,j=1.3+.2*(i%2),win=1.4,h=60,t=i*1.6,capew=10) for i in range(4)]
death=[Q(lean=-10,hd=-20,j=1.4,win=1.4,r=(40,60),sw=-30,l=(-46,70)),Q(lean=20,hd=16,h=48,j=.9,win=.6,r=(34,10),sw=60,l=(20,4),melt=.25,t=1),Q(lean=30,hd=26,h=40,j=.7,win=.2,r=(36,4),sw=40,l=(24,0),melt=.6,dead=1,t=2),Q(lean=36,hd=30,h=34,j=.6,win=0,r=(38,-4),sw=26,l=(26,-6),melt=1.,dead=1,al=.8,t=2),Q(lean=38,hd=30,h=32,j=.6,win=0,r=(38,-6),sw=24,l=(26,-8),melt=1.4,dead=1,al=.55,t=3),Q(lean=38,hd=30,h=32,j=.6,win=0,r=(38,-6),sw=24,l=(26,-8),melt=1.8,dead=1,al=.3,t=4)]
two=lambda ps:[dict(p,two=1,h=max(p['h'],50) if p['dead']<1 else p['h']) for p in ps]
BASE=dict(idle=(5,1,idle),walk=(7,1,walk),cut=(7,0,cut),up=(7,0,up),guard=(8,1,guard),rip=(5,0,rip),stab=(6,0,stab),toll=(8,1,toll),stagger=(6,1,tired))
ANIMS=dict(BASE,roar=(9,1,roar),death=(5,0,two(death)),**{k+'_2':(f,l,two(ps)) for k,(f,l,ps) in BASE.items()},swirl_2=(10,1,two(swirl)),roar_2=(9,1,two(roar)))
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool() as pool: I=pool.map(fig,J,2)
    it=iter(I);sheet(R,'drowned_king',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],cut[2],cut[3],up[3],guard[0],rip[1],stab[2],toll[0],tired[0],two(idle)[0],two(swirl)[0],two(cut)[3],two(death)[1],two(death)[3]]
        with Pool() as pool: I=pool.map(fig,T)
        o=Image.new('RGB',(W*3*2,H*5*2),(48,52,66))
        for i,m in enumerate(I): m=preview(m,2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
