"""黒鉄の重騎士（heavy_knight）＝鉄の処女の騎士。中が空のよろい。胸が扉になっていて、内がわに針がならぶ。中には前の犠牲者。
動きは scripts/enemies/heavy.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=244,158,146,108
IRON=(104,102,114);DARKI=(50,48,60);EDGE=(196,192,200);RUST=(122,66,44);GOLD=(150,116,62);BLK=(6,4,9);MEAT=(148,38,42);SKIN=(172,150,128);CLO=(92,30,40);CLOD=(44,16,24);BONE=(214,200,170);RED=(255,70,44)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=31,lean=4,nfx=-10,nfy=0,ffx=12,ffy=0,ca=104,ce=18,ka=22,ha=70,he=50,hd=4,door=0,fl=0,cage=0,glow=1,fall=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.55,blotc=DARKI,grit=.12,drop=.55),**k))
    def edge(t,k=.75,r=.4): A.tint(EDGE,k,[[P(q,r) for q in t]],blur=.14)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,min(G-3,G-3-fy));o=(hip[0]+(4 if far else -3.4),hip[1]);k=bend(o,f,15.4,16,-1)
        I([[P(o,6),P(mid(o,k,.5),5.4),P(k,4)]],sh=sh);I([[P(k,3.6),P(mid(k,f,.4,-.6),4.6),P(f,3.2)]],sh=sh);edge([mid(k,f,.1,2.4),mid(k,f,.85,2)],.5*sh)
        I([[P(add(k,(.8,-1.6)),3.2),P(add(k,(1.4,1.2)),2.6)]],sh=sh*1.1,rad=2.2);A.put(IRON,polys=[[add(k,(2,-2)),add(k,(7.4,-1)),add(k,(2.4,1.8))]],rad=1.2,shade=sh*1.2)     # ひざのとげ
        I([[P(add(f,(-2.6,.2)),3.2),P(add(f,(3.4,.6)),3),P(add(f,(9,1.5)),1.5)]],sh=sh*.95,rad=2.4);edge([add(f,(-2,-2)),add(f,(8.6,.4))],.5*sh,.35)
        for t in(.35,.6): q=mid(k,f,t);A.tint(BLK,.7,[[P(add(q,(-4,.4)),.35),P(add(q,(4,-.4)),.35)]],blur=.1)
    def arm(s,an,el,far):
        sh=.52 if far else 1;e=X(s,an,14);b=an-el;h=X(e,b,14);I([[P(s,5),P(mid(s,e,.5),4.4),P(e,3.6)]],sh=sh);I([[P(e,3.6),P(mid(e,h,.4),4.5),P(h,3.2)]],sh=sh);I([[P(e,3.5)]*2],sh=sh*1.1,rad=2)
        q=X(e,(an+b)/2+(180 if el>0 else 0)-90*0,0);edge([X(mid(e,h,.15),b-90,2.6),X(mid(e,h,.85),b-90,2.2)],.5*sh,.35)
        I([[P(X(h,b,1),3.2),P(X(h,b,4),2.6)]],sh=sh*.9,rad=2);[A.tint(BLK,.7,[[P(X(X(h,b,3.4),b+90,i),.3),P(X(X(h,b,6),b+90,i),.3)]],blur=.1) for i in(-1.2,.4,1.8)];return h,b
    s1,s2=T(9,31),T(-6,32);d=p['door']
    f=p['fl'];A.put(CLO,polys=[[T(-6,34),T(-12,20),add(T(-15,4),(-f,0)),add(T(-18,-14),(-f*2,0)),add(T(-13,-10),(-f*1.6,0)),add(T(-11,-21),(-f*2,0)),add(T(-7,-12),(-f,0)),add(T(-4,-18),(-f,0)),T(-1,0),T(0,30)]],rad=3,lines=.25,ang=80,blot=.6,blotc=CLOD,shade=.75)      # やぶれたマント
    arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True)
    leg(p['nfx'],p['nfy'],False)
    for i in range(4): I(polys=[[T(-9+i*4.6,4),T(-4+i*4.6,4),T(-4.4+i*5,-8-(i%2)*2),T(-10+i*5,-7-(i%2)*2)]],sh=.78+.08*i,rad=2);edge([T(-9.6+i*5,-6.6-(i%2)*2),T(-4.8+i*5,-7.6-(i%2)*2)],.45,.35)
    # 胴：たるのような よろい
    I([[P(T(0,3),9.6),P(T(1,14),12.6),P(T(1,25),13.4),P(T(1,32),9)]],rad=9,drop=.4)
    # 中：針と、前の犠牲者
    if d>.05:
        C=lambda u,v:T(2+u*(.45+.55*min(1,d)),16+v);A.put(BLK,polys=[[C(-7,-12),C(-8.4,0),C(-7,12),C(0,15),C(8,12),C(9.4,0),C(7.6,-12)]],rad=1,drop=0)
        A.tint((150,30,30),.75,[[P(C(0,-8),4),P(C(1,3),5)]],blur=2)
        if d>.5:
            A.put(SKIN,[[P(C(1,5.6),2.8),P(C(1.6,7),2.6)],[P(C(.6,1),2.6),P(C(.4,-7),2.2)],[P(C(-1.6,2.4),1),P(C(-4,-3),.8),P(C(-2,-6),.7)],[P(C(3,2.4),1),P(C(5,-2),.8),P(C(4.6,2),.7)]],rad=1.6,shade=.8,blot=.7,blotc=MEAT);A.tint(BLK,.95,[[P(C(.6,6.4),.8)]*2,[P(C(2.8,6.4),.8)]*2,[P(C(1.8,3.8),.9)]*2],blur=.15)
        for i in range(5):
            for s in(-1,1): q=C(s*7.6,-9+i*4.6);A.put(EDGE,[[P(q,.75),P(add(q,(-s*4.4*d,.4)),.15)]],rad=.6,shade=.95,drop=.4)
        # 両がわの扉
        for s,sh in((-1,.8),(1,1)):
            o=[C(s*8,-12),C(s*9.4,0),C(s*8,12)];w=(4+11*d) if s>0 else (2+7*d);q=[(z[0]+s*w,z[1]+(1.6 if i==0 else -1.6 if i==2 else 0)) for i,z in enumerate(o)]
            I(polys=[[o[0],o[1],o[2],q[2],q[1],q[0]]],sh=sh*.7,rad=2);edge([q[0],q[1],q[2]],.7,.45)
            for i in range(4):
                for j in range(2): z=(o[1][0]+s*w*(.3+j*.4),o[1][1]-9+i*6);A.put(EDGE,[[P(z,.7),P(add(z,(-s*3.4 if s<0 else 3.0,-1.4)),.15)]],rad=.6,drop=.4)
            A.tint(MEAT,.6,[[P(mid(o[1],q[1],.5),2.4),P(add(mid(o[1],q[1],.5),(0,6)),1)]],blur=.8)
    else:
        A.tint(BLK,.95,[[P(T(3,4),.55),P(T(4.6,16),.55),P(T(3.4,30),.5)]],blur=.1)
        for v in(8,16,24): A.put(GOLD,[[P(T(-1,v),1),P(T(8.6,v+.4),1)]],rad=.9,blot=.6,blotc=RUST,drop=.6);A.put(BLK,[[P(T(4,v+.2),.9)]*2],rad=.6)
        # 胸の彫り物：ねむる女の顔
        for u,s in((-2.4,1),): I([[P(T(u,21),3.4),P(T(u+.4,18),2.8)]],sh=1.12,rad=2.4,drop=.6);A.tint(BLK,.75,[[P(T(u-1.6,21.4),.35),P(T(u-.2,21),.35)],[P(T(u+1,21),.35),P(T(u+2.2,21.4),.35)],[P(T(u-.4,17.4),.35),P(T(u+1,17.4),.35)]],blur=.08);A.tint(MEAT,.7,[[P(T(u-.8,20.6),.35),P(T(u-1,15),.3)],[P(T(u+1.8,20.6),.35),P(T(u+2,14.4),.3)]],blur=.1)
        A.tint(MEAT,.65,[[P(T(4,6),1.2),P(T(4.4,-2),.7)],[P(T(6,10),.6),P(T(6.4,3),.4)]],blur=.5)
    edge([T(-10.6,12),T(-11.6,22),T(-8,31)],.4,.5)
    # かぶと：鉄のおりのような面、角の冠
    r=math.radians(p['hd']);n=T(3,37);c=add(n,(1,-3));R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r))
    I([[P(T(2,33),6.6),P(T(3,36),5.6)]],sh=.8);I([[P(R(-.4,-1),6.4),P(R(.6,-4),6)]],polys=[[R(-5,-3),R(6.4,-4),R(7.6,1),R(5,6.4),R(-3,5)]],rad=4.4,sh=1.05)
    A.put(BLK,polys=[[R(1,-2.6),R(7,-2.8),R(7.4,-.8),R(1.4,-.6)]],rad=.6,drop=0);edge([R(-3,-8.6),R(1,-10),R(5,-7.6)],.6,.5)
    for i in range(4): A.tint(BLK,.85,[[P(R(2.4+i*1.4,1.2),.35),P(R(2.2+i*1.3,4.6),.35)]],blur=.08)
    for i,(x,l,q) in enumerate(((-4.6,8,-34),(-1.6,11,-14),(2,11,8),(5,7,26))): b=R(x,-7.4+abs(i-1.5)*1.0);A.put(DARKI,[[P(b,1.3),P(X(b,-90+q+p['hd'],l),.25)]],rad=1.1,shade=1.25,blot=.4,blotc=RUST,drop=.5)
    # 手前のうでと、巨大な断頭の剣
    e=X(s2,p['ca'],14);b=p['ca']-p['ce'];h=X(e,b,14);k=p['ka'];Lk=56
    while h[1]+Lk*math.sin(math.radians(k))>G-2 and h[1]<G-4: k+=1 if math.cos(math.radians(k))<0 else -1
    g=X(h,b,3);K=lambda u,v:(g[0]+u*math.cos(math.radians(k))-v*math.sin(math.radians(k)),g[1]+u*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    A.put(IRON,polys=[[K(5,-3.4),K(18,-3.6),K(20,-2),K(22,-3.8),K(Lk-3,-4.6),K(Lk,-3.8),K(Lk,3.4),K(Lk-4,4.6),K(34,3.8),K(32,2.4),K(30,3.8),K(5,3.4)]],rad=2.2,shade=1.15,blot=.6,blotc=RUST,drop=.5)
    A.tint(BLK,.6,[[P(K(8,0),.8),P(K(Lk-14,0),.7)]],blur=.25);edge([K(6,3.1),K(Lk-5,4.2)],.85,.4);edge([K(6,-3.1),K(Lk-3,-4.2)],.6,.35);A.tint(MEAT,.8,[[P(K(Lk-8,1),3),P(K(Lk-2,1),2.4)],[P(K(Lk-18,3),1.2)]*2],blur=.8)
    for u in(Lk-9,): A.put(BLK,[[P(K(u,-1),1.2)]*2],rad=.6,drop=0)
    A.put(GOLD,[[P(K(4,-7.4),1.2),P(K(4,7.4),1.2)]],rad=1.1,blot=.6,blotc=RUST);A.put(CLOD,[[P(K(-8,0),1.3),P(K(3,0),1.3)]],rad=1,lines=.4,ang=k+60,shade=1.6);A.put(GOLD,[[P(K(-9.4,0),2)]*2],rad=1.4,blot=.6,blotc=RUST)
    arm(s2,p['ca'],p['ce'],False)
    I([[P(add(s2,(-2.4,-1)),6.6),P(add(s2,(1.6,1.6)),6)]],rad=4.6,sh=1.08,drop=.7);edge([add(s2,(-7,3)),add(s2,(-2,7)),add(s2,(5,6.4))],.7,.45)
    for x,l in((-6,-122),(-1,-96),(4,-70)): q=add(s2,(x,-5.4+abs(x+1)*.3));A.put(IRON,[[P(q,1.5),P(X(q,l,6),.2)]],rad=1.2,shade=1.2,drop=.5)
    im=A.finish(lift=.44)
    if p['glow']:
        q=R(4.6,-1.7);px(im,q,(255,120,60));px(im,add(q,(1,0)),RED);px(im,add(q,(-1.6,0)),(150,30,24));px(im,add(q,(2,0)),(150,30,24))
        if p['glow']>1: [px(im,add(q,(-i-2,-(i//2))),(180-i*30,30,24)) for i in range(4)]
    return Image.fromarray(im,'RGBA')
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('glow',) else a[k] for k in a}
idle=[Q(h=31-[0,.5,1,.5][i],hd=4+[0,1,2,1][i],fl=[0,.6,0,-.4][i],ka=36) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*11,nfy=max(0,math.sin(t))*4,ffx=1-math.cos(t)*11,ffy=max(0,-math.sin(t))*4,h=30+abs(math.sin(t))*1.2,lean=8+math.sin(t)*1.6,ca=108+math.sin(t)*4,ka=38+math.sin(t)*3,ha=74-math.sin(t)*14,fl=2+math.sin(t)))
cl=[Q(lean=-8,h=31,ca=-60,ce=30,ka=-118,ha=-50,he=30,hd=-4,x=-3),Q(lean=-12,h=32,ca=-80,ce=26,ka=-138,ha=-70,he=30,hd=-8,x=-4,glow=2),Q(lean=22,h=26,ca=26,ce=2,ka=8,ha=40,he=10,nfx=-18,ffx=18,hd=10,fl=6,x=6),Q(lean=28,h=24.6,ca=50,ce=0,ka=26,ha=56,he=10,nfx=-19,ffx=18,hd=14,fl=3,x=8)]
cleave=[M_(idle[0],cl[0]),cl[0],cl[0],cl[1],cl[0],cl[1],cl[1],cl[2],cl[3],cl[3],cl[3],M_(cl[3],idle[0])]
sw=[Q(lean=-4,h=29,ca=160,ce=20,ka=176,ha=40,nfx=-14,ffx=14,x=-3),Q(lean=-6,h=28.6,ca=168,ce=16,ka=188,ha=30,nfx=-15,ffx=15,x=-4,glow=2),Q(lean=12,h=28,ca=40,ce=14,ka=4,ha=100,nfx=-16,ffx=17,fl=6,x=5),Q(lean=8,h=28.6,ca=-6,ce=10,ka=-28,ha=110,nfx=-15,ffx=17,fl=4,x=5)]
sweep=[M_(idle[0],sw[0]),sw[0],sw[0],sw[1],sw[1],sw[2],sw[3],sw[3],M_(sw[3],idle[0])]
op=[Q(door=.3,lean=0,ha=30,he=20,ka=60),Q(door=.8,lean=-6,ha=-4,he=16,ka=66,h=31.6,glow=2,hd=-6),Q(door=1.05,lean=-10,ha=-10,he=10,ka=70,h=32,glow=2,hd=-10)]
opened=[op[0],op[1],op[2],dict(op[2],door=.96),op[2],dict(op[2],door=.96)]
lunge=[Q(door=1.1,lean=14,ha=-6,he=-20,ka=80,h=27,nfx=-18,ffx=17,fl=6,x=4,glow=2),Q(door=1.1,lean=18,ha=4,he=-26,ka=84,h=26,nfx=-19,ffx=17,fl=7,x=6,glow=2)]
closed=[Q(lean=6+i%2*3,ha=34,he=70,ka=64,h=29-i%2*.6,glow=2,hd=10) for i in range(2)]
miss=[Q(door=.9,lean=12+i%2*2,ha=60,he=20,ka=60,h=27-i%2*.6,hd=18,glow=1) for i in range(2)]
kneel=[Q(door=.75,lean=24+i%2*2,h=17-i%2*.6,nfx=-16,ffx=13,ha=70,he=10,ka=30,ca=80,hd=26,glow=1) for i in range(2)]
hurt=[Q(lean=-12,h=29,hd=-12,ca=80,ka=30,ha=30,x=-4,fl=-3)]
death=[dict(hurt[0]),Q(door=.4,lean=6,h=17,nfx=-15,ffx=10,hd=16,ca=80,ka=20),Q(door=.7,lean=30,h=12,nfx=-20,ffx=4,hd=40,ca=60,ka=10,glow=0),Q(door=.8,lean=66,h=9,nfx=-24,ffx=-14,hd=70,ca=30,ce=4,ka=4,ha=30,he=6,glow=0,x=-10),Q(door=.8,lean=84,h=8,nfx=-28,ffx=-20,hd=86,ca=10,ce=2,ka=2,ha=14,he=4,glow=0,x=-14)]
ANIMS=dict(idle=(4,1,idle),walk=(8,1,walk),cleave=(12,0,cleave),sweep=(12,0,sweep),open=(8,0,opened),lunge=(8,1,lunge),closed=(8,1,closed),miss=(4,1,miss),kneel=(4,1,kneel),hurt=(8,0,hurt+[M_(hurt[0],idle[0])]),death=(6,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'maiden_knight',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],cl[1],cl[2],cl[3],sw[1],sw[2],sw[3],op[1],op[2],lunge[1],closed[0],miss[0],kneel[0],death[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
