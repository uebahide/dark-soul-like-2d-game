"""戸をかかえた水死騎士（w2_knight）。家の扉を盾に、街灯をこん棒にしている。かぶとの丸窓の中は水で、おぼれた男の顔が浮いている。
正面から斬ると、扉があいて 中から たくさんの手が出てくる。動きは scripts/enemies/door_knight.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=248,176,162,104
CU=(120,132,122);CUD=(44,62,70);RUST=(142,82,54);BR=(176,136,78);BRD=(84,52,40);WD=(112,76,60);WDD=(44,26,34);PAINT=(66,100,104);HAND=(180,184,172);HANDD=(88,92,108);IR=(74,78,92);IRD=(26,28,40);WAT=(40,96,104);WATD=(14,38,54);SK=(176,188,176);SKD=(80,92,104);GL=(200,255,190);GLW=(245,255,235);BLK=(6,7,13);MOSS=(74,108,84);LEA=(80,62,56);LEAD=(28,22,28);WHT=(255,255,250)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=31,lean=6,nf=-12,ff=14,nfy=0,ffy=0,arm=-120,el=30,lamp=-60,dx=30,dy=0,dr=0,open=0.,hands=0.,t=0,lit=.7,far=1,face=.3)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def hand(A,w,an,k=1,sh=1,sp=1):
    Hn=lambda t:A.put(HAND,t,rad=1.1,shade=sh,blot=.5,blotc=HANDD,grit=.1,drop=.45)
    Hn([[P(w,2.*k),P(X(w,an,3.4*k),2.4*k)]])
    for z in range(4): v=X(X(w,an,4*k),an+90,(z-1.5)*1.5*k);a2=an+(z-1.5)*13*sp;Hn([[P(v,.9*k),P(X(v,a2,3.4*k),.8*k),P(X(X(v,a2,3.4*k),a2+14,2.8*k),.5*k)]])
    v=X(w,an-60,2.2*k);Hn([[P(v,.9*k),P(X(v,an-46,4*k),.6*k)]])
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);t=p['t'];T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    C=lambda tt=(),polys=(),sh=1,**k:A.put(CU,tt,polys,shade=sh,**dict(dict(rad=4,blot=.55,blotc=CUD,grit=.2,drop=.55),**k));B=lambda tt,sh=1,r=1.4,**k:A.put(BR,tt,rad=r,shade=sh,blot=.5,blotc=BRD,**dict(dict(drop=.4),**k))
    def leg(fx,fy,far):
        sh=.52 if far else 1;ft=(hip[0]+fx,min(G-3.5,G-3.5-fy));o=(hip[0]+(5 if far else -4),hip[1]);k=ik(o,ft,15,15.5,-1);A.put(LEA,[[P(o,7),P(k,5.6)]],rad=4,shade=sh,blot=.5,blotc=LEAD,drop=.5);C([[P(k,5.8),P(mid(k,ft,.5),5.2),P(ft,5)]],sh=sh);B([[P(add(k,(-1,0)),3),P(add(k,(3,0)),3)]],sh)
        C([[P(add(ft,(-3,.4)),3.8),P(add(ft,(4,.6)),3.8),P(add(ft,(10,1)),2.8)]],sh=sh*.95);B([[P(add(ft,(-6,2.6)),1.2),P(add(ft,(12,2.6)),1.2)]],sh*.8)
    # ホース（せなか）
    hz=[T(-6,42),T(-24,48),add(T(-32,26),(math.sin(t)*2,0)),add(T(-26,4),(math.sin(t+1)*3,0)),add(T(-34,-14),(math.sin(t+2)*3,0))];S=spline(hz,8);A.put(LEA,[[P(q,2.6) for q in S]],rad=2,shade=.8,blot=.5,blotc=LEAD,drop=.5)
    for i in range(2,len(S)-1,3): B([[P(S[i],2.8)]*2],.75,1.6)
    leg(p['ff'],p['ffy'],True)
    # 街灯のうで
    def lamp():
        s=T(-8,34);e=X(s,p['arm'],13);h=X(e,p['arm']+p['el'],12);la=p['lamp'];f=lambda l,o=0:X(X(h,la,l),la+90,o)
        A.put(IR,[[P(f(-14),2.2),P(f(10),2.2),P(f(40),1.9)]],rad=1.6,blot=.55,blotc=RUST,grit=.3,drop=.55)
        for l,r in((-14,3.2),(-9,2.6),(16,2.8),(36,3)): A.put(IR,[[P(f(l,-r*.4),r*.8),P(f(l,r*.4),r*.8)]],rad=1.4,shade=1.1,blot=.5,blotc=RUST,drop=.4)
        A.put(IR,[[P(f(38,-5),1.3),P(f(42,-6.6),1.4),P(f(55,-7.6),1.3)],[P(f(38,5),1.3),P(f(42,6.6),1.4),P(f(55,7.6),1.3)]],rad=1,blot=.5,blotc=RUST,drop=.3);g=p['lit'];A.put((60,96,84),polys=[[f(42,-5.6),f(42,5.6),f(55,6.8),f(55,-6.8)]],rad=2,shade=.8,drop=.2);A.tint(GL,min(1,g),polys=[[f(43,-4.6),f(43,4.6),f(54,5.6),f(54,-5.6)]],blur=1.6);A.tint(GLW,min(1,g),[[P(f(46),2),P(f(51),1.2)]],blur=.9)
        A.put(IR,[[P(f(48,-7),.9),P(f(48,7),.9)]],rad=.6,drop=0);A.put(IR,polys=[[f(55,-9),f(55,9),f(60,5),f(65,0),f(60,-5)]],rad=2,shade=1.1,blot=.5,blotc=RUST,drop=.4);A.put(MOSS,[[P(f(30,1),1.3),P(add(f(30,1),(1,6)),.9),P(add(f(30,1),(0,11)),.4)]],rad=.9,drop=.3)
        C([[P(s,6.6),P(mid(s,e,.6),5.4),P(e,4.6)]],sh=1.02);C([[P(e,4.8),P(h,4.2)]],sh=1.05);B([[P(e,3.8)]*2],1,2);hand(A,X(h,la+180,2),la+4,1.05,1,.1);return s
    if p['arm']<-60 or p['arm']>100: lamp();done=1
    else: done=0
    # 胴：さびた銅のたる
    C([[P(T(0,4),10),P(T(0,18),13.5),P(T(1,30),13)]],rad=9);A.tint(CUD,.6,[[P(T(-11,8),4),P(T(-13,26),4)]],blur=3)
    for v in(7,20,32): B([[P(T(-13.6 if v>7 else -11,v+.8),1.5),P(T(0,v-1.6),1.8),P(T(14 if v>7 else 11,v+.8),1.5)]],1,1.3)
    for v in(7,20,32):
        for u in(-9,-3,3,9): B([[P(T(u,v-1),1.1)]*2],1.25,.8,drop=.2)
    A.tint(RUST,.6,[[P(T(-6,18),1),P(T(-6.6,11),1.4)],[P(T(5,30),1),P(T(5,23),1.3)]],blur=.8);leg(p['nf'],p['nfy'],False)
    # 前だれ（ぬれた布）
    A.put((70,60,84),polys=[[T(-10,4),T(8,3),T(9,-8),T(4,-13+math.sin(t)),T(0,-9),T(-5,-15-math.sin(t)),T(-11,-8)]],rad=2.4,blot=.5,blotc=BLK,lines=.3,ang=86,drop=.5)
    # かぶと：丸窓の中は水
    o=T(3,49);C([[P(o,13)]*2],rad=11,sh=1.05);B([[P(T(-7,37.6),2.2),P(T(2,36),2.6),P(T(13,37.6),2.2)]],1.05,2);w=add(o,(5,.6));B([[P(w,9.2)]*2],1.05,2.6);A.put(WATD,[[P(w,7)]*2],rad=1,drop=.1);A.tint(WAT,.8,[[P(add(w,(0,3)),5)]*2],blur=2)
    fb=add(w,(.6+math.sin(t)*.8,.6+math.cos(t)*.6));A.put(SK,[[P(add(fb,(0,-1)),4.6),P(add(fb,(.4,2.4)),3.3)]],rad=4,blot=.45,blotc=SKD,drop=0)
    for z in(-1,1): A.put(BLK,[[P(add(fb,(z*1.9+.4,-1.2)),1.15)]*2],rad=.4,drop=0);A.put(WHT,[[P(add(fb,(z*1.9+.6,-1.2)),.45)]*2],rad=.3,shade=1.2,drop=0)
    A.put(BLK,[[P(add(fb,(.5,2.2)),.9),P(add(fb,(.5,2.4+2*p['face'])),.9)]],rad=.4,drop=0);A.put((50,64,60),[[P(add(fb,(-3,-4.4)),1.2),P(add(fb,(-5,-6.4+math.sin(t))),.7)],[P(add(fb,(1,-5)),1.2),P(add(fb,(0,-7.4+math.sin(t+1))),.6)]],rad=.6,drop=0)
    A.tint(GL,.3,[[P(add(w,(-3,-4)),1.4),P(add(w,(-5,0)),1)]],blur=.7);A.put(WHT,[[P(add(w,(-3.6,-4)),1)]*2],rad=.4,shade=1.3,drop=0)
    for z in range(8): B([[P(X(w,z*45+20,8.8),1)]*2],1.25,.7,drop=.2)
    B([[P(T(1,63),1.6),P(T(3,66),2.2),P(T(6,63),1.6)]],1,1.2);A.put(MOSS,[[P(T(-6,58),2.2),P(T(-10,50),1.6),P(T(-11,42+math.sin(t)),.7)],[P(T(-1,61),1.8),P(T(-4,55),1.2)]],rad=1.4,drop=.4)
    # 扉
    d0=(hip[0]+p['dx'],G-4-p['dy']);dr=math.radians(p['dr']);DT=lambda u,v:(d0[0]+u*math.cos(dr)+v*math.sin(dr),d0[1]-v*math.cos(dr)+u*math.sin(dr));op=p['open']
    s=T(9,33);h=DT(-8,34);k=ik(s,h,13,13,1);h=h if math.dist(s,h)<34 else X(s,40,22);k=k if math.dist(s,h)<27 else mid(s,h,.5);C([[P(s,5.6),P(k,4.4)]],sh=.8);C([[P(k,4.4),P(h,3.8)]],sh=.85)
    wL,wR=-10,11
    A.put(WDD,polys=[[DT(wL-2,-1),DT(wL-2,64),DT(wR+2,66),DT(wR+2,-1)]],rad=2,blot=.5,blotc=BLK,lines=.4,ang=90,drop=.6)
    if op>0:
        A.put(BLK,polys=[[DT(wL+1,2),DT(wL+1,61),DT(wR-1,62.6),DT(wR-1,2)]],rad=.5,drop=0);A.tint(WAT,.55,polys=[[DT(wL+4,8),DT(wL+4,50),DT(wR-4,52),DT(wR-4,8)]],blur=4)
        hs=p['hands']
        for i in range(9):
            v=(12,50,30,20,42,56,8,36,26)[i];an=(8,-14,0,12,-8,-24,20,-4,4)[i]+math.sin(t*2+i)*8;l=(20,30,38,30,34,22,16,24,40)[i]*hs
            b=DT(0,v);m=X(b,an+(-1)**i*14,l*.55);e=X(m,an-(-1)**i*10,l*.55);A.put(HAND,[[P(b,2.7),P(m,2.),P(e,1.7)]],rad=1.6,shade=.7+.05*i,blot=.55,blotc=HANDD,drop=.5);hand(A,e,an,.95,.75+.04*i,1.4)
    # とびら板（あくと、手前へ ひらいて細くなる）
    kx=1-op*1.55;hx=wL;D_=lambda u,v:DT(hx+(u-hx)*kx,v+(0 if kx>0 else 0));PN=lambda polys=(),tt=(),c=WD,sh=1,**k:A.put(c,tt,polys,shade=sh,**dict(dict(rad=2,blot=.5,blotc=WDD,grit=.2,lines=.35,ang=90,drop=.5),**k))
    if abs(kx)>.05:
        PN([[D_(wL,0),D_(wL,62),D_(wR,64),D_(wR,0)]],c=PAINT,sh=1);A.tint(WD,.7,[[P(D_(-6,56),3),P(D_(-7,40),2)],[P(D_(8,10),4),P(D_(4,3),3)],[P(D_(7,58),2)]*2],blur=1.4)
        for v0,v1 in((6,24),(30,56)): PN([[D_(-6,v0),D_(-6,v1),D_(7,v1+.8),D_(7,v0)]],c=PAINT,sh=.72,rad=1.4,drop=.5);A.tint(BLK,.35,[[P(D_(-6,v0),.6),P(D_(-6,v1),.6),P(D_(7,v1+.8),.6)]],blur=.4)
        for v in(27,): B([[P(D_(-9,v),1.3),P(D_(10,v),1.3)]],.8,1)
        kn=D_(1,45);B([[P(add(kn,(0,-1.6)),2)]*2],1.1,1.4);B([[P(X(kn,z*30,3.3),.9) for z in range(13)]],1.1,.8);B([[P(D_(8,27),1.7)]*2],1.2,1.2)
        A.put(BLK,[[P(D_(3,49),.7),P(D_(5,41),.6)],[P(D_(-4,18),.6),P(D_(-1,12),.6)]],rad=.3,drop=0)
        for q,r in((D_(-7,8),1.6),(D_(5,34),1.4),(D_(9,50),1.7)): A.put((196,192,176),[[P(q,r)]*2],rad=1.2,drop=.4);A.put(BLK,[[P(q,r*.4)]*2],rad=.3,drop=0)
        A.put(MOSS,[[P(D_(-9,62),1.6),P(D_(-8,54),1.2),P(D_(-9,47+math.sin(t)),.5)],[P(D_(4,64),1.4),P(D_(5,58),.8)]],rad=1,drop=.4)
    if op<.6 and math.dist(T(9,33),DT(-8,34))<34: hand(A,DT(-9.5,36),-10,1,.95,.2)
    if not done: lamp()
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
idle=[Q(t=i*1.57,h=31-[0,.5,1,.5][i],arm=-118+[0,1,3,1][i],lamp=-62+[0,1,3,1][i],lit=[.7,.8,.5,.75][i]) for i in range(4)]
walk=[]
for i in range(8):
    f=i/8*math.tau;c=math.cos(f);s=math.sin(f);walk.append(Q(t=f,h=30.5+abs(s)*1.5,nf=2+13*c,ff=2-13*c,nfy=max(0,-s)*5,ffy=max(0,s)*5,arm=-118+4*s,lamp=-62+4*s,dx=30+c,lean=8))
swing=[Q(arm=-150,el=20,lamp=-120,lean=-4,dx=26),Q(arm=-170,el=10,lamp=-150,lean=-10,dx=22,x=-3,lit=1),Q(arm=-172,el=10,lamp=-156,lean=-12,dx=22,x=-4,lit=1),Q(arm=-60,el=20,lamp=-20,lean=14,dx=10,x=8,lit=1,nf=-18,ff=20),Q(arm=20,el=20,lamp=32,lean=20,dx=6,x=11,h=28,lit=1,nf=-22,ff=20),Q(arm=30,el=24,lamp=38,lean=20,dx=6,x=11,h=28,nf=-22,ff=20),Q(arm=0,el=-40,lamp=-20,lean=12,dx=20,x=5)]
smash=[Q(arm=-110,el=10,lamp=-95,lean=-6,dx=24),Q(arm=-104,el=4,lamp=-108,lean=-12,dx=20,x=-3,h=33,lit=1.),Q(arm=-106,el=4,lamp=-116,lean=-14,dx=20,x=-4,h=33,lit=1.),Q(arm=-30,el=20,lamp=10,lean=16,dx=8,x=8,lit=1.,nf=-20,ff=20),Q(arm=34,el=12,lamp=42,lean=28,dx=4,x=12,h=25,lit=.3,nf=-24,ff=20),Q(arm=36,el=12,lamp=42,lean=28,dx=4,x=12,h=25,lit=.1,nf=-24,ff=20),Q(arm=30,el=12,lamp=36,lean=24,dx=8,x=10,h=26,lit=.4,nf=-22,ff=20)]
counter=[Q(open=.15,lean=2,face=1),Q(open=.45,lean=-2,face=1.2,hands=.15,t=.5),Q(open=1.25,lean=6,face=1.4,hands=1,t=1,x=3),Q(open=1.3,lean=6,face=1.4,hands=1.05,t=1.8,x=3),Q(open=1.3,lean=5,face=1.,hands=.7,t=2.6,x=2),Q(open=1.3,lean=3,face=.8,hands=.35,t=3),Q(open=1.2,face=.6,hands=.1,t=3.5),Q(open=.9),Q(open=.4)]
rush=[Q(lean=20,h=28,dx=25,dy=2,t=i*1.57,nf=[14,2,-14,-4][i],ff=[-14,-4,14,2][i],nfy=[0,0,3,6][i],ffy=[3,6,0,0][i],arm=150,el=10,lamp=170,face=1) for i in range(4)];ready=[Q(lean=-8,h=29,dx=24,arm=140,el=10,lamp=160,face=.8,t=i*1.6,x=-3-i) for i in range(2)]
reel=[Q(lean=-16+[0,3,0,-3][i],h=28,dx=30,dr=15+[0,2,0,-2][i],dy=0,arm=80,el=-20,lamp=14,nf=-18,ff=16,t=i*1.57,face=1.4,lit=.3) for i in range(4)];hurt=[Q(lean=-12,x=-3,dx=30,face=1.2),Q(lean=-5,x=-1)]
death=[Q(lean=-18,h=29,dx=31,dr=10,arm=-60,el=10,lamp=-40,face=1.4,x=-3),Q(lean=-4,h=18,dx=42,dr=40,arm=60,el=0,lamp=12,nf=-16,ff=18,face=1.4,lit=.3),Q(lean=30,h=14,dx=46,dr=66,arm=60,el=0,lamp=8,nf=-20,ff=16,face=1,lit=.1),Q(lean=62,h=10,dx=40,dr=86,arm=60,el=0,lamp=8,nf=-24,ff=10,face=.6,lit=0),Q(lean=74,h=8,dx=40,dr=90,arm=50,el=0,lamp=4,nf=-26,ff=8,face=.4,lit=0)]
ANIMS=dict(idle=(5,1,idle),walk=(9,1,walk),swing=(9,0,swing),smash=(9,0,smash),counter=(8,0,counter),ready=(6,1,ready),rush=(11,1,rush),reel=(7,1,reel),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'door_knight',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],swing[2],swing[4],smash[2],smash[4],counter[1],counter[2],rush[0],reel[0],death[1],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
