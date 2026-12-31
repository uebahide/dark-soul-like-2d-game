"""糸引きの騎士（boss_w3_knight うろの騎士）。中身のない よろい。大樹の細い根が 糸になって、上から あやつっている。
第2形態（b_ のつく動き）は、糸が切れて くずれた よろいの中から 根があふれ出し、よつんばいの虫のようになる。大剣は しっぽの先。動きは scripts/enemies/puppet_knight.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=300,176,166,132
AR=(134,138,152);ARD=(34,36,52);ARL=(214,220,232);RU=(140,82,52);RT=(150,116,80);RTD=(48,34,32);BLK=(5,5,11);IR=(158,162,178);IRD=(46,48,62);CP=(96,30,42);CPD=(28,12,24);GO=(190,152,80);EY=(120,235,140);ST=(196,186,160);SA=(255,176,70)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
def ang(a,b): return math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
TOP=[-34,-12,0,14,36]      # 糸が 絵の上のはしを通る場所（ゲームのほうで 続きを描く）
D=dict(k=1,x=0,pel=(0,-46),lean=4.,hd=6.,rh=(26,-46),lh=(-22,-44),rf=(14,0),lf=(-10,0),sw=-62.,t=0.,str=1,op=0,rk=6,lk=6,re=8,le=-8,gap=0.,sword=1)
def Q(**k): d=dict(D);d.update(k);return d
def sword(A,h,an,s=1.,sh=1.):
    A.put(GO,[[P(X(h,an-90,7*s),1.6),P(X(h,an+90,7*s),1.6)]],rad=1,shade=sh,blot=.5,blotc=RU,drop=.4);A.put(RTD,[[P(X(h,an+180,11*s),1.7),P(h,1.7)]],rad=1,shade=sh*1.3,drop=.3);A.put(GO,[[P(X(h,an+180,12*s),2.4)]*2],rad=1.3,shade=sh,drop=.3)
    e=X(h,an,62*s);n=lambda q,o:X(q,an+90,o);b=X(h,an,2);A.put(IR,polys=[[n(b,-4.6*s),n(mid(b,e,.5),-4.2*s),n(mid(b,e,.55),-2.6*s),n(mid(b,e,.62),-4*s),n(mid(b,e,.9),-3.2*s),e,n(mid(b,e,.88),3.6*s),n(mid(b,e,.4),4.4*s),n(mid(b,e,.35),2.8*s),n(mid(b,e,.28),4.6*s),n(b,4.6*s)]],rad=2.8,shade=sh,blot=.5,blotc=IRD,grit=.25,drop=.55);A.tint(ARL,.7,[[P(n(b,-2),.7),P(n(e,-.6),.5)]],blur=.4);A.tint(RU,.5,[[P(mid(b,e,.3),2.6),P(mid(b,e,.45),1.4)],[P(mid(b,e,.7),1.8)]*2],blur=1)
def plate(A,a,b,r0,r1,sh=1,cuff=1):
    A.put(AR,[[P(a,r0),P(mid(a,b,.5),(r0+r1)/2*1.04),P(b,r1)]],rad=r0*.72,shade=sh,blot=.5,blotc=ARD,grit=.24,drop=.55);A.tint(RU,.4,[[P(mid(a,b,.7,1),r1*.6)]*2],blur=1.4)
    if cuff: an=ang(a,b);A.put(GO,[[P(X(b,an-90,r1*1.02),1.1),P(X(b,an+90,r1*1.02),1.1)]],rad=.8,shade=sh*.9,blot=.5,blotc=RU,drop=.3)
def roots(A,a,b,n,s,sh,t,r=1.3):
    for z in range(n): o=(z-(n-1)/2)*s;A.put(RT,[[P(add(a,(o*.6,0)),r),P(add(mid(a,b,.5),(o*1.4+2*math.sin(t+z*2),o*.4)),r*.9),P(add(b,(o*.6,0)),r)]],rad=r*.7,shade=sh*(.8+.12*(z%3)),blot=.5,blotc=RTD,drop=.35)
def helm(A,o,an,op,sh=1,s=1.):
    a=math.radians(an);V=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*s,o[1]+(x*math.sin(a)+y*math.cos(a))*s)
    A.put(CP,[[P(V(-3,-11),3.2*s),P(V(-12,-16),3.4*s),P(V(-20,-8),2.4*s),P(V(-24,3),.8)]],rad=2.2*s,shade=sh*.9,blot=.5,blotc=CPD,lines=.7,ang=120,drop=.45)
    A.put(AR,[[P(V(-1.6,-3),9.6*s),P(V(0,4),8*s)]],rad=6*s,shade=sh,blot=.5,blotc=ARD,grit=.24,drop=.6)
    A.put(BLK,polys=[[V(1,-5),V(8.6,-4),V(9,3),V(7,10),V(0,10)]],rad=1,drop=0)     # からっぽの中
    for z in range(4): A.put(RT,[[P(V(1+z*1.9,9),.9),P(V(2+z*1.6,3-(z%2)*3),.5)]],rad=.6,shade=sh*.8,drop=.1)
    A.put(EY,[[P(V(5.4,-1.4),1.2*s)]*2],rad=.6,shade=1.5,drop=0)
    # めん（上に開く）
    if op: v=[V(-2,-9),V(9,-15),V(14,-10),V(4,-5)]
    else: v=[V(2,-6),V(11,-3),V(13,2),V(9,6),V(2,5)]
    A.put(AR,polys=[v],rad=2.4*s,shade=sh*1.05,blot=.5,blotc=ARD,grit=.22,drop=.5)
    if not op: A.put(BLK,[[P(V(4,-1),1),P(V(11.6,.4),.9)]],rad=.4,drop=0);A.put(EY,[[P(V(8,-.4),.8)]*2],rad=.4,shade=1.4,drop=0)
    A.put(GO,[[P(V(-9,-5),1),P(V(-1,-12.6),1.4),P(V(7,-9),1)]],rad=.8,shade=sh,blot=.5,blotc=RU,drop=.3)
def fig1(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);O=(CX+p['x'],G);B=lambda q:(O[0]+q[0],O[1]+q[1]);pel=B(p['pel']);a=math.radians(p['lean']);g=p['gap'];R=lambda x,y:(pel[0]+x*math.cos(a)-y*math.sin(a),pel[1]+x*math.sin(a)+y*math.cos(a))
    ch=R(1,-22-g);hd=R(5,-46-2*g);hd=(hd[0]+p['hd']*.12,hd[1]+abs(p['hd'])*.05)
    s1=R(12,-30-g);s2=R(-12,-30-g);rh,lh,rf,lf=B(p['rh']),B(p['lh']),B(p['rf']),B(p['lf'])
    def jo(s,h,b): m=mid(s,h,.5);n=ang(s,h)+90;return X(m,n,b)
    e1,e2=jo(s1,rh,p['re']),jo(s2,lh,p['le']);k1,k2=jo(R(6,2),rf,-p['rk']),jo(R(-6,2),lf,-p['lk'])
    # 糸
    def st(tp,q):
        if p['str']: A.put(ST,[[P((O[0]+tp,-4),.62),P(mid((O[0]+tp,-4),q,.5,w),.62),P(q,.62)]],rad=.4,drop=.2)
    st(TOP[0],lh);st(TOP[1],k2)
    # マント
    if p['str'] or p['gap']<3:
        c0=R(-8,-34-g);A.put(CP,polys=[[c0,R(4,-36-g),R(-4,-12),(pel[0]-12+2*w,pel[1]+16),(pel[0]-20+3*w,pel[1]+8),(pel[0]-26+4*w,pel[1]+26),(pel[0]-30+3*w,pel[1]+10),R(-22,-14)]],rad=3.6,shade=.8,blot=.5,blotc=CPD,grit=.24,lines=.7,ang=80,drop=.5)
    def leg(h,k,f,sh):
        roots(A,h,k,3,2.4,sh,t);plate(A,mid(h,k,.12),mid(h,k,.72),7,5.6,sh);roots(A,mid(h,k,.8),mid(k,f,.2),3,2.2,sh,t+1);A.put(AR,[[P(k,5)]*2],rad=3,shade=sh,blot=.5,blotc=ARD,drop=.45);plate(A,mid(k,f,.22),mid(k,f,.82),5.4,4,sh);q=(f[0],f[1]-3);A.put(AR,[[P(q,4.2),P(add(q,(10,1.4 if f[1]>G-5 else 5)),2.2)]],rad=2.6,shade=sh,blot=.5,blotc=ARD,grit=.2,drop=.45)
    def armp(s,e,h,sh):
        roots(A,s,e,3,2.2,sh,t+2);plate(A,mid(s,e,.2),mid(s,e,.8),5,4.4,sh);roots(A,mid(s,e,.85),mid(e,h,.25),3,1.8,sh,t);plate(A,mid(e,h,.2),mid(e,h,.86),5,3.8,sh)
        for z in range(4): A.put(AR,[[P(h,2.4),P(X(h,ang(e,h)-40+z*24,5),1)]],rad=1.2,shade=sh,blot=.5,blotc=ARD,drop=.35)
        A.put(AR,[[P(add(s,(0,-2)),7.6),P(mid(s,e,.25),5.4)]],rad=4.6,shade=sh,blot=.5,blotc=ARD,grit=.24,drop=.5);A.put(GO,[[P(add(s,(-6,3)),1),P(add(s,(5,4)),1)]],rad=.7,shade=sh*.9,blot=.5,blotc=RU,drop=.3)
    armp(s2,e2,lh,.68);leg(R(-6,2),k2,lf,.7)
    # 胴（前が 戸のように開いて 中が うろ）
    roots(A,R(0,2),ch,5,3.4,.9,t);A.put(AR,[[P(R(-7,-3),5.4),P(R(7,-3),5.4)]],rad=4,blot=.5,blotc=ARD,grit=.24,drop=.5);A.put(CP,polys=[[R(-9,-1),R(9,-1),R(12+w,14),R(5,9),R(0,17),R(-6,9),R(-12+w,13)]],rad=2,blot=.5,blotc=CPD,lines=.5,ang=85,drop=.45)
    A.put(AR,[[P(add(ch,(-1,6)),9),P(add(ch,(0,-3)),13),P(add(ch,(0,-10)),10)]],rad=9,blot=.5,blotc=ARD,grit=.26,drop=.6);hl=[add(ch,q) for q in((2,-13),(9,-10),(11,-2),(8,7),(3,9),(0,0))];A.put(GO,polys=[[mid(add(ch,(5,-3)),q,1.18) for q in hl]],rad=1.4,blot=.5,blotc=RU,drop=.3);A.put(BLK,polys=[hl],rad=.8,drop=0)
    for z in range(5): A.put(RT,[[P(add(ch,(2+z*1.8,8)),1),P(add(ch,(3+z*1.3+w,-1-(z*5)%7)),.6)]],rad=.6,shade=.9,drop=.1)
    if p['op']: A.put(SA,[[P(add(ch,(5.6,-1)),3+.5*w)]*2],rad=1.6,shade=1.4,drop=0)
    A.tint(RU,.5,[[P(add(ch,(-9,2)),3)]*2],blur=2)
    roots(A,add(ch,(1,-11)),hd,4,2,.95,t+3);helm(A,hd,p['hd'],p['op'])
    leg(R(6,2),k1,rf,1.)
    if p['sword']: sword(A,rh,p['sw'])
    armp(s1,e1,rh,1.)
    st(TOP[2],add(hd,(-2,-11)));st(TOP[3],k1);st(TOP[4],rh)
    if p['str']:
        for q in(lh,rh,k1,k2,add(hd,(-2,-11))): A.put(RT,[[P(q,2)]*2],rad=1.2,blot=.4,blotc=RTD,drop=.3)
    return A
# ---------- 第2形態 ----------
D2=dict(k=2,x=0,h=30.,lean=0.,t=0.,lp=None,tail=((-34,-40),(-30,-74),(8,-88)),ta=50.,hd=10.,op=1,spread=1.,core=1.,dead=0)
def B2(**k): d=dict(D2);d.update(k);return d
def fig2(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);O=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);R=lambda x,y:(O[0]+x*math.cos(a)-y*math.sin(a),O[1]+x*math.sin(a)+y*math.cos(a));mv=p['lp'] is not None
    def limb(x0,x1,ph,sh,r,pl):
        q=(p['lp'] or 0)+ph;f=(O[0]+x1*p['spread']+(12*math.cos(q) if mv else 0),G-1-(max(0,10*math.sin(q)) if mv else 0) if p['h']<50 else O[1]+27+(x1*.12));s=R(x0,-2);k=(mid(s,f,.5)[0]+(x1-x0)*.2,min(s[1],f[1])-13);L=spline([s,k,mid(k,f,.55,(x1-x0)*.06),f],7);n=len(L)
        for z in(-1,1): A.put(RT,[[P(add(q_,(z*1.8*math.sin(i*.9),z*1.6*math.cos(i*.9))),max(.5,r*.7*(1-.7*i/n))) for i,q_ in enumerate(L)]],rad=r*.5,shade=sh,blot=.55,blotc=RTD,grit=.3,drop=.5)
        if pl: plate(A,mid(s,k,.4),mid(s,k,.98),5.6,5,sh,1);plate(A,mid(k,f,.3),mid(k,f,.7),4.6,3.4,sh,1)
        for z in(-8,-2,7): A.put(RT,[[P(add(f,(0,-3)),1.8),P(add(f,(z,.6)),.5)]],rad=1,shade=sh,blot=.5,blotc=RTD,drop=.3)
    limb(-14,-54,0,.62,4.6,0);limb(8,38,2.,.62,4.6,1);limb(-4,-26,4.,.66,4,0)
    # しっぽ（根のたば）と 大剣
    s=R(-18,-6);T=[s]+[R(*q) for q in p['tail']];L=spline(T,10);n=len(L)
    for z in(-1,0,1): A.put(RT,[[P(add(q_,(z*2.8*math.sin(i*.5+z),z*2.4*math.cos(i*.5))),(4.4-2*i/n)*(1 if z else 1.2)) for i,q_ in enumerate(L)]],rad=2.8,shade=.8 if z<1 else .95,blot=.55,blotc=RTD,grit=.3,drop=.5)
    sword(A,T[-1],p['ta'],1.05,1.);
    for z in range(4): i=n-3-z*3;A.put(RT,[[P(X(T[-1],p['ta']+180,2+z*3),3.2),P(X(T[-1],p['ta']+90*(1 if z%2 else -1),3),1.4)]],rad=1.4,shade=.95,blot=.5,blotc=RTD,drop=.4)
    # 胴のよろい（横だおし。背中がわれて 根があふれる）
    A.put(AR,[[P(R(-20,-2),9),P(R(-4,-4),12.6),P(R(12,-4),12),P(R(20,-3),8)]],rad=8,blot=.5,blotc=ARD,grit=.26,drop=.6);A.tint(RU,.5,[[P(R(-8,2),4),P(R(6,3),3)]],blur=2);A.put(GO,[[P(R(-22,-9),1.2),P(R(-19,6),1.2)],[P(R(6,-16),1.2),P(R(9,7),1.2)]],rad=.8,blot=.5,blotc=RU,drop=.3)
    A.put(BLK,polys=[[R(-13,-13),R(-3,-17),R(9,-15),R(4,-9),R(-7,-8)]],rad=.8,drop=0)
    for z in range(8): x=-12+z*3;e=R(x-4+3*math.sin(t+z),-24-(z*7)%9);A.put(RT,[[P(R(x,-10),1.8),P(R(x-1,-17),1.4),P(e,.5)]],rad=1,shade=.85+.05*(z%4),blot=.5,blotc=RTD,drop=.35)
    if p['core']: c0=R(-2,-12);A.tint(SA,.5,[[P(c0,8)]*2],blur=3.4);A.put(SA,[[P(c0,3.4*p['core']+.4*w)]*2],rad=1.8,shade=1.4,drop=0);A.put((255,240,180),[[P(c0,1.5*p['core'])]*2],rad=.8,shade=1.4,drop=0)
    A.put(CP,polys=[[R(-24,-6),R(-14,-10),R(-16,4),R(-24+w,16),R(-28,8),R(-36+2*w,14),R(-32,0)]],rad=2.4,shade=.9,blot=.5,blotc=CPD,lines=.6,ang=70,drop=.45)
    # 頭（ぶらさがる）
    hd=R(31,1+2*w);roots(A,R(17,-4),hd,5,2.2,1.,t,1.6);helm(A,hd,p['hd'],p['op'],1.,1.05)
    for z in range(5): q=X(hd,p['hd']+58,9);A.put(RT,[[P(add(q,(z*2-6,-2)),1.2),P(add(q,(z*2.6-6+w,6)),.9),P(add(q,(z*3-6+2*w,12+(z*5)%6)),.4)]],rad=.8,shade=.9,blot=.5,blotc=RTD,drop=.3)
    limb(-10,-34,1.2,1.,5,0);limb(14,54,3.4,1.05,5.4,1);limb(2,20,5.2,1.,4.6,1)
    return A
def fig(p):
    A=fig1(p) if p['k']==1 else fig2(p);im=A.finish((1.,1.,1.03),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),pel=(0,-47+2*S(c(i,4))),lean=3*S(c(i,4)+1),hd=10+8*S(c(i,4)),rh=(27,-52+2*S(c(i,4)+1)),sw=62+6*S(c(i,4)),lh=(-25,-60+3*S(c(i,4)+2)),rf=(13,-1),lf=(-9,-2+2*S(c(i,4)))) for i in range(4)]
walk=[Q(t=c(i,4),pel=(2*S(c(i,4)),-48-3*abs(S(c(i,4)))),lean=8*S(c(i,4)),hd=14*C(c(i,4)),rh=(27,-54+6*C(c(i,4))),sw=58+8*S(c(i,4)),lh=(-24,-62-6*C(c(i,4))),rf=(12+16*C(c(i,4)),-max(0,14*S(c(i,4)))),lf=(-4-16*C(c(i,4)),-max(0,-14*S(c(i,4)))),rk=10,lk=10) for i in range(4)]
slash=[Q(lean=-14,rh=(-14,-108),sw=-150,lh=(-30,-70),hd=-20,t=1,x=-4),Q(lean=-18,rh=(-20,-112),sw=-168,lh=(-32,-74),hd=-30,t=2,x=-6),Q(lean=24,rh=(46,-38),sw=16,lh=(-22,-92),hd=26,rf=(28,0),lf=(-20,-4),t=3,x=8),Q(lean=30,rh=(34,-20),sw=48,lh=(-18,-96),hd=34,rf=(28,0),lf=(-20,-8),t=4,x=9)]
limp=[Q(pel=(0,-44),lean=14,hd=62,rh=(14,-26),sw=92,lh=(4,-24),re=2,le=-3,rf=(6,0),lf=(-12,-1),t=c(i,2)*.6,rk=3,lk=3) for i in range(2)]
whirl=[Q(lean=-6,hd=-40,rh=(-34,-62),sw=184,lh=(28,-80),t=1,rf=(10,-6),lf=(-10,-10)),Q(lean=6,hd=40,rh=(40,-60),sw=-6,lh=(-30,-74),t=2,rf=(16,-8),lf=(-14,-6)),Q(lean=0,hd=0,rh=(8,-64),sw=8,lh=(-6,-84),t=3,rf=(4,-10),lf=(-2,-8))]
sway=[Q(pel=(0,-58),lean=-34,hd=-30,rh=(40,-30),sw=30,lh=(-46,-88),rf=(28,-14),lf=(10,-6),t=1),Q(pel=(0,-58),lean=30,hd=36,rh=(46,-52),sw=0,lh=(-42,-104),rf=(-24,-18),lf=(-38,-24),t=3)]
stag=[Q(pel=(-2,-24),lean=22,hd=40+6*S(c(i,3)),rh=(34,-8),sw=4,lh=(-12,-10),rf=(18,0),lf=(-24,0),rk=16,lk=4,op=1,t=c(i,3)) for i in range(3)];hurt=[Q(lean=-20,hd=-40,rh=(22,-70),sw=-40,lh=(-34,-80),t=2,x=-5,op=1)]
cut=[Q(lean=-10,hd=-50,rh=(30,-84),sw=-80,lh=(-36,-90),str=0,op=1,gap=5,pel=(0,-46),rf=(20,-6),lf=(-18,-4),t=1),Q(pel=(-4,-14),lean=30,hd=70,rh=(38,-6),sw=2,lh=(-26,-6),rf=(28,0),lf=(-30,0),rk=10,lk=10,str=0,op=1,gap=1,t=2)]
bidle=[B2(t=c(i,4),h=31+1.6*S(c(i,4)),hd=12+8*S(c(i,4)),tail=((-34,-38),(-32+2*S(c(i,4)),-72),(4+4*S(c(i,4)),-86)),ta=52+6*S(c(i,4))) for i in range(4)]
bwalk=[B2(t=c(i,6),lp=c(i,6),h=32+1.6*S(c(i,6)*2),lean=2*S(c(i,6)),hd=12+6*S(c(i,6)),tail=((-34,-38),(-32,-72),(4+3*S(c(i,6)),-86)),ta=52) for i in range(6)]
btail=[B2(h=26,lean=-6,tail=((-38,-34),(-48,-72),(-26,-100)),ta=20,t=1,hd=-6),B2(h=24,lean=-8,tail=((-40,-32),(-54,-70),(-34,-102)),ta=28,t=2,hd=-10),B2(h=30,lean=7,tail=((-26,-44),(10,-72),(56,-40)),ta=48,t=3,hd=24,x=5)]
bjump=[B2(h=19,lean=-4,spread=1.15,t=1,hd=-8,tail=((-36,-30),(-40,-62),(-10,-84)),ta=40),B2(h=62,lean=-14,spread=.95,t=2,hd=-20,tail=((-40,-20),(-60,-40),(-50,-68)),ta=10),B2(h=17,lean=4,spread=1.25,t=3,hd=30,tail=((-34,-36),(-28,-70),(12,-76)),ta=60)]
bsweep=[B2(h=24,lean=4,tail=((-44,-10),(-70,-4),(-84,4)),ta=176,t=1,hd=30),B2(h=30,lean=-4,tail=((-6,-26),(34,-8),(62,14)),ta=6,t=2,hd=-6),B2(h=28,lean=-2,tail=((-10,-34),(8,-30),(30,2)),ta=36,t=3,hd=4)]
bstag=[B2(h=17,lean=6,spread=1.2,hd=44+6*S(c(i,3)),t=c(i,3),core=1.6,tail=((-34,-22),(-58,-24),(-74,2)),ta=170) for i in range(3)];bhurt=[B2(h=34,lean=-12,hd=-24,t=2,core=1.4,x=-5)]
death=[B2(h=36,lean=-14,hd=-34,t=1,core=1.8,x=-4),B2(h=19,lean=8,hd=40,t=2,core=1.2,spread=1.2,tail=((-34,-22),(-58,-20),(-74,6)),ta=172),B2(h=12,lean=6,hd=60,t=3,core=.6,spread=1.32,tail=((-34,-8),(-58,-4),(-74,8)),ta=176),B2(h=11,lean=5,hd=70,t=3,core=0,spread=1.36,tail=((-34,-6),(-58,-2),(-74,8)),ta=178)]
ANIMS=dict(idle=(5,1,idle),walk=(6,1,walk),slash=(7,0,slash),limp=(2,1,limp),whirl=(14,1,whirl),sway=(4,0,sway),stagger=(5,1,stag),hurt=(6,0,hurt),cut=(4,0,cut),bidle=(6,1,bidle),bwalk=(10,1,bwalk),btail=(6,0,btail),bjump=(6,0,bjump),bsweep=(8,0,bsweep),bstagger=(5,1,bstag),bhurt=(6,0,bhurt),death=(5,0,death))
def save():
    R=os.path.join(HERE,'..','..','..');import multiprocessing as mp
    with mp.Pool() as po: J={n:(f,l,po.map(fig,ps)) for n,(f,l,ps) in ANIMS.items()}
    sheet(R,'puppet_knight',J,cols=13)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],slash[1],slash[2],limp[0],whirl[1],sway[0],stag[0],cut[1],bidle[0],btail[1],btail[2],bjump[1],bsweep[1],bstag[0],death[3]]
        import multiprocessing as mp
        with mp.Pool() as po: F=po.map(fig,T)
        w,h=int(W*1.5),int(H*1.5);o=Image.new('RGB',(w*4,h*4),(48,52,66))
        for i,f in enumerate(F): m=preview(f,2).resize((w,h));o.paste(m,(i%4*w,i//4*h),m)
        o.save(sys.argv[1])
    else: save()
