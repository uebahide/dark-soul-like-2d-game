"""人のみ陸ざめ（w2_shark）。胸びれが人の腕になった さめ。のみこまれた水夫が、まだ のどの奥から外を見ている。
動きは scripts/enemies/land_shark.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=184,130,112,90
BK=(84,104,124);BKD=(38,48,72);BL=(196,196,186);BLD=(120,116,124);GUM=(150,56,66);GUMD=(64,18,34);TOOTH=(236,230,206);SK=(196,164,146);SKD=(116,76,82);BLK=(7,7,13);EYE=(250,236,180);SCAR=(140,70,76);BARN=(196,192,176);SAND=(170,150,118);SANDD=(98,82,72);WHT=(255,250,236);HAIR=(48,40,42)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,y=24,an=0,bend=0,jaw=.35,tail=0,h1=(9,0),h2=(3,0),man=.5,clip=0,sand=0.,lock=1,eye=1.,hands=1)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(math.atan2(dy,dx))*L_,o[1]+math.sin(math.atan2(dy,dx))*L_)
def fig(p):
    A=Parts(W,H);c=(CX+p['x'],G-p['y']);a=math.radians(p['an']);b=p['bend'];tl=p['tail']
    def T(u,v):
        v=v-b*(u/40)**2+(tl*((-u-20)/30)**2 if u<-20 else 0);return (c[0]+u*math.cos(a)+v*math.sin(a),c[1]-v*math.cos(a)+u*math.sin(a))
    B=lambda t=(),polys=(),sh=1,**k:A.put(BK,t,polys,shade=sh,**dict(dict(rad=4,blot=.55,blotc=BKD,grit=.22,drop=.5),**k));S_=lambda t=(),polys=(),sh=1,**k:A.put(SK,t,polys,shade=sh,**dict(dict(rad=1.8,blot=.6,blotc=SKD,grit=.12,drop=.5),**k))
    j=p['jaw'];pv=T(22,-2);
    def arm(u,h,far):    # 人の腕のひれ
        if not p['hands']: return
        sh=.55 if far else 1;o=T(u,-6);q=(c[0]+h[0]+u,min(G-1.5,G-1.5-h[1]));e,q=ik(o,q,14,15,1);S_([[P(o,4.2),P(mid(o,e,.5),3.4),P(e,2.5)]],sh=sh);S_([[P(e,2.6),P(mid(e,q,.35),2.8),P(q,1.7)]],sh=sh)
        for i in range(4): S_([[P(add(q,(-1+i*.4,0)),1.1),P(add(q,(2+i*1.4,-1.2+i*.5)),.9),P(add(q,(4+i*1.5,.9)),.5)]],sh=sh*(.9+.06*i),rad=.8,drop=.2)
        for z in(.2,.6): A.tint(SCAR,.6,[[P(mid(o,e,z),1),P(add(mid(o,e,z),(2,1)),.6)]],blur=.4)
        A.put(BK,[[P(add(o,(-2,-1)),4.4),P(mid(o,e,.35),3)]],rad=2.4,shade=sh*.95,blot=.5,blotc=BKD,drop=.4)
    arm(10,p['h2'],True)
    # 尾
    B([[P(T(-34,0),5),P(T(-46,.5),3.4)]]);B(polys=[[T(-43,2),T(-50,9),T(-57,20),T(-52,20),T(-46,11),T(-44,4),T(-47,-3),T(-53,-11),T(-49,-11),T(-42,-3)]],rad=1.6)
    # 口の中（のどの奥に水夫の顔）
    up=j*15;dn=-j*30;U=lambda u,v:(lambda r:(pv[0]+u*math.cos(r)+v*math.sin(r),pv[1]-v*math.cos(r)+u*math.sin(r)))(a-math.radians(up));L=lambda u,v:(lambda r:(pv[0]+u*math.cos(r)+v*math.sin(r),pv[1]-v*math.cos(r)+u*math.sin(r)))(a-math.radians(dn))
    if j>.1:
        A.put(GUM,polys=[[T(12,6),U(8,4),U(26,1),L(24,-1),L(6,-6),T(12,-8)]],rad=2,shade=.62,blot=.5,blotc=GUMD,drop=0);A.put(BLK,polys=[[T(14,4),U(9,3),mid(U(17,1),L(16,-1),.5),L(9,-3),T(14,-6)]],rad=1,drop=0)
        if p['man']>0 and j>.4:
            m=mid(U(8,1),L(8,-1),.5);m=add(m,(math.cos(a)*(p['man']*4+7),math.sin(a)*(p['man']*4+7)));R=lambda x,y:(m[0]+x*math.cos(a)-y*math.sin(a),m[1]+x*math.sin(a)+y*math.cos(a));A.put(HAIR,[[P(R(-1,-2),4)]*2],rad=2,shade=.8,drop=0);S_([[P(R(0,-.4),3.6),P(R(.8,1.8),2.7)]],sh=.95,rad=2.4,drop=.3)
            for x in(-.6,2): A.put(BLK,[[P(R(x,-1),.95)]*2],rad=.5,drop=0);A.tint(WHT,.9,[[P(R(x+.1,-1),.35)]*2],blur=.1)
            A.put(BLK,[[P(R(1,2.1),.9),P(R(1,3.4),.8)]],rad=.5,drop=0);S_([[P(R(2,5),1.2),P(R(6,4.4),1.1),P(R(9,2.6),.8)]],sh=.9,rad=.8,drop=.3)
    # 下あご
    A.put(BL,polys=[[L(-6,-2),L(6,-1.6),L(18,-1),L(25,.2),L(23,-3.4),L(14,-6.4),L(2,-8.4),L(-7,-8)]],rad=2.6,blot=.5,blotc=BLD,grit=.12,drop=.4);A.put(GUM,[[P(L(4,-1.2),1.2),P(L(16,-.8),1.1),P(L(24,.4),.8)]],rad=.8,shade=.9,drop=0)
    for i in range(7): z=L(5+i*3,-.6);A.put(TOOTH,polys=[[L(4+i*3,-1),L(5.4+i*3,3.6-(i%2)*1.1),L(6.4+i*3,-1)]],rad=.6,shade=1.1,drop=.15)
    # 胴
    B([[P(T(-40,0),4),P(T(-26,.4),8),P(T(-8,1),12),P(T(8,1.4),12.4),P(T(20,2),10)]],rad=7);A.put(BL,polys=[[T(-34,-3.4),T(-16,-5.4),T(2,-5),T(18,-4.4),T(22,-7.6),T(10,-10.8),T(-6,-11),T(-22,-7.6)]],rad=3,blot=.5,blotc=BLD,grit=.12,drop=0)
    # 上あごと鼻先
    B(polys=[[U(-8,10),U(6,10.6),U(18,8.4),U(29,5),U(33,2.4),U(29,.8),U(14,.6),U(2,0),U(-8,-3)]],rad=4.6,drop=.3);A.put(BL,polys=[[U(-2,.8),U(14,1.8),U(28,2.2),U(29,.6),U(14,-.2),U(0,-1.4)]],rad=1.2,blot=.5,blotc=BLD,drop=0);A.put(GUM,[[P(U(3,-.6),1.1),P(U(16,0),1.1),P(U(28,.8),.8)]],rad=.8,shade=.95,drop=0)
    for i in range(8): A.put(TOOTH,polys=[[U(4+i*3,0),U(5.4+i*3,-5+(i%2)*1.3),U(6.6+i*3,0)]],rad=.6,shade=1.12,drop=.15)
    # えら、目、傷、ふじつぼ
    for u in(4,8,12): A.tint(BLK,.9,[[P(T(u,6.6),.5),P(T(u-1.8,1),.8),P(T(u-.8,-4),.4)]],blur=.15)
    e=U(8,5.4);A.put(BLK,[[P(e,2.3)]*2],rad=1,drop=.3);A.tint(EYE,p['eye'],[[P(e,1.3)]*2],blur=.35);A.put(BLK,[[P(add(e,(.3,0)),.5)]*2],rad=.3,drop=0);A.tint(SCAR,.85,[[P(U(3,9),.5),P(U(9,3),.8),P(U(13,1.6),.4)]],blur=.3);A.tint(BLK,.7,[[P(U(28,3.6),.6),P(U(26,3),.5)]],blur=.1)
    for u,v,l in((-20,5,9),(-10,9,8),(-27,2,6)): A.tint(SCAR,.8,[[P(T(u,v),.5),P(T(u+3,v-l*.5),.8),P(T(u+5,v-l),.4)]],blur=.25)
    for u,v,r in((-14,8,1.8),(-17,6,1.3),(-3,10,1.4)): A.put(BARN,[[P(T(u,v),r)]*2],rad=1.3,blot=.5,blotc=BLD,drop=.4);A.put(BLK,[[P(T(u,v+.2),r*.35)]*2],rad=.3,drop=0)
    # 背びれ：折れたサーベルがささっている
    B(polys=[[T(-16,10.6),T(-14,19),T(-18,31),T(-9,27),T(0,17),T(7,12)]],rad=1.8,drop=.4);A.tint(BLK,.8,polys=[[T(-13.6,20),T(-10,20.6),T(-13.4,18)]],blur=.1);A.put((168,176,182),[[P(T(-4,12),1.1),P(T(-9,24),.9),P(T(-12,31),.8)]],rad=.8,shade=1.1,drop=.3);A.put((190,150,80),[[P(T(-14.4,29),.9),P(T(-10,33),.9)],[P(T(-12,31),1),P(T(-14,36),1)]],rad=.7,drop=.2);B(polys=[[T(-30,6),T(-34,13),T(-26,8)]],rad=1)
    arm(14,p['h1'],False)
    im=A.finish((.98,1.,1.04),lift=.42)
    if p['clip']: im=im.copy();im[(int(G))*HD:]=0
    im=Image.fromarray(im,'RGBA')
    if p['sand']:
        F=Parts(W,H);rs=np.random.RandomState(int(p['sand']*31)+1);k=p['sand'];u0=CX+p['x']+p.get('su',0)
        for i in range(int(12+20*k)): u=(rs.rand()*2-1);q=(u0+u*(16+14*k),G-1-rs.rand()*9*k*(1.1-abs(u)));F.put(SAND,[[P(q,1.1+rs.rand()*1.7),P(add(q,(2*u,1.6)),1+rs.rand())]],rad=1.2,blot=.5,blotc=SANDD,grit=.4,drop=0)
        im=Image.alpha_composite(im,Image.fromarray(F.finish((1,1,1),lift=.42),'RGBA'))
    return im
idle=[Q(y=24+[0,.6,1.2,.6][i],jaw=[.3,.4,.5,.4][i],tail=[0,3,5,2][i]) for i in range(4)];walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(an=math.sin(t)*5,y=23+abs(math.sin(t))*2,h1=(8+math.cos(t)*11,max(0,math.sin(t))*7),h2=(6-math.cos(t)*11,max(0,-math.sin(t))*7),tail=math.sin(t+1)*8,jaw=.4))
U_=lambda **k:Q(**{**dict(clip=1,sand=.5,hands=0),**k});swim=[U_(y=-10,an=[0,-2,0,2][i],tail=[-4,0,4,0][i],sand=.45+.1*(i%2)) for i in range(4)];dive=[Q(an=16,y=16,jaw=.2,h1=(20,0),sand=.3),Q(an=26,y=4,tail=6,clip=1,sand=1,hands=0),U_(y=-6,an=14,sand=1),U_(y=-10,sand=.7)]
warn=[U_(y=-7,an=-10,sand=1,tail=3),U_(y=-6,an=-12,sand=1.2,tail=-3)];leap=[Q(an=-38,y=20,bend=3,jaw=1.2,man=1,h1=(2,22),h2=(-4,20)),Q(an=-16,y=20,bend=5,jaw=1.3,man=1.2,h1=(4,8),h2=(-3,8)),Q(an=10,y=20,bend=5,jaw=1.3,man=1.2,h1=(5,3),h2=(-2,3)),Q(an=34,y=20,bend=3,jaw=1,man=1,h1=(2,2),h2=(-5,1))]
flop=[Q(an=[4,-6,3,-3][i],y=[13,15,13,14][i],bend=[-2,5,-1,4][i],tail=[10,-4,8,-2][i],jaw=[.6,1,.7,.9][i],man=.8,h1=([8,-4,9,2][i],[0,9,0,5][i]),h2=([-6,6,-4,3][i],[6,0,7,0][i])) for i in range(4)]
b0=Q(an=-14,y=26,x=-6,jaw=1.2,man=.9,h1=(12,0),h2=(4,0),bend=3);b1=Q(an=8,y=21,x=12,jaw=.08,h1=(2,0),h2=(-6,0),bend=-2,tail=8);bite=[Q(jaw=.7,x=-2),b0,b0,b0,b1,b1,dict(b1,jaw=.3,x=8),Q(x=4)]
hurt=[Q(an=-16,y=26,x=-5,jaw=1.1,bend=4,tail=-6,h1=(26,12)),Q(an=-8,y=25,x=-3,jaw=.8,bend=2)]
death=[dict(hurt[0]),Q(an=-2,y=17,jaw=1.2,tail=8,man=1,h1=(6,4)),Q(an=4,y=11,jaw=.9,man=1,bend=-1,h1=(4,0),h2=(-4,0),eye=.5),Q(an=3,y=10.6,jaw=1,man=1.6,bend=-1,tail=-3,h1=(4,0),h2=(-4,0),eye=.15),Q(an=3,y=10.4,jaw=1.05,man=2.2,bend=-1,tail=-4,h1=(4,0),h2=(-4,0),eye=0)]
ANIMS=dict(idle=(4,1,idle),walk=(10,1,walk),swim=(7,1,swim),dive=(9,0,dive),warn=(12,1,warn),leap=(6,0,leap),flop=(9,1,flop),bite=(11,0,bite),hurt=(8,0,hurt),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'land_shark',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],swim[0],dive[1],warn[0],leap[0],leap[1],leap[3],flop[1],b0,b1,death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
