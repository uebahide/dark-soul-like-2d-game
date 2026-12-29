"""氷串の兵（spearman）。王といっしょに埋められた兵。体を氷の槍が何本も つらぬいたまま凍っている。胸から その槍を引きぬいて使う。
_1 は槍を持っていないとき。動きは scripts/enemies/spearman.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=196,118,106,82
SKIN=(136,156,176);ROT=(58,68,96);BRZ=(152,134,102);BRZD=(56,58,62);PAT=(84,132,124);CLO=(66,62,96);CLOD=(28,28,50);BLK=(6,8,16);ICE=(150,206,236);ICED=(64,118,172);WHT=(240,252,255);CY=(120,232,255);FR=(206,224,236);TOOTH=(214,220,214)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=22,lean=14,nfx=-9,nfy=0,ffx=11,ffy=0,gx=4,gy=12,sa=-8,sp=1,hd=6,jaw=.5,fl=0,back=3,glow=.5,na=None,fa=None,block=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(math.atan2(dy,dx))*L_,o[1]+math.sin(math.atan2(dy,dx))*L_)
def shard(A,a,b,r,sh=1):    # 氷の槍
    an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));A.put(ICE,polys=[[X(a,an+90,r*.6),X(mid(a,b,.45),an+90,r),X(mid(a,b,.7),an+90,r*.8),b,X(mid(a,b,.62),an-90,r),X(mid(a,b,.3),an-90,r*.8),X(a,an-90,r*.6)]],rad=r*.8,shade=sh,blot=.5,blotc=ICED,grit=.1,drop=.4);A.tint(WHT,.85,[[P(X(mid(a,b,.1),an-90,r*.35),.3),P(X(mid(a,b,.6),an-90,r*.4),.35),P(mid(a,b,.95),.2)]],blur=.1)
def lance(A,g,an,back=20,fwd=46): shard(A,X(g,an,-back),X(g,an,fwd),2.1,1.1);A.put(CLOD,[[P(X(g,an,-4),2),P(X(g,an,4),2)]],rad=1,shade=1.3,lines=.4,ang=an+90,drop=.3)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=1.8,blot=.7,blotc=ROT,grit=.16),**k));B_=lambda t=(),polys=(),sh=1,**k:A.put(BRZ,t,polys,shade=sh,**dict(dict(rad=2,blot=.6,blotc=PAT,grit=.25,drop=.55),**k))
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,min(G-2,G-2-fy));o=(hip[0]+(2.4 if far else -2),hip[1]);k,f=ik(o,f,11.6,12,-1);S_([[P(o,3.4),P(k,2.3)]],sh);S_([[P(k,2.3),P(mid(k,f,.35,-.6),2.4),P(f,1.6)]],sh);B_([[P(mid(k,f,.2,.4),2.6),P(mid(k,f,.85),2)]],sh=sh);S_([[P(add(f,(-1.4,.3)),1.8),P(add(f,(2,.5)),1.7),P(add(f,(6,1)),1)]],sh*.9)
        A.put(FR,[[P(add(f,(-3,1)),1.4),P(add(f,(2,1.2)),1.7),P(add(f,(7,1.4)),.8)]],rad=1,shade=sh,drop=0);shard(A,add(f,(-1,1)),add(f,(-5,-7)),1.2,sh)
    g=T(p['gx'],p['gy']) if p['gx'] is not None else None;san=p['sa'];s1,s2=T(5,23),T(-4,24)
    h2=X(g,san,14);h1=g
    if p['na']: h1=T(*p['na'])
    if p['fa']: h2=T(*p['fa'])
    def arm(s,h,far):
        sh=.58 if far else 1;e,h=ik(s,h,12,12,1 if not far else 1);S_([[P(s,2.8),P(mid(s,e,.6),2.2),P(e,1.8)]],sh);S_([[P(e,1.9),P(mid(e,h,.4),2.1),P(h,1.4)]],sh);B_([[P(mid(e,h,.25),2.4),P(mid(e,h,.8),1.9)]],sh=sh);S_([[P(h,2.1),P(add(h,(1,.4)),1.9)]],sh*1.05,rad=1.3)
        for i in range(3): z=mid(s,e,.35+i*.25);A.put(ICE,polys=[[add(z,(-1,1)),add(z,(-.2,6-i)),add(z,(1,1))]],rad=.7,shade=sh,drop=0)
    # 背中へ つきぬけた氷の槍
    for i in range(p['back']): u,v,an,l=((-3,20,205,31),(-4,13,186,26),(0,25,236,27))[i];q=T(u,v);shard(A,q,X(q,an+p['lean'],l),2.2,.85)
    arm(s1,h2,True);leg(p['ffx'],p['ffy'],True)
    f=p['fl'];A.put(CLO,polys=[[T(-5,4),T(6,4),add(T(7,-7),(-f*.3,0)),add(T(4,-12),(-f*.6,0)),add(T(2,-8),(-f*.5,0)),add(T(0,-15),(-f,0)),add(T(-3,-9),(-f,0)),add(T(-6,-13),(-f*1.4,0))]],rad=2.4,lines=.25,ang=85,blot=.5,blotc=CLOD,shade=.9)
    for u,v in((4,-11),(0,-14),(-6,-12)): z=add(T(u,v),(-f*.8,0));A.put(FR,[[P(z,1.2),P(add(z,(0,3.4)),.4)]],rad=.8,drop=0)
    leg(p['nfx'],p['nfy'],False)
    # 胴：やせた あばらと、小さな板をつないだ よろい
    S_([[P(T(0,0),5),P(T(.4,8),4.6),P(T(1,16),7),P(T(0,23),5.6)]],rad=5)
    for v in(11,13.4,15.8,18.2): A.tint(ROT,.8,[[P(T(-1,v+.6),.5),P(T(4,v),.55),P(T(7,v+1),.4)]],blur=.15)
    for r in range(4):
        for j in range(4-(r>2)): q=T(-6.4+j*2.5,22-r*4.2);B_(polys=[[add(q,(-1.3,-2)),add(q,(1.2,-2)),add(q,(1.1,2.2)),add(q,(0,2.9)),add(q,(-1.2,2.2))]],rad=1,sh=.95+.1*(j%2),drop=.45)
    B_([[P(T(-5.6,3),1.4),P(T(6,2.6),1.4)]],rad=1.1)
    # 胸の穴（ここから槍を引きぬく）
    c=T(4.6,15.6);A.put(BLK,[[P(c,3.1)]*2],rad=1,drop=0);A.tint(CY,min(1,p['glow']),[[P(c,2.4)]*2],blur=.9);A.tint(WHT,min(1,p['glow']*.8),[[P(c,1)]*2],blur=.5)
    for an in range(20,360,68): A.put(ICE,polys=[[X(c,an-22,2.8),X(c,an,6),X(c,an+22,2.8)]],rad=.8,shade=1.05,drop=.3)
    # 頭：凍った さけび顔、先のとがった かぶと
    r=math.radians(p['hd']);n=T(2,25);c=add(n,(math.sin(a)*5+1.6,-math.cos(a)*5));R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r));j=p['jaw']
    S_([[P(T(1.4,23),2.6),P(R(-.8,2),2.3)]],.75);S_([[P(R(-.8,-.8),4.4),P(R(1.4,0),3.9)]],1.08,rad=3.2);S_([[P(R(-.6,3.4),1.5),P(R(1.8,4.6+j*2.6),1.5),P(R(4.6,4+j*3),1)]],.95,rad=1.3);A.put(BLK,polys=[[R(.4,1.6),R(5,1.4),R(4.8,3+j*2.8),R(.8,3.2+j*2.2)]],rad=.6,drop=0)
    for x in(1.4,2.7,4): A.put(TOOTH,[[P(R(x,1.6),.42),P(R(x,2.8),.28)]],rad=.4,drop=0)
    for x in(1.6,3.4): A.put(ICE,polys=[[R(x-.6,3.4+j*2.6),R(x,8+j*3),R(x+.7,3.4+j*2.6)]],rad=.5,drop=0)
    A.put(BLK,[[P(R(2.4,-1.4),1.4),P(R(3.6,-1.2),1)]],rad=.6,drop=0);A.tint(CY,1,[[P(R(3,-1.3),.7)]*2],blur=.25)
    B_([[P(R(-1.4,-4),4.2),P(R(1.4,-4.4),3.6)]],polys=[[R(-5.4,-2.6),R(-4,-8),R(-1.6,-12),R(-2.6,-18),R(.6,-12),R(3.6,-8),R(5.4,-3)]],rad=3,sh=1.05);B_([[P(R(-6,-2.2),1.1),P(R(0,-3),1.2),P(R(6.4,-2.6),1)]],rad=1);B_(polys=[[R(-5.6,-2),R(-7,5),R(-3.4,5.4),R(-2.6,-2)]],rad=1.4,sh=.85)
    A.put(FR,[[P(R(-4,-7),1.4),P(R(-1.6,-11),1.2)],[P(R(-6,-2.8),.8),P(R(1,-3.8),.8)]],rad=.9,drop=0)
    if p['sp']: lance(A,g,san)
    arm(s2,h1,False)
    B_([[P(add(s2,(-1,-.6)),4),P(add(s2,(1,1.4)),3.6)]],rad=2.6,sh=1.05)
    for u,v,l,an in((-3,-3,10,-116),(1,-4,8,-84),(-4,0,7,-160)): z=add(s2,(u,v));shard(A,z,X(z,an,l),1.6,1.1)
    if p['block']:  # 凍りついて立っている
        k=p['block'];q=[(CX-15,G),(CX-19,G-22),(CX-13,G-52),(CX-3,G-72),(CX+9,G-66),(CX+18,G-44),(CX+21,G-16),(CX+17,G)];A.tint(ICED,.45*k,polys=[q],blur=.3);A.tint(ICE,.4*k,polys=[q],blur=.2)
        for z1,z2 in((0,2),(2,4),(3,5),(1,6)): A.tint(WHT,.5*k,[[P(q[z1],.4),P(q[z2],.3)]],blur=.15)
        for u,l in((-17,13),(-9,18),(12,20),(20,12)): shard(A,(CX+u,G),(CX+u*1.25,G-l),2.8,.95)
    im=A.finish((.96,1.,1.05),lift=.41);return Image.fromarray(im,'RGBA')
idle=[Q(h=22-[0,.4,.8,.4][i],hd=6+[0,2,4,2][i],glow=.4+.1*i,fl=[0,.6,0,-.6][i]) for i in range(4)];walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*10,nfy=max(0,math.sin(t))*4,ffx=1-math.cos(t)*10,ffy=max(0,-math.sin(t))*4,h=21.6+abs(math.sin(t)),lean=15+math.sin(t)*2,gx=4+math.sin(t),fl=1.6+math.sin(t)))
t0=Q(lean=-6,h=19,gx=-13,gy=15,sa=0,nfx=-14,ffx=9,x=-4,hd=2,jaw=.8);t1=Q(lean=32,h=17,gx=13,gy=16,sa=0,nfx=-21,ffx=17,x=9,jaw=1.1,fl=4,hd=-10)
thrust=[Q(gx=-4),t0,t0,dict(t0,gx=-14),t1,t1,dict(t1,gx=11),Q(lean=20,gx=6)]
u0=Q(lean=-4,h=20,gx=-10,gy=17,sa=4,x=-1,jaw=.8);u1=Q(lean=24,h=19,gx=9,gy=17,sa=6,nfx=-14,ffx=14,x=3,jaw=1,fl=2);flurry=[u0,u0,u1,dict(u0,sa=-4),dict(u1,sa=-10,x=6),dict(u0,sa=10,x=5),dict(u0,sa=10,x=5),dict(u1,sa=8,x=11,lean=30),dict(u1,sa=8,x=11,lean=30),Q(x=8,lean=18)]
w0=Q(lean=-22,h=21,gx=-9,gy=27,sa=-10,nfx=-12,ffx=13,fa=(14,24),x=-3,jaw=1,hd=-4);w1=Q(lean=34,h=18,sp=0,na=(17,12),fa=(-8,12),nfx=-19,ffx=15,x=6,jaw=1.1,fl=4);throw=[Q(gx=-2,sa=-6),w0,w0,w0,w0,w1,w1,Q(sp=0,na=(8,6),fa=(6,6))]
E_=dict(sp=0,na=(6,4),fa=(9,5));pull=[Q(lean=4,**{**E_,'na':(7,15),'fa':(8,17)},glow=1,jaw=.8),Q(lean=-6,sp=0,na=(8,15),fa=(9,17),glow=1.2,jaw=1.1,hd=-14),Q(lean=-14,gx=12,gy=16,sa=0-14,glow=1.3,jaw=1.3,hd=-24,h=20,back=2),Q(lean=-18,gx=16,gy=18,sa=-20,glow=1.3,jaw=1.4,hd=-28,h=20,back=2),Q(lean=0,glow=.8,back=2)]
q0=Q(lean=-10,h=22,gx=2,gy=30,sa=70,jaw=1.2,hd=-14,fa=(3,24));q1=Q(lean=30,h=15,gx=10,gy=16,sa=80,fa=(12,9),nfx=-15,ffx=14,jaw=1.2,glow=1.4,hd=16);plant=[q0,q0,q0,q0,q1,q1,q1,q1,Q(lean=18)]
hurt=[Q(lean=-18,h=20,hd=-22,jaw=1.2,x=-3,fl=-3,sa=-30),Q(lean=-8,h=21,hd=-8,jaw=.9,x=-2,sa=-20)]
frozen=[Q(lean=4,hd=-10,jaw=1.2,block=1,sa=-70,gx=3,gy=14,nfx=-6,ffx=6)];thaw=[dict(frozen[0]),dict(frozen[0],glow=1.2,block=.7),dict(frozen[0],glow=1.4,block=.35),Q(lean=-10,hd=-20,jaw=1.4,sa=-40,glow=1.2),Q()]
death=[dict(hurt[0]),Q(sp=0,na=(4,3),fa=(8,4),lean=10,h=13,nfx=-10,ffx=6,hd=20,jaw=1.2,glow=1),Q(sp=0,na=(6,3),fa=(10,6),lean=48,h=8,nfx=-15,ffx=0,hd=40,glow=.6),Q(sp=0,na=(8,10),fa=(12,14),lean=80,h=5,nfx=-20,ffx=-12,hd=60,glow=.3,x=-6),Q(sp=0,na=(8,10),fa=(12,14),lean=84,h=4.6,nfx=-20,ffx=-12,hd=66,glow=0,x=-6)]
no=lambda ps:[dict(p,sp=0,na=(6,3),fa=(9,5),back=2) for p in ps]
ANIMS=dict(idle=(4,1,idle),walk=(9,1,walk),thrust=(11,0,thrust),flurry=(12,0,flurry),throw=(10,0,throw),pull=(5,0,pull),plant=(9,0,plant),hurt=(9,0,hurt),frozen=(1,1,frozen),thaw=(7,0,thaw),death=(7,0,death),idle_1=(5,1,no(idle)),walk_1=(9,1,no(walk)))
def save(): sheet(os.path.join(HERE,'..','..','..'),'ice_spearman',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],t0,t1,u1,w0,w1,pull[1],pull[3],q0,q1,hurt[0],frozen[0],thaw[3],death[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
