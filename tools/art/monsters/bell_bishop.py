"""鐘の司教（第4ステージのボス）。大きな青銅の鐘を やどかりのように せおい、何本もの長い腕で はう司教。冠が目までめりこみ、口だけが歌っている。
第2形態（_2）は鐘がくだけて、やせて背の高い体が立ち上がる。武器は鐘のついた杖。割れた鐘のふちが首かせのように残る。動きは scripts/enemies/bell_bishop.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=320,240,226,150
BRZ=(164,118,62);BRZD=(84,54,34);VERD=(74,146,124);EDGE=(250,222,160);SKIN=(168,150,150);SKIND=(96,72,88);ROBE=(92,40,72);ROBED=(34,14,38);ALB=(196,188,176);ALBD=(112,98,104);GOLD=(202,158,74);GOLDD=(116,80,40);BLK=(8,4,10);RED=(170,34,44);LIT=(255,226,150);TOOTH=(224,212,180)
P=lambda q,r:(q[0],q[1],r)
X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def hand(A,h,b,sh,spread=1,sc=1):
    A.put(SKIN,[[P(h,3.2*sc),P(X(h,b,4*sc),3.4*sc)]],rad=2,shade=sh,blot=.4,blotc=SKIND)
    for j in range(5):
        a=b+(j-2)*21*spread;q=X(X(h,b,4*sc),a,6*sc);A.put(SKIN,[[P(X(h,b,4*sc),1.7*sc),P(q,1.4*sc),P((X(q,a+18,6*sc)[0],min(G-.8,X(q,a+18,6*sc)[1])),.7*sc)]],rad=1.2,shade=sh*1.05,drop=.3)
def bell(A,o,an,s=1.,cr=0,lit=0,small=False):     # o=口のまん中、an=かたむき（0で口が真下）
    c,z=math.cos(math.radians(an)),math.sin(math.radians(an));K=lambda u,v:(o[0]+(u*c+v*z)*s,o[1]+(u*z-v*c)*s)
    A.put(BLK,polys=[[K(46*math.cos(t),9*math.sin(t)-1) for t in np.linspace(0,6.3,24)]],rad=2,drop=0)
    if lit: A.tint(LIT,.8*lit,[[P(K(-26,-1),4*s),P(K(0,-3),6*s),P(K(26,-1),4*s)]],blur=3*s)
    prof=[(47,0),(45,6),(38,15),(32.5,28),(29.5,44),(28,58),(24,68),(15,75),(0,77)]
    out=[K(u,v) for u,v in prof]+[K(-u,v) for u,v in prof[::-1][1:]]+[K(47*math.cos(t),-8*math.sin(t)) for t in np.linspace(math.pi,0,12)][1:-1]
    # 口のふちは手前がふくらむ
    A.put(BRZ,[[P(K(-7,76),2.6*s),P(K(-6,86),2.6*s),P(K(0,90),2.8*s),P(K(6,86),2.6*s),P(K(7,76),2.6*s)]],rad=2.4*s,blot=.5,blotc=BRZD)
    A.put(BRZ,polys=[out],rad=13*s,blot=.7,blotc=VERD,grit=.22,drop=.7);A.tint(BRZD,.55,[[P(K(24,70),4*s),P(K(27,40),7*s),P(K(40,6),5*s)]],blur=4*s);A.tint((255,236,190),.4,[[P(K(-15,66),2.4*s),P(K(-17,40),3*s),P(K(-27,12),2.6*s)]],blur=2.4*s)
    arc=lambda v,w,d=.17:[P(K(u,v-(1-(u/w)**2)*w*d),1.5*s) for u in np.linspace(-w,w,13)]
    for v,w in((8,44),(13,40),(52,28.4),(62,26.6)): A.put(BRZ,[arc(v,w)],rad=1.4*s,shade=1.15,blot=.5,blotc=BRZD,drop=.5)
    if not small:
        for k in range(7):          # いのる人のうきぼり
            u=(k-3)*8.6;w=30-abs(k-3)*.9;v=26-(1-(u/32)**2)*5;A.put(BRZ,[[P(K(u*.9,v+15),1.9),P(K(u*.96,v+8),2.6),P(K(u,v),3.2)],[P(K(u*.9,v+18.5),2)]*2],rad=1.8,shade=1.02,blot=.6,blotc=VERD,drop=.6)
        for u,v,l in((-20,60,20),(12,50,24),(26,30,20),(-31,20,14)): A.tint((120,196,168),.6,[[P(K(u,v),1.2),P(K(u*1.05,v-l*.6),1.7),P(K(u*1.1,v-l),.6)]],blur=.8)
    CR=[[(6,75),(10,62),(4,54),(12,44),(7,34),(15,24)],[(-46,2),(-36,12),(-38,20),(-28,30),(-30,40),(-20,46)],[(30,0),(24,12),(30,22),(22,32),(26,46),(16,54)],[(-14,72),(-10,58),(-18,50),(-9,38),(-14,26),(-4,12),(-8,0)]]
    for q in CR[:cr]: A.tint(BLK,1,[[P(K(*w),1.6*s) for w in q]],blur=.2);A.tint(LIT,.75,[[P(K(*w),.7*s) for w in q]],blur=.3)
    return K
def head(A,o,an,jaw,lit,sc=1.,two=0):       # 顔と、目までめりこんだ冠
    q=math.radians(an);R=lambda x,y:(o[0]+(x*math.cos(q)-y*math.sin(q))*sc,o[1]+(x*math.sin(q)+y*math.cos(q))*sc);r=lambda v:v*sc
    A.put(SKIN,[[P(R(-3,-3),r(8.6)),P(R(3,1),r(8))],[P(R(5,4),r(5.6)),P(R(9,6+jaw*.2),r(3.6))]],rad=5,blot=.45,blotc=SKIND)
    A.put(SKIN,[[P(R(-1,7),r(4)),P(R(5,11+jaw),r(3.6)),P(R(11,11+jaw),r(2.8))]],rad=3,blot=.45,blotc=SKIND,shade=.9)
    A.put(BLK,polys=[[R(1,6),R(12,6.4),R(13,8+jaw*.5),R(11.4,9.4+jaw),R(4,9.6+jaw)]],rad=1,drop=0);A.tint(LIT,min(1,lit),[[P(R(6,8+jaw*.5),r(1+jaw*.22)),P(R(10,8+jaw*.5),r(.8+jaw*.18))]],blur=1)
    for k in range(5): A.put(TOOTH,polys=[[R(3.4+k*2,6),R(5+k*2,6.2),R(4.2+k*2,8.6)]],rad=.5,drop=0);A.put(TOOTH,polys=[[R(4+k*1.8,10+jaw),R(5.4+k*1.8,10+jaw),R(4.7+k*1.8,7.6+jaw)]],rad=.5,drop=0)
    A.tint(SKIND,.8,[[P(R(2,3),.6),P(R(9,3.6),.5)],[P(R(11,2),.8)]*2],blur=.3)
    # 冠（ミトラ）：黒ずんだ血のしみ
    A.put(ALB,polys=[[R(-13,-1),R(11,1),R(12,-9),R(9,-24),R(0,-40),R(-11,-26),R(-15,-12)]],rad=6,lines=.12,ang=80+an,blot=.35,blotc=ALBD,drop=.6);A.put(GOLD,[[P(R(-13,-3),r(2)),P(R(0,-1),r(2.2)),P(R(11.4,-2),r(2))]],rad=1.8,blot=.3,blotc=GOLDD);A.put(GOLD,[[P(R(-2,-4),r(1.5)),P(R(-1,-20),r(1.6)),P(R(0,-37),r(1))]],rad=1.4,blot=.3,blotc=GOLDD);A.put(RED,[[P(R(-1,-17),r(2.2))]*2],rad=1.6,drop=.4);A.put(GOLD,[[P(R(-8,-16),r(1)),P(R(6.5,-15),r(1))]],rad=1,blot=.3,blotc=GOLDD)
    A.tint((90,14,22),.75,[[P(R(2,1),r(1.4)),P(R(3,7),r(.6))],[P(R(8,1),r(1.2)),P(R(9,9),r(.5))],[P(R(-4,0),r(1)),P(R(-4,5),r(.4))]],blur=.4)
    A.put(RED,polys=[[R(-12,-3),R(-19,8),R(-21,19),R(-15,18),R(-9,2)]],rad=1.6,lines=.2,ang=100,drop=.4)
    return R
# ---------- 第1形態：鐘をせおって はう ----------
D=dict(bx=-22,by=40,ba=-14,hx=58,hy=50,hd=4,jaw=2,lit=.4,legs=((-58,0),(-32,0),(2,0),(26,0)),ax=92,ay=0,bxh=70,byh=0,cr=0,tuck=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig1(p):
    A=Parts(W,H);b=(CX+p['bx'],G-p['by']);an=p['ba'];c,z=math.cos(math.radians(an)),math.sin(math.radians(an));K=lambda u,v:(b[0]+u*c+v*z,b[1]+u*z-v*c);hd=(CX+p['hx'],G-p['hy']);tk=p['tuck']
    def limb(o,ft,sh,l=36,bend=-1,sc=1):
        k=ik(o,ft,l,l,bend);dx=ft[0]-k[0];A.put(ROBE,[[P(o,6.4*sc),P(mid(o,k,.6),5.4*sc),P(k,4.4*sc)]],rad=4,lines=.22,ang=60,shade=sh,blot=.5,blotc=ROBED,drop=.5)
        A.put(SKIN,[[P(k,4*sc),P(mid(k,ft,.35),4*sc),P(mid(k,ft,.85),2.6*sc),P(ft,2.6*sc)]],rad=3,shade=sh,blot=.45,blotc=SKIND,drop=.5);A.put(ROBE,polys=[[add(k,(-6,-5)),add(k,(6,-4)),add(mid(k,ft,.3),(7,3)),add(mid(k,ft,.4),(1,8)),add(mid(k,ft,.28),(-8,4))]],rad=2.4,shade=sh*.95,lines=.25,ang=80,blot=.5,blotc=ROBED);A.put(GOLD,[[P(add(mid(k,ft,.27),(-7,3)),.8),P(add(mid(k,ft,.38),(1,7)),.8),P(add(mid(k,ft,.27),(7,3)),.8)]],shade=sh,rad=.8)
        hand(A,ft,30 if ft[1]>G-12 else math.degrees(math.atan2(ft[1]-k[1],ft[0]-k[0])),sh,.8,sc)
    if tk<1:
        far=[1,3] ;L=p['legs']
        for i in far: limb(K(-20+i*14,2),(CX+L[i][0]+8,G-4-L[i][1]),.5)
        limb(K(34,8) if True else 0,(CX+p['bxh'],G-4-p['byh']),.55,38)
        # 首と胴：鐘の口から のび出る
        n=K(26,2);A.put(ROBE,[[P(K(6,6),17),P(n,16),P(mid(n,hd,.6),11),P(add(hd,(-8,6)),8)]],rad=9,lines=.2,ang=10,blot=.5,blotc=ROBED,drop=.6)
        for k in range(5): q=mid(n,hd,.1+k*.17);A.put(ALB,polys=[[add(q,(-4,4)),add(q,(5,3)),add(q,(5,15-k)),add(q,(1,20-k)),add(q,(-4,14-k))]],rad=2,lines=.2,ang=90,blot=.4,blotc=ALBD,shade=.85)
        A.put(GOLD,[[P(add(mid(n,hd,.72),(-4,-9)),1.6),P(add(mid(n,hd,.76),(0,2)),1.8),P(add(mid(n,hd,.72),(2,11)),1.6)]],rad=1.4,blot=.3,blotc=GOLDD)
        head(A,hd,p['hd'],p['jaw'],p['lit'])
    bell(A,b,an,1,p['cr'],p['lit'] if tk else 0)
    if tk<1:
        for i in (0,2): limb(K(-30+i*14,-2),(CX+L[i][0],G-4-L[i][1]),1.)
        limb(add(mid(n,hd,.25),(0,2)),(CX+p['ax'],G-4-p['ay']),1.05,40,-1,1.1)
    elif tk<2:      # 指だけが ふちから出ている
        for u in(-34,-14,14,34): hand(A,K(u,-6),100,.95,.6,.9)
    return Image.fromarray(A.finish((1.02,.99,1.0),lift=.46),'RGBA')
def roll(i):       # 鐘にこもって ころがる
    a=i*45.;t=math.radians(a);A=Parts(W,H);m=38;ey=0;c=(CX,G-46);o=(c[0]-math.sin(t)*m,c[1]+math.cos(t)*m);bell(A,o,a,.96,0,.7);return Image.fromarray(A.finish((1.02,.99,1.0),lift=.46),'RGBA')
# ---------- 第2形態：立ち上がった司教 ----------
E=dict(x=0,h=58,lean=8,nfx=-12,nfy=0,ffx=14,ffy=0,ca=70,ce=36,ha=100,he=30,hd=6,ka=-82,jaw=2,lit=.6,fl=0,up=0)
def R2(**k): d=dict(E);d.update(k);d['two']=1;return d
def fig2(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));f=p['fl'];s1,s2=T(9,50),T(-8,51)
    def arm(s,an,el,sh):
        e=X(s,an,27);b=an-el;h=X(e,b,27);A.put(SKIN,[[P(e,3.4),P(mid(e,h,.4),3.4),P(h,2.2)]],rad=2.4,shade=sh,blot=.45,blotc=SKIND);A.put(ROBE,[[P(s,6.4),P(mid(s,e,.6),5.6),P(e,5.4)]],rad=4,shade=sh,lines=.22,ang=an,blot=.5,blotc=ROBED,drop=.5)
        q=mid(e,h,.35);A.put(ROBE,polys=[[X(e,b-90,5),X(q,b-90,6),add(q,(2,6)),add(q,(-2-f*.4,24)),add(e,(-7-f*.5,20)),add(e,(-5,4))]],rad=2.6,shade=sh*.95,lines=.25,ang=84,blot=.5,blotc=ROBED);A.put(GOLD,[[P(add(q,(-2-f*.4,24)),1),P(add(e,(-7-f*.5,20)),1)]],rad=.8,shade=sh);return h,b
    h,b=arm(s1,p['ha'],p['he'],.55);hand(A,h,b,.55,1,.9)
    # 衣：長くのび、すそは裂けている。足は手になっている
    for fx,fy,sh in((p['ffx'],p['ffy'],.55),(p['nfx'],p['nfy'],1)):
        ft=(hip[0]+fx,G-4-fy);k=ik(add(hip,(fx*.2,0)),ft,29,29,-1);A.put(SKIN,[[P(k,4),P(mid(k,ft,.4),3.8),P(ft,2.6)]],rad=2.6,shade=sh,blot=.45,blotc=SKIND);hand(A,ft,28,sh,.8,1)
        A.put(ROBE,[[P(add(hip,(fx*.2,-2)),9),P(mid(hip,k,.6),8),P(k,6.4)]],rad=5,shade=sh,lines=.24,ang=80,blot=.5,blotc=ROBED)
    A.put(ROBE,polys=[[T(-10,8),T(10,6),add(T(12,-14),(-f*.3,0)),add(T(8,-34),(-f*.8,0)),add(T(4,-28),(-f,0)),add(T(-1,-42),(-f*1.3,0)),add(T(-6,-32),(-f*1.5,0)),add(T(-13,-46),(-f*2,0)),add(T(-15,-20),(-f,0))]],rad=5,lines=.3,ang=84,blot=.5,blotc=ROBED,drop=.6)
    A.put(ROBE,[[P(T(0,0),10),P(T(0,18),10.4),P(T(0,36),12.6),P(T(0,48),11.4)]],rad=8,lines=.2,ang=85,blot=.5,blotc=ROBED,drop=.6)
    # 肋骨が のぞく胸、金の肩かけ
    A.put(BLK,polys=[[T(3,20),T(12,24),T(12.6,42),T(4,44)]],rad=2,drop=0)
    for k in range(5): A.put(TOOTH,[[P(T(2.4,22+k*4.6),1),P(T(8,24+k*4.6),1.3),P(T(12.6,23+k*4.4),.9)]],rad=1,shade=.95,drop=.4)
    A.tint(LIT,.55*min(1,p['lit']),[[P(T(7,28),2.4),P(T(8,38),2.4)]],blur=1.6)
    A.put(ALB,polys=[[T(-6,49),T(0,50),T(1,20),add(T(1,-20),(-f*.5,0)),add(T(-4,-24),(-f*.5,0)),add(T(-7,-18),(-f*.5,0)),T(-7,20)]],rad=2.4,lines=.14,ang=86,blot=.35,blotc=ALBD,drop=.5)
    for k in range(4): A.put(GOLD,[[P(T(-3,40-k*15),2),P(T(-3,33-k*15),2)],[P(T(-5.4,37.4-k*15),1.3),P(T(-.6,37.4-k*15),1.3)]],rad=1.2,blot=.3,blotc=GOLDD,drop=.3)
    A.put(GOLD,[[P(T(-11,3),1.5),P(T(0,1),1.6),P(T(11,3),1.5)]],rad=1.2,blot=.3,blotc=GOLDD)
    hd=T(6,68);A.put(SKIN,[[P(T(1,50),5),P(T(3,59),4),P(hd,4)]],rad=3,blot=.45,blotc=SKIND)
    head(A,hd,p['hd'],p['jaw'],p['lit'],.92)
    # 首かせになった 鐘のふち
    o=T(1,53);K=lambda t,r=1:(o[0]+26*r*math.cos(t),o[1]+8*r*math.sin(t)+3)
    A.put(BRZ,[[P(K(t),3.4+1.6*math.sin(t*2)) for t in np.linspace(-.3,3.5,14)]],rad=3,blot=.7,blotc=VERD,grit=.2,drop=.7);[A.put(BRZ,polys=[[K(t-.16),K(t+.16),add(K(t),(3*math.cos(t),-l))]],rad=1.8,blot=.7,blotc=VERD) for t,l in((3.4,17),(2.9,12),(-.2,14),(.25,9))]
    # 杖：先に小さな鐘
    e=X(s2,p['ca'],27);bb=p['ca']-p['ce'];h=X(e,bb,27);k=math.radians(p['ka']);S_=lambda u,v:(h[0]+u*math.cos(k)-v*math.sin(k),h[1]+u*math.sin(k)+v*math.cos(k))
    lo=-46
    while S_(lo,0)[1]>G-1 and lo<0: lo+=2
    A.put(GOLD,[[P(S_(lo,0),1.5),P(S_(0,0),1.8),P(S_(52,0),1.8)]],rad=1.6,blot=.4,blotc=GOLDD,drop=.6);A.put(GOLD,[[P(S_(52+9*math.sin(t),9-9*math.cos(t)),1.9-.12*t) for t in np.linspace(0,4.6,14)]],rad=1.5,blot=.4,blotc=GOLDD);A.put(GOLD,[[P(S_(40,-3),1.4),P(S_(40,3),1.4)],[P(S_(46,-3),1.3),P(S_(46,3),1.3)]],rad=1.2)
    bt=S_(52,17);sw=p['fl']*2;bell(A,(bt[0]-sw*.5,min(G-1,bt[1]+16)),sw,.2,0,0,True)
    arm(s2,p['ca'],p['ce'],1);hand(A,X(h,bb,-3),bb,1.02,.35,.9)
    return Image.fromarray(A.finish((1.02,.99,1.0),lift=.46),'RGBA')
def fig(p): return p if isinstance(p,Image.Image) else roll(p) if isinstance(p,int) else fig2(p) if p.get('two') else fig1(p)
L0=D['legs']
def wk(i,n=8):
    o=[]
    for j,(x,_) in enumerate(L0): t=(i/n+j*.25)*2*math.pi;o.append((x+math.cos(t)*9,max(0,math.sin(t))*8))
    t=i/n*2*math.pi;return Q(legs=tuple(o),ax=88+math.cos(t)*12,ay=max(0,math.sin(t))*12,bxh=68-math.cos(t)*12,byh=max(0,-math.sin(t))*12,by=40+math.sin(t*2)*2,ba=-14+math.sin(t)*3,hy=50+math.cos(t*2)*2,jaw=3)
idle=[Q(hy=50+[0,1.4,2.4,1.4][i],by=40+[0,.8,1.4,.8][i],jaw=[1,3,5,3][i],hd=[4,3,1,3][i]) for i in range(4)];walk=[wk(i) for i in range(8)]
s0=Q(ax=54,ay=84,hx=48,hy=60,hd=-12,jaw=8,bx=-28,ba=-22,by=44,lit=.8);s1=Q(ax=136,ay=10,hx=72,hy=40,hd=14,jaw=5,bx=-12,ba=-6,by=38);s2=dict(s1,ax=128,ay=0);slash=[Q(ax=84,ay=40),s0,s0,s0,s0,s1,s2,s2,Q(ax=110)]
m0=Q(bx=-34,by=74,ba=-38,hx=34,hy=92,hd=-26,jaw=9,ax=70,ay=70,bxh=56,byh=62,legs=((-62,0),(-38,0),(-10,0),(10,0)),lit=1);m1=Q(bx=0,by=22,ba=10,hx=66,hy=26,hd=20,jaw=4,ax=112,bxh=96,legs=((-60,0),(-40,0),(-16,8),(10,6)));slam=[Q(bx=-28,by=56,ba=-24,hx=48,hy=70,hd=-10,ax=80,ay=30,bxh=62,byh=26),m0,m0,m0,dict(m0,by=77),m1,m1,m1,Q(by=34,ba=-4)]
t0=Q(hx=44,hy=40,by=30,ba=-4,ax=70,bxh=50,legs=((-50,0),(-30,0),(-6,0),(14,0)),jaw=1);tk=[t0]+[dict(D,tuck=1,by=4,bx=0,ba=0,lit=.4)]+[dict(D,tuck=1,by=6,bx=0,ba=q,lit=1.) for q in (7,-7,5,-5)]
toll=tk+tk[2:6];emerge=[tk[1],dict(t0,jaw=6),idle[0]]
daze=[Q(hx=62,hy=15+i,hd=30,jaw=5+i*2,lit=.2,by=26,ba=8,bx=-14,ax=102,bxh=84,legs=((-70,0),(-46,0),(-8,0),(14,0))) for i in(0,1)]
cry=[Q(hy=70+i,hx=46,hd=-30,jaw=12,lit=1.2,ax=96+i*3,bx=-28,ba=-24,by=46,cr=i+1) for i in range(4)]
brk=[Q(hy=66,hx=46,hd=-26,jaw=12,lit=1.2,bx=-26,ba=-20,by=42,cr=4),Q(hy=30,hx=52,hd=24,jaw=2,bx=-20,ba=-6,by=30,cr=4,lit=1.4),R2(h=34,lean=50,nfx=-20,ffx=16,ca=70,ce=10,ka=-40,ha=70,hd=40),R2(h=48,lean=26,ca=60,ha=70,hd=10,ka=-60),R2(h=60,lean=-6,ca=-50,ce=30,ha=-150,he=-20,ka=-92,hd=-18,jaw=11,lit=1.3,fl=2),R2(h=61,lean=-8,ca=-54,ce=30,ha=-154,he=-20,ka=-94,hd=-22,jaw=12,lit=1.4,fl=3)]
idle2=[R2(h=58-[0,.6,1.2,.6][i],fl=[0,1,0,-1][i],jaw=[1,2,4,2][i],ha=100+[0,2,4,2][i]) for i in range(4)];walk2=[]
for i in range(8): t=i/8*2*math.pi;walk2.append(R2(nfx=1+math.cos(t)*15,nfy=max(0,math.sin(t))*6,ffx=1-math.cos(t)*15,ffy=max(0,-math.sin(t))*6,h=56+abs(math.sin(t))*2,lean=11,fl=3+math.sin(t),ha=100-math.sin(t)*14,ca=70+math.sin(t)*5))
a0=R2(lean=-10,ca=-130,ce=30,ka=-150,x=-5,ha=60,hd=-8,jaw=7,h=55,lit=.9);a1=R2(lean=26,ca=20,ce=6,ka=4,x=8,ha=130,h=50,nfx=-22,ffx=22,fl=6,hd=14,jaw=4);a2=dict(a1,ca=50,ka=24,fl=3);slash2=[R2(ca=20,ka=-110),a0,a0,a0,a0,a1,a2,a2,idle2[0]]
c0=R2(lean=-4,ca=-60,ce=20,ka=-88,ha=-60,he=30,hd=-20,jaw=10,lit=1.2,fl=1);cast=[R2(ca=10),c0,dict(c0,fl=-2,h=59),dict(c0,fl=2,h=60),dict(c0,fl=-2,h=59),dict(c0,fl=2),R2(lean=14,ca=66,ce=10,ka=-84,h=52,hd=10,jaw=5,fl=4),idle2[0]]
daze2=[R2(lean=34,h=34+i,nfx=-24,ffx=14,ca=60,ce=10,ka=-86,ha=86,he=10,hd=34,jaw=3+i*2,lit=.2) for i in(0,1)]
death=[R2(lean=-16,h=52,ca=-20,ka=-70,ha=-100,hd=-24,jaw=12,lit=1.3),R2(lean=20,h=36,nfx=-24,ffx=12,ca=60,ka=-60,ha=80,hd=24,jaw=6,lit=.8),R2(lean=56,h=24,nfx=-32,ffx=2,ca=44,ce=4,ka=-14,ha=60,hd=48,lit=.5),R2(lean=80,h=22,nfx=-40,ffx=-26,ca=16,ce=2,ka=2,ha=30,he=0,hd=74,x=-24,lit=.2,jaw=5),R2(lean=82,h=21,nfx=-40,ffx=-26,ca=14,ce=2,ka=2,ha=26,he=0,hd=78,x=-24,lit=0,jaw=6)]
ANIMS=dict(idle=(4,1,idle),walk=(8,1,walk),slash=(11,0,slash),slam=(10,0,slam),toll=(8,0,toll),emerge=(8,0,emerge),roll=(12,1,[7,0,1,2,3,4,5,6][1:]+[7]),daze=(3,1,daze),stagger=(3,1,daze),roar=(6,0,cry),shatter=(5,0,brk),
  idle_2=(4,1,idle2),walk_2=(9,1,walk2),slash_2=(11,0,slash2),cast_2=(7,0,cast),daze_2=(3,1,daze2),stagger_2=(3,1,daze2),roar_2=(6,0,brk[4:]*2),death=(5,0,death))
def minibell(): A=Parts(48,56);bell(A,(24,48),0,.46,0,0,True);A.put(BRZ,[[P((24,46),3),P((24,50),3.4)]],rad=2.4);return Image.fromarray(A.finish((1.02,.99,1.0),lift=.46),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..');minibell().save(os.path.join(R,'assets','sprites','bishop_bell.png'))
    with Pool() as q: sheet(R,'bell_bishop',{n:(f,l,q.map(fig,ps)) for n,(f,l,ps) in ANIMS.items()},8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],s0,s1,m0,m1,tk[2],emerge[1],1,3,daze[1],cry[3],brk[2],brk[5],idle2[0],walk2[1],a0,a1,c0,daze2[0],death[4]]
        with Pool() as q: I=q.map(fig,T)
        o=Image.new('RGB',(W*7,H*3),(38,40,52))
        for i,m in enumerate(I): m=preview(m,1);o.paste(m,(i%7*W,i//7*H),m)
        m=preview(minibell(),1);o.paste(m,(0,0),m);o.save(sys.argv[1])
    else: save()
