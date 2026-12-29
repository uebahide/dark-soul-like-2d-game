"""菌にのられた兵（w3_shroom きのこの兵）。死んだ兵の頭から きのこが生えて、体を動かしている。右うでは きのこがかたまった こん棒。
たおすと、頭のきのこ（spore_cap.png）が はずれて走ってくる。動きは scripts/enemies/spore_soldier.gd・spore_cap.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=190,136,126,84
FL=(150,146,120);FLD=(52,54,60);AR=(104,96,92);ARD=(36,30,40);RUST=(150,84,54);CAP=(196,84,110);CAPD=(84,24,60);SPOT=(244,220,190);GILL=(226,196,168);GID=(130,84,84);MY=(224,214,190);MYD=(130,110,100);CL=(84,72,62);CLD=(30,26,32);BLK=(6,6,12);GLO=(255,140,210)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=36,lean=18,t=0.,r=(26,6),ca=70,l=(12,-14),lf=(-10,0),rf=(12,0),hd=0,j=.3,g=.4,cap=1,puff=0.,dead=0.)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def shroom(A,o,an,s,g=0,sh=1,t=0):
    """きのこ1本。o＝根もと、an＝のびる向き"""
    b=math.radians(an+90);R=lambda x,y:(o[0]+(x*math.cos(b)-y*math.sin(b))*s,o[1]+(x*math.sin(b)+y*math.cos(b))*s)
    A.put(MY,[[P(R(0,1),2.6*s),P(R(.6,-6),2*s),P(R(0,-11),2.3*s)]],rad=1.8,shade=sh*.95,blot=.4,blotc=MYD,drop=.45)
    A.put(GILL,polys=[[R(-9,-9),R(0,-7.4),R(9,-9),R(7,-12),R(-7,-12)]],rad=1.4,shade=sh*.8,blot=.5,blotc=GID,lines=.6,ang=90,drop=.3)
    A.put(CAP,polys=[[R(-10,-10),R(-8.6,-15),R(-4,-19),R(0,-20),R(4,-19),R(8.6,-15),R(10,-10),R(0,-11.6)]],rad=3.4*s,shade=sh*1.06,blot=.5,blotc=CAPD,grit=.16,drop=.6)
    for x,y,r in((-5,-14,1.5),(1,-17,1.8),(5.4,-13,1.3),(-1,-13,1.)): A.put(SPOT,[[P(R(x,y),r*s)]*2],rad=1,shade=sh*1.1,drop=.25)
    if g>0: A.tint(GLO,.4*g,[[P(R(0,-13),8*s)]*2],blur=3)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));g=p['g']
    F=lambda tt,sh=1,**k:A.put(FL,tt,shade=sh,**dict(dict(rad=4,blot=.55,blotc=FLD,grit=.22,drop=.6),**k));M=lambda tt=(),polys=(),sh=1:A.put(AR,tt,polys,shade=sh,rad=4,blot=.55,blotc=RUST,grit=.34,drop=.6)
    def leg(f,ux,sh,s_=-1):
        o=T(ux,0);fo=(CX+p['x']+f[0],G-4-f[1]);k=ik(o,add(fo,(-1,-3)),18,17,s_);F([[P(o,6),P(k,4.4)],[P(k,4.4),P(add(fo,(-1,-3)),3.4)]],sh);M([[P(add(k,(1,2)),4.8),P(mid(k,fo,.7),4.4)]],sh=sh);F([[P(add(fo,(-4,1)),3.2),P(add(fo,(7,2)),2.4)]],sh)
    # 奥のうで
    s=T(-7,32);h=add(s,(p['l'][0],-p['l'][1]+16));k=ik(s,h,16,15,1);F([[P(s,5),P(k,3.8),P(h,3)]],.66);[F([[P(h,1.6),P(X(h,40+z*26,7),.8)]],.7,rad=1) for z in range(4)]
    leg(p['rf'],5,.66)
    # 胴
    F([[P(T(0,2),9),P(T(1,14),9),P(T(0,28),12),P(T(-1,35),9)]],rad=8);M(polys=[[T(-13,34),T(0,37),T(13,33),T(12,17),T(6,12),T(-9,14)]]);A.put(BLK,polys=[[T(2,30),T(9,27),T(7,18),T(1,21)]],rad=1.4,drop=.1)
    for z in range(5): q=T(3+z%3*2,28-z*2.2);A.put(MY,[[P(q,1.6),P(X(q,20-z*22,6+z%2*3),.8)]],rad=.9,shade=.95,drop=.3)
    A.put(CL,polys=[[T(-10,4),T(11,4),T(12+w,-13),T(7,-9),T(3+w,-17),T(-3,-10),T(-9+w,-15)]],rad=2,blot=.5,blotc=CLD,lines=.4,ang=80,drop=.5)
    for o,an,s_ in((T(-12,33),-150,.85),(T(-13,22),-172,.7),(T(-9,38),-124,1.)): shroom(A,o,an+4*w,s_,g*.6,.85)
    leg(p['lf'],-5,1.)
    # 頭
    hd=math.radians(p['hd']+p['lean']*.4);n=T(4,37);o=T(9,46);R=lambda x,y:(o[0]+x*math.cos(hd)-y*math.sin(hd),o[1]+x*math.sin(hd)+y*math.cos(hd));j=p['j'];F([[P(T(1,35),5),P(o,5)]],.85)
    F([[P(R(-2,-2),8),P(R(3,1),7)]],rad=6);F([[P(R(1,7+4*j),4),P(R(7,7+5*j),3)]],.9,rad=2.6);A.put(BLK,[[P(R(4,-1),2.3)]*2,[P(R(9,-1),1.7)]*2,[P(R(4,5+j),1.2),P(R(9,5+2*j),1.2+1.4*j)]],rad=.6,drop=0)
    for z in range(3): q=R(4+z*2.4,3.4);A.put(MY,[[P(q,1),P(add(q,(.2,2.4)),.5)]],rad=.6,drop=.2)
    if p['cap']:
        A.put(MY,[[P(R(4,-1),1.6),P(R(6,3),1),P(R(5,8),.6)],[P(R(9,-1),1.2),P(R(11,-4),1.2)]],rad=1,blot=.4,blotc=MYD,drop=.3)
        shroom(A,R(-6,-4),-122+p['hd']+3*w,1.05,g);shroom(A,R(6,-6),-58+p['hd']+3*w,.8,g);shroom(A,R(0,-5),-92+p['hd']+2*w,1.75,g)
        if p['dead']<.6: A.put(GLO,[[P(R(4,-1),.9)]*2],rad=.4,shade=1.3,drop=0)
    else:   # あなのあいた頭
        A.put(BLK,polys=[[R(-7,-7),R(-2,-10),R(4,-8),R(2,-4),R(-4,-4)]],rad=1,drop=0);[A.put(MY,[[P(R(-5+z*2.6,-6),1.2),P(R(-6+z*3.4,-11-z%2*3),.5)]],rad=.8,drop=.2) for z in range(4)]
    if p['puff']>0:
        for z in range(26): u=z*2.399;r=(8+z*1.2)*p['puff'];q=(R(0,-18)[0]+math.cos(u)*r*1.3,R(0,-18)[1]+math.sin(u)*r*.8);A.put(GLO,[[P(q,1+z%3*.5)]*2],rad=.8,shade=1.1,drop=0)
    # 手前のうでと こん棒
    s=T(8,31);h=add(s,(p['r'][0],-p['r'][1]));k=ik(s,h,17,16,1);F([[P(s,6),P(k,4.8),P(h,4)]]);M([[P(add(s,(-3,-3)),6),P(add(s,(4,-1)),6)]]);ca=p['ca'];e=X(h,ca,30)
    A.put(MY,[[P(X(h,ca,-5),2.6),P(X(h,ca,8),3.4),P(X(h,ca,18),6.4),P(e,8.4)]],rad=5,blot=.55,blotc=MYD,grit=.2,drop=.6)
    for z in range(5): shroom(A,X(X(h,ca,16+z*3.6),ca+90*(1 if z%2 else -1),3),ca+(68 if z%2 else -68),.5+.06*z,g*.5)
    shroom(A,X(h,ca,31),ca,.62,g*.5);[A.put(MY,[[P(X(h,ca+90,-4+z*2.6),1.4),P(X(k,z*40,3),1)]],rad=.9,drop=.2) for z in range(3)]
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[int(G)+3:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=36+.7*S(c(i,4)),hd=6*S(c(i,4)),g=.4+.3*S(c(i,4))) for i in range(4)];walk=[Q(t=c(i,6),h=36+1.6*abs(S(c(i,6))),lf=(-2+13*C(c(i,6)),max(0,6*S(c(i,6)))),rf=(4-13*C(c(i,6)),max(0,-6*S(c(i,6)))),hd=8*S(c(i,6)),r=(24+4*S(c(i,6)),4),lean=22) for i in range(6)]
club=[Q(r=(4,22),ca=-110,lean=6),Q(r=(-12,24),ca=-160,lean=-4,x=-4,j=.8,g=.9,t=1),Q(r=(-14,24),ca=-166,lean=-6,x=-5,j=.9,g=1,t=1.3),Q(r=(30,4),ca=20,lean=32,x=8,j=1,h=32,t=2,rf=(22,0)),Q(r=(26,-10),ca=52,lean=36,x=9,h=31,t=3,rf=(22,0)),Q(r=(26,-4),ca=60,lean=26,x=5,rf=(18,0))]
puff=[Q(lean=34,hd=16,h=32,g=.8),Q(lean=38,hd=22,h=30,g=1.2,t=1),Q(lean=-6,hd=-20,g=1.6,j=1.2,puff=.7,t=2),Q(lean=-4,hd=-16,g=1.2,j=1,puff=1.2,t=3),Q(lean=6,hd=-6,g=.6,puff=1.6,t=4)]
hurt=[Q(lean=-10,hd=-24,x=-6,j=1,r=(16,-8)),Q(lean=2,hd=-10,x=-3,j=.6)]
death=[Q(lean=-14,hd=-30,j=1.3,g=1.6,r=(10,0)),Q(lean=10,h=24,cap=0,hd=-10,j=1,lf=(-16,0),rf=(16,0),t=1,dead=1,r=(20,-12)),Q(lean=48,h=17,cap=0,hd=16,j=.8,lf=(-20,0),rf=(18,0),t=2,dead=1,r=(24,-18),ca=20),Q(lean=78,h=10,cap=0,hd=20,j=.7,lf=(-26,0),rf=(-14,0),t=2,dead=1,r=(26,0),ca=6),Q(lean=80,h=9,cap=0,hd=20,j=.7,lf=(-26,0),rf=(-14,0),t=2,dead=1,r=(26,0),ca=4)]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),club=(7,0,club),puff=(7,0,puff),hurt=(8,0,hurt),death=(8,0,death))
def cap(i):
    A=Parts(48,48);t=i*math.tau/4;o=(24,34-3*abs(math.sin(t)))
    for z in range(5): f=(24-9+z*4.5+3*math.sin(t+z*2),45);A.put(MY,[[P((24-5+z*2.5,o[1]-1),1.6),P(mid((24-5+z*2.5,o[1]),f,.5,(z-2)*1.4),1.4),P(f,1)]],rad=1,shade=.85 if z%2 else 1,blot=.4,blotc=MYD,drop=.35)
    shroom(A,(24,o[1]+2),-90+6*math.sin(t),1.5,.8,1,t)
    for z in(-3,3): A.put(BLK,[[P((24+z,o[1]-7),1.5)]*2],rad=.4,drop=0);A.put(GLO,[[P((24+z,o[1]-7),.6)]*2],rad=.3,shade=1.4,drop=0)
    A.put(BLK,[[P((22.6,o[1]-3),1),P((25.6,o[1]-3),1)]],rad=.4,drop=0);q=A.finish((1,1,1.02),lift=.42).astype(float);q[...,:3]=q[...,:3]**2/255;return Image.fromarray(q.astype('uint8'),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..');sheet(R,'spore_soldier',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()});o=Image.new('RGBA',(48*4,48));[o.paste(cap(i),(i*48,0)) for i in range(4)];o.save(os.path.join(R,'assets/sprites/spore_cap.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],club[2],club[3],club[4],puff[1],puff[3],hurt[0],death[1],death[3]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        for i in range(2): m=cap(i).resize((192,192),0);o.paste(m,(W*4+100+i*300,H*4+40),m)
        o.save(sys.argv[1])
    else: save()
