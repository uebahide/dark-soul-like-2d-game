"""根をはむ大虫（boss_w3_worm）。大樹の根の下にすむ、長くて白い虫。口には 人の奥歯が びっしり。のみこんだ人の顔や手が、皮の下に すけて見える。
頭（root_worm.png）と、体のふし（root_worm_seg.png。横4種類×足の動き3こま、4だんめは しっぽ）。つなげるのは scripts/enemies/worm_body.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=120,104,44,52;SZ=64
SK=(214,190,150);SKD=(120,72,72);SKL=(246,228,190);MO=(150,34,52);MOD=(40,6,20);TO=(236,224,186);TOD=(150,116,70);HA=(196,164,140);HAD=(96,60,66);BLK=(6,6,12);EY=(255,170,50);RT=(98,72,50);RTD=(36,26,26);AM=(255,170,60);HR=(70,40,36);VE=(150,60,90)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(t=0.,j=.4,ar=.4,dead=0.,g=0.)
def Q(**k): d=dict(D);d.update(k);return d
def fin(A): return Image.fromarray(A.finish((1.,1.,1.02),lift=.42),'RGBA')
def hand(A,o,an,s,sh):
    for z in range(4): m=X(o,an-30+z*20,5*s);A.put(HA,[[P(o,2*s),P(m,1.5*s),P(X(m,an-16+z*14,5*s),.7*s)]],rad=1.3,shade=sh,blot=.5,blotc=HAD,drop=.4)
def fig(p):
    """右向きの頭。口は右"""
    A=Parts(W,H);t=p['t'];j=p['j'];w=math.sin(t);o=(CX,CY)
    def arm(y,sg,sh):   # あごのかわりの 人のうで
        s=(CX+10,CY+y);e=(CX+30+3*w,CY+y+sg*(14+9*p['ar']));h=(CX+50+5*w-6*p['ar'],CY+y+sg*(3+14*p['ar']));A.put(HA,[[P(s,5),P(e,3.8),P(h,2.6)]],rad=3,shade=sh,blot=.55,blotc=HAD,drop=.5);hand(A,h,-sg*(24-30*p['ar']),1.15,sh)
    arm(-14,-1,.7);arm(12,1,.7)
    A.put(SK,[[P((CX-20,CY),22),P((CX-10,CY),25),P((CX+8,CY),24)]],rad=18,blot=.6,blotc=SKD,grit=.2,drop=.5)
    for z in range(4): x=CX-32+z*11;A.tint(SKD,.85,[[P((x,CY-23),1),P((x+4,CY),1.6),P((x,CY+23),1)]],blur=.9)
    for z in range(9): u=z*40+13;q=(CX-14+16*math.cos(math.radians(u)),CY+17*math.sin(math.radians(u)));A.put(HR,[[P(q,.7),P(X(q,u*.5+190,7),.3)]],rad=.4,drop=.1)
    A.tint(VE,.6,[[P((CX-30,CY-10),1),P((CX-12,CY-15),1),P((CX+4,CY-12),.8)],[P((CX-28,CY+9),1),P((CX-8,CY+13),.9)]],blur=.6)
    # 口：前をむいた 輪
    m=(CX+20,CY);rx,ry=9+3*j,17+6*j;E=lambda u,k:(m[0]+math.cos(math.radians(u))*rx*k,m[1]+math.sin(math.radians(u))*ry*k)
    A.put(SKL,polys=[[E(u,1.22) for u in range(0,360,15)]],rad=5,blot=.5,blotc=SKD,grit=.12,drop=.5);A.put(MO,polys=[[E(u,.98) for u in range(0,360,15)]],rad=3,shade=.8,blot=.5,blotc=MOD,drop=0);A.put(MOD,polys=[[E(u,.62) for u in range(0,360,15)]],rad=2,shade=.6,drop=0)
    if j>.7:   # おくに 人の顔
        A.put(HA,[[P(add(m,(1,-1)),5),P(add(m,(1.5,4)),3.4)]],rad=3.4,shade=.8,blot=.5,blotc=HAD,drop=0)
        for z in(-2,2.4): A.put(BLK,[[P(add(m,(1+z,-2)),1.3)]*2],rad=.4,drop=0)
        A.put(BLK,[[P(add(m,(1.4,4.4)),1.5)]*2],rad=.4,drop=0)
    for k,n,s in((1.,16,1.),(.72,11,.8)):
        for z in range(n):
            u=z*360/n+(k<1)*14;a=E(u,k);b=E(u,k-.3+.1*j);A.put(TO,[[P(a,2.7*s),P(mid(a,b,.6),2.3*s),P(b,1.4*s)]],rad=1.7,shade=(1.06 if k>.9 else .85),blot=.5,blotc=TOD,drop=.4)
    for u,s in((-128,2.6),(-104,3.2),(-76,2.4),(118,2.2)):   # 目
        q=(CX+4+18*math.cos(math.radians(u)),CY+20*math.sin(math.radians(u)));A.put(SKD,[[P(q,s+1)]*2],rad=1.2,drop=.3);A.put(EY if p['dead']<.6 else BLK,[[P(q,s)]*2],rad=1.5,shade=1.2,drop=0)
        if p['dead']<.6: A.put(BLK,[[P(add(q,(.8,0)),.9)]*2],rad=.3,drop=0)
    if p['g']>0: A.tint(AM,.7*p['g'],[[P(m,12)]*2],blur=5)
    arm(-9,-1,1.06);arm(15,1,1.)
    for z in range(3): q=E(60+z*30,1.1);A.put((200,206,120),[[P(q,1.2),P(add(q,(1,8+3*math.sin(t+z))),.5)]],rad=.7,shade=1.1,drop=.1)
    return fin(A)
def seg(v,i):
    """体のふし1つ。v＝種類、i＝足のこま、v=4〜 はしっぽ"""
    A=Parts(SZ,SZ);c=SZ/2;w=math.sin(i*math.tau/3)
    if v>=4:   # しっぽ
        A.put(SK,[[P((c+16,c),14),P((c+2,c),11),P((c-12,c+2*w),6),P((c-26,c+5*w),1.4)]],rad=9,blot=.6,blotc=SKD,grit=.2,drop=.4)
        for z in range(3): A.tint(SKD,.8,[[P((c+10-z*10,c-13+z*3),.9),P((c+13-z*10,c),1.3),P((c+10-z*10,c+13-z*3),.9)]],blur=.8)
        for z in(-1,1): A.put(RT,[[P((c-14,c+z*3),2),P((c-24,c+z*9+w),1.3),P((c-30,c+z*15+2*w),.4)]],rad=1.2,blot=.5,blotc=RTD,drop=.3)
        return fin(A)
    for z in(-1,1):   # 足：人の手
        s=(c+z*6-2,c+13);h=(c+z*7+5*math.sin(i*math.tau/3+z),c+25);A.put(HA,[[P(s,3),P(add(mid(s,h,.5),(-2,0)),2.3),P(h,1.7)]],rad=1.9,shade=.85 if z<0 else 1,blot=.55,blotc=HAD,drop=.4);[A.put(HA,[[P(h,1.2),P(X(h,30+k*30,5),.5)]],rad=.7,shade=.95,drop=.3) for k in range(3)]
    A.put(SK,[[P((c-7,c),17.4),P((c+7,c),18.4)]],rad=14,blot=.6,blotc=SKD,grit=.2,drop=.5);A.tint(SKD,.95,[[P((c-14,c-18),1.4),P((c-18,c),2),P((c-14,c+18),1.4)]],blur=1.2);A.tint(SKL,.4,[[P((c+2,c-11),4),P((c+9,c-10),3)]],blur=3)
    for z in range(5): q=(c-8+z*4.4,c-16.4+abs(z-2)*.6);A.put(HR,[[P(q,.6),P(add(q,(-3,-5-z%2*2)),.25)]],rad=.4,drop=0)
    if v==1:   # すける顔
        f=(c+2,c+1);A.tint(SKL,.7,[[P(f,9),P(add(f,(0,5)),6)]],blur=2)
        for z in(-3.6,3.6): A.put((70,30,40),[[P(add(f,(z,-2)),2.3)]*2],rad=.8,shade=.8,drop=0)
        A.put((70,30,40),[[P(add(f,(0,5)),1.8),P(add(f,(0,9)),2.4)]],rad=.8,shade=.8,drop=0)
    if v==2:   # 皮をおす手
        h=(c+1,c+3);A.tint(SKL,.6,[[P(h,6)]*2],blur=2)
        for z in range(5): A.put(SKL,[[P(h,2.6),P(X(h,-140+z*28,9),1.4)]],rad=1.6,blot=.5,blotc=SKD,drop=.45)
    if v==3:   # からみついた根と こはく
        for z in range(3): A.put(RT,[[P((c-15+z*5,c-17),2),P((c-4+z*6,c-2+z*2),2.2),P((c-9+z*9,c+17),1.6)]],rad=1.5,blot=.6,blotc=RTD,grit=.3,drop=.5)
        A.put(AM,[[P((c+3,c-4),4.4)]*2],rad=3,shade=1.15,drop=.4);A.tint((255,240,170),.7,[[P((c+2,c-5.6),1.4)]*2],blur=.5)
    return fin(A)
c=lambda i,n:i*math.tau/n;S=math.sin
idle=[Q(t=c(i,4),j=.4+.2*S(c(i,4)),ar=.35+.2*S(c(i,4))) for i in range(4)];op=[Q(t=c(i,3),j=1.1+.15*(i%2),ar=1.,g=.3*(i%2)) for i in range(3)];bite=[Q(j=.05,ar=-.1,t=1),Q(j=.15,ar=0,t=2)]
ANIMS=dict(idle=(6,1,idle),walk=(6,1,idle[:2]),open=(9,1,op),bite=(9,0,bite),stagger=(6,1,[Q(t=c(i,3),j=.8+.2*S(c(i,3)),ar=.75) for i in range(3)]),roar=(10,1,[Q(t=i*2.1,j=1.3+.1*(i%2),ar=1.25,g=.5) for i in range(2)]),death=(6,0,[Q(j=1.4,ar=1.3),Q(j=1.,ar=.8,dead=1,t=1)]))
def segs():
    o=Image.new('RGBA',(SZ*4,SZ*4))
    for i in range(3):
        for v in range(4): o.paste(seg(v,i),(v*SZ,i*SZ))
        o.paste(seg(4,i),(i*SZ,3*SZ))
    return o
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'root_worm',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()});save_small(slim(segs()),os.path.join(R,'assets/sprites/root_worm_seg.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],op[1],bite[0],ANIMS['roar'][2][0],ANIMS['death'][2][1]]
        o=Image.new('RGB',(W*5*3,H*3+260+300),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i*W*3,0),m)
        g=segs().crop((0,0,256,64));m=preview(g,4);o.paste(m,(0,H*3),m);m=preview(seg(4,1),4);o.paste(m,(1060,H*3),m)
        g=segs();y=H*3+400
        for i in range(12)[::-1]:   # つないだ見本
            s=seg(4,0) if i==11 else seg([0,1,0,2,3,0,1,0,3,2,0][i],i%3);an=-70+i*14;k=1-.03*i;q=(760-i*46*1.0,y-0+130*math.sin(i*.33)-60);s=preview(s,2).rotate(-25*math.cos(i*.33)*-1,expand=False);o.paste(s,(int(q[0]),int(q[1])),s)
        m=preview(fig(op[0]),2);o.paste(m,(770,y-90),m)
        o.save(sys.argv[1])
    else: save()
