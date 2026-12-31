"""村を背おう沼の主（boss_w3_toad）。しずんだ村を 背中にのせた 大きなひきがえる。舌の先は、のみこまれた女の人。
口をとじていても、中から女の手が くちびるをつかんでいる。第2形態では、女の人が 口の外に出たままになる。
動きは scripts/enemies/swamp_lord.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from multiprocessing import Pool
W,H,G,CX=400,250,234,176
SK=(98,104,62);SKD=(30,34,32);SKL=(158,150,92);BEL=(178,164,118);BELD=(92,72,70);WART=(136,122,72);MUD=(74,60,46);MUDD=(28,22,24);MOS=(96,122,54);WOOD=(112,86,64);WOODD=(38,28,32);ROOF=(130,108,66);ROOFD=(52,40,34);TREE=(108,96,92);TREED=(34,28,38);LIT=(255,200,90);LIR=(255,70,60)
MOU=(150,40,58);MOD=(46,8,24);TON=(196,72,86);TOD=(96,22,44);LS=(226,196,180);LD=(150,84,92);HAIR=(34,28,36);BLK=(6,6,12);EYE=(236,178,52);EYR=(240,70,50);TO=(220,208,176);FACE=(206,188,166);FAD=(110,76,84);ROPE=(150,128,90)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=56,rot=0.,t=0.,j=.12,tg=0.,ta=0.,arm=1.,sac=0.,ff=(62,0),fr=0.,bf=(-54,0),up=0,sq=0.,sink=0.,two=0,dead=0.,limp=0.,al=1.)
def Q(**k): d=dict(D);d.update(k);return d
def claw(A,o,an,s,sh):
    for z in range(4):
        m=X(o,an-34+z*22,10*s);e=X(m,an-24+z*18+12,8*s);A.put(SK,[[P(o,4.4*s),P(m,3.2*s),P(e,2.6*s)]],rad=2.4,shade=sh,blot=.5,blotc=SKD,drop=.4);A.put(SKL,[[P(e,3*s)]*2],rad=1.8,shade=sh*.9,blot=.5,blotc=SKD,drop=.3)
def lady(A,a,an,p,col):
    """舌の先の女の人。a＝舌とつながる腰、an＝向き"""
    t=p['t'];n=an+90;lm=p['limp'];s=1.2;ch=X(a,an,20*s);hd=X(ch,an-16+34*lm,13*s);ar=p['arm']
    for z in range(8):   # うしろの髪
        q=X(hd,an+150+z*8,5*s);A.put(HAIR,[[P(q,2.6),P(add(X(q,an+176,10*s),(2*math.sin(t+z),4+z%3*2)),2),P(add(X(q,an+180,20*s),(3*math.sin(t+z*.8),11+z%4*3)),.6)]],rad=1.4,shade=.8,drop=.25)
    def arm(k,sh):
        s0=X(ch,n,k*4*s);d=(-26 if k<0 else 20)*(1-lm)+(2 if k<0 else 16)*lm;e=X(s0,an+d*(1.4-ar*.6)+6*math.sin(t+k),15*s*(.75+.25*ar));w=X(e,an+d*.1-(8 if k<0 else -4)*ar+6*lm,15*s*(.7+.3*ar))
        A.put(LS,[[P(s0,3.4*s),P(e,2.5*s),P(w,1.9*s)]],rad=2.4,shade=sh,blot=.5,blotc=LD,drop=.5)
        for z in range(4): m=X(w,an-34+z*24+8*lm,5*s);A.put(LS,[[P(w,1.5*s),P(m,1.1*s),P(X(m,an-14+z*10+10*lm,5*s),.6)]],rad=1,shade=sh,blot=.4,blotc=LD,drop=.35)
    arm(-1,.72)
    A.put(LS,[[P(X(a,an,-4),6*s),P(X(a,an,9*s),4.6*s),P(ch,6.2*s)]],rad=5,blot=.55,blotc=LD,grit=.12,drop=.5);A.tint(col,.75,[[P(X(a,an,-4),7*s),P(X(a,an,5*s),5*s)]],blur=5)
    for z in range(4): q=X(a,an,(8+z*3.4)*s);A.tint(LD,.7,[[P(X(q,n,-4*s),.8),P(X(q,n,3*s),.9)]],blur=.5)
    A.put(LS,[[P(ch,3),P(hd,3)]],rad=2,drop=.3);A.put(LS,[[P(hd,5.6*s),P(X(hd,an+24+30*lm,4*s),4*s)]],rad=4,blot=.4,blotc=LD,drop=.5)
    fa=an+30*lm;V=lambda u,v:(hd[0]+(u*math.cos(math.radians(fa))-v*math.sin(math.radians(fa)))*s,hd[1]+(u*math.sin(math.radians(fa))+v*math.cos(math.radians(fa)))*s)
    A.put(HAIR,[[P(V(-5,-3),3.6*s),P(V(-1,-5.4),3*s),P(V(4,-5),1.6*s)]],rad=2,blot=.3,blotc=BLK,lines=.6,drop=.35)
    for z in range(1,4): A.put(HAIR,[[P(V(1-z*2,-5),1.3),P(add(V(4-z*2.4,3),(0,2)),1),P(add(V(3-z*3,8),(math.sin(t+z),7)),.4)]],rad=.8,drop=.2)
    A.put(BLK,[[P(V(3.4,-1),1.5*s)]*2,[P(V(6.6,-.6),1*s)]*2,[P(V(5,3.4),1.1*s),P(V(5.4,5.4+2*ar),(1.2+.7*ar)*s)]],rad=.5,drop=0)
    if p['two'] and lm<.5: A.put(LIR,[[P(V(3.6,-1),.7)]*2,[P(V(6.6,-.6),.5)]*2],rad=.4,shade=1.4,drop=0)
    arm(1,1.05)
def fig(p):
    A=Parts(W,H);t=p['t'];two=p['two'];sk=p['sink'];o=(CX+p['x'],G-p['h']-p['up']+sk);a=math.radians(p['rot']);sq=p['sq'];fy=G-p['up']+sk;lit=LIR if two else LIT;dd=p['dead']
    R=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*(1+sq*.07),o[1]+(x*math.sin(a)+y*math.cos(a))*(1-sq*.16))
    def rr(piv,k): b=math.radians(k);return lambda x,y:R(piv[0]+(x-piv[0])*math.cos(b)-(y-piv[1])*math.sin(b),piv[1]+(x-piv[0])*math.sin(b)+(y-piv[1])*math.cos(b))
    j=p['j'];U=rr((14,6),-20*j);L=rr((14,6),20*j)
    B=lambda tt=(),polys=(),sh=1,c=SK,**k:A.put(c,tt,polys,shade=sh,**dict(dict(rad=16,blot=.6,blotc=SKD,grit=.36,drop=.6),**k))
    def fore(dx,far):
        sh=.6 if far else 1.;s=R(34+dx,18);f=(o[0]+p['ff'][0]+dx,fy-6-p['ff'][1]);k=add(mid(s,f,.45),(-12,-2-p['ff'][1]*.2));B([[P(s,17),P(k,11),P(f,7.4)]],sh=sh,rad=9);claw(A,f,8+p['fr'],1.25,sh)
        for z in range(4): B([[P(mid(s,k,.2+z*.2),2.4)]*2],sh=sh,c=WART,rad=1.6)
    def hind(dx,far):
        sh=.6 if far else 1.;s=R(-48+dx*.6,12);f=(o[0]+p['bf'][0]+dx,fy-6-p['bf'][1]);k=(s[0]-14-abs(p['bf'][0]+54)*.2,min(s[1]-2,fy-32)) if p['up']<8 else mid(s,f,.45,-4);B([[P(s,27),P(k,19),P(add(f,(-12,-7)),10)]],sh=sh);claw(A,add(f,(-2,0)),4,1.35,sh)
        for z in range(5): B([[P((k[0]-8+z*6,k[1]-8+z%2*7),2.6)]*2],sh=sh,c=WART,rad=1.6)
    # --- 背中の村（体のうしろがわ）
    sw=2.4*math.sin(t+.6)+p['rot']*.12
    tb=R(-34,-44);TR=lambda x,y:(tb[0]+x+(-y)*(.03*sw)+a*(-y)*.8,tb[1]+y)
    A.put(TREE,[[P(TR(-2,8),9),P(TR(3,-22),7),P(TR(-4,-48),5.4),P(TR(4,-74),3.6),P(TR(0,-96),1.2)],[P(TR(1,-34),4.4),P(TR(22,-52),3),P(TR(40,-56),1.8),P(TR(54,-68),.7)],[P(TR(-3,-46),4),P(TR(-22,-62),2.6),P(TR(-42,-64),1.5),P(TR(-54,-76),.6)],[P(TR(3,-70),2.6),P(TR(20,-84),1.5),P(TR(26,-100),.6)],[P(TR(-22,-62),1.8),P(TR(-28,-82),.6)],[P(TR(26,-54),1.8),P(TR(32,-74),.6)]],rad=4,blot=.6,blotc=TREED,grit=.3,lines=.5,ang=90,drop=.5)
    A.put(BLK,[[P(TR(0,-26),3),P(TR(1,-22),3)],[P(TR(-3,-38),1.6)]*2,[P(TR(3,-38),1.6)]*2],rad=.8,drop=0)
    for (x,y),l in(((40,-56),20),((-42,-64),24),((22,-84),16)):   # つるされた灯と 首
        q=TR(x,y);e=(q[0]+3*math.sin(t+x),q[1]+l);A.put(ROPE,[[P(q,.8),P(e,.8)]],rad=.6,drop=.2)
        if x==22: A.put(FACE,[[P(add(e,(0,4)),4.6),P(add(e,(.6,8)),3)]],rad=3,blot=.5,blotc=FAD,drop=.4);A.put(BLK,[[P(add(e,(-1.6,3)),1.2)]*2,[P(add(e,(2,3)),1.2)]*2,[P(add(e,(.4,8)),1.1)]*2],rad=.4,drop=0)
        else:
            A.put(WOODD,polys=[[add(e,(-4,0)),add(e,(4,0)),add(e,(5,10)),add(e,(-5,10))]],rad=1.4,shade=1.3,drop=.3);A.put(lit,[[P(add(e,(0,5.4)),3)]*2],rad=2,shade=1.2*(1-.8*dd),drop=0)
            if dd<.6: A.tint(lit,.4,[[P(add(e,(0,5)),12)]*2],blur=6)
    def hut(x,y,s,tl,far):
        sh=.78 if far else 1.;b=math.radians(tl+p['rot']+sw*.6);c0=R(x,y);V=lambda u,v:(c0[0]+(u*math.cos(b)-v*math.sin(b))*s,c0[1]+(u*math.sin(b)+v*math.cos(b))*s)
        A.put(WOOD,polys=[[V(-15,6),V(15,6),V(14,-20),V(-14,-20)]],rad=2.4,shade=sh,blot=.6,blotc=WOODD,grit=.3,lines=.7,ang=90,drop=.5)
        for u in(-13,0,13): A.put(WOODD,[[P(V(u,5),1.5),P(V(u*.96,-20),1.4)]],rad=1,shade=sh*1.5,drop=.3)
        A.put(BLK,polys=[[V(-10,4),V(-4,4),V(-4,-10),V(-10,-10)]],rad=.6,drop=0);A.put(lit if dd<.6 else BLK,polys=[[V(3,-6),V(10,-6),V(10,-14),V(3,-14)]],rad=.8,shade=1.15,drop=0);A.put(WOODD,[[P(V(6.5,-14),.8),P(V(6.5,-6),.8)],[P(V(3,-10),.8),P(V(10,-10),.8)]],rad=.5,shade=1.2,drop=0)
        if dd<.6: A.tint(lit,.32,[[P(V(6.5,-10),11*s)]*2],blur=6)
        A.put(ROOF,polys=[[V(-20,-17),V(20,-17),V(11,-32),V(1,-37),V(-12,-31)]],rad=4,shade=sh,blot=.6,blotc=ROOFD,grit=.4,lines=.9,ang=78,drop=.5)
        for z in range(9): A.put(ROOF,[[P(V(-19+z*4.7,-18),1.6),P(V(-20+z*4.9,-12-z%2*2),.6)]],rad=.9,shade=sh*.8,blot=.5,blotc=ROOFD,drop=.3)
        if not far: A.put(MOS,[[P(V(-10,-30),3),P(V(-3,-34),3.4)],[P(V(8,-26),2.4)]*2],rad=2,blot=.5,blotc=MUDD,grit=.3,drop=.3)
    hut(-70,-36,.92,-20,True)
    fore(12,True);hind(12,True)
    # --- 体
    B([[P(R(-52,2),42),P(R(-8,-6),50),P(R(30,2),40)]],rad=34)
    B([[P(R(-40,34),16),P(R(0,40),18),P(R(34,34),16)]],c=BEL,rad=13,blotc=BELD,grit=.2,drop=.2)
    # 背中のどろ
    A.put(MUD,[[P(R(-84,-14),9),P(R(-60,-34),12),P(R(-24,-48),14),P(R(10,-46),11),P(R(24,-34),6)]],rad=9,blot=.6,blotc=MUDD,grit=.4,drop=.5)
    for z in range(15): x=-86+z*8;y=-14-34*math.sin((z+1.4)/15*math.pi)+9;A.put(MOS,[[P(R(x,y-6),4),P(R(x+2,y+3+z%3*4),2.6),P(R(x+2,y+9+z%4*5),.8)]],rad=2.4,blot=.55,blotc=MUDD,grit=.3,drop=.35)
    hut(0,-50,1.08,9,False)
    for x,y,l in((-50,-46,-8),(-18,-60,6),(24,-42,14)):   # 墓の木
        q=R(x,y);e=X(q,-90+l+sw,20);A.put(WOOD,[[P(q,1.9),P(e,1.7)],[P(X(mid(q,e,.68),l+sw,-6),1.5),P(X(mid(q,e,.68),l+sw,6),1.5)]],rad=1.2,blot=.6,blotc=WOODD,drop=.4)
    for z in range(22): x=-80+(z*37)%112;y=-20+(z*23)%46;B([[P(R(x,y),2+z%3)]*2],c=WART,rad=2.4,blotc=SKD,drop=.4)
    # のど
    s=p['sac'];q=L(50,30+6*s)
    B([[P(L(26,30),15+5*s),P(q,17+15*s),P(L(64,26),11+6*s)]],c=BEL,rad=12,blotc=BELD,grit=.14,drop=.45)
    if s>.25:
        for z,(u,v) in enumerate(((-10,-4),(6,6),(16,-8),(-4,14),(-20,8))): f=add(q,(u*(.6+.5*s),v*(.6+.5*s)));A.tint(FAD,.8*s,[[P(f,5)]*2],blur=2);[A.put(BLK,[[P(add(f,(w,h_)),1.2)]*2],rad=.4,drop=0) for w,h_ in((-1.8,-1),(1.8,-1),(0,2.6))]
    # 口の中
    A.put(MOD,polys=[[R(8,0),U(44,2),U(92,2),L(90,12),L(44,16),R(8,12)]],rad=3,shade=.8,drop=0);A.tint(MOU,.7,[[P(L(40,8),7),P(L(70,8),5)]],blur=4)
    B([[P(L(18,20),15),P(L(52,20),13),P(L(80,17),9)]],c=BEL,rad=10,blotc=BELD,drop=.5);B([[P(L(26,12),4),P(L(60,11),4.4),P(L(90,11),4)]],rad=3.4,c=SKL)
    for z in range(9): q=L(40+z*6,8);A.put(TO,[[P(q,1.7),P(add(q,(0,-5-z%3*2)),.4)]],rad=1,shade=.95,drop=.25)
    tg=p['tg'];mth=L(58,6)
    def lips():
        for z in range(9): q=U(42+z*6,5);A.put(TO,[[P(q,1.6),P(add(q,(0,5+z%3)),.4)]],rad=1,shade=.95,drop=.25)
        B([[P(U(4,-12),24),P(U(46,-13),19),P(U(82,-6),11)]],rad=15);B([[P(U(22,2),4),P(U(60,4),4.6),P(U(92,2),4)]],rad=3.4,c=SKL)
        for z in range(9): B([[P(U(10+(z*29)%70,-24+(z*17)%22),1.8+z%3*.7)]*2],c=WART,rad=1.8,blotc=SKD)
        A.put(BLK,[[P(U(84,-8),1.5)]*2],rad=.5,drop=0)
        e=U(34,-32);B([[P(e,14)]*2],rad=10);A.put(BLK,[[P(add(e,(2,0)),10.4)]*2],rad=2,drop=0);A.put(EYR if two else EYE,[[P(add(e,(2,0)),9.4)]*2],rad=6,shade=1.15 if dd<.6 else .5,blot=.4,blotc=(90,40,30),drop=0)
        if dd<.6: A.put(BLK,[[P(add(e,(-4,.6)),1.6),P(add(e,(2.4,.4)),3),P(add(e,(8.4,.6)),1.6)]],rad=.8,drop=0);A.put((255,255,235),[[P(add(e,(-1,-4)),1.5)]*2],rad=.8,drop=0)
        B([[P(add(e,(-10,-6)),5),P(add(e,(3,-10-0)),5.4),P(add(e,(12,-5)),3)]] if dd<.6 else [[P(add(e,(-10,0)),7),P(add(e,(2,-2)),9),P(add(e,(11,1)),5)]],rad=4)
    if tg>0:   # 舌と 女の人
        an=p['ta'];a1=X(mth,(an if an<0 else 0)*.4+4,min(tg*.4,60));tip=add(X(mth,an,tg),(0,5*p['limp']));Ls=spline([L(36,9),mth,a1 if tg>40 else mid(mth,tip,.5),tip],10);n=len(Ls)
        A.put(TON,[[P(q,min(9.5-3.6*i/(n-1),5+i*1.6)) for i,q in enumerate(Ls)]],rad=5,blot=.45,blotc=TOD,grit=.12,drop=.6);A.tint((250,160,160),.4,[[P(add(q,(0,-3)),1.4) for q in Ls]],blur=1);lips();lady(A,tip,an+4*p['limp'],p,TON)
        for z in range(3): q=Ls[min(n-1,n//3+z*n//5)];A.put((196,210,120),[[P(add(q,(0,7)),1.4),P(add(q,(1,13+z*4)),.6)]],rad=.8,shade=1.1,drop=.1)
    else:   # 口のすきまから のぞく顔と手
        q=L(66,3);A.put(LS,[[P(q,5.4)]*2],rad=4,shade=.62,blot=.4,blotc=LD,drop=0);A.put(BLK,[[P(add(q,(-2,-1)),1.4)]*2,[P(add(q,(2.4,-1)),1.4)]*2],rad=.4,drop=0);lips()
        for u in(52,80):
            for z in range(4): b=L(u+z*3,6);A.put(LS,[[P(b,1.7),P(add(b,(.8,6)),1.5),P(add(b,(.4,10)),.9)]],rad=1.1,shade=1.02,blot=.4,blotc=LD,drop=.45)
    for z in range(3): q=L(48+z*14,24);A.put((176,196,110),[[P(q,1.3),P(add(q,(0,9+3*math.sin(t+z))),.6)]],rad=.8,shade=1.1,drop=.1)
    hind(0,False);fore(0,False)
    if sk>0:   # どろの水めん
        w=1.;A.put(MUD,[[P((o[0]-120,G+2),3),P((o[0]-50,G-3),7),P((o[0]+30,G-4),8),P((o[0]+110,G+2),3)]],rad=5,blot=.6,blotc=MUDD,grit=.3,drop=.2)
        for z in range(12): q=(o[0]-108+z*18,G-6-6*abs(math.sin(t*2+z*1.7)));A.put(MOS if z%2 else MUD,[[P(q,3+z%3)]*2],rad=2.4,blot=.4,blotc=MUDD,drop=.2)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+4)*HD:]=0
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=56+1.4*S(c(i,4)),sac=.2+.2*S(c(i,4))) for i in range(4)]
walk=[Q(t=c(i,6),h=57+3*abs(S(c(i,6))),rot=2.4*S(c(i,6)),ff=(62+13*C(c(i,6)),max(0,9*S(c(i,6)))),bf=(-54-10*C(c(i,6)),max(0,-7*S(c(i,6)))),sac=.15) for i in range(6)]
claw_=[Q(rot=-7,ff=(58,26),fr=-30,x=-4,j=.3),Q(rot=-12,ff=(52,52),fr=-50,x=-8,j=.5,t=1),Q(rot=-13,ff=(50,56),fr=-54,x=-9,j=.55,t=1.4),Q(rot=7,ff=(108,6),fr=24,x=16,h=52,j=.6,t=2),Q(rot=8,ff=(110,0),fr=20,x=18,h=51,j=.3,t=3),Q(rot=3,ff=(84,0),x=8,h=54)]
lash=[Q(rot=-8,x=-8,j=.6,sac=.5),Q(rot=-12,x=-14,j=1.1,sac=.8,tg=4,ta=0,arm=.2,t=1),Q(rot=-13,x=-15,j=1.2,sac=.9,tg=6,ta=0,arm=.2,t=1.5),Q(rot=2,x=6,j=1.1,tg=74,ta=-3,arm=1.3,t=2),Q(rot=3,x=8,j=1.1,tg=80,ta=-2,arm=1.3,t=3)]
opn=[Q(rot=4+S(c(i,4)),h=50,j=.75,tg=66+2*S(c(i,4)),ta=1,limp=1.,arm=.8,sq=.3,t=c(i,4),sac=.1) for i in range(4)]
crouch=[Q(h=48,sq=.8,rot=3,sac=.3),Q(h=43,sq=1.3,rot=5,sac=.5,t=1)];leap=[Q(up=10,rot=-12,j=.5,bf=(-84,-10),ff=(80,10),t=c(i,2),h=58) for i in range(2)];land=[Q(h=40,sq=1.8,rot=4,ff=(76,0),bf=(-66,0),j=.5,t=2),Q(h=46,sq=1.,rot=3,ff=(70,0),bf=(-60,0),j=.25,t=3)]
inhale=[Q(rot=-7,j=1.7+.1*S(c(i,4)*2),h=60,t=c(i,4),sac=.5+.3*S(c(i,4))) for i in range(4)];gulp=[Q(rot=6,j=0,x=14,h=54,sac=1.1),Q(rot=2,j=.05,x=8,sac=1.3,t=1),Q(rot=-3,j=.1,sac=.7,t=2)]
spit=[Q(rot=-10,sac=1.1,j=.1),Q(rot=-16,sac=1.4,j=.15,h=60,t=1),Q(rot=-22,sac=.2,j=1.3,h=62,t=2),Q(rot=-20,sac=.1,j=1.,h=62,t=3)]
croak=[Q(rot=-4,sac=.7,j=.05),Q(rot=-7,sac=1.3,j=.05,h=60,t=1),Q(rot=-8,sac=1.7,j=.05,h=61,t=1.6),Q(rot=2,sac=.1,j=1.1,h=54,t=2),Q(rot=1,sac=.2,j=.8,h=55,t=3)]
sink=[Q(h=52,sink=16,rot=3,t=0),Q(h=52,sink=60,rot=5,t=1),Q(h=52,sink=112,rot=6,t=2),Q(h=52,sink=138,rot=6,t=3)]
roar=[Q(rot=-13+[0,3][i%2],j=1.5+.1*(i%2),h=63,sac=.4+.4*(i%2),tg=20,ta=-20,arm=1.3,t=i*1.6) for i in range(4)]
death=[Q(rot=-16,j=1.5,h=64,tg=40,ta=-50,arm=1.3),Q(rot=2,j=1.,h=48,sq=.6,tg=60,ta=0,limp=.5,t=1),Q(rot=6,j=.8,h=40,sq=1.3,tg=66,ta=3,limp=1,dead=.7,t=2,ff=(76,0)),Q(rot=7,j=.7,h=40,sq=1.3,tg=66,ta=3,limp=1,dead=1,t=2,ff=(76,0),sink=30),Q(rot=8,j=.7,h=40,sq=1.3,tg=66,ta=3,limp=1,dead=1,t=2.5,ff=(76,0),sink=80),Q(rot=9,j=.7,h=40,sq=1.3,tg=66,ta=3,limp=1,dead=1,t=3,ff=(76,0),sink=140)]
two=lambda ps:[dict(p,two=1) for p in ps]
out=lambda ps:[dict(p,two=1,j=max(p['j'],.7),tg=26 if p['tg']<=0 else p['tg'],ta=-42+6*S(p['t']) if p['tg']<=0 else p['ta'],arm=.9 if p['tg']<=0 else p['arm']) for p in ps]   # 女の人が 出たまま
BASE=dict(idle=(5,1,idle),walk=(7,1,walk),claw=(7,0,claw_),lash=(8,0,lash),stagger=(6,1,opn),crouch=(6,0,crouch),leap=(8,1,leap),land=(6,0,land),spit=(6,0,spit),croak=(6,0,croak))
ANIMS=dict(BASE,inhale=(8,1,inhale),gulp=(7,0,gulp),roar=(9,1,roar),sink=(8,0,sink),death=(5,0,two(death)),inhale_2=(8,1,two(inhale)),gulp_2=(7,0,two(gulp)),sink_2=(8,0,two(sink)),roar_2=(9,1,two(roar)),**{k+'_2':(f,l,(two if k in('lash','stagger','spit','croak') else out)(ps)) for k,(f,l,ps) in BASE.items()})
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool() as pool: I=pool.map(fig,J,2)
    it=iter(I);sheet(R,'swamp_lord',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],claw_[2],claw_[3],lash[2],lash[3],opn[0],leap[0],land[0],inhale[1],spit[2],croak[2],sink[1],out(idle)[0],out(walk)[1],two(death)[2]]
        with Pool() as pool: I=pool.map(fig,T)
        T=[T[k] for k in(0,4,5,8,10,12)] if len(sys.argv)>2 else T;I=[I[k] for k in(0,4,5,8,10,12)] if len(sys.argv)>2 else I
        z=2 if len(sys.argv)>2 else 1;n=3 if z==2 else 5
        o=Image.new('RGB',(W*n*z,H*(len(T)//n)*z),(48,52,66))
        for i,m in enumerate(I): m=preview(m,z);o.paste(m,(i%n*W*z,i//n*H*z),m)
        o.save(sys.argv[1])
    else: save()
