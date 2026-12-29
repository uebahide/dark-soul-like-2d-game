"""舟を背おう岩がに（w2_crab）。難破した船の へさきを殻にした大がに。船首像の女の顔が まだ泣いている。
動きは scripts/enemies/rock_crab.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=176,112,102,80
SH=(150,92,78);SHD=(64,34,44);SHL=(206,150,118);WOOD=(118,92,72);WOODD=(44,34,38);PALE=(176,156,132);PALED=(84,72,74);MOSS=(74,104,78);BARN=(196,192,176);BLK=(8,7,12);IRON=(96,84,84);RUST=(130,66,42);EYE=(255,196,90);WHT=(255,246,224);FOAM=(214,232,232)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=17,lean=0,cx=30,cy=6,ca=-8,op=.35,sx=24,sy=2,ph=0.,amp=0.,hide=0.,wail=.3,eye=1.,foam=0.,flip=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(math.atan2(dy,dx))*L_,o[1]+math.sin(math.atan2(dy,dx))*L_)
def fig(p):
    A=Parts(W,H);hd=p['hide'];c=(CX+p['x'],G-p['h']*(1-.93*hd));a=math.radians(p['lean']);T=lambda u,v:(c[0]+u*math.cos(a)+v*math.sin(a),c[1]-v*math.cos(a)+u*math.sin(a))
    C=lambda t=(),polys=(),sh=1,**k:A.put(SH,t,polys,shade=sh,**dict(dict(rad=2.2,blot=.6,blotc=SHD,grit=.3,drop=.55),**k))
    K=lambda t=(),polys=(),sh=1,**k:A.put(WOOD,t,polys,shade=sh,**dict(dict(rad=2.4,blot=.55,blotc=WOODD,grit=.22,lines=.5,ang=8,drop=.5),**k))
    F=lambda t=(),polys=(),sh=1,**k:A.put(PALE,t,polys,shade=sh,**dict(dict(rad=2,blot=.55,blotc=PALED,grit=.18,lines=.22,ang=80,drop=.45),**k))
    def leg(i,far):
        if hd>.85: return
        sh=.5 if far else 1;bx=[-15,-6,4,12][i];o=T(bx+(3 if far else 0),-2);t=p['ph']*2*math.pi+i*math.pi*.5+(math.pi if far else 0);fx=[-40,-25,9,28][i]+(4 if far else 0)
        f=(c[0]+(fx+math.cos(t)*7*p['amp'])*(1-hd*.6),G-1.5-max(0,math.sin(t))*6*p['amp']);k,f=ik(o,f,17-hd*6,18-hd*5,1 if fx<bx else -1)
        C([[P(o,3.4),P(mid(o,k,.5),3.6),P(k,2.6)]],sh=sh);C([[P(k,2.7),P(mid(k,f,.5),2.1),P(f,.7)]],sh=sh*.95);A.put(SHL,[[P(k,1.7)]*2],rad=1.2,shade=sh,drop=0)
        for z in(.3,.6): q=mid(o,k,z);C(polys=[[add(q,(-1.2,-2.6)),add(q,(0,-6)),add(q,(1.4,-2.6))]],sh=sh,rad=.8,drop=0)
    def claw(s,hx,hy,an,op,big,far):
        sh=.56 if far else 1;h=(c[0]+hx,c[1]-hy);r=8.6 if big else 4.6;e,h=ik(s,h,14,15,-1);C([[P(s,3.6 if big else 2.6),P(e,4 if big else 2.8)]],sh=sh);C([[P(e,3.4 if big else 2.4),P(h,3.8 if big else 2.6)]],sh=sh)
        up=X(h,an-90,1);z=X(h,an,r*.9);C([[P(h,r*.55),P(z,r),P(X(h,an,r*1.7),r*.8)]],sh=sh*1.05,rad=4)
        b=X(h,an,r*1.6);o_=op*38
        for s_,l in((-1,1.),(1,.86)):
            q=X(b,an+s_*90,r*.45);d=an+s_*(8+o_*(1 if s_<0 else .55));m=X(q,d,r*1.1*l);tip=X(m,d-s_*(26),r*1.25*l);C([[P(q,r*.52),P(m,r*.42),P(tip,r*.1)]],sh=sh*(1.1 if s_<0 else .95),rad=2.4)
            for t in(.35,.7): w=X(mid(q,m,t+.2),d-s_*90,r*.36);A.put(SHL,[[P(w,r*.13)]*2],rad=.8,shade=sh,drop=0)
        if big:
            for u,v in((-.3,-.5),(.3,-.75),(.9,-.5),(.5,-.1)): w=X(X(h,an,r*(.8+u)),an-90,-v*r);A.put(BARN,[[P(w,1.5)]*2],rad=1.2,shade=sh,blot=.5,blotc=PALED,drop=.4);A.put(BLK,[[P(add(w,(.1,-.2)),.45)]*2],rad=.3,drop=0)
    for i in range(4): leg(i,True)
    if hd<.85: claw(T(15,1),p['sx']*(1-hd*.4),p['sy'],-6,.4+p['op']*.4,False,True)
    # かにの体（殻の下）
    if hd<.98:
        C([[P(T(-14,1),8*(1-hd*.4)),P(T(2,1),10.5*(1-hd*.4)),P(T(16,1),8.4*(1-hd*.4))]],rad=6,sh=.95);A.put(SHL,[[P(T(0,-6),2.4),P(T(16,-4),2.6)]],rad=2,shade=.8,blot=.5,blotc=SH,drop=0)
        for u in(12,16,20): A.put(SHL,[[P(T(u,-1),1.3),P(T(u+1,-6),.8)]],rad=.8,shade=.95,drop=.5)
        for u,v,l in((17,6,7),(21,4,6)):
            e=T(u+3-hd*6,v+l*(1-hd));A.put(SH,[[P(T(u,v),1.3),P(e,1.2)]],rad=.8,drop=.4);A.put(BLK,[[P(e,2.2)]*2],rad=1.2,drop=.3);A.tint(EYE,p['eye'],[[P(add(e,(.5,-.3)),1.2)]*2],blur=.4);A.tint(WHT,p['eye'],[[P(add(e,(.7,-.5)),.45)]*2],blur=.15)
    # 船の へさき（殻）：板と肋材
    hull=[T(-36,2),T(-39,14),T(-30,27),T(-16,37),T(2,43),T(12,45),T(19,33),T(21,18),T(17,7),T(2,9),T(-18,5)]
    K(polys=[hull],rad=7)
    for t0,t1 in(((-37,9),(19,11)),((-37,17),(20,19)),((-31,25),(19,27)),((-20,34),(16,36))): A.tint(BLK,.85,[[P(T(*t0),.5),P(T(*mid(t0,t1,.5)),.75),P(T(*t1),.5)]],blur=.15)
    for u,v in((-33,13),(-24,13),(-12,14),(4,15),(14,16),(-27,21),(-14,22),(2,23),(14,23),(-16,30),(-2,31),(12,32)): A.put(IRON,[[P(T(u,v),.6)]*2],rad=.5,drop=.2);A.tint(RUST,.5,[[P(T(u,v),.6),P(T(u-.4,v-4),.35)]],blur=.4)
    A.put(BLK,polys=[[T(-27,19),T(-18,22),T(-14,15),T(-20,11),T(-26,13)]],rad=.8,drop=0);C([[P(T(-23,16),2.4),P(T(-19,16.6),2.2)]],sh=.55,drop=0)
    for u,v,l,an in((-36,8,13,196),(-31,25,11,222),(-17,36,9,236)): K([[P(T(u,v),1.7),P(X(T(u,v),an+p['lean'],l),.8)]],rad=1,sh=.9)
    K([[P(T(-40,3),2.6),P(T(-20,5.4),2.8),P(T(2,8),2.8),P(T(18,6),2.6)]],rad=1.8,sh=1.1)
    K([[P(T(20,8),2.4),P(T(23,20),2.6),P(T(20,34),2.5),P(T(12,47),2.3)]],rad=1.8,sh=1.15,ang=80)
    A.tint(MOSS,.6,polys=[[T(-37,4),T(-34,16),T(-22,12),T(-8,15),T(6,10),T(16,12),T(17,7)]],blur=1.4);A.tint(MOSS,.55,[[P(T(-16,36),2),P(T(4,42),2)]],blur=1)
    for u,v,l in((-30,3,9),(-22,5,6),(-10,6,8),(9,7,7)): A.put(MOSS,[[P(T(u,v),1.1),P(add(T(u,v),(-.8,l*.6)),.9),P(add(T(u,v),(.4,l)),.3)]],rad=.8,shade=.8,drop=.2)
    for u,v,r in((-8,9,2),(-4,11,1.5),(-11,12,1.3),(8,30,1.7),(11,27,1.3),(-25,28,1.6)): A.put(BARN,[[P(T(u,v),r)]*2],rad=1.3,blot=.5,blotc=PALED,drop=.4);A.put(BLK,[[P(add(T(u,v),(.1,-.2)),r*.35)]*2],rad=.3,drop=0)
    # 船首像：前へ身をのりだす木の女。腕は折れている
    w=p['wail'];n=T(20,33);F([[P(T(14,24),4.6),P(T(20,31),5.6),P(T(25,38),4.6)]],rad=4);F([[P(T(25,38),2.2),P(T(27.6,42.6),2)]],sh=.85)
    F([[P(T(20,37),2.6),P(T(13,34),2.2),P(T(9,31),1.6)]],sh=.95);F([[P(T(26,36),2.3),P(T(30,31.6),1.9)]],sh=1.05);A.put(BLK,[[P(T(30.4,31.2),1.1)]*2],rad=.6,drop=0)
    for u,v in((17,28),(20,26),(22,30)): A.tint(PALED,.8,[[P(T(u,v),.4),P(T(u+3,v+5),.4)]],blur=.2)
    h=T(30,47);r=a+math.radians(14-w*26);R=lambda x,y:(h[0]+x*math.cos(r)-y*math.sin(r),h[1]+x*math.sin(r)+y*math.cos(r))
    F([[P(R(-3,-3),3.8),P(R(-7,1),3.2),P(R(-9.5,7),2.4),P(R(-14,12),1.2)],[P(R(-2,-4),3.4),P(R(-8,-3),2.6),P(R(-14,2),1.4)]],sh=.72,ang=30,lines=.5)
    F([[P(R(-.8,-1),5),P(R(1.4,.6),4.3)]],rad=3.6,sh=1.12);F([[P(R(.4,4+w*2),2.4),P(R(2.4,5.4+w*3),1.7)]],rad=1.5,sh=1.05)
    A.put(BLK,polys=[[R(1,2),R(4.8,1.8),R(5,3+w*3.6),R(3,4.4+w*4),R(1,3+w*2.6)]],rad=.6,drop=0)
    for x in(.6,3.7): A.put(BLK,[[P(R(x,-1.3),1.15),P(R(x+.3,-.9),1)]],rad=.6,drop=0);A.tint(BLK,.75,[[P(R(x,0),.6),P(R(x-.3,5),.35)]],blur=.3);A.tint(EYE,p['eye']*w,[[P(R(x+.2,-1.1),.5)]*2],blur=.35)
    F([[P(R(-3.4,-3.4),1.9),P(R(1,-4.9),1.8),P(R(4.6,-3.4),1)]],rad=1.1,sh=.9);A.tint(BLK,.7,[[P(R(-2.4,-5),.35),P(R(-1.6,3),.3)]],blur=.1)
    for i in range(4): leg(i,False)
    if hd<.85: claw(T(12,-1),p['cx']*(1-hd*.4),p['cy'],p['ca'],p['op'],True,False)
    if p['foam']:
        rs=np.random.RandomState(3+int(p['foam']*9))
        for i in range(int(16*p['foam'])): q=T(20+rs.rand()*11,-4+rs.rand()*8);A.put(FOAM,[[P(q,.9+rs.rand()*1.6)]*2],rad=1.2,shade=1.1,drop=.2)
    if hd>0: 
        for i in range(9): u=-38+i*8;A.put((150,136,112),[[P((c[0]+u,G+1-abs(math.sin(i*2.1))*1.5*hd),2.4*hd+.3),P((c[0]+u+5,G+1),1.8*hd+.3)]],rad=1.6,grit=.4,drop=0)
    im=A.finish((1.03,1.,.97),lift=.42);return Image.fromarray(im,'RGBA')
idle=[Q(h=17+[0,.6,1,.5][i],cy=6+[0,.6,1.4,.6][i],op=[.3,.35,.45,.35][i],wail=.25+.06*i) for i in range(4)];walk=[Q(ph=i/8,amp=1,h=18+abs(math.sin(i/8*2*math.pi)),cy=8+math.sin(i/8*2*math.pi),lean=math.sin(i/8*2*math.pi)*2) for i in range(8)]
hid=Q(hide=1,wail=.1,eye=0);rise=[hid,Q(hide=.8,wail=.5),Q(hide=.35,wail=.9,h=20,cx=26,cy=16,ca=-40,op=.9),Q(h=22,wail=1.2,cx=24,cy=22,ca=-60,op=1,lean=-8)]
s0=Q(cx=14,cy=10,ca=-14,op=1.1,lean=-7,h=18,x=-3,wail=.7);s1=Q(cx=42,cy=6,ca=0,op=0,lean=6,h=15,x=6,wail=.9);snap=[Q(cx=22),s0,s0,s0,s1,s1,dict(s1,op=.2),Q(cx=34)]
m0=Q(cx=10,cy=31,ca=-72,op=.7,lean=-16,h=23,wail=1.1,sy=12);m1=Q(cx=35,cy=4,ca=30,op=0,lean=12,h=14,x=5,wail=1);slam=[Q(cx=22,cy=16,ca=-40),m0,m0,m0,m0,m1,m1,m1];stuck=[dict(m1,op=0),dict(m1,lean=7,h=16,x=2,wail=.6),dict(m1,lean=14,h=13,x=6),dict(m1,lean=8,h=16,x=3,wail=.7)]
foam=[Q(h=19,cx=24,cy=-2,ca=20,foam=.3,lean=-3),Q(h=20,cx=23,cy=-3,ca=24,foam=.7,lean=-6),Q(h=20,cx=23,cy=-3,ca=24,foam=1,lean=-8,wail=.8),Q(h=18,cx=24,cy=-2,ca=16,foam=1,lean=4,wail=1),Q(h=17,cx=26,foam=.4)]
brace=[Q(h=11,cx=27,cy=5,ca=-50,op=.15,lean=6,wail=.8),Q(h=10.4,cx=27,cy=5,ca=-52,op=.1,lean=7,wail=1)];rush=[Q(ph=i/4,amp=1.4,h=13,cx=31,cy=5,ca=-46,op=.1,lean=8,wail=1.2) for i in range(4)]
guard=[Q(h=14,cx=26,cy=10,ca=-74,op=.1,lean=-2)]
hurt=[Q(lean=-14,h=20,cx=20,cy=20,ca=-50,op=1,x=-4,wail=1.2),Q(lean=-7,h=18,cx=24,cy=12,ca=-26,op=.7,x=-2,wail=.9)]
death=[dict(hurt[0]),Q(lean=8,h=13,cx=30,cy=4,ca=14,op=.6,wail=1.2,eye=.7),Q(lean=12,h=9.5,cx=34,cy=1,ca=8,op=.8,wail=.9,eye=.4,sy=0),Q(lean=10,h=8,cx=36,cy=0,ca=4,op=.9,wail=.4,eye=.1,sy=-2),Q(lean=10,h=7.6,cx=36,cy=0,ca=2,op=1,wail=.15,eye=0,sy=-2)]
ANIMS=dict(idle=(4,1,idle),walk=(12,1,walk),hidden=(1,1,[hid]),rise=(9,0,rise),snap=(11,0,snap),slam=(10,0,slam),stuck=(6,1,stuck),foam=(7,0,foam),brace=(8,1,brace),rush=(14,1,rush),guard=(1,1,guard),hurt=(8,0,hurt),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'rock_crab',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],hid,rise[2],s0,s1,m0,m1,foam[2],rush[1],guard[0],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
