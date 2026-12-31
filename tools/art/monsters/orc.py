"""オーク（orc）＝肉切りのオーク。人の顔の皮のエプロンをつけた、太った豚の大男。大きな肉切り包丁と、くさりのついた鉤（かぎ）を持つ"""
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G=190,130,118;CX=80
SKIN=(160,140,112);ROT=(92,100,66);PINK=(178,120,104);APR=(176,150,118);STAIN=(110,34,30);BLK=(8,5,8);IRON=(158,154,158);RUST=(120,66,42);BONE=(226,210,176);WOOD=(108,78,54);CLO=(70,58,56);MEAT=(140,38,40)
V=1        # 1＝肉切りのオーク／2＝鮫あごのオーク（第2ワールド）／3＝百面のオーク（第3ワールド）
def use(v):
    global V,SKIN,ROT,PINK,APR,STAIN,CLO,WOOD,RUST,IRON;V=v
    if v==2: SKIN,ROT,PINK,APR,STAIN,CLO,WOOD,RUST,IRON=(112,140,142),(50,86,92),(150,128,130),(150,160,150),(60,92,96),(50,66,72),(98,84,70),(70,120,110),(150,168,170)
    if v==3: SKIN,ROT,PINK,APR,STAIN,CLO,WOOD,RUST,IRON=(112,78,70),(54,34,44),(150,72,64),(188,158,124),(120,20,26),(46,38,40),(82,56,44),(120,30,30),(122,116,126)
