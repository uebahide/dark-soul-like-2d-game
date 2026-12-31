"""小屋を着た大魔女（boss_w3_witch 森の大魔女）。かまどのある小屋を スカートのように着て、大きな鳥の足で歩く魔女。
顔は うろのある木の皮の面で、中に火がともっている。窓には 食べられる前の人たち。第2形態では 小屋に火がつく。動きは scripts/enemies/hut_witch.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=304,250,236,136
K0=.78;WW,HH,GG=238,196,184     # 画面に顔まで入るように、全体を小さくして描く
class Small(Parts):
    def _s(s,L,n): return None if L is None else [[tuple(v*K0 for v in q) for q in t] for t in L]
    def put(s,c,tubes=(),polys=(),**k): k['rad']=k.get('rad',3)*K0;return Parts.put(s,c,tubes=s._s(tubes,3),polys=s._s(polys,2),**k)
    def tint(s,c,kk,tubes=(),polys=(),**k): return Parts.tint(s,c,kk,tubes=s._s(tubes,3),polys=s._s(polys,2),**k)
WD=(136,98,62);WDD=(46,32,30);WDL=(182,140,88);TC=(150,122,66);TCD=(52,40,32);IR=(96,98,112);IRD=(26,28,40);LG=(196,150,84);LGD=(82,50,42);CLW=(60,50,54);SK=(176,160,132);SKD=(78,60,66);BK=(120,88,60);BKD=(38,28,28);HR=(196,192,182);HRD=(92,90,98);FE=(44,42,58);FED=(14,14,24);FEL=(92,92,120);BLK=(6,6,12);F0=(255,240,170);F1=(255,160,50);F2=(220,66,24);RD=(168,34,42);ST=(186,160,96);STD=(84,58,40);BO=(222,210,178)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=58,lean=0.,t=0.,ff=(22,0),bf=(-20,0),door=0.,rh=(46,20),lh=(-34,26),tool='ladle',ra=60.,hd=0.,j=.2,fire=0,fade=0.,tor=0.,sag=0.)
def Q(**k): d=dict(D);d.update(k);return d
def flame(A,q,s,t,sh=1.3):
    for c,k in((F2,1.),(F1,.68),(F0,.36)): A.put(c,[[P((q[0],q[1]),4.4*s*k),P((q[0]+1.5*math.sin(t*2+q[0]),q[1]-7*s*k),3.4*s*k),P((q[0]+3*math.sin(t*2+q[0]+1),q[1]-15*s*k),.5)]],rad=2.4*s*k,shade=sh,drop=0)
def fig(p):
    A=Small(WW,HH);t=p['t'];w=math.sin(t);o=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));fi=p['fire'];dr=p['door']
    # 鳥の足
    def leg(hx,f,sh):
        s=R(hx,2);e=(CX+p['x']+f[0],G-3-f[1]);d=math.dist(s,e);k=mid(s,e,.45);k=(k[0]-max(4,(72-d)*.62)-4,k[1]);A.put(FE,[[P(s,11),P(mid(s,k,.6),7.6),P(k,5)]],rad=6,shade=sh,blot=.5,blotc=FED,grit=.3,lines=.5,ang=70,drop=.5)
        A.put(LG,[[P(k,5),P(mid(k,e,.5),4),P(e,4.4)]],rad=3.2,shade=sh,blot=.5,blotc=LGD,grit=.2,drop=.5)
        for z in range(5): q=mid(k,e,.12+z*.18);A.tint(LGD,.75,[[P((q[0]-4,q[1]-1),.7),P((q[0]+4,q[1]+1),.7)]],blur=.4)
        up=min(1,f[1]/16)
        for an,l in((14,20),(-8,17),(172,12)):
            an+=50*up;m=X(e,an-14,l*.55);n=X(e,an+8,l);A.put(LG,[[P(e,3.8),P(m,3.4),P(n,2.2)]],rad=2.2,shade=sh,blot=.45,blotc=LGD,drop=.45);A.put(CLW,[[P(n,2.2),P(X(n,an+34,8),.5)]],rad=1.2,shade=sh*1.2,drop=.3)
    leg(-6,p['bf'],.62)
    # 小屋のうしろの えんとつ
    A.put((112,104,104),polys=[[R(-34,-60),R(-22,-64),R(-22,-96),R(-34,-94)]],rad=3,shade=.7,blot=.5,blotc=(40,36,44),grit=.3,drop=.4)
    if fi: flame(A,R(-28,-97),1.1,t)
    # うしろの うで
    sh0=R(-8+p['tor']*.3,-92);hL=(sh0[0]+p['lh'][0],sh0[1]+p['lh'][1])
    def arm(s,h,sh,bend=1):
        e=(mid(s,h,.5)[0]-6*bend,mid(s,h,.5)[1]+12);A.put(SK,[[P(s,4.6),P(e,3.8),P(h,2.9)]],rad=2.8,shade=sh,blot=.55,blotc=SKD,grit=.2,drop=.5)
        A.put(FE,polys=[[add(s,(-6,-6)),add(s,(6,-5)),add(e,(6,-3)),add(mid(e,h,.3),(2,9+2*w)),add(e,(-4,16-2*w)),add(e,(-9,4)),add(s,(-9,7))]],rad=3.4,shade=sh,blot=.5,blotc=FED,grit=.3,lines=.5,ang=80,drop=.5)
        for z in range(4): u=X(h,10+z*30,6);A.put(BK,[[P(h,2.1),P(u,1.6),P(X(u,30+z*24,7),.5)]],rad=1.2,shade=sh,blot=.4,blotc=BKD,drop=.35)
    if p['tool']!='doll': arm(sh0,hL,.68)
    # 小屋。かべ・窓・屋根
    s=p['sag'];wl=[R(-37,0),R(36,0),R(33,-46+s),R(-35,-46+s)];A.put(WD,polys=[wl],rad=7,blot=.55,blotc=WDD,grit=.3,lines=.6,ang=2,drop=.6)
    for z in range(1,5): A.tint(WDD,.8,[[P(R(-37,-z*9.4),.8),P(R(35,-z*9.4),.8)]],blur=.4)
    for x in(-34,-4): A.put(WDL,[[P(R(x,1),3),P(R(x+.6,-45+s),2.8)]],rad=1.8,blot=.5,blotc=WDD,grit=.3,drop=.5)
    A.put(WDD,[[P(R(-40,1),3.4),P(R(38,1),3.4)]],rad=2,blot=.4,blotc=BLK,drop=.5)
    for z in range(6): q=R(-30+z*12,3);A.put(HR if z%2 else BO,[[P(q,1.3),P((q[0]+2*math.sin(t+z),q[1]+9+(z*5)%7),.9)]],rad=.8,shade=.8,drop=.3)   # ゆか下に ほねと かみの毛
    wi=[R(-27,-15),R(-11,-15),R(-11,-35+s),R(-27,-35+s)];A.put((255,190,90) if not fi else (255,130,50),polys=[wi],rad=1.4,shade=1.15,drop=0)
    for x,y in((-22,-22),(-15,-19)): q=R(x+w*.6,y);A.put(BLK,[[P(q,3.2),P(add(q,(0,7)),4)]],rad=1,drop=0);A.put(BLK,[[P(add(q,(-3,6)),1.2),P(R(x-3,-30+s),1)]],rad=.6,drop=0)
    for x in(-19,): A.put(WDD,[[P(R(x,-14),1.1),P(R(x,-36+s),1.1)]],rad=.7,drop=0)
    A.put(WDD,[[P(R(-28,-25+s*.5),1.1),P(R(-10,-25+s*.5),1.1)]],rad=.7,drop=0)
    # かまど（前に つきだした 鉄の口）
    A.put(IR,[[P(R(24,-17),17),P(R(40,-17),17)]],rad=8,blot=.55,blotc=IRD,grit=.32,drop=.6)
    m=R(52,-17);me=lambda k,ff=0:[(m[0]+(math.cos(math.radians(z))*9*k+ff)*math.cos(a)-math.sin(math.radians(z))*17.5*k*math.sin(a),m[1]+(math.cos(math.radians(z))*9*k+ff)*math.sin(a)+math.sin(math.radians(z))*17.5*k*math.cos(a)) for z in range(0,360,15)]
    A.put(IR,polys=[me(1.16)],rad=2.4,shade=1.1,blot=.5,blotc=IRD,grit=.3,drop=.4)
    if dr>.1:
        A.put((120,24,14),polys=[me(.92)],rad=1,shade=1.2,drop=0);A.put(F1,polys=[me(.66,1)],rad=1,shade=1.25,drop=0);A.put(F0,polys=[me(.36,2)],rad=1,shade=1.3,drop=0)
        for z in range(3): q=(m[0]-3+z*2.6,m[1]+11);A.put(BLK,[[P(q,1.4),P((q[0]+1.6*math.sin(t+z*2),q[1]-12-z),.9)]],rad=.6,drop=0)
        for z in range(7): an=z*51+12;q=(m[0]+math.cos(math.radians(an))*8.6,m[1]+math.sin(math.radians(an))*16.4);A.put(BO,[[P(q,1.9),P(mid(q,m,.42),.5)]],rad=1,blot=.4,blotc=(140,110,70),drop=.3)
        c0=(m[0]-1,m[1]-19);an=-80*dr+10;e=X(c0,90+an*-1*0-150*dr,25);A.put(IR,[[P(c0,2.4),P(mid(c0,e,.5),5.4),P(e,4)]],rad=3,blot=.5,blotc=IRD,grit=.3,drop=.5)
    else:
        A.put(IR,polys=[me(.94,1)],rad=3,shade=.9,blot=.6,blotc=IRD,grit=.35,drop=.4)
        for z in(-7,0,7): A.put(F1,[[P((m[0]-2,m[1]+z),1.3),P((m[0]+4,m[1]+z),1.3)]],rad=.6,shade=1.3,drop=0)
    # かやぶき屋根
    rf=[R(-47,-37+s),R(-30,-62+s),R(-13,-74+s),R(14,-74+s),R(30,-62+s),R(47,-36+s),R(36,-40+s),R(24,-35+s),R(8,-40+s),R(-8,-35+s),R(-22,-41+s),R(-36,-35+s)];A.put(TC if not fi else (112,72,44),polys=[rf],rad=9,blot=.55,blotc=TCD,grit=.34,lines=.8,ang=70,drop=.6)
    for z in range(11): q=R(-43+z*8.6,-39+s-(3 if z%2 else 0));A.put(TC if not fi else (96,60,40),[[P(add(q,(0,-6)),2.2),P(add(q,(w*.8,5+(z*3)%4)),.6)]],rad=1.3,shade=.9,blot=.5,blotc=TCD,drop=.4)
    for x,y in((-29,-55),(24,-58)): q=R(x,y+s);A.put(BO,[[P(q,4),P(add(q,(1,3)),3)]],rad=2.4,blot=.4,blotc=(120,96,70),drop=.5);A.put(BLK,[[P(add(q,(2.2,.4)),1.1)]*2,[P(add(q,(-1.4,.4)),1.1)]*2],rad=.4,drop=0)
    # 上半身
    tb=p['tor'];U=lambda x,y:R(x+tb*(-(y+70)/60.),y+s*.6)
    A.put(FE,polys=[[U(-15,-70),U(16,-70),U(12,-92),U(9,-104),U(-10,-103),U(-15,-90)]],rad=7,blot=.5,blotc=FED,grit=.3,lines=.5,ang=80,drop=.6)
    for z in range(9): q=U(-14+z*3.6,-73+(z%3)*2);A.put(FEL if z%3==0 else FE,[[P(add(q,(0,-7)),2.8),P(add(q,(w*.6,5)),.8)]],rad=1.6,shade=.85+.1*(z%3),blot=.4,blotc=FED,drop=.45)
    for z in range(6): q=U(-9+z*4,-88+abs(z-2.5)*-2.2);A.put(BO,[[P(q,1.9)]*2],rad=1.2,blot=.4,blotc=(130,104,76),drop=.4)
    # 首・髪・顔（木の皮の面。中に火）
    hd=U(12+p['hd']*.25,-114+abs(p['hd'])*.18);an=math.radians(p['hd']);V=lambda x,y:(hd[0]+x*math.cos(an)-y*math.sin(an),hd[1]+x*math.sin(an)+y*math.cos(an))
    A.put(SK,[[P(U(1,-100),4.6),P(V(-4,4),4)]],rad=2.8,shade=.8,blot=.5,blotc=SKD,drop=.5)
    for x,l,k in((-10,40,4.4),(-13,31,3.8),(-6,46,3.6),(3,32,2.6)): A.put(HR,[[P(V(x,-4),k),P((V(x,0)[0]-3+w,V(x,0)[1]+l*.5),k*.8),P((V(x,0)[0]-6+2*w,V(x,0)[1]+l),.6)]],rad=2.4,shade=.82,blot=.45,blotc=HRD,lines=.7,ang=86,drop=.45)
    A.put(BK,[[P(V(-1,-5),11),P(V(2,4),9.6),P(V(5,13+3*p['j']),5)]],rad=7,blot=.55,blotc=BKD,grit=.3,lines=.6,ang=80,drop=.6)
    A.put(BK,[[P(V(8,-1),3.6),P(V(17,3),2.6),P(V(22,10),1)]],rad=2,shade=1.05,blot=.5,blotc=BKD,drop=.5)
    for x,y,r in((7,-5,3.3),(-1.6,-4.4,3.1)): A.put(BLK,[[P(V(x,y),r+1)]*2],rad=.8,drop=0);A.put(F1 if not fi else (255,70,30),[[P(V(x,y+.6),r-.6)]*2],rad=.8,shade=1.3,drop=0);A.put(F0,[[P(V(x+.4,y+1),r*.38)]*2],rad=.4,shade=1.4,drop=0)
    j=p['j'];mp=[V(-3,5),V(3,3.6),V(9,6),V(8,8+6*j),V(3,10+7*j),V(-2,8+5*j)];A.put(BLK,polys=[mp],rad=.8,drop=0);A.put(F1,polys=[[mid(V(3,7+3*j),q,.6) for q in mp]],rad=.8,shade=1.25,drop=0)
    for x in(-1,2.4,5.8): A.put(BKD,[[P(V(x,4.6),1.3),P(V(x+.4,7+1.6*j),.5)]],rad=.6,drop=0)
    # からすの羽の ぼうし
    A.put(FE,[[P(V(-20,-9),2.6),P(V(-6,-14),4.6),P(V(8,-13),4.2),P(V(19,-6),1.6)]],rad=3,blot=.5,blotc=FED,grit=.3,lines=.5,ang=10,drop=.6);A.put(FE,[[P(V(-1,-16),9),P(V(-6,-28),6),P(V(-15,-37),3.4),P(V(-26,-36+2*w),.8)]],rad=5,blot=.5,blotc=FED,grit=.3,lines=.5,ang=60,drop=.5)
    for z in range(6): q=V(-12+z*4.6,-14);e=V(-19+z*6-3*w*.3,-25-(z*7)%5);A.put(FEL if z%2 else FE,[[P(q,1.4),P(mid(q,e,.6),2.4),P(e,.5)]],rad=1.3,shade=.9,blot=.4,blotc=FED,drop=.4)
    A.put(RD,[[P(V(-10,-16),1.5),P(V(0,-17.4),1.7),P(V(9,-15),1.4)]],rad=.9,drop=.3)
    leg(12,p['ff'],1.)
    # 前の うで と 道具
    s1=U(10,-94);hR=(s1[0]+p['rh'][0],s1[1]+p['rh'][1]);an=p['ra']
    if p['tool']=='ladle':
        A.put(WDL,[[P(X(hR,an+180,30),1.8),P(X(hR,an,30),2)]],rad=1.2,blot=.5,blotc=WDD,drop=.45);c0=X(hR,an,37);A.put(IR,[[P(c0,8)]*2],rad=5,blot=.5,blotc=IRD,grit=.3,drop=.5);A.put((110,190,70),[[P(add(c0,(0,-2.4)),5.4),P(add(c0,(1,-2)),5)]],rad=2,shade=1.1,drop=.1)
    elif p['tool']=='doll':   # 大きな わら人形と くぎ
        arm(sh0,add(hR,(-22,4)),.68);d0=add(hR,(-10,-2));K=lambda x,y:(d0[0]+x,d0[1]+y)
        A.put(ST,[[P(K(-13,2),3.2),P(K(13,2),3.2)],[P(K(0,-2),5.4),P(K(0,12),6)],[P(K(-2,13),4),P(K(-7,26),2.8)],[P(K(2,13),4),P(K(7,26),2.8)],[P(K(0,-10),6.4)]*2],rad=3.6,blot=.5,blotc=STD,grit=.35,lines=.5,ang=80,drop=.5);A.tint(RD,.95,[[P(K(-6,-3.6),1.3),P(K(6,-3.6),1.3)],[P(K(-5.6,9),1.3),P(K(5.6,9),1.3)]],blur=.3);A.put(BLK,[[P(K(3.4,-10),1.5)]*2,[P(K(-2,-10),1.5)]*2],rad=.5,drop=0)
        A.put(IR,[[P(K(2,3),1.4),P(K(20,-4),2)]],rad=1.1,shade=1.3,drop=.3);A.put(IR,[[P(K(19,-8),1.8),P(K(21.6,-.4),1.8)]],rad=1,shade=1.3,drop=.3)
    if p['tool']!='none': arm(s1,hR,1.)
    else: arm(s1,hR,1.)
    if fi:
        for x,y,k in((-40,-42,1.2),(-26,-62,1.3),(26,-62,1.2),(40,-42,1.1),(-6,-44,.8),(-34,-8,.8)): flame(A,R(x,y+s),k*(1+.15*math.sin(t*2+x)),t+x)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(GG+3)*HD:]=0
    if p['fade']:
        r=np.random.RandomState(3).rand(HH//4+1,WW//4+1).repeat(4*HD,0).repeat(4*HD,1)[:HH*HD,:WW*HD];im[r<p['fade']]=0
    im=Image.fromarray(im,'RGBA')
    if p['fade']:
        B=Small(WW,HH);rs=np.random.RandomState(9)
        for z in range(int(74*(1.2-abs(p['fade']-.6)))): u=rs.rand()*360;l=18+rs.rand()*(50+46*p['fade']);q=(CX+p['x']+math.cos(u)*l,min(G-6,G-96+math.sin(u)*l*1.1));v=rs.rand()*360;B.put([(150,96,44),(150,138,80),(170,70,40)][z%3],[[P(q,1),P(X(q,v,4.4),3.2),P(X(q,v,9),.6)]],rad=1.5,blot=.4,blotc=(60,34,28),drop=.2)
        im.alpha_composite(Image.fromarray(B.finish((1.,1.,1.02),lift=.42),'RGBA'))
    return im
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=58+2*S(c(i,4)),rh=(44,20+2*S(c(i,4))),hd=4*S(c(i,4)),lh=(-32,28)) for i in range(4)]
walk=[Q(t=c(i,6),h=57+3*abs(S(c(i,6))),lean=3*S(c(i,6)),ff=(20+20*C(c(i,6)),max(0,17*S(c(i,6)))),bf=(-16-20*C(c(i,6)),max(0,-17*S(c(i,6)))),rh=(42,18+4*S(c(i,6))),hd=5*S(c(i,6))) for i in range(6)]
kick=[Q(lean=-6,h=55,ff=(10,34),rh=(30,10),ra=30,j=.6,tor=-4),Q(lean=-10,h=55,ff=(2,44),rh=(26,4),ra=20,j=.8,tor=-7,t=1),Q(lean=9,h=57,ff=(92,26),rh=(38,26),ra=80,j=1.,tor=5,x=4,t=2),Q(lean=11,h=58,ff=(88,0),rh=(40,28),ra=80,j=.8,tor=6,x=6,t=3)]
oven=[Q(lean=-6,h=55,door=.5,rh=(34,-18),ra=-60,lh=(-34,-14),j=.6,hd=-8),Q(lean=7,h=52,door=1,rh=(38,-24),ra=-70,lh=(-36,-20),j=1.1,hd=6,ff=(30,0),bf=(-28,0),t=1),Q(lean=8,h=51,door=1,rh=(38,-26),ra=-72,lh=(-36,-22),j=1.2,hd=8,ff=(30,0),bf=(-28,0),t=2.4)]
curse=[Q(tool='doll',rh=(42,-6),hd=6,j=.4),Q(tool='doll',rh=(44,-12),hd=-10,j=1,t=1,tor=-4),Q(tool='doll',rh=(40,2),hd=16,j=1.2,t=2,tor=4,h=57)]
gone=[Q(fade=.25,t=1,j=1,rh=(30,-30),lh=(-34,-34),ra=-80),Q(fade=.6,t=2,j=1,rh=(30,-34),lh=(-34,-38),ra=-80),Q(fade=.9,t=3,j=1,rh=(30,-34),lh=(-34,-38),ra=-80)]
fall=[Q(h=76,ff=(30,18),bf=(-28,14),rh=(34,-32),ra=-70,lh=(-36,-34),j=1.2,hd=-6,t=1)];land=[Q(h=40,sag=5,ff=(40,0),bf=(-38,0),rh=(44,30),lh=(-40,30),ra=60,j=1,hd=12,t=2),Q(h=50,sag=2,ff=(34,0),bf=(-32,0),rh=(44,26),j=.6,hd=6,t=3)]
stag=[Q(h=34,lean=8,sag=4,door=1,ff=(42,0),bf=(-36,0),rh=(36,40),ra=100,lh=(-26,40),hd=30+4*S(c(i,3)),tor=10,j=.7+.3*S(c(i,3)),t=c(i,3)) for i in range(3)];hurt=[Q(lean=-10,hd=-22,j=1.3,rh=(34,-10),lh=(-36,0),tor=-8,ra=-20)]
death=[Q(lean=-12,hd=-26,j=1.4,rh=(34,-26),lh=(-36,-20),tor=-8,ra=-40,tool='none'),Q(h=34,lean=8,sag=6,door=1,ff=(42,0),bf=(-36,0),rh=(36,36),lh=(-30,36),hd=26,tor=10,j=1.2,tool='none',fade=.15,t=1),Q(h=18,lean=12,sag=12,door=1,ff=(48,0),bf=(-40,0),rh=(36,36),lh=(-30,36),hd=34,tor=14,j=1.2,tool='none',fade=.45,t=2),Q(h=10,lean=14,sag=16,door=1,ff=(50,0),bf=(-42,0),rh=(36,30),lh=(-30,30),hd=34,tor=14,j=1.2,tool='none',fade=.86,t=3)]
A1=dict(idle=(5,1,idle),walk=(8,1,walk),kick=(7,0,kick),oven=(5,0,oven),curse=(5,0,curse),gone=(9,0,gone),fall=(5,1,fall),land=(5,0,land),stagger=(5,1,stag),hurt=(6,0,hurt),death=(5,0,death))
def anims():
    o=dict(A1)
    for n,(f,l,ps) in A1.items():
        if n!='death': o[n+'_2']=(f,l,[dict(p,fire=1) for p in ps])
    return o
ANIMS=anims()
def small():    # かまどから出てくる 焼けた わら人形（4こま）
    fr=[]
    for i in range(4):
        A=Parts(40,44);t=c(i,4);o=(20,21+abs(2*S(t))*-1);k=3.4
        A.put((120,84,52),[[P((o[0]-9,o[1]+2*S(t)),2.6),P((o[0]+9,o[1]-2*S(t)),2.6)],[P((o[0],o[1]-3),4.4),P((o[0],o[1]+7),4.8)],[P((o[0]-2,o[1]+8),3),P((o[0]-3+6*S(t),41),2.3)],[P((o[0]+2,o[1]+8),3),P((o[0]+3-6*S(t),41),2.3)],[P((o[0]+1,o[1]-9),5.6)]*2],rad=3,blot=.6,blotc=(30,20,22),grit=.4,lines=.5,ang=80,drop=.5)
        A.put(F1,[[P((o[0]+4.4,o[1]-9.5),1.5)]*2,[P((o[0]-.6,o[1]-9.5),1.5)]*2,[P((o[0],o[1]-5.6),.9),P((o[0]+4,o[1]-5.8),.9)]],rad=.6,shade=1.4,drop=0);A.tint(F2,.8,[[P((o[0]-3,o[1]+2),1),P((o[0]+2,o[1]+8),.8)]],blur=.6)
        flame(A,(o[0]-3,o[1]-13),.7,t*1.);fr.append(Image.fromarray(A.finish((1.,1.,1.02),lift=.42),'RGBA'))
    s=blank(160,44)
    for i,f in enumerate(fr): s.paste(f,(i*40*HD,0))
    q=np.asarray(s).astype(float).copy();q[...,:3]=q[...,:3]**2/255;return Image.fromarray(q.round().astype('uint8'),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..')
    import multiprocessing as mp
    with mp.Pool() as po: J={n:(f,l,po.map_async(fig,ps)) for n,(f,l,ps) in ANIMS.items()};J={n:(f,l,r.get()) for n,(f,l,r) in J.items()}
    sheet(R,'hut_witch',J,cols=16);save_small(small(),os.path.join(R,'assets/sprites/oven_doll.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],kick[1],kick[2],oven[1],curse[1],fall[0],land[0],stag[0],hurt[0],gone[1],dict(idle[1],fire=1)]
        import multiprocessing as mp
        with mp.Pool() as po: F=po.map(fig,T)
        o=Image.new('RGB',(W*6,H*2*1),(48,52,66));o=Image.new('RGB',(int(W*1.5)*4,int(H*1.5)*3),(48,52,66))
        for i,f in enumerate(F): m=preview(f,2).resize((int(W*1.5),int(H*1.5)));o.paste(m,(i%4*int(W*1.5),i//4*int(H*1.5)),m)
        o.save(sys.argv[1])
    else: save()
