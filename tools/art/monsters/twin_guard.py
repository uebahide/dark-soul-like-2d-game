"""背中あわせの近衛（ice_knight）。王を守ったまま、背中と背中が凍ってくっついた2人の騎士。前は大剣、後ろは長い鉾。
_1 は後ろの騎士が はがれ落ちて、ひとりになったあと。動きは scripts/enemies/ice_knight.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=260,146,132,128
ARM=(140,146,166);ARMD=(48,54,78);GOLD=(182,148,88);CLO=(58,66,120);CLOD=(20,24,54);BLK=(5,7,14);ICE=(150,206,236);ICED=(62,116,172);WHT=(240,252,255);CY=(120,232,255);FR=(208,226,238);SKIN=(120,132,150);TOOTH=(214,220,214)
X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);P=lambda q,r:(q[0],q[1],r);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
F=dict(x=12,h=34,lean=8,nfx=-2,nfy=0,ffx=17,ffy=0,gx=14,gy=12,sa=-62,hd=4,jaw=.4)
B=dict(x=-12,h=33,lean=9,nfx=-2,nfy=0,ffx=16,ffy=0,gx=13,gy=14,sa=-66,hd=8,jaw=.4)
def Q(f={},b={},**k): return dict(dict(f=dict(F,**f),b=dict(B,**b),solo=0,crack=0,fl=0),**k)
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);t=math.atan2(dy,dx);an=t+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(t)*L_,o[1]+math.sin(t)*L_)
def shard(A,a,b,r,sh=1):
    an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));A.put(ICE,polys=[[X(a,an+90,r*.6),X(mid(a,b,.45),an+90,r),X(mid(a,b,.7),an+90,r*.8),b,X(mid(a,b,.62),an-90,r),X(mid(a,b,.3),an-90,r*.8),X(a,an-90,r*.6)]],rad=r*.8,shade=sh,blot=.5,blotc=ICED,grit=.1,drop=.4);A.tint(WHT,.8,[[P(X(mid(a,b,.1),an-90,r*.35),.3),P(X(mid(a,b,.6),an-90,r*.4),.35),P(mid(a,b,.95),.2)]],blur=.1)
def knight(A,p,d,kind,part,all_):
    """d＝向き（1＝前、-1＝後ろ）。part＝back（奥うで・足）/ body / arm（手前のうでと武器）"""
    hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+d*(v*math.sin(a)+u*math.cos(a)),hip[1]-v*math.cos(a)+u*math.sin(a));U=lambda an:an if d>0 else 180-an
    M=lambda t=(),polys=(),sh=1,**k:A.put(ARM,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.45,blotc=ARMD,grit=.16,drop=.55),**k));Go=lambda t=(),polys=(),sh=1,**k:A.put(GOLD,t,polys,shade=sh,**dict(dict(rad=1.4,blot=.4,blotc=ARMD,grit=.2,drop=.5),**k))
    g=T(p['gx'],p['gy']);an=U(p['sa']);s1,s2=T(6,32),T(-5,33)
    def leg(fx,fy,far):
        sh=.52 if far else .98;f=(hip[0]+d*fx,min(G-3,G-3-fy));o=(hip[0]+d*(4 if far else -3),hip[1]);k,f=ik(o,f,17,18,-d);M([[P(o,6.2),P(mid(o,k,.7),5.4),P(k,4)]],sh=sh);M([[P(k,4.2),P(mid(k,f,.4),5),P(f,3.6)]],sh=sh);M([[P(add(k,(d*1.6,-1)),3.8)]*2],sh=sh*1.1,rad=2.4);Go([[P(add(k,(-d*3,3)),.9),P(add(k,(d*4.4,3)),.9)]],sh=sh);M(polys=[[add(f,(-d*5,2.6)),add(f,(-d*4,-3)),add(f,(d*4,-3)),add(f,(d*13,1.6)),add(f,(d*13,2.8))]],sh=sh,rad=2)
        A.put(FR,[[P(add(f,(-d*4,2)),1.6),P(add(f,(d*3,2.2)),2),P(add(f,(d*12,2.4)),1)]],rad=1,shade=sh,drop=0)
    def arm(s,h,far):
        sh=.58 if far else 1.02;e,h=ik(s,h,17,17,d);M([[P(s,5.4),P(e,4.4)]],sh=sh);M([[P(e,4.4),P(mid(e,h,.5),5),P(h,3.6)]],sh=sh);M([[P(e,4.4)]*2],sh=sh*1.1,rad=2.4);Go([[P(mid(e,h,.72,-2.4*d),1),P(mid(e,h,.72,2.4*d),1)]],sh=sh);M([[P(h,4),P(X(h,an,1.4),3.7)]],sh=sh*1.05,rad=2.4)
    if part=='back': arm(s1,X(g,an,9),True);leg(p['ffx'],p['ffy'],True);return
    if part=='body':
        leg(p['nfx'],p['nfy'],False);f=all_['fl']*d
        A.put(CLO,polys=[[T(-9,6),T(11,6),add(T(13,-10),(-f*.4,0)),add(T(8,-22),(-f*.8,0)),add(T(5,-15),(-f*.7,0)),add(T(1,-25),(-f,0)),add(T(-4,-16),(-f,0)),add(T(-9,-21),(-f*1.2,0))]],rad=3,lines=.25,ang=86,blot=.5,blotc=CLOD);Go([[P(add(T(-7,-19),(-f,0)),.7),P(add(T(1,-23),(-f,0)),.7),P(add(T(8,-20),(-f*.8,0)),.7)]],rad=.8)
        M([[P(T(0,0),8),P(T(0,6),8)]],rad=6,sh=.9);M(polys=[[T(-9,8),T(-12,20),T(-10,34),T(4,37),T(13,32),T(14,22),T(10,8)]],rad=8);Go([[P(T(-9,8),1.4),P(T(11,7),1.6)]]);Go([[P(T(12,31),1),P(T(6,24),1),P(T(12,17),1)],[P(T(6,24),1.2),P(T(4,11),.8)]]);A.tint(ARMD,.8,[[P(T(-10,22),.5),P(T(13,20),.5)]],blur=.15)
        for q in((T(-7,34),T(-2,31),T(3,34)),(T(6,12),T(10,14))): A.put(FR,[[P(z,1.8) for z in q]],rad=1.4,drop=0)
        # 頭：顔の半分が割れて、凍った しゃれこうべが見える
        q=math.radians(p['hd']);n=T(4,37);c=add(n,(d*(math.sin(a)*5+2),-math.cos(a)*7));R=lambda x,y:(c[0]+d*(x*math.cos(q)-y*math.sin(q)),c[1]+x*math.sin(q)+y*math.cos(q));j=p['jaw']
        M([[P(T(3,34),5),P(R(-1,3),4.4)]],sh=.7);A.put(SKIN,[[P(R(1,-1),5.4),P(R(3,2),4.4)],[P(R(1,5.6),1.8),P(R(4,7+j*3),1.8),P(R(6.6,6+j*3),1.2)]],rad=3.4,blot=.6,blotc=(60,70,100));A.put(BLK,polys=[[R(1.4,3.4),R(7,3.2),R(6.6,4.6+j*3),R(2,5+j*2.4)]],rad=.6,drop=0)
        for x in(2.4,4,5.6): A.put(TOOTH,[[P(R(x,3.2),.55),P(R(x,4.8),.35)]],rad=.4,drop=0)
        A.put(BLK,[[P(R(3.6,-1.4),1.8),P(R(5.2,-1.2),1.3)]],rad=.6,drop=0);A.tint(CY,1,[[P(R(4.4,-1.3),.9)]*2],blur=.3)
        M([[P(R(-2,-3),6),P(R(1.4,-5),5)]],polys=[[R(-7.4,-2),R(-6,-9),R(0,-11.4),R(6,-8.4),R(7.6,-3.4),R(2,-3),R(1,2),R(1.6,7),R(-4,8),R(-7,5)]],rad=4,sh=1.05);Go([[P(R(-7,-4),1),P(R(0,-5.6),1.1),P(R(7.6,-4),1)]])
        for u,l,t in((-5.4,9,-16),(-1.6,14,-6),(2.4,16,4),(6,10,16)): shard(A,R(u,-7),R(u+t*.3,-8-l),1.7,1.05)
        for u in(2,4.4): A.put(ICE,polys=[[R(u-.8,5+j*3),R(u,10+j*3),R(u+.8,5+j*3)]],rad=.5,drop=0)
        return
    # 武器
    if kind:
        A.put(GOLD,[[P(X(g,an,-10),1.3),P(X(g,an,11),1.3)]],rad=1.2,blot=.5,blotc=ARMD);z=X(g,an,12);Go([[P(X(z,an+90,7),1.5),P(z,2),P(X(z,an-90,7),1.5)]]);Go([[P(X(g,an,-11),2)]*2])
        L=62;A.put(ICE,polys=[[X(X(g,an,13),an+90,3.6),X(X(g,an,30),an+90,4.4),X(X(g,an,34),an+90,3),X(X(g,an,L-8),an+90,3.8),X(g,an,L),X(X(g,an,L-10),an-90,3.4),X(X(g,an,42),an-90,4.2),X(X(g,an,38),an-90,3),X(X(g,an,13),an-90,3.6)]],rad=2.6,shade=1.05,blot=.5,blotc=ICED,grit=.12);A.tint(ARMD,.6,[[P(X(g,an,14),1),P(X(g,an,L-14),.7)]],blur=.3);A.tint(WHT,.9,[[P(X(X(g,an,15),an-90*d,3.2),.4),P(X(X(g,an,L-12),an-90*d,3),.4)]],blur=.1)
    else:
        A.put((92,74,70),[[P(X(g,an,-26),1.4),P(X(g,an,40),1.4)]],rad=1.2,lines=.25,ang=an,blot=.4,blotc=ARMD);z=X(g,an,40);shard(A,z,X(g,an,62),2.8,1.1);e=an-90*d;A.put(ICE,polys=[[X(z,an,4),X(X(z,an,7),e,10),X(X(z,an,-3),e,13),X(X(z,an,-9),e,9),X(z,an,-4)]],rad=2,blot=.5,blotc=ICED);A.tint(WHT,.8,[[P(X(X(z,an,7),e,9.6),.4),P(X(X(z,an,-3),e,12.4),.4),P(X(X(z,an,-8.6),e,8.6),.4)]],blur=.1);Go([[P(X(g,an,38),2),P(X(g,an,41),2)]]);shard(A,z,X(z,an+90*d,8),1.6)
    arm(s2,g,False);M([[P(add(s2,(-d*2,-1)),8.4),P(add(s2,(d*2,2)),7.4)]],rad=5,sh=1.06);Go([[P(add(s2,(-d*8,4)),.9),P(add(s2,(0,7)),1),P(add(s2,(d*8,5)),.9)]]);A.put(FR,[[P(add(s2,(-d*5,-7)),1.6),P(add(s2,(d*3,-6.4)),1.4)]],rad=1.2,drop=0)
    for u,l,t in((-4,13,-118),(1,10,-92)): z=add(s2,(d*u,-6));shard(A,z,X(z,U(t+10),l),1.9)
def fig(p):
    A=Parts(W,H);f,b=p['f'],p['b'];solo=p['solo'];TT=lambda q,d,u,v:(CX+q['x']+d*(v*math.sin(math.radians(q['lean']))+u*math.cos(math.radians(q['lean']))),G-q['h']-v*math.cos(math.radians(q['lean']))+u*math.sin(math.radians(q['lean'])))
    if not solo: knight(A,b,-1,0,'back',p)
    knight(A,f,1,1,'back',p)
    if not solo: knight(A,b,-1,0,'body',p)
    knight(A,f,1,1,'body',p)
    # 背中をつなぐ氷
    k=p['crack'];a0,a1=TT(f,1,-9,4),TT(f,1,-9,38);b0,b1=((TT(b,-1,-9,4),TT(b,-1,-9,38)) if not solo else (add(a0,(-3,0)),add(a1,(-2,0))))
    if k<1:
        A.put(ICE,polys=[[a0,mid(a0,a1,.5,3),a1,add(mid(a1,b1,.5),(0,-9)),b1,mid(b0,b1,.5,-3),b0,add(mid(a0,b0,.5),(0,6))]],rad=5,blot=.6,blotc=ICED,grit=.12,shade=.95)
        c=mid(a0,b0,.5);t=mid(a1,b1,.5)
        for i in range(3): z=mid(c,t,.2+i*.3);A.tint(WHT,.6,[[P(add(z,(-6,3)),.5),P(add(z,(0,-1)),.4),P(add(z,(5,2)),.4)]],blur=.2)
        if k>0: A.tint(CY,1,[[P(add(mid(c,t,i/6),((-1)**i*2.4,0)),1.2+k*2) for i in range(7)]],blur=.6);A.tint(WHT,1,[[P(add(mid(c,t,i/6),((-1)**i*2.4,0)),.6) for i in range(7)]],blur=.2)
    if k<1 or solo:
        for i,(l,t) in enumerate(((22,-104),(28,-88),(20,-72))) if not solo else enumerate(((17,-150),(21,-172),(15,165))): z=mid(a1,b1,i/2) if not solo else mid(a1,a0,.2+i*.3);shard(A,add(z,(0,2)),X(z,t,l),2.8,.95)
        for i in range(3): z=mid(a0,b0,i/2);A.put(ICE,polys=[[add(z,(-2,-2)),add(z,(0,10-i%2*3)),add(z,(2,-2))]],rad=1,drop=.3)
    if not solo: knight(A,b,-1,0,'arm',p)
    knight(A,f,1,1,'arm',p)
    im=A.finish((.97,1.,1.05),lift=.42);return Image.fromarray(im,'RGBA')
idle=[Q(dict(h=34-[0,.5,.9,.5][i],hd=4+i%2*2),dict(h=33-[.9,.5,0,.5][i],hd=8-i%2*2),fl=[0,1,0,-1][i]) for i in range(4)];walk=[]
for i in range(8): t=i/8*2*math.pi;c,s=math.cos(t),math.sin(t);walk.append(Q(dict(nfx=4+c*9,nfy=max(0,s)*5,ffx=11-c*9,ffy=max(0,-s)*5,h=33+abs(s),lean=11),dict(nfx=4-c*9,nfy=max(0,-s)*5,ffx=11+c*9,ffy=max(0,s)*5,h=32+abs(s),lean=5),fl=2))
f0=dict(gx=-2,gy=42,sa=-128,lean=-4,jaw=1,hd=-6);f1=dict(gx=22,gy=12,sa=24,lean=30,h=29,nfx=-8,ffx=22,x=16,jaw=1);cl=[Q(dict(gx=8,gy=30,sa=-90)),Q(f0,dict(lean=16)),Q(f0,dict(lean=16)),Q(f0,dict(lean=17)),Q(f0,dict(lean=18)),Q(f1,dict(lean=-8,h=32)),Q(f1,dict(lean=-8,h=32)),Q(dict(f1,sa=30),dict(lean=-8)),Q(dict(lean=18,sa=-20))]
b0=dict(gx=-8,gy=18,sa=-2,lean=2,jaw=1,x=-9);b1=dict(gx=20,gy=17,sa=2,lean=28,h=29,nfx=-8,ffx=22,x=-17,jaw=1);bk=[Q({},dict(gx=4,sa=-20)),Q({},b0),Q({},b0),Q({},b0),Q(dict(lean=2),b1),Q(dict(lean=2),b1),Q(dict(lean=2),dict(b1,gx=17)),Q({},dict(lean=14,sa=-20))]
s0=dict(gx=2,gy=22,sa=-14,lean=-2,h=29,jaw=1,ffx=20);s1=dict(gx=18,gy=22,sa=-4,lean=14,h=30,jaw=1,ffx=20);s2=dict(gx=18,gy=20,sa=14,lean=16,h=30,jaw=1,ffx=20);sp=[Q(s0,dict(s0,gx=0)),Q(s0,dict(s0,gx=0)),Q(s0,dict(s0,gx=0),crack=.2),Q(s1,s1,fl=3),Q(dict(s1,sa=-30),dict(s1,sa=30),fl=4),Q(dict(s2,sa=26),dict(s2,sa=-24),fl=3),Q(dict(s1,sa=-30),dict(s1,sa=30),fl=4),Q(dict(s2,sa=10),dict(s2,sa=10),fl=2)]
tear=[Q(dict(x=13+i%2,lean=24,h=28,gx=12,gy=10,sa=62,jaw=1.2,hd=20,nfx=-6,ffx=20),dict(x=-15-i%2,lean=26,h=27,gx=12,gy=12,sa=58,jaw=1.2,hd=22,nfx=-6,ffx=20),crack=.6+.3*(i%2)) for i in range(4)]
hurt=[Q(dict(lean=-6,hd=-14,jaw=1.2),dict(lean=20,jaw=1.2),crack=.3)]*2
N=dict(solo=1);S_=lambda f,**k:Q(f,{},solo=1,**k)
spl=[Q(dict(x=14,lean=24,jaw=1.3,hd=-10),dict(x=-16,lean=26,jaw=1.3,hd=-10),crack=.95),Q(dict(x=16,lean=30,h=31,jaw=1.3),dict(x=-26,lean=40,h=26,jaw=1.3,gy=6,sa=50),crack=1),Q(dict(x=14,lean=14,jaw=1.3,hd=-10),dict(x=-36,lean=74,h=13,nfx=-16,ffx=4,gx=16,gy=14,sa=14,hd=30),crack=1),Q(dict(x=12,lean=-8,jaw=1.6,hd=-24,gx=10,gy=20,sa=-40),dict(x=-38,lean=84,h=9,nfx=-20,ffx=-6,gx=14,gy=18,sa=6,hd=40),crack=1),S_(dict(lean=-4,jaw=1.5,hd=-18))]
idle1=[S_(dict(h=33-[0,.6,1,.6][i],lean=16,sa=-40+i%2*2,jaw=.9,hd=0),fl=[0,1,0,-1][i]) for i in range(4)];walk1=[]
for i in range(8): t=i/8*2*math.pi;c,s=math.cos(t),math.sin(t);walk1.append(S_(dict(nfx=2+c*18,nfy=max(0,s)*7,ffx=2-c*18,ffy=max(0,-s)*7,h=31+abs(s)*2,lean=24+s*3,sa=-150+s*4,gx=-10,gy=16,jaw=1),fl=4))
ch=[S_(dict(f0,x=6)),S_(dict(f0,x=6)),S_(dict(f0,x=5)),S_(f1,fl=4),S_(dict(f1,sa=30)),S_(dict(lean=24,gx=-10,gy=10,sa=150,h=30,x=14)),S_(dict(lean=24,gx=-10,gy=10,sa=150,h=30,x=14)),S_(dict(lean=8,gx=20,gy=26,sa=-30,x=20,jaw=1.2),fl=5),S_(dict(lean=-6,gx=12,gy=40,sa=-80,x=20,jaw=1.2),fl=3),S_({})]
hurt1=[S_(dict(lean=-14,hd=-18,jaw=1.3,x=8))]*2
death=[hurt1[0],S_(dict(lean=20,h=22,nfx=-14,ffx=14,ffy=0,sa=60,gx=12,gy=8,hd=20)),S_(dict(lean=52,h=17,nfx=-22,ffx=6,sa=24,gx=14,gy=16,hd=34)),S_(dict(lean=82,h=10,nfx=-26,ffx=-14,sa=6,gx=10,gy=22,hd=40,x=0)),S_(dict(lean=84,h=9,nfx=-26,ffx=-14,sa=6,gx=10,gy=22,hd=44,x=0))]
ANIMS=dict(idle=(4,1,idle),walk=(7,1,walk),cleave=(10,0,cl),back=(10,0,bk),spin=(11,0,sp),tear=(5,1,tear),split=(7,0,spl),hurt=(8,0,hurt),death=(6,0,death),idle_1=(6,1,idle1),walk_1=(12,1,walk1),chain_1=(12,0,ch),hurt_1=(8,0,hurt1))
def save(): sheet(os.path.join(HERE,'..','..','..'),'twin_guard',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],cl[2],cl[5],bk[2],bk[4],sp[1],sp[3],tear[0],spl[1],spl[3],idle1[0],walk1[1],ch[5],ch[7],death[4]]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
