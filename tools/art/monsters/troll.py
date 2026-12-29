"""トロール（troll）＝墓背負い（はかしょい）。背中に墓石がめりこんだ、こけだらけの巨人。引きぬいた木をこん棒にしている"""
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G=250,176,162;CX=112
SKIN=(128,136,118);ROT=(72,92,58);MOSS=(80,112,54);STONE=(136,136,140);STON2=(84,92,84);BLK=(8,5,8);WOOD=(104,78,56);BARK=(58,42,36);BONE=(220,206,176);MEAT=(142,44,46);CLO=(76,62,54)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=36,lean=24,nfx=-13,nfy=0,ffx=15,ffy=0,ca=74,ce=24,ka=60,ha=70,he=26,hd=4,jaw=.15,n=3,eye=1,rock=0,club=1)
def Q(**k): d=dict(D);d.update(k);return d
def grave(A,c,ang,s=1.,sh=1):
    a=math.radians(ang);R=lambda u,v:(c[0]+(u*math.cos(a)-v*math.sin(a))*s,c[1]+(u*math.sin(a)+v*math.cos(a))*s)
    A.put(STONE,polys=[[R(-7,9),R(-7,-6),R(-5.4,-10),R(-2,-12),R(2,-12),R(5.4,-10),R(7,-6),R(7,9)]],rad=2.6,blot=.6,blotc=STON2,grit=.2,shade=sh,drop=.7)
    A.tint((50,50,56),.85,[[P(R(0,-8.4),.7*s),P(R(0,1),.7*s)],[P(R(-3,-5),.65*s),P(R(3,-5),.65*s)]],blur=.15);A.tint((46,46,50),.7,[[P(R(6,-7),.25),P(R(2.4,-1),.3),P(R(4,5),.25)]],blur=.1)
    A.tint(MOSS,.75,[[P(R(-6,6),2.2*s),P(R(0,8),1.8*s),P(R(5,7),1.4*s)],[P(R(-6,-7),1.2*s)]*2],blur=.6)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean'])
    T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=4.4,blot=.75,blotc=ROT,grit=.18),**k))
    mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.1);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,G-4-fy);o=(hip[0]+(6 if far else -5),hip[1]+2);k=bend(o,f,17,17,-1)
        S_([[P(o,9.4),P(mid(o,k,.5),8.4),P(k,6.4)]],sh);S_([[P(k,6.6),P(mid(k,f,.4,-1),6.6),P(f,5.0)]],sh);A.tint((180,184,160),.4,[[P(k,3.4)]*2],blur=1.2)
        S_([[P(add(f,(-2,.6)),4.0),P(add(f,(5,.8)),3.8),P(add(f,(11,1.8)),2.6)]],sh)
        for i in range(3): q=add(f,(9.6+i*1.9,2.0+i*.3));A.put(BONE,[[P(q,1.0),P(add(q,(1.8,.9)),.4)]],shade=sh*.9,rad=.9,drop=.3)
    def arm(s,an,el,far):
        sh=.56 if far else 1;an=math.radians(an);e=(s[0]+math.cos(an)*21,s[1]+math.sin(an)*21);b=an-math.radians(el);h=(e[0]+math.cos(b)*22,e[1]+math.sin(b)*22)
        S_([[P(s,9.4),P(mid(s,e,.45),7.6),P(e,5.6)]],sh);S_([[P(e,5.8),P(mid(e,h,.4),7.4),P(h,5.0)]],sh)
        A.tint(MOSS,.6*sh,[[P(add(s,(-2,-5)),3.0),P(mid(s,e,.5,-2),2.0)]],blur=1);A.tint((60,66,54),.55,[[P(mid(e,h,.3,-2),.5),P(mid(e,h,.8,1),.4)]],blur=.3)
        for t in(.7,.82): q=mid(e,h,t);n=(-math.sin(b)*5.2,math.cos(b)*5.2);A.put((92,88,88),[[P(add(q,n),.9),P(add(q,(-n[0],-n[1])),.9)]],shade=sh,drop=.6,rad=1)
        return h
    def fist(h,sh): S_([[P(h,5.6),P(add(h,(1.6,.6)),5.2)]],sh,rad=3);[A.tint((58,60,50),.7,[[P(add(h,(-2+i*2.6,-3)),.35),P(add(h,(-1.4+i*2.6,3.4)),.35)]],blur=.15) for i in range(3)]
    s1,s2=T(10,33),T(-3,34)
    h=arm(s1,p['ha'],p['he'],True)
    if p['rock']: grave(A,add(h,(3,-6)),18,1.05,.95)
    fist(h,.62)
    leg(p['ffx'],p['ffy'],True)
    # 背中の墓石（のこりの数）
    for i,(u,v,an,s) in enumerate(((-15,13,-62,.86),(-17,26,-40,1.0),(-10,40,-14,1.08))):
        if i<p['n']: grave(A,T(u,v),an+p['lean'],s,.92)
        else: c=T(u+4,v-1);A.put(MEAT,[[P(add(c,(-2,0)),4.0),P(add(c,(2,1)),3.6)]],rad=2.4,blot=.6,blotc=(70,16,24),drop=.2);A.put(BONE,[[P(add(c,(-2,-1.6)),.8),P(add(c,(1,2)),.7)]],rad=.8)
    leg(p['nfx'],p['nfy'],False)
    # 胴
    A.put(SKIN,[[P(T(-1,-1),13),P(T(3,9),15.4),P(T(0,21),15.6),P(T(-1,32),13.4),P(T(4,39),8.4)]],rad=12,blot=.7,blotc=ROT,grit=.2)
    for i in range(3):
        if i>=p['n']: u,v=((-11,12),(-12.4,24),(-7,36))[i];A.tint(MEAT,.95,[[P(T(u,v),4.4),P(T(u+3,v+1),3)]],blur=.8);A.tint((60,10,18),.9,[[P(T(u-.6,v),2.2)]*2],blur=.6)
    A.tint(MOSS,.75,[[P(T(-10,34),4),P(T(-2,41),4.6),P(T(6,40),2.6)],[P(T(-11,8),3),P(T(-12,18),2.4)]],blur=1.4)
    A.tint((66,70,56),.6,[[P(T(4,28),.5),P(T(12,25),.4)],[P(T(2,4),.5),P(T(9,1),.6),P(T(15,5),.4)],[P(T(6,14),1.2)]*2],blur=.4)
    for i in range(3): q=T(6+i*2.6,22-i*5.4);A.tint(MEAT,.7,[[P(q,.6),P(add(q,(4.5,1.8)),.4)]],blur=.3)
    A.put(CLO,polys=[[T(-12,3),T(14,1),T(15,-7),T(11,-13),T(9,-8),T(5,-19),T(1,-10),T(-4,-17),T(-8,-9),T(-13,-12)]],rad=3,lines=.18,ang=85,blot=.5,blotc=(40,32,30),drop=.6)
    for i in range(4): q=T(-8+i*6.4,1.6-(i%2));A.put(BONE,[[P(q,2.3),P(add(q,(.4,1.8)),1.8)]],rad=1.5,blot=.4,blotc=(120,92,60),drop=.5);A.tint(BLK,.95,[[P(add(q,(-.8,-.1)),.55)]*2,[P(add(q,(.9,-.1)),.55)]*2],blur=.08)     # どくろの腰かざり
    # 頭：小さくて低い。大きな下あご
    r=math.radians(p['hd']);n=T(11,38);c=add(n,(6,-1));R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r))
    S_([[P(T(5,37),8.6),P(R(-2,1),7)]],.95)
    j=math.radians(p['jaw']*28);J=lambda x,y:R(x*math.cos(j)-y*math.sin(j),2.8+x*math.sin(j)+y*math.cos(j))
    if p['jaw']>.2: A.put(BLK,polys=[[R(1,2),R(9,2.6),J(9,1),J(0,2)]],drop=0)
    S_([[P(R(-1,-2.4),6.6),P(R(3,-2.2),6.0)]],1.05,rad=4.6,polys=[[R(2,-6),R(7.6,-4.4),R(9,-1),R(8.8,2.6),R(1,3)]])
    S_([[P(J(-1,1.6),5.0),P(J(5,3.4),5.2),P(J(9.4,2.6),3.8)]],.98,rad=3.6)
    S_([[P(R(7.6,-2),2.2),P(R(10,1.0),2.7)]],1.12,rad=2);A.put(SKIN,polys=[[R(-3,-3),R(-9,-6.6),R(-7,-1.6),R(-4,1)]],rad=1.8,blot=.6,blotc=ROT)      # 鼻・耳
    A.tint(BLK,.95,[[P(R(4.6,-2.8),1.6),P(R(6.2,-2.4),1.3)]],blur=.12);S_([[P(R(2.4,-5.4),1.6),P(R(6,-4.9),1.9),P(R(8.2,-3.6),1.2)]],1.08,rad=1.6,drop=.8)
    for x,l in((3.6,4),(6,7),(8.4,3.6),(10.6,5.4)): A.put(BONE,[[P(J(x,.4),1.25),P(J(x+.4,.2-l*.6),.9),P(J(x-.1,.2-l),.25)]],rad=1.1,blot=.4,blotc=(120,90,50),drop=.5)
    A.tint(MOSS,.7,[[P(R(-3,-8),2.2),P(R(1,-8.6),1.8)],[P(J(3,7),1.6),P(J(7,7),1.3)]],blur=.8)
    for i in range(5): q=J(1.5+i*2,6.6);A.put((74,94,52),[[P(q,.8),P(add(q,(-.8,4+i%2*3)),.3)]],rad=.8,lines=.2,ang=80,drop=.2)      # こけのひげ
    # 手前のうで：木のこん棒
    an=math.radians(p['ca']);b=an-math.radians(p['ce']);e=(s2[0]+math.cos(an)*21,s2[1]+math.sin(an)*21);h=(e[0]+math.cos(b)*22,e[1]+math.sin(b)*22)
    k=math.radians(p['ka']);K=lambda u,v:(h[0]+u*math.cos(k)-v*math.sin(k),h[1]+u*math.sin(k)+v*math.cos(k))
    if p['club']:
        A.put(WOOD,[[P(K(-10,0),2.6),P(K(6,0),3.2),P(K(22,.6),5.0),P(K(38,-.4),7.2),P(K(47,0),7.0)]],lines=.28,ang=-p['ka'],rad=5,blot=.5,blotc=BARK,grit=.2,drop=.7)
        for u,v,w in((26,-5,-1),(36,7,1),(42,-7,-1),(31,6,1)): A.put(WOOD,[[P(K(u,v*.8),1.8),P(K(u+3,v*1.5+w*2),1.3),P(K(u+6,v*1.6+w*4),.4)]],lines=.2,rad=1.4,shade=.9)
        A.put(BARK,[[P(K(51,0),4.6)]*2],shade=1.3,rad=2,drop=.3);A.tint(MOSS,.6,[[P(K(30,-5),2.4),P(K(42,-5),2.0)]],blur=.8);A.tint((116,20,24),.8,[[P(K(48,3),3.2),P(K(40,5),2)]],blur=.8)
    arm(s2,p['ca'],p['ce'],False);fist(h,1.02)
    im=A.finish((1.0,1.0,.96),.56);im[G+1:]=0
    if p['eye']: e=R(5.6,-2.6);px(im,e,(255,190,70));px(im,(e[0]+1,e[1]),(200,90,30))
    return Image.fromarray(im,'RGBA')
