"""溺れた獄長（第3ステージのボス）。水門の番をしたまま おぼれた、背の高い獄長。頭は水の入った鉄のかぶとの中で、顔だけがただよっている。武器はくさりのついた いかり。
第2形態（_2）は かぶとが割れて、首からウナギの群れがはい出す。動きは scripts/enemies/drowned_warden.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=330,222,208,140
COAT=(66,90,96);COATD=(24,38,46);SKIN=(136,158,146);ROT=(70,92,90);IRON=(104,110,112);RUST=(132,76,48);BRASS=(158,124,66);EDGE=(208,206,190);WATER=(60,128,132);DEEP=(16,48,58);WEED=(50,88,52);BLK=(4,6,10);BONE=(200,190,160);EEL=(66,62,70);EELB=(150,132,96);RED=(120,34,32);BARN=(168,160,142)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=46,lean=12,nfx=-14,nfy=0,ffx=16,ffy=0,ca=80,ce=20,ha=88,he=34,hd=0,ka=70,an=1,fl=0,two=0,t=0,eel=.5,sink=0,wh=0,glow=1)
def Q(**k): d=dict(D);d.update(k);return d
def anchor(A,o,k,s=1.):      # いかり。o=つけ根（輪）、k=向き
    c,z=math.cos(math.radians(k)),math.sin(math.radians(k));K=lambda u,v:(o[0]+(u*c-v*z)*s,o[1]+(u*z+v*c)*s);I=lambda t=(),polys=(),**q:A.put(IRON,t,polys,**dict(dict(rad=2.4,blot=.6,blotc=RUST,grit=.3,drop=.5),**q))
    I([[P(K(4+3.6*math.cos(t),3.6*math.sin(t)),1.2) for t in np.linspace(0,6.3,9)]],rad=1);I([[P(K(8,0),2.6),P(K(42,0),3.2)]]);I([[P(K(13,-10),1.8),P(K(13,10),1.8)]]);[I([[P(K(13,v),2.4)]*2]) for v in(-10,10)]
    I([[P(K(26,-21),2),P(K(37,-15),3),P(K(43,0),4),P(K(37,15),3),P(K(26,21),2)]],rad=3)
    for q in(-1,1): I(polys=[[K(16,23*q),K(28,27*q),K(33,18*q),K(27,15*q)]],rad=1.8,shade=1.1)
    I(polys=[[K(41,-4),K(50,0),K(41,4)]],rad=1.8);A.tint(EDGE,.65,[[P(K(10,-1.8),.4),P(K(38,-2),.4)],[P(K(27,-22),.4),P(K(38,-15.6),.4)]],blur=.15)
    for u,v in((22,1.4),(36,-10),(30,17),(40,5)): A.put(BARN,[[P(K(u,v),1.5)]*2],rad=1,drop=.4)
    A.put(WEED,[[P(K(13,8),1),P(add(K(13,8),(-1,8)),.8),P(add(K(13,8),(1,15)),.3)],[P(K(30,-18),.9),P(add(K(30,-18),(1,9)),.3)]],rad=.8)
def chain(A,a,b,sag=4):
    n=max(2,int(math.hypot(b[0]-a[0],b[1]-a[1])/3.6));m=((a[0]+b[0])/2,(a[1]+b[1])/2+sag);q=[((1-t)**2*a[0]+2*t*(1-t)*m[0]+t*t*b[0],min(G-1.4,(1-t)**2*a[1]+2*t*(1-t)*m[1]+t*t*b[1])) for t in np.linspace(0,1,n+1)]
    for i in range(n): A.put(IRON,[[P(q[i],1.5 if i%2 else .9),P(q[i+1],1.5 if i%2 else .9)]],rad=1,shade=1.1 if i%2 else .75,blot=.6,blotc=RUST,drop=.5)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']+p['sink']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));two=p['two'];f=p['fl']
    mid=lambda a_,b_,t,o=0:(a_[0]+(b_[0]-a_[0])*t+o,a_[1]+(b_[1]-a_[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    C=lambda t=(),polys=(),sh=1,**k:A.put(COAT,t,polys,shade=sh,**dict(dict(rad=3.4,lines=.2,ang=82,blot=.55,blotc=COATD,drop=.5),**k));B=lambda t=(),polys=(),sh=1,**k:A.put(SKIN,t,polys,shade=sh,**dict(dict(rad=2.4,blot=.5,blotc=ROT,drop=.45),**k));I=lambda t=(),polys=(),sh=1,c=IRON,**k:A.put(c,t,polys,shade=sh,**dict(dict(rad=2.4,blot=.5,blotc=RUST,grit=.2,drop=.55),**k))
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;ft=(hip[0]+fx,min(G-4,G-4-fy)+p['sink']);o=(hip[0]+(4 if far else -4),hip[1]);k=bend(o,ft,23.5,24,-1);C([[P(o,6.6),P(mid(o,k,.5),5.6),P(k,4.2)]],sh=sh*.8)
        I([[P(k,4.6),P(mid(k,ft,.4),4.8),P(ft,4)]],sh=sh*.7,c=(98,78,64),blotc=COATD);I([[P(add(k,(-3.6,-1.4)),1.6),P(add(k,(4,-1)),1.6)]],sh=sh,c=BRASS,rad=1.2);I([[P(add(ft,(-3,.4)),3.6),P(add(ft,(5,1)),3.4),P(add(ft,(10,2)),2)]],sh=sh*.7,c=(98,78,64),blotc=COATD)
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,23);b=an-el;h=X(e,b,23);C([[P(s,6),P(mid(s,e,.5),5),P(e,3.9)]],sh=sh,ang=an);C([[P(e,4),P(mid(e,h,.4),4.4),P(mid(e,h,.8),4.2)]],sh=sh,ang=b);I([[P(X(mid(e,h,.8),b+90,4.4),1.2),P(X(mid(e,h,.8),b-90,4.4),1.2)]],sh=sh,c=BRASS,rad=1)
        B([[P(mid(e,h,.84),2.8),P(h,2.6)]],sh=sh)
        for j in range(4): q=X(h,b+(j-1.5)*17,4);B([[P(h,1.9),P(q,1.4),P(X(q,b+30+j*6,5),.7)]],sh=sh*1.05,rad=1.1,drop=.3)
        for w in(.3,.7): z=mid(s,e,w);A.put(WEED,[[P(z,1),P(add(z,(-f*.6,6)),.9),P(add(z,(.6-f,12)),.3)]],rad=.8,shade=sh)
        return h,b
    s1,s2=T(11,45),T(-9,46)
    # コートのすそ（後ろ）
    C(polys=[[T(-10,46),T(-15,24),add(T(-17,0),(-f*.6,0)),add(T(-21,-22),(-f*1.4,0)),add(T(-24,-40),(-f*2.2,0)),add(T(-16,-33),(-f*1.8,0)),add(T(-13,-42),(-f*2,0)),add(T(-7,-32),(-f,0)),T(-2,-26),T(2,0),T(4,44)]],sh=.62)
    h1,b1=arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    C([[P(T(0,-1),9.6),P(T(0,14),10.6),P(T(1,30),13.4),P(T(1,42),11.6)]],rad=9);C(polys=[[T(-10,6),T(11,6),add(T(15,-10),(f*.2,0)),add(T(17,-27),(-f*.6,0)),add(T(11,-23),(-f*.6,0)),add(T(8,-32),(-f,0)),add(T(3,-22),(-f*.6,0)),T(1,-8),add(T(-4,-26),(-f,0)),add(T(-9,-34),(-f*1.4,0)),add(T(-14,-24),(-f,0)),T(-12,-4)]],sh=.95)
    A.tint(COATD,.8,[[P(T(6,40),.6),P(T(8,20),.6),P(T(6,2),.6)]],blur=.2)
    for v in(12,19,26,33): I([[P(T(9.6,v),1.3)]*2,[P(T(4,v),1.2)]*2],c=BRASS,rad=1)
    I([[P(T(-11,6),2),P(T(1,4.4),2.2),P(T(12,6.4),2)]],c=(70,54,44),rad=1.4)
    # 水門の輪（こし）
    q=T(-1,4);I([[P((q[0]+7*math.cos(t),q[1]+6*math.sin(t)),1.3) for t in np.linspace(0,6.3,13)]],c=RED,blotc=RUST,rad=1.1);[I([[P(q,1),P((q[0]+6.4*math.cos(math.radians(w+p['wh'])),q[1]+5.6*math.sin(math.radians(w+p['wh']))),.9)]],c=RED,rad=.8) for w in(0,120,240)]
    for u,v,l in((-12,38,16),(-6,28,13),(12,30,12),(8,12,10)): z=T(u,v);A.put(WEED,[[P(z,1.2),P(add(z,(-f*.6,l*.5)),1),P(add(z,(-f,l)),.3)]],rad=.8,shade=.9)
    for u,v in((-8,33),(-5,30),(-9,28),(10,16)): A.put(BARN,[[P(T(u,v),1.8)]*2],rad=1.2,drop=.5);A.tint(BLK,.8,[[P(T(u,v),.55)]*2],blur=.12)
    # くさり（肩からななめに）
    chain(A,T(-12,42),T(11,12),3)
    # 頭
    r=math.radians(p['hd']);c=add(T(5,54),(2,-4));R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r));tt=p['t']
    I([[P(T(-6,46),2.6),P(T(4,48),3),P(T(13,45),2.4)]],c=BRASS)
    if not two:
        A.put(DEEP,[[P(R(0,0),11.4)]*2],rad=9);A.put(WATER,[[P(R(0,3),9.8)]*2,[P(R(-5,-2),6),P(R(5,-2),6)]],rad=8,blot=.5,blotc=DEEP,drop=0,shade=.8)
        z=(math.sin(tt*1.5)*1.2,math.cos(tt*1.5)*1);F=lambda x,y:R(x+1.6+z[0],y+.6+z[1])
        B([[P(F(0,-1.4),5.8),P(F(1.4,3),4.4)]],rad=4,sh=1.1,drop=.3);A.tint(BLK,.95,[[P(F(-1.2,-1.4),1.5)]*2,[P(F(3.4,-1.2),1.4)]*2],blur=.2);A.tint(BLK,.95,[[P(F(1.2,3),1.5),P(F(1.4,5),1.3)]],blur=.2)
        for i in range(5): A.put((40,52,50),[[P(F(-4+i*2,-5.6),1),P(F(-6+i*2+math.sin(tt+i)*2,-9),.6),P(F(-7+i*2.4+math.sin(tt+i+1)*2.6,-11),.25)]],rad=.6,drop=0)
        A.tint((235,255,250),.8,[[P(R(-7,-5),.9),P(R(-4,-8),.7)],[P(R(7.4,5),.5),P(R(5.6,7.4),.4)]],blur=.3)
        I([[P(R(11.4*math.cos(t),11.4*math.sin(t)),1.8) for t in np.linspace(0,6.3,17)]],c=BRASS);I([[P(R(-4,-11),1.4),P(R(-3.6,0),1.1),P(R(-4,11),1.4)],[P(R(6.4,-9.4),1.3),P(R(7.4,0),1.1),P(R(6.4,9.4),1.3)],[P(R(-11,2),1.2),P(R(11,2),1.2)]],c=BRASS,rad=1.1)
        for w in range(0,360,45): I([[P(R(11.6*math.cos(math.radians(w)),11.6*math.sin(math.radians(w))),1.5)]*2],c=BRASS,rad=1)
        I([[P(R(-3,-13),2.4),P(R(3,-13),2.4)]],c=BRASS)
    else:
        for i in range(4): w=-160+i*36;I(polys=[[R(11*math.cos(math.radians(w)),11*math.sin(math.radians(w))),R((15+i%2*3)*math.cos(math.radians(w+14)),(12+i%2*4)*math.sin(math.radians(w+14))),R(11*math.cos(math.radians(w+26)),11*math.sin(math.radians(w+26)))]],c=BRASS,rad=1) if 0 else None
        I([[P(R(11.4*math.cos(t),11.4*math.sin(t)),1.8) for t in np.linspace(.5,2.7,8)]],c=BRASS);I(polys=[[R(-11,3),R(-13,-5),R(-8.6,0),R(-8,5)],[R(10,4),R(14,-3),R(12,6)]],c=BRASS,rad=1.2)
        L=p['eel'];E=[(-150,26,.8),(-112,31,1.6),(-78,34,.2),(-40,31,2.6),(-8,30,3.4),(24,25,4.4)]
        for i,(an,l,ph) in enumerate(E):
            l=l*(.7+L*.6);an=an*(1-.95*max(0,L-.8));pts=[]
            for k in range(6): t=k/5;w=math.sin(tt*1.4+ph*2+k*1.3)*(5.4*t)*(1-.5*max(0,L-.8));q=X(X(R(0,3),an+p['hd'],l*t),an+90,w);pts.append(P(q,(3.4-1.2*t)*(1 if i%2 else .9)))
            A.put(EEL,[pts],rad=2.4,shade=.8+.3*(i%2),blot=.5,blotc=(26,22,30),drop=.6);A.tint(EELB,.7,[[(q[0]+.6,q[1]+1.2,.7) for q in pts[1:]]],blur=.4)
            e=pts[-1];d=math.degrees(math.atan2(pts[-1][1]-pts[-2][1],pts[-1][0]-pts[-2][0]));g=16+14*L
            A.put(EEL,[[P(e,2.7),P(X(e,d-g,6),1)],[P(e,2.3),P(X(e,d+g,5.4),.8)]],rad=1.8,shade=1.05,drop=.3);A.tint(RED,.9,[[P(X(e,d,1.6),.9),P(X(e,d,4),.5)]],blur=.2)
            for s in(-1,1):
                for u in(3,4.8): m=X(e,d+s*g*.8,u);A.put(BONE,[[P(m,.5),P(X(m,d-s*90,1.3),.25)]],rad=.4,drop=0)
            A.put((230,220,120),[[P(X(X(e,d-90,1.5),d,.6),.8)]*2],rad=.6,drop=0)
        z=(math.sin(tt)*1,0);B([[P(R(-1+z[0],3),5),P(R(1+z[0],7),4)]],rad=3.4,sh=.9);A.tint(BLK,.95,[[P(R(-2.4,3),1.3)]*2,[P(R(2.6,3.2),1.2)]*2,[P(R(.4,7),1.6)]*2],blur=.2)
    # 手前のうでと いかり
    e=X(s2,p['ca'],23);b=p['ca']-p['ce'];h=X(e,b,24.5);k=p['ka'];n=0
    if p['an']:
        while h[1]+50*math.sin(math.radians(k))>G-1 and n<100: k+=1 if math.cos(math.radians(k))<0 else -1;n+=1
        chain(A,h1 if p['an']<2 else h,X(h,k,2),10);anchor(A,h,k)
    arm(s2,p['ca'],p['ce'],False);C([[P(add(s2,(-2,-1)),7.4),P(add(s2,(2,2)),6.6)]],rad=5,sh=1.05);I([[P(add(s2,(-7,2.4)),1.3),P(add(s2,(-1,7)),1.4),P(add(s2,(7,5)),1.3)]],c=BRASS,rad=1.1)
    for i in range(5): z=add(s2,(-6+i*3,5+abs(i-2)*-.6));I([[P(z,.9),P(add(z,(-f*.3,4)),.7)]],c=BRASS,rad=.7)
    im=A.finish(lift=.44);rs=np.random.RandomState(int(tt*7)+5)
    for i in range(12): z=T(rs.rand()*34-18,rs.rand()*56-34);px(im,z,((130,190,190),(80,140,146))[i%2]);px(im,add(z,(0,1)),(80,140,146))
    if not two:
        q=(math.sin(tt*1.5)*1.2,math.cos(tt*1.5)*1)
        for x in(-1.2,3.4): px(im,R(x+1.6+q[0],-.6+q[1]),(190,255,230) if p['glow']<=1 else (255,120,90))
        for i in range(3): px(im,R(-7+rs.rand()*14,-8+rs.rand()*10),(190,235,235))
    im[(G+3)*HD:]=0;return Image.fromarray(im,'RGBA')
def F(ps): return [dict(p,t=i) for i,p in enumerate(ps)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('two','t','an') else a[k] for k in a}
def seq(two):
    L=lambda **k:Q(**dict(k,two=two,lean=k.get('lean',12)+(6 if two else 0)))
    idle=[L(h=46-[0,.8,1.6,.8][i],fl=[0,.8,0,-.6][i],hd=[0,2,3,1][i],eel=.4+.1*(i%2)) for i in range(4)]
    walk=[]
    for i in range(8): t=i/8*2*math.pi;walk.append(L(nfx=1+math.cos(t)*17,nfy=max(0,math.sin(t))*6,ffx=1-math.cos(t)*17,ffy=max(0,-math.sin(t))*6,h=45+abs(math.sin(t))*1.8,lean=15+math.sin(t)*2,ca=84+math.sin(t)*7,ha=88-math.sin(t)*16,fl=3+math.sin(t),eel=.5))
    s0=L(lean=-4,ca=160,ce=30,ka=200,ha=40,he=30,x=-6,h=44,nfx=-20,ffx=17,glow=2,hd=-4);s1=L(lean=30,ca=40,ce=10,ka=14,ha=110,he=20,x=8,h=39,nfx=-25,ffx=24,fl=8,hd=8,eel=.8);s2=L(lean=26,ca=0,ce=10,ka=-34,ha=120,x=9,h=40,nfx=-24,ffx=24,fl=6,eel=.7)
    slash=[M_(idle[0],s0),s0,s0,s0,dict(s0,x=-7),s1,s2,s2,M_(s2,idle[0])]
    u0=L(lean=-10,ca=-70,ce=20,ka=-110,ha=-60,he=20,x=-4,h=48,hd=-8,glow=2);u1=L(lean=40,ca=48,ce=4,ka=34,ha=60,he=6,x=8,h=34,nfx=-27,ffx=25,fl=7,hd=12,eel=.9)
    slam=[M_(idle[0],u0),u0,u0,dict(u0,x=-5),dict(u0,x=-5),dict(u0,x=-6),u1,dict(u1,h=33),dict(u1,h=33.6),M_(u1,idle[0])]
    t0=L(lean=-8,ca=170,ce=20,ka=210,ha=20,he=20,x=-8,h=42,nfx=-22,ffx=18,glow=2);t1=L(lean=26,ca=4,ce=4,ka=0,an=0,ha=70,he=20,x=8,h=40,nfx=-25,ffx=24,fl=7);t2=L(lean=-6,ca=30,ce=60,an=0,ha=40,he=60,x=-2,h=42,nfx=-22,ffx=20)
    throw=[M_(idle[0],t0),t0,t0,dict(t0,x=-9),t1,t1,t2,t2]
    v=[L(lean=16,ca=70,ce=80,ka=88,an=0,ha=80,he=96,hd=14,h=44,wh=i*40,fl=1) for i in range(4)]
    dive=[L(lean=10,h=46,an=0),L(lean=20,h=44,sink=34,ca=-30,ha=-40,ce=10,he=10,an=0,hd=-10,fl=-6),L(lean=20,h=44,sink=78,ca=-60,ha=-66,ce=10,he=10,an=0,hd=-10,fl=-9),L(lean=0,h=46,sink=124,ca=-86,ha=-86,ce=4,he=4,an=0,fl=-10)]
    rise=[L(lean=0,h=46,sink=70,ca=-84,ce=6,ka=-90,ha=-70,he=10,fl=8,hd=-14,glow=2,eel=1.1),L(lean=0,h=60,nfy=16,ffy=20,ca=-80,ce=6,ka=-96,ha=-60,he=10,fl=10,hd=-10,glow=2,eel=1.1),L(lean=36,ca=50,ce=4,ka=36,ha=60,he=6,x=6,h=33,nfx=-26,ffx=24,fl=4,hd=12)]
    kn=[L(lean=30+i*2,h=26-i*.8,nfx=-24,ffx=18,ca=70,ce=10,ka=12,ha=84,he=10,hd=20+i*4,eel=.15+.1*i,fl=1) for i in range(2)]
    e0=L(lean=-10,hd=-20,ca=130,ce=30,ka=100,ha=30,he=-20,h=44,eel=.1,glow=2);e1=L(lean=34,hd=10,ca=120,ce=20,ka=90,ha=130,h=38,x=10,nfx=-24,ffx=24,eel=1.5,fl=6);eels=[e0,e0,dict(e0,x=-3),e1,M_(e0,e1,.4),dict(e1,hd=26),M_(e0,e1,.4),dict(e1,hd=-6,x=14)]
    r1=L(lean=-10,hd=-16,ca=130,ce=20,ka=100,ha=20,he=-20,h=48,fl=3,glow=2,eel=1.1);r2=L(lean=-12,hd=-20,ca=136,ce=20,ka=104,ha=14,he=-24,h=48.6,fl=2,glow=2,eel=1.3);roar=[L(lean=2),r1,r2,r1,r2,r1,r2]
    hurt=[L(lean=26+i*2,h=28-i*.6,nfx=-20,ffx=18,ca=90,ce=10,ka=30,ha=90,he=10,hd=24+i*4,eel=.2) for i in range(2)]
    d=[L(lean=-10,h=44,hd=-20,ca=60,ka=60,ha=30,x=-6,fl=-3,eel=1),L(lean=16,h=28,nfx=-20,ffx=16,hd=10,ka=30,eel=.8),L(lean=40,h=22,nfx=-27,ffx=6,hd=30,ca=60,ka=10,ha=70,eel=.5,x=-6),L(lean=70,h=15,nfx=-34,ffx=-18,hd=60,ca=30,ce=4,ka=4,ha=40,he=6,x=-20,eel=.2),L(lean=84,h=12,nfx=-40,ffx=-28,hd=80,ca=8,ce=2,ka=2,ha=14,he=4,x=-30,eel=-.2),L(lean=84,h=12,nfx=-40,ffx=-28,hd=80,ca=8,ce=2,ka=2,ha=14,he=4,x=-30,eel=-.5)]
    return dict(idle=(5,1,F(idle)),walk=(9,1,F(walk)),slash=(11,0,F(slash)),slam=(11,0,F(slam)),throw=(10,0,F(throw)),valve=(8,1,F(v)),dive=(9,0,F(dive)),rise=(9,0,F(rise)),kneel=(5,1,F(kn)),eels=(10,0,F(eels)),roar=(8,0,F(roar)),stagger=(5,1,F(hurt)),death=(6,0,F(d)))
B1,B2=seq(0),seq(1);ANIMS={k:v for k,v in B1.items() if k not in('eels','death')}
for n,v in B2.items(): ANIMS[n if n=='death' else n+'_2']=v
def anch(): A=Parts(64,64);anchor(A,(7,32),0);return Image.fromarray(A.finish(lift=.46),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..')
    with Pool(4) as pool: sheet(R,'drowned_warden',{n:(f,l,pool.map(fig,p)) for n,(f,l,p) in ANIMS.items()},10)
    anch().save(os.path.join(R,'assets','sprites','warden_anchor.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        g=lambda n,i:ANIMS[n][2][i];T=[g('idle',0),g('walk',1),g('slash',3),g('slash',5),g('slam',3),g('slam',6),g('throw',4),g('valve',1),g('dive',2),g('rise',1),g('kneel',0),g('idle_2',0),g('eels_2',3),g('slam_2',3),g('rise_2',0),g('death',4)]
        with Pool(4) as pool: I_=pool.map(fig,T)
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,m in enumerate(I_): m=preview(m,2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
