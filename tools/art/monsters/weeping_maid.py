"""泣く侍女（ghost）。王といっしょに、生きたまま埋められた侍女の霊。見られている間は 顔をかくして泣いている。背中を向けると、顔を上げて飛びかかる。
動きは scripts/enemies/ghost.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=150,132,68,62
ROBE=(150,162,186);ROBED=(52,58,92);SASH=(120,52,72);HAIR=(26,24,40);SKIN=(172,188,204);SKIND=(70,84,120);BLK=(4,4,10);TOOTH=(226,226,214);CY_=(140,232,255);FR=(214,232,242);GOLD=(176,150,96)
X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);P=lambda q,r:(q[0],q[1],r);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,y=0,lean=8,hd=22,n1=(7,-20),n2=(10,-19),face=0,jaw=0,fl=0,t=0,tail=1,hair=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);t=math.atan2(dy,dx);an=t+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(t)*L_,o[1]+math.sin(t)*L_)
def fig(p):
    A=Parts(W,H);o=(CX+p['x'],CY+p['y']);a=math.radians(p['lean']);T=lambda u,v:(o[0]-v*math.sin(a)+u*math.cos(a),o[1]+v*math.cos(a)+u*math.sin(a));t=p['t'];fl=p['fl']     # v は下が＋
    R_=lambda t_=(),polys=(),sh=1,**k:A.put(ROBE,t_,polys,shade=sh,**dict(dict(rad=4,lines=.22,ang=88+p['lean'],blot=.5,blotc=ROBED),**k))
    s1,s2=T(4,-13),T(-4,-13);f=[(1.6*math.sin(t+i*1.3)-fl*(i*.12+.3)) for i in range(8)]
    def arm(s,h,far):
        sh=.6 if far else 1.02;h=add(o,h);e,h=ik(s,h,15,15,1);an=math.degrees(math.atan2(h[1]-e[1],h[0]-e[0]))
        A.put(SKIN,[[P(e,1.5),P(mid(e,h,.5),1.5),P(h,1.2)]],rad=1.3,shade=sh,blot=.6,blotc=SKIND);R_([[P(s,3.6),P(e,3.4)]],polys=[[add(e,(-1,-3.4)),mid(e,h,.45,0),add(mid(e,h,.3),(0,8+fl*.2)),add(e,(-3-fl*.3,13)),add(e,(-4,3))]],sh=sh,rad=2.4)
        for j in range(4): q=an+(j-1.5)*13;b=X(h,q,3.6);c=X(b,q+(18 if p['face'] else 42),3.4+(3 if p['face'] else 0));A.put(SKIN,[[P(h,1.1),P(b,.75),P(c,.45)]],rad=.8,shade=sh*1.05,blot=.5,blotc=SKIND)
    # 長い髪（後ろ）
    hd=math.radians(p['hd']);n=T(3,-19);c=add(n,(3+math.sin(hd)*2,-5));R=lambda x,y:(c[0]+1.22*(x*math.cos(hd)-y*math.sin(hd)),c[1]-1+1.22*(x*math.sin(hd)+y*math.cos(hd)));hw=p['hair']
    A.put(HAIR,polys=[[R(-5,-5),R(-8,2),add(R(-9,12),(-hw*.5,0)),add(R(-12,26),(-hw+f[1],-hw*.3)),add(R(-6,22),(-hw+f[2],0)),add(R(-5,33),(-hw*1.3+f[3],-hw*.4)),add(R(-1,20),(-hw*.6,0)),R(2,4)]],rad=3,lines=.5,ang=84,shade=1.3)
    arm(s1,p['n2'],True)
    # 衣：すそは やぶれて、うすく消える
    k=p['tail'];R_(polys=[[T(-6,-15),T(6,-15),T(8,-2),T(11,12),add(T(13,28*k),(f[0],0)),add(T(9,40*k),(f[1]*1.6,0)),add(T(6,30*k),(f[2],0)),add(T(2,50*k),(f[3]*2.4,0)),add(T(-2,34*k),(f[4]*1.4,0)),add(T(-7,46*k),(f[5]*2.4,0)),add(T(-10,28*k),(f[6]*1.4,0)),add(T(-15,36*k),(f[7]*2.2,0)),T(-11,10),T(-7,-2)]],rad=7)
    for u,v in((-5,30),(1,36),(7,26),(-10,24)): A.tint(ROBED,.75,[[P(T(u*.5,4),.5),P(add(T(u,v*k),(f[2],0)),.9)]],blur=.4)
    A.put(SASH,polys=[[T(-7,-3),T(8,-3.6),T(9,2),T(-8,3)]],rad=2,lines=.2,ang=0,blot=.5,blotc=BLK);A.put(SASH,polys=[[T(4,1),T(9,1),add(T(12,20),(f[1],0)),add(T(8,17),(f[1],0)),add(T(5,22),(f[2],0))]],rad=1.4,lines=.2,ang=85,blot=.5,blotc=BLK);A.put(GOLD,[[P(T(6,0),1.8)]*2],rad=1.2)
    for u,v,l in((9,38,6),(2,48,5),(-7,44,6),(-15,34,5)): z=add(T(u,v*k),(f[2]*1.6,0));A.put(FR,polys=[[add(z,(-1.2,-4)),add(z,(0,l)),add(z,(1.2,-4))]],rad=.7,drop=0)
    # くびの なわの あと、頭
    A.put(SKIN,[[P(T(1,-15),2.4),P(R(-1,3),2.2)]],rad=1.6,shade=.8,blot=.6,blotc=SKIND);A.tint((110,40,60),.8,[[P(T(-1,-16.6),.6),P(T(4,-16.8),.6)]],blur=.15)
    j=p['jaw'];A.put(SKIN,[[P(R(0,-1),6.2),P(R(1.4,1),5.6)],[P(R(1,4),2.6),P(R(2.6,6+j*4),1.9)]],polys=[[R(-2,2),R(5,2),R(4.6,6+j*5),R(.6,7+j*5)]],rad=3.4,blot=.5,blotc=SKIND,shade=1.1)
    if p['face']:   # うつろな穴の目と、耳まで さけた口
        A.put(BLK,[[P(R(1,-2),2.3),P(R(1.4,.6),1.7)],[P(R(4.8,-2),1.8),P(R(4.8,.4),1.3)]],rad=.6,drop=0);A.tint(BLK,.75,[[P(R(1.2,0),.8),P(R(.6,7+j*3),.4)],[P(R(4.8,0),.7),P(R(4.6,6+j*3),.3)]],blur=.25)
        for q in(R(1.2,-1.4),R(4.8,-1.4)): A.tint(CY_,1,[[P(q,.8)]*2],blur=.2)
        A.put(BLK,polys=[[R(-1.6,2.6),R(2,3),R(5.8,2.4),R(5.2,6+j*4),R(3,8+j*5),R(.4,7+j*4)]],rad=.8,drop=0)
        for x in(0,1.6,3.2,4.8): A.put(TOOTH,polys=[[R(x-.7,2.8),R(x+.7,2.8),R(x,5.4+j)]],rad=.4,drop=0);A.put(TOOTH,polys=[[R(x*.8+.2,7+j*4),R(x*.8+1.4,7+j*4),R(x*.8+.9,5+j*3)]],rad=.4,drop=0)
    # 前髪と、かんざし
    A.put(HAIR,[[P(R(-3,-4),4.4),P(R(1,-6),3.4)]],polys=[[R(-6,-3),R(-3,-7.4),R(2,-7.4),R(5.6,-4),R(3,-3.6),R(0,-2.4),R(-2,3),add(R(-3,14),(f[3],0)),R(-6,8)]],rad=2,lines=.4,ang=80,shade=1.35)
    for x,l in((3.6,9),(5.4,5)): A.put(HAIR,[[P(R(x-1,-5),.9),P(add(R(x+.6,l),(f[2]*.4-hw*.2,0)),.3)]],rad=.6,shade=1.3,drop=.2)
    A.put(GOLD,[[P(R(-7,-9),.6),P(R(-1,-5),.7)]],rad=.6);A.put((200,80,100),[[P(R(-7,-9),1.6)]*2],rad=1.2);A.tint(CY_,.5,[[P(R(-8,-9),.5)]*2],blur=.2)
    arm(s2,p['n1'],False)
    if not p['face']:   # 指の間からこぼれる 光る涙
        for i in range(3): z=add(o,(p['n1'][0]+1+i*1.6,p['n1'][1]+5+((t*3+i*5)%14)));A.tint(CY_,1,[[P(z,.6),P(add(z,(0,2)),.4)]],blur=.1);A.put(CY_,[[P(z,.7)]*2],rad=.6,drop=0)
    im=A.finish((.95,1.,1.08),lift=.42);im=im.copy()
    # すその方ほど、点々に消えていく
    y0=int(CY+p['y']+18*k)
    for y in range(max(0,y0)*HD,H*HD):
        q=(y/HD-y0)/(40*k)
        for x in range(W*HD):
            if im[y,x,3] and ((x*x*7+y*31+x*y*3+int(t*3))%10)/10<q*.8: im[y,x,3]=0
    return Image.fromarray(im,'RGBA')
weep=[Q(t=i*1.05,y=[0,.6,1.2,.6,0,.4][i],hd=22+i%2*4,n1=(7,-19+i%2),n2=(11,-19+i%2)) for i in range(6)]
creep=[Q(t=i*1.05,lean=16,hd=4,fl=5,hair=5,face=1,jaw=.2,n1=(14+math.sin(i)*2,-4),n2=(20-math.sin(i)*2,-8),y=math.sin(i*1.05)) for i in range(6)]
w=Q(lean=-14,hd=-12,face=1,jaw=.7,n1=(-10,-30),n2=(2,-36),fl=-2,x=-4,hair=-2);z=Q(lean=48,hd=-20,face=1,jaw=1.3,n1=(30,2),n2=(34,-8),fl=12,x=6,hair=14,y=2)
lunge=[Q(lean=4,hd=0,face=1,jaw=.4,n1=(4,-14),n2=(12,-18)),dict(w,t=1),dict(w,t=2),dict(w,t=3,y=-1),dict(z,t=1),dict(z,t=2),dict(z,t=3),Q(lean=20,face=1,hd=0,fl=4,n1=(16,-2),n2=(20,-6))]
shame=[Q(t=i,lean=-10,hd=34,x=-3,y=2,hair=-3,n1=(4,-17),n2=(8,-16)) for i in range(4)]
hurt=[Q(lean=-22,hd=-24,face=1,jaw=1.2,n1=(8,2),n2=(12,-2),fl=-6,hair=-6)]*2
death=[hurt[0],Q(lean=-6,hd=-40,face=1,jaw=1.6,n1=(-12,-30),n2=(14,-34),t=1),Q(lean=0,hd=-44,face=1,jaw=1.7,n1=(-14,-26),n2=(16,-30),tail=.7,y=8,t=2),Q(lean=20,hd=40,tail=.45,y=26,n1=(10,6),n2=(14,8),t=3),Q(lean=50,hd=70,tail=.35,y=38,n1=(12,10),n2=(16,10),t=4)]
ANIMS=dict(idle=(6,1,weep),walk=(8,1,creep),lunge=(11,0,lunge),shame=(8,1,shame),hurt=(8,0,hurt),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'weeping_maid',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[weep[0],weep[1],creep[0],creep[3],w,z,shame[0],hurt[0],death[2],death[4]]
        o=Image.new('RGB',(W*5*3,H*2*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%5*W*3,i//5*H*3),m)
        o.save(sys.argv[1])
    else: save()
