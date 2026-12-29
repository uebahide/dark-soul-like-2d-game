"""鍵穴の獄卒（jailer）。顔のまん中が大きな鍵穴になっている、太った牢番。腹が鉄ごうしの牢になっていて、中の囚人が手をのばす。武器は身長ほどもある鍵。
動きは scripts/enemies/jailer.gd、落ちてくるおりは scripts/enemies/jail_cage.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=270,146,134,116
SKIN=(168,158,140);ROT=(112,96,92);LEA=(88,58,42);LEAD=(40,26,24);IRON=(112,112,118);RUST=(128,74,46);EDGE=(214,204,186);BLK=(5,4,8);CLO=(70,62,54);BONE=(204,190,160);GLOW=(255,196,90);PALE=(150,164,158);MEAT=(120,34,36)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=25,lean=8,nfx=-11,nfy=0,ffx=13,ffy=0,ca=60,ce=40,ka=-60,kr=0,ha=70,he=40,hd=4,door=0,arms=.4,glow=1,fl=0)
def Q(**k): d=dict(D);d.update(k);return d
def key(A,o,k,turn=0):     # 大きな鍵。o=にぎる手、k=向き。turn でまわる（歯の見え方）
    c,s=math.cos(math.radians(k)),math.sin(math.radians(k));K=lambda u,v:(o[0]+u*c-v*s,o[1]+u*s+v*c);w=math.cos(math.radians(turn))
    I=lambda t=(),polys=(),**q:A.put(IRON,t,polys,**dict(dict(rad=2,blot=.55,blotc=RUST,grit=.25,drop=.5),**q))
    ring=[P(K(-14+7*math.cos(t),(7.6*max(.3,abs(w)))*math.sin(t)),1.8) for t in np.linspace(0,2*math.pi,13)];I([ring]);I([[P(K(-7,0),2.6),P(K(-4,0),2.8)]]);I([[P(K(-6,0),2.1),P(K(44,0),2)]])
    I([[P(K(-2,0),2.9),P(K(0,0),2.9)]]);I([[P(K(28,0),2.7),P(K(30,0),2.7)]])
    q=1 if w>=0 else -1;l=13*max(.25,abs(w))*q
    I(polys=[[K(32,0),K(32,l),K(35.4,l),K(35.4,l*.55),K(38,l*.55),K(38,l*.9),K(41,l*.9),K(41,l*.4),K(43.6,l*.4),K(43.6,l),K(46.4,l),K(46.4,0)]],rad=1.6,shade=1.1)
    A.tint(EDGE,.7,[[P(K(4,-1),.35),P(K(44,-1),.35)],[P(K(32.4,l*.9),.35),P(K(32.4,2),.3)]],blur=.12);A.tint(MEAT,.7,[[P(K(34,l*.8),1),P(K(45,l*.7),1.1)]],blur=.6)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    mid=lambda a_,b,t,o=0:(a_[0]+(b[0]-a_[0])*t+o,a_[1]+(b[1]-a_[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    B=lambda t=(),polys=(),sh=1,**k:A.put(SKIN,t,polys,shade=sh,**dict(dict(rad=4,blot=.55,blotc=ROT,grit=.14,drop=.45),**k));I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=1.6,blot=.5,blotc=RUST,grit=.2,drop=.5),**k))
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,min(G-3,G-3-fy));o=(hip[0]+(5 if far else -5),hip[1]);k=bend(o,f,12.6,13,-1);A.put(CLO,[[P(o,7),P(k,5.2)]],rad=4,shade=sh,lines=.2,ang=80,blot=.4,blotc=LEAD);B([[P(k,4.8),P(mid(k,f,.4),4.6),P(f,3)]],sh=sh)
        A.put(LEA,[[P(mid(k,f,.6),4),P(f,3.6)],[P(add(f,(-2,.4)),3),P(add(f,(4,.6)),3),P(add(f,(9,1.2)),1.7)]],rad=2.4,shade=sh,blot=.5,blotc=LEAD,drop=.5);I([[P(add(mid(k,f,.55),(-4,0)),1),P(add(mid(k,f,.55),(4,.6)),1)]],sh=sh)
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,14);b=an-el;h=X(e,b,13.4);B([[P(s,5.8),P(mid(s,e,.5),5.4),P(e,4)]],sh=sh);B([[P(e,4.2),P(mid(e,h,.4),4.6),P(h,2.9)]],sh=sh);A.put(LEA,[[P(mid(e,h,.45),4.9),P(mid(e,h,.85),3.8)]],rad=2.4,shade=sh,blot=.5,blotc=LEAD,drop=.5)
        for t in(.55,.75): I([[P(X(mid(e,h,t),b+90,4),.7),P(X(mid(e,h,t),b-90,4),.7)]],sh=sh)
        B([[P(h,3.2),P(X(h,b,3),2.8)]],sh=sh*1.05,rad=2.2);return X(h,b,2)
    s1,s2=T(9,30),T(-7,31);f=p['fl']
    A.put(LEA,polys=[[T(-8,34),T(-16,18),add(T(-17,0),(-f,0)),add(T(-18,-14),(-f*1.8,0)),add(T(-12,-9),(-f,0)),add(T(-9,-16),(-f,0)),T(-4,0),T(0,30)]],rad=3,lines=.2,ang=80,blot=.6,blotc=LEAD,shade=.7)
    h1=arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    B([[P(T(-1,0),11),P(T(2,10),15.4),P(T(1.6,20),14),P(T(0,30),10)]],rad=11,drop=.4)
    # 腹の牢：まっ暗な穴、鉄ごうし、中の囚人
    hole=[T(-2,2),T(-5,10),T(-3,18),T(4,21.6),T(11,19),T(14.6,11),T(12,3),T(5,-.6)];A.put(MEAT,polys=[[(q[0]+(q[0]-T(5,10)[0])*.16,q[1]+(q[1]-T(5,10)[1])*.16) for q in hole]],rad=2,blot=.4,blotc=LEAD);A.put(BLK,polys=[hole],rad=.6,drop=0)
    c=T(5,11);A.put(PALE,[[P(add(c,(-.6,-2)),3.4),P(add(c,(0,.6)),2.6)]],rad=2.2,shade=.75,blot=.4,blotc=ROT,drop=0);A.tint(BLK,.95,[[P(add(c,(-1.4,-1.8)),1)]*2,[P(add(c,(1.4,-1.8)),1)]*2,[P(add(c,(.2,1)),.9)]*2],blur=.15)
    bars=[-1.5,2,5.5,9,12];d=p['door']
    if d<.5:
        for u in bars: I([[P(T(u,1-(0 if 1<u<11 else -2)),.95),P(T(u,20 if 1<u<11 else 17),.95)]])
        I([[P(T(-4.4,13),.9),P(T(14,13),.9)]])
    else: I(polys=[[T(13,3),T(24,0),T(25,20),T(14,19)]],sh=.6,rad=.8) if 0 else [I([[P(T(14+u*.8,2-u*.2),.9),P(T(14+u*.8,19-u*.1),.9)]]) for u in(0,4,8,12)]+[I([[P(T(14,18),.9),P(T(24,17),.9)],[P(T(14,3),.9),P(T(24,1),.9)]])]
    r=p['arms']*(1+d)    # のびる手
    for u,v,an in((3,8,30),(8,14,-6)):
        if r<=.05: break
        o=T(u,v);e=X(o,an+p['lean'],6*r+2);h=X(e,an+20-30*r,8*r);A.put(PALE,[[P(o,1.4),P(e,1.2),P(h,1)]],rad=1,shade=.95,blot=.4,blotc=ROT,drop=.4)
        for j in(-1,0,1): A.put(PALE,[[P(h,.8),P(X(h,an+j*28,3),.45)]],rad=.7,drop=.2)
    A.put(LEA,[[P(T(-12,1),1.8),P(T(2,-2.6),2),P(T(13,1),1.8)]],rad=1.4,blot=.4,blotc=LEAD,drop=.5)
    for i,u in enumerate((-7,-4.6)): o=T(u,-2);A.put(IRON,[[P(add(o,(-f*.4,2)),.8),P(add(o,(-1-f*.8+i,9)),.8)],[P(add(o,(-f*.8+i,8.6)),.7),P(add(o,(2-f*.8+i,8.8)),.7)]],rad=.7,shade=1.1)       # 腰の鍵たば
    A.put(LEA,polys=[[T(-9,33),T(9,33),T(11,28),T(4,24.4),T(-4,24.6),T(-11,28)]],rad=2.4,blot=.5,blotc=LEAD,drop=.6);A.tint(BLK,.7,[[P(T(-9,29),.35),P(T(-3,26),.35),P(T(4,26),.35),P(T(9,29),.35)]],blur=.12)
    # 頭：つぎはぎの皮ぶくろ。まん中が鍵穴
    q=math.radians(p['hd']);o=T(3,38.6);R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q))
    B([[P(R(-1,-2.4),8.2),P(R(1.4,2.4),7.6)],[P(R(-1,6),7),P(R(3,7),6)]],rad=6,sh=1.08);I([[P(R(-8.6,5),1.2),P(R(0,8.6),1.3),P(R(9,5.4),1.2)]])
    A.tint(BLK,.75,[[P(R(-2,-10),.35),P(R(-4,-3),.35),P(R(-3.6,4),.35)]],blur=.12)
    for y in(-7,-4,-1,2): A.tint(BLK,.7,[[P(R(-5.4,y),.3),P(R(-2.2,y+.4),.3)]],blur=.1)
    I([[P(R(4+3.8*math.cos(t),-2+4*math.sin(t)),.9) for t in np.linspace(0,2*math.pi,9)]]);A.put(BLK,[[P(R(4,-2),2.7)]*2],[[R(3,-1),R(5,-1),R(6.4,5.6),R(1.8,5.6)]],rad=.5,drop=0);I([[P(R(1,5.8),.7),P(R(7,5.8),.7)]])
    g=p['glow'];A.tint(GLOW,min(1,.8*g),[[P(R(4,-2),1.2),P(R(4.2,3.6),.8)]],blur=.8)
    e=X(s2,p['ca'],14);b=p['ca']-p['ce'];h=X(X(e,b,13.4),b,2);k=p['ka'];n=0
    while h[1]+48*math.sin(math.radians(k))>G-1 and n<90: k+=1 if math.cos(math.radians(k))<0 else -1;n+=1
    key(A,h,k,p['kr']);arm(s2,p['ca'],p['ce'],False);B([[P(add(s2,(-1.6,-.8)),6.4),P(add(s2,(1.4,1.4)),5.6)]],rad=4.4,sh=1.04,drop=.6);A.put(LEA,[[P(add(s2,(-5,-4)),1.4),P(add(s2,(4,4.4)),1.3)]],rad=1.1,drop=.5)
    im=A.finish(lift=.46);t=R(4,-2)
    if g>.3:
        for z,cc in(((0,0),(255,240,180)),((1,0),(255,190,80)),((0,1),(255,190,80)),((0,4),(230,130,40))): px(im,add(t,z),cc)
        if g>1.2: [px(im,add(t,z),(255,210,110)) for z in((-1,0),(0,-1),(2,0),(1,1),(0,2),(0,3),(1,4))]
    im[G+3:]=0;return Image.fromarray(im,'RGBA')
idle=[Q(h=25-[0,.5,1,.5][i],ca=66,ce=30,ka=-52,arms=[.3,.6,.9,.6][i],hd=4+[0,1,2,1][i],fl=[0,.5,0,-.4][i]) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*10,nfy=max(0,math.sin(t))*3.4,ffx=1-math.cos(t)*10,ffy=max(0,-math.sin(t))*3.4,h=24.6+abs(math.sin(t))*1.2,lean=9+math.sin(t)*2.6,ca=68+math.sin(t)*7,ce=30,ka=-50+math.sin(t)*4,ha=78-math.sin(t)*18,arms=.5+.4*math.sin(t),fl=1.5+math.sin(t)))
c0=Q(lean=-8,ca=-80,ce=30,ka=-140,ha=-50,he=30,x=-3,hd=-6,glow=1.5);c1=Q(lean=26,h=22,ca=30,ce=6,ka=26,ha=60,he=10,x=5,nfx=-15,ffx=17,fl=4,hd=10);c2=Q(lean=28,h=21.4,ca=36,ce=4,ka=30,ha=64,he=10,x=6,nfx=-15,ffx=17,hd=12,fl=1)
smash=[Q(lean=0,ca=-30,ce=40,ka=-110),c0,c0,dict(c0,x=-4),dict(c0,x=-4),c1,c2,c2,c2,idle[0]]
t0=Q(lean=2,ca=140,ce=70,ka=0,ha=30,he=20,x=-5,h=23.6,nfx=-14,ffx=13,glow=1.5);t1=Q(lean=24,ca=10,ce=6,ka=2,kr=0,ha=120,x=6,h=22,nfx=-17,ffx=18,fl=5,arms=1);t2=dict(t1,kr=180,x=7)
thrust=[Q(lean=6,ca=100,ce=60,ka=-20),t0,t0,dict(t0,x=-6),t1,dict(t1,kr=60),dict(t1,kr=120),t2,Q(lean=14,ca=50,ce=30,ka=-20)]
u0=Q(lean=-4,ca=-64,ce=16,ka=-86,ha=40,he=60,hd=-10,h=26,glow=1.6);call=[Q(lean=0,ca=0,ce=40,ka=-80),dict(u0),dict(u0,kr=50),dict(u0,kr=100),dict(u0,kr=150,glow=2),dict(u0,kr=180,glow=2)]
laugh=[Q(lean=-6+i*4,hd=-10+i*6,ca=74,ce=20,ka=-40,ha=60,he=70,arms=1.1-i*.4,h=25.6-i*.8,glow=1.7) for i in range(2)]
kneel=[Q(lean=20+i*2,h=14-i*.4,nfx=-15,ffx=12,ca=66,ce=10,ka=6,ha=80,he=10,hd=16+i*3,door=1,arms=.9+i*.4,glow=.5) for i in range(2)]
hurt=[Q(lean=-12,h=23.6,ca=30,ka=-60,ha=20,hd=-14,x=-4,fl=-3,arms=1.2)]
death=[hurt[0],Q(lean=6,h=14,nfx=-14,ffx=11,ca=70,ka=10,ha=80,hd=14,door=1,arms=1.3),Q(lean=44,h=12,nfx=-18,ffx=3,ca=50,ce=4,ka=4,ha=60,hd=40,door=1,arms=1.2,glow=.6),Q(lean=72,h=14,nfx=-24,ffx=-14,ca=14,ce=2,ka=2,ha=40,hd=74,x=-10,door=1,arms=.9,glow=.3),Q(lean=74,h=13.4,nfx=-24,ffx=-14,ca=12,ce=2,ka=2,ha=36,hd=78,x=-10,door=1,arms=.4,glow=0)]
ANIMS=dict(idle=(4,1,idle),walk=(8,1,walk),smash=(11,0,smash),thrust=(12,0,thrust),call=(8,0,call),laugh=(7,1,laugh),kneel=(4,1,kneel),hurt=(8,0,[hurt[0],hurt[0]]),death=(6,0,death))
def cage(st=0):      # 落ちてくる おり（48x64）。st=1,2 こわれかけ
    A=Parts(56,70);I=lambda t,**k:A.put(IRON,t,**dict(dict(rad=1.6,blot=.5,blotc=RUST,grit=.2,drop=.4),**k));j=[0,0,0,0,0,0] if st==0 else ([0,1.6,0,-2,0,0] if st==1 else [1,3.4,-3,2.4,-2,0])
    for x in(19,37): I([[P((x,20),.8),P((x,63),.8)]],shade=.4)
    I([[P((28,2),2),P((28,8),1.4)]]);I([[P((28,7),1.3),P((14,14),1.4),P((7,22),1.5)],[P((28,7),1.3),P((42,14),1.4),P((49,22),1.5)],[P((28,7),1.2),P((28,21),1.2)]])
    I([[P((6,22),2),P((50,22),2)]]);I([[P((28,22),1.4),P((28+j[3]*1.4,43),1.4),P((28,64),1.4)]]);I([[P((6,42),1.2),P((50,42),1.2)]])
    for i,x in enumerate((7,16,None,None,40,49)): x and I([[P((x,22),1.5),P((x+j[i]*1.4,43),1.5),P((x,64),1.5)]])
    I([[P((5,64),2.4),P((51,64),2.4)]])
    for x in(5,51): A.put(IRON,[[P((x,64),2.6)]*2],rad=2,blot=.6,blotc=RUST)
    A.tint(EDGE,.6,[[P((6,21),.35),P((50,21),.35)],[P((5,62.6),.35),P((51,62.6),.35)]],blur=.12);return Image.fromarray(A.finish(lift=.5),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..');sheet(R,'keyhole_jailer',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
    o=Image.new('RGBA',(56*3,70));[o.paste(cage(i),(i*56,0)) for i in range(3)];o.save(os.path.join(R,'assets','sprites','jail_cage.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],c0,c1,t0,t1,call[2],call[5],laugh[0],kneel[0],hurt[0],death[1],death[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        for i in range(3): m=preview(cage(i),2);o.paste(m,(W*4+20+i*130,H*6),m)
        o.save(sys.argv[1])
    else: save()
