"""みの虫の古木（w3_treant 動く古木）。根を足にして歩く 枯れ木。みきの割れ目が たてに開く口。枝には 枝と葉の みのに くるまれた人たちが、みの虫のように ぶらさがる。
眠っている間は ただの木に見える。動きは scripts/enemies/cocoon_tree.gd。落ちてくる人の絵は cocoon_drop.png"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=296,176,164,128
BK=(112,92,78);BKD=(34,28,32);BKL=(160,138,112);MO=(96,26,30);BLK=(6,6,12);TO=(214,196,150);EY=(255,150,50);RP=(206,204,196);SK=(176,166,150);SKD=(82,66,76);C1=(118,90,62);C2=(104,92,60);C3=(132,98,62);CD=(34,28,36);MS=(104,126,62);HR=(44,34,34)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# ax,ay=前の枝うでの先（かたから） op=口 ey=目 sw=人のゆれ body=[のこっている人]
D=dict(x=0,lean=0.,t=0.,lp=None,arm=((26,-14),(52,-2),(64,20)),op=.25,ey=1,sw=0.,body=(1,1,1),ab=1,aa=0.,hh=0.)
def Q(**k): d=dict(D);d.update(k);return d
def body(A,o,s,an,c,sh=1,k=0):     # 枝と葉の「みの」に くるまれた人。顔だけ のぞく
    a=math.radians(an);R=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*s,o[1]+(x*math.sin(a)+y*math.cos(a))*s)
    A.put(c,[[P(R(0,0),2*s),P(R(0,9),6.6*s),P(R(.6,22),8*s),P(R(0,34),6*s),P(R(-.6,44),1.4*s)]],rad=5*s,shade=sh,blot=.55,blotc=CD,grit=.34,lines=.8,ang=80,drop=.55)
    rs=np.random.RandomState(k+3)
    for z in range(16):
        x=rs.rand()*12-6;y=8+rs.rand()*30;e=(x+rs.rand()*6-3,y+7+rs.rand()*5);A.put([(134,102,64),(112,84,52),(120,118,70),(150,120,80)][z%4],[[P(R(x,y),1.3*s),P(R(*e),.6*s)]],rad=.8*s,shade=sh*(.8+.3*rs.rand()),blot=.5,blotc=CD,drop=.4)
    f=R(2,12);A.put(BLK,[[P(f,4.8*s),P(R(2.4,15),4*s)]],rad=1,drop=.2);A.put(SK,[[P(f,3.7*s),P(R(3,15),2.8*s)]],rad=2.2*s,shade=sh*1.05,blot=.45,blotc=SKD,drop=.1)
    A.put(BLK,[[P(R(1,11.4),.95*s)]*2,[P(R(4.4,11.6),.95*s)]*2,[P(R(2.8,14.8),1*s),P(R(2.8,16.2),1.1*s)]],rad=.4,drop=0)
    for z in range(3): A.put(SK,[[P(R(4,24+z*2),1*s),P(R(8.6,22.4+z*2.4),.6*s)]],rad=.7*s,shade=sh,drop=.3)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX+p['x'],G-30+p['hh']);a=math.radians(p['lean']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));mv=p['lp'] is not None
    def root(dx,ph,sh,r):
        q=(p['lp'] or 0)+ph;f=(CX+p['x']+dx+(9*math.cos(q) if mv else 0),G-1-(max(0,8*math.sin(q)) if mv else 0));k=(mid(R(dx*.3,0),f,.55)[0]+dx*.16,min(o[1]+4,f[1]-16)+abs(dx)*.12);L=[R(dx*.25,-6),k,mid(k,f,.6),f];A.put(BK,[[P(L[0],r*1.7),P(L[1],r*1.25),P(L[2],r*.9),P(L[3],r*.35)]],rad=r,shade=sh,blot=.55,blotc=BKD,grit=.34,lines=.7,ang=70,drop=.5)
        for z in(-8,9): A.put(BK,[[P(L[2],r*.5),P(add(f,(z,1)),.7)]],rad=1.2,shade=sh*.9,blot=.5,blotc=BKD,drop=.3)
    root(-34,0,.6,5);root(26,2.2,.6,5)
    def br(pts,r,sh=1,rr=.3):
        L=[R(*q) if len(q)==2 else q[:2] for q in pts];n=len(L);A.put(BK,[[P(q,r*(1-(1-rr)*i/(n-1))) for i,q in enumerate(L)]],rad=max(1.4,r*.7),shade=sh,blot=.55,blotc=BKD,grit=.34,lines=.6,ang=40,drop=.5);return L[-1]
    def twigs(b,L,sh):
        for an,l in L: m=X(b,an,l*.55);A.put(BK,[[P(b,1.9),P(m,1.5),P(X(m,an-22,l*.5),.5)],[P(m,1.2),P(X(m,an+34,l*.4),.4)]],rad=1.1,shade=sh,blot=.5,blotc=BKD,drop=.35)
    sw=p['sw']
    def hang(b,l,i,c,s=.86,sh=.8):
        an=8*math.sin(t+i*2)+sw*(1 if i%2 else -1);e=X(b,90+an,l);A.put(RP,[[P(b,.9),P(e,.9)]],rad=.6,shade=sh,drop=.25)
        if p['body'][i]: body(A,e,s,an*1.3,c,sh,i)
        else: A.put(RP,[[P(add(e,(-2,4)),.8),P(add(e,(0,8)),.8),P(add(e,(3,4)),.8),P(e,.8)]],rad=.5,shade=sh,drop=.2)
    # うしろの枝と 人
    b=br([(-8,-74),(-30,-92),(-54,-96),(-74,-92)],6.4,.7);twigs(b,((200,16),(140,12)),.7);twigs(R(-40,-95),((250,20),(120,9)),.7);hang(R(-62,-94),10,0,C1,.84,.72)
    b=br([(2,-80),(5,-98),(-4,-110),(3,-122)],6,.78);twigs(b,((280,12),(220,12)),.78);twigs(R(2,-103),((320,20),(190,16)),.78)
    b=br([(8,-78),(26,-98),(44,-102),(56,-112)],5.4,.74);twigs(b,((300,12),(10,14)),.74);twigs(R(38,-101),((265,16),),.74);hang(R(30,-99),7,1,C2,.8,.76)
    # みき
    A.put(BK,[[P(R(0,2),20),P(R(-3,-18),17),P(R(1,-42),17.5),P(R(-1,-66),16),P(R(1,-80),11)]],rad=13,blot=.55,blotc=BKD,grit=.36,lines=1.,ang=86+p['lean'],drop=.6)
    for x0,x1 in((-13,-11),(12,13),(-7,-9)): A.tint(BKD,.7,[[P(R(x0,4),1),P(R(x1,-30),.8),P(R(x0*.8,-68),.7)]],blur=.5)
    A.tint(MS,.7,[[P(R(-15,-30),5),P(R(-14,-14),4)],[P(R(-13,-70),4),P(R(-6,-76),3)]],blur=1.3);A.put(BKL,[[P(R(-12,-52),4.4)]*2],rad=2.4,shade=.8,blot=.6,blotc=BKD,drop=.4);A.put(BKD,[[P(R(-12,-52),2)]*2],rad=1,drop=0)
    # 口（たての割れ目）と 目
    op=p['op'];wd=2.2+7.5*op;mp=[R(9,-44),R(9+wd*.8,-36),R(8+wd,-22),R(7+wd*.6,-8),R(6,-1),R(6-wd*.7,-10),R(6-wd,-24),R(7-wd*.6,-37)];A.put(BKL,polys=[[mid(R(7,-22),q,1.2) for q in mp]],rad=2,shade=.95,blot=.5,blotc=BKD,drop=.4);A.put(BLK,polys=[mp],rad=.8,drop=0)
    if op>.2:
        A.put(MO,[[P(R(7,-14),wd*.45),P(R(7+w,-6),wd*.3)]],rad=1.6,drop=0)
        for z in range(6):
            y=-39+z*6.6;k=wd*(1-abs(y+22)/26.)
            for s in(-1,1): q=R(7+s*max(1,k*1.05),y);A.put(TO,[[P(q,1.7),P(R(7+s*(k*.35),y+1.6),.5)]],rad=.9,blot=.4,blotc=(130,100,60),drop=.25)
    for x,y in((2,-58),(14,-55)):
        q=R(x,y);A.put(BKL,[[P(add(q,(-3.6,-2.6)),1.6),P(add(q,(3.4,-1.6 if x>9 else -3.6)),1.4)]],rad=1,shade=.95,blot=.5,blotc=BKD,drop=.4)
        if p['ey']: A.put(BLK,[[P(q,3.4)]*2],rad=.8,drop=0);A.put(EY,[[P(add(q,(.8,.3)),1.5+.4*op)]*2],rad=.6,shade=1.5,drop=0)
        else: A.put(BKD,[[P(add(q,(-2.4,0)),.9),P(add(q,(2.4,.4)),.9)]],rad=.5,drop=0)
    root(-18,3.6,1.,6);root(40,5.2,.95,5.4);root(12,1.2,1.05,6)
    # 前の うで（枝）と みのをふりまわす
    s=(13,-66);pts=[s]+[(s[0]+x,s[1]+y) for x,y in p['arm']];e=br(pts,7,1.05,.36);m=R(*pts[-2])
    d=math.degrees(math.atan2(e[1]-m[1],e[0]-m[0]))
    for z in(-48,-18,14,44): A.put(BK,[[P(e,2),P(X(e,d+z,8),1.4),P(X(X(e,d+z,8),d+z+18,8),.5)]],rad=1.1,shade=1.05,blot=.5,blotc=BKD,drop=.4)
    if p['ab']:
        an=p['aa'];q=X(e,90+an,8);A.put(RP,[[P(e,1),P(q,1)]],rad=.6,drop=.25);body(A,q,.95,an,C3,1.,2)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin
sleep=[Q(ey=0,op=0,lean=0,arm=((22,-16),(46,-20),(62,-10)),t=1)]
idle=[Q(t=c(i,4),lean=1.5*S(c(i,4)),op=.25+.08*S(c(i,4)),aa=6*S(c(i,4)+1),arm=((26,-14),(50,-6+2*S(c(i,4))),(62,12+3*S(c(i,4))))) for i in range(4)]
walk=[Q(t=c(i,6),lp=c(i,6),lean=4*S(c(i,6)),hh=-2*abs(S(c(i,6))),aa=-10*S(c(i,6)),sw=9*S(c(i,6)),arm=((26,-14),(50,-6),(62,12+4*S(c(i,6))))) for i in range(6)]
wake=[Q(op=.6,lean=-4,sw=10,t=1,arm=((24,-20),(44,-34),(52,-38)),aa=14),Q(op=1.1,lean=-9,sw=20,t=2,arm=((22,-26),(36,-46),(42,-48)),aa=-20)]
swing=[Q(op=.5,lean=-9,arm=((8,-26),(-8,-48),(-30,-50)),aa=20,t=1),Q(op=.7,lean=-13,arm=((4,-28),(-16,-46),(-40,-44)),aa=34,t=2,sw=-12),Q(op=.7,lean=-14,arm=((4,-28),(-17,-46),(-42,-43)),aa=38,t=2.4,sw=-14),Q(op=1.,lean=13,arm=((30,-2),(58,16),(74,30)),aa=-74,t=3,sw=22),Q(op=.7,lean=10,arm=((28,2),(50,24),(64,44)),aa=-34,t=4,sw=10)]
shake=[Q(op=.8,lean=7*(1 if i%2 else -1),sw=26*(1 if i%2 else -1),t=i*1.7,arm=((26,-18),(48,-22),(62,-14)),aa=30*(1 if i%2 else -1),x=2 if i%2 else -2,hh=2) for i in range(4)]
tired=[Q(op=.95+.12*S(i*3.),lean=11+i,hh=5,ey=1,body=(0,0,0),t=i*2.,arm=((22,4),(36,26),(40,50)),ab=0,sw=4) for i in range(2)]
hurt=[Q(op=.9,lean=-10,sw=-18,t=1,x=-4),Q(op=.6,lean=-4,sw=-8,t=2,x=-2)]
death=[Q(op=1.2,lean=-10,sw=-22,t=1,x=-4),Q(op=1.,lean=8,hh=8,sw=20,t=2,arm=((20,4),(34,26),(40,46)),ab=0,body=(1,0,1)),Q(op=.8,lean=42,hh=16,ey=0,t=2,arm=((20,6),(32,24),(44,34)),ab=0,body=(0,0,0)),Q(op=.6,lean=80,hh=18,ey=0,t=2,arm=((14,-10),(30,-20),(44,-24)),ab=0,body=(0,0,0))]
ANIMS=dict(sleep=(1,1,sleep),idle=(5,1,idle),walk=(6,1,walk),wake=(5,0,wake),swing=(7,0,swing),shake=(12,1,shake),tired=(4,1,tired),hurt=(8,0,hurt),death=(6,0,death))
def drop():     # 上から落ちてくる人（1まい）
    A=Parts(48,96);A.put(RP,[[P((24,-4),1.2),P((24,30),1.2)]],rad=.8,drop=.2);body(A,(23,30),1.25,0,C2,1.,1);q=np.asarray(Image.fromarray(A.finish((1.,1.,1.02),lift=.42),'RGBA')).astype(float).copy();q[...,:3]=q[...,:3]**2/255;return Image.fromarray(q.round().astype('uint8'),'RGBA')
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'cocoon_tree',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()},cols=8);save_small(drop(),os.path.join(R,'assets/sprites/cocoon_drop.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[sleep[0],idle[0],walk[1],wake[1],swing[2],swing[3],shake[0],tired[0],death[3]]
        o=Image.new('RGB',(W*3*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
