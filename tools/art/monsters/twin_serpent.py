"""双頭の輪へび（w2_serpent）。体の前と後ろに頭があり、神殿の金の輪と人の仮面をつけた海へび。
おたがいの首をくわえて車輪になり、転がってくる。動きは scripts/enemies/twin_serpent.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=264,132,120,132
SC=(70,120,112);SCD=(14,34,50);SCL=(170,196,150);BEL=(196,190,150);BELD=(92,84,84);BAN=(34,40,70);GOLD=(206,160,82);GLD=(98,58,40);MASK=(214,204,184);MASKD=(112,96,100);BLK=(6,7,13);MOU=(156,48,64);TOOTH=(236,230,208);EYE=(255,120,70);FIN=(150,66,86);FIND=(56,20,48);CR=(80,64,76)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# front / back：首の先の位置（足もとの中心から）と頭の向き・口のひらき
D=dict(t=0.,f=(44,58),fa=8,fj=.15,b=(-46,46),ba=172,bj=.1,mid_=0.,wheel=None,dead=0.,hump=0.)
def Q(**k): d=dict(D);d.update(k);return d
def body(A,L,rf):
    n=len(L);Tb=[P(q,rf(i/(n-1))) for i,q in enumerate(L)];A.put(SC,[Tb],rad=8,blot=.45,blotc=SCD,grit=.16,drop=.65)
    A.tint(SCL,.35,[[(x,y-r*.5,r*.3) for x,y,r in Tb]],blur=1.4)
    for i in range(1,n-1):
        x,y,r=Tb[i];dx,dy=L[i+1][0]-L[i-1][0],L[i+1][1]-L[i-1][1];l=math.hypot(dx,dy) or 1;nx,ny=-dy/l,dx/l
        if i%6 in(0,1): A.tint(BAN,.8,[[(x-nx*r*.8,y-ny*r*.8,1.6),(x+nx*r*.8,y+ny*r*.8,1.6)]],blur=.4)
        if i%2:
            for z in(-.55,-.1,.35): A.tint(SCD,.5,[[(x+nx*r*z-1.2,y+ny*r*z,.5),(x+nx*r*z+1,y+ny*r*z+1.3,.5)]],blur=.25)
    return Tb
def fins(A,L,ks):
    for i in ks:
        q=L[i];p0=L[max(0,i-2)];an=math.degrees(math.atan2(L[min(len(L)-1,i+1)][1]-p0[1],L[min(len(L)-1,i+1)][0]-p0[0]));A.put(FIN,polys=[[X(q,an,-6),X(X(q,an-90,17),an,-8),X(X(q,an-90,11),an,-2),X(X(q,an-90,15),an,2),X(q,an,6)]],rad=1.2,blot=.5,blotc=FIND,lines=.5,ang=-an+70,drop=.3)
def ring(A,L,i,r):
    a,b=L[i-1],L[i+1];an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));q=L[i];A.put(GOLD,[[P(X(q,an+90,-r),2.6),P(X(q,an,1.6),2.8),P(X(q,an+90,r),2.6)]],rad=1.8,blot=.5,blotc=GLD,drop=.5);A.put((90,220,210),[[P(X(q,an,1.6),1.6)]*2],rad=1,shade=1.2,drop=.2)
def head(A,o,an,j,flip,dead=0,far=0):
    """flip=-1 なら 上下をさかさにして、左向きでも頭の上が上になるようにする"""
    a=math.radians(an);sh=.8 if far else 1;R=lambda x,y:(o[0]+x*math.cos(a)-y*flip*math.sin(a),o[1]+x*math.sin(a)+y*flip*math.cos(a));up=-9*j;dn=13*j
    # えりのひれ
    for z,(x,y,l) in enumerate(((-4,-9,16),(-7,-6,18),(-8,4,15))): A.put(FIN,polys=[[R(x+4,y*.6),R(x-l*.8,y*1.7-4+z),R(x-l*.6,y*1.2),R(x-l,y*.8+2),R(x,y*.2+3)]],rad=1.4,shade=sh*.95,blot=.5,blotc=FIND,lines=.5,ang=-an+20,drop=.4)
    A.put(BLK,polys=[[R(-2,-2),R(20,-3+up*.8),R(22,3+dn),R(0,6+dn*.3)]],rad=1,drop=.3);A.tint(MOU,.85,[[P(R(3,2+dn*.2),3),P(R(12,2+dn*.5),2.4)]],blur=1.6)
    if j>.3: s=R(10,3+dn*.5);A.put(MOU,[[P(s,1.6),P(R(22,4+dn*.6),1.2),P(R(28,1+dn*.6),.7)],[P(R(22,4+dn*.6),.9),P(R(28,7+dn*.6),.6)]],rad=1,shade=1.1,drop=.2)
    A.put(SC,[[P(R(-4,3),6),P(R(6,6+dn*.45),4.2),P(R(19,5+dn),2.8)]],rad=4,shade=sh*.9,blot=.45,blotc=SCD,grit=.14,drop=.5);A.tint(BEL,.5,[[P(R(2,9+dn*.4),1.6),P(R(17,7+dn),1.2)]],blur=1)
    A.put(SC,[[P(R(-6,-2),8),P(R(4,-3+up*.4),7.4),P(R(15,-3+up*.8),5),P(R(23,-2+up),3)]],rad=6,shade=sh,blot=.45,blotc=SCD,grit=.14,drop=.5)
    for x,l in((20,8),(16,5.4),(12,3.6)): A.put(TOOTH,[[P(R(x,1+up*.8),1.4),P(R(x-1.4,1+up*.8+l),.35)]],rad=.8,shade=sh*1.1,drop=.3)
    for x,l in((18,5),(13,3.6)): A.put(TOOTH,[[P(R(x,4+dn*.9),1.1),P(R(x-.6,4+dn*.9-l),.3)]],rad=.7,shade=sh*1.05,drop=.2)
    # 人の仮面
    mk=[R(-3,-11),R(6,-13+up*.3),R(14,-10+up*.6),R(17,-4+up*.8),R(12,1+up*.7),R(3,0+up*.3),R(-3,-4)];A.put(MASK,polys=[mk],rad=3.4,shade=sh*1.02,blot=.5,blotc=MASKD,grit=.12,drop=.55)
    e=R(9,-6.6+up*.5);A.put(BLK,[[P(R(6.4,-6.4+up*.4),1.5),P(R(11,-6+up*.55),1.5)]],rad=.6,drop=0)
    if dead<.5: A.put(EYE,[[P(e,1.)]*2],rad=.5,shade=1.35,drop=0)
    A.put(BLK,[[P(R(13.6,-2+up*.7),.7),P(R(15,-3+up*.75),.7)]],rad=.3,drop=0);A.tint(MASKD,.8,[[P(R(3,-9),.4),P(R(5,-5),.5),P(R(3.6,-1),.4)]],blur=.25);A.put(GOLD,[[P(R(-3,-11),1.5),P(R(6,-13+up*.3),1.7),P(R(14,-10+up*.6),1.2)]],rad=1,blot=.5,blotc=GLD,drop=.4)
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX,G)
    if p['wheel'] is not None:
        w=math.radians(p['wheel']);r=30;c=(CX,G-r-9);L=[(c[0]+math.cos(w+i/40*math.tau*.93)*r,c[1]+math.sin(w+i/40*math.tau*.93)*r) for i in range(41)]
        for z in range(3,38,5): i=z;q=L[i];an=math.degrees(math.atan2(q[1]-c[1],q[0]-c[0]));A.put(FIN,polys=[[X(q,an-60,7),X(q,an-14,18),X(q,an+4,12),X(q,an+18,18),X(q,an+60,7)]],rad=1.2,blot=.5,blotc=FIND,lines=.5,ang=-an,drop=.3)
        body(A,L,lambda u:9.6);ring(A,L,8,9.5);ring(A,L,30,9.5)
        an0=math.degrees(w);head(A,L[-1],an0+.93*360+90-8,.55,1);head(A,L[0],an0-90+14,.35,-1,far=1)
        return Image.fromarray(A.finish((1.,1.,1.02),lift=.42),'RGBA')
    f=(o[0]+p['f'][0],o[1]-p['f'][1]);b=(o[0]+p['b'][0],o[1]-p['b'][1]);w=math.sin(t);dd=p['dead']
    ctl=[b,add(X(b,p['ba']+180,16),(0,3)),(o[0]-34+dd*6,G-17-w+dd*7),(o[0]-26,G-9.5),(o[0]-6,G-9.5-p['hump']),(o[0]+8,G-13-p['hump']*1.4+dd*3),(o[0]+24,G-9.5),(o[0]+30-dd*4,G-18+w+dd*8),add(X(f,p['fa']+180,17),(0,3)),f];L=spline(ctl,6);n=len(L)
    fins(A,L,range(5,n-5,6));body(A,L,lambda u:7+3.4*math.sin(u*3.14));ring(A,L,9,8.6);ring(A,L,n-10,8.6)
    head(A,b,p['ba'],p['bj'],-1,dd);head(A,f,p['fa'],p['fj'],1,dd)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n
idle=[Q(t=c(i,4),f=(44+math.sin(c(i,4))*2,58+math.cos(c(i,4))*2),b=(-46-math.cos(c(i,4))*2,46+math.sin(c(i,4))*3),fa=8+3*math.sin(c(i,4))) for i in range(4)];walk=[Q(t=c(i,6),f=(46+math.sin(c(i,6))*4,54+math.cos(c(i,6))*3),b=(-44+math.sin(c(i,6)+2)*4,42+math.cos(c(i,6)+1)*3),hump=5+5*math.sin(c(i,6))) for i in range(6)]
bite=[Q(f=(34,66),fa=-6,fj=.5),Q(f=(24,70),fa=-10,fj=.9,t=1),Q(f=(22,71),fa=-10,fj=1.,t=1.4),Q(f=(84,32),fa=16,fj=1.1,t=2),Q(f=(90,28),fa=14,fj=.1,t=3),Q(f=(62,46),fa=10,fj=.2)]
back=[Q(b=(-36,54),ba=186,bj=.5),Q(b=(-26,60),ba=192,bj=.9,t=1),Q(b=(-24,61),ba=192,bj=1.,t=1.4),Q(b=(-84,30),ba=166,bj=1.1,t=2),Q(b=(-90,26),ba=168,bj=.1,t=3),Q(b=(-62,38),ba=170,bj=.2)]
curl=[Q(f=(20,66),fa=-60,fj=.6,b=(-26,60),ba=230,bj=.6,hump=4),Q(f=(4,72),fa=-110,fj=.8,b=(-14,70),ba=275,bj=.6,hump=8,t=1),Q(wheel=-60)];wheel=[Q(wheel=-60+i*45) for i in range(8)]
dizzy=[Q(f=(56+[0,6,0,-6][i],22+[0,3,5,3][i]),fa=30,fj=.6,b=(-58+[0,-6,0,6][i],20+[4,2,0,2][i]),ba=150,bj=.6,t=c(i,4)*2,dead=.45) for i in range(4)];hurt=[Q(f=(30,60),fa=-26,fj=.8,b=(-40,52),ba=200,bj=.5),Q(f=(38,58),fa=-10,fj=.4)]
death=[Q(f=(26,72),fa=-50,fj=1.2,b=(-34,64),ba=230,bj=1.1),Q(f=(46,46),fa=20,fj=1,b=(-56,38),ba=170,bj=.9,dead=.6,t=1),Q(f=(66,20),fa=36,fj=.8,b=(-66,16),ba=150,bj=.8,dead=.9,t=2),Q(f=(70,11),fa=12,fj=.6,b=(-70,10),ba=170,bj=.6,dead=1,t=2),Q(f=(71,10),fa=8,fj=.5,b=(-71,9),ba=172,bj=.5,dead=1,t=2)]
ANIMS=dict(idle=(5,1,idle),walk=(9,1,walk),bite=(8,0,bite),back=(8,0,back),curl=(7,0,curl),wheel=(16,1,wheel),dizzy=(7,1,dizzy),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'twin_serpent',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],bite[2],bite[3],back[2],back[3],curl[1],wheel[0],wheel[3],dizzy[0],death[1],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
