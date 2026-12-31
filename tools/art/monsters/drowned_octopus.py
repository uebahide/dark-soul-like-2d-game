"""溺れ首の大ダコ（boss_w2_octopus）。のみこんだ船乗りの顔が、すけた頭の中でまだ口を動かしている。
動きは scripts/enemies/drowned_octopus.gd。octo_skin.png（のびる足の皮）と octo_corpse.png（投げる水夫）も作る"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=264,190,176,126
SK=(146,78,92);SKD=(48,22,58);SKL=(196,138,132);PALE=(214,190,172);PALED=(120,82,98);EYE=(244,196,70);EYED=(150,70,30);BLK=(8,5,12);WHT=(255,250,240);TOOTH=(226,216,190);GUM=(120,34,52);FACE=(196,160,158);FACED=(92,48,84);FSK=(176,120,122);GHOST=(180,255,190);IRON=(110,112,122);WOOD=(120,86,60);ROPE=(176,150,108);BARN=(196,192,176);RED=(255,70,40);CLOTH=(76,92,120)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=46,lean=0,sw=1.,sq=1.,t=0.,eye=1.,jaw=.3,g=0.,up=0.,sp=1.,al=1.,look=0,fm=.3)
def Q(**k): d=dict(D);d.update(k);return d
def face(A,c,r,a,mo,g):
    # 皮の うちがわから おしつけられた顔
    R=lambda x,y:(c[0]+(x*math.cos(a)-y*math.sin(a))*r,c[1]+(x*math.sin(a)+y*math.cos(a))*r);k=r/10
    A.tint(SKD,.75,[[P(R(0,-.1),r*1.02),P(R(0,.45),r*.84)]],blur=r*.22);A.put(FSK,[[P(R(0,-.35),r*.66),P(R(0,.3),r*.52),P(R(0,.62+.1*mo),r*.34)]],rad=r*.7,shade=.94,blot=.5,blotc=SKD,grit=.12,drop=.2)
    F=lambda t,s=1.02:A.put(FSK,t,rad=1.7*k,shade=s,blot=.4,blotc=SKD,drop=.4)
    for z in(-1,1):
        A.tint(SKD,.9,[[P(R(z*.34,-.2),r*.24)]*2],blur=r*.08);A.put(BLK,[[P(R(z*.42,-.2),1.2*k),P(R(z*.28,-.16),1.4*k)]],rad=.6,drop=0);A.tint(SKD,.7,[[P(R(z*.46,.12),1.2*k),P(R(z*.34,.46),1.4*k)]],blur=1.*k);F([[P(R(z*.62,-.44),1*k),P(R(z*.34,-.52),1.5*k),P(R(z*.1,-.38),1.1*k)]])
    F([[P(R(0,-.36),1*k),P(R(.02,.08),1.7*k)]]);A.put(BLK,[[P(R(0,.42),1.9*k),P(R(0,.46+.3*mo),(1.5+1.*mo)*k)]],rad=.6,drop=0);F([[P(R(-.24,.34),.9*k),P(R(0,.24),1*k),P(R(.24,.34),.9*k)],[P(R(-.2,.66+.28*mo),1*k),P(R(0,.76+.32*mo),1.2*k),P(R(.2,.66+.28*mo),1*k)]])
    for z in(-.7,-.1,.5): A.tint(SKL,.4,[[P(R(z,-.95),.5*k),P(R(z*.8+.1,0),.6*k),P(R(z+.1,.9),.5*k)]],blur=.5)
    if g>0:
        for z in(-1,1): A.put(GHOST,[[P(R(z*.35,-.18),.9*k*g)]*2],rad=.4,shade=1.2,drop=0)
        A.tint(GHOST,.22*g,[[P(R(0,0),r*.8)]*2],blur=r*.5)
def arm(A,pts,r0,sh=1.,suck=1,ph=0):
    S=spline(pts,8);n=len(S);T=[P(q,max(1.2,r0*(1-.86*(i/(n-1))**.9))) for i,q in enumerate(S)]
    A.put(SK,[T],rad=r0*.8,shade=sh,blot=.55,blotc=SKD,grit=.14,drop=.6)
    A.tint(SKL,.35,[[ (x,y-r*.45,r*.3) for x,y,r in T]],blur=1.6)
    if suck:
        for i in range(3,n-2,3):
            x,y,r=T[i];x2,y2=S[i+1][0]-S[i-1][0],S[i+1][1]-S[i-1][1];L=math.hypot(x2,y2) or 1;nx,ny=-y2/L,x2/L
            if ny<0: nx,ny=-nx,-ny
            q=(x+nx*r*.62,y+ny*r*.62);A.put(PALE,[[P(q,r*.36+.5)]*2],rad=1.2,shade=sh*1.02,blot=.4,blotc=PALED,drop=.4);A.put(GUM,[[P(q,r*.17+.3)]*2],rad=.4,shade=.6*sh,drop=0)
def fig(p):
    A=Parts(W,H);t=p['t'];g=p['g'];c=(CX+p['x'],G-p['h']);le=p['lean'];sq=p['sq'];sw=p['sw'];sp=p['sp'];up=p['up']
    def ground(i,s,l,back):
        w=math.sin(t+i*1.7);b=add(c,(s*(10+i*3),14+(4 if not back else 0)));k=1-up
        e=(c[0]+s*l*sp,G-6-2*max(0,math.sin(t+i*2.3))*3-up*(70+i*12));m=(c[0]+s*(l*.55*sp),mid(b,e,.5)[1]+(10-up*20)+w*2-(12 if i%2 else 4))
        cr=(e[0]+s*(9-4*up),e[1]-7-3*w-up*8);tp=(cr[0]-s*6,cr[1]-6-w)
        return [b,(b[0]+s*l*.22,b[1]+6*k-8*up),m,e,cr,tp]
    for i,(s,l) in enumerate(((-1,88),(1,84),(-1,62),(1,60))): arm(A,ground(i,s,l,1),10-i*.6,.66,1)
    # ---- 頭ぶくろ
    M=lambda u,v:(c[0]+(u*math.cos(math.radians(le))+v*math.sin(math.radians(le)))*sw,c[1]-(v*math.cos(math.radians(le))-u*math.sin(math.radians(le)))*sq)
    br=1+.025*math.sin(t)
    A.put(SK,[[P(M(6,0),22),P(M(0,16),25),P(M(-10,38),33*br),P(M(-24,64),36*br),P(M(-36,86),27*br),P(M(-42,102),14)]],rad=24,blot=.5,blotc=SKD,grit=.12,drop=.7)
    A.tint(SKL,.4,[[P(M(-2,52),10),P(M(-14,78),12),P(M(-24,96),8)]],blur=9);A.tint(SKD,.55,[[P(M(-40,40),12),P(M(-58,70),12),P(M(-58,92),8)]],blur=9)
    A.put(SK,[[P(M(-30,18),6),P(M(-44,34),9),P(M(-58,56),9),P(M(-64,76),6)]],rad=9,shade=.8,blot=.6,blotc=SKD,grit=.12,drop=.3);A.put(SK,[[P(M(16,30),5),P(M(14,48),7),P(M(6,70),6)]],rad=8,shade=1.,blot=.5,blotc=SKD,grit=.12,drop=.2)
    for a,b_ in(((-6,20),(-22,30)),((-38,20),(-48,46)),((-52,84),(-40,108)),((-4,96),(-26,112))): A.tint(SKD,.5,[[P(M(*a),1.),P(M((a[0]+b_[0])/2-3,(a[1]+b_[1])/2),1.4),P(M(*b_),.7)]],blur=.6)
    fm=p['fm'];s_=lambda i:max(0,min(1.2,fm+.35*math.sin(t+i*2.1)))
    face(A,M(-14,74),14.5,math.radians(le*.6-12),s_(0),g);face(A,M(-42,56),11.5,math.radians(-30+le*.6),s_(1),g);face(A,M(-38,86),10,math.radians(-46+le*.6),s_(2),g);face(A,M(-20,48),8.6,math.radians(16+le*.6),s_(3),g)
    for u,v,r in((6,58,2.2),(3,66,1.6),(-28,104,2),(-62,74,1.8),(-10,98,1.5)): A.put(BARN,[[P(M(u,v),r)]*2],rad=1.4,blot=.5,blotc=SKD,drop=.5);A.put(BLK,[[P(M(u,v),r*.4)]*2],rad=.3,drop=0)
    # ささった銛
    for (u,v),an,l in(((-50,98),-128,30),((-2,90),-58,24)):
        o=M(u,v);e=X(o,an+le,l);A.put(WOOD,[[P(o,1.5),P(e,1.4)]],rad=1,blot=.5,blotc=BLK,drop=.5);A.put(IRON,[[P(mid(o,e,.0),2.2),P(mid(o,e,.16),1.4)]],rad=1,drop=.3);z=mid(o,e,.8);A.put(ROPE,[[P(z,1.1),P(add(z,(-3,8)),.9),P(add(z,(-1,15+2*math.sin(t))),.8)]],rad=.8,drop=.3)
    # ---- 顔：目と口
    for (u,v),r,s in(((22,22),8,0),((0,24),11.5,1)):
        o=M(u,v);A.put(SK,[[P(o,r+3.4)]*2],rad=r*.7,shade=1.02 if s else .85,blot=.5,blotc=SKD,drop=.6);A.put(EYED,[[P(o,r)]*2],rad=1.5,shade=.7,drop=.2);ey=p['eye'];ec=_mix(EYE,RED,min(1,g)) if g else EYE
        if ey>.1:
            A.put(ec,[[P(add(o,(0,.4)),r*.84)]*2],rad=r*.7,shade=1.12+.2*g,blot=.35,blotc=EYED,drop=0);lx=p['look'];A.put(BLK,[[P(add(o,(lx-r*.55,1)),r*.1),P(add(o,(lx,.4)),r*.24),P(add(o,(lx+r*.55,1)),r*.1)]],rad=.6,drop=0);A.put(WHT,[[P(add(o,(-r*.34,-r*.42)),r*.13)]*2],rad=.4,shade=1.4,drop=0)
        ly=r*(1.05-1.0*ey);A.put(SK,[[P(add(o,(-r-1.5,-r*.5+ly*.4)),2.4),P(add(o,(0,-r*.95+ly)),3.6 if s else 2.8),P(add(o,(r+1.5,-r*.35+ly*.4)),2.4)]],rad=2.4,shade=.92 if s else .78,blot=.5,blotc=SKD,drop=.6)
    j=p['jaw'];mo=M(18,2);A.put(SK,[[P(add(mo,(0,2)),12+3*j)]*2],rad=6,shade=.95,blot=.5,blotc=SKD,drop=.6);A.put(GUM,[[P(add(mo,(1,3)),8.4+3.6*j)]*2],rad=3,shade=.8,drop=.1);A.put(BLK,[[P(add(mo,(1.4,3.4)),3.4+5*j)]*2],rad=1,drop=0)
    for i in range(13): an=i/13*360+8;o=add(mo,(1,3));a0=X(o,an,8.2+3.4*j);A.put(TOOTH,[[P(a0,1.35),P(X(o,an+9,4.6+3.2*j),.45)]],rad=.8,shade=1.05,drop=.3)
    A.put(SK,[[P(M(-14,8),7),P(M(-26,2),6.2),P(M(-34,4),5.4)]],rad=4,shade=.86,blot=.5,blotc=SKD,drop=.6);A.put(BLK,[[P(M(-37,4.4),3.6)]*2],rad=.6,drop=0)
    # ---- 前の足
    for i,(s,l) in enumerate(((-1,72),(1,70),(1,40),(-1,38))): arm(A,ground(i+4,s,l,0),11.5-i*.8,1.,1)
    im=A.finish((1.03,.98,1.),lift=.42).copy();im[(int(G)+4)*HD:]=0
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
def _mix(a,b,t): return tuple(int(u+(v-u)*t) for u,v in zip(a,b))
C6=lambda i,n:i/n*math.tau
idle=[Q(t=C6(i,5),h=46+1.6*math.sin(C6(i,5)),eye=[1,1,1,1,.9][i]) for i in range(5)];walk=[Q(t=C6(i,6),h=45+3*math.sin(C6(i,6)),lean=4+3*math.sin(C6(i,6)),sp=1+.13*math.sin(C6(i,6)),jaw=.3) for i in range(6)]
bite=[Q(lean=-14,h=50,jaw=.7,sp=.9),Q(lean=-22,h=54,jaw=1.2,sp=.85,x=-4,eye=1.1),Q(lean=-24,h=55,jaw=1.4,sp=.85,x=-5,eye=1.1),Q(lean=26,h=40,jaw=1.6,sp=1.1,x=14),Q(lean=22,h=38,jaw=.1,sp=1.1,x=14,eye=.6),Q(lean=8,h=44,jaw=.3,x=5)]
raise_=[Q(lean=-6,h=52+i%2,t=i*1.6,jaw=.9,eye=1.1,look=1) for i in range(4)]
ink=[Q(lean=-16,h=48,sw=1.08,sq=1.06,jaw=.1,eye=.6),Q(lean=-22,h=48,sw=1.14,sq=1.1,jaw=0,eye=.4),Q(lean=-22,h=48,sw=1.16,sq=1.12,jaw=0,eye=.3),Q(lean=16,h=42,sw=.92,sq=.92,jaw=1.7,x=6),Q(lean=12,h=42,sw=.95,sq=.93,jaw=1.6,x=5)]
under=[Q(lean=10,h=38,sq=.95,jaw=.5,t=i*1.6,eye=.8,sp=.95,look=1) for i in range(4)]
leap=[Q(h=30,sq=.78,sw=1.1,sp=1.15,eye=.7),Q(h=26,sq=.72,sw=1.14,sp=1.2,eye=.6),Q(h=62,sq=1.12,sw=.9,sp=.7,jaw=.8)];fall=[Q(h=48,sq=1.1,sw=.92,sp=1.15,up=.8,jaw=1.5,t=i*2,eye=1.1) for i in range(2)]
land=[Q(h=28,sq=.7,sw=1.2,sp=1.3,jaw=.9,eye=.3),Q(h=32,sq=.8,sw=1.12,sp=1.25,jaw=.7,eye=.3),Q(h=34,sq=.84,sw=1.08,sp=1.2,jaw=.6,eye=.4,t=1)]
roar=[Q(lean=-14,h=50+i%2*2,jaw=1.5+.2*(i%2),t=i*1.6,up=.45,eye=1.15,fm=1.) for i in range(4)];stagger=[Q(lean=30+2*math.sin(i*1.57),h=30,sq=.88,sw=1.04,jaw=.9,eye=.35,sp=1.2,t=i*1.57,look=-3+2*i,fm=.9) for i in range(4)]
death=[Q(lean=-18,h=54,jaw=1.7,up=.6,fm=1.2,eye=1.2),Q(lean=20,h=36,jaw=1.3,sq=.9,sp=1.2,fm=1.1,eye=.7),Q(lean=36,h=26,jaw=1,sq=.72,sw=1.1,sp=1.3,eye=.4,fm=.8),Q(lean=44,h=20,jaw=.8,sq=.56,sw=1.18,sp=1.35,eye=.2,fm=.5),Q(lean=48,h=17,jaw=.7,sq=.46,sw=1.24,sp=1.4,eye=.05,fm=.2),Q(lean=48,h=16,jaw=.7,sq=.42,sw=1.26,sp=1.4,eye=0,fm=.1)]
two=lambda ps:[dict(p,g=1.,fm=min(1.2,p['fm']+.4)) for p in ps]
B_=dict(idle=(6,1,idle),walk=(8,1,walk),bite=(7,0,bite),raise_=(9,1,raise_),ink=(7,0,ink),under=(8,1,under),leap=(8,0,leap),fall=(12,1,fall),land=(9,0,land),stagger=(6,1,stagger))
B_['raise']=B_.pop('raise_')
ANIMS=dict(B_,roar=(9,1,roar),death=(6,0,two(death)),**{k+'_2':(f,l,two(ps)) for k,(f,l,ps) in B_.items()},roar_2=(9,1,two(roar)))
def shade2(im): a=np.array(im).astype(float);a[...,:3]=a[...,:3]**2/255;return Image.fromarray(a.astype('uint8'),'RGBA')
def skin():
    A=Parts(192,28);N=lambda x:14
    A.put(SK,[[(-20,13,12),(212,13,12)]],rad=11,blot=.35,blotc=SKD,grit=.14,drop=0);A.tint(SKL,.4,[[(-20,6,2.4),(212,6,2.4)]],blur=2)
    for k in(-1,0,1):
        for u,v,r in((10,7,3),(27,10,2.4),(40,5,2.6),(56,9,2.2)): A.tint(SKD,.5,[[(64+k*64+u,v,r)]*2],blur=1)
    for i in range(-1,14):
        q=(i*16+8,20);A.put(PALE,[[P(q,5)]*2],rad=2.4,blot=.35,blotc=PALED,drop=.5);A.put(GUM,[[P(q,3)]*2],rad=1,shade=.8,drop=0);A.put(BLK,[[P(q,1.6)]*2],rad=.5,drop=0)
        for z in range(6): a=X(q,z*60+20,3.2);A.put(TOOTH,[[P(a,.8),P(X(q,z*60+20,1.6),.3)]],rad=.4,drop=0)
    im=A.finish((1.03,.98,1.),lift=.42);return shade2(Image.fromarray(im,'RGBA').crop((64*HD,1*HD,128*HD,27*HD)))
def corpse():
    A=Parts(64,40);S=lambda c,t,s=1,r=3:A.put(c,t,rad=r,shade=s,blot=.6,blotc=BLK,grit=.25,drop=.5)
    S(FACE,[[(20,22,3),(12,30,2.4),(5,28,2)]],.7);S(CLOTH,[[(40,22,5),(50,28,4),(60,24,2.6)]],.7);S(CLOTH,[[(20,18,7),(30,19,7.4),(41,20,6.4)]],1,5);S(WOOD,[[(38,14,2),(38,26,2)]],.9,1.4);S(CLOTH,[[(41,18,4.6),(52,15,3.6),(61,18,2.4)]],1);S(FACE,[[(21,16,3),(13,9,2.4),(5,11,2)]],1)
    A.put(FACE,[[(12,18,6.4)]*2],rad=5,blot=.5,blotc=FACED,drop=.5);A.put((60,70,58),[[(9,13,2.6),(15,12.4,2.6),(19,15,2)]],rad=1.6,drop=.3)
    for q in((9.6,17.4),(14,17)): A.put(BLK,[[P(q,1.5)]*2],rad=.4,drop=0)
    A.put(BLK,[[(11.6,21.4,1.4),(12,22.6,1.6)]],rad=.4,drop=0);A.tint((70,130,96),.4,[[(30,14,4),(50,16,3)]],blur=2);return shade2(Image.fromarray(A.finish((1,1,1.03),lift=.42),'RGBA'))
def save():
    R=os.path.join(HERE,'..','..','..');J=[p for f,l,ps in ANIMS.values() for p in ps]
    with Pool() as pool: I=pool.map(fig,J,2)
    it=iter(I);sheet(R,'drowned_octopus',{n:(f,l,[next(it) for _ in ps]) for n,(f,l,ps) in ANIMS.items()},cols=11);skin().save(os.path.join(R,'assets/sprites/octo_skin.png'));corpse().save(os.path.join(R,'assets/sprites/octo_corpse.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],bite[2],bite[3],ink[2],ink[3],fall[0],land[0],roar[0],stagger[0],two(idle)[2],two(death)[4]]
        with Pool() as pool: I=pool.map(fig,T)
        o=Image.new('RGB',(W*4*2,H*3*2+60),(38,40,52))
        for i,m in enumerate(I): m=preview(m,2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        s=skin();s=s.resize((s.width*2,s.height*2),0);[o.paste(s,(i*s.width,H*6),s) for i in range(4)];s=corpse();s=s.resize((128,80),0).crop((0,0,128,60));o.paste(s,(600,H*6),s)
        o.save(sys.argv[1])
    else: save()
