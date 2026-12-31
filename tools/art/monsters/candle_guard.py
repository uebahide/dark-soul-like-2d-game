"""亡者の兵（soldier）＝ろうそくの衛兵。かぶとの上でろうそくがもえている、城の見はり。火のあかりで物を見ている。
強く斬られると火が消えて、目が見えなくなる（_0 のついた動き）。動きは scripts/enemies/soldier.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G,CX=156,104,94,66
SKIN=(168,152,128);ROT=(104,84,78);MAIL=(104,104,112);MAILD=(62,62,72);RUST=(128,78,48);IRON=(138,136,142);CLO=(112,44,42);CLOD=(58,26,30);LEA=(84,62,48);WAX=(226,212,176);BLK=(8,5,9);STEEL=(172,172,178);BONE=(212,198,168);MEAT=(140,44,46)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=19,lean=8,nfx=-6,nfy=0,ffx=8,ffy=0,ca=112,ce=20,ka=128,ha=80,he=40,hd=8,jaw=.3,fl=0,lit=1,horn=0,fall=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=1.6,blot=.7,blotc=ROT,grit=.14),**k))
    M=lambda t=(),polys=(),sh=1,**k:A.put(MAIL,t,polys,shade=sh,**dict(dict(rad=2.4,blot=.55,blotc=RUST,grit=.5),**k))
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.55 if far else 1;f=(hip[0]+fx,min(G-2,G-2-fy));o=(hip[0]+(2 if far else -1.6),hip[1]);k=bend(o,f,10,10.4,-1)
        A.put(LEA,[[P(o,3.3),P(k,2.3)]],rad=2,shade=sh,blot=.5,blotc=BLK);A.put(LEA,[[P(k,2.2),P(mid(k,f,.4,-.5),2.2),P(f,1.6)]],rad=1.8,shade=sh*.9,blot=.6,blotc=BLK)
        A.put(IRON,[[P(add(k,(.6,-.6)),1.9),P(add(k,(.7,1)),1.7)]],rad=1.4,shade=sh*.9,blot=.8,blotc=RUST,drop=.5)
        for t in(.3,.5,.7): q=mid(k,f,t,.1);A.put(CLOD,[[P(add(q,(-2,.3)),.5),P(add(q,(1.7,-.3)),.5)]],rad=.6,shade=sh*1.5,drop=.3)
        A.put(LEA,[[P(add(f,(-1.4,.1)),1.9),P(add(f,(2,.4)),1.7),P(add(f,(5,.9)),1.0)]],rad=1.5,shade=sh*.75)
    def arm(s,an,el,far):
        sh=.6 if far else 1;e=X(s,an,9);b=an-el;h=X(e,b,9);S_([[P(s,2.6),P(mid(s,e,.6),2),P(e,1.7)]],sh);M([[P(s,3.4),P(mid(s,e,.65),2.8)]],sh=sh,rad=2)
        S_([[P(e,1.8),P(mid(e,h,.4),1.9),P(h,1.2)]],sh);A.put(LEA,[[P(mid(e,h,.4),2.1),P(mid(e,h,.85),1.7)]],rad=1.4,shade=sh,blot=.5,blotc=BLK);return h,b
    s1,s2=T(4,20),T(-2.4,20.6)
    h,b=arm(s1,p['ha'],p['he'],True)
    if p['horn']:   # 角ぶえ
        q=T(8,28);A.put(BONE,[[P(q,.8),P(add(q,(4,1.6)),1.3),P(add(q,(8,.6)),2.0),P(add(q,(11,-3)),2.9)]],rad=1.8,blot=.5,blotc=(110,84,54));A.tint(BLK,.8,[[P(add(q,(11.6,-4.6)),1.6)]*2],blur=.2)
    S_([[P(h,1.7),P(X(h,b,1.6),1.5)]],.65,rad=1.2)
    for j in range(3): g=b+(j-1)*26;S_([[P(X(h,b,1.4),.6),P(X(h,g,4),.55),P(X(h,g+16,5.6),.35)]],.65,rad=.6)
    leg(p['ffx'],p['ffy'],True)
    # 腰布（後ろへなびく）
    f=p['fl'];A.put(CLO,polys=[[T(-4,3),T(5,3),add(T(6,-5),(-f*.3,0)),add(T(3.6,-9),(-f*.6,0)),add(T(2,-6),(-f*.5,0)),add(T(0,-11.5),(-f,0)),add(T(-2.4,-7),(-f,0)),add(T(-5,-10),(-f*1.4,0))]],rad=2,lines=.25,ang=85,blot=.5,blotc=CLOD,shade=.8)
    leg(p['nfx'],p['nfy'],False)
    # 胴：くさりかたびら、破れた陣羽織、ささったままの矢
    M([[P(T(0,0),4.8),P(T(.6,8),5.0),P(T(.4,15),6.2),P(T(.4,20),5.0)]],rad=4.6)
    for i in range(7):
        v=1+i*2.9
        for j in range(5): q=T(-4.6+j*2.3+(i%2)*1.1,v);A.tint(MAILD,.75,[[P(q,.42),P(add(q,(.9,.5)),.36)]],blur=.06)
    A.put(CLO,polys=[[T(-2.4,21),T(5.4,20),T(5.8,10),T(4.6,3),T(2.8,5.4),T(1,1),T(-1.4,4),T(-2.2,10)]],rad=2,lines=.22,ang=88+p['lean'],blot=.6,blotc=CLOD,drop=.5)
    A.tint(BONE,.7,[[P(T(1.6,17),.6),P(T(1.6,9),.6)],[P(T(-.8,14),.55),P(T(4.2,14),.55)]],blur=.15);A.tint(MEAT,.85,[[P(T(3.4,7.4),1.5)]*2],blur=.5);A.tint(BLK,.8,[[P(T(3.6,7.4),.7)]*2],blur=.2)
    A.put(LEA,[[P(T(-5,2.4),1.1),P(T(5.2,2.2),1.1)]],rad=.9,drop=.6)
    for (u,v,an) in((-3.4,15,206),(-4.6,8,190)): q=T(u,v);w=X(q,an+p['lean'],9);A.put(LEA,[[P(q,.55),P(w,.5)]],rad=.6,shade=1.1);A.put(BONE,[[P(X(q,an+p['lean'],7),.9),P(w,1.2)]],rad=.7,shade=.8,lines=.4,ang=60);A.tint(MEAT,.8,[[P(q,1)]*2],blur=.4)
    # 頭：つぶれた顔に釘でとめたかぶと、その上のろうそく
    r=math.radians(p['hd']);n=T(1.4,22.4);c=add(n,(math.sin(a)*4+1.2,-math.cos(a)*4.4));R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r))
    S_([[P(T(1,20),2.4),P(R(-.6,2),2.2)]],.75)
    S_([[P(R(-.6,-.6),3.9),P(R(1,-.2),3.6)]],1.05,rad=3,polys=[[R(1,-3),R(4.2,-1.6),R(4.6,.6),R(3.6,1.8),R(0,2)]])
    j=p['jaw'];S_([[P(R(-.6,2.6),1.3),P(R(1.6,3.6+j*2),1.3),P(R(3.8,3.2+j*2.6),.9)]],.9,rad=1.2);A.put(BLK,polys=[[R(.4,1.5),R(4.2,1.4),R(4,2.4+j*2.2),R(.8,2.6+j*1.6)]],rad=.6,drop=0)
    for x in(1.4,2.4,3.4): A.put(BONE,[[P(R(x,1.5),.34),P(R(x,2.3),.24)]],rad=.4,drop=0)
    A.tint(BLK,.95,[[P(R(2.4,-1),1.1),P(R(3,-.9),.9)]],blur=.15);A.tint(BLK,.8,[[P(R(4.4,.2),.5)]*2],blur=.1)
    A.put(IRON,[[P(R(-3.4,-2.4),1.3),P(R(0,-5),2.7),P(R(3.4,-2.8),1.2)]],polys=[[R(-4.6,-1.8),R(-4,-5),R(-1.4,-7.4),R(1.4,-7.4),R(4,-5),R(4.6,-2)]],rad=3,blot=.7,blotc=RUST,grit=.25,drop=.7)
    A.put(IRON,[[P(R(-7.4,-1.2),.7),P(R(-3,-2.2),1.0),P(R(3.4,-2.4),1.0),P(R(7.6,-1.4),.7)]],rad=.9,blot=.8,blotc=RUST,drop=.7)
    A.put(BLK,[[P(R(-2.6,-3.4),.5)]*2,[P(R(1.8,-3.6),.5)]*2],rad=.5,drop=0)
    A.put(WAX,[[P(R(0,-7.2),1.9),P(R(.1,-8),1.7)],[P(R(-1.2,-7.2),.8),P(R(-2.8,-4.4),.8),P(R(-2.9,-2.6),.5)],[P(R(1.4,-7),.7),P(R(2.8,-5),.7)],[P(R(0,-7.6),1.35),P(R(.2,-13),1.3)]],rad=1.5,blot=.25,blotc=(180,150,110),drop=.5)
    A.put(BLK,[[P(R(.2,-13.4),.35),P(R(.3,-14.6),.35)]],rad=.4,drop=0)
    # 手前のうでと、大きすぎる欠けた剣
    e=X(s2,p['ca'],9);b=p['ca']-p['ce'];h=X(e,b,9);k=p['ka']
    while h[1]+34*math.sin(math.radians(k))>G-1.5 and h[1]<G-3: k+=1 if math.cos(math.radians(k))<0 else -1
    K=lambda u,v:(h[0]+u*math.cos(math.radians(k))-v*math.sin(math.radians(k)),h[1]+u*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    L=34;A.put(STEEL,polys=[[K(3,-2),K(12,-2.1),K(13,-1.0),K(15,-2.1),K(22,-2),K(23.4,-.8),K(24.6,-1.9),K(L-4,-1.6),K(L,.6),K(L-5,1.9),K(3,2)]],rad=1.4,blot=.6,blotc=RUST,drop=.4)
    A.tint(MAILD,.5,[[P(K(4,0),.4),P(K(L-6,.1),.35)]],blur=.15);A.tint(MEAT,.7,[[P(K(L-9,.4),1.4),P(K(L-3,.5),.8)]],blur=.5);A.tint((245,245,250),.6,[[P(K(5,1.6),.25),P(K(L-6,1.5),.25)]],blur=.08)
    A.put(IRON,[[P(K(2.6,-4.4),.9),P(K(2.6,4.4),.9)]],rad=.9,blot=.8,blotc=RUST);A.put(LEA,[[P(K(-4,0),.8),P(K(2,0),.8)],[P(K(-5,0),1.2)]*2],rad=.8)
    arm(s2,p['ca'],p['ce'],False);A.put(IRON,[[P(add(s2,(-1.4,-.8)),3.4),P(add(s2,(.6,.8)),3.1)]],rad=2.6,blot=.7,blotc=RUST,drop=.6);S_([[P(h,1.9),P(X(h,b,1.2),1.8)]],1.05,rad=1.3)
    im=A.finish(lift=.47);f=R(.3,-16)
    if p['lit']:
        x,y=int(f[0]),int(f[1]);fc=((255,96,40),(255,170,60),(255,226,120),(255,250,220)) if p['lit']<2 else ((190,20,30),(255,50,40),(255,120,80),(255,220,190))
        for dx,dy,k in((0,-3,0),(0,-2,1),(-1,-1,0),(0,-1,2),(1,-1,0),(-1,0,1),(0,0,3),(1,0,1),(-1,1,1),(0,1,3),(1,1,1)): px(im,(x+dx+(p['fl']<-1 and dy<-1)-(p['fl']>1 and dy<-1),y+dy),fc[k])
        e=R(2.8,-1);px(im,e,(255,190,90) if p['lit']<2 else (255,70,50));px(im,add(e,(1,0)),(200,90,40))
    else:
        for i in range(3): px(im,(f[0]+(i%2),f[1]-1-i*2),(110,108,118))
    im=Image.fromarray(im,'RGBA')
    if p['fall']: im=im.rotate(-p['fall'],Image.NEAREST,center=((CX+p['x'])*HD,(G-4)*HD))
    return im
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) if k not in('lit','horn') else a[k] for k in a}
idle=[Q(h=19-[0,.4,.8,.4][i],hd=8+[0,2,4,2][i],fl=[0,.6,0,-.6][i]) for i in range(4)]
walk=[]
for i in range(8):
    t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*8.5,nfy=max(0,math.sin(t))*3.4,ffx=1-math.cos(t)*8.5,ffy=max(0,-math.sin(t))*3.4,h=18.6+abs(math.sin(t))*.9,lean=13+math.sin(t)*2,hd=10-math.sin(t*2)*3,ca=128,ce=14,ka=146+math.sin(t)*3,ha=70+math.sin(t)*22,fl=1.6+math.sin(t)))
# ひきずり斬り（swing）：後ろへ引きずった剣を、下から前へ大きくふり上げる
sw=[Q(lean=20,h=17,ca=150,ce=6,ka=166,ha=30,nfx=-9,ffx=9,hd=2,x=-2),Q(lean=24,h=16,ca=160,ce=4,ka=178,ha=20,nfx=-10,ffx=10,hd=0,x=-3),Q(lean=6,h=18.4,ca=52,ce=8,ka=26,ha=120,nfx=-9,ffx=11,hd=6,jaw=.9,fl=3,x=4),Q(lean=-6,h=19,ca=-18,ce=6,ka=-46,ha=130,nfx=-8,ffx=11,hd=0,jaw=.9,fl=4,x=5),Q(lean=-12,h=19,ca=-62,ce=4,ka=-112,ha=120,nfx=-7,ffx=10,hd=-6,jaw=.7,fl=1,x=4)]
swing=[M_(idle[0],sw[0]),sw[0],sw[1],sw[1],sw[1],sw[2],sw[3],sw[4],sw[4],M_(sw[4],idle[0])]
# 捨て身のふりおろし（chop）：頭の上から。外すと剣の重さで前へつんのめる
ch=[Q(lean=-10,h=19.4,ca=-84,ce=16,ka=-128,ha=-60,he=20,hd=-8,jaw=.6,x=-2),Q(lean=-14,h=20,ca=-98,ce=14,ka=-146,ha=-76,he=20,hd=-12,jaw=.9,x=-3),Q(lean=26,h=16.4,ca=30,ce=2,ka=14,ha=40,he=10,nfx=-12,ffx=12,hd=10,jaw=1,fl=4,x=5),Q(lean=48,h=14,ca=70,ce=0,ka=34,ha=60,he=10,nfx=-13,ffx=11,hd=24,jaw=.6,fl=2,x=7)]
chop=[M_(idle[0],ch[0]),ch[0],ch[0],ch[1],ch[1],ch[1],ch[2],ch[3],ch[3]]
stuck=[dict(ch[3]),dict(ch[3],lean=44,h=14.6,hd=30,jaw=.9),dict(ch[3],lean=50,h=13.6,hd=20)]
horn=[Q(lean=2,ha=20,he=60,hd=0),Q(lean=-8,ha=-24,he=40,hd=-14,horn=1,jaw=0,lit=2),Q(lean=-10,ha=-26,he=42,hd=-17,horn=1,jaw=0,h=19.6,lit=2,fl=1)]
hurt=[Q(lean=-16,h=17.6,hd=-20,ca=60,ka=70,ha=40,jaw=1,x=-3,fl=-3),Q(lean=-6,h=18,hd=-6,ca=100,ka=110,jaw=.7,x=-2)]
# 火が消えた：手さぐりで よろよろ歩き、でたらめにふる
grope=[Q(lean=12+i%2*3,h=18-i%2*.6,ha=-8+[0,14,4,-12][i],he=6,hd=-8+[0,8,-4,6][i],ca=120,ka=136,nfx=[-7,-2,5,1][i],ffx=[7,2,-5,0][i],nfy=[0,2.6,0,0][i],ffy=[0,0,0,2.6][i],jaw=.9,lit=0) for i in range(4)]
flail=[dict(sw[1],lit=0,jaw=1),dict(sw[1],lit=0,jaw=1),dict(sw[2],lit=0),dict(sw[3],lit=0),dict(sw[4],lit=0),dict(ch[0],lit=0),dict(ch[2],lit=0),dict(ch[3],lit=0)]
death=[dict(hurt[0]),Q(lean=-6,h=13,nfx=-9,ffx=5,hd=20,ca=90,ka=60,ha=90,jaw=1,lit=0),Q(lean=22,h=8,nfx=-14,ffx=2,hd=30,ca=80,ka=20,ha=70,jaw=1,lit=0),Q(lean=62,h=5,nfx=-16,ffx=-8,hd=60,ca=40,ka=6,ha=30,jaw=1,lit=0,x=-4),Q(lean=80,h=4,nfx=-19,ffx=-14,hd=76,ca=14,ce=2,ka=4,ha=20,he=6,jaw=1,lit=0,x=-8)]
BASE=dict(idle=(4,1,idle),walk=(9,1,walk),swing=(12,0,swing),chop=(12,0,chop),stuck=(6,1,stuck),horn=(5,0,[horn[0],horn[1],horn[2],horn[1],horn[2],horn[1]]),hurt=(9,0,hurt),grope=(6,1,grope),flail=(12,0,flail),snuff=(9,0,[dict(hurt[0],lit=0),dict(hurt[1],lit=0),dict(grope[0])]),death=(8,0,death))
ANIMS=dict(BASE)
for n in('idle','walk','swing','chop'): f,l,ps=BASE[n];ANIMS[n+'_2']=(f,l,[dict(p,lit=2,jaw=max(.7,p['jaw'])) for p in ps])     # 角ぶえで いきりたった姿
def save(): sheet(os.path.join(HERE,'..','..','..'),'candle_guard',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],walk[4],sw[1],sw[2],sw[3],ch[1],ch[2],ch[3],horn[1],hurt[0],grope[1],death[1],death[3],death[4],dict(walk[0],lit=2)]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
