"""氷底の竜（ice_dragon）。王墓の氷の下にすむ、目のない大蛇の竜。体の前半分だけを 氷の床から出して戦い、もぐって泳ぐ。氷の腹の中に、のまれた人たちが凍っている。
動きは scripts/enemies/ice_dragon.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=330,216,186,130
SC=(74,108,132);SCD=(18,30,58);BEL=(150,186,204);BELD=(66,104,144);ICE=(156,212,240);ICED=(60,116,176);WHT=(240,252,255);CY=(120,232,255);BLK=(4,6,14);TOOTH=(226,232,224);MOU=(90,40,72);BONE=(190,200,206)
X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);P=lambda q,r:(q[0],q[1],r);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(dy=0,ch=(8,-62),nk=(26,-104),hp=(58,-112),ha=14,jaw=.3,h1=(58,0),h2=(76,-2),gl=.5,crat=1,br=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);t=math.atan2(dy,dx);an=t+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(t)*L_,o[1]+math.sin(t)*L_)
def shard(A,a,b,r,sh=1):
    an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));A.put(ICE,polys=[[X(a,an+90,r*.8),X(mid(a,b,.4),an+90,r),X(mid(a,b,.7),an+90,r*.7),b,X(mid(a,b,.6),an-90,r*.9),X(a,an-90,r*.8)]],rad=r*.8,shade=sh,blot=.5,blotc=ICED,grit=.1,drop=.4);A.tint(WHT,.8,[[P(X(mid(a,b,.1),an-90,r*.35),.3),P(X(mid(a,b,.6),an-90,r*.4),.35),P(mid(a,b,.95),.2)]],blur=.1)
def fig(p):
    A=Parts(W,H);o=(CX,G+p['dy']);V_=lambda q:(o[0]+q[0],o[1]+q[1]);B=(CX-6,G+26+p['dy']);b0=(CX-14,G-22+p['dy']);c,n,h=V_(p['ch']),V_(p['nk']),V_(p['hp']);gl=p['gl']
    S_=lambda t=(),polys=(),sh=1,**k:A.put(SC,t,polys,shade=sh,**dict(dict(rad=8,blot=.6,blotc=SCD,grit=.24,drop=.5),**k))
    def arm(s,q,far):
        sh=.5 if far else 1;q=(o[0]+q[0],min(G-3,G+q[1]+(p['dy'] if p['dy']>30 else 0)));e,q=ik(s,q,42,42,-1);S_([[P(s,14),P(mid(s,e,.6),11),P(e,8)]],sh=sh);S_([[P(e,8.4),P(mid(e,q,.4),9.4),P(q,6)]],sh=sh);shard(A,add(e,(-2,2)),add(e,(-16,-13)),4,sh);shard(A,mid(e,q,.3),add(mid(e,q,.3),(-12,-6)),3,sh)
        for j in range(4): z=add(q,(3+j*5-4,-1+abs(j-1.5)));w=add(z,(9+j*2.4,3.4));S_([[P(q,4),P(z,3.6),P(mid(z,w,.6),2.4)]],sh=sh*1.05,rad=3);A.put(ICE,polys=[[add(w,(-5,-2.6)),add(w,(8,1.4)),add(w,(-4,2))]],rad=1.2,shade=sh*1.05)
    arm(add(c,(14,6)),p['h2'],True)
    # 背びれの氷
    path=[B,b0,add(c,(-13,0)),add(n,(-9,-3)),add(h,(-13,-7))];sp=spline([P(q,1) for q in path],8)
    for i in range(4,len(sp)-1,3):
        a_,b_=sp[i-1],sp[i+1];an=math.degrees(math.atan2(b_[1]-a_[1],b_[0]-a_[0]))-90;l=17+7*math.sin(i*1.7);z=(sp[i][0],sp[i][1]);shard(A,X(z,an,5),X(z,an-22,14+l*(1-.012*i)),4.4,.9)
    # 胴とくび
    S_([[P(B,27),P(b0,25),P(c,22),P(n,14),P(add(h,(-9,2)),11)]],rad=15)
    for i in range(3,len(sp)-1):     # うろこ
        a_,b_=sp[i-1],sp[i+1];an=math.degrees(math.atan2(b_[1]-a_[1],b_[0]-a_[0]))
        for u in(4,10,16): z=X(sp[i][:2],an+90,u);A.tint(SCD,.7,[[P(X(z,an+60,2.4),.5),P(X(z,an,2.6),.7),P(X(z,an-60,2.4),.5)]],blur=.2)
    # 氷の腹：中に のまれた人
    bp=[add(B,(16,0)),add(b0,(15,2)),add(c,(12,6)),add(n,(8,5)),add(h,(-3,9))];A.put(BEL,[[P(bp[0],13),P(bp[1],13),P(bp[2],11),P(bp[3],6),P(bp[4],4)]],rad=8,blot=.6,blotc=BELD,grit=.08,shade=1.06,drop=.3);A.tint(CY,min(1,gl*.8),[[P(bp[1],7),P(bp[2],6.5),P(bp[3],2.4)]],blur=3)
    for z,t in((mid(bp[0],bp[1],.8),20),(mid(bp[2],bp[3],.42),14)):     # 凍った人の影：頭・体・のばした手
        hd=X(z,t-90,7);A.tint(BLK,.85,[[P(hd,2.6)]*2,[P(X(z,t-90,3),2.2),P(X(z,t+90,6),1.6)],[P(X(z,t-90,2),1),P(X(hd,t-20,5),.8),P(X(hd,t-62,8),.7)],[P(X(z,t-90,1),1),P(X(z,t+200,6),.8)]],blur=.35)
    bs=spline([P(q,1) for q in bp],6)
    for i in range(2,len(bs)-1,2): a_,b_=bs[i-1],bs[i+1];an=math.degrees(math.atan2(b_[1]-a_[1],b_[0]-a_[0]));r=12*(1-i/len(bs)*.62);z=bs[i][:2];A.tint(BELD,.75,[[P(X(z,an+90,r),.6),P(X(z,an,1.4),.7),P(X(z,an-90,r*.7),.5)]],blur=.25)
    # 頭
    q=math.radians(p['ha']);R=lambda x,y:(h[0]+x*math.cos(q)-y*math.sin(q),h[1]+x*math.sin(q)+y*math.cos(q));j=p['jaw'];jq=math.radians(p['ha']+j*34);J=lambda x,y:(R(-4,7)[0]+x*math.cos(jq)-y*math.sin(jq),R(-4,7)[1]+x*math.sin(jq)+y*math.cos(jq))
    for k,(u,v,l,t) in enumerate(((-8,-6,34,-158),(-3,-9,26,-140),(-10,2,22,172))): shard(A,R(u,v),X(R(u,v),t+p['ha'],l),4.6-k*.6,.95)
    A.put(MOU,polys=[[J(0,-3),J(28,-2),R(34,6),R(6,3)]],rad=3,blot=.6,blotc=BLK,drop=0);A.tint(CY,min(1,gl*.6+p['br']),[[P(R(6,8),4+j*3)]*2],blur=2.4)
    S_([[P(J(2,0),7),P(J(16,2),5),P(J(32,1),3)]],rad=5,sh=.92)
    for u in(12,17,22,27,31): A.put(TOOTH,polys=[[J(u-1.4,-1.4),J(u+1.4,-1.4),J(u+.8,-6.4-(u%3))]],rad=.8,drop=0)
    for u in(6,14,22): A.put(ICE,polys=[[J(u-2,4),J(u-4,13+u%5),J(u+2,4)]],rad=1,drop=.2)
    S_([[P(R(-6,0),12),P(R(6,-1),10.6),P(R(20,2),7.4),P(R(34,4),5)]],rad=8,sh=1.08);S_([[P(R(8,-8),4),P(R(18,-4),3)]],rad=2.6,sh=1.15)
    for u in(12,17,22,27,32,36): A.put(TOOTH,polys=[[R(u-1.6,7),R(u+1.6,7),R(u+.4,13+(u%4))]],rad=.8,drop=0)
    A.put(BLK,[[P(R(35,2),1.1)]*2],rad=.6,drop=0)
    # 目は氷でふさがっている。ひびの奥だけ光る
    A.put(ICE,polys=[[R(2,-9),R(10,-10),R(16,-5),R(11,1),R(3,1)]],rad=2.4,shade=1.1,blot=.4,blotc=ICED);A.tint(CY,.4+.6*gl,[[P(R(5,-6),.7),P(R(9,-3),1),P(R(13,-5),.5)],[P(R(9,-3),.7),P(R(8,0),.4)]],blur=.3)
    A.tint(SCD,.7,[[P(R(16,-1),.6),P(R(28,1),.5)],[P(R(-8,-6),.7),P(R(0,-2),.5)]],blur=.3)
    if p['br']>.4:
        for i in range(5): z=R(38+i*7,8+math.sin(i*2+p['hp'][0])*3);A.tint(WHT,.6,[[P(z,2+i*.5)]*2],blur=1)
    arm(add(c,(2,8)),p['h1'],False)
    im=A.finish((.95,1.,1.05),lift=.42)
    im[(G+1)*HD:]=0
    if p['crat']:   # 割れた氷のふち
        E_=Parts(W,H);r=np.random.RandomState(4)
        for i in range(11): u=-46+i*9.2;l=8+r.rand()*12+(6 if i in(0,1,9,10) else 0);shard(E_,(CX+u-4,G+2),(CX+u-4+(u+4)*.3,G-l*p['crat']),4.4,.9+.15*(i%2))
        e=E_.finish((.95,1.,1.05),lift=.42);m=e[...,3]>0;im[m]=e[m];im[(G+2)*HD:]=0
    return Image.fromarray(im,'RGBA')
def finf(i):   # 氷の下を泳ぐ：背びれだけ
    A=Parts(W,H)
    for k in range(6): u=-52+k*20;l=[10,18,28,24,16,9][k]+2*math.sin(i*1.6+k);shard(A,(CX+u,G+3),(CX+u-l*.7,G-l),6-abs(k-2.5)*.8,.95)
    for k in range(8): z=(CX-70+k*20+(i*5)%20,G-1);A.put(WHT,polys=[[add(z,(-5,3)),add(z,(-3,-3-k%3*2)),add(z,(2,-1)),add(z,(5,3))]],rad=1,drop=0)
    im=A.finish((.95,1.,1.05),lift=.42);im[(G+2)*HD:]=0;return Image.fromarray(im,'RGBA')
S=lambda i,n=6:math.sin(i/n*2*math.pi);K=lambda i,n=6:math.cos(i/n*2*math.pi)
idle=[Q(ch=(8+S(i)*2,-62-K(i)),nk=(26+S(i)*4,-104),hp=(58+S(i)*5,-112+K(i)*3),ha=14+S(i)*4,gl=.4+.15*K(i)) for i in range(6)]
b0=Q(ch=(-6,-66),nk=(-6,-112),hp=(22,-130),ha=2,jaw=.9,gl=.9);b1=Q(ch=(26,-50),nk=(66,-62),hp=(108,-42),ha=12,jaw=.15,gl=.5);bite=[Q(jaw=.5),b0,b0,b0,Q(ch=(16,-58),nk=(48,-84),hp=(88,-66),ha=20,jaw=1.2),b1,b1,dict(b1,jaw=.3),Q(ch=(14,-60),nk=(40,-92),hp=(76,-90))]
c0=Q(ch=(-10,-72),nk=(0,-118),hp=(32,-132),ha=-8,jaw=.8,h1=(40,-128),h2=(58,-118),gl=.9);c1=Q(ch=(22,-52),nk=(48,-84),hp=(82,-82),ha=24,jaw=1,h1=(84,0),h2=(98,-2));claw=[Q(h1=(44,-50),h2=(60,-50)),c0,c0,c0,dict(c0,ha=-12),c1,c1,dict(c1,jaw=.4),Q()]
howl=[Q(ch=(2,-66),nk=(6,-114),hp=(26,-142),ha=-50-i%2*4,jaw=1.1+.2*(i%2),gl=1.1,br=.8*(i>0)) for i in range(5)]
dive=[Q(ch=(4,-70),nk=(26,-116),hp=(60,-118),ha=30,jaw=.6),Q(ch=(22,-56),nk=(60,-74),hp=(92,-46),ha=60),Q(ch=(30,-40),nk=(66,-44),hp=(86,-8),ha=80,dy=20),Q(ch=(30,-34),nk=(60,-30),hp=(76,14),ha=86,dy=52),Q(ch=(30,-30),nk=(56,-20),hp=(70,24),ha=88,dy=92,crat=.6)]
up=dict(ch=(0,-74),nk=(2,-122),hp=(14,-150),ha=-62,jaw=1.4,gl=1.2,br=.6);erupt=[Q(**up,dy=120,h1=(50,0),h2=(60,0)),Q(**up,dy=50,h1=(44,-60),h2=(60,-50)),Q(**up,dy=0,h1=(50,-90),h2=(64,-86)),Q(**up,dy=-8,h1=(56,-80),h2=(72,-76)),Q(ch=(6,-66),nk=(18,-112),hp=(46,-124),ha=-10,jaw=1)]
tired=[Q(ch=(22,-42-i%2),nk=(56,-52),hp=(92,-20+i%2*2),ha=16,jaw=.7+.2*(i%2),h1=(50,0),h2=(66,-2),gl=.15) for i in range(4)]
hurt=[Q(ch=(-6,-60),nk=(2,-104),hp=(32,-122),ha=-26,jaw=1.2)]*2
death=[hurt[0],Q(**dict(up,jaw=1.6)),Q(ch=(14,-54),nk=(46,-78),hp=(82,-64),ha=30,jaw=1.2,gl=.6),Q(ch=(26,-30),nk=(62,-26),hp=(98,-12),ha=10,jaw=.8,dy=0,gl=.2,h1=(44,0)),Q(ch=(28,-24),nk=(62,-18),hp=(98,-10),ha=6,jaw=.7,gl=0,h1=(44,0))]
ANIMS=dict(idle=(6,1,idle),walk=(6,1,idle),bite=(10,0,bite),claw=(10,0,claw),howl=(8,1,howl),dive=(9,0,dive),swim=(9,1,[-1,-2,-3,-4]),erupt=(12,0,erupt),tired=(4,1,tired),hurt=(8,0,hurt),death=(6,0,death))
def one(p): return finf(-p) if isinstance(p,int) else fig(p)
def icicle():
    A=Parts(26,56);shard(A,(13,2),(13,54),7,1.05);shard(A,(7,2),(6,26),3.4,.85);shard(A,(19,2),(21,20),3,.9);return Image.fromarray(A.finish((.95,1.,1.05),lift=.4),'RGBA')
def save():
    icicle().save(os.path.join(HERE,'..','..','..','assets','sprites','icicle.png'))
    with Pool() as q: sheet(os.path.join(HERE,'..','..','..'),'under_ice_dragon',{n:(f,l,q.map(one,ps)) for n,(f,l,ps) in ANIMS.items()},8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],b0,b1,c0,c1,howl[1],dive[1],dive[3],-1,erupt[1],erupt[2],tired[0],death[2],death[4]]
        with Pool() as q: I=q.map(one,T)
        o=Image.new('RGB',(W*5,H*3),(38,40,52))
        for i,m in enumerate(I): m=preview(m,1);o.paste(m,(i%5*W,i//5*H),m)
        o.save(sys.argv[1])
    else: save()
