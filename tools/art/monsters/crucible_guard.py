"""るつぼ頭の番人（forge_guard）。鋳鉄でできた大きな人形。頭が、とけた鉄の入った るつぼ になっている。左手は くさりでつながった金とこ。
_1 は頭の鉄をこぼして空になったあと（軽くなって速い）。動きは scripts/enemies/forge_guard.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=220,150,138,92
IRON=(104,104,116);IROND=(48,42,52);RUST=(128,66,42);BLK=(8,5,8);FIRE=(255,120,30);YEL=(255,232,140);RED=(190,40,20);EDGE=(224,220,216);BRS=(160,118,60)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=36,lean=15,nfx=-13,nfy=0,ffx=15,ffy=0,ca=100,ce=30,ha=70,he=30,hd=0,full=1,pour=0,av=None,fire=.7)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def anvil(A,o,an=0,s=1.):
    c,z=math.cos(math.radians(an))*s,math.sin(math.radians(an))*s;K=lambda u,v:(o[0]+u*c-v*z,o[1]+u*z+v*c)
    A.put(IRON,polys=[[K(-13,-9),K(10,-9),K(23,-7),K(13,-1),K(6,1),K(5,6),K(11,10),K(11,13),K(-11,13),K(-11,10),K(-5,6),K(-6,1),K(-13,-2)]],rad=3,shade=1.1,blot=.5,blotc=RUST,grit=.25,drop=.6);A.tint(EDGE,.7,[[P(K(-12,-8.6),.6),P(K(10,-8.6),.6),P(K(21,-7),.3)]],blur=.15)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));full=p['full'];fr=p['fire']
    I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.55,blotc=RUST,grit=.2,drop=.55),**k))
    def rivet(*q): [A.put(EDGE,[[P(z,.9)]*2],rad=.7,drop=.4,shade=.85) for z in q]
    def joint(q,r,sh=1): A.put(BLK,[[P(q,r)]*2],rad=1,drop=0);A.tint(FIRE,min(1,fr*1.1)*sh,[[P(q,r*.8)]*2],blur=.8);A.tint(YEL,min(1,fr*.8)*sh,[[P(q,r*.35)]*2],blur=.5)
    def leg(fx,fy,far):
        sh=.5 if far else 1;ft=(hip[0]+fx,min(G-3,G-3-fy));o=(hip[0]+(6 if far else -6),hip[1]);k=ik(o,ft,18,19,-1);joint(k,4.4,sh);I([[P(o,7),P(mid(o,k,.72),6.2)]],sh=sh);I([[P(mid(k,ft,.18),5.4),P(mid(k,ft,.6),6.4),P(ft,5.6)]],sh=sh);I([[P(add(k,(1.4,-2)),4),P(add(k,(2,1)),3.4)]],sh=sh*1.1,rad=2.4);I(polys=[[add(ft,(-8,3)),add(ft,(-7,-3)),add(ft,(5,-4)),add(ft,(12,0)),add(ft,(13,3))]],sh=sh,rad=2.4);rivet(add(ft,(-4,-1)),add(ft,(4,-1.4)))
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,19);b=an-el;h=X(e,b,17);joint(e,4,sh);I([[P(s,6.4),P(mid(s,e,.72),5.6)]],sh=sh);I([[P(mid(e,h,.22),5),P(mid(e,h,.6),7),P(h,6)]],sh=sh);A.put(BRS,[[P(X(mid(e,h,.85),b+90,6),1.2),P(X(mid(e,h,.85),b-90,6),1.2)]],rad=1,shade=sh,blot=.4,blotc=RUST);return X(h,b,5),b
    s1,s2=T(12,34),T(-12,36)
    # 奥のうで：くさりと金とこ
    h,b=arm(s1,p['ha'],p['he'],True);I([[P(h,5),P(X(h,b,3),4.4)]],sh=.6);o=p['av'];o=(CX+o[0],G-o[1]) if o else (h[0]+3,min(G-14,h[1]+20))
    n=max(2,int(math.hypot(o[0]-h[0],o[1]-h[1])/4))
    for i in range(n): z=mid(h,(o[0],o[1]-8),i/n);z2=mid(h,(o[0],o[1]-8),(i+1)/n);A.put(IRON,[[P(z,1.7 if i%2 else 1),P(z2,1.7 if i%2 else 1)]],rad=1,shade=1.1 if i%2 else .7,blot=.5,blotc=RUST)
    leg(p['ffx'],p['ffy'],True)
    anvil(A,o,p.get('avr',0),.95)
    leg(p['nfx'],p['nfy'],False)
    # 胴：たるのような鋳物
    I([[P(T(0,0),10),P(T(0,5),10)]],rad=6,sh=.9);I(polys=[[T(-13,6),T(-18,18),T(-17,32),T(-10,40),T(10,40),T(18,31),T(19,18),T(13,6)]],rad=9);I([[P(T(-13,7),2),P(T(0,5.4),2.2),P(T(13,7),2)],[P(T(-17.6,24),1.6),P(T(0,21),1.8),P(T(18.6,24),1.6)]],rad=1.6,sh=1.08);rivet(*[T(u,24-(1-(u/18)**2)*3+3.4) for u in(-14,-7,0,7,14)])
    for k in range(3): y=17-k*3.6;A.put(BLK,polys=[[T(-3,y),T(13,y),T(13,y-1.8),T(-3,y-1.8)]],rad=.6,drop=0);A.tint(FIRE,min(1,fr),[[P(T(-1,y-.9),.9),P(T(11,y-.9),.9)]],blur=.5);A.tint(YEL,min(1,fr*.8),[[P(T(3,y-.9),.4),P(T(9,y-.9),.4)]],blur=.2)
    for q in((T(-9,38),T(-12,30),T(-9,25)),(T(8,38),T(6,32),T(10,27))): A.tint(IROND,.9,[[P(z,.6) for z in q]],blur=.15);A.tint(FIRE,.7*fr,[[P(z,.35) for z in q]],blur=.2)
    # 頭：るつぼ
    q=math.radians(p['hd']+p['lean']*.3);o=T(6,40);R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q))
    I([[P(R(-6,1),2.4),P(R(0,2),3),P(R(6,1),2.4)]],rad=2,sh=.8);I(polys=[[R(-8,0),R(-13,-8),R(-14,-20),R(14,-20),R(13,-8),R(8,0)]],rad=6,sh=1.05);A.put(BLK,polys=[[R(13*math.cos(t),-20+3.2*math.sin(t)) for t in np.linspace(0,6.2,20)]],rad=1,drop=0)
    if full: A.put(FIRE,polys=[[R(11.4*math.cos(t),-20+2.4*math.sin(t)) for t in np.linspace(0,6.2,20)]],rad=1.4,shade=1.5,drop=0);A.tint(YEL,.9,[[P(R(-6,-20),1.2),P(R(6,-20.4),1.4)]],blur=.6)
    else: A.tint(RED,.6,[[P(R(-6,-19),1),P(R(6,-19),1)]],blur=.8)
    I([[P(R(13.6*math.cos(t),-20+3.4*math.sin(t)),1.5) for t in np.linspace(-.1,3.3,12)]],rad=1.2,sh=1.15);I(polys=[[R(11,-21),R(19,-20),R(12,-16)]],rad=1.4,sh=1.1)
    for s in(-1,1): I(polys=[[R(12*s,-17),R(22*s,-25),R(14*s,-10)]],rad=1.4,sh=.95)
    # 顔：とけて流れた うつろな目と、耳まで さけた ひび割れの口
    for x,y,w,l in((-3.4,-12,3.,6),(8.6,-12.6,3.2,5)):
        A.put(BLK,polys=[[R(x-w,y-1),R(x-w*.2,y-3.4),R(x+w,y-1.6),R(x+w*.8,y+2.6),R(x+w*.3,y+l),R(x-w*.3,y+l*.7),R(x-w*.8,y+2.6)]],rad=.8,drop=0);A.tint(FIRE,.85,[[P(R(x,y),.9),P(R(x,y+l*.6),.5)]],blur=.5);A.tint(YEL,1,[[P(R(x+.3,y-.6),.7)]*2],blur=.2)
    A.put(BLK,polys=[[R(1,-6),R(5,-6.4),R(7.4,-3),R(7,2),R(4,5),R(.6,3.4),R(-1,-1)]],rad=.8,drop=0);A.tint(FIRE,.8,[[P(R(3.4,1),1.6),P(R(3.6,3),1.4)]],blur=.8);A.tint(YEL,.8,[[P(R(3.6,2.6),.8)]*2],blur=.4)
    for u,l in((.6,3),(3,4.4),(5.6,2.6)): I([[P(R(u,-6),.8),P(R(u+.2,-6+l),.4)]],rad=.6,drop=0,sh=1.1)
    A.tint(IROND,.8,[[P(R(-7,-7),.6),P(R(-11,-11),.4)],[P(R(3,-17),.5),P(R(2.4,-9),.4)]],blur=.2)
    if full:
        for u,l in((-9,9),(5,5),(12.4,11)): A.tint(FIRE,1,[[P(R(u,-19),1.3),P(R(u*1.02,-19+l),.9)]],blur=.4);A.tint(YEL,.9,[[P(R(u,-19),.5),P(R(u,-19+l*.7),.35)]],blur=.15)
    # こぼれる鉄
    if p['pour']:
        s=R(18,-20);t=p['pour'];g=(s[0]+20,G-3);ql=[P(s,2.6),P((s[0]+8,s[1]+4),3.2),P((s[0]+15,mid(s,g,.4)[1]),3.6),P((g[0]-2,mid(s,g,min(1,t))[1]),4)];A.put(FIRE,[ql],rad=2.4,shade=1.35,drop=0);A.tint(YEL,.95,[[(x,y,r*.45) for x,y,r in ql]],blur=.6)
        if t>=1: A.put(FIRE,[[P((g[0]-18,G-2.4),1.6),P((g[0],G-3.6),3.4),P((g[0]+22,G-2.4),1.4)]],rad=2,shade=1.3,drop=0);A.tint(YEL,.9,[[P((g[0]-8,G-3.4),1),P((g[0]+10,G-3),1)]],blur=.7)
    # 手前のうで：大きなこぶし
    h,b=arm(s2,p['ca'],p['ce'],False);I([[P(h,7),P(X(h,b,5),6.6)]],rad=4.6,sh=1.08);[I([[P(X(X(h,b,9),b-90,v),2.6)]*2],rad=2,sh=1.1) for v in(-5,0,5)];I([[P(add(s2,(-2,-1)),8),P(add(s2,(2,1)),7.4)]],rad=5,sh=1.05);rivet(add(s2,(-3,-4)),add(s2,(4,-3)))
    im=A.finish((1.02,1.,1.),lift=.42);r=np.random.RandomState(int(p['h']*7)%97)
    if full:
        for i in range(7): z=R(0,-22);px(im,(z[0]+r.randint(-12,14),z[1]-r.randint(0,18)),[(255,160,50),(255,230,130),(220,60,20)][i%3])
    return Image.fromarray(im,'RGBA')
def seq(fu):
    L=lambda **k:Q(**dict(dict(full=fu,fire=.7 if fu else .35),**k));idle=[L(h=36+[0,.5,.9,.5][i]) for i in range(4)];walk=[]
    for i in range(8): t=i/8*2*math.pi;walk.append(L(nfx=1+math.cos(t)*13,nfy=max(0,math.sin(t))*5,ffx=1-math.cos(t)*13,ffy=max(0,-math.sin(t))*5,h=35+abs(math.sin(t))*1.8,lean=(16 if fu else 22)+math.sin(t)*2,ca=100+math.sin(t)*14,ha=70-math.sin(t)*10))
    p0=L(lean=-10,ca=150,ce=70,x=-5,h=35,ha=40);p1=L(lean=26,ca=14,ce=6,x=8,h=31,nfx=-19,ffx=20,ha=110);pun=[L(ca=130,ce=50),p0,p0,p0,p1,p1,dict(p1,ca=24),idle[0]]
    hu=[L(lean=-12,h=35,ca=60,ha=30,x=-4,hd=-10)]*2
    return idle,walk,pun,hu
idle,walk,punch,hurt=seq(1);idle1,walk1,punch1,hurt1=seq(0)
v0=Q(lean=-12,ha=-120,he=20,av=(-30,110),avr=-60,x=-4,h=37,ca=80);v1=Q(lean=24,ha=30,he=0,av=(78,14),avr=0,x=6,h=31,nfx=-18,ffx=18,ca=120);anv=[Q(ha=20,he=0,av=(30,30)),v0,v0,v0,dict(v0,h=38),v1,v1,v1,Q(ha=60,av=(40,14))]
o0=Q(lean=-8,h=37,hd=-14,ca=60,ce=80,ha=20,he=60);o1=Q(lean=24,h=33,hd=44,ca=50,ce=60,ha=30,he=40,nfx=-18,ffx=17,av=(20,14));pour=[o0,o0,o0,dict(o1,pour=.5),dict(o1,pour=1),dict(o1,pour=1),dict(o1,pour=1),dict(o1,full=0,pour=0),dict(Q(lean=10,hd=10),full=0)]
kneel=[Q(lean=20,h=18,nfx=-18,ffx=16,ffy=0,hd=24,ca=70,ce=0,ha=70,he=0,av=(44,14),full=0,fire=.25+.1*i) for i in(0,1)]
death=[hurt[0],dict(kneel[0],full=1),Q(lean=50,h=17,nfx=-26,ffx=8,hd=40,ca=40,ce=0,ha=50,he=0,av=(60,14),pour=0,full=0,fire=.4),Q(lean=80,h=16,nfx=-30,ffx=-18,hd=30,ca=20,ce=0,ha=20,he=0,av=(70,14),x=-14,full=0,fire=.2),Q(lean=84,h=15,nfx=-30,ffx=-18,hd=34,ca=20,ce=0,ha=20,he=0,av=(70,14),x=-14,full=0,fire=0)]
ANIMS=dict(idle=(4,1,idle),walk=(7,1,walk),punch=(10,0,punch),anvil=(10,0,anv),pour=(8,0,pour),kneel=(3,1,kneel),hurt=(8,0,hurt),death=(6,0,death),idle_1=(5,1,idle1),walk_1=(11,1,walk1),punch_1=(12,0,punch1),anvil_1=(11,0,[dict(p,full=0,fire=.35) for p in anv]),hurt_1=(8,0,hurt1))
def save(): sheet(os.path.join(HERE,'..','..','..'),'crucible_guard',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],p_ if 0 else punch[2],punch[4],v0,v1,o0,pour[4],kneel[0],idle1[0],walk1[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
