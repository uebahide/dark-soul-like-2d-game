"""百の喉の魔女（boss_w2_witch）。沈めた町の人から声をうばった人魚の魔女。長い首に うばった口がならび、頭のうしろに町の時計台の文字盤、
かみの毛はうつぼ、手には くじらのあごの骨のたて琴。第2形態（_2）は 文字盤が光って針が回る。動きは scripts/enemies/throat_witch.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=272,206,192,132
SK=(166,184,182);SKD=(66,84,108);TL=(44,84,104);TLD=(12,26,48);TLL=(130,190,176);FIN=(122,60,96);FIND=(46,18,52);EEL=(52,66,58);EELD=(14,20,26);BONE=(208,198,170);BONED=(104,84,84);CLK=(150,140,120);CLKD=(66,54,62);FACE=(216,206,176);GOLD=(190,148,78);GLD=(92,58,42);GLOW=(150,255,235);GLW=(235,255,250);BLK=(5,6,12);LIP=(158,52,70);TOOTH=(232,226,206);EYE=(255,226,120);ROB=(82,58,96);ROBD=(28,16,42);SHELL=(196,150,140)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=52,lean=0,t=0.,sing=0.,na=60,ne=-60,fa=20,fe=-40,hd=0,nk=0.,harp=1,ha=0,pl=0.,two=0,al=1.,flow=0.,clk=0.,sink=0.)
def Q(**k): d=dict(D);d.update(k);return d
def mouth(A,c,r,o,an=0,sh=1):
    a=math.radians(an);R=lambda x,y:(c[0]+(x*math.cos(a)-y*math.sin(a))*r,c[1]+(x*math.sin(a)+y*math.cos(a))*r)
    A.put(LIP,[[P(R(-1,0),r*.3),P(R(-.4,-.35-o*.3),r*.36),P(R(.4,-.35-o*.3),r*.36),P(R(1,0),r*.3)],[P(R(-1,0),r*.3),P(R(0,.45+o*.7),r*.42),P(R(1,0),r*.3)]],rad=r*.4,shade=sh,blot=.4,blotc=SKD,drop=.4)
    if o>.05:
        A.put(BLK,[[P(R(-.5,.05),r*.2*(1+o)),P(R(.5,.05),r*.2*(1+o))]],rad=.4,drop=0)
        for z in(-.45,0,.45): A.put(TOOTH,[[P(R(z,-.25-o*.15),r*.14),P(R(z,.02),r*.1)]],rad=.4,shade=sh,drop=0)
    else: A.put(BLK,[[P(R(-.8,.05),r*.1),P(R(0,.1),r*.12),P(R(.8,.05),r*.1)]],rad=.3,drop=0)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));fl=p['flow'];two=p['two'];sg=p['sing']
    S=lambda tt=(),polys=(),sh=1,**k:A.put(SK,tt,polys,shade=sh,**dict(dict(rad=4,blot=.55,blotc=SKD,grit=.1,drop=.5),**k))
    # 首の線と頭の位置
    nb=T(3,40);nl=30+p['nk'];n1=add(nb,(4+2*w,-nl*.36));n2=add(nb,(-2+p['lean']*.1,-nl*.72));o=add(nb,(5+p['lean']*.35,-nl-6));hd=math.radians(p['hd']+p['lean']*.3);R=lambda x,y:(o[0]+x*math.cos(hd)-y*math.sin(hd),o[1]+x*math.sin(hd)+y*math.cos(hd))
    # 時計台の文字盤（頭のうしろ）
    c=add(o,(-7,-2));r=25;gl=1. if two else .15+.3*sg
    A.put(CLK,[[P(X(c,z*30,r),3.4) for z in range(13)]],rad=2.6,blot=.5,blotc=CLKD,grit=.2,drop=.5);A.put(FACE,[[P(c,r-3)]*2],rad=3,shade=.72,blot=.6,blotc=CLKD,grit=.2,drop=.1)
    if gl>.2: A.tint(GLOW,.55*gl,[[P(c,r-5)]*2],blur=6)
    for z in range(12): A.put(BLK,[[P(X(c,z*30,r-6),1. if z%3 else 1.5),P(X(c,z*30,r-9.5),.8 if z%3 else 1.3)]],rad=.5,drop=0)
    ca=p['clk'];[A.put((40,30,40),[[P(X(c,an+180,4),.9),P(X(c,an,l),1.1)]],rad=.6,drop=.3) for an,l in((ca-60,18),(ca*.2+30,13))]
    A.tint(BLK,.8,[[P(X(c,-70,r-4),.5),P(X(c,-88,r*.5),.7),P(X(c,-130,r*.55),.4)],[P(X(c,-88,r*.5),.5),P(X(c,-50,r*.3),.4)]],blur=.2)
    for z in range(4): q=X(c,-150+z*40,r+4);A.put(GOLD,polys=[[X(q,-150+z*40+90,3),X(q,-150+z*40,8),X(q,-150+z*40-90,3)]],rad=1.2,blot=.5,blotc=GLD,drop=.4)
    # うつぼの髪（うしろ）
    def eel(b,an,l,s,i):
        pts=[b];d=an
        for z in range(5): d+=s*(16*math.sin(t+i*1.3+z*1.1)+8)+fl*.8;pts.append(X(pts[-1],d,l/5))
        L=spline(pts,5);n=len(L);A.put(EEL,[[P(q,3.4*(1-.45*z/n)) for z,q in enumerate(L)]],rad=2.4,shade=.95,blot=.5,blotc=EELD,grit=.12,drop=.5);A.tint((150,150,96),.4,[[P(add(q,(0,1.4)),.7) for q in L]],blur=.5)
        e=L[-1];e0=L[-3];an2=math.degrees(math.atan2(e[1]-e0[1],e[0]-e0[0]));A.put(EEL,[[P(e,3),P(X(e,an2-10,5.6),1.8)],[P(e,2.4),P(X(e,an2+24,4.6),1.2)]],rad=1.8,blot=.4,blotc=EELD,drop=.4);A.put(LIP,[[P(X(e,an2+7,3.4),.7),P(X(e,an2+7,5.4),.4)]],rad=.4,drop=0);A.put(EYE,[[P(add(X(e,an2-24,2),(0,-.4)),.8)]*2],rad=.4,shade=1.2,drop=0)
    for i,(x,y,an,l) in enumerate(((-6,-8,-150,40),(-8,-3,175,46),(-7,3,150,44),(-3,-10,-120,30))): eel(R(x,y),an,l,1 if i%2 else -1,i)
    # 尾
    ctl=[hip,add(hip,(-6,18)),(hip[0]-26,G-20),(hip[0]-20,G-9),(hip[0]+14,G-9),(hip[0]+42,G-15),(hip[0]+16,G-29),(hip[0]-38,G-20),(hip[0]-62,G-10),(hip[0]-86,G-10),(hip[0]-100,G-20-5*w)];Z=spline(ctl,9);n=len(Z)
    def tail(i0,i1,sh):
        Tb=[P(q,max(2.6,14*(1-.8*(i/(n-1))))) for i,q in enumerate(Z)][i0:i1];A.put(TL,[Tb],rad=10,shade=sh,blot=.5,blotc=TLD,grit=.16,drop=.6);A.tint(TLL,.4,[[(x,y+r*.45,r*.3) for x,y,r in Tb]],blur=1.6)
        for j in range(0,len(Tb)-1,2):
            x,y,r=Tb[j]
            for z in(-.6,-.1,.4): A.tint(TLD,.6,[[(x+z*r-1.4,y+z*r*.6,.6),(x+z*r+1.2,y+z*r*.6+1.6,.6)]],blur=.3)
    e=Z[-1];e0=Z[-4];an=math.degrees(math.atan2(e[1]-e0[1],e[0]-e0[0]))
    for s in(-1,1): q=X(e,an+s*34,24);A.put(FIN,polys=[[e,X(e,an+s*10,12),X(e,an+s*14,22),X(q,an+s*20,4),X(e,an+s*50,18),X(e,an+s*66,8)]],rad=1.8,blot=.5,blotc=FIND,lines=.5,ang=-an-s*30,drop=.5)
    tail(5*9,n,.75);tail(0,5*9+4,1)
    # うで
    def armf(s,an,el,far,l=22):
        sh=.65 if far else 1;e=X(s,an,l);h=X(e,an+el,l);S([[P(s,4.2),P(mid(s,e,.5),3),P(e,3)]],sh=sh);S([[P(e,3),P(h,2.1)]],sh=sh);A.put(ROB,polys=[[add(s,(-5,-4)),add(s,(5,-4)),add(mid(s,e,.7),(5,-1)),add(mid(s,e,.9),(1,10+2*w)),add(mid(s,e,.55),(-3,6)),add(mid(s,e,.4),(-6,12+w))]],rad=2.4,shade=sh,blot=.5,blotc=ROBD,lines=.3,ang=80,drop=.5);an2=an+el
        S([[P(h,2.8)]*2],sh=sh,rad=2)
        for z in range(4): v=X(X(h,an2,2.4),an2+90,(z-1.5)*1.7);a3=an2+(z-1.5)*13+w*3;S([[P(v,1.2),P(X(v,a3,7),.9),P(X(X(v,a3,7),a3+18,6),.5)]],sh=sh,rad=.9,drop=.25);A.put(BLK,[[P(X(X(v,a3,7),a3+18,6),.7),P(X(X(v,a3,7),a3+24,9.4),.3)]],rad=.3,drop=0)
        return h
    s1,s2=T(11,36),T(-9,37)
    # たて琴：くじらのあごの骨
    if p['harp']:
        hb=T(30,4+p['pl']*0);hr=math.radians(p['ha']);HP=lambda x,y:(hb[0]+x*math.cos(hr)-y*math.sin(hr),hb[1]+x*math.sin(hr)+y*math.cos(hr));arc=spline([HP(-6,16),HP(10,10),HP(20,-10),HP(18,-34),HP(4,-50),HP(-10,-54)],7);n_=len(arc);top=HP(-10,-54);bs=HP(-6,16)
        A.put(BONE,[[P(q,4.4-1.8*abs(z/n_-.35)) for z,q in enumerate(arc)]],rad=3,blot=.55,blotc=BONED,grit=.16,drop=.6);A.put(BONE,[[P(bs,3.6),P(HP(-11,-18),2.4),P(top,3.2)]],rad=2.2,shade=.85,blot=.55,blotc=BONED,drop=.5)
        for z in range(4,n_-3,3): q=arc[z];A.put(TOOTH,[[P(add(q,(1.4,0)),1.5),P(X(q,math.degrees(hr)+10-z*4,6.4),.4)]],rad=.9,drop=.3)
        for z in range(7):
            u=.12+z*.12;q=arc[int(u*n_)];b=mid(bs,top,u);A.put(GLOW if p['pl']>0 else (190,206,206),[[P(b,.42+.3*p['pl']),P(add(mid(b,q,.5),(0,math.sin(t*3+z)*1.6*p['pl'])),.42+.3*p['pl']),P(q,.42+.3*p['pl'])]],rad=.4,shade=1.25,drop=0)
        A.put(SK,[[P(add(top,(-1,-1)),4)]*2],rad=3,blot=.5,blotc=SKD,drop=.4);A.put(BLK,[[P(add(top,(-3.4,-1.4)),1)]*2,[P(add(top,(.4,-1.4)),1)]*2,[P(add(top,(-1.4,1.6)),.9)]*2],rad=.3,drop=0)
    armf(s1,p['fa'],p['fe'],True)
    # 胴：やせた あばら、町の旗のころも
    A.put(ROB,polys=[[T(-13,14),T(12,14),T(15,-4),add(T(20,-20),(-fl*.2,0)),add(T(10,-29+w*2),(-fl*.4,0)),add(T(3,-20),(-fl*.4,0)),add(T(-5,-34-w*2),(-fl*.8,0)),add(T(-12,-21),(-fl,0)),add(T(-24,-30),(-fl*1.4,0)),T(-17,-4)]],rad=7,blot=.55,blotc=ROBD,grit=.12,lines=.35,ang=84,drop=.6);S([[P(T(0,8),8),P(T(0,22),11),P(T(1,36),11)]],rad=8)
    A.put(ROB,polys=[[T(-12,42),T(12,42),T(13,30),T(8,22),T(1,25),T(-7,21),T(-13,29)]],rad=4,shade=1.05,blot=.55,blotc=ROBD,lines=.3,ang=70,drop=.5)
    for v in(20,15,10): A.tint(SKD,.75,[[P(T(-9,v+1),.7),P(T(0,v-2),.9),P(T(9.6,v+1),.7)]],blur=.5)
    for z in range(7): q=T(-12+z*4,42-math.sin(z/6*3.14)*5);A.put(SHELL if z%2 else BONE,[[P(q,2.2)]*2],rad=1.5,blot=.4,blotc=BONED,drop=.4)
    A.put(GOLD,[[P(T(-12,12),2),P(T(0,9),2.4),P(T(12,12),2)]],rad=1.6,blot=.5,blotc=GLD,drop=.5)
    # 声をとじこめた びん
    for z,(u,v) in enumerate(((-9,3),(-1,0),(8,3))): q=T(u,v);A.put(GOLD,[[P(add(q,(0,1)),.8),P(add(q,(0,4)),.8)]],rad=.6,drop=.2);A.put((90,150,150),[[P(add(q,(0,8+math.sin(t+z)*.6)),3.4)]*2],rad=2.6,shade=1.05,drop=.4);A.tint(GLW,.8,[[P(add(q,(0,8.4)),1.4)]*2],blur=1)
    # 首：うばった口
    NK=spline([nb,n1,n2,o],9);S([[P(q,6.6-1.2*z/len(NK)) for z,q in enumerate(NK)]],rad=5,sh=1.02)
    for z,(i,dx) in enumerate(((4,2.4),(10,-1.4),(15,2.6),(20,-.6))):
        if i<len(NK): mouth(A,add(NK[i],(dx,0)),3.2,max(0,sg*(1+.3*math.sin(t*2+z))),(-8,12,-14,6)[z])
    # 頭
    S([[P(R(0,-3),9.6),P(R(3,4),7),P(R(4.4,9.6+sg*4),3.6)]],rad=7,sh=1.05);S([[P(R(9.4,0),1.5),P(R(11,3),1.4)]],rad=1.2,sh=1.08,drop=.2);S([[P(R(1,-5.4),1.6),P(R(6,-5.6),2),P(R(9.6,-4),1.3)]],rad=1.4,sh=.96,drop=.3)
    A.put(BLK,[[P(R(4,-1.6),2.2),P(R(7.6,-1.4),1.7)]],rad=.8,drop=0);A.put(GLOW if two else EYE,[[P(R(6,-1.5),1.2)]*2],rad=.6,shade=1.3,drop=0);A.tint(SKD,.8,[[P(R(1,4),1),P(R(2.6,8),1)]],blur=.8);mouth(A,R(6.4,7.4+sg*2),2.8,sg*1.3,6)
    A.tint(BLK,.7,[[P(R(4.6,1),.6),P(R(4,6),.5),P(R(4.4,10),.3)]],blur=.4)
    for i,(x,y,an,l) in enumerate(((-2,-11,-96,20),(-7,-5,128,36))): eel(R(x,y),an,l,1 if i else -1,i+5)
    for z in range(5): q=R(-5+z*3,-10.6-math.sin(z/4*3.14)*1.4);A.put(GOLD,polys=[[add(q,(-1.6,1)),add(q,(0,-6-3*(z==2))),add(q,(1.6,1))]],rad=.9,blot=.4,blotc=GLD,drop=.4)
    armf(s2,p['na'],p['ne'],False)
    im=A.finish((.94,.98,1.),lift=.42).copy();im[(int(G)+4)*HD:]=0
    if p['sink']>0:
        k=int(p['sink']*H)*HD;e=(int(G)+3)*HD;im2=np.zeros_like(im);im2[k:e]=im[:e-k];im=im2
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n
idle=[Q(t=c(i,5),h=52+1.4*math.sin(c(i,5)),na=64+3*math.sin(c(i,5)),fa=24,fe=-36,pl=.0) for i in range(5)];walk=[Q(t=c(i,6),h=52+3*math.sin(c(i,6)),lean=8,flow=8+2*math.sin(c(i,6)),x=2*math.sin(c(i,6))) for i in range(6)]
claw=[Q(lean=-8,na=-100,ne=-30,ha=-8),Q(lean=-16,na=-130,ne=-30,ha=-14,x=-4,sing=.4,nk=-4),Q(lean=-18,na=-136,ne=-30,ha=-14,x=-5,sing=.5,nk=-4),Q(lean=24,na=20,ne=-10,ha=10,x=14,h=48,sing=1.,nk=8,flow=12),Q(lean=30,na=54,ne=-6,ha=12,x=18,h=46,sing=.7,nk=8,flow=9),Q(lean=12,na=60,ne=-40,x=8,flow=4)]
pluck=[Q(lean=-4,na=-10,ne=30,fa=30,fe=-30,pl=.4,t=0),Q(lean=-8,na=-30,ne=50,pl=.8,t=1,sing=.3,hd=-6),Q(lean=-10,na=-34,ne=54,pl=1,t=2,sing=.4,hd=-8),Q(lean=6,na=20,ne=16,pl=1.5,t=3,sing=1,hd=4,x=3),Q(lean=4,na=30,ne=10,pl=1.2,t=4,sing=.8,hd=2,x=2),Q(lean=0,na=50,ne=-30,pl=.5,t=5,sing=.3)]
throw=[Q(lean=-8,na=-60,ne=-60),Q(lean=-14,na=-110,ne=-50,x=-3,t=1),Q(lean=-14,na=-114,ne=-50,x=-3,t=1.6),Q(lean=16,na=-10,ne=0,x=7,t=2,flow=6),Q(lean=10,na=30,ne=0,x=5,t=3,flow=3)]
chorus=[Q(lean=-12,h=56+[0,1,2,1][i],hd=-20,na=-150+[0,6,10,5][i],ne=-20,fa=-40-[0,6,10,5][i],fe=-20,sing=[1,1.2,1.05,1.25][i],nk=8,t=c(i,4),pl=1,clk=i*22,harp=1) for i in range(4)]
dive=[Q(sink=.1,lean=10,na=-60,fa=-40),Q(sink=.35,lean=16,na=-80,fa=-60,t=1),Q(sink=.62,lean=16,na=-90,fa=-70,t=2),Q(sink=.88,lean=10,na=-90,fa=-80,t=3)];rise=[Q(sink=.7,na=-90,fa=-80,t=3),Q(sink=.3,na=-80,fa=-60,t=2,sing=.6),Q(sink=.05,na=-40,fa=-20,t=1,sing=.8)]
spent=[Q(lean=26+[0,3,0,-2][i],h=46,na=-20,ne=-110,fa=80,fe=-10,hd=16,nk=-12,sing=[.2,.5,.1,.4][i],t=c(i,4),ha=26) for i in range(4)]
roar=[Q(lean=-14,h=56+i%2*2,hd=-22,na=-150,ne=-20,fa=-40,fe=-20,sing=1.2+.2*(i%2),nk=12,t=i*1.6,clk=i*30,pl=1) for i in range(4)];stagger=[Q(lean=34+[0,3,0,-3][i],h=42,na=70,ne=10,fa=70,fe=0,hd=20,nk=-10,sing=.5,t=c(i,4),ha=34) for i in range(4)]
death=[Q(lean=-22,hd=-26,na=-140,fa=-60,sing=1.5,nk=14),Q(lean=20,h=44,na=-20,ne=-100,fa=60,sing=1.1,ha=20),Q(lean=48,h=34,na=70,ne=0,fa=60,sing=.8,nk=-6,harp=0,hd=20),Q(lean=70,h=24,na=60,ne=0,fa=40,sing=.4,nk=-10,harp=0,hd=26,al=.9),Q(lean=82,h=18,na=30,ne=0,fa=20,sing=.1,nk=-12,harp=0,hd=20,al=.75),Q(lean=84,h=17,na=30,ne=0,fa=20,sing=0,nk=-12,harp=0,hd=20,al=.45)]
two=lambda ps:[dict(p,two=1,clk=p['clk']+i*(360/len(ps)),pl=max(p['pl'],.5)) for i,p in enumerate(ps)]
B_=dict(idle=(6,1,idle),walk=(8,1,walk),claw=(8,0,claw),pluck=(8,0,pluck),throw=(8,0,throw),chorus=(8,1,chorus),dive=(11,0,dive),rise=(10,0,rise),spent=(6,1,spent),stagger=(6,1,stagger))
ANIMS=dict(B_,roar=(9,1,roar),death=(6,0,two(death)),**{k+'_2':(f,l,two(ps)) for k,(f,l,ps) in B_.items()},roar_2=(9,1,two(roar)))
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool() as pool: I=pool.map(fig,J,2)
    it=iter(I);sheet(R,'throat_witch',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=11)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],claw[2],claw[4],pluck[2],throw[2],chorus[1],dive[1],spent[0],stagger[0],two(idle)[2],two(death)[4]]
        with Pool() as pool: I=pool.map(fig,T)
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,m in enumerate(I): m=preview(m,2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
