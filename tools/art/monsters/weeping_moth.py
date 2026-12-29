"""泣き顔の蛾（w3_moth りんぷんの蛾）。羽のもように 泣いている人の顔がうかぶ。体は 白い布にくるまれた 小さな人。
正面を向いて飛ぶ。動きは scripts/enemies/weeping_moth.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=200,150,100,66
WI=(150,122,96);WID=(60,40,48);WIL=(220,196,150);FA=(226,208,176);FAD=(130,92,90);BLK=(6,6,12);TEA=(120,190,200);CLO=(206,198,184);CLD=(104,90,100);SK=(170,150,140);SKD=(78,58,74);FUR=(196,178,150);FUD=(84,64,68);RED=(255,90,60);OR=(196,104,54);DK=(44,32,40)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(t=0.,y=0.,rot=0.,op=1.,dr=0.,cry=.3,j=.2,dead=0.,g=0.,fold=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX,CY+p['y']);a=math.radians(p['rot']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));w=math.sin(t);op=p['op'];cry=p['cry'];g=p['g']
    for s in(-1,1):   # 羽
        f=lambda x,y:R(s*(4+x*op),y+p['dr']*x*.012+(1-op)*x*.12*(1 if y<6 else -.4));sh=1. if s>0 else .88
        lo=[(0,6),(20,8),(40,18),(50,36),(44,52),(36,44),(30,58),(22,46),(12,50),(4,28)];up=[(0,-8),(18,-32),(44,-50),(72,-54),(88,-44),(84,-26),(86,-12),(70,4),(46,14),(20,12),(0,8)]
        A.put(WI,polys=[[f(*q) for q in lo]],rad=3.4,shade=sh*.86,blot=.6,blotc=WID,grit=.36,drop=.5)
        A.put(OR,[[P(f(30,30),7*max(.4,op)),P(f(32,36),6*max(.4,op))]],rad=3,shade=sh*.8,blot=.5,blotc=WID,grit=.3,drop=.1);A.put(BLK,[[P(f(31,33),3.4*max(.4,op))]*2],rad=1,drop=0)
        A.put(WI,polys=[[f(*q) for q in up]],rad=4,shade=sh,blot=.55,blotc=WID,grit=.36,drop=.6)
        for q in((82,-42),(80,-24),(80,-12),(66,0),(46,9)): A.put(WID,[[P(f(*q),2.6)]*2],rad=1.2,shade=1.2*sh,drop=.1)
        for q0,q1 in(((2,-6),(70,-50)),((2,-4),(82,-28)),((2,0),(72,0)),((2,4),(44,12))): A.tint(WID,.6,[[P(f(*q0),1.3),P(f(*q1),.5)]],blur=.5)
        # 顔のもよう
        c=lambda u,v:f(50+u,-22+v);k=max(.34,op);E=lambda u,v,r:[P(c(u-r*.4,v),r*(.55+.45*k)),P(c(u+r*.4,v),r*(.55+.45*k))]
        A.put(FA,[E(0,-5,15),E(0,6,11)],rad=6,shade=sh*1.04,blot=.5,blotc=FAD,grit=.3,drop=.12)
        for u in(-7,7): A.put(BLK,[[P(c(u-2.6,-6+cry),2.8*k+.5),P(c(u+2.6,-6-cry),3.*k+.5)]],rad=1,drop=0);A.tint(FAD,.8,[[P(c(u-5,-12),1.1),P(c(u+4*(1 if u*s<0 else 1),-14),1.1)]],blur=.5)
        for u in(-7,7):   # なみだ
            l=6+12*cry;A.put(TEA if g<=0 else (255,200,130),[[P(c(u,-3),1.2),P(c(u,-3+l*.6),1.5),P(c(u,-3+l),1.9)]],rad=1,shade=1.1,drop=0)
            if g>0: A.tint(RED,.8*g,[[P(c(u,-6),4.6)]*2],blur=2);A.put(RED,[[P(c(u,-6),1.5)]*2],rad=.7,shade=1.4,drop=0)
        A.put(BLK,[[P(c(-3.4,7),1.4),P(c(0,6+cry),2.2+1.6*cry),P(c(3.4,7),1.4)],[P(c(0,8),2+1.2*cry),P(c(0,8+5*cry),2+1.6*cry)]],rad=.9,drop=0)
        for z in range(9): q=f(8+z*8.4,-14-z*4.6);A.put(WIL,[[P(q,1.2),P(add(q,(s*3,-3)),.4)]],rad=.7,shade=sh,drop=.15)
    # 体：布にくるまれた人
    A.put(CLO,[[P(R(0,2),8.4),P(R(0,18),8.6),P(R(1*w,34),6),P(R(3*w,48),2.4)]],rad=6.4,blot=.5,blotc=CLD,grit=.14,drop=.6)
    for z in range(7): y=5+z*5.6;A.tint(CLD,.75,[[P(R(-8+z*.7,y),.8),P(R(0,y+3),1),P(R(8-z*.7,y-1),.8)]],blur=.5)
    A.put(CLO,[[P(R(3*w,47),1.8),P(R(5*w,58),1)],[P(R(3*w,46),1.4),P(R(4*w-4,55),.6)]],rad=1,blot=.4,blotc=CLD,drop=.3)
    for s in(-1,1):   # くんだ手
        A.put(SK,[[P(R(s*8,8),2.4),P(R(s*6,16),2),P(R(-s*2,14),1.6)]],rad=1.6,blot=.5,blotc=SKD,drop=.4);[A.put(SK,[[P(R(-s*2,13+z*1.4),1),P(R(-s*6,12+z*2),.6)]],rad=.7,drop=.25) for z in range(3)]
    for z in range(26): u=z*2.399;q=R(math.cos(u)*(3+z*.28),-5+math.sin(u)*(1.5+z*.13));A.put(FUR,[[P(q,1.7),P(X(q,math.degrees(u)+p['rot'],5.4),.5)]],rad=1,shade=.86+.12*(z%3),blot=.4,blotc=FUD,drop=.3)
    h=R(0,-15);A.put(SK,[[P(h,7.4),P(R(0,-10),5)]],rad=5.4,blot=.5,blotc=SKD,grit=.14,drop=.55);A.put(CLO,[[P(R(-7,-14),2.6),P(R(-4,-21),3),P(R(4,-21),3),P(R(7,-14),2.6)]],rad=2.2,blot=.5,blotc=CLD,drop=.4)
    for s in(-1,1): A.put(BLK,[[P(R(s*3.2,-15.4),2.3)]*2],rad=.7,drop=0);A.put(RED if g>0 or p['dead']<.6 else BLK,[[P(R(s*3.2,-15.2),.8+.6*g)]*2],rad=.4,shade=1.4,drop=0)
    A.put(BLK,[[P(R(0,-10),1.4),P(R(0,-9+4*p['j']),1.4+1.2*p['j'])]],rad=.5,drop=0)
    for s in(-1,1):   # くしの しょっかく
        L=[R(s*2,-21),R(s*9,-32+w),R(s*18,-37+2*w),R(s*26,-36+3*w)];A.put(DK,[[P(q,1.3-.25*i) for i,q in enumerate(L)]],rad=.9,shade=1.3,drop=.3);Ls=spline(L,5)
        for i,q in enumerate(Ls[2:]): A.put(FUR,[[P(q,.7),P(add(q,(s*1.4,-4.6)),.35)],[P(q,.7),P(add(q,(s*2,4)),.35)]],rad=.5,shade=.9,drop=0)
    im=A.finish((1.,1.,1.02),lift=.42);return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin
idle=[Q(t=c(i,6),op=[1,.82,.5,.3,.55,.86][i],dr=[-6,-2,6,10,4,-4][i],y=[0,-1,-3,-4,-2,-1][i],cry=.3+.2*S(c(i,6))) for i in range(6)]
stare=[Q(t=c(i,4),op=1.04+.02*(i%2),dr=-10,cry=1.+.2*(i%2),g=.5+.5*(i%2),j=1.2) for i in range(4)]
shed=[Q(t=c(i,4),op=[1,.7,1,.7][i],dr=[-8,6,-8,6][i],rot=[-10,-6,10,6][i],cry=.8,j=.8) for i in range(4)]
rest=[Q(t=c(i,4),op=.5+.1*S(c(i,4)),dr=26,y=-2,cry=.1,j=.4+.2*S(c(i,4)),rot=3*S(c(i,4))) for i in range(4)]
hurt=[Q(rot=18,op=.7,dr=12,j=1.3,cry=1),Q(rot=8,op=.9,j=.8,cry=.7)]
death=[Q(rot=-14,op=1.05,j=1.4,cry=1.3),Q(rot=24,op=.6,dr=20,j=1.2,t=1,cry=1),Q(rot=64,op=.42,dr=30,t=2,dead=1,y=-6,cry=.6),Q(rot=86,op=.34,dr=36,t=2,dead=1,y=-12,cry=.4),Q(rot=88,op=.32,dr=36,t=2,dead=1,y=-12,cry=.4)]
ANIMS=dict(idle=(10,1,idle),walk=(10,1,idle),stare=(10,1,stare),shed=(12,1,shed),rest=(6,1,rest),hurt=(8,0,hurt),death=(8,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'weeping_moth',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[3],stare[1],shed[0],rest[0],death[3]]
        o=Image.new('RGB',(W*6*2,H*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%6*W*2,0),m)
        o.save(sys.argv[1])
    else: save()
