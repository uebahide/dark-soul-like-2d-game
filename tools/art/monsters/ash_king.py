"""灰冠の王（第2ステージのボス）。焼け死んだ王。玉座が背中にとけついている。体のひびの中で、火がまだ もえている。
第2形態（_2）は玉座がくだけ落ちて、やせた黒こげの体がむき出しになり、剣と体から火がふき出す。動きは scripts/enemies/ash_king.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=340,206,194,142
CHAR=(84,74,74);COAL=(38,32,36);ASH=(150,144,144);EMB=(255,120,30);HOT=(255,214,110);IRON=(118,110,112);DARKI=(54,48,54);EDGE=(206,196,186);GOLD=(168,126,62);BLK=(6,3,6);BONE=(206,190,164);CLO=(104,28,30);CLOD=(38,12,18);WOOD=(76,52,44);STEEL=(120,114,120)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=38,lean=14,nfx=-13,nfy=0,ffx=15,ffy=0,ca=96,ce=22,ka=30,ha=80,he=40,hd=6,jaw=.1,fl=0,two=0,t=0,glow=1.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));two=p['two'];g=p['glow']*(1.5 if two else 1)
    mid=lambda a_,b,t,o=0:(a_[0]+(b[0]-a_[0])*t+o,a_[1]+(b[1]-a_[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    S_=lambda t=(),polys=(),sh=1,**k:A.put(CHAR,t,polys,shade=sh,**dict(dict(rad=3.2,blot=.8,blotc=COAL,grit=.3,drop=.5),**k));I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=3,blot=.6,blotc=DARKI,grit=.2,drop=.55),**k))
    def crack(q,sh=1.):     # 火のひび
        A.tint((190,40,14),min(1,.75*g*sh),[[P(z,1.3) for z in q]],blur=.7);A.tint(EMB,min(1,.9*g*sh),[[P(z,.5) for z in q]],blur=.2)
        if two: A.tint(HOT,.9*sh,[[P(z,.25) for z in q]],blur=.08)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    slim=.82 if two else 1
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,min(G-3.4,G-3.4-fy));o=(hip[0]+(4 if far else -4),hip[1]);k=bend(o,f,19.5,20,-1)
        S_([[P(o,6.6*slim),P(mid(o,k,.5),5.6*slim),P(k,4.2*slim)]],sh=sh);S_([[P(k,4),P(mid(k,f,.4,-.8),4.8*slim),P(f,3)]],sh=sh);crack([mid(o,k,.2,1.6),mid(o,k,.5,-.6),mid(o,k,.8,1)],sh);crack([mid(k,f,.15,.8),mid(k,f,.5,-1),mid(k,f,.85,.6)],sh)
        if not two or not far: I([[P(add(k,(.6,-1.6)),3.8),P(add(k,(1.4,1.4)),3)]],sh=sh*1.1,rad=2.4)
        I([[P(mid(k,f,.55,1),3.6),P(mid(k,f,.95,.6),3.4)]],sh=sh*.9);I([[P(add(f,(-3,.3)),3.4),P(add(f,(4,.8)),3.2),P(add(f,(10,1.8)),1.6)]],sh=sh*.95,rad=2.4)
    def arm(s,an,el,far):
        sh=.52 if far else 1;e=X(s,an,18);b=an-el;h=X(e,b,18);S_([[P(s,6*slim),P(mid(s,e,.5),5*slim),P(e,3.6)]],sh=sh);S_([[P(e,3.7),P(mid(e,h,.35),4.6*slim),P(h,2.9)]],sh=sh);crack([mid(s,e,.2,1),mid(s,e,.5,-1.2),mid(s,e,.85,.8)],sh);crack([mid(e,h,.1,.6),mid(e,h,.45,-1),mid(e,h,.8,.5)],sh)
        if not two: I([[P(mid(e,h,.35),4.8),P(mid(e,h,.85),3.8)]],sh=sh);A.tint(GOLD,.7*sh,[[P(X(mid(e,h,.36),b+90,4.6),.6),P(X(mid(e,h,.36),b-90,4.6),.6)]],blur=.1)
        for j in range(4): q=X(h,b+(j-1.5)*20,2.4);S_([[P(h,2.2),P(q,1.5),P(X(q,b+50,2.6),.9)]],sh=sh*1.05,rad=1.2,drop=.3)
        return h,b
    s1,s2=T(10,38),T(-7,39);f=p['fl']
    # 背中の玉座：こげた高い背もたれ、とがったかざり、くさり
    if not two:
        th=lambda u,v:T(-13+u,v);A.put(WOOD,polys=[[th(-9,-10),th(-10,60),th(-6,74),th(-2,64),th(1,80),th(4,63),th(9,71),th(10,56),th(9,-8)]],rad=5,blot=.8,blotc=COAL,lines=.2,ang=88+p['lean'],grit=.2,drop=.2,shade=.95)
        A.put(CLOD,polys=[[th(-5,4),th(-5.6,54),th(0,58),th(5,53),th(5,2)]],rad=2,shade=1.5,lines=.2,ang=85,drop=.4)
        for u,v in((-8.4,0),(-9,20),(-9.4,40),(-6,72),(1,78),(8.6,68)): A.put(GOLD,[[P(th(u,v),1.8)]*2],rad=1.4,blot=.6,blotc=COAL)
        A.put(BONE,[[P(th(0,63),4),P(th(.4,60),3)]],rad=2.6,blot=.6,blotc=COAL);A.tint(BLK,.95,[[P(th(-1.4,63),1)]*2,[P(th(2,63),1)]*2,[P(th(.4,60.6),.6)]*2],blur=.12)
        A.put(WOOD,polys=[[th(-6,-6),th(20,-9),th(21,-14),th(-8,-13)]],rad=2.4,blot=.8,blotc=COAL,shade=.8);crack([th(-7,8),th(-4,18),th(-7,30)],.8);crack([th(7,40),th(4,50),th(7,58)],.8)
        for l in(-9,3): A.put(WOOD,[[P(th(l,-11),2),P(th(l-1,-22),1.3)]],rad=1.6,blot=.8,blotc=COAL,shade=.8)
    # 焼けたマント
    A.put(CLO,polys=[[T(-6,42),T(-13,24),add(T(-15,2),(-f,0)),add(T(-20,-18),(-f*2,0)),add(T(-14,-13),(-f*1.8,0)),add(T(-13,-29),(-f*2.4,0)),add(T(-7,-16),(-f*1.2,0)),add(T(-4,-25),(-f,0)),T(0,0),T(0,36)]] if not two else [[T(-5,42),T(-10,28),add(T(-14,14),(-f*1.4,0)),add(T(-22,4),(-f*2.4,0)),add(T(-12,6),(-f,0)),T(-3,14)]],rad=3,lines=.28,ang=80,blot=.7,blotc=CLOD,shade=.8)
    h1,b1=arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    if not two:
        for i in range(4): I(polys=[[T(-10+i*5,5),T(-4.4+i*5,5),T(-4.6+i*5.6,-11-(i%2)*3),T(-11+i*5.6,-9-(i%2)*3)]],sh=.78+.08*i,rad=2.2)
        A.put(CLO,polys=[[T(-3,6),T(6,6),T(8,-16),T(4,-13),T(2,-22),T(-2,-14),T(-5,-17)]],rad=2.4,lines=.25,ang=85,blot=.5,blotc=CLOD)
    else: A.put(CLO,polys=[[T(-7,5),T(8,4),T(9,-10),T(5,-7),T(3,-18),T(-1,-8),T(-6,-15)]],rad=2.4,lines=.25,ang=85,blot=.7,blotc=COAL)
    # 胴
    S_([[P(T(0,1),8.6*slim),P(T(1,12),9.4*slim),P(T(1.4,26),13*slim),P(T(1,37),10*slim)]],rad=9,drop=.4)
    A.tint((200,50,16),min(1,.6*g),[[P(T(4,20),4),P(T(5,28),4.6)]],blur=2.4)
    for i in range(5): v=14+i*4.6;A.put(CHAR,[[P(T(-4,v+1.4),1.2),P(T(5,v),1.5),P(T(11*slim,v+2.4),1)]],rad=1.2,shade=1.15,blot=.6,blotc=COAL,drop=.5);crack([T(-3,v+3.4),T(4,v+2.4),T(10*slim,v+4)],.9)
    crack([T(1,4),T(4,9),T(2,13)]);A.tint(HOT,min(1,.5*g),[[P(T(5,24),2),P(T(5.6,28),1.6)]],blur=1)
    if not two:
        I(polys=[[T(-9,42),T(12,41),T(13.6,34),T(9,30),T(3,33),T(-3,31),T(-10,34)]],rad=3,sh=1.05);A.tint(GOLD,.75,[[P(T(-9.6,34.6),.6),P(T(-3,31.6),.6),P(T(3,33.6),.6),P(T(9,30.8),.6),P(T(13,34.6),.6)]],blur=.12)
        q=T(-12,18)
        for i in range(8): z=add(T(-11+i*3,16+math.sin(i*.9)*1.4),(0,0));A.put(IRON,[[P(z,1.5 if i%2 else 1),P(add(z,(1.6,.3)),1.5 if i%2 else 1)]],rad=1,shade=1.1 if i%2 else .8,blot=.5,blotc=DARKI,drop=.5)
    # 頭：こげたしゃれこうべと、頭にとけついた冠
    r=math.radians(p['hd']);c=add(T(6,45),(2,-3));R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r));j=p['jaw']
    S_([[P(T(3,38),5.4),P(R(-2,3),4)]],sh=.85);S_([[P(R(-1.4,-1.6),6.8),P(R(1.6,-.6),6.2)]],[[R(1,-4.6),R(7,-3),R(7.8,2),R(6.6,5),R(-1,4.4)]],rad=4.6,sh=1.2)
    S_([[P(R(-1,5),2.2),P(R(3,6.8+j*4),2.4),P(R(6.8,5.8+j*5),1.6)]],sh=1.05,rad=1.8);A.put(BLK,polys=[[R(1,3.8),R(7.2,3.4),R(7,4.8+j*5),R(2,5.6+j*3.4)]],rad=.6,drop=0);A.tint(EMB,min(1,.5*g+j*.4),[[P(R(4.4,4.6+j*2.4),1+j*1.4)]*2],blur=.6)
    for x in(2.4,4,5.6): A.put(BONE,[[P(R(x,3.6),.5),P(R(x,5),.32)]],rad=.5,drop=0,shade=.9)
    A.tint(BLK,.95,[[P(R(3.4,-1.2),1.9),P(R(4.8,-1),1.5)]],blur=.2);A.tint(BLK,.8,[[P(R(7.2,1.2),.7)]*2],blur=.12);crack([R(-5,-2),R(-2.6,1),R(-1,4)],.8)
    A.put(ASH,[[P(R(1,7+j*4),1.6),P(R(1.6-f*.4,13+j*4),1.3),P(R(0-f*.8,19+j*3),.4)],[P(R(4,7+j*5),1.4),P(R(4.6-f*.4,12+j*5),1),P(R(3.6-f*.8,16+j*4),.3)]],rad=1.3,lines=.4,ang=90,shade=.8)      # 灰のひげ
    I([[P(R(-7.4,-4.6),1.7),P(R(-1,-6.6),2),P(R(6.4,-5),1.7)]],rad=1.7,sh=1.2)
    for x,l,q in((-7,10,-24),(-4,15,-12),(-.4,19,-1),(3.4,15,10),(6.4,9,22)): b=R(x,-6);A.put(IRON,polys=[[X(b,q+p['hd']+180,1.5),X(b,-90+q+p['hd'],l),X(b,q+p['hd'],1.5)]],rad=1.2,shade=1.25,blot=.6,blotc=DARKI);A.tint(EMB,min(1,.8*g),[[P(X(b,-90+q+p['hd'],1),.8),P(X(b,-90+q+p['hd'],l*.45),.3)]],blur=.3)
    # 手前のうでと大剣
    e=X(s2,p['ca'],18);b=p['ca']-p['ce'];h=X(e,b,18);k=p['ka'];Lk=80
    while h[1]+Lk*math.sin(math.radians(k))>G-2 and h[1]<G-4: k+=1 if math.cos(math.radians(k))<0 else -1
    z=X(h,b,3);K=lambda u,v:(z[0]+u*math.cos(math.radians(k))-v*math.sin(math.radians(k)),z[1]+u*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    A.put(STEEL,polys=[[K(6,-4),K(24,-4.2),K(26,-2.6),K(29,-4.4),K(54,-4.2),K(57,-2.4),K(60,-4),K(Lk-8,-3),K(Lk,.4),K(Lk-7,4),K(46,4.6),K(43,2.8),K(40,4.6),K(6,4)]],rad=2.4,blot=.75,blotc=COAL,grit=.25,drop=.5)
    A.tint(BLK,.6,[[P(K(9,0),.9),P(K(Lk-16,0),.8)]],blur=.25);A.tint(EDGE,.8,[[P(K(7,3.7),.4),P(K(39,4.2),.4)],[P(K(47,4.2),.4),P(K(Lk-6,3.6),.35)]],blur=.1)
    crack([K(10,0),K(22,-1),K(34,1),K(48,-.6),K(Lk-12,.4)],.9)
    if two: A.tint(EMB,.8,[[P(K(12,3),1.6),P(K(40,3.6),2),P(K(Lk-4,1),1.6)]],blur=.9);A.tint(HOT,.8,[[P(K(16,3.6),.6),P(K(Lk-6,2.6),.7)]],blur=.3)
    A.put(GOLD,[[P(K(5,-10),1.6),P(K(5,0),1.8),P(K(5,10),1.6)]],rad=1.4,blot=.7,blotc=COAL);A.put(CLOD,[[P(K(-11,0),1.6),P(K(4,0),1.6)]],rad=1.2,shade=1.6,lines=.4,ang=k+60);A.put(GOLD,[[P(K(-13,0),2.6)]*2],rad=1.8,blot=.6,blotc=COAL)
    arm(s2,p['ca'],p['ce'],False)
    if not two or 1:
        I([[P(add(s2,(-2.6,-1)),7.6*slim),P(add(s2,(2,1.6)),7*slim)]],rad=5,sh=1.08,drop=.7);A.tint(GOLD,.75,[[P(add(s2,(-8*slim,3.4)),.6),P(add(s2,(-2,7.6*slim)),.6),P(add(s2,(6,7)),.6)]],blur=.12);crack([add(s2,(-5,-4)),add(s2,(-1,-1)),add(s2,(-3,3))],.8)
    im=A.finish(lift=.46);rs=np.random.RandomState(int(p['t']*7)+3)
    q=R(4,-1.1)
    for dx,cc in((-1,(200,60,20)),(0,(255,236,170)),(1,(255,170,60)),(2,(200,60,20))): px(im,add(q,(dx,0)),cc)
    def flame(q,n,w):     # ドットの火
        for i in range(n):
            y=rs.rand()**1.5*n;x=(rs.rand()-.5)*w*(1-y/n*.8)-f*y*.08;c=((255,240,170),(255,190,70),(255,120,30),(190,50,20))[min(3,int(y/n*4))]
            px(im,(q[0]+x,q[1]-y),c)
            if y<n*.6: px(im,(q[0]+x+1,q[1]-y),c)
    for x in(-7,-4,-.4,3.4,6.4): flame(R(x,-8),7 if two else 3,3)
    if two:
        for u in range(12,Lk-4,5): flame(K(u,-2),11,5)
        flame(T(-7,44),16,8);flame(T(4,30),7,6);flame(s2,12,7)
    for i in range(10 if two else 5): q=T(rs.rand()*40-24,rs.rand()*70-6);px(im,add(q,(-f*2,0)),((255,150,50),(200,70,30),(140,130,130))[i%3])       # 火の粉と灰
    im[(G+3)*HD:]=0      # 地面の下へは出さない
    return Image.fromarray(im,'RGBA')
def F(ps): return [dict(p,t=i) for i,p in enumerate(ps)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('two','t') else a[k] for k in a}
def seq(two):
    ln=-6 if two else 0;L=lambda **k:Q(**dict(k,two=two,lean=k.get('lean',14)+ln,h=k.get('h',38)+(2 if two else 0)))
    idle=[L(h=38-[0,.6,1.2,.6][i],hd=6+[0,1,2,1][i],fl=[0,.8,0,-.6][i],ka=34) for i in range(4)]
    walk=[]
    for i in range(8): t=i/8*2*math.pi;walk.append(L(nfx=1+math.cos(t)*14,nfy=max(0,math.sin(t))*5,ffx=1-math.cos(t)*14,ffy=max(0,-math.sin(t))*5,h=37+abs(math.sin(t))*1.4,lean=17+math.sin(t)*1.6,ca=100+math.sin(t)*5,ka=36+math.sin(t)*3,ha=80-math.sin(t)*16,fl=2+math.sin(t)))
    s0=L(lean=-2,ca=-70,ce=24,ka=-126,ha=-56,he=26,hd=-4,x=-3);s1=L(lean=-8,ca=-88,ce=20,ka=-146,ha=-74,he=26,hd=-8,x=-5,h=39,glow=1.5);s2=L(lean=30,ca=24,ce=2,ka=8,ha=36,he=10,nfx=-21,ffx=22,h=32,hd=10,jaw=.8,fl=7,x=8,glow=1.5);s3=L(lean=36,ca=50,ce=0,ka=28,ha=56,he=10,nfx=-22,ffx=22,h=30,hd=14,fl=4,x=10)
    slash=[M_(idle[0],s0),s0,s0,s1,s1,s2,s3,s3,s3,M_(s3,idle[0])]
    w0=L(lean=4,ca=166,ce=16,ka=186,ha=40,nfx=-17,ffx=17,h=35,x=-4);w1=L(lean=2,ca=172,ce=14,ka=196,ha=30,nfx=-18,ffx=18,h=34.4,x=-6,glow=1.5);w2=L(lean=20,ca=46,ce=14,ka=6,ha=100,nfx=-20,ffx=21,h=34,x=6,fl=7,jaw=.6);w3=L(lean=12,ca=-8,ce=10,ka=-32,ha=112,nfx=-18,ffx=21,h=35,x=6,fl=5)
    sweep=[M_(idle[0],w0),w0,w1,w1,w2,w3,w3,M_(w3,idle[0])]
    t0=L(lean=10,ca=150,ce=80,ka=-2,ha=20,nfx=-18,ffx=16,h=33,x=-6);t1=L(lean=6,ca=158,ce=86,ka=-3,ha=10,nfx=-20,ffx=16,h=32,x=-8,glow=1.5);t2=L(lean=38,ca=48,ce=34,ka=9,ha=130,nfx=-29,ffx=26,h=24,x=10,fl=9,jaw=1)
    thrust=[M_(idle[0],t0),t0,t1,t1,t1,t2,t2,t2,t2,M_(t2,idle[0])]
    l0=L(lean=30,h=26,nfx=-15,ffx=17,ca=130,ka=160,ha=70);l1=L(lean=6,h=62,nfx=-9,nfy=16,ffx=12,ffy=20,ca=-80,ce=20,ka=-140,ha=-60,he=20,fl=-4,jaw=.8);l2=L(lean=20,h=60,nfx=-9,nfy=20,ffx=12,ffy=16,ca=-60,ce=20,ka=-110,ha=-40,he=20,fl=-6,jaw=1,glow=1.6)
    leap=[l0,l1,l1,l2];sl=L(lean=40,h=25,nfx=-24,ffx=22,ca=60,ce=0,ka=36,ha=60,he=6,hd=12,fl=5,x=6,jaw=.8,glow=1.6);slam=[dict(sl),dict(sl,h=24),dict(sl,h=25,fl=1),M_(sl,idle[0]),idle[0]]
    # 玉座ごと すわりこむ（sit）／第2形態では剣を地面につきたてる
    if not two: sit=[L(lean=-10,h=44,ca=60,ka=50,ha=60),L(lean=-14,h=48,nfy=10,ffy=10,ca=30,ka=20,ha=20,hd=-6,glow=1.5),L(lean=-10,h=21,nfx=12,ffx=22,ca=40,ce=10,ka=60,ha=40,he=20,hd=10,jaw=.5,glow=1.6),L(lean=-8,h=20,nfx=12,ffx=22,ca=46,ce=16,ka=62,ha=50,he=30,hd=14)]
    else: sit=[L(lean=-4,ca=-60,ce=50,ka=100,ha=-40,he=60,h=39),L(lean=-8,ca=-70,ce=50,ka=94,ha=-50,he=60,h=40,hd=-10,glow=1.6),L(lean=26,h=30,ca=50,ce=30,ka=84,ha=50,he=30,nfx=-18,ffx=18,hd=16,jaw=1,glow=1.8),L(lean=28,h=29,ca=52,ce=30,ka=84,ha=52,he=30,nfx=-18,ffx=18,hd=18,jaw=.6,glow=1.8)]
    ro=[L(lean=4,hd=-6,jaw=.4),L(lean=-8,hd=-20,jaw=1.2,ca=130,ce=20,ka=100,ha=30,he=-20,h=40,glow=1.6),L(lean=-10,hd=-24,jaw=1.4,ca=136,ce=20,ka=104,ha=24,he=-24,h=40.6,glow=1.8,fl=2)];roar=[ro[0],ro[1],ro[2],ro[1],ro[2],ro[1],ro[2]]
    st=[L(lean=34+i*2,h=21-i*.6,nfx=-18,ffx=16,ca=84,ce=16,ka=20,ha=86,he=10,hd=24+i*3,jaw=.7,glow=.6) for i in range(2)]
    d=[L(lean=-6,h=36,hd=-20,ca=60,ka=40,ha=30,jaw=1.3,x=-5,fl=-3,glow=1.6),L(lean=14,h=22,nfx=-18,ffx=13,hd=10,ca=80,ka=20,ha=70,jaw=1),L(lean=40,h=17,nfx=-25,ffx=4,hd=36,ca=60,ka=8,ha=70,jaw=1,glow=.8),L(lean=66,h=12,nfx=-30,ffx=-16,hd=66,ca=30,ce=4,ka=4,ha=40,he=6,x=-14,glow=.5),L(lean=84,h=10,nfx=-34,ffx=-24,hd=86,ca=8,ce=2,ka=2,ha=14,he=4,x=-22,glow=.25),L(lean=84,h=10,nfx=-34,ffx=-24,hd=86,ca=8,ce=2,ka=2,ha=14,he=4,x=-22,glow=0)]
    return dict(idle=(6,1,F(idle)),walk=(10,1,F(walk)),slash=(12,0,F(slash)),sweep=(12,0,F(sweep)),thrust=(12,0,F(thrust)),leap=(10,0,F(leap)),slam=(12,0,F(slam)),sit=(8,0,F(sit)),roar=(8,0,F(roar)),stagger=(6,1,F(st)),death=(6,0,F(d)))
B1,B2=seq(0),seq(1);ANIMS=dict(B1)
for n,v in B2.items(): ANIMS[n+'_2']=v
del ANIMS['death_2'];ANIMS['death']=B2['death']
def save():
    with Pool(4) as pool: sheet(os.path.join(HERE,'..','..','..'),'ash_king',{n:(f,l,pool.map(fig,p)) for n,(f,l,p) in ANIMS.items()},10)
if __name__=='__main__':
    if len(sys.argv)>1:
        g=lambda n,i:ANIMS[n][2][i];T=[g('idle',0),g('walk',1),g('slash',3),g('slash',5),g('sweep',4),g('thrust',5),g('sit',2),g('roar',2),g('idle_2',0),g('walk_2',1),g('slash_2',5),g('thrust_2',5),g('leap_2',2),g('sit_2',2),g('stagger',0),g('death',4)]
        with Pool(4) as pool: I_=pool.map(fig,T)
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,m in enumerate(I_): m=preview(m,2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
