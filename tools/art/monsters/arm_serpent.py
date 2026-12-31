"""うで継ぎのへび（w3_snake 沼へび）。沼にしずんだ人のうでが、手首をにぎりあって つながったへび。頭は大きな手で、手のひらに口がある。
どろの中から、助けをもとめる手のふりをして待つ（bait）。動きは scripts/enemies/arm_serpent.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=260,150,138,100
SKS=[(176,160,132),(140,150,126),(168,142,130),(126,136,120)];SKD=(58,56,62);CL=[(92,70,60),(60,82,84),(104,52,56)];CLD=(30,24,34);NAIL=(90,76,60);BLK=(6,6,12);MOU=(156,44,60);MOD=(56,10,28);TO=(232,222,196);MUD=(74,62,48);MUDD=(28,22,26);MUL=(140,150,80);EYE=(230,220,150);PUR=(110,60,110)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# head＝手首の場所（足もとの中心から）、ha＝手の向き、op＝指のひらき、sink＝どろにしずむ量
D=dict(t=0.,head=(34,62),ha=20,op=.5,sink=0.,tail=(-66,8),mud=0.,mode=0,wv=1.,dead=0.)
def Q(**k): d=dict(D);d.update(k);return d
def arm(A,a,b,i,s=1,sh=1):
    """a から b へのびる うで1本。b の先の手が つぎの手首をにぎる"""
    c=SKS[i%4];an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));A.put(c,[[P(a,5.6*s),P(mid(a,b,.35),6.4*s),P(mid(a,b,.8),4.4*s),P(b,3.8*s)]],rad=4.4,shade=sh,blot=.55,blotc=SKD,grit=.2,drop=.65)
    if i%3==0: k=CL[i//3%3];A.put(k,[[P(a,7*s),P(mid(a,b,.3),7.2*s)],[P(mid(a,b,.3),6.6*s),P(add(mid(a,b,.46),(0,3)),3*s)]],rad=3,shade=sh,blot=.5,blotc=CLD,lines=.4,ang=-an,drop=.4)
    if i%4==1: A.put((190,150,80),[[P(X(mid(a,b,.78),an+90,-4.6*s),1.3),P(X(mid(a,b,.78),an+90,4.6*s),1.3)]],rad=1,shade=sh,drop=.3)
    A.tint(PUR,.4,[[P(X(mid(a,b,.4),an-90,2),1.6),P(X(mid(a,b,.7),an-90,1),1)]],blur=1)
    for z in range(4): q=X(b,an,1+z*2.5);A.put(c,[[P(X(q,an+90,-4.6*s),1.7*s),P(X(q,an,1),1.9*s),P(X(q,an+90,4.2*s),1.5*s)]],rad=1.3,shade=sh*1.07,blot=.4,blotc=SKD,drop=.4);A.put(NAIL,[[P(X(q,an+90,4.6*s),.9)]*2],rad=.5,shade=sh,drop=.1)
def head(A,o,an,op,t,dead=0,s=1.25):
    c=SKS[0];n=lambda x,y:(lambda b:(o[0]+(x*math.cos(b)-y*math.sin(b))*s,o[1]+(x*math.sin(b)+y*math.cos(b))*s))(math.radians(an))
    def finger(b,a0,cu,l,sh):
        q=n(*b);p1=X(q,an+a0,l*.42*s);p2=X(p1,an+a0+cu,l*.34*s);p3=X(p2,an+a0+cu*2.1,l*.3*s);A.put(c,[[P(q,3.9*s),P(p1,3.3*s),P(p2,2.7*s),P(p3,1.7*s)]],rad=2.8,shade=sh,blot=.5,blotc=SKD,grit=.16,drop=.6)
        for v in(p1,p2): A.put(c,[[P(v,3.1*s)]*2],rad=2,shade=sh*1.1,drop=.2)
        A.put(NAIL,[[P(p3,1.6*s),P(X(p3,an+a0+cu*2.5,5*s),.4)]],rad=.9,shade=sh*1.1,drop=.3)
    finger((8,7),62*op+16,-26-14*op,24,.72);finger((14,5),44*op+8,-20*op-14,27,.8)
    A.put(c,[[P(n(-4,0),6.4*s),P(n(6,0),9.4*s),P(n(14,0),9*s)]],rad=7,blot=.55,blotc=SKD,grit=.18,drop=.6)
    m=n(12,1);A.put(MOD,[[P(n(8,1),(2+3.2*op)*s),P(n(16,1),(2.4+4*op)*s)]],rad=2,shade=.7,drop=.1);A.tint(MOU,.8,[[P(n(8,1),2*s)]*2],blur=1.6)
    for z in range(9): b=-100+z*25;r=(4+4*op)*s;q=(n(13,1)[0]+math.cos(math.radians(an+b))*r*1.1,n(13,1)[1]+math.sin(math.radians(an+b))*r);A.put(TO,[[P(q,1.4*s),P(mid(q,n(13,1),.45),.35)]],rad=.8,shade=1.1,drop=.3)
    finger((14,-5),-44*op-6,20*op+14,29,1.05);finger((8,-7),-66*op-12,26+12*op,26,1.);finger((-1,-7),-100*op-20,30,18,.96)
    e=n(-3,-4);A.put(BLK,[[P(e,3*s)]*2],rad=.8,drop=0);A.put(EYE,[[P(e,2.3*s)]*2],rad=1.4,shade=1.1,drop=0)
    if dead<.6: A.put(BLK,[[P(add(e,(.6,.2)),.9*s)]*2],rad=.3,drop=0)
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX,G);sk=p['sink'];w=math.sin(t)
    def mud(k):
        if k<=0: return
        A.put(MUD,[[P((o[0]-30*k,G+1),3),P((o[0],G-2),5+2*k),P((o[0]+32*k,G+1),3)]],rad=4,blot=.6,blotc=MUDD,grit=.3,drop=.2)
        for z in range(6): q=(o[0]-26*k+z*10*k,G-4-3*abs(math.sin(t+z*1.7)));A.put(MUL if z%2 else MUD,[[P(q,2.4+z%2)]*2],rad=1.6,blot=.4,blotc=MUDD,drop=.2)
    if p['mode']==1:   # 助けをもとめる手だけ
        b=(o[0]+3*w,G-20+sk);a=(o[0]-2,G+8+sk);A.put(SKS[0],[[P(a,6),P(b,4.4)]],rad=4,blot=.55,blotc=SKD,grit=.2,drop=.5);A.put(CL[1],[[P(a,8),P(mid(a,b,.45),7)]],rad=3,blot=.5,blotc=CLD,lines=.4,ang=80,drop=.4)
        for z in range(5): an=-140+z*24+9*w;m=X(b,an,8);A.put(SKS[0],[[P(b,3.4),P(m,2.1),P(X(m,an+10*math.sin(t+z),6.4),1.2)]],rad=1.8,blot=.5,blotc=SKD,drop=.45)
        A.put(SKS[0],[[P(add(b,(0,1)),5)]*2],rad=3.4,blot=.5,blotc=SKD,drop=.3);mud(1.)
    elif p['mode']==2:   # まっすぐ つき出る
        n=5;hh=p['head'][1];L=[(o[0]+5*math.sin(t+i*.9),G+6-(hh+6)*i/n) for i in range(n+1)]
        for i in range(n): arm(A,L[i],L[i+1],i,1.05)
        head(A,L[-1],p['ha'],p['op'],t);mud(1.3)
    else:
        h=(o[0]+p['head'][0],G-p['head'][1]+sk);tl=(o[0]+p['tail'][0],G-p['tail'][1]+sk);gy=G-7+sk;wv=p['wv'];L=spline([tl,(o[0]-46,gy-7*wv*(1+math.sin(t))),(o[0]-26,gy),(o[0]-4,gy-1-6*wv*(1+math.sin(t+2))),(o[0]+14,gy-2),mid((o[0]+20,gy-14),h,.4,-6),h],12);m=len(L);ns=9;K=[L[int(i*(m-1)/ns)] for i in range(ns+1)]
        for i in range(1,6):   # 足のように はう手
            q=K[i];f=(q[0]+7*math.sin(t+i*1.3),G-2+sk*.4);A.put(SKS[(i+2)%4],[[P(q,3),P(mid(q,f,.5,-3),2.4),P(f,2)]],rad=1.8,shade=.7,blot=.5,blotc=SKD,drop=.4);[A.put(SKS[(i+2)%4],[[P(f,1.4),P(add(f,(5,-1+z*1.4)),.7)]],rad=.8,shade=.75,drop=.2) for z in range(3)]
        A.put(SKS[1],[[P(K[0],3),P(X(K[0],200,8),1.6)]],rad=1.6,drop=.3)
        for i in range(ns): arm(A,K[i],K[i+1],i,.78+.3*math.sin(i/ns*2.6))
        head(A,h,p['ha'],p['op'],t,p['dead']);mud(p['mud'])
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),head=(32+3*S(c(i,4)),62+2*C(c(i,4))),ha=14+6*S(c(i,4)),op=.45+.15*S(c(i,4))) for i in range(4)];walk=[Q(t=c(i,6),head=(40+4*S(c(i,6)),46+3*C(c(i,6))),ha=6+6*S(c(i,6)),op=.4) for i in range(6)]
strike=[Q(head=(20,74),ha=-10,op=.8),Q(head=(6,78),ha=-16,op=1.2,t=1),Q(head=(3,79),ha=-18,op=1.3,t=1.4),Q(head=(82,34),ha=16,op=1.3,t=2,wv=.3),Q(head=(90,28),ha=14,op=.05,t=3,wv=.3),Q(head=(58,46),ha=10,op=.3)]
dive=[Q(head=(40,40),ha=60,sink=10,mud=.6),Q(head=(30,24),ha=80,sink=34,mud=1.1,t=1),Q(head=(20,10),ha=90,sink=64,mud=1.2,t=2)];bait=[Q(mode=1,t=c(i,4)) for i in range(4)]
erupt=[Q(mode=2,head=(0,40),ha=-90,op=.9,t=0),Q(mode=2,head=(0,80),ha=-90,op=1.3,t=1),Q(mode=2,head=(0,82),ha=-90,op=.05,t=2),Q(mode=2,head=(0,76),ha=-70,op=.1,t=3)]
flop=[Q(head=(62+[0,3,0,-3][i],20+[0,3,5,2][i]),ha=30,op=.7,t=c(i,4),wv=.4,mud=.8) for i in range(4)]
hurt=[Q(head=(14,70),ha=-40,op=1.2,t=2),Q(head=(22,66),ha=-20,op=.8,t=2)]
death=[Q(head=(10,80),ha=-70,op=1.4),Q(head=(40,50),ha=30,op=1.1,t=1,dead=.7),Q(head=(66,14),ha=40,op=.8,t=2,wv=.2,dead=1),Q(head=(70,9),ha=20,op=.7,t=2,wv=0,dead=1),Q(head=(70,8),ha=18,op=.7,t=2,wv=0,dead=1)]
ANIMS=dict(idle=(5,1,idle),walk=(9,1,walk),strike=(8,0,strike),dive=(8,0,dive),bait=(6,1,bait),erupt=(10,0,erupt),flop=(7,1,flop),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'arm_serpent',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],strike[2],strike[3],strike[4],dive[1],bait[0],erupt[1],erupt[2],flop[0],hurt[0],death[3]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
