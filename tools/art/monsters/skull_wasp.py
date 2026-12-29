"""首巣のはち（w3_wasp 毒ばち）。人の生首を巣にして、かかえて飛ぶ大きなはち。首のあなから 幼虫が顔を出す。長い針でつきさす。
動きは scripts/enemies/skull_wasp.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=170,140,82,62
YE=(206,150,50);YED=(92,44,26);DK=(48,34,40);DKD=(14,10,18);WI=(176,196,176);WID=(80,96,110);FUR=(130,96,60);FUD=(48,30,32);EYE=(170,40,60);EYL=(255,150,130);SK=(196,178,146);SKD=(86,66,76);LAR=(236,226,186);LAD=(150,120,90);BLK=(6,6,12);HAIR=(44,34,38);POI=(170,110,220);ST=(206,196,196)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(t=0.,y=0.,rot=0.,wing=0.,ab=70,hx=6,hy=30,j=.3,drip=0.,out=.3,dead=0.,g=0.,nohead=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX,CY+p['y']);a=math.radians(p['rot']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));w=math.sin(t)
    def wing(x,an,l,sh):   # すけた羽。脈つき
        an+=p['rot']+p['wing'];s=R(x,-9);e=X(s,an,l);n=an+90;A.put(WI,polys=[[s,X(X(s,an,l*.4),n,-6),X(X(s,an,l*.8),n,-8),e,X(X(s,an,l*.8),n,5),X(X(s,an,l*.4),n,4)]],rad=1.4,shade=sh,blot=.5,blotc=WID,grit=.1,drop=.3)
        for q in((-4,.8),(1,.95),(4,.72)): A.tint(DK,.8,[[P(s,.7),P(X(X(s,an,l*q[1]*.6),n,q[0]*.8),.5),P(X(X(s,an,l*q[1]),n,q[0]),.3)]],blur=.2)
    wing(-2,-128,48,.66);wing(6,-104,42,.62)
    # 首（巣）
    if not p['nohead']:
        h=R(p['hx'],p['hy']+2*w);b=math.radians(p['rot']*.4+6*w);V=lambda u,v:(h[0]+u*math.cos(b)-v*math.sin(b),h[1]+u*math.sin(b)+v*math.cos(b))
        for z in range(7): A.put(HAIR,[[P(V(-8+z*2.6,-11),2),P(V(-12+z*2,-1+z%3*4),1.6),P(V(-14+z*1.6,11+z%2*4),.6)]],rad=1.2,shade=.8,drop=.3)
        A.put(SK,[[P(V(-2,-3),13),P(V(4,1),11),P(V(5,10),7.4)]],rad=9,blot=.55,blotc=SKD,grit=.18,drop=.55)
        A.put(HAIR,[[P(V(-12,-8),4),P(V(-3,-14),5),P(V(8,-12),3)]],rad=3,blot=.4,blotc=BLK,lines=.7,ang=60,drop=.4)
        for q,s in((V(5,-1),2.8),(V(12.4,-1),2),(V(-6,2),2.6),(V(-4,-7),2.2),(V(-1,9),2.3)):
            A.put(YED,[[P(q,s+1.1)]*2],rad=1.2,shade=.9,drop=.3);A.put(BLK,[[P(q,s)]*2],rad=.5,drop=0)
        A.put(BLK,[[P(V(7,8.6),1.8),P(V(8,10+4*p['j']),2+1.2*p['j']),P(V(12,8.8),1.4)]],rad=.6,drop=0);[A.put(LAR,[[P(V(6+z*2.4,8),.9),P(V(6.2+z*2.4,10),.5)]],rad=.5,drop=.2) for z in range(3)]
        for i,(q,an) in enumerate(((V(5,-1),20),(V(-6,2),150),(V(-1,9),120),(V(-4,-7),-130))):   # 幼虫
            l=(4+7*p['out'])*(.8+.3*math.sin(t*1.5+i*2));e=X(q,an+16*math.sin(t+i),l);A.put(LAR,[[P(q,1.9),P(mid(q,e,.5),2.2),P(e,1.7)]],rad=1.4,blot=.4,blotc=LAD,drop=.35);A.put(BLK,[[P(X(e,an,.6),.7)]*2],rad=.3,drop=0)
    # 腹と針
    ab=p['ab']+p['rot'];s=R(-15,2);q=s;pts=[]
    for z in range(6): pts.append(P(q,[7,11,12,10.4,7.4,4][z]));q=X(q,180-ab*.45-z*ab*.2 if ab<100 else 180-ab*.3-z*ab*.16,8.4)
    A.put(YE,[pts],rad=8,blot=.45,blotc=YED,grit=.2,drop=.6)
    for z in range(1,6):
        c0,c1=pts[z-1],pts[z];an=math.degrees(math.atan2(c1[1]-c0[1],c1[0]-c0[0]));r=c1[2];A.tint(DKD,.92,[[P(X(c1,an+90,-r),1.8),P(X(c1,an,2),2.5),P(X(c1,an+90,r),1.8)]],blur=.5)
    e=pts[-1];an=math.degrees(math.atan2(pts[-1][1]-pts[-2][1],pts[-1][0]-pts[-2][0]));tip=X(e,an-8,24);A.put(ST,[[P(e,2.8),P(X(e,an-3,11),1.7),P(tip,.4)]],rad=1.4,shade=1.1,blot=.4,blotc=DK,drop=.4)
    if p['g']>0: A.tint(POI,.8*p['g'],[[P(X(e,an,6),3),P(tip,2.4)]],blur=2)
    A.put(POI,[[P(add(tip,(0,1+4*p['drip'])),1.2+.8*p['drip'])]*2],rad=.8,shade=1.2,drop=.1)
    # むね・足
    for z,(x,an) in enumerate(((-6,118),(2,96),(9,70))):
        s=R(x,8);k=X(s,an+30+p['rot'],11);f=add(R(p['hx'],p['hy']-9),(-7+z*8,0)) if not p['nohead'] else X(k,an-20+p['rot']+4*w,15);A.put(DK,[[P(s,2.4),P(k,1.9)],[P(k,1.8),P(f,1.1)]],rad=1.4,blot=.4,blotc=DKD,drop=.4)
    A.put(DK,[[P(R(-10,0),10),P(R(2,-2),12),P(R(11,0),9)]],rad=8,blot=.5,blotc=DKD,drop=.6)
    for z in range(34): u=z*2.399;q=R(-1+math.cos(u)*(2+z*.36),-3+math.sin(u)*(2+z*.27));A.put(FUR,[[P(q,1.6),P(X(q,math.degrees(u)+p['rot'],4.6),.4)]],rad=.8,shade=.9+.2*(z%3)/2,blot=.4,blotc=FUD,drop=.3)
    A.tint(YE,.5,[[P(R(-8,-9),2),P(R(6,-11),2)]],blur=1)
    # 頭
    c=R(20,2);A.put(YE,[[P(c,9),P(R(23,7),6)]],rad=6,blot=.5,blotc=YED,grit=.16,drop=.6);A.put(EYE,[[P(R(21,-3),6.4),P(R(25,2),5)]],rad=4,shade=1.1 if p['dead']<.6 else .5,blot=.4,blotc=(60,10,30),drop=.4)
    for z in range(5): A.tint(EYL,.8,[[P(R(19+z%3*2.6,-6+z*1.9),.7)]*2],blur=.2)
    for s_ in(0,1): A.put(DK,[[P(R(23+s_*2,-7),1.3),P(R(31+s_*4,-17-s_*2+w),1.1),P(R(40+s_*4,-15-s_*3+2*w),.8)]],rad=.9,drop=.3)
    j=p['j'];A.put(DK,[[P(R(24,10),2.6),P(R(31,13+3*j),1.8),P(R(28,18+4*j),.6)],[P(R(20,11),2.4),P(R(20-3*j,18),1.6),P(R(25,20),.6)]],rad=1.4,blot=.4,blotc=DKD,drop=.4)
    wing(0,-116,56,1.);wing(9,-84,46,.96)
    im=A.finish((1.,1.,1.02),lift=.42);return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin
fl=[0,-34,-8,26]
idle=[Q(t=c(i,4),wing=fl[i],y=1.4*S(c(i,4)),out=.4+.3*S(c(i,4)),drip=i/4) for i in range(4)]
aim=[Q(t=c(i,4),wing=fl[i]*1.2,rot=-22,ab=128,g=.6+.4*(i%2),j=1,out=1.,hx=2) for i in range(4)]
stab=[Q(t=c(i,2),wing=[-40,-52][i],rot=-14,ab=150,g=1,j=1.1,out=.6,hx=-2,hy=28) for i in range(2)]
stuck=[Q(t=c(i,4),wing=fl[i]*1.6,rot=-10+[0,-8,0,8][i],ab=150,j=.8,y=[0,-2,0,1][i],out=1) for i in range(4)]
spit=[Q(j=.4,out=.6,rot=-8,wing=-30),Q(j=.8,out=1.2,rot=-12,wing=20,t=1,g=.5),Q(j=1.6,out=2.2,rot=10,wing=-34,t=2),Q(j=1,out=1,rot=4,wing=20,t=3)]
hurt=[Q(rot=24,wing=30,j=1.2,out=1.4),Q(rot=10,wing=-30,j=.7)]
death=[Q(rot=-20,wing=30,j=1.4,out=2),Q(rot=30,wing=50,j=1.2,out=1.4,t=1,ab=90),Q(rot=70,wing=60,y=6,t=2,dead=1,ab=110,nohead=1),Q(rot=164,wing=14,y=8,t=2,dead=1,ab=120,nohead=1),Q(rot=168,wing=12,y=8,t=2,dead=1,ab=120,nohead=1)]
ANIMS=dict(idle=(16,1,idle),walk=(16,1,idle),aim=(18,1,aim),stab=(18,1,stab),stuck=(16,1,stuck),spit=(8,0,spit),hurt=(9,0,hurt),death=(8,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'skull_wasp',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[1],idle[3],aim[0],stab[0],stuck[1],spit[2],hurt[0],death[1],death[3]]
        o=Image.new('RGB',(W*5*2,H*2*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%5*W*2,i//5*H*2),m)
        o.save(sys.argv[1])
    else: save()
