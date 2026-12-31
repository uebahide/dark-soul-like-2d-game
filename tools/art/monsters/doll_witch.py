"""わら人形の魔女（w3_witch 森の魔女）。さかさまの首をかしげた、やせた老婆。頭の枝に わら人形をいくつも つるし、かなづちと くぎで のろう。
木の葉になって消える。動きは scripts/enemies/doll_witch.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=176,152,140,82
CK=(96,88,58);CKD=(30,34,30);CKL=(150,138,80);LF=(150,96,44);LFD=(60,34,28);SK=(196,184,160);SKD=(92,72,80);HR=(206,204,196);HRD=(104,104,112);BR=(112,84,58);BRD=(40,30,30);ST=(186,160,96);STD=(84,58,40);IR=(140,146,160);IRD=(48,50,64);BLK=(6,6,12);EY=(255,196,90);RD=(176,36,44);SH=(56,46,48);SHD=(18,18,26)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=50,lean=10.,t=0.,lp=None,rh=(22,-10),ra=-50.,tool='sickle',lh=(16,4),doll=0,hd=0.,j=.2,nail=0,sq=0.,fade=0.)
def Q(**k): d=dict(D);d.update(k);return d
def doll(A,o,s=1,sh=1,an=0,red=1):
    R=lambda x,y:(o[0]+(x*math.cos(an)-y*math.sin(an))*s,o[1]+(x*math.sin(an)+y*math.cos(an))*s)
    A.put(ST,[[P(R(-6,1),1.7*s),P(R(6,1),1.7*s)],[P(R(0,-1),2.6*s),P(R(0,6),2.9*s)],[P(R(-1,6),1.9*s),P(R(-3.4,12),1.5*s)],[P(R(1,6),1.9*s),P(R(3.4,12),1.5*s)],[P(R(0,-5),3.2*s)]*2],rad=1.8*s,shade=sh,blot=.45,blotc=STD,grit=.35,lines=.4,ang=80,drop=.45)
    A.put(IR,[[P(R(1,2),.9*s),P(R(7,-3),.7*s)]],rad=.5,drop=.2);A.put(BLK,[[P(R(1.6,-5.4),.8*s)]*2,[P(R(-1.4,-5.4),.8*s)]*2],rad=.3,drop=0)
    if red: A.tint(RD,.95,[[P(R(-3,-1.6),.8*s),P(R(3,-1.6),.8*s)],[P(R(-2.6,4),.7*s),P(R(2.6,4),.7*s)]],blur=.3)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a))
    mv=p['lp'] is not None
    # 足（鳥のように細い）
    for d,ph,sh in((8,math.pi,.65),(-7,0,.9)):
        q=(p['lp'] or 0)+ph;f=(CX+p['x']+d+(10*math.cos(q) if mv else 0),G-2-(max(0,6*math.sin(q)) if mv else 0));k=(mid(R(d*.6,0),f,.5)[0]+6,mid(R(d*.6,0),f,.5)[1]);A.put(SK,[[P(R(d*.6,0),4),P(k,3),P(f,2)]],rad=2,shade=sh,blot=.5,blotc=SKD,drop=.4)
        for z in(-5,3,8): A.put(SK,[[P(f,1.7),P(add(f,(z,1.6)),.7)]],rad=1,shade=sh,drop=.3)
    # うしろの うで（人形を持つ手）
    s=R(-4,-34);e=(s[0]+p['lh'][0]*.5-4,s[1]+p['lh'][1]*.5+9);hL=(s[0]+p['lh'][0],s[1]+p['lh'][1])
    def arm(s,e,h,sh):
        A.put(SK,[[P(mid(s,e,.6),2.6),P(e,2.6),P(h,2)]],rad=1.8,shade=sh,blot=.5,blotc=SKD,drop=.4);A.put(CK,[[P(s,6),P(mid(s,e,.7),5),P(mid(e,h,.25),4.6)]],rad=3.4,shade=sh,blot=.55,blotc=CKD,grit=.3,drop=.5)
        A.put(CK,polys=[[mid(s,e,.5),mid(e,h,.35),(mid(e,h,.2)[0]-3+w,e[1]+13),(e[0]-5,e[1]+8)]],rad=1.6,shade=sh*.85,blot=.55,blotc=CKD,grit=.3,drop=.4)
        for z in range(4): A.put(SK,[[P(h,1.5),P(X(h,20+z*26,6),.6)]],rad=.9,shade=sh,drop=.3)
    arm(s,e,hL,.72)
    if p['doll']: doll(A,(hL[0]+4,hL[1]-2),1.25,1.)
    if p['nail']: A.put(IR,[[P((hL[0]+5,hL[1]-1),1.4),P((hL[0]+17,hL[1]-7),1.6)]],rad=.9,blot=.3,blotc=IRD,drop=.3);A.put(IR,[[P((hL[0]+16,hL[1]-10),1.5),P((hL[0]+18.5,hL[1]-4),1.5)]],rad=.8,drop=.2)
    # みの（木の葉と 皮のきれ）
    hem=G-8+p['sq'];A.put(CK,polys=[[R(-9,-38),R(9,-38),R(14,-20),(o[0]+17+2*w,hem-12),(o[0]+21+2*w,hem),(o[0]+10,hem-6),(o[0]+3,hem+2),(o[0]-6,hem-5),(o[0]-14+w,hem+2),(o[0]-20+w,hem-8),R(-15,-18)]],rad=9,blot=.55,blotc=CKD,grit=.32,lines=.55,ang=84,drop=.6)
    rs=np.random.RandomState(5)
    for r in range(5):
        for z in range(7):
            q=R(-13-r*.8+z*4.4+rs.rand()*3,-32+r*9+rs.rand()*3);c=[LF,CKL,(110,64,40),(128,120,64)][(r*3+z)%4];e=X(q,70+rs.rand()*50+6*w,8);
            if e[1]<G-6: A.put(c,[[P(q,1.2),P(mid(q,e,.5),2.9),P(e,.5)]],rad=1.5,shade=.8+.25*rs.rand(),blot=.45,blotc=LFD,drop=.4)
    # 首と さかさまの頭
    nb=R(4,-37);hd=(nb[0]+16+.12*p['hd'],nb[1]-10+.3*p['hd']);A.put(SK,[[P(nb,4.4),P((nb[0]+5,nb[1]-9),3.4),P((hd[0]-6,hd[1]-6),3.6)]],rad=2.2,blot=.5,blotc=SKD,lines=.4,drop=.5)
    K=lambda x,y:(hd[0]+x*1.32,hd[1]+y*1.32)
    A.put(SK,[[P(K(0,4),9.6),P(K(1,-5),7.4),P(K(3,-9),4)]],rad=6.4,blot=.55,blotc=SKD,grit=.18,drop=.6)
    A.put(HR,[[P(K(-7,5),4.4),P(K(-9+w,15),3),P(K(-7+w,26),.9)],[P(K(-5,9),4),P(K(-3+w,19),2.4),P(K(-2+w,30),.8)],[P(K(1,11),2.8),P(K(2+w,17),1.4),P(K(4+w,25),.6)]],rad=2.6,blot=.4,blotc=HRD,lines=.7,ang=84,drop=.45)
    A.tint(SKD,.7,[[P(K(2,8.6),.7),P(K(8,7),.6)],[P(K(1,-1.6),.7),P(K(4,-3),.6)]],blur=.4)
    A.put(SK,[[P(K(6.4,.6),2.2),P(K(11.5,-2.6),1.4),P(K(12,-4.4),.8)]],rad=1.3,drop=.4)      # 鼻（さかさま）
    for q in(K(5.6,4),K(.4,4.2)): A.put(BLK,[[P(q,3.1)]*2],rad=.8,drop=0);A.put(EY,[[P((q[0]+.7,q[1]+.4),1.3)]*2],rad=.6,shade=1.5,drop=0)
    j=p['j'];A.put((120,24,34),[[P(K(-3.6,-3.6),1.4+.6*j),P(K(1.4,-6-1.4*j),2.6+2.2*j),P(K(6.2,-4.6),1.4+.6*j)]],rad=.9,drop=.2);A.put(BLK,[[P(K(-2.6,-3.9),.7+.6*j),P(K(1.4,-6-1.4*j),1.5+2.2*j),P(K(5.2,-4.8),.7+.6*j)]],rad=.6,drop=0)
    for z in(-1.8,.6,3,5): A.put((230,212,168),[[P(K(z,-3.6-.3*j),1.15),P(K(z,-5-.8*j),.5)]],rad=.6,drop=.15)
    # 頭の枝（しりを上にして 首にしばった木）と つるした人形
    b=(nb[0]-5,nb[1]-6)
    for pts,r in(([(0,0),(-6,-18),(-2,-34),(-10,-48)],3.4),([(-3,-14),(-18,-24),(-24,-38)],2.4),([(-3,-20),(10,-34),(24,-40)],2.4),([(-14,-22),(-30,-22),(-36,-30)],1.8),([(12,-35),(16,-48)],1.6)): A.put(BR,[[P((b[0]+x+.04*y*w*-1,b[1]+y),r*(1-.7*i/len(pts))) for i,(x,y) in enumerate(pts)]],rad=1.8,blot=.5,blotc=BRD,grit=.3,drop=.45)
    for x,y,l,s in((-32,-23,9,.8),(22,-39,8,.85),(-20,-31,18,.7)):
        q=(b[0]+x,b[1]+y);e=(q[0]+3*math.sin(t+x),q[1]+l);A.put(RD,[[P(q,.7),P(e,.7)]],rad=.5,drop=.2);doll(A,(e[0],e[1]+5),s,.9,.12*math.sin(t+x))
    # 前の うで
    s=R(5,-33);hR=(s[0]+p['rh'][0],s[1]+p['rh'][1]);e=(mid(s,hR,.5)[0]-2,mid(s,hR,.5)[1]+7);an=p['ra']
    if p['tool']=='sickle':
        A.put(BR,[[P(X(hR,an+180,8),1.7),P(X(hR,an,13),1.6)]],rad=1.1,blot=.4,blotc=BRD,drop=.4);c0=X(hR,an,13);L=[X(X(c0,an+90,9),an-100+z*22,11) for z in range(9)];A.put(IR,[[P(q,2.6*math.sin(math.pi*(i+1.6)/11)+.3) for i,q in enumerate(L)]],rad=1.4,blot=.45,blotc=(116,70,50),drop=.4)
    elif p['tool']=='hammer':
        A.put(BR,[[P(X(hR,an+180,5),1.7),P(X(hR,an,14),1.6)]],rad=1.1,blot=.4,blotc=BRD,drop=.4);c0=X(hR,an,15);A.put(IR,[[P(X(c0,an-90,6),3.8),P(X(c0,an+90,6),3.8)]],rad=2.2,blot=.5,blotc=IRD,grit=.3,drop=.5)
    arm(s,e,hR,1.)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0
    if p['fade']:   # 木の葉になって ちる
        r=np.random.RandomState(3).rand(H//4+1,W//4+1).repeat(4*HD,0).repeat(4*HD,1)[:H*HD,:W*HD];im[r<p['fade']]=0
    im=Image.fromarray(im,'RGBA')
    if p['fade']:
        B=Parts(W,H);rs=np.random.RandomState(9)
        for z in range(int(34*(1.2-abs(p['fade']-.6)))): an=rs.rand()*360;l=12+rs.rand()*(26+30*p['fade']);q=(CX+p['x']+math.cos(an)*l*.9,G-50+math.sin(an)*l*1.2);u=rs.rand()*360;B.put([LF,CKL,(170,70,40)][z%3],[[P(q,.8),P(X(q,u,3.4),2.4),P(X(q,u,7),.5)]],rad=1.2,blot=.4,blotc=LFD,drop=.2)
        im.alpha_composite(Image.fromarray(B.finish((1.,1.,1.02),lift=.42),'RGBA'))
    return im
c=lambda i,n:i*math.tau/n;S=math.sin
idle=[Q(t=c(i,4),h=50+S(c(i,4)),rh=(22,-8+S(c(i,4))),lh=(14,8),hd=5*S(c(i,4))) for i in range(4)];walk=[Q(t=c(i,4),lp=c(i,4),h=49+2*abs(S(c(i,4))),lean=15,rh=(22,-6),lh=(14,10)) for i in range(4)]
slash=[Q(lean=-4,rh=(-8,-30),ra=-140,j=.7,x=-3),Q(lean=-7,rh=(-14,-34),ra=-155,j=.9,x=-5,t=1),Q(lean=-7,rh=(-15,-34),ra=-157,j=.9,x=-5,t=1.4),Q(lean=26,rh=(32,6),ra=20,j=1,x=8,t=2),Q(lean=22,rh=(24,18),ra=60,j=.5,x=7,t=3)]
throw=[Q(lean=-6,rh=(-16,-20),ra=-170,j=.6,x=-3),Q(lean=-9,rh=(-20,-20),ra=-175,j=.8,x=-5,t=1),Q(lean=22,rh=(34,-10),ra=0,tool='',j=1,x=5,t=2)]
curse=[Q(lean=2,lh=(26,-20),doll=1,nail=1,tool='hammer',rh=(4,-26),ra=-110,j=.4),Q(lean=-4,lh=(27,-22),doll=1,nail=1,tool='hammer',rh=(0,-34),ra=-120,j=.8,t=1),Q(lean=8,lh=(25,-17),doll=1,nail=1,tool='hammer',rh=(30,-22),ra=-60,j=1.1,t=2)]
gone=[Q(fade=.3,t=1,j=.8),Q(fade=.62,t=2,j=.8),Q(fade=.9,t=3,j=.8)]
tired=[Q(h=42,lean=34,sq=2,rh=(16,22),ra=80,lh=(8,24),hd=22+3*(i%2),j=.6+.3*(i%2),t=i*2.) for i in range(2)];hurt=[Q(lean=-16,x=-5,rh=(16,-24),ra=-90,lh=(20,-16),hd=-20,j=1.1,t=1),Q(lean=-4,x=-3,j=.6,t=2)]
death=[Q(lean=-20,x=-5,h=50,rh=(18,-30),tool='',lh=(20,-24),hd=-26,j=1.3),Q(lean=30,h=38,sq=4,rh=(18,20),tool='',lh=(10,24),hd=20,j=1,t=1,fade=.18),Q(lean=48,h=26,sq=5,rh=(20,20),tool='',lh=(14,20),hd=24,j=1,t=2,fade=.5),Q(lean=52,h=20,sq=5,rh=(20,18),tool='',lh=(14,18),hd=24,j=1,t=3,fade=.85)]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),slash=(7,0,slash),throw=(6,0,throw),curse=(5,0,curse),gone=(12,0,gone),tired=(4,1,tired),hurt=(8,0,hurt),death=(6,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'doll_witch',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],slash[2],slash[3],throw[2],curse[1],curse[2],gone[1],tired[0],hurt[0],death[1],death[3]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