idle=[Q(),Q(h=35.4,hd=7,ca=76,ha=72),Q(h=35,hd=10,ca=78,ha=74),Q(h=35.4,hd=7,ca=76,ha=72)]
walk=[Q(nfx=-18,ffx=18,h=34.6),Q(nfx=-5,nfy=5,ffx=6,h=36.6,lean=27,ca=84,ha=60),Q(nfx=12,nfy=3,ffx=-7,h=36,lean=26,ca=92,ha=54),Q(nfx=18,ffx=-17,h=34.6,ca=90,ha=58),Q(nfx=6,ffx=-4,ffy=5,h=36.6,lean=27,ca=78,ha=72),Q(nfx=-8,ffx=13,ffy=3,h=36,lean=26,ca=66,ha=82)]
slam=[Q(ca=-104,ce=26,ka=-128,lean=2,nfx=-17,ffx=14,hd=-6,jaw=.6,h=36),Q(ca=-112,ce=30,ka=-140,lean=-5,nfx=-18,ffx=15,hd=-10,jaw=.9,h=35),Q(ca=26,ce=10,ka=22,lean=48,nfx=-23,ffx=24,h=28,hd=8,jaw=.7,x=6),Q(ca=36,ce=8,ka=20,lean=52,nfx=-23,ffx=24,h=27,hd=16,jaw=.3,x=6)]
sweep=[Q(ca=140,ce=-14,ka=160,lean=16,nfx=-14,ffx=17,jaw=.4),Q(ca=20,ce=6,ka=8,lean=34,nfx=-19,ffx=21,h=31,hd=2,jaw=.7,x=5),Q(ca=-20,ce=0,ka=-36,lean=28,nfx=-18,ffx=20,h=32,jaw=.5,x=5)]
take=[Q(ha=-150,he=30,lean=20,hd=10,jaw=.5),Q(ha=-116,he=50,lean=6,hd=-6,jaw=.8,rock=1,nfx=-16,ffx=15),Q(ha=-10,he=0,lean=40,hd=0,jaw=.9,nfx=-20,ffx=22,h=31,ca=110,ka=100)]
kneel=[Q(h=20,lean=46,hd=24,jaw=.5,nfx=-22,ffx=17,ca=60,ce=20,ka=20,ha=74,he=10,eye=1),Q(h=19,lean=50,hd=30,jaw=.7,nfx=-22,ffx=17,ca=62,ce=20,ka=18,ha=76,he=10)]
hurt=[Q(lean=6,hd=-20,jaw=1,ca=96,ha=96,h=35,x=-4)]
death=[hurt[0],kneel[1],Q(lean=72,h=17,x=4,hd=40,nfx=-32,ffx=-16,ca=40,ce=0,ka=10,ha=36,eye=0,jaw=.5),Q(lean=86,h=15,x=2,hd=60,nfx=-38,ffx=-30,ca=18,ce=0,ka=2,ha=14,he=0,eye=0,jaw=.3)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('rock','club','n') else a[k] for k in a}
T2=dict(take[1],lean=2,ha=-124);thr=take[2]
ANIMS=dict(idle=(4,1,idle),walk=(7,1,walk),
 slam=(12,0,[M_(idle[0],slam[0]),slam[0],slam[0],slam[1],slam[0],slam[1],slam[1],slam[2],slam[3],slam[3]]),down=(5,1,[slam[3],dict(slam[3],h=26,hd=22,jaw=.6)]),
 sweep=(12,0,[M_(idle[0],sweep[0]),sweep[0],sweep[0],dict(sweep[0],lean=10,hd=-4),dict(sweep[0],lean=8,hd=-5),dict(sweep[0],lean=8,hd=-5),sweep[1],sweep[2],sweep[2],idle[0]]),
 take=(9,0,[M_(idle[0],take[0]),take[0],take[0],take[1],T2,take[1],T2,thr,thr]),kneel=(5,1,kneel),hurt=(8,0,hurt+[M_(hurt[0],idle[0])]),death=(6,0,death))
def save():
    # 背中の墓石の数ごとに、同じ動きを作る（_2・_1・_0 が残りの数。3つのときは何もつけない）
    al={}
    for n in(3,2,1,0):
        for k,(f,l,ps) in ANIMS.items():
            if k=='take' and n==0: continue
            fs=[]
            for i,p in enumerate(ps): fs.append(fig(dict(p,n=n-(k=='take' and i>=3))))
            al[k+('' if n==3 else '_%d'%n)]=(f,l,fs)
    R=os.path.join(HERE,'..','..','..');sheet(R,'grave_troll',al,14)
    A=Parts(26,30);grave(A,(13,16),0,1.05);Image.fromarray(A.finish((1,1,1),.56),'RGBA').save(os.path.join(R,'assets','sprites','troll_grave.png'))
if __name__=='__main__': save()
