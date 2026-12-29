"""炉腹の鍛冶（smith）。鉄の面が顔にとけついた、煤だらけの大きな鍛冶屋。腹が そのまま炉になっていて、火が燃えている。
_1 は大槌を腹の火で焼いたあと（槌がまっ赤）。動きは scripts/enemies/smith.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=190,128,116,84
SKIN=(112,88,82);SOOT=(40,32,36);IRON=(98,96,104);RUST=(112,62,42);LEA=(92,58,42);LEAD=(40,24,24);BLK=(8,5,8);FIRE=(255,120,30);YEL=(255,226,130);RED=(190,40,20);EDGE=(220,214,206);BONE=(206,190,158)
P=lambda q,r:(q[0],q[1],r)
X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=23,lean=16,nfx=-10,nfy=0,ffx=13,ffy=0,ca=96,ce=30,ha=70,he=30,ka=28,hd=0,hot=0,fire=.8,smk=0,gl=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));fr=p['fire'];hot=p['hot']
    B=lambda t=(),polys=(),sh=1,**k:A.put(SKIN,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.75,blotc=SOOT,grit=.12,drop=.5),**k));I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=2,blot=.5,blotc=RUST,grit=.25,drop=.5),**k))
    def leg(fx,fy,far):
        sh=.5 if far else 1;ft=(hip[0]+fx,min(G-3,G-3-fy));o=(hip[0]+(5 if far else -4),hip[1]);k=ik(o,ft,12,12.4,-1);A.put(LEA,[[P(o,7),P(k,5.4)]],rad=4,shade=sh*.8,blot=.5,blotc=LEAD);A.put(LEA,[[P(k,4.8),P(mid(k,ft,.5),4.6),P(ft,3.8)]],rad=3,shade=sh*.7,blot=.5,blotc=LEAD);I([[P(add(ft,(-3,.4)),3),P(add(ft,(4,.6)),3.1),P(add(ft,(8,1.2)),1.8)]],sh=sh*.8)
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,15);b=an-el;h=X(e,b,15);B([[P(s,6.6),P(mid(s,e,.5),6),P(e,4.4)]],sh=sh);B([[P(e,4.5),P(mid(e,h,.35),5.6),P(h,3.4)]],sh=sh);A.put(LEA,[[P(mid(e,h,.55),5.4),P(mid(e,h,.92),4.2)]],rad=2.6,shade=sh,blot=.5,blotc=LEAD);B([[P(h,4),P(X(h,b,4),3.4)]],sh=sh,rad=2.4);return X(h,b,3),b
    s1,s2=T(11,24),T(-9,27)
    h,b=arm(s1,p['ha'],p['he'],True)      # 左手：火ばさみ
    for q in(-5,5): I([[P(X(h,b+q*3,-3),1),P(X(h,b+q,10),1),P(X(h,b,19),.9)]],sh=.7,rad=.8)
    A.put(FIRE,[[P(X(h,b,19),2.6),P(X(h,b,23),2.4)]],rad=1.6,drop=.2);A.tint(YEL,.9,[[P(X(h,b,20),1.2),P(X(h,b,22),1)]],blur=.5)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    # 胴：せなかが盛り上がり、腹が大きく出ている
    B([[P(T(1,3),12),P(T(4,10),14),P(T(0,22),13),P(T(-5,28),9)]],rad=10);B([[P(T(-12,14),4),P(T(-13,24),5.4),P(T(-8,32),4)]],rad=4,sh=.9)
    for k in range(4): A.put(BONE,polys=[[T(-15+k*1.6,17+k*5),T(-20+k*1.6,21+k*5.4),T(-12.4+k*1.6,21.4+k*5)]],rad=1.2,drop=.4,blot=.4,blotc=SOOT)
    # 前かけ
    A.put(LEA,polys=[[T(-8,2),T(16,3),T(19,-8),T(13,-15),T(4,-13),T(-4,-17),T(-11,-9)]],rad=2.6,lines=.18,ang=86,blot=.6,blotc=LEAD);I([[P(T(-11,1.6),1.5),P(T(2,-1),1.7),P(T(17,2),1.5)]])
    # 腹の炉
    c=T(9,11);R=lambda t,r:(c[0]+r*math.cos(t),c[1]+r*1.02*math.sin(t));A.put(BLK,polys=[[R(t,8.6) for t in np.linspace(0,6.2,18)]],rad=1,drop=0)
    A.tint(RED,min(1,fr*1.1),[[P(c,8)]*2],blur=1.4);A.tint(FIRE,min(1,fr*1.2),[[P(add(c,(0,1.6)),5.6)]*2],blur=1.6);A.tint(YEL,min(1,fr),[[P(add(c,(-2,3)),2),P(add(c,(2.6,3.4)),2.2)]],blur=1)
    for k in range(4): z=-5.4+k*3.6;I([[P((c[0]+z,c[1]-7.6),.9),P((c[0]+z,c[1]+7.8),.9)]],rad=.8,sh=.7)
    I([[P(R(t,9.4),1.7) for t in np.linspace(0,6.3,18)]],rad=1.4,sh=1.05)
    for t in(.5,1.6,2.7,3.8,5.): A.put(EDGE,[[P(R(t,9.4),.8)]*2],rad=.7,drop=.3)
    for q in(((-6,20),(-2,24),(-4,29)),((1,22),(5,25),(8,23)),((-7,8),(-9,13),(-7,17))): A.tint(FIRE,.75*fr,[[P(T(*w),.9) for w in q]],blur=.5);A.tint(YEL,.7*fr,[[P(T(*w),.35) for w in q]],blur=.1)
    # 頭：鉄の面
    q=math.radians(p['hd']+p['lean']*.4);o=T(10,32);R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q))
    B([[P(T(3,28),7),P(R(-1,1),6.4)]],rad=5);B([[P(R(-1,-2),7),P(R(1,2),6.6)]],rad=5);I(polys=[[R(-1,-9),R(6,-8.4),R(9.4,-2),R(8.6,6),R(4,9.6),R(-1,7),R(-2.4,-2)]],rad=3.4)
    A.put(BLK,polys=[[R(2,-3.4),R(9,-2.6),R(9,-.6),R(2,-1)]],rad=.6,drop=0);A.tint(YEL,min(1,.5+fr*.6),[[P(R(4,-2),.8),P(R(8,-1.6),.8)]],blur=.3)
    for k in range(3): A.tint(BLK,.9,[[P(R(4+k*1.8,3),.5),P(R(3.8+k*1.8,6.4),.5)]],blur=.1)
    for u,v in((0,-6),(0,4),(5.6,-7)): A.put(EDGE,[[P(R(u,v),.8)]*2],rad=.6,drop=.3)
    for k in range(5): A.put(SOOT,[[P(R(-4-k*.6,-7+k*3),1.4),P(add(R(-9-k*.8,-7+k*3.6),(-p['smk'],0)),.5)]],rad=1,shade=1.2)
    # 大槌
    e=X(s2,p['ca'],15);bb=p['ca']-p['ce'];h=X(X(e,bb,15),bb,3);k=p['ka'];n=0
    K=lambda u,v,g=p["gl"]:(h[0]+(u+g)*math.cos(math.radians(k))-v*math.sin(math.radians(k)),h[1]+(u+g)*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    while max(K(40,11)[1],K(40,-11)[1],K(27,11)[1],K(27,-11)[1])>G-1 and n<150: k+=1 if math.cos(math.radians(k))<0 else -1;n+=1
    A.put(LEA,[[P(K(-12,0),1.7),P(K(28,0),1.8)]],rad=1.5,blot=.4,blotc=LEAD);hb=[K(26,-12),K(40,-12),K(42,-9),K(41,0),K(42,9),K(40,12),K(26,12),K(25,0)]
    I(polys=[hb],rad=3.4,sh=1.1);I([[P(K(26,-7),1.4),P(K(41,-7),1.4)],[P(K(26,7),1.4),P(K(41,7),1.4)]],rad=1.2);A.tint(EDGE,.6,[[P(K(27,-11),.5),P(K(40,-11),.5)]],blur=.15)
    if hot: A.tint(RED,min(1,hot),polys=[hb],blur=.8);A.tint(FIRE,min(1,hot),[[P(K(33,-9),4),P(K(33,9),4)]],blur=1.4);A.tint(YEL,min(1,hot*.9),[[P(K(38,-9),1.6),P(K(39,0),1.4),P(K(38,9),1.6)]],blur=.9)
    arm(s2,p['ca'],p['ce'],False);I([[P(add(s2,(-2,-1)),6),P(add(s2,(2,1)),5.4)]],rad=4)
    im=A.finish((1.03,.99,.98),lift=.4);r=np.random.RandomState(int(p['smk']*9)+3)
    for i in range(int(4+fr*5+hot*8)): z=(c if i%3 or not hot else K(34,0));px(im,(z[0]+r.randint(-9,12),z[1]-r.randint(4,26)),[(255,150,40),(255,220,110),(220,60,20)][i%3])
    return Image.fromarray(im,'RGBA')
def seq(ht):
    L=lambda **k:Q(**dict(dict(hot=ht),**k));fl=[0,1,2,1]
    idle=[L(h=23+[0,.6,1,.6][i],fire=.7+.12*fl[i],smk=i) for i in range(4)];walk=[]
    for i in range(8): t=i/8*2*math.pi;walk.append(L(nfx=1+math.cos(t)*10,nfy=max(0,math.sin(t))*4,ffx=1-math.cos(t)*10,ffy=max(0,-math.sin(t))*4,h=22+abs(math.sin(t))*1.6,lean=17+math.sin(t)*2,ca=96+math.sin(t)*8,ha=70-math.sin(t)*10,smk=i))
    a0=L(lean=-8,ca=-110,ce=40,ka=-160,x=-4,h=24,ha=40,hd=-10,fire=1.1);a1=L(lean=34,ca=40,ce=0,ka=40,x=8,h=18,nfx=-15,ffx=17,ha=50,he=40,hd=6,fire=1);sm=[L(ca=20,ka=-60),a0,a0,a0,a0,a1,a1,a1,L(lean=24,h=20)]
    s0=L(lean=4,ca=160,ce=-30,ka=170,x=-3,ha=30,hd=8);s1=L(lean=26,ca=10,ce=10,ka=-6,x=6,h=20,nfx=-14,ffx=16,ha=60,he=60);sw=[L(ca=130,ka=130),s0,s0,s0,s1,dict(s1,ca=-20,ka=-40),dict(s1,ca=-20,ka=-40),idle[0]]
    return idle,walk,sm,sw
idle,walk,smash,swing=seq(0);idle1,walk1,smash1,swing1=seq(1)
stoke=[Q(lean=-4,ca=26,ce=6,ka=-170,gl=-10,h=22,hd=20,fire=.9,hot=.1,smk=1)]+[Q(lean=0,ca=28+i%2*3,ce=6,ka=168,gl=-14,h=22,hd=24,fire=1.2+.2*(i%2),hot=.25+i*.18,smk=i) for i in range(5)]
spill=[Q(lean=-14,h=20,ca=60,ka=30,ha=20,hd=-20,fire=1.4,x=-4),Q(lean=34,h=14,nfx=-15,ffx=13,ca=80,ka=20,ha=60,he=40,hd=20,fire=.5),Q(lean=36,h=13.4,nfx=-15,ffx=13,ca=82,ka=20,ha=62,he=40,hd=26,fire=.3),Q(lean=34,h=14,nfx=-15,ffx=13,ca=82,ka=20,ha=60,he=40,hd=22,fire=.4)]
hurt=[Q(lean=-10,h=22,ca=50,ka=-20,ha=20,hd=-16,x=-4,fire=1.1)]*2
death=[hurt[0],Q(lean=30,h=14,nfx=-15,ffx=12,ca=70,ka=20,ha=90,hd=20,fire=.8),Q(lean=62,h=12,nfx=-20,ffx=4,ca=30,ce=0,ka=6,ha=60,hd=20,fire=.5,x=-6),Q(lean=82,h=13,nfx=-22,ffx=-14,ca=20,ce=0,ka=2,ha=30,hd=20,fire=.2,x=-14),Q(lean=84,h=12.6,nfx=-22,ffx=-14,ca=20,ce=0,ka=2,ha=30,hd=24,fire=0,x=-14)]
ANIMS=dict(idle=(5,1,idle),walk=(8,1,walk),smash=(10,0,smash),swing=(11,0,swing),stoke=(6,0,stoke),spill=(5,0,spill),hurt=(8,0,hurt),death=(6,0,death),idle_1=(5,1,idle1),walk_1=(9,1,walk1),smash_1=(10,0,smash1),swing_1=(11,0,swing1))
def save(): sheet(os.path.join(HERE,'..','..','..'),'furnace_smith',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],smash[2],smash[6],swing[2],swing[4],stoke[4],spill[1],idle1[0],smash1[2],smash1[6],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
