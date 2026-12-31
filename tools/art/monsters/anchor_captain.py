"""錨を引く船長（boss_w2_captain、第2ワールド・ステージ1のボス）。沈んだ船といっしょに死んだ大男。ひげは おぼれた船員たちの手、左うでは大砲、
腹には舵輪がうまっている。第2形態（_2）は 舵輪が緑の火でもえて回りだす。動きは scripts/enemies/anchor_captain.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=330,222,206,146
SK=(142,164,150);SKD=(58,78,86);COAT=(54,66,96);COATD=(18,22,42);TRIM=(196,156,82);LIN=(112,40,50);IRON=(104,108,118);IROND=(38,42,54);RUST=(136,74,46);WOOD=(122,88,60);WOODD=(48,32,30);HAND=(186,176,160);HANDD=(100,88,96);BARN=(196,192,176);BLK=(5,7,12);GR=(110,255,190);GRW=(228,255,240);HAT=(44,42,56);HATD=(16,16,26);WAX=(214,206,178);MOSS=(70,104,80);LEA=(76,54,46);LEAD=(26,20,24)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=44,lean=8,nfx=-16,nfy=0,ffx=20,ffy=0,ca=70,ce=30,aa=20,fa=40,fe=30,anc=1,hd=0,jaw=.3,fl=0,t=0,two=0,wh=0.,glow=.6,bang=0,alpha=1.,fog=0.)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def anchor(A,g,an,sh=1):
    I=lambda t=(),polys=(),s=1,**k:A.put(IRON,t,polys,shade=sh*s,**dict(dict(rad=2.8,blot=.6,blotc=RUST,grit=.3,drop=.5),**k))
    b=lambda l,o=0:X(X(g,an,l),an+90,o);e=b(58);I([[P(b(-4),2.6),P(b(20),2.9),P(b(46),3.4),P(e,4.2)]]);I([[P(b(4,-13),1.8),P(b(4),2.4),P(b(4,13),1.8)]],rad=1.8)
    for s in(-1,1):
        I([[P(e,4.2),P(b(57,s*10),3.7),P(b(49,s*20),3),P(b(39,s*25),1.8)]]);I(polys=[[b(46,s*17),b(50,s*27),b(31,s*28),b(40,s*21)]],rad=1.8)
    I([[P(e,3.6),P(b(65),1)]],rad=2);I([[P(b(-8,-3.4),1.2),P(b(-11),1.3),P(b(-8,3.4),1.2),P(b(-5),1.2),P(b(-8,-3.4),1.2)]],rad=1)
    A.put(MOSS,[[P(b(30,1),1.6),P(add(b(30,1),(1,7)),1.1),P(add(b(30,1),(0,14)),.4)],[P(b(50,-9),1.5),P(add(b(50,-9),(-1,9)),.5)]],rad=1.1,shade=sh*.9,drop=.3)
    for l,o in((40,1.4),(52,-6),(24,-1)): A.put(BARN,[[P(b(l,o),1.8)]*2],rad=1.3,shade=sh,blot=.5,blotc=HANDD,drop=.4);A.put(BLK,[[P(b(l,o),.6)]*2],rad=.3,drop=0)
def chain(A,pts,sh=1):
    n=0
    for i in range(len(pts)-1):
        L=math.dist(pts[i],pts[i+1]);k=max(1,int(L/4.4));an=math.degrees(math.atan2(pts[i+1][1]-pts[i][1],pts[i+1][0]-pts[i][0]))
        for j in range(k): z=mid(pts[i],pts[i+1],(j+.5)/k);A.put(IRON,[[P(X(z,an,-1.7),1.9 if n%2 else 1),P(X(z,an,1.7),1.9 if n%2 else 1)]],rad=1.1,shade=sh*(1 if n%2 else .7),blot=.5,blotc=RUST,drop=.35);n+=1
def flame(A,z,l,ph,k=1):
    A.put(GR,polys=[[add(z,(-1.9*k,0)),add(z,(-1.5*k+math.sin(ph),-l*.5)),add(z,(math.sin(ph*1.7)*1.6,-l)),add(z,(1.6*k+math.sin(ph),-l*.45)),add(z,(1.9*k,0))]],rad=1,shade=1.35,drop=0);A.put(GRW,[[P(add(z,(0,-.6)),1*k),P(add(z,(math.sin(ph)*.6,-l*.5)),.4)]],rad=.6,shade=1.5,drop=0)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));two=p['two'];tt=p['t'];gl=min(1,p['glow']*(1.5 if two else 1));f=p['fl']
    C=lambda t=(),polys=(),sh=1,**k:A.put(COAT,t,polys,shade=sh,**dict(dict(rad=5,blot=.65,blotc=COATD,grit=.16,lines=.16,ang=84,drop=.55),**k));S=lambda t=(),polys=(),sh=1,**k:A.put(SK,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.7,blotc=SKD,grit=.14,drop=.5),**k));I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=3,blot=.6,blotc=RUST,grit=.26,drop=.5),**k));Tr=lambda t,sh=1,r=1.2,**k:A.put(TRIM,t,rad=r,shade=sh,blot=.5,blotc=(92,58,40),**dict(dict(drop=.35),**k))
    def leg(fx,fy,far):
        sh=.5 if far else 1;ft=(hip[0]+fx,min(G-4,G-4-fy));o=(hip[0]+(7 if far else -6),hip[1]);k=ik(o,ft,21,22,-1);A.put(LEA,[[P(o,10),P(mid(o,k,.6),8.6),P(k,7.4)]],rad=5,shade=sh*.8,blot=.6,blotc=LEAD,lines=.2,ang=80,drop=.5)
        A.put(LEA,[[P(mid(k,ft,.02),8.6),P(mid(k,ft,.4),7.4),P(ft,6)],[P(add(ft,(-3,0)),5),P(add(ft,(6,.6)),4.6),P(add(ft,(14,1.4)),3)]],rad=4,shade=sh,blot=.55,blotc=LEAD,grit=.2,drop=.5);A.put(LEA,[[P(add(k,(-7.6,1)),2.4),P(add(k,(7.6,2)),2.4)]],rad=2,shade=sh*1.25,drop=.4);Tr([[P(add(ft,(8,-3)),1.6)]*2],sh)
        for u,v,r in((-3,-9,1.8),(1,-14,1.3)): A.put(BARN,[[P(add(ft,(u,v)),r)]*2],rad=1.3,shade=sh,drop=.4);A.put(BLK,[[P(add(ft,(u,v)),r*.35)]*2],rad=.3,drop=0)
    s1,s2=T(17,48),T(-15,50)
    def sleeve(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,23);b=an-el;h=X(e,b,21);C([[P(s,9.6),P(mid(s,e,.5),8.6),P(e,7)]],sh=sh);return e,b,h,sh
    # すそ（うしろ）
    C(polys=[[T(-15,10),T(12,8),add(T(10,-22),(-f*.5,0)),add(T(3,-32),(-f,0)),add(T(-4,-24),(-f,0)),add(T(-11,-37),(-f*1.5,0)),add(T(-17,-26),(-f*1.3,0)),add(T(-24,-34),(-f*1.9,0)),add(T(-23,-12),(-f*1.2,0))]],sh=.55)
    # 奥のうで：大砲
    e,b,h,sh=sleeve(s1,p['fa'],p['fe'],True);C([[P(e,7.4),P(mid(e,h,.35),8)]],sh=sh);b2=lambda l,o=0:X(X(e,b,l),b+90,o)
    I([[P(b2(6),7.6),P(b2(20),7.2),P(b2(33),6.2)]],sh=.8,rad=5);I([[P(b2(8,-7.6),2),P(b2(8,7.6),2)],[P(b2(20,-7),1.8),P(b2(20,7),1.8)],[P(b2(34,-6.6),2.4),P(b2(34,6.6),2.4)]],sh=.9,rad=1.8);A.put(BLK,[[P(b2(35.6,-3.4),1.7),P(b2(35.6,3.4),1.7)]],rad=1,drop=0);A.tint(GR,gl*.8,[[P(b2(35.4,-2),1.2),P(b2(35.4,2),1.2)]],blur=.7)
    if p['bang']:
        m=b2(37);k=p['bang'];A.put(GR,polys=[[X(m,b+95,4),X(m,b+48,13*k),X(m,b+20,16*k),X(m,b,34*k),X(m,b-22,17*k),X(m,b-50,12*k),X(m,b-95,4)]],rad=1,shade=1.4,drop=0);A.put(GRW,polys=[[X(m,b+90,2.4),X(m,b+10,12*k),X(m,b,22*k),X(m,b-12,12*k),X(m,b-90,2.4)]],rad=.8,shade=1.6,drop=0)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    # 胴：ひらいた上着の中に、船の肋材と舵輪
    S([[P(T(0,2),13),P(T(1,16),15),P(T(3,34),18),P(T(0,47),14)]],rad=11);A.put(BLK,polys=[[T(2,42),T(16,40),T(20,26),T(17,10),T(8,4),T(1,10)]],rad=2,drop=0);A.tint(GR,gl*.55,polys=[[T(4,38),T(15,36),T(18,24),T(15,12),T(6,8)]],blur=3)
    for v in(38,32,26,20,14): A.put(WOOD,[[P(T(2,v+2),1.8),P(T(11,v+1),1.9),P(T(19.6,v-3),1.4)]],rad=1.4,blot=.5,blotc=WOODD,lines=.4,ang=10,drop=.5)
    w=T(11,15);R=11.5;wa=p['wh']
    A.put(WOOD,[[P(X(w,wa+i*30,R),2) for i in range(13)]],rad=1.6,blot=.5,blotc=WOODD,lines=.3,ang=20,shade=1.15,drop=.6)
    for i in range(8): an=wa+i*45;A.put(WOOD,[[P(w,1.2),P(X(w,an,R+4.6),1.2)]],rad=1,shade=1.1,drop=.4);A.put(WOOD,[[P(X(w,an,R+3),1.7),P(X(w,an,R+5.6),1.3)]],rad=1,shade=1.2,drop=.2)
    Tr([[P(w,3.2)]*2],r=2)
    if two:
        A.tint(GR,.55,[[P(X(w,wa+i*30,R),1.2) for i in range(13)]],blur=.5);A.tint(GRW,.9,[[P(w,1.6)]*2],blur=.7)
        for i in range(8): flame(A,X(w,wa+i*45,R+4),6+2*math.sin(tt+i),tt+i,.9)
    # 上着
    C(polys=[[T(-18,54),T(-2,55),T(4,44),T(3,28),T(-1,10),add(T(2,-14),(-f*.4,0)),add(T(-3,-29),(-f*.8,0)),add(T(-9,-20),(-f*.9,0)),add(T(-15,-33),(-f*1.3,0)),add(T(-20,-14),(-f*1.1,0)),T(-19,12),T(-22,36)]],rad=7);C(polys=[[T(15,50),T(20,46),T(25,30),T(24,10),add(T(27,-10),(-f*.2,0)),add(T(20,-16),(-f*.3,0)),T(19,10),T(20,28)]],rad=3,sh=.85)
    A.put(LIN,polys=[[T(-2,55),T(4,46),T(3,30),T(-2,34),T(-6,48)]],rad=2,blot=.5,blotc=(44,12,26),drop=.4);Tr([[P(T(4,45),1),P(T(3.4,28),1),P(T(-.4,10),1),P(add(T(2.4,-13),(-f*.4,0)),1)]]);[Tr([[P(T(-3.4,v),1.7)]*2]) for v in(24,16,8,0)]
    A.put(LEA,[[P(T(-20,7),3),P(T(-4,4),3.2),P(T(2,4),3)]],rad=2.2,blot=.5,blotc=LEAD,drop=.5);Tr([[P(T(-3,4.4),3.2)]*2],r=1.6);chain(A,[T(-18,42),T(-6,30),T(2,24)],.95)
    for u,v,r in((-14,30,2.4),(-11,26,1.7),(-16,18,1.9),(-8,-10,2),(-13,-4,1.5)): A.put(BARN,[[P(T(u,v),r)]*2],rad=1.6,blot=.5,blotc=HANDD,drop=.5);A.put(BLK,[[P(add(T(u,v),(.2,-.3)),r*.36)]*2],rad=.4,drop=0)
    A.tint(MOSS,.5,[[P(T(-20,40),3),P(T(-17,20),2.4),P(T(-20,-6),3)]],blur=1.6)
    # 頭
    q=math.radians(p['hd']+p['lean']*.4);o=T(9,60);R_=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q));j=p['jaw']
    S([[P(T(4,50),9),P(R_(-2,2),8)]],rad=5,sh=.8);C([[P(T(-12,53),4.6),P(T(-6,58),4.4),P(T(1,56),3)]],sh=1.1,rad=3)
    S([[P(R_(-2,-2),9),P(R_(3,-1),8.4)]],rad=6,sh=1.05);S([[P(R_(1,8+j*4),5),P(R_(7,8.6+j*5),3.8)]],rad=3,sh=.9);A.put(BLK,polys=[[R_(3,4),R_(11.6,3.4),R_(11,7+j*6),R_(4,7.6+j*5)]],rad=1,drop=0);A.tint(GR,gl*min(1,.3+j),[[P(R_(7,5.6+j*2),1.2+j)]*2],blur=1)
    for x in(5,7.4,9.8): A.put(HAND,[[P(R_(x,3.8),.8),P(R_(x,5.8),.5)]],rad=.5,shade=1.1,drop=0)
    S([[P(R_(8,-3),2),P(R_(12.4,.6),2.2),P(R_(10.6,2),1.6)]],rad=1.8,sh=1.1);S([[P(R_(1,-5),2),P(R_(6,-5.4),2),P(R_(10,-4.4),1.3)]],rad=1.4,sh=.95)
    A.put(BLK,[[P(R_(6.4,-2),2.5),P(R_(8,-1.8),1.7)]],rad=1,drop=0);A.tint(GR,1,[[P(R_(7,-2),1.5)]*2],blur=.6);A.tint(GRW,1,[[P(R_(7.2,-2),.7)]*2],blur=.2);A.tint(SKD,.9,[[P(R_(-1,-6),.7),P(R_(2,1),.9),P(R_(-1,6),.5)]],blur=.3)
    # 手のひげ
    for i,(x,y,an,l,s_) in enumerate(((-3,6,112,15,.8),(1,9,100,19,.9),(9,9,78,15,.95),(5,10,92,22,1.05),(-6,2,128,12,.75))):
        an=an+p['lean']*.3+math.sin(tt+i*1.4)*5+f*1.2;w0=R_(x,y+j*4.4);w1=X(w0,an,l*.62);Hn=lambda t,**k:A.put(HAND,t,shade=s_,**dict(dict(rad=1.2,blot=.6,blotc=HANDD,grit=.1,drop=.5),**k));Hn([[P(w0,2.2),P(mid(w0,w1,.6),1.8),P(w1,1.5)]]);Hn([[P(w1,2.3),P(X(w1,an,3.4),2.4)]])
        for z in range(4): v=X(X(w1,an,4),an+90,(z-1.5)*1.5);an2=an+(1.5-z)*-9+math.sin(tt*1.5+z+i)*9;Hn([[P(v,.95),P(X(v,an2,3),.85),P(X(X(v,an2,3),an2+16,2.8),.5)]],rad=.8,drop=.25)
        v=X(w1,an-70,2);Hn([[P(v,.9),P(X(v,an-34,4),.6)]],rad=.8,drop=.2)
    # 帽子：船のへさきのような つば、ろうそく
    A.put(HAT,polys=[[R_(-18,-6),R_(-19,-13),R_(-11,-13.6),R_(-8,-21),R_(5,-22.4),R_(9,-15),R_(20,-15),R_(17,-7.6),R_(7,-9.4),R_(-7,-8)]],rad=4,blot=.6,blotc=HATD,grit=.16,drop=.6);Tr([[P(R_(-18,-6.4),1.1),P(R_(-7,-9),1.1),P(R_(7,-10.4),1.1),P(R_(17,-8.6),1.1)]]);A.put(HAND,[[P(R_(1,-15.6),2.6)]*2,[P(R_(1,-13.6),1.7)]*2],rad=1.6,drop=.3)
    for x in(0,2.2): A.put(BLK,[[P(R_(x,-15.8),.7)]*2],rad=.4,drop=0)
    for i,(x,y,l) in enumerate(((-13,-13,6),(-2,-22,8),(5,-22,5),(14,-15,6))): z=R_(x,y);t2=add(z,(0,-l));A.put(WAX,[[P(z,1.9),P(t2,1.5)],[P(add(z,(1.4,0)),.8),P(add(z,(1.6,3.4)),.6)]],rad=1.2,drop=.35);flame(A,t2,(8 if two else 5)+math.sin(tt+i),tt+i,1.1 if two else .8)
    # 手前のうで：錨
    e,b,h,sh=sleeve(s2,p['ca'],p['ce'],False);g=p['aa']+b
    if p['anc']: anchor(A,h,g)
    S([[P(mid(e,h,.4),4.6),P(h,4)]]);C([[P(e,7.2),P(mid(e,h,.5),7.8)]],sh=1.05);z=mid(e,h,.5);Tr([[P(X(z,b+90,7.4),1.5),P(X(z,b-90,7.4),1.5)]]);S([[P(h,4.6),P(X(h,b,3),4.2)]],rad=3,sh=1.05);chain(A,[X(e,b+90,7),X(mid(e,h,.8),b-90,5.6),X(h,g,-7)] if p['anc'] else [X(e,b+90,7),X(mid(e,h,.8),b-90,5.6),X(h,b,5)])
    for i in range(3): S([[P(X(X(h,b,4),b+90,-3+i*2.6),1.5),P(X(X(h,b,6.4),b+90,-2.4+i*2.6),1.2)]],rad=1,sh=1.1,drop=.3)
    C([[P(add(s2,(-2,-1)),10),P(add(s2,(3,2)),9)]],sh=1.12,rad=6);Tr([[P(add(s2,(-9,3)),2),P(add(s2,(0,6)),2.2),P(add(s2,(9,5)),2)]],r=1.6)
    for i in range(6): z=add(s2,(-9+i*3.6,5+abs(2.5-i)*-.6+2));Tr([[P(z,1),P(add(z,(-f*.2,5)),.7)]],r=.8,sh=.95)
    im=A.finish((.95,1.02,1.03),lift=.42)
    if p['alpha']<1: im=im.copy();im[...,3]=(im[...,3]*p['alpha']).astype('uint8')
    im=Image.fromarray(im,'RGBA')
    if p['fog']:
        rs=np.random.RandomState(int(p['fog']*50));k=p['fog'];yy,xx=np.mgrid[0:H*HD,0:W*HD].astype('f')/HD;d=np.zeros((H*HD,W*HD),'f')
        for i in range(int(30*k)): u=rs.rand()*2-1;v=rs.rand();r=8+rs.rand()*14*k;d+=np.exp(-(((xx-(CX+p['x']+u*(20+22*k)*(1-.4*v)))/(r*1.7))**2+((yy-(G-7-v*92*min(1,1.35-k*.35)))/r)**2)*1.6)*.55
        lv=np.floor(np.clip(d,0,1)*4)/4;lv[(int(G)+1)*HD:]=0;g=np.zeros((H*HD,W*HD,4),'uint8');g[...,0]=160;g[...,1]=216;g[...,2]=200;g[...,3]=(lv*180).astype('uint8');im=Image.alpha_composite(im,Image.fromarray(g,'RGBA'))
    return im
idle=[Q(h=44-[0,.7,1.4,.7][i],t=i*1.57,ca=126+[0,1,3,1][i],ce=-10,aa=-4,jaw=.2+.06*i,glow=.5+.1*i,wh=0) for i in range(4)];walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=2+math.cos(t)*19,nfy=max(0,math.sin(t))*8,ffx=2-math.cos(t)*19,ffy=max(0,-math.sin(t))*8,h=43+abs(math.sin(t))*2,lean=10+math.sin(t)*2,ca=126+math.sin(t)*7,ce=-10,aa=-4-math.sin(t)*4,fl=4+math.sin(t)*2,t=t))
a0=Q(lean=-10,h=41,ca=158,ce=-26,aa=-12,x=-6,nfx=-24,ffx=20,jaw=.8,fa=20,hd=-6);a1=Q(lean=20,h=36,ca=34,ce=22,aa=-14,x=14,nfx=-34,ffx=30,fl=9,jaw=1,fa=70,t=1);a2=Q(lean=14,h=38,ca=-24,ce=30,aa=-20,x=15,nfx=-32,ffx=28,fl=7,jaw=.9,fa=80,t=2);sweep=[Q(ca=110,ce=4),a0,a0,a0,a0,dict(a0,ca=120,x=0),a1,a2,a2,Q(x=8,ca=20)]
m0=Q(lean=-14,h=45,ca=-104,ce=30,aa=20,x=-6,nfx=-18,ffx=20,jaw=1.1,hd=-14,fa=0);m1=Q(lean=30,h=33,ca=44,ce=4,aa=8,x=14,nfx=-36,ffx=30,fl=10,jaw=1,hd=8,fa=90,t=2);smash=[Q(ca=20,ce=30),dict(m0,ca=-60),m0,m0,m0,m0,m1,m1,m1];stuck=[dict(m1,t=i*1.5,lean=30-[0,6,2,7][i],x=14-[0,3,1,4][i],hd=[8,-4,4,-6][i],h=33+[0,2,0,2][i],ca=44+[0,6,2,7][i]) for i in range(4)]
t0=Q(lean=-14,h=40,ca=170,ce=-30,aa=-30,x=-6,nfx=-26,ffx=22,jaw=.9,fa=10,hd=-6);t1=Q(lean=24,h=37,ca=14,ce=10,anc=0,x=12,nfx=-34,ffx=28,fl=8,jaw=1.1,fa=70,t=1);throw=[t0,dict(t0,ca=182,t=1),dict(t0,ca=190,t=2),t1,dict(t1,t=2),dict(t1,t=3)];reel=[Q(anc=0,lean=[-6,-16][i%2],h=[39,37][i%2],ca=[30,70][i%2],ce=[30,60][i%2],x=[4,-4][i%2],nfx=-26,ffx=26,jaw=.8,hd=-6,fa=[50,30][i%2],t=i) for i in range(4)]
c0=Q(lean=6,h=41,fa=6,fe=6,ca=128,ce=-8,aa=-6,nfx=-24,ffx=22,jaw=.5);cannon=[c0,dict(c0,fa=0,fe=10,t=1,glow=1),dict(c0,fa=-6,fe=10,t=2,glow=1.4),dict(c0,lean=-10,fa=-16,fe=12,bang=1,x=-8,jaw=1,t=3),dict(c0,lean=-6,fa=-10,fe=10,bang=.4,x=-6,t=4),dict(c0,lean=0,fa=-2,fe=10,x=-2,t=5)]
call=[Q(lean=-8,h=45,ca=-70+[0,6,-4,3][i],ce=14,aa=0,jaw=1.2+.1*(i%2),hd=-22,fa=-40+[0,-5,3,-2][i],fe=0,t=i*1.6,glow=1.4,x=-2) for i in range(4)]
mist=[Q(fog=.5,alpha=.8),Q(fog=.9,alpha=.4,h=40),Q(fog=1,alpha=0.)];form=[Q(fog=1,alpha=0.),dict(a0,fog=.9,alpha=.45),dict(a0,fog=.45,alpha=.9)]
roar=[Q(lean=-10,h=46,ca=130,ce=-20,aa=-10,jaw=1.5+.2*(i%2),hd=-24,fa=10,fe=-20,t=i*2,glow=1.5,fl=-4,x=-3) for i in range(4)]
stagger=[Q(lean=30,h=26,ca=60,ce=30,aa=-18,nfx=-30,ffx=22,hd=20+[0,3,5,3][i],jaw=.6,fa=80,fe=10,glow=.25,t=i) for i in range(4)]
death=[Q(lean=-16,h=42,hd=-26,jaw=1.6,ca=140,ce=-20,fa=0,glow=1.2),Q(lean=20,h=30,hd=10,jaw=1.2,ca=60,ce=30,aa=-18,nfx=-30,ffx=22,fa=80),Q(lean=38,h=22,hd=26,jaw=.8,ca=50,ce=30,aa=-16,nfx=-34,ffx=14,fa=90,glow=.4,fog=.3),Q(lean=64,h=16,hd=30,jaw=.6,ca=40,ce=30,aa=-8,nfx=-42,ffx=-8,fa=80,glow=.2,fog=.6,alpha=.85,x=-10),Q(lean=80,h=13,hd=24,jaw=.5,ca=20,ce=20,aa=-2,nfx=-44,ffx=-22,fa=70,glow=0,fog=.8,alpha=.6,x=-14),Q(lean=82,h=12,hd=24,jaw=.5,ca=20,ce=20,aa=-2,nfx=-44,ffx=-22,fa=70,glow=0,fog=1,alpha=.25,x=-14)]
B_=dict(idle=(5,1,idle),walk=(8,1,walk),sweep=(11,0,sweep),smash=(10,0,smash),stuck=(7,1,stuck),throw=(7,0,throw),reel=(8,1,reel),cannon=(7,0,cannon),call=(8,1,call),mist=(9,0,mist),form=(9,0,form),stagger=(4,1,stagger))
two=lambda ps:[dict(p,two=1,wh=i*13+(p['t']*3 if len(ps)<2 else 0)) for i,p in enumerate(ps)]
ANIMS=dict({k:v for k,v in B_.items()},roar=(9,1,roar),death=(6,0,two(death)),**{k+'_2':(f*(1.15 if k in('walk',) else 1),l,two(ps)) for k,(f,l,ps) in B_.items()},roar_2=(9,1,two(roar)))
def anc_img():
    A=Parts(84,84);anchor(A,(12,42),0);return Image.fromarray(A.finish((.95,1.02,1.03),lift=.42),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool(4) as po: I=po.map(fig,J)
    it=iter(I);sheet(R,'anchor_captain',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=11);anc_img().save(os.path.join(R,'assets/sprites/captain_anchor.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],a0,a1,m0,m1,t0,t1,reel[1],cannon[3],call[0],two(roar)[1],stagger[0],two(idle)[2],death[3],mist[1]]
        with Pool(4) as po: I=po.map(fig,T)
        o=Image.new('RGB',(W*4*2//2*1,H*4),(38,40,52))
        o=Image.new('RGB',(W*4,H*4),(38,40,52))
        for i,m in enumerate(I): m=preview(m,1);o.paste(m,(i%4*W,i//4*H),m)
        o.resize((W*4*3//2,H*4*3//2),0).save(sys.argv[1])
    else: save()
