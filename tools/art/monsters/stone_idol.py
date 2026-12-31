"""三つ顔の海神像（boss_w2_idol）。怒り・悲しみ・笑いの3つの顔をもつ石の像。いま前を向いている顔で、出す技がきまる。
胸の石の戸があくと、中が見える。第2形態（_2）は石のからがわれて、中につめこまれた いけにえたちが見える。動きは scripts/enemies/stone_idol.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=296,224,210,146
ST=(132,142,146);STD=(48,58,78);STL=(190,196,186);GOLD=(196,156,84);GLD=(92,60,42);MOSS=(70,108,82);BLK=(6,7,13);BARN=(198,192,176);FL=(168,96,104);FLD=(64,24,48);SK=(178,170,160);SKD=(84,72,92);RED=(255,84,50);BLU=(110,200,255);YEL=(230,255,110);WHT=(255,252,240);COR=(190,84,90);CORD=(88,30,54)
GC=[RED,BLU,YEL]
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=34,lean=4,t=0.,face=0,turn=0.,nf=(-46,0),ff=(58,0),ua=-60,ub=-120,open=0.,two=0,glow=.5,hd=0,jaw=.3,crack=0.,al=1.,brk=0.)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def crk(A,pts,k=1): A.tint(BLK,.85*min(1,k),[[P(q,.8) for q in pts]],blur=.15);A.tint(STL,.5*min(1,k),[[P(add(q,(1,1.2)),.5) for q in pts]],blur=.2)
def visage(A,c,r,a,f,jaw,g,sh=1,two=0):
    """石の顔。f 0=怒り 1=悲しみ 2=笑い"""
    R=lambda x,y:(c[0]+(x*math.cos(a)-y*math.sin(a))*r,c[1]+(x*math.sin(a)+y*math.cos(a))*r);S=lambda t,s=1.,rad=2.4:A.put(ST,t,rad=rad,shade=sh*s,blot=.45,blotc=STD,grit=.24,drop=.45)
    S([[P(R(0,-.35),r*.72),P(R(0,.3),r*.6),P(R(0,.62+.1*jaw),r*.42)]],1.05,r*.6)
    for z in(-1,1):
        A.tint(STD,.9,[[P(R(z*.36,-.12),r*.24)]*2],blur=r*.08)
        if f==0: S([[P(R(z*.68,-.5),r*.1),P(R(z*.36,-.38),r*.16),P(R(z*.08,-.16),r*.12)]],1.1);A.put(BLK,polys=[[R(z*.58,-.24),R(z*.18,-.06),R(z*.24,.06),R(z*.54,-.02)]],rad=.5,drop=0)
        elif f==1: S([[P(R(z*.66,-.24),r*.1),P(R(z*.4,-.42),r*.13),P(R(z*.12,-.52),r*.1)]],1.1);A.put(BLK,[[P(R(z*.52,-.02),r*.07),P(R(z*.36,-.14),r*.12),P(R(z*.2,-.08),r*.07)]],rad=.5,drop=0)
        else: S([[P(R(z*.68,-.3),r*.1),P(R(z*.4,-.56),r*.14),P(R(z*.14,-.34),r*.1)]],1.1);A.put(BLK,[[P(R(z*.56,-.02),r*.05),P(R(z*.37,-.18),r*.09),P(R(z*.18,-.02),r*.05)]],rad=.5,drop=0)
        if g>0: A.put(GC[f],[[P(R(z*.36,-.1),r*.09*min(1.4,.5+g))]*2],rad=.6,shade=1.35,drop=0);A.tint(GC[f],.5*min(1,g),[[P(R(z*.36,-.08),r*.26)]*2],blur=r*.12)
        S([[P(R(z*.5,.26),r*.14)]*2],1.06)
        if f==1: A.tint(BLU if g>.6 else STD,.75,[[P(R(z*.36,.06),r*.05),P(R(z*.38,.5),r*.07),P(R(z*.36,.9),r*.05)]],blur=.4)
    S([[P(R(0,-.3),r*.09),P(R(0,.14),r*.16)]],1.14)
    if f==0:
        A.put(BLK,polys=[[R(-.36,.42),R(0,.36),R(.36,.42),R(.4,.62+.3*jaw),R(0,.58+.3*jaw),R(-.4,.62+.3*jaw)]],rad=.6,drop=0)
        for z in(-.28,-.1,.1,.28): A.put(BARN,[[P(R(z,.42),r*.06),P(R(z,.54+.05*jaw),r*.04)]],rad=.5,drop=0)
    elif f==1: A.put(BLK,[[P(R(-.24,.6+.1*jaw),r*.06),P(R(0,.46),r*(.07+.1*jaw)),P(R(.24,.6+.1*jaw),r*.06)]],rad=.5,drop=0)
    else:
        A.put(BLK,polys=[[R(-.46,.3),R(-.2,.42),R(0,.44),R(.2,.42),R(.46,.3),R(.3,.62+.3*jaw),R(0,.72+.34*jaw),R(-.3,.62+.3*jaw)]],rad=.6,drop=0)
        for z in(-.3,-.15,0,.15,.3): A.put(BARN,[[P(R(z,.44-abs(z)*.2),r*.06),P(R(z,.54-abs(z)*.2),r*.05)]],rad=.5,drop=0)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));two=p['two'];f=p['face']%3;g=p['glow'];op=p['open']
    S=lambda tt=(),polys=(),sh=1,**k:A.put(ST,tt,polys,shade=sh,**dict(dict(rad=7,blot=.5,blotc=STD,grit=.28,drop=.6),**k));Go=lambda tt,sh=1,r=1.6:A.put(GOLD,tt,rad=r,shade=sh,blot=.55,blotc=GLD,grit=.2,drop=.4)
    F=lambda tt=(),polys=(),sh=1,**k:A.put(FL,tt,polys,shade=sh,**dict(dict(rad=4,blot=.6,blotc=FLD,grit=.08,drop=.5),**k))
    # 上のうで（うしろ）：折れた三つまたと、ほら貝
    def upper(s,an,far,it):
        sh=.7;e=X(s,an,28);h=X(e,an-26 if not far else an+26,26);(F if two else S)([[P(s,8),P(e,6)]],sh=sh);S([[P(e,7),P(h,5.4)]],sh=sh);Go([[P(X(e,an,4),7),P(X(e,an,7),7)]],sh)
        if it==0:
            b=lambda l,o=0:add(h,(o,-l));A.put(GOLD,[[P(b(-30),2.2),P(b(20),2.4)],[P(b(18,-9),1.8),P(b(17),2.6),P(b(18,9),1.8)],[P(b(18,-9),1.8),P(b(33,-9),.8)],[P(b(18),2),P(b(39),.8)],[P(b(18,9),1.8),P(b(26,9),1.4)]],rad=1.4,shade=sh*1.1,blot=.55,blotc=GLD,grit=.2,drop=.4)
        else: A.put(BARN,[[P(add(h,(-4,-3)),7),P(add(h,(6,-9)),4.6),P(add(h,(13,-15)),1.6)]],rad=4,shade=sh*1.1,blot=.5,blotc=SKD,drop=.5);A.put(BLK,[[P(add(h,(-7,1)),3)]*2],rad=.6,drop=0)
        S([[P(h,5.6)]*2],sh=sh*1.05,rad=4)
    upper(T(20,72),p['ua'],0,0);upper(T(-20,72),p['ub'],1,1)
    # 奥のこぶし
    def fist(s,q,far):
        sh=.66 if far else 1;h=(hip[0]+q[0],min(G-11,G-11-q[1]));k=ik(s,h,39,37,-1 if far else 1);J=F if two else S;J([[P(s,13),P(mid(s,k,.5),11),P(k,9)]],sh=sh)
        if two: S([[P(mid(s,k,.2),13),P(mid(s,k,.55),11.4)]],sh=sh)
        S([[P(k,11),P(mid(k,h,.5),11.6),P(h,10)]],sh=sh);Go([[P(X(mid(k,h,.72),0,-11),3),P(X(mid(k,h,.72),0,11),3)]],sh);crk(A,[k,add(k,(4,9)),add(k,(1,16)),add(k,(6,22))],.8)
        S([[P(add(h,(-3,2)),12),P(add(h,(5,2)),11)]],sh=sh*1.05,rad=8)
        for z in range(4): S([[P(add(h,(-10+z*6.6,5)),4.2),P(add(h,(-9+z*6.6,10)),3.6)]],sh=sh*1.1,rad=2.6,drop=.4)
        A.put(BARN,[[P(add(h,(-9,-6)),2.2)]*2],rad=1.6,shade=sh,drop=.4);A.put(BLK,[[P(add(h,(-9,-6)),.8)]*2],rad=.4,drop=0)
    fist(T(30,58),p['ff'],True)
    # すわった足（あぐら）
    S([[P(add(hip,(-34,14)),13),P(add(hip,(-4,22)),13),P(add(hip,(26,18)),11)]],sh=.8);S([[P(add(hip,(36,14)),13),P(add(hip,(8,23)),12),P(add(hip,(-22,21)),10)]],sh=.95);S([[P(add(hip,(-30,24)),7),P(add(hip,(-40,25)),5)]],rad=4)
    A.put(COR,[[P(add(hip,(-34,4)),2.6),P(add(hip,(-41,-9)),1.6)],[P(add(hip,(-37,-3)),1.8),P(add(hip,(-31,-12)),1.1)]],rad=1.4,blot=.5,blotc=CORD,drop=.4)
    # 胴
    S([[P(T(0,6),25),P(T(0,28),25),P(T(1,52),30),P(T(0,64),26)]],rad=20);S([[P(T(-28,62),13),P(T(0,68),12),P(T(29,62),13)]],rad=9,sh=1.05)
    Go([[P(T(-26,12),3),P(T(0,6),3.6),P(T(26,12),3)]],1,2.4)
    for z in range(5): q=T(-20+z*10,4-math.sin(z/4*3.14)*4);S([[P(q,3.4),P(add(q,(w*.6,12)),2.6)]],rad=2,sh=.95)
    if two:
        # からがわれて、中につめこまれた人たち
        hole=[T(-20,56),T(-6,62),T(10,60),T(24,54),T(21,40),T(25,26),T(14,12),T(0,15),T(-14,10),T(-23,24),T(-17,40)];A.put(FLD,polys=[hole],rad=3,shade=.8,drop=.1);A.tint(BLK,.6,polys=[hole],blur=4)
        for i,(u,v,r,an) in enumerate(((-8,50,8,-10),(10,47,8.6,14),(0,33,9,4),(-13,28,7,-24),(14,27,7.6,22),(2,17,6.6,-6))):
            q=T(u+math.sin(t+i)*1.2,v+math.cos(t*1.3+i*2));aa=math.radians(an+p['lean'])+.1*math.sin(t+i);R=lambda x,y:(q[0]+(x*math.cos(aa)-y*math.sin(aa))*r,q[1]+(x*math.sin(aa)+y*math.cos(aa))*r)
            A.put(SK,[[P(R(0,-.25),r*.72),P(R(0,.45),r*.5)]],rad=r*.6,shade=.92,blot=.5,blotc=SKD,grit=.08,drop=.6);mo=.5+.5*math.sin(t*2+i*1.7)
            for z in(-1,1): A.put(BLK,[[P(R(z*.3,-.2),r*.15)]*2],rad=.5,drop=0);A.put(GC[f],[[P(R(z*.3,-.2),r*.06)]*2],rad=.3,shade=1.3,drop=0)
            A.put(BLK,[[P(R(0,.36),r*.12),P(R(0,.42+.24*mo),r*(.1+.1*mo))]],rad=.5,drop=0)
        for i,(u,v,an) in enumerate(((-18,38,170),(22,36,10),(-6,20,120),(18,15,50))): b=T(u*.8,v);e=X(b,an+12*math.sin(t+i),13);A.put(SK,[[P(b,2.4),P(e,1.7)]],rad=1.4,shade=1.02,blot=.5,blotc=SKD,drop=.5);[A.put(SK,[[P(e,1),P(X(e,an+(z-1)*24+12*math.sin(t+i),5),.6)]],rad=.6,drop=.2) for z in range(3)]
        for z in range(len(hole)): q=mid(hole[z],T(0,36),-.05);S([[P(q,3.4+z%3)]*2],rad=2.4,sh=1.08,drop=.5)
    else:
        # 胸の石の戸
        o_=op*9;A.put(BLK,polys=[[T(-12,56),T(12,56),T(12,26),T(-12,26)]],rad=1,drop=0)
        if op>0:
            c=T(0,41);A.put(FL,[[P(c,10)]*2],rad=8,blot=.6,blotc=FLD,drop=0);A.put(WHT,[[P(c,7.4)]*2],rad=6,shade=1.,blot=.2,blotc=FL,drop=.2);A.put(GC[f],[[P(add(c,(w*1.4,0)),4)]*2],rad=2,shade=1.2,drop=0);A.put(BLK,[[P(add(c,(w*1.6,0)),1.9)]*2],rad=.8,drop=0)
            for z in range(5): A.tint((190,40,50),.7,[[P(X(c,z*72+20,7),.5),P(X(c,z*72+30,4.4),.3)]],blur=.2)
        for z in(-1,1): S(polys=[[T(z*(.6+o_),55),T(z*(12+o_*.7),55),T(z*(12+o_*.7),27),T(z*(.6+o_),27)]],rad=2.4,sh=1.08,drop=.6);Go([[P(T(z*(6+o_*.85),50),1.2),P(T(z*(6+o_*.85),32),1.2)]],1,.9);Go([[P(T(z*(2.6+o_),41),1.8)]*2],1.1,1.2)
        A.tint(GC[f],.4*g,[[P(T(0,54),1),P(T(0,28),1)]],blur=1.4)
    A.tint(MOSS,.6,[[P(T(-28,66),5),P(T(-24,40),3)],[P(T(20,20),4)]*2,[P(add(hip,(20,14)),5)]*2],blur=2.6);crk(A,[T(24,60),T(18,50),T(22,42),T(16,34)],.7+p['crack']);crk(A,[T(-24,34),T(-18,26),T(-22,18)],.7)
    if p['crack']: [crk(A,q,p['crack']) for q in ([T(-20,62),T(-10,50),T(-14,38),T(-4,28)],[T(6,60),T(12,44),T(6,30),T(12,16)],[T(-26,50),T(-12,46)],[T(26,48),T(10,40)])]
    # 三つ顔の頭
    S([[P(T(0,68),12),P(T(1,78),11)]],rad=8,sh=.85);hd=math.radians(p['hd']+p['lean']*.5);o=add(T(2,95),(0,0));tu=p['turn'];R=lambda x,y:(o[0]+x*math.cos(hd)-y*math.sin(hd),o[1]+x*math.sin(hd)+y*math.cos(hd))
    visage(A,R(-19+tu*10,1),15,hd-.1,(f+2)%3,.2,.1,.7);visage(A,R(20+tu*8,1),15,hd+.1,(f+1)%3,.2,.1,.75)
    visage(A,R(tu*16,-1),19,hd,f,p['jaw'],g,1)
    if two:
        # 顔の半分が欠けて、中の大きな目
        q=R(7,-4);A.put(FLD,polys=[[R(-1,-17),R(14,-14),R(17,0),R(10,8),R(2,2)]],rad=2,shade=.9,drop=.1);A.put(WHT,[[P(q,6.6)]*2],rad=5,shade=1.02,blot=.25,blotc=FL,drop=.3);A.put(GC[f],[[P(add(q,(1+w,.4)),3.6)]*2],rad=1.6,shade=1.25,drop=0);A.put(BLK,[[P(add(q,(1.3+w,.4)),1.7)]*2],rad=.7,drop=0)
        for z in range(6): A.tint((190,40,50),.7,[[P(X(q,z*60,6.2),.45),P(X(q,z*60+12,3.9),.3)]],blur=.2)
    # かんむり
    Go([[P(R(-20,-15),3),P(R(0,-19),3.6),P(R(20,-15),3)]],1.05,2.4)
    for z,(x,l) in enumerate(((-18,10),(-9,14),(0,19),(9,14),(18,10))):
        if two and z in(3,): continue
        q=R(x,-18);A.put(GOLD,polys=[[R(x-3.4,-17),R(x-2,-18-l*.6),R(x,-18-l),R(x+2,-18-l*.6),R(x+3.4,-17)]],rad=1.6,blot=.55,blotc=GLD,grit=.2,drop=.45);A.put(COR if z%2 else (90,200,190),[[P(R(x,-19),1.6)]*2],rad=1,shade=1.15,drop=.2)
    A.put(MOSS,[[P(R(-21,-12),2.6),P(R(-24,4),1.8),P(R(-23+w,16),.6)],[P(R(19,-13),2),P(R(23,0+w),.6)]],rad=1.4,drop=.4)
    fist(T(-29,58),p['nf'],False)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+4)*HD:]=0
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n
idle=[Q(t=c(i,4),h=34+.6*math.sin(c(i,4)),glow=.4+.15*math.sin(c(i,4))) for i in range(4)]
walk=[Q(t=c(i,6),h=36+3*max(0,math.sin(c(i,6))),nf=(-46+14*math.cos(c(i,6)),max(0,10*math.sin(c(i,6)))),ff=(58-14*math.cos(c(i,6)),max(0,-10*math.sin(c(i,6)))),lean=6,x=2*math.sin(c(i,6))) for i in range(6)]
slam=[Q(nf=(-20,60),ff=(50,70),lean=-4,h=38,glow=.8),Q(nf=(0,112),ff=(40,118),lean=-10,h=42,x=-4,jaw=.8,glow=1.2),Q(nf=(2,118),ff=(40,122),lean=-12,h=42,x=-6,jaw=1.,glow=1.4),Q(nf=(74,4),ff=(98,6),lean=26,h=34,x=10,jaw=1.2,glow=1.4),Q(nf=(76,-1),ff=(100,-1),lean=28,h=32,x=10,jaw=.8,glow=1),Q(nf=(70,-1),ff=(96,-1),lean=24,h=32,x=8,jaw=.4)]
tears=[Q(face=1,hd=-6,glow=.8,t=0,jaw=.4),Q(face=1,hd=-14,glow=1.3,t=1,jaw=.7,lean=-2,h=36),Q(face=1,hd=4,glow=1.5,t=2,jaw=.9,lean=4),Q(face=1,hd=6,glow=1.4,t=3,jaw=.9,lean=4)]
laugh=[Q(face=2,hd=-12+[0,5][i%2],h=35+[0,3][i%2],lean=-2+[0,3][i%2],glow=1.3,jaw=1.+.4*(i%2),t=i*1.6,nf=(-46,[8,0][i%2]),ff=(58,[8,0][i%2]),ua=-60+[0,12][i%2],ub=-120-[0,12][i%2]) for i in range(4)]
opn=[Q(open=1.,lean=16+[0,2,0,-2][i],h=32,hd=14,t=c(i,4),glow=.2,jaw=.6,nf=(-30,0),ff=(66,0),ua=-20,ub=-160,face=0) for i in range(4)]
sweep=[Q(nf=(-70,30),lean=-6,x=-2),Q(nf=(-84,44),lean=-12,x=-4,jaw=.8,glow=1.2),Q(nf=(-86,46),lean=-13,x=-5,jaw=.9,glow=1.3),Q(nf=(70,22),lean=20,x=10,jaw=1.1,glow=1.3),Q(nf=(84,10),lean=22,x=12,jaw=.6),Q(nf=(20,6),lean=10,x=6)]
rush=[Q(t=c(i,4)*1.,h=36+3*(i%2),lean=26,hd=-14,nf=(-50+[0,60,90,30][i],[0,18,4,0][i]),ff=(90-[0,60,90,30][i],[4,0,0,18][i]),jaw=1.2,glow=1.4,x=4) for i in range(4)]
roar=[Q(lean=-6,h=38,hd=-12,jaw=1.3+.2*(i%2),glow=1.5,face=[0,1,2,0][i],turn=0,t=i*1.6,crack=.4,nf=(-56,20),ff=(66,22),ua=-80,ub=-100) for i in range(4)]
stagger=[Q(open=.8,lean=24+[0,2,0,-2][i],h=30,hd=20,t=c(i,4),glow=.1,jaw=.7,nf=(-20,0),ff=(74,0),ua=0,ub=180,crack=.5) for i in range(4)]
death=[Q(lean=-8,hd=-16,jaw=1.5,glow=1.6,crack=1,nf=(-50,40),ff=(60,44)),Q(lean=16,h=30,hd=10,jaw=1.2,crack=1.2,glow=1,nf=(-20,0),ff=(74,0),ua=10,ub=170),Q(lean=30,h=24,hd=24,jaw=1,crack=1.2,glow=.5,nf=(-10,0),ff=(80,0),ua=40,ub=150),Q(lean=44,h=18,hd=34,jaw=.8,crack=1.2,glow=.2,nf=(0,0),ff=(84,0),ua=60,ub=130,al=.95),Q(lean=54,h=14,hd=40,jaw=.6,crack=1.2,glow=0,nf=(6,0),ff=(86,0),ua=70,ub=110,al=.8),Q(lean=56,h=13,hd=42,jaw=.6,crack=1.2,glow=0,nf=(6,0),ff=(86,0),ua=70,ub=110,al=.5)]
two=lambda ps:[dict(p,two=1) for p in ps]
one=dict(idle=(5,1,idle),walk=(7,1,walk),slam=(6,0,slam),sweep=(8,0,sweep),tears=(6,0,tears),laugh=(9,1,laugh),stagger=(6,1,stagger))
ANIMS=dict(one,open=(6,1,opn),roar=(9,1,roar),death=(6,0,two(death)),**{k+'_2':(f,l,two(ps)) for k,(f,l,ps) in one.items()},rush_2=(9,1,two(rush)),roar_2=(9,1,two(roar)))
def rock():
    A=Parts(34,30);A.put(ST,polys=[[(5,18),(9,7),(18,4),(28,9),(30,19),(22,26),(11,25)]],rad=6,blot=.5,blotc=STD,grit=.28,drop=.4);crk(A,[(12,9),(17,15),(14,21)],1);A.put(GOLD,[[(20,7,1.6),(27,12,1.6)]],rad=1,drop=.3);A.tint(MOSS,.6,[[(9,20,3)]*2],blur=2);im=Image.fromarray(A.finish((1,1,1.02),lift=.42),'RGBA');a=np.array(im).astype(float);a[...,:3]=a[...,:3]**2/255;return Image.fromarray(a.astype('uint8'),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool() as pool: I=pool.map(fig,J,2)
    it=iter(I);sheet(R,'stone_idol',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=10);rock().save(os.path.join(R,'assets/sprites/idol_rock.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],slam[2],slam[4],tears[2],laugh[1],opn[0],sweep[3],two(idle)[1],two(rush)[1],two(laugh)[1],two(death)[4]]
        with Pool() as pool: I=pool.map(fig,T)
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,m in enumerate(I): m=preview(m,2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