P=lambda q,r:(q[0],q[1],r)
# h=腰の高さ、lean=前かがみ、nf/ff=足、ca/ce=包丁のうで(肩の角度・ひじの角度)、ka=包丁の向き、ha/he=鉤のうで、hd=頭、jaw=口、hook=鉤が手にある
D=dict(x=0,h=24,lean=10,nfx=-8,nfy=0,ffx=11,ffy=0,ca=70,ce=20,ka=-50,ha=62,he=10,hd=6,jaw=.2,hook=1,eye=1,bel=0,chain=0)
def Q(**k): d=dict(D);d.update(k);return d
def hookpic(A,c,ang,sh=1):
    a=math.radians(ang);R=lambda u,v:(c[0]+u*math.cos(a)-v*math.sin(a),c[1]+u*math.sin(a)+v*math.cos(a))
    A.put(IRON,[[P(R(0,0),1.2),P(R(7,0),1.1),P(R(11,2.5),1.2),P(R(11,7),1.1),P(R(7,9),.9),P(R(3.6,7),.25)]],shade=sh,blot=.7,blotc=RUST,rad=1.2,drop=.5);A.tint((130,20,24),.7,[[P(R(8,9),.8),P(R(4,7.4),.5)]],blur=.3)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean'])
    T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=3,blot=.6,blotc=ROT,grit=.12),**k))
    mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.1);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,G-2.4-fy);o=(hip[0]+(4 if far else -4),hip[1]+1);k=bend(o,f,12,12,-1)
        S_([[P(o,6.6),P(mid(o,k,.5),6.0),P(k,4.4)]],sh);S_([[P(k,4.4),P(mid(k,f,.4,-.6),4.4),P(f,2.8)]],sh)
        A.put(CLO,[[P(add(f,(-1.4,-2)),3.2),P(f,3.0),P(add(f,(5,.6)),2.4),P(add(f,(8,1.0)),1.6)]],shade=sh*.95,rad=2,blot=.5,blotc=(40,30,30));
        for t in(.45,.75): q=mid(k,f,t);A.put(WOOD,[[P(add(q,(-3.8,-.6)),.6),P(add(q,(3.8,.6)),.6)]],shade=sh,drop=.5,rad=.8)
    def arm(s,an,el,far,lift=0):
        sh=.58 if far else 1;an=math.radians(an);e=(s[0]+math.cos(an)*13,s[1]+math.sin(an)*13);b=an-math.radians(el);h=(e[0]+math.cos(b)*13,e[1]+math.sin(b)*13)
        S_([[P(s,6.2),P(mid(s,e,.5),5.2),P(e,4.0)]],sh);S_([[P(e,4.2),P(mid(e,h,.35),4.6),P(h,2.8)]],sh)
        for t in(.55,.7): q=mid(e,h,t);A.tint((70,44,40),.6,[[P(add(q,(-1.6,-2)),.3),P(add(q,(1.2,1.6)),.3)]],blur=.15)
        A.put(WOOD,[[P(add(h,(-2.2*math.cos(b)-2.8*math.sin(b),-2.2*math.sin(b)+2.8*math.cos(b))),.9),P(add(h,(-2.2*math.cos(b)+2.8*math.sin(b),-2.2*math.sin(b)-2.8*math.cos(b))),.9)]],shade=sh,rad=1)
        return h
    def fist(h,sh): S_([[P(h,3.3),P(add(h,(1.0,.4)),3.1)]],sh,rad=2);[A.tint((70,46,40),.6,[[P(add(h,(-1+i*1.7,-1.6)),.25),P(add(h,(-.6+i*1.7,1.8)),.25)]],blur=.12) for i in range(3)]
    s1,s2=T(6,23),T(-3,24)
    # 奥のうで：くさりの鉤
    h=arm(s1,p['ha'],p['he'],True);fist(h,.62)
    if p['hook']: 
        L=4+p['chain']*6
        for i in range(4): A.put(IRON,[[P(add(h,(i*.5,2+i*2.4)),.95),P(add(h,(i*.5+.5,3.4+i*2.4)),.95)]],shade=.75,blot=.7,blotc=RUST,rad=.9,drop=.4)
        hookpic(A,add(h,(2.2,10)),70,.95)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    # 背中のこぶと、ささった骨
    for u,v,an in((-9,22,205),(-10.5,17,190),(-7,26,228)): q=T(u+2,v);r=math.radians(an);A.put(BONE,[[P(q,1.1),P((q[0]+math.cos(r)*8,q[1]+math.sin(r)*8),.25)]],blot=.4,blotc=(130,70,50),rad=1,shade=.9)
    if V==2:      # 背中に ささった もりと ふじつぼ
        for u,v,an,l in((-7,24,222,20),(-9,15,196,17)): q=T(u,v);r=math.radians(an);e=(q[0]+math.cos(r)*l,q[1]+math.sin(r)*l);A.put(WOOD,[[P(q,1.1),P(e,.9)]],rad=1,lines=.2);A.put(IRON,[[P(e,.9),P(add(e,(-3,1)),.3)],[P(e,.9),P(add(e,(-1,-3)),.3)]],rad=.8,blot=.6,blotc=RUST)
    if V==3:      # 背中の 長い骨のとげ
        for u,v,an,l in((-8,8,184,12),(-10,14,192,16),(-10,20,208,19),(-7,26,228,20),(-2,29,248,15)): q=T(u+2,v);r=math.radians(an);A.put(BONE,[[P(q,2.0),P((q[0]+math.cos(r)*l*.6,q[1]+math.sin(r)*l*.6),1.2),P((q[0]+math.cos(r+.25)*l,q[1]+math.sin(r+.25)*l),.25)]],blot=.5,blotc=(110,40,40),rad=1.4,shade=.9)
    b=p['bel'];A.put(SKIN,[[P(T(-1,-1),9.0),P(T(3+b,6),11.4),P(T(1,14),11.0),P(T(0,21),9.4),P(T(3,26),6.0)]],rad=8,blot=.55,blotc=ROT,grit=.14)
    if HD>1:      # 細かい絵の描きこみ：背中の あらい毛、はらの血管と ぬったきず
        for i in range(16): u,v=-9.6+(i%4)*1.3+i*.22,8+i*1.15;q=T(u,v);r=math.radians(150+i*5%46);A.put((58,48,40),[[P(q,.42),P((q[0]+math.cos(r)*(2.6+i%3),q[1]+math.sin(r)*(2.2+i%3)+1.4),.1)]],drop=.2,rad=.5)
        for s_ in((-6,15,-2,9),(-7,8,-3.4,3),(-3,19,.6,14)): A.tint((72,62,82),.55,[[P(T(s_[0],s_[1]),.32),P(T((s_[0]+s_[2])/2+.8,(s_[1]+s_[3])/2),.3),P(T(s_[2],s_[3]),.18)]],blur=.18)
        A.tint((120,40,38),.85,[[P(T(-6.4,13),.4),P(T(-3,11.4),.45),P(T(.4,12.4),.35)]],blur=.15)
        for i in range(5): u=-5.8+i*1.4;A.put((40,30,30),[[P(T(u,13.4-abs(i-2)*.2),.2),P(T(u+.3,10.9+abs(i-2)*.2),.2)]],drop=.2,rad=.4)
    # エプロン：人の顔の皮を ぬいあわせたもの
    A.put(APR,polys=[[T(3,21),T(9,20),T(14+b,10),T(14.6+b,2),T(12,-7),T(9.6,-14),T(7,-11),T(4.6,-16),T(1.6,-11),T(-1.6,-14.4),T(-3.6,-6),T(-3,4),T(.4,13)]],rad=3.4,blot=.55,blotc=STAIN,lines=.06,ang=85,grit=.14,drop=.7)
    for (u,v),r in(((5.6,8),1.0),((6.6,-4),.85)):     # エプロンの顔（目と口のあな）
        for du in(-2.0,2.0): A.tint((36,16,16),.95,[[P(T(u+du*r-.5,v+1.7),.75*r),P(T(u+du*r+.5,v+1.5),.8*r)]],blur=.15)
        A.tint((36,16,16),.95,[[P(T(u,v-2.6*r),1.1*r),P(T(u+.3,v-3.8*r),.9*r)]],blur=.15);A.tint((226,196,160),.4,[[P(T(u,v+.6),1.0*r)]*2],blur=.6)
    if V==2:      # 魚とりのあみ・ふじつぼ
        for i in range(5): A.tint((40,60,66),.7,[[P(T(-3+i*3.4,12),.3),P(T(1+i*3.0,-8),.3)],[P(T(1+i*3.0,12),.3),P(T(-3+i*3.4,-8),.3)]],blur=.1)
        for u,v,w in((-6,18,1.6),(-7.6,13,1.3),(-4,22,1.2),(8,17,1.2),(12,6,1.4)): A.put((210,208,190),[[P(T(u,v),w)]*2],rad=1.2,grit=.2);A.tint((30,42,48),.95,[[P(T(u,v),w*.42)]*2],blur=.1)
    if V==3:      # 顔をもっと。光る古い字
        for u,v,r in((0,15,.8),(11,14,.75),(1.4,-9,.7),(11.6,3,.7),(-.6,4,.7)):
            A.put(APR,[[P(T(u,v),2.7*r),P(T(u,v-2.4),2.1*r)]],rad=1.8,blot=.4,blotc=STAIN,drop=.6)
            for du in(-1.1,1.1): A.tint((26,8,10),.95,[[P(T(u+du,v+.8),.7*r)]*2],blur=.12)
            A.tint((26,8,10),.95,[[P(T(u,v-1.4),.8*r),P(T(u,v-2.8),.8*r)]],blur=.12)
        for u,v in((-7,16),(-7.6,9),(-5,22)): A.tint((255,70,40),.95,[[P(T(u,v),.45),P(T(u+2.6,v+1.6),.4),P(T(u+2.2,v-1.6),.35)]],blur=.25)
    A.tint((70,44,36),.8,[[P(T(-1.6,2.6),.3),P(T(5,1.4),.3),P(T(13,2.8),.3)]],blur=.1)
    for i in range(6): q=T(-.4+i*2.4,2.0+(i%2)*.4);A.put((58,42,40),[[P(add(q,(0,-1.2)),.26),P(add(q,(.3,1.2)),.26)]],drop=0,rad=.5)
    A.put(WOOD,[[P(T(-9.4,1),1.2),P(T(-3,-.4),1.2)]],rad=1);A.put(WOOD,[[P(T(3,21),.8),P(T(-1,26),.8)]],rad=.9)
    # 頭：豚のような大男
    r=math.radians(p['hd']);n=T(5,28);c=add(n,(3.4,-3.6));R=lambda x,y:(c[0]+(x*math.cos(r)-y*math.sin(r))*1.06,c[1]+(x*math.sin(r)+y*math.cos(r))*1.06)
    S_([[P(T(2,25),6.6),P(R(-2,2),6.0)]],.95,rad=4)
    j=math.radians(p['jaw']*28);J=lambda x,y:R(.5+x*math.cos(j)-y*math.sin(j),2.4+x*math.sin(j)+y*math.cos(j))
    if p['jaw']>.15: A.put(BLK,polys=[[R(1,1.4),R(8.6,2.4),J(8,1),J(0,2)]],drop=0)
    S_([[P(J(-1.4,1.6),4.0),P(J(3,2.8),3.6),P(J(7,2.2),2.4)]],.88,rad=3)
    S_([[P(R(-1.4,-2),6.2),P(R(2.4,-1.8),5.6)]],1.04,rad=4.6,polys=[[R(2,-5),R(6.6,-3),R(8.6,-.6),R(9,3),R(2,3.6)]])
    A.put(PINK,[[P(R(8.6,-.4),2.5),P(R(9.8,.2),2.6)]],rad=2,blot=.4,blotc=ROT,drop=.5);A.tint(BLK,.95,[[P(R(10.2,-.7),.65),P(R(10.4,-.2),.6)],[P(R(9.9,1.4),.6)]*2],blur=.08)        # 鼻
    A.put(PINK,polys=[[R(-1.6,-5.4),R(-6.4,-9.6),R(-6.8,-5),R(-4,-2.2)]],rad=1.6,blot=.5,blotc=ROT);A.tint((60,24,26),.8,polys=[[R(-2.4,-5),R(-5.4,-8),R(-5.4,-5.2)]],blur=.3)     # 耳
    A.tint(BLK,.95,[[P(R(4.2,-2.4),1.5),P(R(5.6,-2.0),1.2)]],blur=.12);S_([[P(R(2.4,-4.6),1.2),P(R(5.2,-4.3),1.4),P(R(7,-3.2),.9)]],1.05,rad=1.4,drop=.7)
    for x,l in((5.4,5.4),(7.6,3.4)) if V==1 else ((5.0,7.4),(7.8,4.6)) if V==2 else ((3.2,5),(5.2,12),(8.0,7)): A.put(BONE,[[P(J(x,1.4),1.0),P(J(x+.8,1.2-l*.6),.8),P(J(x+.5,1.2-l),.2)]],rad=1,blot=.35,blotc=(130,90,50),drop=.5)     # きば
    for i in range(4): A.tint((70,40,36),.7,[[P(R(-3+i*.4,-6.6+i*2.4),.25),P(R(.2+i*.5,-7+i*2.4),.25)]],blur=.12)        # 頭のぬいあと
    A.tint((130,24,26),.6,[[P(R(5,3.4),.8),P(J(5.4,3),.7)]],blur=.5)
    if HD>1:      # 頭の あらい毛と、鼻のしわ
        for i in range(9): q=R(-5.4+i*1.0,-4.6-math.sin(i/8*math.pi)*1.6);A.put((58,48,40),[[P(q,.4),P(add(q,(-1.6-i%2*.6,-2.4-i%3*.7)),.1)]],drop=.2,rad=.5)
        for i in range(3): A.tint((66,40,38),.7,[[P(R(6.0+i*.9,-1.4),.2),P(R(6.5+i*.9,1.0),.2)]],blur=.1)
    if V==2:      # さめの あごの骨を かぶとに
        A.put(BONE,[[P(R(-6,1),1.6),P(R(-5,-6),1.8),P(R(1,-9),2.0),P(R(7.4,-7),1.7),P(R(10.4,-3.4),1.0)]],rad=1.8,blot=.5,blotc=(120,120,96),grit=.14)
        for i in range(7): t=i/6;x,y=-5+t*14,-5.6-math.sin(t*math.pi)*2.6+t*1.6;A.put(BONE,[[P(R(x,y),.95),P(R(x+.4,y+3.2),.2)]],rad=.8,shade=1.2,drop=.4)
        A.put(BONE,polys=[[R(-3,-8),R(-9,-15),R(1,-10.4)]],rad=1.4,shade=.95,blot=.5,blotc=(110,120,110))
    if V==3:      # 角のかんむり
        for (x,y),(mx,my),(ex,ey),s_ in(((2,-6),(5,-13),(1.4,-19),.7),((-3,-6),(-9,-11),(-9.4,-19),1.0),((4.4,-5.4),(10,-10),(9.6,-16),.95),((-.4,-7),(-1.4,-13),(-4,-17),.85)): A.put((74,60,58),[[P(R(x,y),2.0),P(R(mx,my),1.5),P(R(ex,ey),.3)]],rad=1.5,shade=s_*1.2,lines=.4,ang=20,blot=.4,blotc=(30,22,26))
        A.put(IRON,[[P(R(-5.4,-4.4),1.3),P(R(0,-6.6),1.5),P(R(6.4,-4.6),1.2)]],rad=1.2,blot=.5,blotc=RUST);A.tint((255,60,30),1,[[P(R(1.4,-6.2),.9)]*2],blur=.3)
    # 手前のうで：肉切り包丁
    an=math.radians(p['ca']);b=an-math.radians(p['ce']);e=(s2[0]+math.cos(an)*13,s2[1]+math.sin(an)*13);h=(e[0]+math.cos(b)*13,e[1]+math.sin(b)*13)
    k=math.radians(p['ka']);K=lambda u,v:(h[0]+u*math.cos(k)-v*math.sin(k),h[1]+u*math.sin(k)+v*math.cos(k))
    A.put(WOOD,[[P(K(-5,0),1.4),P(K(7,0),1.3)]],lines=.15,rad=1.2)
    bl=[K(6,-3),K(9,-4.6),K(30,-5.6),K(31.6,-3),K(31,8.4),K(27,9.6),K(18,8.6),K(12,9.8),K(8,8),K(6.4,3)]
    if V==2:      # のこぎりざめの刃
        bl=[K(6,-2.6),K(12,-3.6),K(38,-2.8),K(41,0),K(38,3.4),K(12,4.4),K(6,3)]
        for i in range(6):
            for s_ in(-1,1): A.put(BONE,[[P(K(12+i*4.8,s_*3),1.2),P(K(14+i*4.8,s_*7.6),.25)]],rad=1,shade=1.1,blot=.3,blotc=(130,120,90))
    if V==3:      # 両刃の大おの
        bl=[K(20,-2),K(17,-11),K(24,-15),K(34,-13),K(37,-6),K(33,-1.6),K(33,2),K(37,7),K(34,14),K(24,16),K(17,12),K(20,2.4)];A.put(WOOD,[[P(K(-8,0),1.5),P(K(34,0),1.4)]],lines=.15,rad=1.2)
    A.put(IRON,polys=[bl],rad=2.4,blot=.55,blotc=RUST,grit=.14,drop=.6)
    A.tint((232,226,216),.8,[[P(K(31,8),.5),P(K(27,9),.5),P(K(18,8.1),.5),P(K(12,9.2),.5)]] if V==1 else [],blur=.2) if V==1 else None;A.tint((124,18,22),.85,[[P(K(29,6),2.2),P(K(22,6.4),1.4),P(K(16,7),1.8)],[P(K(27,0),1.0),P(K(26,5),1.2)]],blur=.6);A.put(BLK if V<3 else APR,[[P(K(27.4,-2.2),1.2 if V<3 else 3)]*2],drop=0)
    arm(s2,p['ca'],p['ce'],False);fist(h,1.02)
    A.put(CLO,[[P(T(-8,25),2.6),P(T(-3,28),3.0),P(T(2,26.4),2.2)]],rad=2,lines=.15,ang=60,blot=.5,blotc=(40,30,30))
    im=A.finish((1.0,.99,.96),.58);im[(G+1)*HD:]=0
    if p['eye']: e=R(5.2,-2.2);px(im,e,((255,120,40),(120,235,255),(255,60,30))[V-1]);px(im,(e[0]-1,e[1]),(150,40,20))
    return Image.fromarray(im,'RGBA')
