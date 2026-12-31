"""年輪の盾の番兵（w3_guard 森の守り手）。木に のまれた大男の兵。胸は うろになっていて、前の持ち主の顔が のぞく。
切り株の盾は 年輪のまん中に目がある。盾がわれると、怒って 斧をふりまわす（名前に b がつく動き）。動きは scripts/enemies/ring_guard.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=212,164,154,84
BK=(118,90,64);BKD=(36,28,30);BKL=(168,140,98);MS=(110,134,62);MSD=(34,46,34);AR=(122,122,134);ARD=(36,36,50);RUST=(134,78,50);WD=(206,168,112);WDD=(110,72,48);IR=(150,154,168);IRD=(50,50,64);SK=(200,184,160);SKD=(90,70,80);BLK=(6,6,12);EY=(255,190,70);RD=(190,40,40);EW=(236,226,200)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# rh=斧の手（肩から） ra=斧の向き  sh=盾の場所（肩から。Noneならなし） look=盾の目のひらき
D=dict(x=0,h=44,lean=6.,t=0.,lp=None,rh=(10,22),ra=-60.,sh=(26,24),sa=0.,look=.7,j=.2,hd=0.,crk=0.,fr=(16,0),fb=(-12,0),two=0)
def Q(**k): d=dict(D);d.update(k);return d
def shield(A,o,s,look,sa,crk):
    ov=lambda k:[(o[0]+math.cos(math.radians(z))*13*s*k,o[1]+math.sin(math.radians(z))*23*s*k) for z in range(0,360,12)]
    A.put(BK,polys=[[(x-3.4,y+(1.6*math.sin(i*2.7))) for i,(x,y) in enumerate(ov(1.12))]],rad=4,blot=.55,blotc=BKD,grit=.35,drop=.6);A.put(WD,polys=[ov(1.)],rad=3,blot=.4,blotc=WDD,grit=.18,drop=.4)
    for k in(.86,.7,.55): L=ov(k);A.tint(WDD,.8,[[P(q,.7) for q in L+L[:1]]],blur=.35)
    for z in(20,95,160,250,320): A.tint(BKD,.8,[[P((o[0]+math.cos(math.radians(z))*13*s*.5,o[1]+math.sin(math.radians(z))*23*s*.5),.5),P((o[0]+math.cos(math.radians(z))*13*s,o[1]+math.sin(math.radians(z))*23*s),1.1)]],blur=.3)
    if crk:
        for z in(-70,10,130,215): m=X(o,z,9*s);A.put(BLK,[[P(o,1.6),P((m[0]+2,m[1]-2),1.5),P(X(o,z+9,21*s*(.7+.3*abs(math.sin(math.radians(z))))),.7)]],rad=.6,drop=0)
    e=8.4*look*s;A.put(BLK,[[P((o[0]+.6,o[1]-e*.7),3.6),P((o[0]+1,o[1]),5.6*min(1,look+.3)),P((o[0]+.6,o[1]+e*.7),3.6)]],rad=1,drop=0)
    if look>.2: A.put(EW,[[P((o[0]+1,o[1]-e*.42),2.6),P((o[0]+1.2,o[1]+e*.42),2.6)]],rad=1.4,shade=1.1,blot=.3,blotc=(190,90,70),drop=0);A.put(RD,[[P((o[0]+2,o[1]),2.6)]*2],rad=1,shade=1.2,drop=0);A.put(BLK,[[P((o[0]+2.6,o[1]),1.2)]*2],rad=.5,drop=0)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));mv=p['lp'] is not None
    def leg(hx,f,ph,sh):
        q=(p['lp'] or 0)+ph;f=(CX+p['x']+f[0]*(0 if mv else 1)+(hx*.6+15*math.cos(q) if mv else 0),G-3-f[1]-(max(0,8*math.sin(q)) if mv else 0));s=R(hx,-2);k=(mid(s,f,.5)[0]+5,mid(s,f,.5)[1]-1)
        A.put(BK,[[P(s,9),P(k,7.4),P(mid(k,f,.6),6)]],rad=5,shade=sh,blot=.55,blotc=BKD,grit=.32,lines=.6,ang=84,drop=.5);A.put(AR,[[P(add(k,(1,-3)),7),P(add(k,(1,4)),6)]],rad=4,shade=sh,blot=.55,blotc=RUST,grit=.3,drop=.45)
        A.put(BK,[[P(f,5.4),P(add(f,(9,1.4)),3.6)]],rad=3.4,shade=sh,blot=.55,blotc=BKD,grit=.3,drop=.4)
        for z in(-9,12,16): A.put(BK,[[P(f,2.6),P(add(f,(z,2.4)),.8)]],rad=1.3,shade=sh*.9,blot=.5,blotc=BKD,drop=.3)
    leg(-7,p['fb'],math.pi,.66)
    s2=R(-9,-40)
    def arm(s,h,sh):
        e=(mid(s,h,.5)[0]-5,mid(s,h,.5)[1]+8);A.put(BK,[[P(s,7.4),P(e,6),P(h,4.6)]],rad=4.4,shade=sh,blot=.55,blotc=BKD,grit=.32,lines=.5,ang=60,drop=.5);A.put(AR,[[P(mid(e,h,.2),6.4),P(mid(e,h,.8),5.4)]],rad=3.6,shade=sh,blot=.55,blotc=RUST,grit=.3,drop=.45)
        for z in range(4): A.put(BK,[[P(h,2.6),P(X(h,-20+z*30,6),1.4)]],rad=1.3,shade=sh*1.05,blot=.4,blotc=BKD,drop=.35)
    # 斧（両手のとき 前、片手のとき うしろ）
    hR=(s2[0]+p['rh'][0],s2[1]+p['rh'][1])
    def axe(sh):
        an=p['ra'];A.put(BKL,[[P(X(hR,an+180,16),2),P(X(hR,an,38),2.4)]],rad=1.4,shade=sh,blot=.5,blotc=BKD,grit=.3,drop=.5);c0=X(hR,an,36);U=lambda x,y:(c0[0]+x*math.cos(math.radians(an))-y*math.sin(math.radians(an)),c0[1]+x*math.sin(math.radians(an))+y*math.cos(math.radians(an)))
        A.put(IR,polys=[[U(-5,1),U(-13,14),U(-9,21),U(1,24),U(11,21),U(14,13),U(5,1)]],rad=3.6,shade=sh,blot=.55,blotc=IRD,grit=.3,drop=.5);A.tint((235,238,245),.7,[[P(U(-9,21),.8),P(U(1,24),1),P(U(11,21),.8)]],blur=.5);A.tint(RD,.55,[[P(U(-4,19),2),P(U(4,21),2)]],blur=1)
        A.put(IR,polys=[[U(-4,-1),U(-6,-9),U(0,-13),U(5,-8),U(4,-1)]],rad=2.4,shade=sh*.8,blot=.5,blotc=IRD,grit=.3,drop=.4)
    if not p['two']: axe(.86);arm(s2,hR,.72)
    # 胴（木の幹。胸に うろ）
    A.put(BK,[[P(R(0,0),13),P(R(0,-16),15),P(R(1,-32),17),P(R(1,-42),14)]],rad=11,blot=.55,blotc=BKD,grit=.34,lines=.8,ang=84+p['lean'],drop=.6);A.put(AR,polys=[[R(-15,-6),R(15,-6),R(17+w,8),R(8,4),R(2,11),R(-6,4),R(-15+w,9)]],rad=2.6,blot=.55,blotc=RUST,grit=.3,drop=.5)
    A.tint(MS,.85,[[P(R(-13,-40),5),P(R(-6,-46),4)],[P(R(-14,-20),3),P(R(-12,-12),2)]],blur=1.2)
    hl=[R(0,-36),R(9,-38),R(13,-28),R(11,-16),R(5,-11),R(-1,-18),R(-3,-28)];A.put(BKL,polys=[[mid(R(5,-25),q,1.24) for q in hl]],rad=2,blot=.5,blotc=BKD,drop=.4);A.put(BLK,polys=[hl],rad=1,drop=0)
    fc=R(6,-26+w*.6);A.put(SK,[[P(fc,4.6),P(add(fc,(0,3)),3.4)]],rad=3,shade=.7,blot=.5,blotc=SKD,drop=.3);A.put(BLK,[[P(add(fc,(-1.4,-.4)),1.2)]*2,[P(add(fc,(2.4,-.4)),1.2)]*2,[P(add(fc,(.8,3.6)),1),P(add(fc,(.8,4.6+w)),1)]],rad=.4,drop=0)
    # かたあて
    A.put(AR,[[P(R(-12,-43),8.6),P(R(-3,-49),6)]],rad=5,shade=.9,blot=.55,blotc=RUST,grit=.3,drop=.5)
    # 頭（かぶとに 木がからまる）
    hd=R(9,-54);n=math.radians(p['hd'])+a*.4;V=lambda x,y:(hd[0]+x*math.cos(n)-y*math.sin(n),hd[1]+x*math.sin(n)+y*math.cos(n))
    for z in range(6): q=V(-4+z*2,5);A.put(MS,[[P(q,2.4),P(add(q,(w*.6,8)),1.8),P(add(q,(w*1.5-1,15-abs(z-3)*2)),.5)]],rad=1.6,shade=.85,blot=.55,blotc=MSD,drop=.35)
    A.put(AR,[[P(V(-1,-2),9),P(V(1,4),7.6)]],rad=6,blot=.55,blotc=RUST,grit=.3,drop=.6);A.put(ARD,[[P(V(-9,-3),1.4),P(V(9,-1),1.4)],[P(V(4,-10),1.4),P(V(6,8),1.2)]],rad=.8,drop=.3)
    A.put(BLK,[[P(V(1,1),2),P(V(9,1.6),1.8)]],rad=.6,drop=0);A.put(EY,[[P(V(3,1.2),1.1)]*2,[P(V(7.6,1.6),1.1)]*2],rad=.5,shade=1.5,drop=0)
    for pts,r in(([(-4,-8),(-10,-18),(-7,-28)],2.4),([(-9,-16),(-18,-22),(-20,-30)],1.8),([(2,-9),(8,-18),(6,-27)],2.2),([(7,-17),(16,-22),(20,-30)],1.6)): A.put(BK,[[P(V(x,y),r*(1-.32*i)) for i,(x,y) in enumerate(pts)]],rad=1.5,blot=.5,blotc=BKD,grit=.3,drop=.45)
    leg(7,p['fr'],0,1.)
    s1=R(10,-38)
    if p['two']:
        axe(1.);arm(s2,hR,.8);arm(s1,X(hR,p['ra'],13),1.)
    elif p['sh']:
        c0=(s1[0]+p['sh'][0],s1[1]+p['sh'][1]);arm(s1,add(c0,(-6,2)),.95);shield(A,c0,1.,p['look'],p['sa'],p['crk'])
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin
idle=[Q(t=c(i,4),h=44+S(c(i,4)),sh=(18,16+S(c(i,4))),rh=(-4,24),ra=-70) for i in range(4)];walk=[Q(t=c(i,6),lp=c(i,6),h=43+2*abs(S(c(i,6))),sh=(19,15+S(c(i,6)*2)),rh=(-4,24),ra=-74,lean=8) for i in range(6)]
chop=[Q(lean=-8,rh=(-8,-14),ra=-130,sh=(8,22),j=1,look=1),Q(lean=-13,rh=(-6,-24),ra=-140,sh=(4,24),look=1,x=-4,t=1),Q(lean=-13,rh=(-6,-25),ra=-143,sh=(4,24),look=1,x=-4,t=1.6),Q(lean=26,h=38,rh=(48,34),ra=28,sh=(-4,26),x=8,fr=(26,0),fb=(-20,0),t=2)]
stuck=[Q(lean=30,h=36,rh=(48,38),ra=30,sh=(-8+2*i,26),x=8,fr=(26,0),fb=(-20,0),t=i*2.,hd=6-8*i) for i in range(2)]
bash=[Q(lean=-6,sh=(4,16),x=-4,rh=(-8,22),ra=-80),Q(lean=20,h=41,sh=(38,14),x=10,rh=(-8,20),ra=-90,look=1.1,fr=(26,0),fb=(-22,0),t=1),Q(lean=14,h=42,sh=(32,14),x=8,rh=(-8,20),ra=-90,look=1,fr=(24,0),fb=(-20,0),t=2)]
brk=[Q(lean=-16,sh=(26,8),crk=1,look=1.2,x=-6,rh=(-12,10),ra=-100,hd=-14,t=1),Q(lean=-10,sh=None,x=-6,rh=(-10,18),ra=-90,hd=-20,t=2),Q(lean=20,h=38,sh=None,rh=(2,26),ra=20,hd=16,t=3)]
T2=dict(two=1,sh=None)
idleb=[Q(t=c(i,4),h=43+S(c(i,4)),lean=12,rh=(20,22+S(c(i,4))),ra=-58,hd=4*S(c(i,4)),**T2) for i in range(4)];walkb=[Q(t=c(i,6),lp=c(i,6),h=42+2*abs(S(c(i,6))),lean=16,rh=(20,20),ra=-50+6*S(c(i,6)),**T2) for i in range(6)]
chopb=[Q(lean=-10,rh=(4,-16),ra=-140,**T2),Q(lean=-15,rh=(2,-24),ra=-150,x=-4,t=1,**T2),Q(lean=-15,rh=(2,-25),ra=-153,x=-4,t=1.6,**T2),Q(lean=28,h=37,rh=(44,30),ra=26,x=9,fr=(26,0),fb=(-20,0),t=2,**T2)]
spin=[Q(lean=4,h=40,rh=(10,22),ra=172,x=-2,t=1,**T2),Q(lean=0,h=39,rh=(6,22),ra=176,x=-4,t=2,**T2),Q(lean=8,h=40,rh=(34,14),ra=2,fr=(22,0),fb=(-18,0),t=3,**T2),Q(lean=0,h=40,rh=(14,16),ra=-4,t=4,fr=(10,0),fb=(-8,0),**T2),Q(lean=-6,h=40,rh=(-14,16),ra=178,fr=(20,0),fb=(-16,0),t=5,**T2),Q(lean=0,h=40,rh=(8,20),ra=120,t=6,**T2)]
hurt=[Q(lean=-14,x=-5,hd=-16,sh=(16,22),rh=(-8,18),ra=-60),Q(lean=-4,x=-3,hd=-6,sh=(18,18),rh=(-4,22))];hurtb=[Q(lean=-14,x=-5,hd=-16,rh=(14,18),ra=-60,**T2),Q(lean=-2,x=-3,hd=-6,rh=(18,20),**T2)]
death=[Q(lean=-14,x=-5,hd=-20,sh=None,rh=(-8,14),ra=-60),Q(lean=22,h=32,hd=20,sh=None,rh=(16,30),ra=40,t=1,fr=(20,0),fb=(-20,0)),Q(lean=52,h=22,hd=24,sh=None,rh=(24,34),ra=20,t=2,x=2,fr=(14,0),fb=(-22,0)),Q(lean=80,h=15,hd=10,sh=None,rh=(20,34),ra=8,t=3,x=0,fr=(8,0),fb=(-24,0))]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),chop=(7,0,chop),stuck=(4,1,stuck),bash=(7,0,bash),snap=(5,0,brk),idleb=(6,1,idleb),walkb=(10,1,walkb),chopb=(8,0,chopb),spin=(8,0,spin),hurt=(8,0,hurt),hurtb=(8,0,hurtb),death=(6,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'ring_guard',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()},cols=10)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],chop[2],chop[3],bash[1],brk[0],brk[2],idleb[0],chopb[1],spin[2],hurt[0],death[3]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
