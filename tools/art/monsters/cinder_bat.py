"""火の粉コウモリ（ember_bat）。燃えのこった骨と炭でできたコウモリ。つばさは ふいごの革で、はばたくたびに火の粉が落ちる。
_1 は体じゅうに火がついて、落ちてくるとき。動きは scripts/enemies/ember_bat.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=130,96,65,50
COAL=(58,48,50);COALD=(18,12,16);LEA=(128,58,34);LEAD=(40,16,16);BONE=(188,168,138);FIRE=(255,124,32);YEL=(255,230,140);RED=(200,46,20);BLK=(8,3,5)
P=lambda q,r:(q[0],q[1],r)
D=dict(w=0,rot=10,op=1,hot=0,fold=0,y=0,s=1)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);q=math.radians(p['rot']);c=(CX,CY+p['y']);R=lambda x,y:(c[0]+x*math.cos(q)-y*math.sin(q),c[1]+x*math.sin(q)+y*math.cos(q));hot=p['hot'];w=p['w'];fo=p['fold']
    def wing(s,sh):
        L=1-fo*.55;o=R(-1*s-1,-4);e=(o[0]+(-13*s-4)*L,o[1]-w*13-6);wr=(e[0]+(-15*s-3)*L,e[1]-w*9+3);tip=[(wr[0]+(-6*s-2)*L,wr[1]+14+w*4),(wr[0]+(4*s)*L,wr[1]+20+w*3),(e[0]+(4*s)*L,e[1]+22+w*2)]
        A.put(LEA,polys=[[o,e,wr,(wr[0]-9*s*L,wr[1]-1),tip[0],(tip[0][0]+5*s*L,tip[0][1]-4),tip[1],(tip[1][0]+5*s*L,tip[1][1]-5),tip[2],R(-2,6)]],rad=2.4,shade=sh,lines=.25,ang=70,blot=.6,blotc=LEAD,drop=.4)
        for z in(tip[0],tip[1],(wr[0]-9*s*L,wr[1]-1)): A.put(COAL,[[P(wr,1.2),P(z,.6)]],rad=.8,shade=sh*1.2,drop=.3)
        A.put(BONE,[[P(o,2),P(e,1.6),P(wr,1.4)]],rad=1.4,shade=sh,blot=.5,blotc=COALD);A.put(BONE,[[P(wr,1),P((wr[0]+2*s,wr[1]-5),.4)]],rad=.6,shade=sh)
        for a,b in((tip[0],tip[1]),(tip[1],tip[2])): A.tint(FIRE,.9,[[P(a,1.3),P(((a[0]+b[0])/2,(a[1]+b[1])/2-4),1),P(b,1.3)]],blur=.6);A.tint(YEL,.8,[[P(a,.6),P((a[0],a[1]-2),.4)]],blur=.3)
        for k in range(3): u=(.35+k*.2);z=(o[0]+(wr[0]-o[0])*u,o[1]+(wr[1]-o[1])*u+8);A.tint(FIRE,.7,[[P(z,1.2)]*2],blur=.7)
    wing(-1,.62)
    A.put(COAL,[[P(R(-7,5),3),P(R(-2,2),6.4),P(R(4,-1),6.6)]],rad=5,blot=.6,blotc=COALD,grit=.3)
    for k in range(4): A.put(BONE,[[P(R(-4+k*2.6,-3),.7),P(R(-3+k*2.8,3),.9),P(R(-4+k*2.4,8),.5)]],rad=.8,drop=.4,blot=.4,blotc=COALD)
    A.tint(FIRE,.9,[[P(R(-3,2),1.6),P(R(3,3),2)]],blur=1.1);A.tint(YEL,.7,[[P(R(1,3),1)]*2],blur=.6)
    for s in(-1,2): A.put(BONE,[[P(R(-7+s,7),1),P(R(-10+s,12),.8),P(R(-8+s,15),.4)]],rad=.7)
    # 頭がい骨の頭
    h=R(12,-5);S=lambda x,y:(h[0]+x*math.cos(q)-y*math.sin(q),h[1]+x*math.sin(q)+y*math.cos(q));op=p['op']
    for x in(-4,0): A.put(COAL,polys=[[S(x-2,-4),S(x-5,-15),S(x+3,-5)]],rad=1.4,shade=1.1,blot=.4,blotc=RED)
    A.put(BONE,[[P(S(-1,-1),6),P(S(4,1),4.4),P(S(9,1.6),2.4)]],rad=4,blot=.5,blotc=COALD);A.put(BLK,[[P(S(2.6,-1.6),2)]*2],rad=.8,drop=0);A.tint(YEL,1,[[P(S(3,-1.4),1)]*2],blur=.4);A.put(BLK,[[P(S(8.6,.4),.8)]*2],rad=.4,drop=0)
    A.put(BLK,polys=[[S(0,4),S(10,3.4),S(9,5+op),S(1,6.4+op)]],rad=.6,drop=0);A.tint(FIRE,1,[[P(S(3,5+op*.5),1+op*.2),P(S(7,5+op*.5),.6+op*.1)]],blur=.6);A.put(BONE,[[P(S(-1,5+op*.6),1.6),P(S(5,7+op),1.5),P(S(9,5.6+op),.9)]],rad=1.2,blot=.4,blotc=COALD)
    for k in range(4): A.put((236,224,196),polys=[[S(3+k*1.8,3.6),S(4.4+k*1.8,3.6),S(3.8+k*1.8,6.4)]],rad=.4,drop=0)
    wing(1,1)
    if hot: A.tint(FIRE,.6*hot,[[P(R(-8,3),8),P(R(6,-2),9)]],blur=3);A.tint(YEL,.6*hot,[[P(R(-3,2),4),P(R(6,-1),4)]],blur=2)
    im=A.finish((1.05,.98,.95),lift=.42);r=np.random.RandomState(int(w*10)+20)
    for i in range(9+int(hot*26)): x,y=c[0]+r.randint(-26,24),c[1]+r.randint(-4,30)-hot*20;px(im,(x,y),[(255,150,40),(255,226,130),(220,60,20)][i%3])
    return Image.fromarray(im,'RGBA')
fly=[Q(w=math.cos(i/6*2*math.pi),y=math.sin(i/6*2*math.pi)*2) for i in range(6)];swoop=[Q(w=1.1,rot=-14,op=3),Q(w=1.2,rot=-20,op=4,hot=.3),Q(w=1.2,rot=-20,op=5,hot=.5),Q(w=.2,rot=34,op=7,fold=.7,hot=.6),Q(w=.1,rot=34,op=7,fold=.8,hot=.6),Q(w=-.6,rot=10,op=3),Q(w=.6,rot=0)]
shake=[Q(w=(-1)**i*.9,rot=-6,op=5,hot=.4,y=i%2) for i in range(6)];hurt=[Q(w=.9,rot=-34,op=5,fold=.3)]*2;fall=[Q(w=1.1,rot=50+i*50,op=6,fold=.4,hot=1) for i in range(6)];death=[Q(w=-.4,rot=30,op=3,fold=.6,y=8),Q(w=-.8,rot=10,op=2,fold=.7,y=12),Q(w=-.9,rot=4,op=1,fold=.7,y=14)]
ANIMS=dict(idle=(9,1,fly),walk=(11,1,fly),swoop=(10,0,swoop),shake=(14,1,shake),hurt=(8,0,hurt),fall=(12,1,fall),death=(8,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'cinder_bat',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[fly[0],fly[2],fly[3],swoop[2],swoop[3],shake[1],hurt[0],fall[0],fall[2],death[2]]
        o=Image.new('RGB',(W*5*3,H*2*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%5*W*3,i//5*H*3),m)
        o.save(sys.argv[1])
    else: save()
