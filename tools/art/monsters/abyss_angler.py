"""迷い灯の大口（boss_w2_lantern）。深海の底をはう巨大なあんこう。ひたいから のびた灯の先は、いのる娘の形をした にせものの人。
体には、とけてくっついた 水死者たちが うまっている。第2形態（_2）は 灯が赤くなり、腹の中に のみこんだ人の灯がすける。動きは scripts/enemies/abyss_angler.gd"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=400,236,222,176
SK=(74,72,92);SKD=(16,18,36);SKL=(150,130,128);BEL=(140,104,108);BLK=(5,6,12);MOU=(150,40,58);MOD=(48,8,26);TO=(226,232,214);TOD=(120,140,140);FIN=(96,60,78);FID=(28,16,36);DEAD=(168,170,160);DED=(70,70,92);WART=(110,96,104);BLU=(120,230,255);RED=(255,84,60);WHT=(250,255,246);EYE=(206,214,196)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# l＝灯（娘）の場所（足もとの中心から）、j＝口のひらき、g＝灯の明るさ
D=dict(x=0,h=60,rot=0.,t=0.,j=.25,l=(112,96),g=.7,two=0,up=0,fl=0.,dead=0.,al=1.,sq=0.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX+p['x'],G-p['h']-p['up']);a=math.radians(p['rot']);sq=p['sq'];R=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*(1+sq*.12),o[1]+(x*math.sin(a)+y*math.cos(a))*(1-sq*.2));two=p['two'];LC=RED if two else BLU;j=p['j'];g=p['g'];dd=p['dead']
    B=lambda tt=(),polys=(),sh=1,**k:A.put(SK,tt,polys,shade=sh,**dict(dict(rad=16,blot=.55,blotc=SKD,grit=.34,drop=.5),**k))
    fy=G-p['up']  # 床
    def fin(s,f,far,sc=1):   # 指のような ひれ足
        sh=.6 if far else .98;f=(f[0],min(f[1],G-4));k=add(mid(s,f,.5),(-9,-8));B([[P(s,13*sc),P(k,10*sc),P(add(f,(-2,-6)),7*sc)]],sh=sh,rad=7)
        for z in range(5): an=-14+z*17+3*math.sin(t+z);m=X(add(f,(-3,-6)),an-6,11*sc);e=(X(m,an+8,10*sc)[0],min(G-1.4,X(m,an+8,10*sc)[1]));A.put(FIN,[[P(add(f,(-3,-6)),3.6*sc),P(m,2.8*sc),P(e,1.2)]],rad=2,shade=sh,blot=.5,blotc=FID,drop=.4)
    # しっぽ
    tl=R(-84,2+4*w);A.put(FIN,polys=[[add(R(-74,-8),(0,0)),R(-118,-34+8*w),R(-108,-14+8*w),R(-126,-4+9*w),R(-110,8+9*w),R(-120,28+8*w),R(-74,14)]],rad=2.6,blot=.5,blotc=FID,lines=.6,ang=0,drop=.4)
    B([[P(R(-20,4),44),P(R(-56,4),28),P(tl,12)]],sh=.9)
    # 背びれのとげ
    for z in range(6): s=R(-62+z*14,-24-z*4.4);e=X(s,-122+p['rot']+z*4+3*w,20-abs(z-3)*2);A.put(FIN,[[P(s,3.4),P(e,.7)]],rad=1.6,blot=.5,blotc=FID,drop=.4)
    fin(R(18,30),(o[0]+34+p['fl']*10,fy),True,.85)
    # 口の中
    hj=R(18,16);ua=-30*j;la=9*j;U=lambda x,y:(lambda q:R(18+q[0],2+q[1]))((x*math.cos(math.radians(ua))-y*math.sin(math.radians(ua)),x*math.sin(math.radians(ua))+y*math.cos(math.radians(ua))));Lw=lambda x,y:(lambda q:R(10+q[0],22+q[1]))((x*math.cos(math.radians(la))-y*math.sin(math.radians(la)),x*math.sin(math.radians(la))+y*math.cos(math.radians(la))))
    B([[P(R(-14,0),50),P(R(8,2),46)]])
    A.put(MOD,polys=[[U(-6,2),U(64,4),mid(U(60,6),Lw(66,2),.5,-14),Lw(66,0),Lw(4,4)]],rad=2,shade=.7,drop=.1);A.tint(MOU,.8,[[P(U(6,10),8),P(R(24,14),12),P(Lw(14,-4),7)]],blur=6)
    if j>.5:   # のどの奥：のみこまれた手
        for z in range(4): s=R(22,8+z*6);e=X(s,-16+z*13+9*math.sin(t+z*2),17+4*j);A.put(DEAD,[[P(s,2.4),P(e,1.8)]],rad=1.4,shade=.8,blot=.4,blotc=DED,drop=.3);[A.put(DEAD,[[P(e,1),P(X(e,-30+v*28+z*8,5),.5)]],rad=.6,shade=.85,drop=.2) for v in range(3)]
        A.put(MOU,[[P(Lw(6,-3),6),P(Lw(30,-6-3*j),5),P(Lw(46,-3),3)]],rad=4,shade=.95,blot=.4,blotc=MOD,drop=.4)
    # 下あご
    B([[P(R(-22,30),24),P(Lw(8,12),20),P(Lw(40,12),14),P(Lw(66,7),8)]],sh=.92,rad=12);A.tint(BEL,.55,[[P(R(-18,46),9),P(Lw(30,20),7)]],blur=5)
    for z in range(9): q=Lw(16+z*6.6,3-z*.2);l=(15 if z%3==1 else 9)+z%2*3;e=add(q,(X((0,0),p['rot']+la-96+z*2,l)));A.put(TO,[[P(q,2.4),P(mid(q,e,.5),1.7),P(e,.4)]],rad=1.3,shade=1.05,blot=.4,blotc=TOD,drop=.35)
    # 上あごと ひたい
    B([[P(R(-24,-18),32),P(R(2,-18-6*j),28),P(U(26,-15),20),P(U(48,-9),12),P(U(66,-3),7)]],rad=15);B([[P(U(6,-34),10),P(U(18,-30),8)]],rad=7,sh=1.05)
    for z in range(10): q=U(14+z*5.8,1.5);l=(19 if z%3==0 else 11)+z%2*3;e=add(q,X((0,0),p['rot']+ua+94-z*2,l));A.put(TO,[[P(q,2.6),P(mid(q,e,.5),1.8),P(e,.4)]],rad=1.4,shade=1.12,blot=.4,blotc=TOD,drop=.45)
    A.tint(MOU,.5,[[P(U(16,-1),2),P(U(64,-1),1.4)]],blur=1.2)
    # 目：小さく にごっている
    e=U(26,-23);B([[P(e,8)]*2],rad=6,sh=1.08);A.put(BLK,[[P(e,5.4)]*2],rad=1,drop=0);A.put(EYE,[[P(e,4.4)]*2],rad=3,shade=1.1,drop=0)
    if dd<.6: A.put(LC,[[P(add(e,(1.4,.4)),1.7)]*2],rad=.8,shade=1.3,drop=0);A.put(BLK,[[P(add(e,(1.6,.4)),.7)]*2],rad=.3,drop=0)
    # いぼと とげ
    for z in range(26): u=z*2.399;q=R(-22+math.cos(u)*(14+z*1.5),-2+math.sin(u)*(9+z*1.1));A.put(WART,[[P(q,1.4+z%3*.8)]*2],rad=1.6,blot=.4,blotc=SKD,drop=.4)
    # 体にうまった水死者
    for i,(x,y,an,s) in enumerate(((-38,-14,-24,1.),(-8,14,8,1.08),(-52,14,-60,.85),(-22,-34,-12,.8))):
        c=R(x,y);b=math.radians(an+p['rot']+5*math.sin(t+i));V=lambda u,v:(c[0]+(u*math.cos(b)-v*math.sin(b))*s,c[1]+(u*math.sin(b)+v*math.cos(b))*s);A.tint(SKD,.8,[[P(V(0,2),11*s)]*2],blur=3)
        A.put(DEAD,[[P(V(-5,9),4.6*s),P(V(0,6),5*s),P(V(5,9),4.6*s)],[P(V(0,-2),5.6*s),P(V(0,2),4*s)]],rad=4,shade=.94,blot=.5,blotc=DED,grit=.1,drop=.5);mo=.5+.5*math.sin(t*1.5+i*2)
        for z in(-1,1): A.put(BLK,[[P(V(z*2.2,-2.6),1.3*s)]*2],rad=.4,drop=0);h=V(z*(10+2*math.sin(t+i)),-2-5*mo);A.put(DEAD,[[P(V(z*6,8),2.4*s),P(V(z*10,5),1.8*s),P(h,1.5*s)]],rad=1.2,shade=.98,blot=.4,blotc=DED,drop=.4);[A.put(DEAD,[[P(h,.8),P(X(h,-90+z*14+v*24,4*s),.4)]],rad=.5,drop=.1) for v in(-1,0,1)]
        A.put(BLK,[[P(V(0,1.2),1.1*s),P(V(0,2+2*mo),(1+.7*mo)*s)]],rad=.4,drop=0)
    if two:   # 腹にすける灯
        for z in range(7): q=R(-44+z*11,34-abs(z-3)*2+3*math.sin(t+z));A.tint(RED,.75,[[P(q,5)]*2],blur=3);A.put((255,190,120),[[P(q,1.9),P(add(q,(0,4)),1.4)]],rad=.9,shade=1.3,drop=0)
        for q in([R(-60,-8),R(-46,-22),R(-30,-24)],[R(-8,-42),R(6,-34),R(10,-22)],[R(-30,16),R(-18,26),R(2,28)]): A.put(MOD,[[P(v,2) for v in q]],rad=1,drop=.1);A.tint(RED,.7,[[P(v,.9) for v in q]],blur=.4)
    fin(R(-14,36),(o[0]-8-p['fl']*10,fy),False)
    # 灯のくき と 娘
    l=(CX+p['x']+p['l'][0],G-p['l'][1]-p['up']);s=U(4,-40);k1=add(s,(4,-34 if p['l'][1]>30 else -46));k2=add(l,(-6,-30 if p['l'][1]>30 else -26));L=spline([s,k1,mid(k1,k2,.5),k2,l],7);n=len(L);A.put(SK,[[P(q,4.4-3*i/(n-1)) for i,q in enumerate(L)]],rad=2.4,blot=.5,blotc=SKD,grit=.2,drop=.5)
    A.tint(LC,.7,[[P(q,.8) for q in L[n//2:]]],blur=.4)
    lc=(255,224,196) if two else (214,248,255);ld=(200,60,60) if two else (70,140,190);sw=2*math.sin(t);V=lambda u,v:(l[0]+u*1.25+sw*v*.02,l[1]+v*1.25)
    A.tint(LC,.35*g,[[P(V(0,12),24)]*2],blur=10)
    for z in range(9): x=-7+z*1.75;A.put(lc,[[P(V(x*.5,14),2.2),P(V(x*1.1,24),2.4),P(V(x*1.5+2*math.sin(t+z),36+z%3*3),.5)]],rad=1.6,shade=.9+.25*g,blot=.45,blotc=ld,drop=.15)
    A.put(lc,[[P(V(0,9),4.2),P(V(0,16),3.2)],[P(V(0,2),4)]*2],rad=3,shade=.95+.35*g,blot=.35,blotc=ld,drop=.3)
    for z in range(6): A.put(ld,[[P(V(-3+z*.9,-1.6),1.5),P(V(-5+z*.6,8),1.2),P(V(-7+z*.5+math.sin(t+z),18+z),.4)]],rad=.8,shade=.9,drop=.2)
    A.put(lc,[[P(V(-3,9),1.7),P(V(3,13),1.4),P(V(5,7),1.1)],[P(V(4,9),1.6),P(V(6.4,12),1.3),P(V(5.4,6.6),1.1)]],rad=1,shade=1.+.35*g,drop=.35)   # いのる手
    A.put(BLK,[[P(V(1.8,1.6),.9)]*2,[P(V(3.4,1.6),.6)]*2,[P(V(2.4,3.6),.6),P(V(2.6,4.4+two*1.6),.7+two*.5)]],rad=.3,drop=0)
    if g>.9: A.tint(WHT,.5*(g-.8),[[P(V(0,8),12)]*2],blur=6)
    im=A.finish((1.,1.,1.03),lift=.42).copy();im[(int(G)+3)*HD:]=0
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=60+1.4*S(c(i,4)),l=(112+4*S(c(i,4)),92+3*C(c(i,4))),j=.22+.06*S(c(i,4))) for i in range(4)]
walk=[Q(t=c(i,6),h=60+3*abs(S(c(i,6))),rot=3*S(c(i,6)),fl=S(c(i,6)),l=(110+7*S(c(i,6)+1),92+4*C(c(i,6))),j=.28) for i in range(6)]
bite=[Q(rot=-8,x=-8,j=.7,l=(96,110)),Q(rot=-14,x=-16,j=1.25,l=(84,118),t=1,h=64),Q(rot=-15,x=-18,j=1.35,l=(82,120),t=1.4,h=64),Q(rot=8,x=26,j=1.1,l=(110,122),t=2,h=54),Q(rot=8,x=30,j=.0,l=(120,112),t=3,h=54),Q(rot=2,x=12,j=.15,l=(116,100))]
lure=[Q(rot=-6,j=1.1+.15*S(c(i,4)),l=(104+3*S(c(i,4)),66+3*C(c(i,4))),g=1.6+.3*S(c(i,4)*2),t=c(i,4),h=62) for i in range(4)]
crouch=[Q(h=52,rot=6,j=.2,sq=.6,l=(114,84),fl=1),Q(h=46,rot=10,j=.1,sq=1.,l=(116,76),fl=1.4,t=1)];leap=[Q(up=6,rot=-16,j=.9,l=(92,128),fl=-1,t=c(i,3),h=62) for i in range(3)]
flop=[Q(h=42,rot=6,j=.6,sq=1.3,fl=2,l=(118,56)),Q(h=48,rot=4,j=.4,sq=.8,fl=1.6,l=(120,52),t=1)]
spit=[Q(rot=-10,j=.2,x=-6,g=1.),Q(rot=-16,j=.4,x=-10,g=1.3,t=1,h=64),Q(rot=4,j=1.3,x=8,t=2,l=(108,112)),Q(rot=2,j=.9,x=4,t=3,l=(110,106))]
rush=[Q(rot=2+3*S(c(i,4)),j=1.35,x=6,h=58+3*(i%2),fl=1.6*S(c(i,4)),l=(76,140),g=1.4,t=c(i,4)*2) for i in range(4)]
opn=[Q(h=48,rot=9+S(c(i,4)),j=.45+.12*S(c(i,4)),sq=.5,l=(122+2*S(c(i,4)),54),g=.2,t=c(i,4),fl=1) for i in range(4)]
roar=[Q(rot=-14+[0,3][i%2],j=1.4+.1*(i%2),h=66,l=(94,122),g=1.5,t=i*1.6) for i in range(4)]
death=[Q(rot=-18,j=1.4,h=66,l=(88,124),g=1.6),Q(rot=8,j=1.,h=48,sq=.6,l=(118,60),g=.8,t=1),Q(rot=12,j=.8,h=40,sq=1.2,l=(124,53),g=.3,dead=.7,t=2,fl=2),Q(rot=13,j=.6,h=35,sq=1.6,l=(126,52),g=0,dead=1,t=2,fl=2.2),Q(rot=13,j=.55,h=33,sq=1.8,l=(127,52),g=0,dead=1,t=2,fl=2.2,al=.85),Q(rot=13,j=.55,h=33,sq=1.8,l=(127,52),g=0,dead=1,t=2,fl=2.2,al=.55)]
two=lambda ps:[dict(p,two=1) for p in ps]
BASE=dict(idle=(5,1,idle),walk=(8,1,walk),bite=(7,0,bite),lure=(8,1,lure),crouch=(6,0,crouch),leap=(8,1,leap),flop=(6,0,flop),spit=(6,0,spit),stagger=(6,1,opn))
ANIMS=dict(BASE,roar=(9,1,roar),death=(6,0,two(death)),**{k+'_2':(f,l,two(ps)) for k,(f,l,ps) in BASE.items()},rush_2=(12,1,two(rush)),roar_2=(9,1,two(roar)))
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool() as pool: I=pool.map(fig,J,2)
    it=iter(I);sheet(R,'abyss_angler',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],bite[2],bite[4],lure[1],leap[0],flop[1],opn[0],spit[2],two(idle)[1],two(rush)[0],two(death)[3]]
        with Pool() as pool: I=pool.map(fig,T)
        o=Image.new('RGB',(W*3*2,H*4*2),(48,52,66))
        for i,m in enumerate(I): m=preview(m,2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
