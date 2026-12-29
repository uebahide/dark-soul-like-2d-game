"""首なしの騎士（headless）。自分の首を くさりの先につけて、ふりまわす。首はまだ生きていて、目が青く光り、さけぶ。
動きは scripts/enemies/headless.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=290,150,138,120
IRON=(122,128,138);DARKI=(62,54,56);EDGE=(210,196,170);RUST=(132,72,42);LEA=(84,58,44);BLK=(6,4,8);MEAT=(150,36,40);SKIN=(176,180,164);ROT=(102,116,112);CLO=(44,58,66);CLOD=(20,26,34);BONE=(216,202,172);HAIR=(40,32,34);CH=(118,114,118)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=28,lean=6,nfx=-9,nfy=0,ffx=11,ffy=0,ca=84,ce=30,ha=100,he=40,fl=0,hx=30,hy=-12,ho=-1,hr=0,jaw=.3,eye=1,sag=8,spurt=1)
# hx,hy＝腰から見た首の場所。ho＝1なら首を手で高くかかげる
def Q(**k): d=dict(D);d.update(k);return d
def head(A,c,rot,jaw,eye):
    r=math.radians(rot);R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r));S_=lambda t=(),polys=(),sh=1,**k:A.put(SKIN,t,polys,shade=sh,**dict(dict(rad=2.4,blot=.6,blotc=ROT,grit=.12,drop=.4),**k))
    for i in range(6): A.put(HAIR,[[P(R(-4+i*1.2,-5),1.3),P(R(-7+i*.9,-1+i%3),1),P(R(-9+i*1.4,6+i%2*3),.3)]],rad=1,shade=1.2+(i%2)*.5,lines=.4,ang=80+rot,drop=.3)
    A.put(MEAT,[[P(R(-1.6,6.6),2.4),P(R(.6,7.4),2.2)]],rad=1.6);A.put(BONE,[[P(R(-.8,7.6),1),P(R(-1,9.2),.8)]],rad=.8)
    S_([[P(R(-.6,-1.6),6.2),P(R(1.6,-.6),5.6)]],[[R(1,-5),R(6.4,-3.4),R(7.2,1),R(6,3.6),R(-1,4)]],rad=4.4)
    S_([[P(R(-.4,4),2.2),P(R(3,5.4+jaw*3.4),2.2),P(R(6.2,4.6+jaw*4),1.5)]],sh=.92,rad=1.8);A.put(BLK,polys=[[R(1.4,2.8),R(6.8,2.4),R(6.6,3.6+jaw*4),R(2,4.2+jaw*2.8)]],rad=.6,drop=0)
    for x in(2.6,4.2,5.8): A.put(BONE,[[P(R(x,2.7),.5),P(R(x,3.9),.3)]],rad=.5,drop=0)
    A.tint(BLK,.92,[[P(R(3.4,-1.6),1.7),P(R(4.6,-1.5),1.4)]],blur=.2);A.tint((60,70,72),.7,[[P(R(3,2),.4),P(R(1.4,4.6),.4)],[P(R(5.8,-3.8),.4),P(R(1.6,-3.8),.5)]],blur=.25);A.tint(BLK,.8,[[P(R(6.9,.5),.7)]*2],blur=.12)
    for i in range(5): A.put(HAIR,[[P(R(-3+i*1.5,-6.4),1.4),P(R(-5+i*1.2,-3.4),.5)]],rad=1,shade=1.3,lines=.4,ang=100+rot,drop=.2)
    return R(4.1,-1.6)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    I=lambda t=(),polys=(),sh=1,**k:A.put(IRON,t,polys,shade=sh,**dict(dict(rad=3,blot=.42,blotc=(104,72,54),grit=.18,drop=.55),**k))
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,min(G-2.6,G-2.6-fy));o=(hip[0]+(3 if far else -2.6),hip[1]);k=bend(o,f,14,14.4,-1)
        A.put(LEA,[[P(o,4.8),P(k,3.4)]],rad=2.6,shade=sh,blot=.5,blotc=BLK);I([[P(add(k,(.4,1)),3),P(mid(k,f,.45,-.5),3.4),P(f,2.4)]],sh=sh);I([[P(add(k,(.8,-1)),2.8),P(add(k,(1,1)),2.4)]],sh=sh*1.1,rad=2)
        I([[P(add(f,(-2,.2)),2.6),P(add(f,(3,.5)),2.4),P(add(f,(7.6,1.2)),1.2)]],sh=sh*.9,rad=2)
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,12.5);b=an-el;h=X(e,b,12.5);A.put(LEA,[[P(s,3.6),P(e,2.8)]],rad=2,shade=sh);I([[P(s,4.4),P(mid(s,e,.6),3.6)]],sh=sh);I([[P(e,2.9),P(mid(e,h,.4),3.5),P(h,2.3)]],sh=sh);A.put(LEA,[[P(h,2.4),P(X(h,b,2.6),2.1)]],rad=1.5,shade=sh*1.1);return X(h,b,1.6)
    s1,s2=T(7,27),T(-5,28);hd=(hip[0]+p['hx'],hip[1]+p['hy'])
    if p['ho']<0: hd=(hd[0],min(hd[1],G-9))
    f=p['fl'];A.put(CLO,polys=[[T(-4,31),T(-11,16),add(T(-14,0),(-f,0)),add(T(-17,-16),(-f*2,0)),add(T(-12,-11),(-f*1.6,0)),add(T(-10,-21),(-f*2,0)),add(T(-6,-13),(-f,0)),add(T(-2,-17),(-f*.6,0)),T(1,2),T(1,28)]],rad=3,lines=.28,ang=80,blot=.5,blotc=CLOD,shade=.85)
    h1=arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    A.put(CLO,polys=[[T(-7,4),T(8,3),T(9,-8),T(5,-6),T(4,-13),T(0,-7),T(-4,-14),T(-8,-7)]],rad=2.4,lines=.25,ang=85,blot=.5,blotc=CLOD)
    I([[P(T(0,2),7),P(T(.6,11),8.6),P(T(.6,20),9.6),P(T(1,26),7)]],rad=7,drop=.4);A.tint(EDGE,.6,[[P(T(4,4),.4),P(T(6.4,14),.45),P(T(5,24),.4)]],blur=.15);A.tint(BLK,.8,[[P(T(-6,9),.4),P(T(7,8),.4)],[P(T(-7,15),.35),P(T(8,14),.35)]],blur=.1)
    A.tint(BLK,.9,[[P(T(1,18),2.2),P(T(3.4,13),1.2)]],blur=.3);A.tint(MEAT,.85,[[P(T(1.4,17.4),1.5),P(T(3.4,8),.7)]],blur=.5)       # よろいの大きな穴
    A.put(LEA,[[P(T(-7.6,3),1.4),P(T(8,2.6),1.4)]],rad=1.1,drop=.6)
    # 切られた首のあと：えりと、青い火のような息
    I([[P(T(-4.4,30),2),P(T(1,31),2.4),P(T(6,29.4),1.9)]],rad=2);A.put(MEAT,[[P(T(1,31),3.4),P(T(1.4,33.4),3)]],rad=2.2,blot=.5,blotc=(80,14,24),drop=.4);A.put(BONE,[[P(T(1,33),1.2),P(T(1.2,36),1)]],rad=.9);A.tint(MEAT,.8,[[P(T(4.6,30),.9),P(T(6,22),.5)],[P(T(-1,30),.8),P(T(-2,24),.4)]],blur=.35)
    # くさりと首
    hand=arm(s2,p['ca'],p['ce'],False) if p['ho']<1 else None
    if p['ho']<1:
        q0=hand;L=math.hypot(hd[0]-q0[0],hd[1]-q0[1]);n=max(3,int(L/3.1));m=((q0[0]+hd[0])/2,min(G-1,(q0[1]+hd[1])/2+p['sag']))
        pts=[((1-t)**2*q0[0]+2*t*(1-t)*m[0]+t*t*hd[0],min(G-1.2,(1-t)**2*q0[1]+2*t*(1-t)*m[1]+t*t*hd[1])) for t in np.linspace(0,1,n+1)]
        for i in range(n): a_,b_=pts[i],pts[i+1];c=mid(a_,b_,.5);A.put(CH,[[P(mid(a_,c,.1),1.25 if i%2 else .8),P(mid(b_,c,.1),1.25 if i%2 else .8)]],rad=.8,blot=.5,blotc=RUST,shade=1 if i%2 else .75,drop=.4)
        for x in(-2.4,0,2.4): r=math.radians(p['hr']);tip=(hd[0]+math.sin(r)*7+x,hd[1]-math.cos(r)*7);A.put(EDGE,[[P(add(hd,(x,-3)),.7),P(tip,.5)]],rad=.6)
    else: hand=arm(s2,p['ca'],p['ce'],False);hd=add(hand,(2,11));A.put(HAIR,[[P(hand,1.6),P(add(hd,(-1,-5)),2.2)]],rad=1.4,shade=1.6,lines=.4,ang=90)
    e=head(A,hd,p['hr'],p['jaw'],p['eye'])
    I([[P(add(s2,(-1.6,-.6)),5),P(add(s2,(1.2,1.2)),4.6)]],rad=3.6,sh=1.08,drop=.7);A.tint(EDGE,.6,[[P(add(s2,(-5,2.4)),.4),P(add(s2,(-1,5)),.4),P(add(s2,(4,4.6)),.4)]],blur=.15)
    im=A.finish(lift=.46)
    if p['eye']:
        c=((90,200,255),(220,250,255)) if p['eye']<2 else ((255,80,60),(255,220,190))
        px(im,e,c[1]);px(im,add(e,(1,0)),c[0]);px(im,add(e,(-1,0)),c[0])
        if p['eye']>1: [px(im,add(e,z),c[0]) for z in((0,-1),(0,1),(2,0),(-2,0))]
    if p['spurt']:   # 首のあとから もれる青い息
        t=T(1.6,38)
        for i in range(7): px(im,(t[0]+math.sin(i*1.4+p['fl']*2)*1.6-i*.3*max(0,p['fl']),t[1]-i),(70+i*8,150-i*12,200-i*16))
    return Image.fromarray(im,'RGBA')
idle=[Q(h=28-[0,.4,.8,.4][i],hx=17+[0,1.4,0,-1.4][i],hy=9,sag=3,hr=[0,8,0,-8][i],ca=70,ce=20,fl=[0,.6,0,-.4][i],jaw=[.2,.3,.5,.3][i]) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*10,nfy=max(0,math.sin(t))*3.6,ffx=1-math.cos(t)*10,ffy=max(0,-math.sin(t))*3.6,h=27+abs(math.sin(t))*1.1,lean=9+math.sin(t)*1.6,ca=74+math.sin(t)*6,ce=20,hx=17+math.sin(t)*4,hy=9,sag=3,hr=math.sin(t)*16,ha=100-math.sin(t)*18,fl=2+math.sin(t)))
# 頭の上でふりまわす（whirl）：首が手のまわりを だ円にまわる
def wh(i,n=8,**k): t=i/n*2*math.pi;return Q(**dict(dict(lean=2+math.sin(t)*3,h=28,ca=-78+math.sin(t)*8,ce=-6,hx=2+math.cos(t)*40,hy=-54+math.sin(t)*9,sag=-1,hr=math.degrees(t)%360*.0+(20 if math.cos(t)>0 else -160),jaw=1,ha=60,nfx=-11,ffx=12,fl=2+math.sin(t)),**k))
whirl=[wh(i) for i in range(8)]
# たたきつけ（slam）：遠くまでのびて、首が地面にめりこむ
slam=[wh(5),wh(4,lean=-8,eye=2),wh(4,lean=-10,eye=2,hx=-40,hy=-48),Q(lean=16,h=25,ca=-20,ce=4,hx=62,hy=-46,sag=-6,hr=30,jaw=1.2,eye=2,nfx=-14,ffx=16,fl=5,x=3),Q(lean=26,h=23,ca=22,ce=2,hx=106,hy=22,sag=2,hr=70,jaw=.2,nfx=-15,ffx=17,fl=5,x=5),Q(lean=28,h=22.6,ca=26,ce=2,hx=106,hy=22,sag=6,hr=76,jaw=.6,nfx=-15,ffx=17,fl=2,x=5)]
stuck=[dict(slam[5],eye=1,jaw=.8,hr=74),dict(slam[5],eye=1,jaw=.3,hr=80,lean=22,ca=14,sag=1)]
# 横なぎ（swing）：低く、横から
swing=[Q(lean=-6,h=26,ca=150,ce=10,hx=-46,hy=-16,sag=3,hr=-150,nfx=-13,ffx=13,x=-2),Q(lean=-8,h=25.6,ca=160,ce=6,hx=-54,hy=-22,sag=2,hr=-150,nfx=-13,ffx=13,x=-3),Q(lean=-8,h=25.6,ca=160,ce=6,hx=-54,hy=-22,sag=2,hr=-150,nfx=-13,ffx=13,x=-3),Q(lean=10,h=25,ca=50,ce=6,hx=50,hy=2,sag=5,hr=20,jaw=1.1,nfx=-14,ffx=15,fl=5,x=4),Q(lean=8,h=26,ca=0,ce=6,hx=66,hy=-22,sag=2,hr=-10,jaw=1.1,nfx=-13,ffx=15,fl=4,x=4),Q(lean=0,h=27,ca=-30,ce=10,hx=36,hy=-44,sag=3,hr=-50,jaw=.5,x=2)]
# さけび（scream）：首を高くかかげる
scream=[Q(ho=1,lean=0,ca=-10,ce=30,jaw=.1,h=28),Q(ho=1,lean=-6,ca=-22,ce=14,jaw=.5,h=28.6,eye=2),Q(ho=1,lean=-9,ca=-30,ce=10,jaw=1.3,h=29,eye=2,fl=3),Q(ho=1,lean=-9,ca=-28,ce=10,jaw=1.5,h=29,eye=2,fl=2,hr=-8)]
kneel=[Q(lean=20+i%2*2,h=15-i%2*.5,nfx=-14,ffx=11,ca=80,ce=20,hx=34,hy=6,sag=6,hr=70+i*6,jaw=.8-i%2*.4,ha=80,he=10) for i in range(2)]
hurt=[Q(lean=-14,h=26,ca=40,hx=30,hy=-16,hr=-60,jaw=1.2,x=-4,fl=-3)]
death=[dict(hurt[0]),Q(lean=10,h=14,nfx=-13,ffx=9,ca=70,hx=40,hy=6,hr=60,jaw=1,spurt=1),Q(lean=44,h=9,nfx=-18,ffx=0,ca=40,ce=4,hx=54,hy=0,hr=110,jaw=.8,spurt=0),Q(lean=80,h=10,nfx=-24,ffx=-18,ca=14,ce=2,hx=66,hy=-2,hr=170,jaw=.4,eye=1,spurt=0,x=-8,sag=4),Q(lean=84,h=9.6,nfx=-24,ffx=-18,ca=12,ce=2,hx=68,hy=-2,hr=180,jaw=.3,eye=0,spurt=0,x=-8,sag=4)]
ANIMS=dict(idle=(4,1,idle),walk=(8,1,walk),whirl=(18,1,whirl),slam=(12,0,[whirl[2],whirl[4],slam[1],slam[2],slam[2],slam[2],slam[3],slam[4],slam[5],slam[5]]),stuck=(5,1,stuck),swing=(12,0,[swing[0],swing[0],swing[1],swing[2],swing[1],swing[3],swing[4],swing[5],swing[5]]),
  scream=(8,0,[scream[0],scream[1],scream[1],scream[1],scream[1],scream[1],scream[2],scream[3],scream[2],scream[3]]),kneel=(5,1,kneel),hurt=(8,0,[hurt[0],hurt[0]]),death=(6,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'headless_knight',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],whirl[0],whirl[2],whirl[5],slam[2],slam[3],slam[4],stuck[1],swing[1],swing[3],swing[4],scream[2],kneel[0],death[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
