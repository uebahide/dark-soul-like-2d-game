"""霧の子ら（w3_mist 霧の精霊）。森で いなくなった子どもたちが、霧になって くっついたもの。顔がいくつもうかび、細長い手がのびる。
本物だけ、胸に 赤い火の芯（しん）がある（fake は にせもの）。動きは scripts/enemies/mist_children.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=164,128,78,58;G=CY
FG=(190,204,214);FGD=(92,108,138);FGL=(236,242,246);BLK=(14,16,30);SK=(222,228,228);SKD=(110,120,146);CO=(255,96,60);CO2=(255,226,150);DK=(120,136,166)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# arms=[(肩,ひじ,手)…] core=芯 op=口 sp=ちらばり
D=dict(t=0.,arms=(((16,-2),(34,4),(44,18)),((-14,0),(-28,14),(-30,30)),((8,12),(22,26),(26,40))),core=1,op=.4,sp=0.,sq=1.,dx=0,big=1.)
def Q(**k): d=dict(D);d.update(k);return d
def face(A,o,s,op,sh=1,look=1):
    A.put(SK,[[P(o,6.2*s),P(add(o,(1.4*s,4*s)),4.8*s)]],rad=4*s,shade=sh,blot=.35,blotc=SKD,drop=.35)
    for x in(-1.4,3.8): A.put(BLK,[[P(add(o,(x*s,-.4*s)),1.9*s),P(add(o,(x*s,1.2*s)),1.5*s)]],rad=.6,drop=0);A.tint(DK,.8,[[P(add(o,(x*s,3*s)),.7*s),P(add(o,(x*s,7*s)),.4*s)]],blur=.4)
    A.put(BLK,[[P(add(o,(1.6*s,5*s)),(1+.6*op)*s),P(add(o,(1.6*s,(6+3.4*op)*s)),(1+.9*op)*s)]],rad=.6,drop=0)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX+p['dx'],CY);sp=p['sp'];b=p['big'];rs=np.random.RandomState(4)
    def puff(x,y,r,c,sh): 
        k=1+sp*1.5;q=(o[0]+x*k+1.6*math.sin(t+x),o[1]+(y*k+1.4*math.cos(t+y))*p['sq']);r*=(1-.55*sp)*b
        if r>1: A.put(c,[[P(q,r)]*2],rad=r*.8,shade=sh,blot=.3,blotc=FGD,grit=.08,drop=.18)
    # 流れる もやの ひも（まとめて1つの形にする）
    def veil(L,c,sh,rad,seed):
        T=[]
        for i,(x0,y0,x1,y1,r) in enumerate(L):
            k=1+sp*1.6;f=lambda u:(o[0]+(x0+(x1-x0)*u)*k*b+(3+5*u)*math.sin(t+u*4+i*1.3)*(.4+u),o[1]+(y0+(y1-y0)*u)*(1+sp*.5)*b*p['sq'],max(.5,r*b*(1-.7*sp)*(1-u*u*.93)*(.75+.5*math.sin(min(1,u*2.4)*1.6))))
            T.append([f(z/7) for z in range(8)])
        A.put(c,T,rad=rad,shade=sh,blot=.5,blotc=FGD,grit=.05,lines=.55,ang=86,drop=.3 if seed else .5)
    veil([(-6,-26,-34,34,10),(8,-28,30,36,10),(0,-30,-10,62,14),(6,-24,14,56,13),(-14,-14,-26,54,9),(16,-14,26,50,9)],FG,.62,9,0)
    def arm(L,sh):
        s,e,h=[(o[0]+x*(1+sp),o[1]+y*(1+sp)) for x,y in L];A.put(SK,[[P(s,3.6),P(e,2.4),P(h,1.8)]],rad=1.8,shade=sh,blot=.4,blotc=SKD,drop=.35);d=math.degrees(math.atan2(h[1]-e[1],h[0]-e[0]))
        for z in(-34,-12,10,32): m=X(h,d+z,6);A.put(SK,[[P(h,1.4),P(m,1),P(X(m,d+z*.4+12,5),.45)]],rad=.8,shade=sh,blot=.3,blotc=SKD,drop=.3)
    if sp<.8: arm(p['arms'][1],.68)
    veil([(-8,-24,-20,40,10),(10,-24,18,42,11),(0,-26,2,52,13)],FG,.86,8,1)
    f=1+sp*1.4
    face(A,(o[0]-17*f,o[1]+10*f+w),.86,p["op"],.86);face(A,(o[0]+17*f,o[1]+15*f-w),.8,p["op"],.86);face(A,(o[0]-13*f,o[1]-14*f-w),.92,p["op"],.9)
    veil([(-4,-24,-12,16,4),(12,-22,22,14,4),(2,-24,14,-2,3.4)],FGL,.92,3,1)
    face(A,(o[0]+4*f,o[1]-10*f+.6*w),1.25*(1-.3*sp),p['op'],1.05)
    if p['core']:
        c0=(o[0]+3,o[1]+17);k=p['core'];A.tint(CO,.55,[[P(c0,10*k)]*2],blur=4);A.put(BLK,[[P(c0,5*k)]*2],rad=1,drop=0);A.put(CO,[[P(add(c0,(0,1)),3.8*k),P(add(c0,(w,-5*k)),1)]],rad=2,shade=1.4,drop=0);A.put(CO2,[[P(add(c0,(0,1.4)),1.8*k)]*2],rad=1,shade=1.4,drop=0)
        for z in(-9,-4,1,6,11): q=(c0[0]+z*.8-1,c0[1]+9-abs(z)*.3);A.put(SK,[[P(q,1.1),P((c0[0]+z*.45,c0[1]+3),.5)]],rad=.6,drop=.2)
    veil([(-12,16,-16,48,4),(14,20,20,46,3.6)],FGL,.8,3,1)
    if sp<.8: arm(p['arms'][2],.88);arm(p['arms'][0],1.)
    im=A.finish((.98,1.,1.06),lift=.42).copy()
    # 下のほうと ちらばったときは、すけて消えていく
    r=np.random.RandomState(6).rand(H*HD,W*HD);y=np.arange(H*HD)[:,None]/HD;e=np.clip((y-(CY+26))/42.,0,1)*.75+min(.8,sp*.62);im[(r<e)&(im[...,3]>0)]=0
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin
def ar(k): return (((16,-2),(32+2*S(k),6),(40+3*S(k),20+3*S(k+1))),((-14,0),(-28,12+2*S(k+2)),(-32,28+3*S(k+2))),((8,12),(20,26),(24+3*S(k+4),38)))
idle=[Q(t=c(i,4),arms=ar(c(i,4))) for i in range(4)];fake=[Q(t=c(i,4)+1,arms=ar(c(i,4)),core=0,op=.7) for i in range(4)]
OP=(((16,-8),(38,-24),(60,-20)),((-14,-8),(-36,-22),(-56,-16)),((10,12),(30,20),(44,10)))
clap=[Q(arms=OP,op=.9,t=1),Q(arms=(((16,-10),(40,-32),(66,-32)),((-14,-10),(-38,-30),(-62,-28)),((10,12),(34,18),(54,4))),op=1.3,t=2,big=1.04),Q(arms=(((16,2),(42,8),(56,26)),((-12,8),(10,34),(46,32)),((10,14),(34,22),(56,34))),op=.6,t=3,dx=4)]
dash=[Q(arms=(((16,-4),(42,-6),(66,0)),((-10,8),(14,22),(44,24)),((10,10),(38,10),(62,12))),op=1.3,t=i*2.,sq=.86,dx=2) for i in range(2)];dashf=[dict(q,core=0) for q in dash]
scat=[Q(sp=.3,t=1,core=.8),Q(sp=.75,t=2,core=0),Q(sp=1.15,t=3,core=0)];core=[Q(big=.62,core=1.7+.2*(i%2),op=1.1,t=i*2.,arms=(((8,-4),(20,6),(12,16)),((-8,-2),(-20,8),(-10,18)),((6,10),(18,20),(8,24)))) for i in range(2)]
hurt=[Q(op=1.4,t=2,core=1.4,big=.86,arms=OP)];death=[Q(op=1.5,t=1,core=1.8,big=.8,arms=OP),Q(sp=.4,t=2,core=1.2),Q(sp=.8,t=3,core=.6),Q(sp=1.2,t=4,core=0,big=.7)]
ANIMS=dict(idle=(5,1,idle),fake=(5,1,fake),clap=(6,0,clap),dash=(9,1,dash),dashf=(9,1,dashf),scatter=(11,0,scat),core=(7,1,core),hurt=(6,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'mist_children',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],fake[1],clap[1],clap[2],dash[0],scat[0],scat[2],core[0],death[2]]
        o=Image.new('RGB',(W*3*3,H*3*3),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%3*W*3,i//3*H*3),m)
        o.save(sys.argv[1])
    else: save()
