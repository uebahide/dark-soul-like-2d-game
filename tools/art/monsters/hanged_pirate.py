"""しばり首の海ぞく（w2_pirate）。つるされたまま首がのびた海ぞく。首に縄がまだ巻きついている。
動きは scripts/enemies/hanged_pirate.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=170,112,102,78
SKIN=(150,172,160);ROT=(66,88,92);COAT=(120,44,54);COATD=(44,18,34);SHIRT=(176,170,148);SHD=(86,84,84);GOLD=(206,164,86);LEA=(84,60,48);LEAD=(32,24,28);HAT=(48,44,58);HATD=(18,18,28);STEEL=(168,184,192);STEELD=(82,96,108);ROPE=(178,146,98);ROPED=(92,70,50);BLK=(7,8,14);EYE=(150,255,226);WHT=(236,255,248);WOOD=(118,78,52);FOG=(150,196,196);HAIR=(52,58,58);BONE=(206,200,176);BARN=(196,192,176)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=23,lean=8,nfx=-8,nfy=0,ffx=9,ffy=0,gx=13,gy=10,sa=-38,px=9,py=7,pa=50,nk=18,na=26,hd=34,jaw=.4,fl=0,rope=0.,fire=0,fog=0.,alpha=1.,gun=1)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(math.atan2(dy,dx))*L_,o[1]+math.sin(math.atan2(dy,dx))*L_)
def cutlass(A,g,an):
    b=lambda l,o:X(X(g,an,l),an-90,o)
    A.put(STEEL,polys=[[b(3,1.6),b(14,1.5),b(24,2.6),b(33,6.5),b(29,.6),b(22,-2.4),b(12,-2.8),b(3,-1.6)]],rad=1.4,shade=1.12,blot=.5,blotc=STEELD,grit=.14,drop=.45);A.tint((120,64,40),.55,[[P(b(10,-1.6),1),P(b(20,-1),1.3)]],blur=.7);A.tint(WHT,.75,[[P(b(5,.9),.3),P(b(18,1),.35),P(b(31,5),.25)]],blur=.1)
    A.put(GOLD,[[P(b(2.6,2.6),1.1),P(b(-1,3.6),1),P(b(-4,1.6),.9)],[P(b(2.6,2.8),1.2),P(b(2.6,-3),1.2)]],rad=1,shade=1.05,drop=.4)
def pistol(A,g,an,fire):
    b=lambda l,o:X(X(g,an,l),an-90,o)
    A.put(WOOD,[[P(b(-3,-3),1.7),P(b(0,0),1.7),P(b(7,1.4),1.5)]],rad=1.3,shade=.95,lines=.4,ang=an,drop=.4);A.put(STEELD,[[P(b(3,2.2),1.3),P(b(12,2.4),1.4),P(b(15,2.6),2.1)]],rad=1.2,shade=1.2,drop=.3);A.put(GOLD,[[P(b(1,3),1),P(b(-.6,4.6),.7)]],rad=.6,drop=0);A.put(BLK,[[P(b(16.4,2.7),1)]*2],rad=.4,drop=0)
    if fire:
        m=b(17,2.6);A.put((255,176,80),rad=.5,drop=0,shade=1.5,polys=[[X(m,an+100,2),X(m,an+30,7),X(m,an+10,12),X(m,an,20*fire),X(m,an-10,11),X(m,an-32,8),X(m,an-100,2)]]);A.put((255,250,220),polys=[[X(m,an+90,1.2),X(m,an,12*fire),X(m,an-90,1.2)]],rad=.5,shade=1.6,drop=0)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    S_=lambda t=(),sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=1.8,blot=.7,blotc=ROT,grit=.16),**k));C_=lambda t=(),polys=(),sh=1,**k:A.put(COAT,t,polys,shade=sh,**dict(dict(rad=2.2,blot=.6,blotc=COATD,grit=.14,lines=.2,ang=84,drop=.5),**k));L_=lambda t=(),polys=(),sh=1,**k:A.put(LEA,t,polys,shade=sh,**dict(dict(rad=1.7,blot=.5,blotc=LEAD,grit=.16,drop=.45),**k))
    def leg(fx,fy,far):
        sh=.55 if far else 1;f=(hip[0]+fx,min(G-2,G-2-fy));o=(hip[0]+(2 if far else -2),hip[1]);k,f=ik(o,f,12,12.4,-1)
        A.put(SHD,[[P(o,4),P(mid(o,k,.6),3.9),P(k,3)]],rad=2,shade=sh*.95,blot=.5,blotc=(44,46,56),lines=.3,ang=80,drop=.5)
        if far:   # 義足
            A.put(WOOD,[[P(k,2.4),P(mid(k,f,.4),1.7),P(f,1.3)]],rad=1.2,shade=sh*1.1,lines=.4,ang=85,drop=.4);A.put(STEELD,[[P(f,1.8)]*2],rad=1,shade=sh,drop=.2)
        else:
            L_([[P(mid(k,f,.05),3.6),P(mid(k,f,.5),2.9),P(f,2.4)],[P(add(f,(-1,0)),2.3),P(add(f,(4,.4)),2),P(add(f,(7,.7)),1.3)]],sh=sh);L_([[P(add(k,(-3,.4)),1.6),P(add(k,(3,.8)),1.6)]],sh=sh*1.2)
    s1,s2=T(5,23),T(-4,23.5);h2=T(p['px'],p['py']);h1=T(p['gx'],p['gy'])
    def arm(s,h,far):
        sh=.6 if far else 1;e,h=ik(s,h,11.5,11.5,1);C_([[P(s,4),P(mid(s,e,.6),3.5),P(e,3)]],sh=sh);S_([[P(mid(e,h,.5),1.7),P(h,1.5)]],sh);C_([[P(e,3.1),P(mid(e,h,.55),3.3)]],sh=sh*1.05);A.put(GOLD,[[P(X(mid(e,h,.55),math.degrees(math.atan2(h[1]-e[1],h[0]-e[0]))+90,3),.7),P(X(mid(e,h,.55),math.degrees(math.atan2(h[1]-e[1],h[0]-e[0]))-90,3),.7)]],rad=.6,shade=sh,drop=.2);S_([[P(h,2.2),P(add(h,(1,.4)),1.9)]],sh*1.05,rad=1.3);return h
    f=p['fl']
    # 上着のすそ（うしろ）
    C_(polys=[[T(-7,6),T(2,6),add(T(0,-12),(-f*.6,0)),add(T(-4,-17),(-f,0)),add(T(-7,-13),(-f*1.2,0)),add(T(-10,-19),(-f*1.5,0)),add(T(-12,-10),(-f*1.3,0))]],sh=.62)
    leg(p['ffx'],p['ffy'],True);hh=arm(s1,h2,True)
    if p['gun']: pistol(A,hh,p['pa'],p['fire'])
    leg(p['nfx'],p['nfy'],False)
    # 胴：はだけたシャツ、あばら、上着
    A.put(SHIRT,[[P(T(0,0),5),P(T(.4,9),5.2),P(T(1.4,18),6.6),P(T(1,23),5)]],rad=4.6,blot=.5,blotc=SHD,lines=.25,ang=82,drop=.5)
    S_(polys=[[T(2,23),T(7,20),T(6.6,12),T(4,8),T(2,14)]],sh=.95)
    for v in(11,13.6,16.2,18.8): A.tint(BLK,.75,[[P(T(3,v+.4),.4),P(T(7,v),.55)]],blur=.15)
    A.put(BLK,polys=[[T(3.4,12),T(6.6,13),T(6,9),T(3.6,8.6)]],rad=.6,drop=0);A.put(COAT,[[P(T(4.6,10.2),1.4),P(T(6.4,11.4),1)]],rad=.8,shade=1.3,drop=0)
    C_(polys=[[T(-7.4,24),T(1.6,25),T(3,17),T(2,8),T(3.4,0),add(T(3,-9),(-f*.3,0)),add(T(0,-13),(-f*.5,0)),add(T(-3,-9),(-f*.7,0)),add(T(-6,-15),(-f,0)),add(T(-9,-8),(-f*.9,0)),T(-8,6)]],rad=3)
    A.put(GOLD,[[P(T(2.2,24),.6),P(T(3.4,17),.6),P(T(2.4,8),.6),P(T(3.8,0),.6)]],rad=.6,shade=.9,drop=.2)
    for v in(20,15,10,5): A.put(GOLD,[[P(T(.6,v),.85)]*2],rad=.6,drop=.3)
    L_([[P(T(-8,4.4),1.8),P(T(6,3.6),1.8)]],sh=1.1);A.put(GOLD,[[P(T(3.4,3.8),1.9)]*2],rad=1,drop=.3);L_([[P(T(-7,20),1.2),P(T(5.6,6),1.2)]],sh=.95)
    for u,v,r in((-5,14,1.6),(-6.6,11,1.2),(-3,-4,1.4)): A.put(BARN,[[P(T(u,v),r)]*2],rad=1.2,blot=.5,blotc=SHD,drop=.4);A.put(BLK,[[P(add(T(u,v),(.1,-.2)),r*.35)]*2],rad=.3,drop=0)
    # のびた首と、しばり首の縄
    n0=T(1.6,24);d=-90+p['lean']+p['na'];k1=X(n0,d-26,p['nk']*.5);c=X(k1,d+p['na']*.7,p['nk']*.5+2)
    S_([[P(n0,2.9),P(k1,2.1),P(c,2.4)]],.92,lines=.4,ang=d,rad=1.5)
    for t in(.2,.5,.8): q=mid(k1,c,t);A.tint(ROT,.8,[[P(X(q,d+90,2),.35),P(X(q,d-90,2),.35)]],blur=.15)
    r=math.radians(p['hd']);R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r));j=p['jaw'];rp=p['rope']
    A.put(ROPE,[[P(X(k1,d+90,3.4),1.2),P(add(k1,(0,.6)),1.4),P(X(k1,d-90,3.2),1.2)],[P(X(k1,d+90,3.2),1.1),P(add(k1,(0,-1.6)),1.3),P(X(k1,d-90,3),1.1)]],rad=1,blot=.6,blotc=ROPED,lines=.6,ang=40,drop=.4)
    kn=X(k1,d-90,3.6);A.put(ROPE,[[P(kn,1.8),P(add(kn,(-2,-4)),1.7)]],rad=1.1,blot=.5,blotc=ROPED,lines=.7,ang=0,drop=.4);A.put(ROPE,[[P(*z)if 0 else z for z in[P(add(kn,(-2.4,-5)),1),P(add(kn,(-7-rp*3,-6+rp*2)),1),P(add(kn,(-11-rp*7,1+rp*2)),1),P(add(kn,(-12-rp*12,10-rp*3)),.9),P(add(kn,(-11-rp*17,17-rp*7)),.7)]]],rad=.9,blot=.5,blotc=ROPED,lines=.5,ang=50,drop=.3)
    # 頭
    A.put(HAIR,[[P(R(-3,-2),3),P(R(-6,3),2),P(R(-7,9),.8)],[P(R(-1.4,2),2),P(R(-3.4,8),1.2),P(R(-3,12),.4)]],rad=1.2,lines=.6,ang=80,shade=.9,drop=.3)
    S_([[P(R(-.6,-1),4.5),P(R(1.6,-.2),4.1)]],1.1,rad=3.3);S_([[P(R(-.4,3.2+j),1.5),P(R(2.2,4.8+j*2.6),1.5),P(R(4.6,4.2+j*3),1)]],.95,rad=1.2);A.put(BLK,polys=[[R(.4,1.8),R(5.2,1.6),R(4.8,3.2+j*2.8),R(1,3.4+j*2.2)]],rad=.6,drop=0)
    for x in(1.4,3,4.4): A.put(BONE,[[P(R(x,1.8),.45),P(R(x,2.8),.3)]],rad=.4,drop=0)
    A.put((150,74,96),[[P(R(3,3.4+j*2),1),P(R(5.4,5+j*3),1),P(R(6,8+j*3),.7)]],rad=.8,drop=.2)
    A.put(BLK,[[P(R(2.8,-1.4),1.5),P(R(4,-1.2),1)]],rad=.6,drop=0);A.tint(EYE,1,[[P(R(3.4,-1.4),.75)]*2],blur=.3);S_([[P(R(5.2,-.4),.9),P(R(6,1),.8)]],1.1,rad=.8);A.put(LEA,[[P(R(-3,-4),.6),P(R(1,-1.4),.6),P(R(0,3),.4)]],rad=.5,shade=.6,drop=0);A.put(BLK,[[P(R(.2,-1.6),1.3)]*2],rad=.7,drop=.2)
    A.put(HAT,polys=[[R(-8.4,-2.6),R(-9,-6.6),R(-5,-7.4),R(-3.4,-11),R(1.6,-11.6),R(4.6,-8),R(9.4,-7.8),R(8,-3.6),R(3,-4.6),R(-3,-4)]],rad=2,blot=.6,blotc=HATD,grit=.14,drop=.6);A.put(GOLD,[[P(R(-8.4,-3),.6),P(R(-3,-4.6),.6),P(R(3,-5.2),.6),P(R(8.2,-4.2),.6)]],rad=.6,shade=.9,drop=0);A.put(BONE,[[P(R(1,-8),1.4)]*2,[P(R(-1.6,-6.4),.5),P(R(3.6,-9.4),.5)],[P(R(-1.4,-9.2),.5),P(R(3.4,-6.4),.5)]],rad=.6,drop=0)
    cutlass(A,ik(s2,h1,11.5,11.5,1)[1],p['sa']);arm(s2,h1,False);C_([[P(add(s2,(-1,-.4)),4),P(add(s2,(1,1)),3.6)]],sh=1.1);A.put(GOLD,[[P(add(s2,(-4,1)),.8),P(add(s2,(3.4,2.6)),.8)]],rad=.7,drop=.2)
    im=A.finish((.96,1.02,1.04),lift=.43)
    if p['alpha']<1: im=im.copy();im[...,3]=(im[...,3]*p['alpha']).astype('uint8')
    im=Image.fromarray(im,'RGBA')
    if p['fog']:
        rs=np.random.RandomState(int(p['fog']*50));k=p['fog'];yy,xx=np.mgrid[0:H*HD,0:W*HD].astype('f')/HD;d=np.zeros((H*HD,W*HD),'f')
        for i in range(int(22*k)): u=rs.rand()*2-1;v=rs.rand();r=4+rs.rand()*7*k;d+=np.exp(-(((xx-(CX+p['x']+u*(10+12*k)*(1-.4*v)))/(r*1.7))**2+((yy-(G-4-v*44*min(1,1.35-k*.35)))/r)**2)*1.6)*.55
        lv=np.floor(np.clip(d,0,1)*4)/4;lv[(int(G)+1)*HD:]=0;g=np.zeros((H*HD,W*HD,4),'uint8');g[...,0]=176;g[...,1]=214;g[...,2]=214;g[...,3]=(lv*175).astype('uint8');im=Image.alpha_composite(im,Image.fromarray(g,'RGBA'))
    return im
idle=[Q(h=23-[0,.4,.8,.4][i],hd=34+[0,3,6,3][i],na=26+[0,2,4,2][i],rope=[0,.08,.15,.05][i],jaw=.35+.05*i) for i in range(4)];walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*10,nfy=max(0,math.sin(t))*4,ffx=1-math.cos(t)*9,ffy=max(0,-math.sin(t))*3,h=22.4+abs(math.sin(t)),lean=10+math.sin(t)*3,gx=12+math.sin(t)*3,na=26+math.sin(t)*9,hd=36+math.sin(t)*12,fl=2+math.sin(t),rope=.3))
a0=Q(lean=-10,h=21,gx=-10,gy=30,sa=-130,x=-2,nfx=-11,ffx=10,na=10,hd=6,jaw=.9);a1=Q(lean=26,h=18,gx=19,gy=8,sa=24,x=8,nfx=-17,ffx=15,na=34,hd=50,jaw=1,fl=5,rope=.8);b0=Q(lean=16,h=19,gx=-9,gy=5,sa=150,x=9,nfx=-14,ffx=13,na=30,hd=30,jaw=.7);b1=Q(lean=10,h=21,gx=17,gy=26,sa=-48,x=15,nfx=-13,ffx=13,na=-6,hd=-4,jaw=1.1,fl=4,rope=.9)
slash=[Q(gx=0,gy=22,sa=-90),a0,a0,a0,a1,a1,b0,b0,b1,b1,Q(x=12,gy=18)]
g0=Q(lean=2,px=19,py=22,pa=-4,na=30,hd=30,h=22,gx=4,gy=5,sa=60);g1=Q(lean=-12,px=17,py=29,pa=-30,na=6,hd=0,h=21,gx=2,gy=5,sa=70,fire=1,x=-2,jaw=1.1,rope=.5);shot=[Q(px=14,py=16,pa=10),g0,g0,g0,g0,g1,dict(g1,fire=.5),dict(g1,fire=0),Q(px=14,py=18,pa=0)]
rel=[Q(lean=16,px=9,py=12,pa=-66,gx=10,gy=16+[0,4,1,5][i],sa=100,na=44,hd=56,h=22,jaw=.5) for i in range(4)]
mist=[Q(fog=.5,alpha=.8,lean=-6),Q(fog=.9,alpha=.45,lean=-10,h=20),Q(fog=1,alpha=.0,h=17)];form=[Q(fog=1,alpha=.0,h=17),dict(a0,fog=.9,alpha=.45),dict(a0,fog=.4,alpha=.85)]
hurt=[Q(lean=-16,h=21,na=-50,hd=-50,jaw=1.2,x=-3,fl=-3,gx=14,gy=22,sa=-70,rope=-.4),Q(lean=-8,h=22,na=-24,hd=-22,jaw=.9,x=-2,rope=-.2)]
death=[dict(hurt[0]),Q(lean=20,h=14,nfx=-12,ffx=8,na=60,hd=80,jaw=1.2,gx=12,gy=6,sa=40),Q(lean=54,h=9,nfx=-16,ffx=2,na=50,hd=96,gx=14,gy=10,sa=50,x=-4,fog=.4,alpha=.85),Q(lean=80,h=5.5,nfx=-20,ffx=-12,na=24,hd=104,gx=12,gy=14,sa=4,px=10,py=16,pa=0,x=-8,fog=.7,alpha=.6),Q(lean=84,h=5,nfx=-20,ffx=-12,na=20,hd=106,gx=12,gy=14,sa=4,px=10,py=16,pa=0,x=-8,fog=.8,alpha=.35)]
ANIMS=dict(idle=(4,1,idle),walk=(9,1,walk),slash=(12,0,slash),shot=(10,0,shot),reload=(6,1,rel),mist=(10,0,mist),form=(9,0,form),hurt=(8,0,hurt),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'hanged_pirate',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],a0,a1,b0,b1,g0,g1,rel[1],mist[1],hurt[0],death[3]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
