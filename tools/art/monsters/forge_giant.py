"""火床の巨人（第5ステージのボス）。胸が炉、せなかが煙突になった大男。口には鉄のさるぐつわ。右うでの先は 金とこと とけあった大槌。
第2形態（_2）は 胸の鉄ごうしが ふきとび、あばらの中で心臓が燃える。体じゅうの ひびが白く光る。動きは scripts/enemies/forge_giant.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=380,236,220,176
SKIN=(118,82,74);CHAR=(36,24,28);IRON=(104,102,112);IROND=(44,40,50);RUST=(134,70,42);BRK=(120,66,52);BRKD=(50,26,28);LEA=(86,54,40);LEAD=(34,20,22);BLK=(8,3,5);FIRE=(255,118,28);YEL=(255,230,140);WHT=(255,248,214);RED=(190,36,18);TOOTH=(222,206,170);EDGE=(226,220,214)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=52,lean=16,nfx=-20,nfy=0,ffx=26,ffy=0,ca=100,ce=26,ha=74,he=34,hd=0,jaw=2,fire=.8,smk=1,two=0,t=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));fr=p['fire'];two=p['two'];tt=p['t']
    S=lambda t=(),polys=(),sh=1,**k:A.put(SKIN,t,polys,shade=sh,**dict(dict(rad=7,blot=.8,blotc=CHAR,grit=.2,drop=.55),**k));I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=4,blot=.55,blotc=RUST,grit=.25,drop=.55),**k))
    def crack(q,s=1):
        k=min(1,fr*s*(1.15 if two else .7));A.tint(FIRE,k,[[P(z,1.7 if two else 1.2) for z in q]],blur=1);A.tint(WHT if two else YEL,k,[[P(z,.7 if two else .45) for z in q]],blur=.2)
    def leg(fx,fy,far):
        sh=.5 if far else 1;ft=(hip[0]+fx,min(G-6,G-6-fy));o=(hip[0]+(11 if far else -10),hip[1]);k=ik(o,ft,26,27,-1);S([[P(o,15),P(mid(o,k,.6),13),P(k,10)]],sh=sh);S([[P(k,9.6),P(mid(k,ft,.45),10.4),P(ft,7.6)]],sh=sh);A.put(LEA,[[P(o,16),P(mid(o,k,.5),14)]],rad=7,shade=sh*.9,lines=.15,ang=80,blot=.6,blotc=LEAD)
        I([[P(add(k,(-8,3)),2.4),P(add(k,(8,3)),2.4)]],sh=sh,rad=2);S([[P(add(ft,(-5,0)),6),P(add(ft,(6,1)),6),P(add(ft,(15,2.4)),4)]],sh=sh*.9,rad=4)
        crack([add(k,(-2,8)),add(k,(1,14)),add(k,(-2,20))],.5 if far else 1)
        for j in range(3): A.put(CHAR,[[P(add(ft,(12+j*3.4,2.6+j*.4)),1.8),P(add(ft,(16+j*3.4,4)),1)]],rad=1,shade=sh*1.4)
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,30);b=an-el;h=X(e,b,29);S([[P(s,14),P(mid(s,e,.5),12.6),P(e,9)]],sh=sh);S([[P(e,9.4),P(mid(e,h,.4),11.6),P(h,7.4)]],sh=sh);crack([mid(s,e,.2,2),mid(s,e,.45,-2),mid(s,e,.7,2)],.6 if far else 1);crack([mid(e,h,.2,-2),mid(e,h,.45,2),mid(e,h,.7,-1)],.6 if far else 1)
        for v in(.72,.9): z=mid(e,h,v);I([[P(X(z,b+90,8.6),2.2),P(X(z,b-90,8.6),2.2)]],sh=sh,rad=1.8)
        return h,b
    s1,s2=T(26,56),T(-22,60)
    # 奥のうで：つめのある手
    h,b=arm(s1,p['ha'],p['he'],True);S([[P(h,8),P(X(h,b,7),8)]],sh=.6,rad=5)
    for j in range(4): q=X(X(h,b,9),b+(j-1.5)*22,9);q2=X(q,b+(j-1.5)*10+16,8);S([[P(X(h,b,8),3.6),P(q,3),P(q2,1.8)]],sh=.62,rad=2.2);A.put(CHAR,[[P(q2,1.6),P(X(q2,b+20,5),.4)]],rad=1,shade=1.2)
    for i in range(6): z=X(h,b+180,4);A.put(IRON,[[P((z[0]+math.sin(tt+i*.4)*i*.6,z[1]+7+i*5),2.2 if i%2 else 1.3),P((z[0]+math.sin(tt+i*.4)*i*.6,z[1]+10.6+i*5),2.2 if i%2 else 1.3)]],rad=1.2,shade=.8 if i%2 else .5,blot=.5,blotc=RUST)
    # 煙突
    for u,v,l,an,sh in((-20,52,40,-20,.8),(-30,40,34,-34,1)):
        o=T(u,v);ang=-90+p['lean']+an;e=X(o,ang,l*(1 if not two or u>-25 else .62));A.put(BRK,[[P(o,9),P(e,7.4)]],rad=6,shade=sh,lines=.1,ang=0,blot=.6,blotc=BRKD,grit=.3);n=5
        for i in range(1,n): z=mid(o,e,i/n);A.tint(BRKD,.8,[[P(X(z,ang+90,8.4),.5),P(X(z,ang-90,8.4),.5)]],blur=.15)
        I([[P(X(e,ang+90,8.6),2),P(X(e,ang-90,8.6),2)]],rad=1.8,sh=sh);z=X(e,ang,2);A.put(BLK,[[P(X(z,ang+90,5.6),1.6),P(X(z,ang-90,5.6),1.6)]],rad=1,drop=0);A.tint(FIRE,min(1,fr),[[P(X(z,ang+90,4),1.6),P(X(z,ang-90,4),1.6)]],blur=.8)
        if two or p['smk']>1.5:
            for j in range(3): w=X(z,ang+(j-1)*16+math.sin(tt+j)*8,10+5*(j==1)+4*math.sin(tt*2+j));A.put(FIRE,[[P(X(z,ang+(j-1)*30,3),3.4),P(mid(z,w,.6),2.4),P(w,.5)]],rad=2,shade=1.3,drop=0);A.tint(YEL,.9,[[P(X(z,ang,2),1.6),P(mid(z,w,.6),.8)]],blur=.6)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    # 胴
    S([[P(T(0,2),20),P(T(2,18),23),P(T(4,38),30),P(T(-2,54),25)]],rad=16);S([[P(T(-24,30),9),P(T(-28,46),12),P(T(-20,60),11)]],rad=8,sh=.95)
    A.put(LEA,polys=[[T(-20,6),T(24,6),T(28,-10),T(22,-24),T(12,-19),T(4,-28),T(-6,-20),T(-16,-25),T(-24,-8)]],rad=5,lines=.18,ang=84,blot=.6,blotc=LEAD);I([[P(T(-22,5),3),P(T(2,1),3.4),P(T(25,6),3)]],rad=2.6);I([[P(T(4,0),6)]*2],rad=3,sh=1.1);A.put(BLK,[[P(T(4,0),2.4)]*2],rad=1,drop=0)
    # 胸の炉：れんがのアーチ
    c=T(12,30);R=lambda u,v:T(12+u,30+v);arch=[R(-14,-13)]+[R(-14*math.cos(t),2+14*math.sin(t)) for t in np.linspace(0,math.pi,12)]+[R(14,-13)];A.put(BLK,polys=[arch],rad=2,drop=0)
    A.tint(RED,min(1,fr*1.2),polys=[arch],blur=2);A.tint(FIRE,min(1,fr*1.2),[[P(R(-7,-6),5),P(R(0,-4),7),P(R(7,-6),5)]],blur=2.4);A.tint(YEL,min(1,fr*1.1),[[P(R(-5,-9),2.6),P(R(1,-6),3.6),P(R(7,-9),2.6)]],blur=1.4)
    for i in range(9):
        t=math.pi*(i+.5)/9;z=R(-16.5*math.cos(t),2+16.5*math.sin(t));A.put(BRK,[[P(X(z,math.degrees(t)+p['lean']+90,1.4),3),P(X(z,math.degrees(t)+p['lean']-90,1.4),3)]],rad=2.2,blot=.6,blotc=BRKD,grit=.3)
    for i in range(3):
        for s_ in(-1,1): A.put(BRK,[[P(R(16.6*s_-1.4,-1-i*5),2.6),P(R(16.6*s_+1.4,-1-i*5),2.6)]],rad=2,blot=.6,blotc=BRKD,grit=.3)
    if not two:
        for u in(-9,-3,3,9): I([[P(R(u,-13),1.5),P(R(u,13-abs(u)*.5),1.5)]],rad=1.2,sh=.7)
        I([[P(R(-14,-1),1.6),P(R(14,-1),1.6)]],rad=1.3,sh=.75)
    else:       # 心臓と、ひんまがった鉄
        A.put(FIRE,[[P(R(-3,1),6),P(R(4,2),6),P(R(1,-6),4)]],rad=5,shade=1.2,blot=.5,blotc=RED,drop=0);A.tint(WHT,.9,[[P(R(-2,2),2.4),P(R(4,1),2)]],blur=1.4);A.tint(RED,.9,[[P(R(-6,4),.7),P(R(0,0),.8),P(R(2,-8),.6)],[P(R(8,5),.6),P(R(3,0),.7)]],blur=.3)
        for u,v,l,an in((-10,-13,12,-120),(-3,-13,8,-70),(9,-13,14,-40),(-8,13,9,60),(8,12,10,20)): z=R(u,v);I([[P(z,1.5),P(X(z,an+p['lean'],l*.6),1.4),P(X(z,an+30+p['lean'],l),1)]],rad=1.2,sh=.95)
    for q in((T(-14,52),T(-8,46),T(-12,38),T(-6,30)),(T(-22,40),T(-16,32),T(-20,24)),(T(2,52),T(8,49),T(14,53)),(T(-14,20),T(-8,14),T(-12,8)),(T(16,12),T(10,9),T(14,4))): crack(q)
    # 頭：小さく、前に つき出る
    q=math.radians(p['hd']+p['lean']*.5);o=T(24,68);R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q));jw=p['jaw']
    S([[P(T(10,58),16),P(R(-6,2),12)]],rad=9);S([[P(R(0,9+jw),7),P(R(9,10+jw),6)]],rad=5,sh=.9);A.put(BLK,polys=[[R(2,4),R(16,4),R(15,8+jw),R(4,9+jw)]],rad=1,drop=0);A.tint(FIRE,min(1,.5+jw*.1),[[P(R(8,6+jw*.5),1.6+jw*.4)]*2],blur=1.6)
    for k in range(4): A.put(TOOTH,polys=[[R(4+k*3,4),R(7+k*3,4),R(5.6+k*3,8)]],rad=.8,drop=0);A.put(TOOTH,polys=[[R(4+k*3,10+jw),R(7+k*3,10+jw),R(5.4+k*3,6.4+jw)]],rad=.8,drop=0)
    S([[P(R(-3,-3),11.6),P(R(5,-1),10.4),P(R(12,3),5)]],rad=8);S([[P(R(4,-8),3.6),P(R(12,-6),3.4),P(R(16,-3),2)]],rad=2.6,sh=1.1);A.put(BLK,[[P(R(9,-2.4),2.6),P(R(12,-2),2)]],rad=1,drop=0);A.tint(WHT if two else YEL,1,[[P(R(10,-2.4),1.3)]*2],blur=.5)
    if not two: I([[P(R(3,2),2),P(R(9,8),2.6),P(R(17,8),2.6)],[P(R(9,8),2),P(R(8,16+jw),2)],[P(R(17,8),2),P(R(14,15+jw),2)]],rad=1.8);I([[P(R(-12,0),2),P(R(3,2),2)]],rad=1.6)
    for s_,l in((0,1.),(7,.7)): A.put(CHAR,[[P(R(-4-s_,-10+s_*.3),4),P(R(-13-s_,-19),3),P(R(-10-s_,-19-11*l),1.8),P(R(-3-s_,-19-17*l),.5)]],rad=2.4,shade=1.7,blot=.4,blotc=RED)
    if two:
        for j in range(5): z=R(-9+j*4.4,-9);w=(z[0]-6-math.sin(tt+j)*4,z[1]-13-5*math.sin(tt*2+j*1.7));A.put(FIRE,[[P(z,3.6),P(mid(z,w,.55),2.4),P(w,.5)]],rad=2,shade=1.3,drop=0);A.tint(YEL,.9,[[P(z,1.6),P(mid(z,w,.6),.7)]],blur=.5)
    crack([R(-2,-12),R(1,-8),R(-2,-4)])
    # 手前のうで：金とこの大槌
    e=X(s2,p['ca'],30);b=p['ca']-p['ce'];h=X(e,b,29);k=b;n=0;K=lambda u,v:(h[0]+u*math.cos(math.radians(k))-v*math.sin(math.radians(k)),h[1]+u*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    mx=max(K(u,v)[1] for u in(2,36) for v in(-24,24));dy=min(0,G-1-mx)
    if dy<0:    # 床に めりこまないように、うでごと持ち上げる
        h=(h[0],h[1]+dy);e=ik(s2,h,30,29,1 if e[0]<h[0] else -1);b=math.degrees(math.atan2(h[1]-e[1],h[0]-e[0]));k=b if abs(dy)<16 else b
        mx=max(K(u,v)[1] for u in(2,36) for v in(-24,24));h=(h[0],h[1]+min(0,G-1-mx))
    p2=dict(ca=math.degrees(math.atan2(e[1]-s2[1],e[0]-s2[0])));arm(s2,p2['ca'],p2['ca']-b,False)
    hb=[K(4,-18),K(12,-24),K(30,-25),K(37,-19),K(35,0),K(37,19),K(30,25),K(12,24),K(4,18),K(1,8),K(1,-8)];I(polys=[hb],rad=7,sh=1.05);I([[P(K(13,-23),2.6),P(K(12,23),2.6)],[P(K(29,-24),2.6),P(K(29,24),2.6)]],rad=2.2);S([[P(h,8.6),P(K(8,0),10)],[P(K(8,-6),5),P(K(16,-12),2.4)],[P(K(8,6),5),P(K(17,10),2.4)],[P(K(9,0),5),P(K(22,2),2)]],rad=5)
    crack([K(20,-20),K(24,-12),K(20,-4),K(26,4),K(21,14),K(26,20)],1.1);A.tint(EDGE,.6,[[P(K(35.6,-18),.8),P(K(34,0),.6),P(K(35.6,18),.8)]],blur=.3)
    if two: A.tint(FIRE,.75,[[P(K(33,-18),4),P(K(32,0),4.4),P(K(33,18),4)]],blur=2.6);A.tint(YEL,.8,[[P(K(35,-17),1.6),P(K(34,0),1.8),P(K(35,17),1.6)]],blur=1)
    S([[P(add(s2,(-4,-3)),15),P(add(s2,(4,2)),13)]],rad=9,sh=1.02);I(polys=[[add(s2,(-17,2)),add(s2,(-12,-14)),add(s2,(2,-18)),add(s2,(14,-10)),add(s2,(16,3)),add(s2,(4,0)),add(s2,(-8,3))]],rad=4,sh=1.05)
    for u,v in((-12,-6),(0,-12),(11,-5)): z=add(s2,(u,v));I(polys=[[add(z,(-3,1)),add(z,(-1+u*.5,-11)),add(z,(3,1))]],rad=1.6,sh=1.15)
    im=A.finish((1.03,.99,.97),lift=.42);r=np.random.RandomState(int(tt*10)%97);c=T(12,30)
    for i in range(12+two*22): z=(c[0]+r.randint(-60,50),c[1]+r.randint(-90,60));px(im,z,[(255,160,50),(255,230,130),(220,60,20)][i%3])
    return Image.fromarray(im,'RGBA')
def seq(two):
    L=lambda **k:Q(**dict(dict(two=two,fire=1. if two else .8),**k));idle=[L(h=52+[0,.8,1.4,.8][i],fire=(1. if two else .7)+.1*(i%2),jaw=[1,2,3,2][i],t=i*1.57) for i in range(4)];walk=[]
    for i in range(8): t=i/8*2*math.pi;walk.append(L(nfx=2+math.cos(t)*20,nfy=max(0,math.sin(t))*9,ffx=4-math.cos(t)*20,ffy=max(0,-math.sin(t))*9,h=50+abs(math.sin(t))*3,lean=18+math.sin(t)*3,ca=100+math.sin(t)*12,ha=74-math.sin(t)*14,t=t))
    a0=L(lean=0,ca=170,ce=-20,x=-8,h=52,ha=40,hd=-6,jaw=6,nfx=-24,ffx=28);a1=L(lean=36,ca=46,ce=16,x=14,h=42,nfx=-36,ffx=36,ha=40,he=40,jaw=5);sl=[L(ca=130),a0,a0,a0,dict(a0,x=-10),a1,dict(a1,ca=36),dict(a1,ca=36,x=12),idle[0]]
    m0=L(lean=-14,ca=-104,ce=16,ha=-90,he=20,x=-8,h=56,hd=-14,jaw=9,fire=1.2);m1=L(lean=44,ca=54,ce=4,ha=10,he=10,x=16,h=38,nfx=-38,ffx=34,jaw=6,fire=1.2);sm=[L(ca=20,ha=0),m0,m0,m0,m0,dict(m0,h=58),m1,m1,m1,L(lean=26,h=46)]
    st=[L(lean=42,h=34,nfx=-34,ffx=30,ca=78,ce=6,ha=50,he=30,hd=30,jaw=5+i*2,fire=.35,t=i) for i in(0,1)]
    return idle,walk,sl,sm,st
idle,walk,slash,slam,stag=seq(0);idle2,walk2,slash2,slam2,stag2=seq(1)
def chm(two): return [Q(two=two,lean=50,h=42,nfx=-34,ffx=34,ca=70,ce=0,ha=30,he=20,hd=12,jaw=4+i%2*4,fire=1.1+.2*(i%2),smk=2 if i>1 else 1,t=i*1.3) for i in range(6)]
def blw(two): return [Q(two=two,lean=-12+i%2*2,h=54,ca=150,ce=50,ha=-20,he=40,hd=-14,jaw=10,fire=.9+.12*i,t=i) for i in range(4)]+[Q(two=two,lean=2+i%2,h=46,nfx=-32,ffx=34,ca=150,ce=60,ha=20,he=60,hd=-10,jaw=12,fire=1.6,x=6,t=i+4) for i in range(4)]
roar=[Q(lean=-10,h=56,ca=140,ce=30,ha=30,he=30,hd=-26,jaw=8+i%2*4,fire=1.2,t=i) for i in range(6)]
shat=[Q(lean=30,h=46,ca=90,ha=100,he=80,hd=20,fire=1.4,t=0),Q(lean=34,h=44,ca=90,ha=104,he=84,hd=24,fire=1.7,t=1),Q(two=1,lean=-22,h=54,ca=170,ce=20,ha=-10,he=10,hd=-30,jaw=14,fire=1.6,t=2,x=-6)]+[Q(two=1,lean=-16+i%2*2,h=57,ca=150,ce=30,ha=10,he=30,hd=-28,jaw=12,fire=1.4,t=3+i) for i in range(4)]
plunge=[slam2[1],slam2[2],slam2[3],slam2[6]]+[dict(slam2[6],t=i*1.4,fire=1.3+i%2*.3,jaw=6+i%2*4) for i in range(4)]
jump=[Q(two=1,lean=20,h=36,nfx=-24,ffx=24,ca=110,ha=90,t=0),Q(two=1,lean=-8,h=70,nfx=-14,nfy=16,ffx=22,ffy=24,ca=-100,ce=20,ha=-80,jaw=8,t=1)]
death=[dict(shat[2]),dict(stag2[0],fire=.8),Q(two=1,lean=60,h=30,nfx=-44,ffx=18,ca=60,ce=0,ha=30,he=0,hd=30,fire=.5,t=2,x=-10),Q(two=1,lean=80,h=27,nfx=-50,ffx=-10,ca=20,ce=0,ha=4,he=0,hd=30,fire=.25,x=-30,t=3),Q(two=1,lean=84,h=25,nfx=-50,ffx=-14,ca=16,ce=0,ha=2,he=0,hd=34,fire=.05,x=-32,t=4)]
ANIMS=dict(idle=(4,1,idle),walk=(7,1,walk),slash=(10,0,slash),slam=(10,0,slam),stagger=(3,1,stag),chimney=(8,1,chm(0)),bellows=(6,0,blw(0)),roar=(7,0,roar),shatter=(6,0,shat),idle_2=(5,1,idle2),walk_2=(9,1,walk2),slash_2=(10,0,slash2),slam_2=(10,0,slam2),stagger_2=(3,1,stag2),chimney_2=(8,1,chm(1)),bellows_2=(6,0,blw(1)),plunge_2=(10,0,plunge),leap_2=(6,0,jump),death=(5,0,death))
def save():
    with Pool() as q: sheet(os.path.join(HERE,'..','..','..'),'forge_giant',{n:(f,l,q.map(fig,ps)) for n,(f,l,ps) in ANIMS.items()},8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],slash[2],slash[6],slam[2],slam[7],stag[0],chm(0)[2],blw(0)[2],blw(0)[5],shat[1],shat[3],idle2[0],slash2[6],slam2[2],jump[1],death[4]]
        with Pool() as q: I=q.map(fig,T)
        o=Image.new('RGB',(W*6,H*3),(38,40,52))
        for i,m in enumerate(I): m=preview(m,1);o.paste(m,(i%6*W,i//6*H),m)
        o.save(sys.argv[1])
    else: save()
