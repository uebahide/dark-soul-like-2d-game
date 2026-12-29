"""飢えた狼の絵。やせてあばらが浮き出た狼。動かすと assets/sprites/hungry_wolf.png と sprite_meta.json を書きかえる。
動きは scripts/enemies/wolf.gd。描く道具は realistic.py"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=120,76,68,56
D=dict(x=0,y=0,pitch=0,neck=-30,head=12,jaw=.12,f1=(4,0),f2=(-8,0),b1=(22,-50),b2=(6,-46),tail=-22,curve=0,hack=1,eye=1)
def Q(**k): d=dict(D);d.update(k);return d
COAT=(150,140,138);DARK=(92,84,88);PALE=(196,184,170)
def fig(p):
    A=Art(W,H);pr=math.radians(p['pitch']);rot=lambda x,y:(x*math.cos(pr)-y*math.sin(pr),x*math.sin(pr)+y*math.cos(pr))
    def fleg(o,a,k):    # 前足：肩→ひじ→手首→足先
        e=add(o,V(a*.5-16,7));w=add(e,V(a+4,9));c=add(w,V(a+k+2,4.6));return [o,e,w,c]
    def bleg(o,a,k):    # 後ろ足：もも→ひざ→かかと→足先
        n=add(o,V(a,8.6));h=add(n,V(a+k,8.6));c=add(h,V(a+k+46,6.2));return [o,n,h,c]
    L=[fleg(rot(12,1),*p['f1']),fleg(rot(14,1),*p['f2']),bleg(rot(-14,-1),*p['b1']),bleg(rot(-12,-1),*p['b2'])]
    low=max(l[3][1] for l in L);O=(CX+p['x'],min(G-1.6-low,G-8.2)+p['y']);T=lambda x,y:add(O,rot(x,y))
    P=lambda x,y,r:(*T(x,y),r)
    def leg(i,far):
        q=[add(O,z) for z in L[i]];q=[(x,min(y,G-1.4)) for x,y in q];o,k,h,c=q;sh=.5 if far else 1
        b=i>1
        if b: m=A.tube([(*o,5.0),(o[0]*.45+k[0]*.55,o[1]*.45+k[1]*.55,4.0),(*k,2.5),(*h,1.35),(*c,1.15)])
        else: m=A.tube([(*o,3.9),(*k,2.5),(k[0]*.5+h[0]*.5,k[1]*.5+h[1]*.5,1.65),(*h,1.35),(*c,1.15)])
        A.put(m,COAT,2.2,.34,80,.22,shade=sh)
        A.put(A.tube([(c[0]-.3,c[1],1.2),(c[0]+1.6,c[1]+.35,1.35),(c[0]+3.1,c[1]+.7,.85)]),DARK,1.2,.15,0,shade=sh*1.05)
        for d in(1.5,2.6,3.6): A.put(A.tube([(c[0]+d,c[1]+.9,.35),(c[0]+d+.8,c[1]+1.5,.2)]),(210,200,180),.5,0,shade=sh)
        return o
    leg(1,True);leg(3,True)
    cv=p['curve'];t=T(-18,-3.6);a=p['tail'];ps=[(*t,1.7)];q=t
    for i,(l,r) in enumerate(((5,2.3),(5,2.6),(5,2.0),(4,.5))): q=add(q,V(a-18+i*7,l));ps.append((*q,r))
    A.put(A.tube(ps),COAT,2,.5,70,.4,shade=.86);A.tint(A.tube(ps[-2:]),(30,26,30),.7)
    # 胴：深い胸、えぐれた腹、ごつごつした腰
    up=[T(17,-4.5),T(12,-8.2),T(7,-7.6+cv*.4),T(0,-6.4+cv),T(-7,-6.6+cv),T(-13,-7.6),T(-18,-5.4)]
    dn=[T(-19,-1.5),T(-15,3.6),T(-9,.6+cv*.3),T(-3,2.3),T(4,6.0),T(11,6.8),T(16,3.2),T(17,-4.5)]
    out=[(x,y) for x,y in spline(up+dn,8)];m=A.poly(out)
    body=A.put(m,COAT,5,.34,8,.3)
    # 背は黒く、腹は白っぽく
    A.tint(A.tube([P(16,-8,2.6),P(6,-8.4,2.6),P(-6,-7.6+cv,2.1),P(-17,-7,2.2)])*body,(44,38,44),.72,1.1)
    A.tint(A.tube([P(13,6,1.8),P(4,5.6,1.6),P(-5,2.2,1.2),P(-12,2.4,1.2)])*body,PALE,.34,1)
    # うき出たあばら：明るい骨と、間の深い影
    for i in range(7):
        x=8.4-i*2.35;y0=-4.2+i*.16;y1=5.0-i*.72
        A.tint(A.tube([P(x-1.1,y0,.5),P(x-2.1,(y0+y1)/2,.62),P(x-1.5,y1,.4)])*body,(26,20,24),.8,.22)
        A.tint(A.tube([P(x,y0,.4),P(x-1.0,(y0+y1)/2,.52),P(x-.4,y1,.35)])*body,(206,190,170),.62,.22)
    A.tint(A.tube([P(-9,-2.6,2.0),P(-6,-.6,1.4)])*body,(34,28,32),.6,.9)       # へこんだわき腹
    A.tint(A.tube([P(-13,-6.4,1.0),P(-15,-3.6,.7)])*body,(204,190,174),.5,.5)      # 腰の骨
    for i in range(8):                                                             # 背骨のこぶ
        x=5-i*2.6;A.tint(A.tube([P(x,-6.5+cv*(1 if -9<x<3 else .6),.55),P(x-.5,-6.2+cv*(1 if -9<x<3 else .6),.5)]),(190,176,164),.62,.25)
    A.tint(A.tube([P(-11,-4.4,1.1),P(-8.6,-3,.8)])*body,(120,34,34),.72,.45);A.tint(A.tube([P(-10.4,-4,.5),P(-9.2,-3.3,.4)])*body,(196,60,54),.8,.2)  # 古い傷
    leg(2,False);o=leg(0,False)
    sh=A.tube([P(12,-5,3.2),P(12.5,0,3.4),(*add(O,L[0][1]),2.2)]);A.tint(A.tube([P(9,-5,.5),P(8.8,0,.6),P(9.6,4,.4)])*body,(28,22,26),.6,.35)
    # 首：たてがみの長い毛
    n0=T(13,-3.6);a=math.radians(p['neck']);u=(math.cos(a),math.sin(a));n1=add(n0,(u[0]*12,u[1]*12));nm=add(n0,(u[0]*6,u[1]*6-.4))
    nk=A.put(A.tube([(*n0,6.0),(*nm,4.9),(*n1,3.8)]),COAT,4,.6,p['neck']+140,.5)
    v=(u[1],-u[0]);hk=p['hack']
    A.tint(A.tube([(*add(n0,(v[0]*4.6-3,v[1]*4.6)),2),(*add(nm,(v[0]*4,v[1]*4)),1.8),(*add(n1,(v[0]*3,v[1]*3)),1.4)]),(42,36,42),.72,.8)
    for i in range(9):
        q=add(n0,(u[0]*(i*1.5-4)+v[0]*(5-i*.17),u[1]*(i*1.5-4)+v[1]*(5-i*.17)));l=(1.3+(i*5%4)*.75)*hk
        A.put(A.tube([(*q,.9),(*add(q,(v[0]*l-u[0]*l*.8,v[1]*l-u[1]*l*.8)),.2)]),DARK,1,.4,0,shade=.62+(i%2)*.3)
    A.tint(A.tube([(*add(n0,(-v[0]*4,-v[1]*4)),1.6),(*add(n1,(-v[0]*2.4,-v[1]*2.4)),1.2)])*nk,PALE,.3,.8)
    # 頭：長い鼻づら、こけたほお
    h=math.radians(p['head']);R=lambda x,y:add(n1,(x*math.cos(h)-y*math.sin(h),x*math.sin(h)+y*math.cos(h)))
    j=math.radians(p['jaw']*44);J=lambda x,y:R(1+x*math.cos(j)-y*math.sin(j),1.5+x*math.sin(j)+y*math.cos(j))
    X=lambda q,r:(*q,r)
    A.put(A.poly([R(-1.6,-2.6),R(-3.4,-8.0),R(1.2,-3.6)]),DARK,1.4,.3,90,shade=.6)
    A.put(A.tube([X(J(-1,.3),1.7),X(J(4,1.1),1.15),X(J(9.6,.6),.75)]),COAT,1.4,.25,p['head'],.1,shade=.8)
    if p['jaw']>.2:
        A.tint(A.poly([R(1,1.2),R(12.4,1.2),J(9.8,.2),J(1,.6)]),(0,0,0),0);m=A.poly([R(1.4,.8),R(12,1.1),J(9.6,.3),J(1,.8)]);A.put(m,(70,18,24),2,.1)
        A.put(A.tube([X(J(2,.1),.8),X(J(5.4,-.6),.8),X(J(8,-.1),.5)]),(190,84,84),.8,.05)
    hd=A.put(A.tube([X(R(-.6,-.8),3.9),X(R(2.4,-.9),3.3),X(R(5.4,-.4),2.2),X(R(9,-.1),1.65),X(R(12.2,.1),1.35)]),COAT,2.6,.3,p['head']+170,.12)
    A.tint(A.tube([X(R(-1,-4),1.2),X(R(3,-3.2),.9),X(R(12,-1.2),.5)])*hd,(48,42,46),.62,.5)
    A.tint(A.tube([X(R(1,1.8),.9),X(R(11,1.2),.5)])*hd,PALE,.42,.5)
    A.tint(A.tube([X(R(3.6,.7),.6),X(R(6.6,.5),.4)])*hd,(30,24,28),.6,.4)
    if p['jaw']>.2:   # しわのよった鼻
        for i in range(3): A.tint(A.tube([X(R(7+i*1.4,-1.5),.18),X(R(6.6+i*1.4,.2),.18)])*hd,(28,20,24),.8,.1)
    A.put(A.tube([X(R(12.6,-.9),.95),X(R(13.2,-.5),.85)]),(30,26,32),.9,0)
    A.put(A.poly([R(-2.6,-2.8),R(-4.4,-9.2),R(-1.6,-7.6),R(1.6,-3.4)]),COAT,1.5,.35,90,shade=.86);A.tint(A.poly([R(-2,-3.8),R(-3.7,-7.8),R(.2,-3.8)]),(58,38,42),.75,.25)
    if p['jaw']>.2:
        for x,l in((3.4,.9),(5,1.0),(6.6,.9),(8.4,1.1),(10.6,2.5),(12.2,1)): A.put(A.poly([R(x-.55,.9),R(x+.55,.9),R(x-.1,.9+l)]),(240,230,206),.5,0)
        for x,l in((3,.8),(4.6,.9),(6.2,.8),(8.6,2.0)): A.put(A.poly([J(x-.5,.1),J(x+.5,.1),J(x,-l)]),(226,214,188),.5,0)
    else:
        A.tint(A.tube([X(R(2.6,1.6),.24),X(R(8,1.4),.22),X(R(12.4,1.2),.2)]),(16,10,14),.95,.08)
        A.put(A.poly([R(10,1.1),R(11,1.1),R(10.4,2.8)]),(240,230,206),.5,0)
    im=A.finish()
    e=R(4.0,-1.9)
    if p['eye']: px(im,add(e,(-1,0)),(24,16,20));px(im,add(e,(0,-1)),(24,16,20));px(im,e,(255,214,96));px(im,add(e,(1,0)),(232,150,40))
    return Image.fromarray(im,'RGBA')
prowl=[Q(neck=2,head=6,f1=a,f2=b,b1=c,b2=d,y=0) for a,b,c,d in(((24,0),(-22,-14),(-4,-40),(34,-46)),((10,0),(-8,-50),(6,-46),(30,-70)),((-6,0),(14,-34),(16,-50),(16,-60)),((-22,-14),(24,0),(34,-46),(-4,-40)),((-8,-50),(10,0),(30,-70),(6,-46)),((14,-34),(-6,0),(16,-60),(16,-50)))]
run=[Q(neck=-12,head=12,pitch=-4,f1=(62,6),f2=(48,4),b1=(-42,-26),b2=(-30,-26),tail=-66,curve=1),Q(neck=-8,head=10,pitch=0,f1=(24,-20),f2=(6,-40),b1=(-14,-70),b2=(2,-70),tail=-70,y=-2),Q(neck=-6,head=8,pitch=5,f1=(-36,-40),f2=(-46,-30),b1=(58,-52),b2=(68,-52),tail=-60,curve=-1.6),Q(neck=-10,head=10,f1=(-4,-70),f2=(16,-60),b1=(32,-50),b2=(46,-50),tail=-60,y=-2,curve=-1)]
low=dict(f1=(42,-34),f2=(30,-34),b1=(64,-104),b2=(54,-104),neck=8,head=2,hack=1.7,tail=-40,pitch=2)
crouch=[Q(**low,jaw=.35),Q(**{**low,'x':1},jaw=.5)]
bite=[Q(pitch=-12,neck=-4,head=-4,jaw=1,f1=(76,10),f2=(62,10),b1=(-54,-14),b2=(-44,-14),tail=-80,y=-12,curve=.8),Q(pitch=-3,neck=2,head=2,jaw=1,f1=(66,6),f2=(52,6),b1=(-50,-20),b2=(-40,-20),tail=-84,y=-12,curve=.8),Q(pitch=8,neck=6,head=8,jaw=.12,f1=(40,0),f2=(26,0),b1=(-36,-30),b2=(-26,-30),tail=-70,y=-4)]
skid=[Q(pitch=6,neck=-20,head=16,f1=(56,14),f2=(44,14),b1=(56,-92),b2=(46,-92),tail=-60),Q(pitch=6,neck=-14,head=20,jaw=.3,f1=(54,14),f2=(42,14),b1=(60,-96),b2=(50,-96),tail=-50)]
howl=[Q(pitch=-10,neck=-62,head=-54,jaw=.5,f1=(6,0),f2=(-4,0),b1=(38,-74),b2=(28,-74),hack=1.4),Q(pitch=-11,neck=-66,head=-60,jaw=.65,f1=(6,0),f2=(-4,0),b1=(38,-74),b2=(28,-74),hack=1.7)]

# 地面の上のかみつき：頭を引いて、前へのばす
st=dict(f1=(16,0),f2=(-6,0),b1=(30,-56),b2=(8,-50))
snap=[Q(**st,neck=-34,head=6,jaw=.4,x=-3,hack=1.5),Q(**st,neck=-38,head=2,jaw=.7,x=-5,hack=1.7),Q(f1=(40,0),f2=(24,0),b1=(-16,-40),b2=(-30,-34),neck=4,head=4,jaw=1,x=5,hack=1.4),Q(f1=(40,0),f2=(24,0),b1=(-16,-40),b2=(-30,-34),neck=8,head=8,jaw=.1,x=6,hack=1.3),Q(**st,neck=-10,head=10,jaw=.2,x=2)]
back=[Q(pitch=-14,neck=-14,head=16,jaw=.5,f1=(50,-60),f2=(38,-60),b1=(38,-30),b2=(26,-30),tail=-30,hack=1.7)]
hurt=[Q(pitch=-8,neck=-52,head=-20,jaw=.7,f1=(26,-20),f2=(6,-20),b1=(38,-60),b2=(26,-60),tail=-10,x=-3),Q(neck=-20,head=20,jaw=.3,f1=(14,0),f2=(-4,0),b1=(30,-60),b2=(14,-56),tail=-10,x=-2)]
death=[hurt[0],Q(pitch=6,neck=10,head=26,jaw=.5,f1=(56,-90),f2=(40,-90),b1=(40,-70),b2=(28,-70),tail=0),Q(pitch=3,neck=18,head=20,jaw=.6,f1=(82,-20),f2=(74,-30),b1=(70,-40),b2=(58,-40),tail=-60,hack=.8),Q(pitch=0,neck=26,head=6,jaw=.45,f1=(86,4),f2=(80,-4),b1=(-84,-4),b2=(-76,-8),tail=-74,hack=.6,eye=0)]
idle=[Q(),Q(neck=-27,head=14,hack=1.1),Q(neck=-25,head=16,hack=1.2),Q(neck=-27,head=14,hack=1.1)]
up=Q(f1=(6,0),f2=(-6,0),neck=-10,head=20)
ANIMS=dict(idle=(4,1,idle),walk=(11,1,tween(prowl)),run=(16,1,tween(run)),crouch=(10,1,crouch),leap=(6,0,[dict(bite[0],y=-2),dict(bite[1],y=-2)]),bite=(10,0,[dict(bite[2],y=0)]),
  skid=(5,1,skid),howl=(9,0,tween([up,howl[0]],3,False)+[howl[1],howl[0]]*3),attack=(11,0,snap),back=(8,1,back),hurt=(10,0,hurt),death=(9,0,death))
def save():
    with Pool(4) as pool: sheet(os.path.join(HERE,'..','..','..'),'hungry_wolf',{n:(f,l,pool.map(fig,p)) for n,(f,l,p) in ANIMS.items()})
if __name__=='__main__': save()
