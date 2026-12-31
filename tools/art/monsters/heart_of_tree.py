"""大樹の心臓（boss_w3_heart）。大樹の てっぺんで うつ、人の大きさの心臓。根のあばらと、ねむった木の面に守られている。
第2形態（b のつく動き）は、心臓が 自分で 根から ちぎれて、あばらを足にして 歩きだす。まくの中の顔が 目をさます。
根のこぶ（heart_knot）は 心臓に樹液をおくる。動きは scripts/enemies/heart_of_tree.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=280,178,168,140
RT=(128,98,70);RTD=(42,30,30);RTL=(196,164,120);MO=(92,126,62);MOD=(38,54,34);HT=(168,44,52);HTD=(62,14,34);HTL=(236,130,118);VE=(82,48,96);VED=(38,22,52);BN=(206,190,156);BND=(92,70,58);MS=(188,168,134);MSD=(82,62,52);BLK=(6,4,8);GL=(255,196,90);LF=(120,176,78);LFD=(44,74,42);SAP=(226,66,60);WH=(240,236,224)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(k=1,t=0.,b=0.,op=0.,ra=((-62,-58),(-88,-26)),la=((62,-58),(88,-26)),hd=0.,lean=0.,glow=.6,eye=0.,x=0,y=0,dead=0.,grow=0.)
def Q(**k): d=dict(D);d.update(k);return d
def heart(A,o,s,b,an,t,awake,sh=1.,torn=0):
    s=s*(1+.07*b);a=math.radians(an);V=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*s,o[1]+(x*math.sin(a)+y*math.cos(a))*s)
    # 大動脈（切り株のような くだ）
    for q,r in((((-8,-14),(-14,-28),(-22,-33)),5),(((2,-16),(3,-32),(9,-40)),6.4),(((11,-13),(20,-25),(28,-26)),4.6)):
        L=[V(*z) for z in q];A.put(VE if r<5.5 else HT,[[P(L[0],r*s),P(L[1],r*.95*s),P(L[2],r*.9*s)]],rad=r*.7*s,shade=sh*.95,blot=.5,blotc=VED if r<5.5 else HTD,grit=.25,drop=.5)
        an2=math.degrees(math.atan2(L[2][1]-L[1][1],L[2][0]-L[1][0]));e=X(L[2],an2,r*.55*s);A.put(RTL,[[P(X(e,an2-90,r*.62*s),1.6*s),P(X(e,an2+90,r*.62*s),1.6*s)]],rad=1.4*s,shade=sh,blot=.4,blotc=RTD,drop=.3);A.put(BLK,[[P(X(X(e,an2,1),an2-90,r*.4*s),1.2*s),P(X(X(e,an2,1),an2+90,r*.4*s),1.2*s)]],rad=.6,drop=0)
    A.put(VE,[[P(V(-15,-9),8.5*s),P(V(-19,-1),6*s)]],rad=5*s,shade=sh*.9,blot=.55,blotc=VED,grit=.25,drop=.5);A.put(HTL,[[P(V(15,-10),7.6*s),P(V(19,-3),5.4*s)]],rad=5*s,shade=sh*.8,blot=.55,blotc=HTD,grit=.25,drop=.5)
    A.put(HT,[[P(V(-1,-7),18.5*s),P(V(1,4),17.5*s),P(V(5,17),11.5*s),P(V(9,28),4.6*s)]],rad=14*s,shade=sh*1.08,blot=.5,blotc=HTD,grit=.2,drop=.6);A.tint(HTL,.5,[[P(V(-8,-13),5*s),P(V(2,-17),4*s)]],blur=2.6*s)
    # 顔：まくの内がわから おしている
    fx,fy=1,2
    A.put(HTL,[[P(V(fx,fy-5),9.4*s),P(V(fx,fy+3),7.6*s),P(V(fx+.6,fy+9),4.6*s)]],rad=7*s,shade=sh*.86,blot=.42,blotc=HT,grit=.12,drop=.28)
    for e in(-1,1):
        q=V(fx+e*4,fy-4);A.put(HTD,[[P(V(fx+e*4-2.4,fy-4),1.7*s),P(V(fx+e*4+2.4,fy-4),1.7*s)]],rad=1*s,shade=sh*.8,drop=.1)
        if awake: A.put(BLK,[[P(q,2.7*s)]*2],rad=.6,drop=0);A.put(GL,[[P(q,1.25*s)]*2],rad=.6,shade=1.5,drop=0)
        else: A.put(HTD,[[P(V(fx+e*4-2.3,fy-3),.55*s),P(V(fx+e*4,fy-2.3),.6*s),P(V(fx+e*4+2.3,fy-3),.55*s)]],rad=.3,drop=0)
    A.put(HTL,[[P(V(fx,fy-3),1.4*s),P(V(fx+.4,fy+1.4),1.7*s)]],rad=1.1*s,shade=sh*.95,drop=.2);m=awake
    A.put(BLK,[[P(V(fx-1.7,fy+6),(.7+.5*m)*s),P(V(fx+2,fy+6),(.7+.5*m)*s)],[P(V(fx+.2,fy+6),(.8+m)*s),P(V(fx+.4,fy+6+4.6*m),(.7+1.3*m)*s)]],rad=.5,drop=0)
    for z in range(3 if m>.5 else 0): A.put(HTL,[[P(V(fx-1.6+z*1.8,fy+4.6),.45*s),P(V(fx-1.4+z*1.7,fy+9.4),.35*s)]],rad=.3,shade=.9,drop=0)   # 糸をひく まく
    # 血管と こけ
    for L in(((-13,-14),(-14,-2),(-10,10),(-3,19),(5,27)),((-14,-2),(-17,6)),((-10,10),(-14,15)),((13,-15),(14,-2),(13,9),(10,20)),((14,-2),(18,5)),((13,9),(9,14)),((-13,-14),(-5,-17),(3,-15),(9,-18))): A.put(VE,[[P(V(*q),(1.5-.22*i)*s) for i,q in enumerate(L)]],rad=.9*s,shade=sh*1.1,blot=.4,blotc=VED,drop=.25)
    A.put(MO,[[P(V(-17,-15),3*s),P(V(-10,-20),2.4*s)],[P(V(6,24),2.4*s),P(V(2,19),1.8*s)]],rad=1.4*s,shade=sh,blot=.5,blotc=MOD,grit=.4,drop=.3)
    if b>.4: A.tint(GL,.35*b,[[P(V(0,2),13*s),P(V(4,14),8*s)]],blur=4*s)
    return V
def branch(A,pts,r0,r1,sh=1.,moss=0,seed=0):
    L=spline(pts,8);n=len(L);A.put(RT,[[P(q,r0+(r1-r0)*i/n) for i,q in enumerate(L)]],rad=r0*.7,shade=sh,blot=.55,blotc=RTD,grit=.35,lines=.5,ang=80,drop=.5)
    for z in range(2): A.put(RT,[[P(add(q,(1.1*r0*.6*math.sin(i*.55+z*3+seed),r0*.5*math.cos(i*.55+z*3+seed))),max(.4,r0*.34*(1-.7*i/n))) for i,q in enumerate(L)]],rad=r0*.3,shade=sh*1.1,blot=.5,blotc=RTD,drop=.35)
    if moss: A.put(MO,[[P(add(L[int(n*.25)],(0,-r0*.7)),r0*.5),P(add(L[int(n*.5)],(0,-r0*.6)),r0*.35)]],rad=1.2,shade=sh,blot=.5,blotc=MOD,grit=.45,drop=.3)
    return L
def claw(A,L,sh,t,l=1.):
    a=L[-3];b=L[-1];an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
    A.put(RT,[[P(b,3.6),P(X(b,an,3),3)]],rad=2,shade=sh,blot=.5,blotc=RTD,grit=.3,drop=.4)
    for z in range(5): q=an-52+z*26;m=X(b,q,7*l);e=X(m,q+(14 if z<2 else -14)+6*math.sin(t+z),8*l);A.put(RT,[[P(b,1.8),P(m,1.6),P(e,.4)]],rad=1,shade=sh*1.05,blot=.5,blotc=RTD,drop=.35)
def leaves(A,q,n,t,sh,dead=0):
    for z in range(n): an=z*137.+20*math.sin(t+z);l=2.5+(z*7)%6;c=X(q,an,l);e=X(c,an+20*math.sin(t+z),4.2);A.put(LF if (z%5 or dead) else GL,polys=[[c,X(mid(c,e,.5),an+90,1.7),e,X(mid(c,e,.5),an-90,1.7)]],rad=.8,shade=sh*(.8+.1*(z%4)),blot=.4,blotc=LFD if not dead else RTD,drop=.3)
def fig1(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);b=p['b'];O=(CX+p['x'],G);B=lambda q:(O[0]+q[0],O[1]+q[1]);hc=(O[0]+p['lean']*.3,G-74+p['y']);hd=(O[0]+p['lean']*.6,G-122+p['y'])
    # 冠の枝
    for z,(x,y,bx,by) in enumerate(((-15,-14,-40,-24),(-7,-24,-22,-38),(4,-22,6,-42),(12,-20,28,-36),(17,-12,44,-20))):
        L=branch(A,[add(hd,(x*.3,-6)),add(hd,(x,y)),add(hd,(bx+w,by+w))],3.4,.9,.72 if z%2 else .9,0,z);m=L[len(L)//2];e=add(m,((bx-x)*.1+5*(-1 if z<2 else 1),-10));A.put(RT,[[P(m,1.6),P(e,.6)]],rad=1,shade=.85,blot=.5,blotc=RTD,drop=.3)
        if p['dead']<1: leaves(A,L[-1],7,t+z,.95);leaves(A,e,5,t+z*2,.8)
    # 後ろの幹（背骨）
    branch(A,[(O[0],G+4),(O[0]-3,G-30),(hc[0]-2,hc[1]-6),(hd[0],hd[1]+6)],13,7.5,.62)
    # 根もと
    for z,(x,h0) in enumerate(((-96,20),(-66,30),(-38,38),(36,38),(68,30),(98,20))): branch(A,[(O[0]+x*.08,G-h0),(O[0]+x*.45,G-h0*.62+(z%2)*3),(O[0]+x*.8,G-5),(O[0]+x+3*math.sin(t+z),G-1)],7.4,1.4,.8+.06*(z%3),z%2,z)
    A.put(RT,[[P((O[0],G-34),9),P((O[0],G-14),15),P((O[0],G-1),19)]],rad=9,shade=.92,blot=.55,blotc=RTD,grit=.35,lines=.7,ang=88,drop=.5);A.put(MO,[[P((O[0]-12,G-12),4),P((O[0]-5,G-7),3)],[P((O[0]+13,G-19),3),P((O[0]+16,G-9),4)]],rad=1.8,blot=.5,blotc=MOD,grit=.45,drop=.3)
    # 樹液のくだ（両がわの こぶへ）
    for s in(-1,1): A.put(SAP if b>.4 else HT,[[P((hc[0]+s*8,hc[1]+20),2.2),P((O[0]+s*30,G-20),2),P((O[0]+s*70,G-7),1.7),P((O[0]+s*134,G-3),1.5)]],rad=1.2,shade=1+.4*b,blot=.4,blotc=HTD,drop=.35)
    # 腕（枝）
    for s,(e,h) in((-1,p['ra']),(1,p['la'])): L=branch(A,[(hd[0]+s*7,hd[1]+15),(hd[0]+s*26,hd[1]+13),B(e),B(h)],6.4,3,.92 if s<0 else 1.,1,s+2);claw(A,L,1.,t)
    # 心臓のうしろの うろ
    A.put((30,18,22),polys=[[(hc[0]+25*math.cos(a),hc[1]+2+33*math.sin(a)) for a in np.linspace(0,math.tau,20)]],rad=4,blot=.5,blotc=BLK,drop=.3);(None if p['dead'] else A.tint(GL,.3+.4*b,[[P(hc,17)]*2],blur=6))
    if not p['dead']: heart(A,add(hc,(0,3)),.94,b,0,t,p['eye'],1.15)
    # あばら
    op=p['op']
    for s in(-1,1) if not p['dead'] else ():
        for i in range(5):
            y=hc[1]-26+i*12.6;r=25+(4 if 0<i<4 else 0);x=lambda v:hc[0]+s*v
            q=[(x(3),y-7),(x(r*(.8+.35*op)),y-9-op*3),(x(r+3+op*17),y+1-op*5),(x((r-9)*(1-op)+op*(r+27)),y+8-op*9),(x(3.2*(1-op)+op*(r+30+3*(i%2))),y+8.6-op*17)];L=spline(q,7);n=len(L)
            A.put(BN,[[P(v,(3.3-1.6*j/n)*(1-.08*i)) for j,v in enumerate(L)]],rad=2.2,shade=(.82 if s<0 else .95),blot=.55,blotc=BND,grit=.3,drop=.55);A.put(RT,[[P(add(v,(0,1.6*math.sin(j*.7+i))),1) for j,v in enumerate(L[:int(n*.75)])]],rad=.6,shade=.85,blot=.5,blotc=RTD,drop=.3)
    A.put(RT,[[P((hc[0]-2,hc[1]-37),6),P((hd[0],hd[1]+10),5)]],rad=4,blot=.5,blotc=RTD,grit=.3,drop=.5)
    # ねむった木の面
    a=math.radians(p['hd']);V=lambda x,y:(hd[0]+x*math.cos(a)-y*math.sin(a),hd[1]+x*math.sin(a)+y*math.cos(a))
    A.put(MS,[[P(V(0,-6),12.4),P(V(0,3),11),P(V(0,12),6.4)]],rad=8,shade=1.06,blot=.42,blotc=MSD,grit=.2,lines=.4,ang=90,drop=.6)
    for e in(-1,1):
        A.put(MSD,[[P(V(e*8,-7),1),P(V(e*4.6,-8.6),1.1),P(V(e*2,-6.6),.8)]],rad=.6,shade=.9,drop=.1)
        if p['eye']: A.put(BLK,[[P(V(e*7,-2.6),1.6),P(V(e*3,-2),1.8)]],rad=.4,drop=0);A.put(GL,[[P(V(e*5,-2.4),1.2)]*2],rad=.4,shade=1.5,drop=0)
        else: A.put(BLK,[[P(V(e*7.6,-2.8),.7),P(V(e*5,-1.4),.8),P(V(e*2.6,-2.2),.6)]],rad=.3,drop=0)
        A.put(GL,[[P(V(e*5.4,-.4),.7),P(V(e*6,5),.9),P(V(e*5.4,9+w),1.2)]],rad=.6,shade=1.1,drop=.1)
    A.put(MS,[[P(V(0,-3),1.3),P(V(0,2.6),2)]],rad=1.2,shade=1.1,drop=.3);A.put(BLK,[[P(V(-3,8),.6+p['eye']),P(V(0,8.6),.8+p['eye']*1.6),P(V(3,8),.6+p['eye'])]],rad=.4,drop=0)
    A.put(BLK,[[P(V(3,-18),.6),P(V(1,-12),.8),P(V(4,-8),.5)]],rad=.3,drop=0)
    return A
D2=dict(k=2,t=0.,b=0.,x=0,h=46.,an=8.,lp=None,sp=1.,cl=0.,s=1.2,awake=1.,fr=0.,squ=0.)
def B2(**k): d=dict(D2);d.update(k);return d
def fig2(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);O=(CX+p['x'],G-p['h']);mv=p['lp'] is not None;air=p['h']>70
    def leg(s,i,sh):
        x=s*(8+i*7);ph=(p['lp'] or 0)+i*2.1+(s>0)*1.5;fx=O[0]+s*(26+i*21)*p['sp']+(9*math.cos(ph) if mv else 0);fy=G-1-(max(0,9*math.sin(ph)) if mv else 0)
        if air: fy=O[1]+36+i*4
        f=(fx,fy);a=(O[0]+x,O[1]-2+i*2);k=((a[0]+f[0])/2+s*7,min(a[1],fy)-24+i*5)
        if p['cl'] and s>0 and i>0:    # 前のあばらを 大きく開く／とじる
            c=p['cl'];k=(O[0]+34+i*9,O[1]-34+i*8);f=(O[0]+(34 if c<1.5 else 84)+i*(16 if c<1.5 else 4),O[1]-(66 if c<1.5 else 4)+i*(14 if c<1.5 else 12))
        L=spline([a,mid(a,k,.6,s*2),k,mid(k,f,.5,s*4),f],7);n=len(L)
        A.put(BN,[[P(q,4.2-3.4*j/n) for j,q in enumerate(L)]],rad=2.7,shade=sh,blot=.55,blotc=BND,grit=.3,drop=.55);A.put(RT,[[P(add(q,(1.6*math.sin(j*.7+i),1.6*math.cos(j*.7))),1.2*(1-.6*j/n)) for j,q in enumerate(L[:int(n*.8)])]],rad=.7,shade=sh*.9,blot=.5,blotc=RTD,drop=.3);A.put(HT,[[P(a,4),P(mid(a,k,.25),2.6)]],rad=2.2,shade=sh*.9,blot=.5,blotc=HTD,drop=.4)
    for i in range(3): leg(-1,i,.6);
    leg(1,0,.62)
    # ちぎれた根
    for z in range(6): x=-22+z*8;q=(O[0]+x,O[1]+14);e=(O[0]+x*1.5-6*(1 if mv else 0)+2*math.sin(t+z),min(G-1,O[1]+34+(z*7)%12));A.put(RT,[[P(q,2.4),P(mid(q,e,.5,w),1.8),P(e,.5)]],rad=1.2,shade=.75,blot=.5,blotc=RTD,drop=.4)
    V=heart(A,O,p['s']*(1+.1*p['squ']),p['b'],p['an'],t,p['awake'],1.1)
    if p['fr']:
        for q,an in(((-24,-34),-150),((10,-43),-75),((30,-26),-20)):
            c0=V(*q)
            for z in range(7): d=X(c0,an+p['an']+(-14+(z*11)%28),5+z*4*p['fr']);A.put(SAP,[[P(d,2.4-.22*z),P(X(d,an,2),1.6-.16*z)]],rad=1,shade=1.2,blot=.3,blotc=HTD,drop=.1)
    for z in range(4): c0=V(-14+z*9,14-(z%2)*4);A.put(SAP,[[P(c0,1.2),P(add(c0,(0,6+3*math.sin(t+z*2))),1.6)]],rad=.8,shade=1.1,drop=.2)
    for i in(2,1): leg(1,i,1.)
    leg(-1,0,.95)
    return A
def fig(p):
    A=fig1(p) if p['k']==1 else fig2(p);im=A.finish((1.03,1.,.98),lift=.42).copy();im[(int(G)+4)*HD:]=0;return Image.fromarray(im,'RGBA')
def knot(i):    # 根のこぶ：ふつう・ふくらむ・ひび・はじけたあと
    A=Parts(56,48);g=44;o=(28,g-15);s=[1,1.13,1.05,.7][i]
    for z,x in enumerate((-22,-13,13,23)): A.put(RT,[[P((28+x*.3,g-10),4),P((28+x*.7,g-5),2.6),P((28+x,g-1),.8)]],rad=2,shade=.85,blot=.55,blotc=RTD,grit=.3,drop=.4)
    if i<3:
        A.put(HT,[[P(add(o,(0,-3)),11*s),P(add(o,(0,3)),12*s)]],rad=8,shade=1.1,blot=.5,blotc=HTD,grit=.2,drop=.5);A.tint(GL,.3+.35*(i==1),[[P(add(o,(1,-1)),6)]*2],blur=3)
        for q in(((-8,8),(-6,-2),(-1,-11)),((8,9),(8,-1),(4,-10)),((-6,-2),(1,1),(8,-1))): A.put(VE,[[P(add(o,(x*s,y*s)),1.4) for x,y in q]],rad=.8,blot=.4,blotc=VED,drop=.3)
        for e in(-3.4,3.4): A.put(BLK,[[P(add(o,(e-1.4,-1)),.7),P(add(o,(e+1.4,-.4)),.8)]],rad=.3,drop=0)
        A.put(BLK,[[P(add(o,(-1.6,5)),.7),P(add(o,(1.6,5)),.7)]],rad=.3,drop=0)
        for x in(-1,1): A.put(RT,[[P((28+x*11,g-3),3),P((28+x*13*s,g-14),2.4),P((28+x*7,g-26*s),1)]],rad=1.6,shade=.95,blot=.5,blotc=RTD,grit=.3,drop=.45)
        if i==2: A.put(BLK,[[P(add(o,(2,-13)),.6),P(add(o,(-1,-6)),1),P(add(o,(4,0)),.8),P(add(o,(0,8)),.5)]],rad=.3,drop=0);A.tint(SAP,.7,[[P(add(o,(1,-5)),2.4)]*2],blur=1)
    else:
        for x in(-9,-3,4,10): A.put(HT,[[P((28+x*.8,g-5),3.6),P((28+x*1.3,g-10-abs(x)*.4),1.2)]],rad=1.8,shade=.7,blot=.6,blotc=HTD,drop=.4)
    im=A.finish((1.03,1.,.98),lift=.42).copy();im[(g+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),b=[0,.9,.25,.6][i],ra=((-60,-60+2*S(c(i,4))),(-84,-26+3*S(c(i,4)))),la=((60,-60+2*S(c(i,4)+1)),(84,-26+3*S(c(i,4)+1))),hd=2*S(c(i,4))) for i in range(4)]
beat=[Q(t=1,b=-.6,ra=((-50,-92),(-68,-62)),la=((50,-92),(68,-62)),hd=0),Q(t=2,b=1.6,ra=((-72,-84),(-104,-60)),la=((72,-84),(104,-60)),hd=0,y=-2,eye=.6)]
swipe=[Q(t=1,b=.3,la=((54,-108),(40,-146)),ra=((-56,-60),(-78,-30)),hd=8,lean=-5),Q(t=2,b=.3,la=((58,-112),(36,-150)),ra=((-56,-60),(-78,-30)),hd=10,lean=-7,eye=.6),Q(t=3,b=.8,la=((74,-62),(116,-18)),ra=((-50,-66),(-70,-40)),hd=-10,lean=8,eye=.6)]
cast=[Q(t=1,b=.4,ra=((-58,-98),(-80,-128)),la=((58,-98),(80,-128)),hd=-4,y=-1),Q(t=2,b=1,ra=((-54,-34),(-76,-4)),la=((54,-34),(76,-4)),hd=6,eye=.6,y=2)]
opn=[Q(t=c(i,3),b=[1.3,.2,.8][i],op=1.,ra=((-62,-44),(-82,-6)),la=((62,-44),(82,-6)),hd=16+3*S(c(i,3)),eye=.7,y=3) for i in range(3)];hurt=[Q(t=2,b=1.3,op=.4,ra=((-66,-86),(-92,-70)),la=((66,-86),(92,-70)),hd=-14,eye=.8)]
tear=[Q(t=1,b=1.8,op=1.1,ra=((-64,-96),(-86,-126)),la=((64,-96),(86,-126)),hd=-18,eye=1.),Q(t=2,b=2.4,op=1.25,ra=((-68,-90),(-98,-112)),la=((68,-90),(98,-112)),hd=-24,eye=1.,y=-2),B2(t=1,h=66,an=-6,b=1.8,sp=.8)]
bidle=[B2(t=c(i,4),b=[0,1,.2,.7][i],h=46+1.5*S(c(i,4)),an=8+2*S(c(i,4))) for i in range(4)]
bwalk=[B2(t=c(i,6),lp=c(i,6),b=[0,1,.2,.7,.1,.4][i],h=47+2*S(c(i,6)*2),an=9+3*S(c(i,6))) for i in range(6)]
bdash=[B2(t=1,h=32,an=-4,b=-.8,sp=1.12,x=-4),B2(t=2,h=50,an=22,b=1.5,sp=1.25,lp=1.2,x=6),B2(t=3,h=48,an=18,b=.8,sp=1.1,lp=3.2,x=4)]
bspray=[B2(t=1,h=36,an=0,b=2.,sp=1.15,squ=1.),B2(t=2,h=52,an=2,b=-.7,sp=1.05,fr=1.)]
bclamp=[B2(t=1,h=56,an=-14,b=.6,cl=1.,sp=.95,x=-4),B2(t=2,h=58,an=-18,b=1.4,cl=1.,sp=.95,x=-6),B2(t=3,h=42,an=20,b=.4,cl=2.,sp=1.1,x=8)]
bstag=[B2(t=c(i,3),h=28,an=26+4*S(c(i,3)),b=[1,0,.5][i],sp=1.32,awake=.6) for i in range(3)];bhurt=[B2(t=2,h=54,an=-14,b=-.6,x=-5)]
death=[B2(t=1,h=54,an=-16,b=1.6,x=-4),B2(t=2,h=28,an=20,b=.2,sp=1.35,awake=.3),B2(t=3,h=24,an=26,b=-.5,sp=1.42,awake=0.),B2(t=3,h=22,an=28,b=-1.2,sp=1.45,awake=0.)]
def sprout(i): # さいごのコマ：動かなくなった心臓から 芽が出る
    p=death[3];A=fig2(p);o=(CX+2,G-46);
    if i>0:
        e=add(o,(2,-22*i/2));A.put(LF,[[P(o,1.7),P(e,1)]],rad=1,shade=1.3,drop=.3)
        for s in(-1,1): A.put(LF,polys=[[e,add(e,(s*6,-6)),add(e,(s*13,-3)),add(e,(s*6,1))]],rad=1.2,shade=1.3,blot=.3,blotc=LFD,drop=.3)
        for z in range(7):
            f=(CX-66+z*22,G-5-(z*13)%15)
            for k in range(5): A.put(WH,[[P(X(f,k*72+z*20,2.),1.4)]*2],rad=.8,shade=1.15,drop=.2)
            A.put(GL,[[P(f,1.1)]*2],rad=.5,shade=1.2,drop=0)
    im=A.finish((1.03,1.,.98),lift=.42).copy();im[(int(G)+4)*HD:]=0;return Image.fromarray(im,'RGBA')
def draw(p): return sprout(p['sprout']) if 'sprout' in p else fig(p)
death+=[dict(sprout=1),dict(sprout=2)]
husk=[Q(dead=1,ra=((-54,-34),(-72,-4)),la=((54,-34),(72,-4)),hd=20,y=3,t=1)]
ANIMS=dict(husk=(4,0,husk),idle=(4,1,idle),beat=(5,0,beat),swipe=(6,0,swipe),cast=(4,0,cast),open=(5,1,opn),hurt=(6,0,hurt),tear=(3,0,tear),bidle=(6,1,bidle),bwalk=(10,1,bwalk),bdash=(8,0,bdash),bspray=(5,0,bspray),bclamp=(6,0,bclamp),bstagger=(5,1,bstag),bhurt=(6,0,bhurt),death=(4,0,death))
def save():
    R=os.path.join(HERE,'..','..','..');import multiprocessing as mp
    with mp.Pool() as po: J={n:(f,l,po.map(draw,ps)) for n,(f,l,ps) in ANIMS.items()}
    sheet(R,'heart_of_tree',J,cols=14)
    sheet(R,'heart_knot',dict(idle=(4,1,[knot(0),knot(1)]),crack=(4,0,[knot(2)]),dead=(4,0,[knot(3)])),cols=4)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[1],beat[1],swipe[1],swipe[2],cast[0],cast[1],opn[0],tear[1],tear[2],bidle[0],bwalk[2],bdash[0],bdash[1],bspray[1],bclamp[1],bclamp[2],bstag[0],death[2],death[5]]
        import multiprocessing as mp
        with mp.Pool() as po: F=po.map(draw,T)
        w,h=int(W*1.4),int(H*1.4);o=Image.new('RGB',(w*5,h*4+100),(48,52,66))
        for i,f in enumerate(F): m=preview(f,2).resize((w,h));o.paste(m,(i%5*w,i//5*h),m)
        for i in range(4): m=preview(knot(i),2);o.paste(m,(i*120,h*4),m)
        o.save(sys.argv[1])
    else: save()
