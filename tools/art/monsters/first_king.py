"""最初の王（第6ステージのボス）。姿が3つある。
なし＝玉座の王：死者の手が何本も はえた氷の玉座が、ひからびた小さな王を乗せて歩く
_2＝立ち上がった王：玉座がくだけ、おりたたまれていた長い体が立ち上がる。玉座の背もたれが大剣になる
_3＝冠の王：冠のとげが体をつきやぶって、氷のつばさになる
動きは scripts/enemies/first_king.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=380,230,214,180
ICE=(152,210,240);ICED=(56,108,168);WHT=(240,252,255);CY=(120,232,255);BLK=(4,6,14);SKIN=(134,138,146);SKIND=(52,54,78);ROBE=(94,46,74);ROBED=(28,16,42);FUR=(196,204,214);FURD=(96,108,136);GOLD=(202,162,84);GOLDD=(86,58,48);ARM=(118,124,146);ARMD=(38,42,66);BRD=(214,226,236);TOOTH=(222,218,204);DEAD=(104,118,136);DEADD=(40,48,76)
X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);P=lambda q,r:(q[0],q[1],r);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);t=math.atan2(dy,dx);an=t+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(t)*L_,o[1]+math.sin(t)*L_)
def shard(A,a,b,r,sh=1):
    an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));A.put(ICE,polys=[[X(a,an+90,r*.8),X(mid(a,b,.4),an+90,r),X(mid(a,b,.7),an+90,r*.7),b,X(mid(a,b,.6),an-90,r*.9),X(a,an-90,r*.8)]],rad=r*.8,shade=sh,blot=.5,blotc=ICED,grit=.1,drop=.4);A.tint(WHT,.8,[[P(X(mid(a,b,.1),an-90,r*.35),.3),P(X(mid(a,b,.6),an-90,r*.4),.35),P(mid(a,b,.95),.2)]],blur=.1)
def skull(A,o,r,an,sh=1):
    R=lambda x,y:X(X(o,an,x*r),an+90,y*r);A.put(BRD,[[P(R(0,-.1),r),P(R(.3,.1),r*.8)],[P(R(.3,.8),r*.5),P(R(.7,.8),r*.4)]],rad=r*.7,shade=sh,blot=.5,blotc=DEADD);A.put(BLK,[[P(R(.35,0),r*.26)]*2,[P(R(.85,0),r*.2)]*2],rad=.6,drop=0)
def head(A,c,an,j,gl,two,s=1.):
    """王の顔：ひからびた皮、くぼんだ目、凍った長いひげ、頭に くいこんだ冠"""
    q=math.radians(an);R=lambda x,y:(c[0]+s*(x*math.cos(q)-y*math.sin(q)),c[1]+s*(x*math.sin(q)+y*math.cos(q)));Sk=lambda t,sh=1:A.put(SKIN,[[(x,y,r*s) for x,y,r in l] for l in t],rad=3.4*s,shade=sh,blot=.6,blotc=SKIND,grit=.14)
    Sk([[P(R(0,-1),7),P(R(3.6,1),5.6)]],1.05);Sk([[P(R(2,6.4+j*2),2.4),P(R(6,7+j*4),1.8)]],.95);A.put(BLK,polys=[[R(1.6,4.4),R(8.6,4),R(8,6+j*4),R(2.4,6.6+j*3)]],rad=.6,drop=0)
    for x in(3,5,7): A.put(TOOTH,[[P(R(x,4.2),.55*s),P(R(x-.2,6),.35*s)]],rad=.4,drop=0)
    A.put(BLK,[[P(R(4,-1.4),2.5*s),P(R(6.6,-1),1.7*s)]],rad=.6,drop=0);A.tint(CY,1,[[P(R(5.4,-1.2),1.1*s)]*2],blur=.4);A.tint(WHT,1,[[P(R(5.6,-1.3),.5*s)]*2],blur=.15);Sk([[P(R(3,-4.4),1.7),P(R(8,-3.4),1.2)]],1.1);Sk([[P(R(8,0),1.3),P(R(9.6,2.6),1.1)]],1.05)
    A.put(BRD,polys=[[R(-1,3),R(3,7+j*3),R(8,7.6+j*4),R(8.4,14+j*3),R(5.6,24),R(3.4,17),R(1.6,30),R(-1,17),R(-3,22),R(-5,6)]],rad=2.4*s,lines=.4,ang=86+an,blot=.4,blotc=FURD);[A.put(ICE,polys=[[R(x-1.1,y),R(x+.2,y+7),R(x+1.1,y)]],rad=.8,drop=0) for x,y in((6,20),(2,26),(-2.6,18))]
    A.put(GOLD,polys=[[R(-8,-3),R(-9.4,-8),R(9,-9),R(8.4,-4),R(0,-5)]],rad=2.4,blot=.5,blotc=GOLDD,grit=.2);A.put((150,30,60),[[P(R(4,-6.6),1.5*s)]*2],rad=1,shade=1.2)
    for x,l,t in((-8.4,15,-14),(-4,22,-7),(.4,27,0),(4.6,21,7),(8.4,14,15)):
        l*=1.5 if two>2 else 1;b=R(x+t*.5,-8-l);A.put(GOLD,polys=[[R(x-2,-7.4),mid(R(x,-8),b,.5),R(x+2,-7.8)]],rad=1.2,blot=.5,blotc=GOLDD);shard(A,mid(R(x,-8),b,.3),b,2.1*s,1.05)
    if two>2: A.tint(CY,1,[[P(R(-2,-5),.8),P(R(1,-1),.7),P(R(-1,3),.6)],[P(R(1,-1),.6),P(R(5,2),.5)]],blur=.3)
# ---------- 第1の姿：歩く玉座 ----------
T1=dict(kind=1,x=0,y=0,rot=0,ph=0,lift=0,hd=6,jaw=.3,sc=-70,sr=(24,-6),reach=0,gl=.5,crk=0)
def T_(**k): d=dict(T1);d.update(k);return d
def throne(p):
    A=Parts(W,H);r=math.radians(p['rot']);o=(CX+p['x'],G-44-p['y']);K=lambda u,v:(o[0]+u*math.cos(r)-v*math.sin(r),o[1]+u*math.sin(r)+v*math.cos(r));gl=p['gl']
    def leg(i,far):
        sh=.5 if far else .95;u=-34+i*17+(7 if far else 0);t=p['ph']+i*2.3+(1.5 if far else 0);s=K(u,2);f=(s[0]+(u*.25)+math.cos(t)*10,min(G-3,G-3-max(0,math.sin(t))*9-p['lift']*(.4+.6*(i%2))));e,f=ik(s,f,24,25,-1 if i%2 else 1)
        A.put(DEAD,[[P(s,5),P(mid(s,e,.5),4.2),P(e,3.2)],[P(e,3.4),P(mid(e,f,.4),3.8),P(f,2.4)]],rad=3,shade=sh,blot=.6,blotc=DEADD,grit=.16)
        for j in range(4): a=20+(j-1)*24 if j<3 else 150;z=X(f,a,4);A.put(DEAD,[[P(f,2),P(z,1.5),P(add(X(f,a,8),(0,1)),.9)]],rad=1.2,shade=sh*1.05,blot=.5,blotc=DEADD)
    for i in range(5): leg(i,True)
    # 背もたれ：氷と しゃれこうべ
    for u,l,t in((-40,58,-20),(-33,78,-10),(-24,90,-3),(-15,74,5)): shard(A,K(u,-44),K(u+t,-44-l),8,.8)
    A.put(ICE,polys=[[K(-46,2),K(-42,-40),K(-36,-84),K(-24,-96),K(-12,-86),K(-10,-40),K(-8,2)]],rad=8,shade=.82,blot=.6,blotc=ICED,grit=.14)
    for u,v,s_ in((-31,-72,5.4),(-20,-58,4.6),(-34,-48,4.8),(-22,-34,4.4),(-36,-22,4.6)): skull(A,K(u,v),s_,p['rot']+u%20,.8)
    A.put(ICE,polys=[[K(-46,-12),K(26,-14),K(34,-4),K(32,8),K(18,13),K(-36,13),K(-48,4)]],rad=7,blot=.6,blotc=ICED,grit=.14);A.put(GOLD,[[P(K(-46,-11),1.8),P(K(28,-13),1.8)]],rad=1.4,blot=.5,blotc=GOLDD)
    for u,v,s_ in((-30,2,5),(-10,3,5.4),(12,2,5)): skull(A,K(u,v),s_,p['rot'],.95)
    for u,l in((-40,12),(-22,17),(-2,14),(16,18),(28,11)): shard(A,K(u,10),K(u,10+l),3.4,.9)
    # 王：小さく ちぢこまっている
    A.put(ROBE,polys=[[K(-12,-52),K(4,-50),K(10,-34),K(26,-20),K(26,4),K(20,14),K(16,2),K(12,16),K(8,-8),K(-14,-10)]],rad=6,lines=.22,ang=70,blot=.5,blotc=ROBED);A.put(SKIN,[[P(K(22,-4),2.4),P(K(23,8),1.8),P(K(28,10),1.4)]],rad=1.6,shade=.9,blot=.6,blotc=SKIND)
    A.put(FUR,[[P(K(-13,-49),5.4),P(K(-3,-46),6),P(K(6,-49),5)]],rad=4,lines=.4,ang=80,blot=.5,blotc=FURD)
    head(A,K(0,-60),p['hd']+p['rot'],p['jaw'],gl,1,.95)
    g=K(*p['sr']) if 0 else K(p['sr'][0],-34+p['sr'][1]);s=K(2,-42);e,g=ik(s,g,17,17,1);A.put(ROBE,[[P(s,5),P(e,4.4)]],rad=3,lines=.2,ang=60,blot=.5,blotc=ROBED);A.put(SKIN,[[P(e,2.2),P(g,1.6)]],rad=1.4,blot=.6,blotc=SKIND)
    a=p['sc'];A.put(GOLD,[[P(X(g,a,-16),1.3),P(X(g,a,26),1.4)]],rad=1.2,blot=.5,blotc=GOLDD);z=X(g,a,27)
    for t,l in((-34,10),(0,16),(34,10)): shard(A,z,X(z,a+t,l),2.6)
    A.tint(CY,min(1,gl),[[P(z,3)]*2],blur=1.4);A.put(SKIN,[[P(g,2.4)]*2],rad=1.4,blot=.5,blotc=SKIND)
    A.put(ICE,polys=[[K(8,-22),K(26,-24),K(30,-18),K(28,-6),K(10,-8)]],rad=4,blot=.6,blotc=ICED) if 0 else None
    # 前へのびる3本の長い手（なぎはらい）
    if p['reach']:
        k=p['reach']
        for i,(v,l) in enumerate(((-6,1.),(2,.86),(8,.94))):
            s=K(28,v);a=(-120+i*14 if k<0 else 6+i*9+(k-1)*30);L=40 if k<0 else 46*l;e=X(s,a-(18 if k>0 else -20),L);f=X(e,a+(16 if k>0 else -36),L*.9);f=(f[0],min(f[1],G-3));A.put(DEAD,[[P(s,5.4),P(mid(s,e,.5),4.6),P(e,3.6)],[P(e,3.8),P(mid(e,f,.4),4.2),P(f,2.6)]],rad=3,blot=.6,blotc=DEADD,grit=.16)
            an=math.degrees(math.atan2(f[1]-e[1],f[0]-e[0]))
            for j in range(4): z=X(f,an+(j-1.5)*24,7);A.put(DEAD,[[P(f,2.4),P(z,1.8),P(X(z,an+(j-1.5)*10+18,7),.8)]],rad=1.2,shade=1.05,blot=.5,blotc=DEADD)
    for i in range(5): leg(i,False)
    if p['crk']:
        c=p['crk']
        for q in((K(-40,-80),K(-30,-60),K(-36,-40),K(-20,-20),K(-26,4)),(K(-14,-78),K(-20,-50),K(-12,-30)),(K(30,-8),K(10,-2),K(-6,6),K(-24,2))): A.tint(CY,1,[[P(z,1+c*2) for z in q]],blur=.8);A.tint(WHT,1,[[P(z,.6+c*.6) for z in q]],blur=.2)
    return Image.fromarray(A.finish((.97,1.,1.04),lift=.42),'RGBA')
# ---------- 第2・第3の姿：立ち上がった王 ----------
K2=dict(kind=2,x=0,h=52,lean=12,nfx=-16,nfy=0,ffx=20,ffy=0,gx=16,gy=20,sa=-50,fa=None,hd=6,jaw=.4,fl=0,gl=.6,wing=0,wf=0,sw=1,sit=0)
def S_(**k): d=dict(K2);d.update(k);return d
def king(p):
    A=Parts(W,H);three=p['kind']==3;hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));fl=p['fl'];gl=p['gl'];an=p['sa'];g=T(p['gx'],p['gy']);s1,s2=T(9,48),T(-7,50)
    M=lambda t=(),polys=(),sh=1,**k:A.put(ARM,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.5,blotc=ARMD,grit=.16,drop=.55),**k));Go=lambda t=(),polys=(),sh=1,**k:A.put(GOLD,t,polys,shade=sh,**dict(dict(rad=1.6,blot=.5,blotc=GOLDD,grit=.2,drop=.5),**k));Sk=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=2.6,blot=.6,blotc=SKIND,grit=.16),**k))
    if three:   # 氷のつばさ：冠のとげが背中から はえている
        w=p['wf']
        for i,(t,l) in enumerate(((-168,64),(-150,86),(-134,98),(-118,88),(-104,62))): z=T(-8,46-i*2);shard(A,z,X(z,t+w*(i-1)*.5+w,l),6.4-abs(i-2)*.8,.78+.05*i)
    def leg(fx,fy,far):
        sh=.5 if far else .95;f=(hip[0]+fx,min(G-3,G-3-fy));o=(hip[0]+(5 if far else -4),hip[1]);k,f=ik(o,f,28,28,-1);Sk([[P(o,6),P(mid(o,k,.6),4.6),P(k,3.6)],[P(k,3.8),P(mid(k,f,.35),4),P(f,2.4)]],sh);M([[P(k,4.6),P(mid(k,f,.6),4.6),P(f,3.6)]],sh=sh);M([[P(add(k,(1.6,-1)),4.4)]*2],sh=sh*1.1,rad=2.6);Go([[P(add(k,(-4,4)),1),P(add(k,(5,4)),1)]],sh=sh);M(polys=[[add(f,(-6,3)),add(f,(-5,-3)),add(f,(5,-3)),add(f,(16,2)),add(f,(16,3))]],sh=sh,rad=2)
    def arm(s,h,far):
        sh=.56 if far else 1.;e,h=ik(s,h,29,29,1);Sk([[P(s,4.6),P(mid(s,e,.5),3.8),P(e,3)],[P(e,3.2),P(mid(e,h,.35),3.6),P(h,2.2)]],sh);A.put(ROBE,polys=[[add(s,(-5,-3)),add(s,(6,-2)),mid(s,e,.8,4),add(mid(s,e,.9),(-2-fl*.3,16)),mid(s,e,.6,-6)]],rad=3,shade=sh,lines=.22,ang=80,blot=.5,blotc=ROBED);M([[P(mid(e,h,.3),4.4),P(mid(e,h,.85),3.6)]],sh=sh);Go([[P(mid(e,h,.3,-3),1),P(mid(e,h,.3,3),1)]],sh=sh);Sk([[P(h,3.4),P(X(h,an,2),3)]],sh*1.05,rad=1.8);return h
    def sword(g,an,L=92,sh=1):     # 玉座の背もたれの大剣
        Go([[P(X(g,an,-14),1.6),P(X(g,an,8),1.6)]],sh=sh);z=X(g,an,10);A.put(ICE,polys=[[X(z,an+90,6),X(X(g,an,22),an+90,8),X(X(g,an,40),an+90,6),X(X(g,an,46),an+90,8.4),X(X(g,an,L-20),an+90,6),X(g,an,L),X(X(g,an,L-14),an-90,6),X(X(g,an,54),an-90,6),X(X(g,an,48),an-90,8.4),X(X(g,an,26),an-90,6.6),X(z,an-90,6)]],rad=4.6,shade=1.02*sh,blot=.6,blotc=ICED,grit=.14)
        skull(A,X(g,an,27),4.6,an+90,.95*sh);skull(A,X(g,an,43),3.6,an+90,.95*sh);Go([[P(X(z,an+90,10),2),P(z,2.8),P(X(z,an-90,10),2)]],sh=sh);A.tint(WHT,.9,[[P(X(X(g,an,24),an-90,5.6),.5),P(X(X(g,an,L-16),an-90,5),.5)]],blur=.12);A.tint(CY,min(1,gl),[[P(X(g,an,54),1.6),P(X(g,an,L-10),1)]],blur=1)
    if three and p['sw']: arm(s1,T(*(p['fa'] or (28,30))),True);sword(T(*(p['fa'] or (28,30))),p.get('sb',-70),70,.8)
    else: arm(s1,T(*p['fa']) if p['fa'] else X(g,an,8 if p['sw'] else 6),True)
    A.put(ROBE,polys=[[T(-12,46),T(-2,48),T(-8,10),add(T(-14,-20),(-fl,0)),add(T(-20,-46),(-fl*2,0)),add(T(-25,-36),(-fl*2.2,0)),add(T(-31,-50),(-fl*2.8,0)),add(T(-30,-20),(-fl*2,0)),T(-20,14)]],rad=6,lines=.26,ang=80,blot=.5,blotc=ROBED,shade=.62)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    Sk([[P(T(0,0),8),P(T(0,12),7),P(T(2,28),11),P(T(1,44),10)]],rad=7)
    for v in(20,25,30,35,40): A.tint(SKIND,.85,[[P(T(0,v+1),.7),P(T(7,v),.8),P(T(12,v+2),.6)]],blur=.25)
    # 腰布と、前のたれ
    A.put(ROBE,polys=[[T(-11,10),T(11,9),add(T(14,-12),(-fl*.4,0)),add(T(11,-34),(-fl,0)),add(T(6,-22),(-fl*.8,0)),add(T(2,-40),(-fl*1.2,0)),add(T(-4,-24),(-fl,0)),add(T(-10,-36),(-fl*1.6,0)),T(-13,-8)]],rad=5,lines=.26,ang=86,blot=.5,blotc=ROBED);Go([[P(T(-11,9),2),P(T(0,7),2.4),P(T(12,8),2)]]);skull(A,T(5,7),4,p['lean'])
    c=T(8,30);A.tint(CY,min(1,gl*(1. if three else .55)),[[P(c,5 if three else 3)]*2],blur=2)
    if three:
        for q in((c,T(2,36),T(6,43)),(c,T(12,22),T(6,14)),(c,T(0,26),T(-7,20))): A.tint(CY,1,[[P(z,1.5) for z in q]],blur=.6);A.tint(WHT,1,[[P(z,.6) for z in q]],blur=.2)
        for t,l in((-30,17),(10,20),(56,15)): shard(A,c,X(c,t+p['lean'],l),3)
    A.put(FUR,[[P(T(-14,47),7),P(T(-4,51),8),P(T(8,51),7.4),P(T(14,46),6)]],rad=5,lines=.4,ang=80,blot=.5,blotc=FURD)
    n=T(8,54);hc=add(n,(5+math.sin(a)*6,-7));Sk([[P(T(4,49),5),P(hc,4.6)]],.7);head(A,hc,p['hd'],p['jaw'],gl,p['kind'],1.12)
    if p['sw']: sword(g,an)
    arm(s2,g,False);M([[P(add(s2,(-3,0)),8),P(add(s2,(3,3)),7)]],rad=4.6,sh=1.05);Go([[P(add(s2,(-9,5)),1.1),P(add(s2,(0,9)),1.2),P(add(s2,(9,6)),1.1)]])
    for u,l,t in((-5,16,-124),(0,20,-102),(5,13,-80)): z=add(s2,(u,-6));shard(A,z,X(z,t,l),2.8)
    im=A.finish((.98,1.,1.04),lift=.42);im[(G+2)*HD:]=0;return Image.fromarray(im,'RGBA')
def fig(p): return throne(p) if p['kind']==1 else king(p)
pi2=2*math.pi
idle=[T_(ph=0,y=[0,.8,1.4,.8][i],hd=6+[0,3,5,3][i],gl=.4+.15*(i%3)) for i in range(4)];walk=[T_(ph=i/8*pi2,y=abs(math.sin(i/8*pi2*2))*2,rot=math.sin(i/8*pi2)*2,hd=6+math.sin(i/8*pi2)*5) for i in range(8)]
w0=T_(rot=-10,x=-8,reach=-1,jaw=1,hd=-6,gl=1);w1=T_(rot=7,x=12,reach=1.,jaw=1.2,hd=12);swipe=[T_(rot=-4,reach=-1),w0,w0,w0,w1,dict(w1,reach=1.5),dict(w1,reach=1.9),T_(rot=2)]
u0=T_(rot=-24,x=-12,y=26,lift=30,jaw=1.2,hd=-14,sc=-100,sr=(20,-24),gl=1);u1=T_(rot=6,x=6,y=-10,jaw=1,hd=20);stomp=[T_(rot=-10,y=8,lift=8),u0,u0,u0,dict(u0,y=30),u1,u1,dict(u1,y=-6),T_()]
cast=[T_(sc=-90,sr=(18,-26),hd=-10,jaw=.8,gl=.8),T_(sc=-94,sr=(14,-34),hd=-18,jaw=1.2,gl=1.3),T_(sc=-92,sr=(14,-35),hd=-20,jaw=1.3,gl=1.5),T_(sc=-20,sr=(34,-6),hd=6,jaw=1.3,rot=4,gl=1.4),T_(sc=-14,sr=(35,-4),hd=8,jaw=1.1,rot=4,gl=.8)]
stag=[T_(rot=15,x=8,y=-9,ph=i*.3,hd=36,jaw=1,sc=40,sr=(26,10),gl=.2) for i in(0,1)];roar=[T_(rot=-3,sc=-92,sr=(16,-32),hd=-22,jaw=1.2+.3*(i%2),gl=1.3) for i in range(4)]
rise=[T_(crk=.4,hd=20,gl=1),T_(crk=.8,hd=24,x=2,gl=1.4),T_(crk=1.2,hd=-20,jaw=1.4,x=-2,gl=1.6),S_(h=26,lean=34,nfx=-26,ffx=24,hd=20,gx=16,gy=4,sa=70,jaw=.8),S_(h=40,lean=20,nfx=-20,ffx=22,hd=6,gx=16,gy=14,sa=-10,jaw=1),S_(lean=-10,h=54,hd=-28,jaw=1.6,gx=10,gy=62,sa=-80,gl=1.2),S_(lean=-12,h=55,hd=-32,jaw=1.8,gx=10,gy=64,sa=-84,gl=1.4)]
def st(k):
    Q=lambda **d:S_(**dict(dict(kind=k),**d));E=(lambda f,b:dict(fa=f,sb=b)) if k==3 else (lambda f,b:{})
    idl=[Q(h=52-[0,.8,1.4,.8][i],hd=6+[0,2,4,2][i],sa=-50+[0,1,2,1][i],fl=[0,1,2,1][i],gl=.6+.15*(i%2),wf=[0,3,6,3][i],**E((28,30+i%2),-66)) for i in range(4)]
    n=8 if k==2 else 6;wk=[Q(nfx=2+math.cos(i/n*pi2)*24,nfy=max(0,math.sin(i/n*pi2))*9,ffx=2-math.cos(i/n*pi2)*24,ffy=max(0,-math.sin(i/n*pi2))*9,h=50+abs(math.sin(i/n*pi2))*3,lean=20+math.sin(i/n*pi2)*2,sa=150+math.sin(i/n*pi2)*4,gx=-10,gy=16,fl=5+math.sin(i/n*pi2)*2,wf=i%3*4,**E((26,26),130)) for i in range(n)]
    a0=Q(lean=-12,h=52,gx=-8,gy=64,sa=-140,jaw=1,hd=-8,x=-6,**E((20,40),-100));a1=Q(lean=34,h=40,gx=34,gy=20,sa=26,nfx=-34,ffx=34,x=14,jaw=1.2,fl=8,**E((30,8),60));a2=Q(lean=22,h=42,gx=-14,gy=12,sa=165,nfx=-30,ffx=32,x=16,jaw=.9,**E((34,44),-120));a3=Q(lean=8,h=46,gx=34,gy=42,sa=-24,nfx=-28,ffx=32,x=22,jaw=1.3,fl=9,**E((40,10),20))
    sl=[Q(gx=6,gy=40,sa=-100),a0,a0,a0,a1,dict(a1,sa=34),a2,a2,a3,dict(a3,sa=-34),Q(lean=10)]
    t0=Q(lean=-8,h=46,gx=-22,gy=34,sa=-4,nfx=-26,ffx=22,x=-8,jaw=.8,**E((10,34),-10));t1=Q(lean=42,h=36,gx=36,gy=34,sa=2,nfx=-46,ffx=38,x=20,jaw=1.3,fl=12,hd=-14,**E((36,24),10));th=[Q(gx=-6,sa=-20),t0,t0,t0,dict(t0,gx=-25),t1,t1,dict(t1,gx=32),Q(lean=22,h=46)]
    l0=Q(h=34,lean=30,nfx=-22,ffx=24,gx=-6,gy=30,sa=170,hd=10);l1=Q(h=74,lean=0,nfx=-14,nfy=20,ffx=18,ffy=30,gx=0,gy=72,sa=-118,jaw=1.4,fl=-6,**E((14,66),-100));s0=Q(lean=40,h=34,gx=30,gy=8,sa=52,nfx=-36,ffx=34,x=8,jaw=1.2,**E((38,14),60));lp=[l0,l1];sm=[s0,s0,dict(s0,sa=48),Q(lean=20,h=46)]
    p0=Q(lean=-10,h=54,gx=8,gy=68,sa=86,jaw=1.2,hd=-14,**E((22,66),84));p1=Q(lean=36,h=36,gx=22,gy=36,sa=88,nfx=-28,ffx=28,jaw=1.4,hd=10,gl=1.5,**E((36,32),86));pt=[p0,p0,p0,dict(p0,h=56),p1,dict(p1,gl=1.2),p1,dict(p1,gl=1.2),dict(p1,gl=.8)]
    sg=[Q(lean=44,h=27,nfx=-34,ffx=24,gx=26,gy=22,sa=80,hd=34+i*3,jaw=1,gl=.25,**E((38,18),84)) for i in(0,1)]
    return dict(idle=(4,1,idl),walk=(8 if k==2 else 9,1,wk),slash=(10,0,sl),thrust=(10,0,th),leap=(6,0,lp),slam=(8,0,sm),plant=(10,0,pt),stagger=(3,1,sg)),Q,E
s2,Q2,E2=st(2);s3,Q3,E3=st(3)
burst=[S_(lean=40,h=30,nfx=-30,ffx=22,gx=22,gy=10,sa=60,hd=30,jaw=1,gl=1.2),S_(lean=44,h=28,nfx=-30,ffx=22,gx=22,gy=10,sa=60,hd=36,jaw=1.2,gl=2),Q3(lean=-18,h=54,hd=-40,jaw=1.9,gx=-10,gy=44,sa=150,gl=2,wf=-14,**E3((26,46),30)),Q3(lean=-16,h=56,hd=-36,jaw=1.7,gx=-12,gy=42,sa=156,gl=1.8,wf=4,**E3((28,46),24)),Q3(lean=-16,h=56,hd=-38,jaw=1.9,gx=-12,gy=42,sa=154,gl=2,wf=8,**E3((28,46),26))]
flo=[Q3(h=62,lean=-6,nfx=-8,nfy=14+i%2*2,ffx=12,ffy=20+i%2*2,gx=-6,gy=60,sa=-150,hd=-20,jaw=1.3,gl=1.6,wf=[0,8,14,8][i],fl=[0,2,4,2][i],**E3((20,62),-30)) for i in range(4)]
dash=[Q3(lean=30,h=34,nfx=-30,ffx=26,gx=-20,gy=24,sa=176,jaw=1,hd=-10,gl=1.4,wf=-10,**E3((-4,26),170)),Q3(lean=62,h=36,nfx=-46,nfy=8,ffx=20,ffy=4,gx=34,gy=40,sa=4,jaw=1.6,hd=-20,fl=16,gl=1.8,wf=-30,**E3((40,30),8))]
death=[s3['stagger'][2][0],Q3(lean=-14,h=50,hd=-40,jaw=1.9,sw=0,gx=20,gy=30,gl=2,wf=10),S_(lean=20,h=26,nfx=-30,ffx=18,ffy=0,sw=0,gx=20,gy=4,sa=60,hd=30,gl=.8),S_(lean=60,h=17,nfx=-44,ffx=-6,sw=0,gx=24,gy=16,sa=20,hd=44,gl=.4),S_(lean=84,h=11,nfx=-50,ffx=-26,sw=0,gx=20,gy=30,sa=4,hd=60,gl=0,x=-16)]
ANIMS=dict(idle=(4,1,idle),walk=(9,1,walk),swipe=(10,0,swipe),stomp=(10,0,stomp),cast=(7,0,cast),stagger=(3,1,stag),roar=(8,1,roar),rise=(5,0,rise))
for k,(f,l,v) in s2.items(): ANIMS[k+'_2']=(f,l,v)
for k,(f,l,v) in s3.items(): ANIMS[k+'_3']=(f,l,v)
ANIMS.update(burst=(6,0,burst),float=(7,1,flo),dash=(8,0,dash),death=(5,0,death))
def save():
    n=sum(len(v[2]) for v in ANIMS.values());assert n<=170,n
    with Pool() as q: sheet(os.path.join(HERE,'..','..','..'),'first_king',{n:(f,l,q.map(fig,ps)) for n,(f,l,ps) in ANIMS.items()},10)
if __name__=='__main__':
    if len(sys.argv)>1:
        a=s2['slash'][2];b=s3['slash'][2]
        L=[idle[0],w0,w1,u0,cast[3],stag[0],rise[3],rise[5],s2['idle'][2][0],a[1],a[4],a[6],a[8],s2['thrust'][2][5],s2['leap'][2][1],s2['plant'][2][4],s2['stagger'][2][0],s3['idle'][2][0],b[1],b[4],flo[1],dash[1],burst[2],death[4]]
        with Pool() as q: I=q.map(fig,L)
        o=Image.new('RGB',(W*6,H*4),(38,40,52))
        for i,m in enumerate(I): m=preview(m,1);o.paste(m,(i%6*W,i//6*H),m)
        o.save(sys.argv[1])
    else: save()
