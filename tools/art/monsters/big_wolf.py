"""墓守の大狼（第1ステージのボス）。たてがみは死人のうで、わき腹の穴の中で青い魂の火がもえている、墓場の番犬。
首に墓守のかね、背中に負けた者たちの剣。前足は人の手の形。
動きは scripts/enemies/grave_wolf.gd。 _2 のついた動きは第2形態（目が赤く、うでがさわぎ、火が強くなる）"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=290,176,164,134;K=2.4
FUR=(126,118,120);DARK=(58,52,62);PALE=(168,158,150);SKIN=(176,168,150);ROT=(104,98,92);BONE=(214,200,172);BLK=(8,5,10);MEAT=(120,36,42);IRON=(112,108,112);RUST=(120,70,44);BELL=(150,122,66);FIRE=(120,214,255);HOT=(226,250,255)
D=dict(x=0,y=0,pitch=0,neck=-14,head=18,jaw=.12,f1=(4,0),f2=(-10,0),b1=(22,-50),b2=(4,-46),tail=-20,curve=0,arms=0,sway=0,eye=1,bell=0,rage=0,flat=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);pr=math.radians(p['pitch']);rot=lambda x,y:(x*math.cos(pr)-y*math.sin(pr),x*math.sin(pr)+y*math.cos(pr))
    sc=lambda t:[[(CX+q[0]*K,G+q[1]*K,q[2]*K) for q in s] for s in t];sp=lambda t:[[(CX+q[0]*K,G+q[1]*K) for q in s] for s in t]
    def put(c,t=(),polys=(),rad=2.,**k): A.put(c,sc(t),sp(polys),rad=rad*K*.8,**k)
    def tint(c,k,t=(),polys=(),blur=.3): A.tint(c,k,sc(t),sp(polys),blur=blur*K*.7)
    P=lambda q,r:(q[0],q[1],r);mid=lambda a,b,t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
    fur=lambda c,t,polys=(),rad=2.6,ang=100,sh=1,**k:put(c,t,polys,rad,shade=sh,lines=.2,ang=ang,grit=.16,blot=.45,blotc=DARK,**k)
    def fleg(o,a,k): e=add(o,V(a*.5-16,8));w=add(e,V(a+4,10));c=add(w,V(a+k+2,3.4));return [o,e,w,c]
    def bleg(o,a,k): n=add(o,V(a,9));h=add(n,V(a+k,9));c=add(h,V(a+k+46,6.6));return [o,n,h,c]
    L=[fleg(rot(13,1),*p['f1']),fleg(rot(15.5,.4),*p['f2']),bleg(rot(-15,0),*p['b1']),bleg(rot(-12.6,0),*p['b2'])]
    low=max(l[3][1] for l in L);O=(p['x'],min(-1.5-low,-8.6 if not p['flat'] else -7.4)+p['y']);T=lambda x,y:add(O,rot(x,y))
    def leg(i,far):
        q=[add(O,z) for z in L[i]];o,k,h,c=[(x,min(y,-1.2)) for x,y in q];sh=.5 if far else 1
        if i>1: fur(FUR,[[P(o,6.4),P(mid(o,k,.5),5.2),P(k,3.2)]],sh=sh);fur(FUR,[[P(k,3.1),P(mid(k,h,.6),1.9),P(h,1.7)],[P(h,1.7),P(c,1.4)]],sh=sh,rad=1.6)
        else: fur(FUR,[[P(o,5.2),P(mid(o,k,.6),4.2),P(k,3.0)]],sh=sh);fur(FUR,[[P(k,2.9),P(mid(k,h,.6),2.1),P(h,1.6)],[P(h,1.6),P(c,1.5)]],sh=sh,rad=1.6)
        tint(BONE,.28*sh,[[P(mid(k,h,.3),.5),P(mid(k,h,.9),.4)]],blur=.3)
        # 足先：前足は人の手のように長い指
        n,l=(4,1.0) if i<2 else (3,.62)
        for j in range(n):
            b=add(c,(-.8+j*.9,.1));m=(b[0]+2.4*l+j*.25,min(-1.5,b[1]-.5));t=(m[0]+1.7*l,min(-.7,m[1]+1.0))
            put(SKIN if i<2 else DARK,[[P(b,.95),P(m,.72),P(t,.5)]],rad=.8,shade=sh*(.8+j*.07),blot=.6,blotc=ROT,drop=.5)
            put(BLK if i<2 else BONE,[[P(t,.5),P((t[0]+1.7*l,min(-.25,t[1]+.7)),.15)]],rad=.6,shade=sh*1.3 if i<2 else sh,drop=.2)
    def arm(o,a,l,sh,cl):   # 死人のうで。a=向き(上が-90)
        r=math.radians;e=(o[0]+math.cos(r(a))*l,o[1]+math.sin(r(a))*l);b=a+cl;h=(e[0]+math.cos(r(b))*l*.95,e[1]+math.sin(r(b))*l*.95)
        put(SKIN,[[P(o,1.35),P(mid(o,e,.5),1.2),P(e,.95)]],rad=1.2,shade=sh,blot=.7,blotc=ROT,drop=.7);put(SKIN,[[P(e,1.05),P(mid(e,h,.4),1.05),P(h,.62)]],rad=1.1,shade=sh,blot=.7,blotc=ROT,drop=.3)
        put(SKIN,[[P(h,.9),P((h[0]+math.cos(r(b))*1.1,h[1]+math.sin(r(b))*1.1),.95)]],rad=.9,shade=sh*1.05,drop=.2)
        for j in range(4):
            g=b+(j-1.5)*24;u=(h[0]+math.cos(r(g))*2.6,h[1]+math.sin(r(g))*2.6);w=(u[0]+math.cos(r(g+cl*.55))*1.7,u[1]+math.sin(r(g+cl*.55))*1.7)
            put(SKIN,[[P(h,.4),P(u,.4),P(w,.26)]],rad=.5,shade=sh*1.05,drop=.3)
        tint(MEAT,.6*sh,[[P(o,1.3)]*2],blur=.6)
    def tufts(ps,an,l,sh=1,c=FUR):     # 毛のたば
        for i,q in enumerate(ps):
            r=math.radians(an+p['pitch']+(i*5%3-1)*13);m=l*(.75+(i*7%4)*.16);n=(-math.sin(r)*1.0,math.cos(r)*1.0)
            put(c,(),[[(q[0]+n[0],q[1]+n[1]),(q[0]-n[0],q[1]-n[1]),(q[0]+math.cos(r)*m,q[1]+math.sin(r)*m)]],rad=1,shade=sh*(.8+(i%3)*.14),lines=.25,ang=an,drop=.35,blot=.4,blotc=DARK)
    leg(1,True);leg(3,True)
    cv=p['curve'];t=T(-19,-4);a=p['tail'];ps=[P(t,2.2)];q=t
    for i,(l,r) in enumerate(((6,2.7),(6,3.0),(6,2.2),(5,.5))): q=add(q,V(a-18+i*7,l));q=(q[0],min(q[1],-1));ps.append(P(q,r))
    fur(DARK,[ps],sh=.9,ang=a+90);tint(BLK,.6,[ps[-2:]],blur=.8)
    # 背中にささった剣（胴の後ろがわ）
    for (x,an,l,far) in ((-9,-118,15,1),(-2,-74,17,1)):
        b=T(x,-7);r=math.radians(an+p['pitch']);u=(math.cos(r),math.sin(r));n=(-u[1],u[0]);R=lambda s,v:(b[0]+u[0]*s+n[0]*v,b[1]+u[1]*s+n[1]*v)
        put(IRON,polys=[[R(-3,-.8),R(l*.66,-.8),R(l*.66,.8),R(-3,.8)]],rad=.8,blot=.8,blotc=RUST,drop=.4);put(RUST,[[P(R(l*.66,-2.6),.6),P(R(l*.66,2.6),.6)],[P(R(l*.66,0),.5),P(R(l,0),.5)],[P(R(l,0),.9)]*2],rad=.8,blot=.5,blotc=DARK)
    # 胴
    up=[T(19,-5),T(14,-10.4),T(8,-9.8+cv*.4),T(0,-7.6+cv),T(-7,-7.4+cv),T(-14,-8.4),T(-20,-5.8)];dn=[T(-21,-1.4),T(-16,4.4),T(-9,1.4+cv*.3),T(-3,3.4),T(4,7.8),T(12,9.0),T(18,4.4),T(19,-5)]
    fur(FUR,(),[[tuple(z) for z in spline(up+dn,8)]],rad=6,ang=8,drop=.2)
    tint((34,29,38),.75,[[P(T(17,-9),3),P(T(6,-9.4),3),P(T(-6,-7.4+cv),2.4),P(T(-18,-7.4),2.4)]],blur=1.4)
    # わき腹の穴：あばらの中で魂の火がもえる
    h=[T(7.5,-4.4),T(2,-5.2),T(-5,-4.0),T(-7.5,-1.6),T(-3,1.6),T(3,4.6),T(7.6,4.2),T(9.4,0)]
    tint(MEAT,.9,(),[[tuple(z) for z in spline(h+h[:1],6)]],blur=.8);hh=[mid(T(1.4,-.4),z,.86) for z in h];put(BLK,(),[[tuple(z) for z in spline(hh+hh[:1],6)]],rad=1,drop=0)
    g=p['rage'];tint((40,96,190),.85,[[P(T(4,1.4),3.4+g),P(T(-2,-.6),2.6+g)]],blur=2);tint(FIRE,.9,[[P(T(4,2),1.9+g*.6),P(T(3.4+p['sway']*.1,-2.4-g),.5)],[P(T(-.5,.6),1.5+g*.6),P(T(-1.4+p['sway']*.1,-2.8-g),.4)]],blur=.7);tint(HOT,.95,[[P(T(4,2.2),.9+g*.4),P(T(3.6,.2),.3)],[P(T(-.4,.8),.7+g*.3)]*2],blur=.4)
    for i in range(6):
        x=8.4-i*2.8;put(BONE,[[P(T(x,-5.4+i*.25),.62),P(T(x-1.9,-.6),.72),P(T(x-1.0,5.4-i*.95),.45)]],rad=.7,blot=.4,blotc=(110,88,60),drop=.5)
    for i in range(9): x=9-i*2.9;put(BONE,[[P(T(x,-8.6+cv*(.6)+(.9 if i in(3,4,5) else 0)),.95),P(T(x-1.1,-10.2+cv*.6+(.9 if i in(3,4,5) else 0)),.35)]],rad=.8,shade=.8,blot=.5,blotc=DARK,drop=.4)
    b=T(-14,-6);u=V(200-p['pitch'],1);R=lambda s,v:(b[0]+u[0]*s+u[1]*v,b[1]+u[1]*s-u[0]*v)      # 手前の折れた剣
    put(IRON,polys=[[R(-2,-.9),R(9.5,-.9),R(8.6,.1),R(10.2,.9),R(-2,.9)]],rad=.8,blot=.8,blotc=RUST,drop=.6);tint(MEAT,.8,[[P(b,1.7)]*2],blur=.6)
    tufts([T(16-i*2.3,8.2-abs(i-2)*.7) for i in range(6)],118,4.2,.8);tufts([T(-7-i*2,2.0+i*.8) for i in range(4)],120,3.2,.75)
    leg(2,False);leg(0,False)
    o,k=add(O,L[2][0]),add(O,L[2][1]);w=add(O,L[2][2]);tufts([(mid(o,k,.1+i*.22)[0]-4.2+i*.8,mid(o,k,.1+i*.22)[1]-1) for i in range(5)],128,3.6,.95);tufts([(mid(k,w,.3+i*.25)[0]-1.4,mid(k,w,.3+i*.25)[1]) for i in range(3)],130,2.6,.9);tufts([(mid(o,k,.2+i*.3)[0]+1+i%2*1.4,mid(o,k,.2+i*.3)[1]-1) for i in range(3)],112,3.4,1.05)
    e=add(O,L[0][1]);w=add(O,L[0][2]);tufts([(mid(e,w,.05+i*.22)[0]-2.0,mid(e,w,.05+i*.22)[1]) for i in range(4)],122,3.0,.9)
    fur(FUR,[[P(T(13,-5),4.4),P(T(13.4,1),4.6),P(mid(add(O,L[0][0]),add(O,L[0][1]),.7),3.4)]],rad=3.4,drop=.3);tint((30,25,33),.6,[[P(T(8.8,-6),.6),P(T(8.6,1),.7),P(T(9.8,5),.5)]],blur=.6)
    # 首と、たてがみの うで
    n0=T(15,-4.6);a=math.radians(p['neck']);u=(math.cos(a),math.sin(a));v=(u[1],-u[0]);n1=add(n0,(u[0]*12.5,u[1]*12.5));N=lambda s,o:add(n0,(u[0]*s+v[0]*o,u[1]*s+v[1]*o))
    ar=p['arms']+g*.45;sw=p['sway'];base=p['neck']-90
    for i in range(6):   # 後ろの列
        arm(N(-6+i*3.0,4.0-i*.2),base-62+ar*48+math.sin(i*2.1+sw*.5)*13,4.2+ar*1.5+(i%3)*.6,.55,(-34 if i%2 else 26)*(1-ar*.6))
    fur(FUR,[[P(n0,7.4),P(N(6,.6),6.0),P(n1,4.4)]],rad=4.6,ang=p['neck']+140,drop=.3)
    for i in range(7):   # 前の列
        arm(N(-7+i*2.9,2.4-(i%2)*2.6),base-78+ar*58+math.sin(i*1.7+sw*.5+1)*17,4.4+ar*1.6+(i*2%3)*.6,.98,(30 if i%2 else -38)*(1-ar*.6))
    tufts([N(1+i*2.2,-5.6+i*.24) for i in range(4)],p['neck']-p['pitch']+118,4.2,.95);tufts([N(10,3.0-i*2.0) for i in range(4)],p['neck']-p['pitch']+165,3.4,1.0)
    # 首輪・切れたくさり・墓守のかね
    c0,c1=N(8,4.9),N(8.6,-4.9);put(IRON,[[P(c0,1.25),P(N(9.6,0),1.35),P(c1,1.25)]],rad=1.1,blot=.8,blotc=RUST,drop=.7)
    bl=add(c1,(math.sin(math.radians(p['bell']*26))*3.4,3.0));s=p['bell']*26;R=lambda x,y:(bl[0]+x*math.cos(math.radians(s))+y*math.sin(math.radians(s)),bl[1]-x*math.sin(math.radians(s))+y*math.cos(math.radians(s)))
    put(IRON,[[P(c1,.5),P(bl,.5)]],rad=.6);put(BELL,(),[[R(-.9,-.6),R(.9,-.6),R(1.7,2.2),R(2.6,3.8),R(-2.6,3.8),R(-1.7,2.2)]],rad=1.5,blot=.6,blotc=(70,96,80),drop=.6);put(BLK,[[P(R(0,4.2),.7)]*2],rad=.6)
    q=c0
    for i in range(4): w=add(q,V(-62+i*17+sw*2,2.0));put(IRON,[[P(q,.55),P(w,.55)]],rad=.6,blot=.8,blotc=RUST,shade=1 if i%2 else .7,drop=.4);q=w
    # 頭：肉のはがれた長い鼻づら
    h=math.radians(p['head']);R=lambda x,y:add(n1,((x*math.cos(h)-y*math.sin(h))*1.22,(x*math.sin(h)+y*math.cos(h))*1.22));j=math.radians(p['jaw']*46);J=lambda x,y:R(1+x*math.cos(j)-y*math.sin(j),1.7+x*math.sin(j)+y*math.cos(j))
    fur(DARK,(),[[R(-1.6,-2.4),R(-5,-8.6),R(1.2,-3.6)]],rad=1.4,sh=.6)
    fur(FUR,[[P(J(-1.4,.2),2.4),P(J(4,1.2),1.7),P(J(10,.7),1.1)]],rad=1.6,sh=.82)
    if p['jaw']>.2: put((60,12,20),(),[[R(1.4,.8),R(12,1.1),J(9.8,.2),J(1,.8)]],rad=1.4,drop=0);put((170,70,76),[[P(J(2,.1),1),P(J(5.4,-.7),1),P(J(8.6,.1),.6)]],rad=1)
    fur(FUR,[[P(R(-.8,-.8),5),P(R(2.4,-1),4.3),P(R(5.6,-.5),2.8),P(R(9.2,-.2),2.1),P(R(12.4,0),1.7)]],rad=3,ang=p['head']+170,drop=.6)
    tufts([R(-2+i*1.3,2.8-i*.35) for i in range(4)],p['head']-p['pitch']+140,3.2,.95)
    tint((34,29,38),.7,[[P(R(-1.4,-4),1.6),P(R(3,-3.4),1.2),P(R(9,-1.6),.7)]],blur=.7)
    put(BONE,[[P(R(5.6,-.9),1.35),P(R(9,-.7),1.2),P(R(12,-.4),1.05)]],rad=1.2,blot=.5,blotc=(120,96,70),drop=.35);tint(MEAT,.75,[[P(R(4.4,.2),.7),P(R(8,.9),.5),P(R(12,.9),.4)],[P(R(4.6,-2.4),.5),P(R(7,-1.9),.4)]],blur=.4)      # むき出しの鼻の骨
    put(BLK,[[P(R(12.6,-.9),.9),P(R(13.2,-.5),.8)]],rad=.8,drop=0)
    fur(FUR,(),[[R(-3,-2.6),R(-6.4,-8.0),R(-4.6,-7.4),R(-4,-9.2),R(1.2,-3.6)]],rad=1.5,sh=.9);tint((70,34,40),.7,(),[[R(-2.4,-3.8),R(-4.4,-7.4),R(-.2,-3.9)]],blur=.3)
    if p['jaw']>.2:
        for x,l in((3.4,1.2),(5,1.4),(6.6,1.2),(8.4,1.5),(10.8,3.2),(12.3,1.4)): put(BONE,[[P(R(x,.9),.55),P(R(x-.15,.9+l),.15)]],rad=.6,drop=.4)
        for x,l in((3,1),(4.6,1.2),(6.2,1),(8.8,2.6)): put(BONE,[[P(J(x,.1),.5),P(J(x,-l),.14)]],rad=.6,drop=.4)
        tint((190,200,200),.45,[[P(J(9.6,1),.2),P(add(J(9.6,1),(0,3)),.16)],[P(J(7,1.4),.18),P(add(J(7,1.4),(0,4.4)),.14)]],blur=.1)
    else:
        tint(BLK,.95,[[P(R(2.6,1.8),.3),P(R(8,1.6),.28),P(R(12.6,1.3),.25)]],blur=.1)
        for x,l in((5,1.1),(6.6,1.1),(8.2,1.2),(10.4,2.6),(11.8,1)): put(BONE,[[P(R(x,1.1),.5),P(R(x-.1,1.1+l),.15)]],rad=.6,drop=.4)
    e=R(3.8,-2.1);tint(BLK,.95,[[P(add(e,(-.5,0)),1.4),P(add(e,(.6,.1)),1.1)]],blur=.25)
    im=A.finish(lift=.56)
    if p['eye']:
        X=lambda dx,dy:(CX+e[0]*K+dx,G+e[1]*K+dy);r=g>.5;c=(255,70,50) if r else (255,214,96);c2=(170,20,24) if r else (220,140,40)
        for dx in(-1,0,1): px(im,X(dx,0),c)
        px(im,X(0,-1),(255,240,210));px(im,X(2,0),c2);px(im,X(-2,-1),c2)
        if r: [px(im,X(-3-i,-1-i//2),(200-i*24,30,30)) for i in range(5)]
    return Image.fromarray(im,'RGBA')
stand=dict(f1=(6,0),f2=(-10,0),b1=(24,-50),b2=(6,-46))
idle=[Q(**stand,sway=i*3.14,y=[0,.3,.6,.3][i],neck=-14+[0,1,2,1][i],head=18+[0,1,2,1][i],bell=[0,.2,0,-.2][i]) for i in range(4)]
walk=[Q(neck=4,head=10,f1=a,f2=b,b1=c,b2=d,sway=i*2.1,bell=math.sin(i*1.05)*.5) for i,(a,b,c,d) in enumerate((((24,0),(-22,-14),(-4,-40),(34,-46)),((10,0),(-8,-50),(6,-46),(30,-70)),((-6,0),(14,-34),(16,-50),(16,-60)),((-22,-14),(24,0),(34,-46),(-4,-40)),((-8,-50),(10,0),(30,-70),(6,-46)),((14,-34),(-6,0),(16,-60),(16,-50))))]
run=[Q(neck=-4,head=10,pitch=-5,jaw=.6,f1=(62,6),f2=(48,4),b1=(-42,-26),b2=(-30,-26),tail=-66,curve=1.4,arms=-.15,bell=-1),Q(neck=0,head=8,jaw=.7,f1=(24,-20),f2=(6,-40),b1=(-14,-70),b2=(2,-70),tail=-70,y=-3,arms=-.15,sway=2,bell=-1.4),Q(neck=2,head=6,pitch=6,jaw=.6,f1=(-36,-40),f2=(-46,-30),b1=(58,-52),b2=(68,-52),tail=-60,curve=-2,arms=-.15,sway=4,bell=-1),Q(neck=-2,head=8,jaw=.5,f1=(-4,-70),f2=(16,-60),b1=(32,-50),b2=(46,-50),tail=-60,y=-3,curve=-1.4,arms=-.15,sway=6,bell=-1.4)]
low=dict(f1=(44,-34),f2=(32,-34),b1=(64,-104),b2=(54,-104),neck=12,head=2,tail=-36,pitch=3)
crouch=[Q(**low,jaw=.4,arms=.3),Q(**{**low,'x':-1.5},jaw=.6,arms=.6,sway=3)]
leap=[Q(pitch=-16,neck=-10,head=-4,jaw=1,f1=(76,10),f2=(60,10),b1=(-54,-14),b2=(-44,-14),tail=-80,y=-3,curve=1,arms=.6,bell=1),Q(pitch=-4,neck=0,head=4,jaw=1,f1=(74,-10),f2=(58,-10),b1=(-50,-20),b2=(-40,-20),tail=-84,y=-3,curve=1,arms=.8,sway=3),Q(pitch=14,neck=10,head=12,jaw=.8,f1=(50,0),f2=(38,0),b1=(-40,-30),b2=(-30,-30),tail=-70,y=-3,arms=.9,sway=6)]
slam=[Q(pitch=10,neck=14,head=18,jaw=.7,f1=(34,-30),f2=(22,-30),b1=(50,-90),b2=(40,-90),tail=-70,arms=1,bell=1),Q(pitch=7,neck=12,head=20,jaw=.4,f1=(36,-30),f2=(24,-30),b1=(50,-88),b2=(40,-88),tail=-50,arms=.6,sway=3,bell=-.6),Q(pitch=3,neck=0,head=20,f1=(16,-10),f2=(2,-10),b1=(36,-66),b2=(22,-66),arms=.2)]
# かみつき2回（slash）：引いて→かむ→もう一度
b0=dict(f1=(16,0),f2=(-8,0),b1=(34,-60),b2=(10,-52));b1=dict(f1=(42,0),f2=(24,0),b1=(-16,-40),b2=(-30,-34))
slash=[Q(**b0,neck=-26,head=12,jaw=.3,x=-2),Q(**b0,neck=-44,head=0,jaw=.6,x=-5,arms=.3),Q(**b0,neck=-50,head=-6,jaw=.9,x=-6,arms=.4),Q(**b0,neck=-50,head=-6,jaw=1,x=-6,arms=.45),Q(**b1,neck=6,head=6,jaw=1,x=5,arms=.1,bell=1),Q(**b1,neck=12,head=10,jaw=.05,x=7,bell=1.3),Q(**b1,neck=10,head=14,jaw=.05,x=6,bell=-.5),Q(**b0,neck=-6,head=16,jaw=.2,x=2)]
# 前足のなぎはらい（sweep）：手をふり上げて、はらう
u0=dict(f2=(-4,0),b1=(38,-70),b2=(22,-64))
sweep=[Q(**u0,f1=(30,-60),pitch=-5,neck=-20,head=20),Q(**u0,f1=(76,-50),pitch=-12,neck=-34,head=24,jaw=.3,arms=.2),Q(**u0,f1=(98,-46),pitch=-20,neck=-46,head=28,jaw=.5,arms=.3),Q(**u0,f1=(104,-44),pitch=-22,neck=-50,head=28,jaw=.5,arms=.4),Q(f2=(-14,0),b1=(10,-46),b2=(-6,-40),f1=(72,6),pitch=0,neck=-8,head=16,jaw=.8,x=5),Q(f2=(-20,0),b1=(6,-46),b2=(-10,-40),f1=(34,-4),pitch=4,neck=2,head=18,jaw=.4,x=6),Q(f2=(-14,0),b1=(14,-46),b2=(0,-40),f1=(6,-10),pitch=2,neck=-6,head=18,x=4)]
hw=dict(f1=(8,0),f2=(-6,0),b1=(40,-78),b2=(28,-76),pitch=-11);roar=tween([Q(**stand,neck=0,head=20),Q(**hw,neck=-58,head=-50,jaw=.5,arms=.7)],3,False)+[Q(**hw,neck=-62-i%2*3,head=-56-i%2*3,jaw=.7+i%2*.15,arms=1.1+i%2*.12,sway=i*3,bell=(-1.2 if i%2 else 1.2)) for i in range(6)]
skid=[Q(pitch=7,neck=-16,head=16,jaw=.3,f1=(56,14),f2=(44,14),b1=(56,-92),b2=(46,-92),tail=-60,arms=.7,bell=1.6),Q(pitch=7,neck=-4,head=26,jaw=.6,f1=(54,14),f2=(42,14),b1=(60,-96),b2=(50,-96),tail=-40,arms=.1,bell=.6),Q(pitch=7,neck=2,head=30,jaw=.7,f1=(54,14),f2=(42,14),b1=(60,-96),b2=(50,-96),tail=-36,sway=3)]
fl=dict(f1=(78,-120),f2=(66,-120),b1=(78,-130),b2=(66,-128),flat=1);stagger=[Q(**fl,neck=18,head=20,jaw=.6,arms=-.3,tail=-30),Q(**fl,neck=22,head=22,jaw=.4,arms=-.35,tail=-28,sway=3,y=.6)]
death=[Q(pitch=-10,neck=-54,head=-24,jaw=.9,f1=(26,-20),f2=(6,-20),b1=(38,-60),b2=(26,-60),arms=1.2,bell=1.4),Q(pitch=-6,neck=-40,head=0,jaw=.8,f1=(30,-30),f2=(10,-30),b1=(44,-80),b2=(32,-80),arms=1,sway=3,bell=-1),Q(pitch=8,neck=6,head=26,jaw=.6,f1=(60,-90),f2=(44,-90),b1=(46,-80),b2=(34,-80),arms=.5),Q(**fl,neck=20,head=20,jaw=.6,arms=0,tail=-40),Q(**fl,neck=26,head=10,jaw=.4,arms=-.4,tail=-60,y=.6),Q(**fl,neck=30,head=4,jaw=.3,arms=-.55,tail=-70,y=1,eye=0)]
BASE=dict(idle=(5,1,tween(idle)),walk=(12,1,tween(walk)),run=(16,1,tween(run)),crouch=(8,1,crouch),leap=(6,0,leap),slam=(8,0,slam),slash=(10,0,slash),sweep=(10,0,sweep),roar=(9,0,roar),skid=(7,0,skid),stagger=(5,1,stagger),death=(6,0,death))
ANIMS=dict(BASE)
for n,(f,l,ps) in BASE.items():
    if n!='death': ANIMS[n+'_2']=(f,l,[dict(p,rage=1) for p in ps])
def save():
    with Pool(4) as pool: sheet(os.path.join(HERE,'..','..','..'),'grave_wolf',{n:(f,l,pool.map(fig,p)) for n,(f,l,p) in ANIMS.items()},10)
def grave_arm():
    """地面からのびる死人のうで（第1ステージのボスの かねの攻撃）"""
    A=Parts(34,58);P=lambda x,y,r:(x,y,r);k=dict(blot=.7,blotc=ROT,grit=.15)
    A.put(SKIN,[[P(16,60,4.6),P(14.6,46,4.2),P(17,33,3.4)]],rad=3,**k);A.put(SKIN,[[P(17,34,3.8),P(18.4,27,3.7),P(17,18,2.4)]],rad=3,drop=.3,**k);A.put(SKIN,[[P(17,17,3.2),P(17.4,14,3.6)]],rad=2.4,drop=.3,**k)
    for a,b,c in (((14.6,13),(10.4,8),(11.6,3)),((16.4,11),(15,5),(17.2,.8)),((18.6,11),(20.4,5),(21.6,1.4)),((20,13),(24.8,8.6),(25,4))): A.put(SKIN,[[P(*a,1.5),P(*b,1.3),P(*c,.6)]],rad=1.2,drop=.4,**k)
    A.put(SKIN,[[P(14.4,17,1.6),P(9.4,16,1.4),P(7.4,12,.6)]],rad=1.2,drop=.4,**k);A.tint(MEAT,.7,[[P(16,40,1),P(19,31,.6)],[P(13,52,1.4),P(16,48,.8)]],blur=.5);A.tint((60,52,56),.6,[[P(14,44,.4),P(15.6,28,.4)]],blur=.3)
    Image.fromarray(A.finish(lift=.56),'RGBA').save(os.path.join(HERE,'..','..','..','assets','sprites','grave_arm.png'))
if __name__=='__main__': save();grave_arm()