idle=[Q(),Q(h=23.4,bel=.5,hd=9,ca=72),Q(h=23,bel=.9,hd=11,ca=74),Q(h=23.4,bel=.5,hd=8,ca=72)]
walk=[Q(nfx=-12,ffx=13,h=23),Q(nfx=-4,nfy=3,ffx=5,h=24.6,ca=78,hd=9),Q(nfx=7,nfy=2,ffx=-4,h=24.4,ca=84),Q(nfx=13,ffx=-11,h=23,ca=80),Q(nfx=5,ffx=-3,ffy=3,h=24.6,hd=9),Q(nfx=-5,ffx=8,ffy=2,h=24.4,ca=64)]
chop=[Q(ca=-112,ce=30,ka=-150,lean=-8,nfx=-12,ffx=9,hd=-8,jaw=.6),Q(ca=-120,ce=34,ka=-165,lean=-13,nfx=-13,ffx=10,h=23,hd=-12,jaw=.9),Q(ca=20,ce=8,ka=14,lean=34,nfx=-17,ffx=17,h=19,hd=14,jaw=.8,x=5),Q(ca=34,ce=6,ka=30,lean=40,nfx=-17,ffx=17,h=18,hd=20,jaw=.4,x=6)]
swing=[Q(ca=150,ce=-10,ka=168,lean=-2,nfx=-10,ffx=12,hd=0,jaw=.4),Q(ca=8,ce=4,ka=-6,lean=22,nfx=-15,ffx=16,h=20,hd=4,jaw=.8,x=4),Q(ca=-30,ce=0,ka=-50,lean=16,nfx=-14,ffx=15,h=21,jaw=.5,x=4)]
throw=[Q(ha=-150,he=30,lean=-8,hd=-4,jaw=.4,nfx=-12,ffx=10),Q(ha=-100,he=60,lean=-12,hd=-8,jaw=.7,nfx=-12,ffx=10),Q(ha=-4,he=0,lean=20,hd=2,jaw=.9,hook=0,nfx=-15,ffx=16,h=21,ca=132,ce=20,ka=150)]
pullp=[Q(ha=20,he=40,lean=-6,hd=2,jaw=.6,hook=0,nfx=-13,ffx=14,h=21,ca=120,ka=140),Q(ha=40,he=70,lean=-14,hd=-4,jaw=.8,hook=0,nfx=-13,ffx=14,h=20,ca=128,ka=146)]
eat=[Q(ha=36,he=96,lean=18,hd=26,jaw=.7,h=20,nfx=-12,ffx=13),Q(ha=30,he=104,lean=20,hd=20,jaw=.1,h=20,nfx=-12,ffx=13)]
hurt=[Q(lean=-18,hd=-24,jaw=1,ca=110,ha=100,h=22,x=-3),Q(lean=-4,hd=-6,jaw=.4,h=22.6)]
death=[hurt[0],Q(lean=26,h=15,hd=30,ca=80,ha=70,nfx=-14,ffx=8,eye=0,jaw=.6),Q(lean=62,h=10,x=2,hd=44,ca=50,ce=0,ka=10,ha=40,nfx=-20,ffx=-8,eye=0,jaw=.4),Q(lean=82,h=10,x=0,hd=70,ca=20,ce=0,ka=4,ha=20,he=0,nfx=-24,ffx=-18,eye=0,jaw=.3)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k!='hook' else a[k] for k in a}
c3=chop[3];stuck=[c3,dict(c3,lean=36,h=19,jaw=.7,hd=12),dict(c3,lean=42,hd=22),dict(c3,lean=33,h=19.4,jaw=.9,hd=6)]
ANIMS=dict(idle=(5,1,idle),walk=(8,1,walk),
 chop=(12,0,[M_(idle[0],chop[0]),chop[0],chop[0],chop[1],chop[0],chop[1],chop[2],c3,c3]),stuck=(10,1,stuck),
 swing=(12,0,[M_(idle[0],swing[0]),swing[0],swing[0],dict(swing[0],lean=-6,hd=-4),dict(swing[0],lean=-6,hd=-4),swing[1],swing[2],swing[2],idle[0]]),
 throw=(10,0,[throw[0],throw[1],throw[0],throw[1],throw[0],throw[1],throw[2]]),hookout=(6,1,[throw[2],dict(throw[2],jaw=.5)]),pull=(8,1,[pullp[0],pullp[1]]),
 eat=(6,1,eat),roar=(9,1,[Q(lean=-14,hd=-22,jaw=1.1,ca=120,ha=110,h=22),Q(lean=-17,hd=-26,jaw=1.2,ca=126,ha=116,h=21.6)]),hurt=(9,0,hurt),death=(7,0,death))
KIN=dict(butcher_orc=1,shark_orc=2,face_orc=3)
def save(name='butcher_orc'):
    use(KIN[name]);R=os.path.join(HERE,'..','..','..');sheet(R,name,{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
    if name!='butcher_orc': return
    A=Parts(24,20);hookpic(A,(5,6),0,1);Image.fromarray(A.finish((1,.99,.96),.55),'RGBA').save(os.path.join(R,'assets','sprites','orc_hook.png'))
if __name__=='__main__':
    for n in sys.argv[1:] or KIN: save(n)
