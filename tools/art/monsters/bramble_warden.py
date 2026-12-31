"""いばら磔の番人（w3_thorn いばらの番人）。いばらに しばりつけられて死んだ騎士。いばらが 足になり、うでになって、死体をはこんでいる。
目と胸から 赤いばらが咲く。動きは scripts/enemies/bramble_warden.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=300,176,162,130
VI=(84,104,66);VID=(26,32,30);VIL=(150,160,90);TH=(196,176,130);AR=(124,122,132);ARD=(38,36,50);RUST=(130,76,52);SK=(176,160,140);SKD=(80,60,72);RO=(206,34,56);ROD=(84,8,32);LE=(70,112,60);LED=(22,40,34);BLK=(6,6,12);CL=(112,34,44);CLD=(36,12,26);BLO=(150,20,30)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=58,lean=0.,t=0.,wp=[(20,-18),(34,-2),(40,24),(34,44)],lp=None,cl=0.,hd=20.,bl=1.,j=.2,dead=0.,sq=0.)
def Q(**k): d=dict(D);d.update(k);return d
def vine(A,pts,r0,r1,sh=1,th=1,seed=0,leaf=1):
    L=spline(pts,8);n=len(L);A.put(VI,[[P(q,r0+(r1-r0)*i/(n-1)) for i,q in enumerate(L)]],rad=max(1.4,r0*.7),shade=sh,blot=.55,blotc=VID,grit=.24,drop=.55);d=0
    for i in range(1,n):
        d+=math.hypot(L[i][0]-L[i-1][0],L[i][1]-L[i-1][1])
        if d>7:
            d=0;an=math.degrees(math.atan2(L[i][1]-L[i-1][1],L[i][0]-L[i-1][0]));s=1 if (i+seed)%2 else -1;r=r0+(r1-r0)*i/(n-1);b=X(L[i],an+90*s,r*.7);A.put(TH,[[P(b,1.5),P(X(b,an+60*s,5.4*th),.35)]],rad=.8,shade=sh,drop=.3)
            if leaf and (i*7+seed)%5==0: e=X(b,an-70*s,8);A.put(LE,[[P(b,1),P(mid(b,e,.5),3),P(e,.6)]],rad=1.6,shade=sh,blot=.5,blotc=LED,drop=.35)
def rose(A,o,s,sh=1):
    for z in range(6): A.put(RO,[[P(X(o,z*60+20,3.4*s),2.7*s)]*2],rad=1.8*s,shade=sh*(.82+.1*(z%3)),blot=.4,blotc=ROD,drop=.35)
    for z in range(4): A.put(RO,[[P(X(o,z*90+50,1.5*s),1.9*s)]*2],rad=1.2*s,shade=sh*1.08,blot=.4,blotc=ROD,drop=.3)
    A.put(ROD,[[P(o,1.1*s)]*2],rad=.6,drop=.1)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));cl=p['cl'];bk=R(-8,-26);dd=p['dead']
    def leg(dx,ph,sh,r):   # いばらの足
        mv=p['lp'] is not None;q=(p['lp'] or 0)+ph;f=(CX+p['x']+dx+(11*math.cos(q) if mv else 0),G-1-(max(0,9*math.sin(q)) if mv else 0));k=(mid(bk,f,.5)[0]+dx*.5,min(bk[1]-10+abs(dx)*.1,f[1]-30));vine(A,[bk,(mid(bk,k,.6)[0],k[1]-4),k,(f[0]+dx*.12,f[1]-18),f],r,1.6,sh,1,int(dx))
        for z in(-1,0,1): A.put(VI,[[P(f,1.8),P(add(f,(z*6,1)),.6)]],rad=1,shade=sh*.9,drop=.2)
    leg(-46,0,.6,4.4);leg(30,2.2,.6,4.2)
    # うしろの うで（しばられて ひろげている）
    def limb(s,e,h,sh):
        A.put(AR,[[P(s,5.4),P(e,4.4)]],rad=3.6,shade=sh,blot=.55,blotc=RUST,grit=.3,drop=.5);A.put(SK,[[P(e,3.4),P(h,2.6)]],rad=2.2,shade=sh,blot=.5,blotc=SKD,drop=.4);A.put(AR,[[P(mid(e,h,.15),4.4),P(mid(e,h,.7),3.6)]],rad=2.6,shade=sh,blot=.5,blotc=ARD,drop=.4)
        for z in range(4): A.put(SK,[[P(h,1.6),P(X(h,60+z*22+6*w,7),.7)]],rad=1,shade=sh,drop=.3)
    c2=1-cl;limb(R(-9,-32),R(-26*c2-10*cl,-38*c2-20*cl),R(-42*c2-2*cl,-34*c2-8*cl),.7)
    vine(A,[bk,R(-20,-46),R(-44*c2-14*cl,-42*c2-24*cl),R(-46*c2-6*cl,-26*c2-10*cl)],3.4,1.6,.75)
    # 足（ぶらさがる）
    for x,sh in((4,.7),(-4,1.)):
        k=R(x+2+2*w,16);f=(k[0]-3+3*w,min(G-4,k[1]+16));A.put(AR,[[P(R(x,2),5.6),P(k,4.6)]],rad=3.6,shade=sh,blot=.55,blotc=RUST,grit=.3,drop=.5);A.put(AR,[[P(k,4.6),P(f,3.6)],[P(f,3.4),P(add(f,(7,4)),2.2)]],rad=2.8,shade=sh,blot=.55,blotc=ARD,grit=.3,drop=.5)
    # 胴
    A.put(CL,polys=[[R(-11,-2),R(11,-2),R(14+w,16),R(7,11),R(2+w,22),R(-5,12),R(-13+w,18)]],rad=2.4,blot=.5,blotc=CLD,lines=.5,ang=85,drop=.5)
    A.put(AR,[[P(R(0,-2),9),P(R(1,-16),10.4),P(R(1,-30),12)]],rad=8,blot=.5,blotc=RUST,grit=.3,drop=.6);A.tint(ARD,.7,[[P(R(-10,-14),1),P(R(12,-13),1)],[P(R(-9,-6),1),P(R(10,-5),1)]],blur=.6)
    A.put(BLK,polys=[[R(1,-34),R(9,-30),R(8,-20),R(2,-19),R(-1,-26)]],rad=1,drop=0)
    # 頭
    hd=R(5,-44);hn=math.radians(p['hd']);V=lambda u,v:(hd[0]+u*math.cos(a+hn)-v*math.sin(a+hn),hd[1]+u*math.sin(a+hn)+v*math.cos(a+hn));A.put(SK,[[P(R(1,-34),4),P(hd,4)]],rad=2.6,shade=.8,drop=.4)
    A.put(SK,[[P(V(0,-2),7.4),P(V(3,4),5.4)]],rad=5.4,blot=.55,blotc=SKD,grit=.18,drop=.55);A.put(AR,[[P(V(-6,-1),5),P(V(-2,-8),5.4),P(V(6,-7),3)]],rad=4,blot=.5,blotc=RUST,grit=.3,drop=.5)
    for z in range(9): q=V(-8+z*2,-5.6+.05*(z-4)**2);A.put(TH,[[P(q,1.3),P(X(q,-150+z*16+math.degrees(a+hn),6),.4)]],rad=.8,drop=.3)
    A.put(VI,[[P(V(-8,-5),2),P(V(0,-6.6),2),P(V(8,-4.6),1.8)]],rad=1.4,blot=.5,blotc=VID,drop=.4)
    A.put(BLK,[[P(V(6.8,-.6),1.6)]*2,[P(V(4,5.6),1.4),P(V(4.4,7+4*p['j']),1.6+p['j'])]],rad=.5,drop=0);A.put(BLO,[[P(V(2,1),.9),P(V(2.4,8),.5)],[P(V(6.8,1),.7),P(V(7,7),.4)]],rad=.5,drop=0)
    b=p['bl'];rose(A,V(1.4,-1),.62*b);rose(A,R(4,-26),1.25*b);A.put(VI,[[P(V(4,5),1),P(V(8,10),.9),P(V(7,15+w),.6)]],rad=.7,drop=.2)
    # しばる いばら
    vine(A,[R(-13,-30),R(0,-22),R(13,-26)],2.4,2,1,1,1,0);vine(A,[R(-11,-12),R(2,-8),R(12,-14)],2.4,2,1,1,2,0)
    leg(-24,3.6,1.,4.6);leg(48,5.4,1.,4.2)
    limb(R(9,-31),R(24*c2+14*cl,-40*c2-22*cl),R(38*c2+6*cl,-44*c2-10*cl),1.)
    rose(A,R(-14,-38),.8*b);rose(A,R(-38*c2-8*cl,-38*c2-28*cl),.62*b,.85)
    # むちの うで
    s=R(10,-34);vine(A,[s]+[(s[0]+x,s[1]+y) for x,y in p['wp']],4.6,1.1,1.05,1.25,3)
    if cl>0:   # とじた いばらのかご
        for z in range(7):
            u=z*51+20*w;r=(34+4*(z%3))*cl;c0=R(1,-18);vine(A,[X(c0,u,r),X(c0,u+70,r*1.12),X(c0,u+140,r)],3.4*cl,2.4*cl,.9+.05*(z%4),1.5,z,z%2)
        for z in range(5): rose(A,X(R(1,-18),z*72+30,30*cl),.7*cl)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
sway=lambda u:[(20,-16+3*S(u)),(36+3*S(u+1),2),(42+4*S(u+1.6),26),(34+5*S(u+2.2),46)]
idle=[Q(t=c(i,4),h=58+1.6*S(c(i,4)),wp=sway(c(i,4)),hd=20+4*S(c(i,4))) for i in range(4)];walk=[Q(t=c(i,6),lp=c(i,6),h=58+2.4*S(c(i,6)*2),wp=sway(c(i,6)),lean=4+2*S(c(i,6)),hd=26+6*S(c(i,6))) for i in range(6)]
whip=[Q(lean=-6,wp=[(0,-34),(-26,-46),(-54,-36),(-70,-14)],hd=6),Q(lean=-10,wp=[(-4,-36),(-32,-50),(-64,-42),(-84,-18)],hd=0,t=1,j=.7,x=-4),Q(lean=-11,wp=[(-4,-36),(-33,-51),(-66,-44),(-88,-20)],hd=0,t=1.4,j=.8,x=-5),Q(lean=10,wp=[(24,-22),(56,-6),(92,20),(126,46)],hd=30,t=2,j=1,x=8),Q(lean=12,wp=[(24,-4),(58,18),(94,44),(132,55)],hd=34,t=3,j=.8,x=9),Q(lean=5,wp=[(24,-6),(46,16),(64,42),(84,56)],hd=26,t=4)]
root=[Q(lean=-4,wp=[(16,-30),(26,-44),(38,-50),(44,-44)],hd=0,j=.8,bl=1.1),Q(lean=10,h=52,wp=[(20,-4),(32,20),(36,44),(36,60)],hd=36,j=1,t=1,bl=1.2),Q(lean=12,h=50,wp=[(20,0),(31,24),(35,48),(35,66)],hd=38,j=1,t=2,bl=1.3)]
close=[Q(cl=.6,wp=[(14,-6),(20,10),(12,24),(0,28)],h=54,hd=36),Q(cl=1.,wp=[(12,4),(16,16),(6,26),(-6,24)],h=52,hd=44,t=1),Q(cl=1.,wp=[(12,4),(16,16),(6,26),(-6,24)],h=52.8,hd=44,t=2)];burst=[Q(cl=1.4,wp=[(20,-20),(44,-40),(62,-52),(78,-58)],h=60,hd=-10,j=1.3,bl=1.6,t=1),Q(cl=1.6,wp=[(22,-18),(50,-34),(74,-40),(94,-42)],h=60,hd=-14,j=1.3,bl=1.7,t=2),Q(cl=.5,wp=sway(1),h=58,hd=10,bl=1.2,t=3)]
hurt=[Q(lean=-14,hd=-24,j=1,x=-5,wp=[(10,-20),(20,-10),(22,14),(12,34)]),Q(lean=-6,hd=-6,j=.6,x=-2)]
death=[Q(lean=-16,hd=-30,j=1.3,h=60,bl=1.5),Q(lean=14,hd=40,h=40,j=1,t=1,bl=.8,wp=[(18,6),(36,26),(56,38),(78,40)],dead=.7),Q(lean=40,hd=30,h=26,j=.8,t=2,bl=.6,wp=[(18,10),(40,20),(62,24),(86,24)],dead=1),Q(lean=76,hd=10,h=13,j=.7,t=2,bl=.5,wp=[(16,6),(40,8),(62,10),(84,10)],dead=1),Q(lean=78,hd=10,h=12,j=.7,t=2,bl=.5,wp=[(16,6),(40,8),(62,10),(84,10)],dead=1)]
ANIMS=dict(idle=(5,1,idle),walk=(8,1,walk),whip=(7,0,whip),root=(6,0,root),close=(8,0,close),burst=(9,0,burst),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'bramble_warden',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],whip[2],whip[3],root[2],close[1],burst[1],hurt[0],death[3]]
        o=Image.new('RGB',(W*3*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
