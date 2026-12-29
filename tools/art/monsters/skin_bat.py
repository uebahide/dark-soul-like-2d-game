"""城のコウモリ（bat）＝皮ばりコウモリ。目のない顔に、丸い歯の口。つばさは ぬい合わせた人の皮。音で相手をさがす。
天じょうから まゆのように ぶら下がる。動きは scripts/enemies/bat.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,CX,CY=96,76,48,38
FUR=(98,82,84);SKIN=(186,140,118);SKD=(122,76,72);BONE=(214,192,164);BLK=(10,5,9);MEAT=(166,48,52);DARK=(56,42,48)
P=lambda q,r:(q[0],q[1],r);add_=add
D=dict(w=-30,fold=0,rot=0,mouth=.3,hang=0,x=0,y=0,ears=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);r=math.radians(p['rot']);c=(CX+p['x'],CY+p['y']);R=lambda x,y:(c[0]+x*math.cos(r)-y*math.sin(r),c[1]+x*math.sin(r)+y*math.cos(r))
    fur=lambda t=(),polys=(),sh=1,**k:A.put(FUR,t,polys,shade=sh,**dict(dict(rad=2.6,lines=.3,ang=80,blot=.5,blotc=DARK,grit=.15),**k))
    def wing(s,far):      # s=-1 奥（左）、1 手前（右）。w=つばさの角度、fold=たたみぐあい
        sh=.62 if far else 1;f=p['fold'];a=math.radians(p['w'])
        o=(s*2.6,-3);e=(o[0]+s*math.cos(a)*(13-6*f),o[1]+math.sin(a)*13);b=a+math.radians(24+70*f);h=(e[0]+s*math.cos(b)*(9-4*f),e[1]+math.sin(b)*(9-2*f)-2)
        tips=[]
        for i,(g,l) in enumerate(((4,17),(40,17),(76,15))): q=b+math.radians(g+f*20);tips.append((h[0]+s*math.cos(q)*(l-6*f),h[1]+math.sin(q)*l))
        base=(s*2.2,6);pts=[o,e,h]+[tips[0]]
        for i in range(2): m=((tips[i][0]+tips[i+1][0])/2,(tips[i][1]+tips[i+1][1])/2);pts+=[(m[0]*.8+h[0]*.2,m[1]*.8+h[1]*.2),tips[i+1]]
        m=((tips[2][0]+base[0])/2,(tips[2][1]+base[1])/2);pts+=[(m[0]*.84+e[0]*.16,m[1]*.8+e[1]*.2),base]
        A.put(SKIN,polys=[[R(*q) for q in pts]],rad=1.6,shade=sh*.84,blot=.75,blotc=SKD,grit=.14,drop=.3)
        for q in tips: A.tint(MEAT,.45*sh,[[P(R((h[0]*.7+q[0]*.3)+.8,(h[1]*.7+q[1]*.3)+1),.3),P(R(q[0]*.7+h[0]*.3+1,q[1]*.7+h[1]*.3+1),.25)]],blur=.2);A.put(BONE,[[P(R(*h),.8),P(R((h[0]+q[0])/2,(h[1]+q[1])/2-.6),.6),P(R(*q),.35)]],rad=.8,shade=sh*.8,blot=.5,blotc=SKD,drop=.4)
        k=(o[0]*.4+tips[1][0]*.6,o[1]*.4+tips[1][1]*.6);z=(e[0]*.7+base[0]*.3,e[1]*.7+base[1]*.3)      # ぬい目
        for i in range(6): t=i/5;q=(z[0]+(k[0]-z[0])*t,z[1]+(k[1]-z[1])*t);A.tint(BLK,.85*sh,[[P(R(q[0]-.9,q[1]-.9),.3),P(R(q[0]+.9,q[1]+.9),.3)]],blur=.06)
        A.put(BONE,[[P(R(*o),1.5),P(R(*e),1.1),P(R(*h),.9)]],rad=1.1,shade=sh,blot=.6,blotc=SKD,drop=.5);A.put(BLK,[[P(R(*h),.6),P(R(h[0]+s*1.4,h[1]-2.6),.25)]],rad=.5,shade=1.5)
    if p['hang']:
        # つばさで体をつつんで、さかさまに ぶら下がる
        s=p['hang'];A.put(DARK,[[P(R(-1.4,-15),.8),P(R(-1.6,-10),1.2)],[P(R(1.6,-15),.8),P(R(1.6,-10),1.2)]],rad=.9);fur([[P(R(0,-9),3),P(R(0,0),4.4),P(R(0,8),3.2)]])
        A.put(SKIN,polys=[[R(-2,-12),R(-6*s,-4),R(-6.6*s,4),R(-3,12),R(0,8),R(1,-10)]],rad=2.6,blot=.75,blotc=SKD,shade=.8,drop=.3);A.put(SKIN,polys=[[R(2,-12),R(6*s,-4),R(6.6*s,4),R(3.4,12.6),R(-1.6,9),R(-1.4,-6)]],rad=2.8,blot=.75,blotc=SKD,drop=.6)
        for x in(2.6,4.4): A.put(BONE,[[P(R(x*.6,-11),.6),P(R(x*1.2,-2),.6),P(R(x*.8,10),.35)]],rad=.7,shade=.85,blot=.5,blotc=SKD,drop=.4)
        for i in range(6): A.tint(BLK,.8,[[P(R(-3.4+i*.7,-5+i*2.4),.3),P(R(-1.6+i*.7,-5.6+i*2.4),.3)]],blur=.06)
        fur([[P(R(0,11),3.0),P(R(0,14),2.6)]],rad=2);A.put(SKD,polys=[[R(-2,12),R(-4.6,17),R(-.6,15)],[R(2,12),R(4.6,17),R(.8,15)]],rad=1);A.put(MEAT,[[P(R(0,14.4),1.4)]*2],rad=1,drop=.3);A.put(BLK,[[P(R(0,14.6),.7)]*2],rad=.4,drop=0)
        return Image.fromarray(A.finish(lift=.5),'RGBA')
    wing(-1,True)
    for x in(-1.6,1.8): A.put(DARK,[[P(R(x,7),1.1),P(R(x*1.4,11),.7),P(R(x*1.4+1,12.6),.3)]],rad=.8,shade=1.3)
    fur([[P(R(0,-4),4.4),P(R(0,3),4.2),P(R(0,8),2.4)]],rad=3.6)
    for i in range(4): A.tint(BONE,.4,[[P(R(-3,-1+i*2.1),.3),P(R(0,-.2+i*2.1),.4),P(R(3,-1+i*2.1),.3)]],blur=.2)
    wing(1,False)
    # 頭：大きな人の耳、目のない顔、丸い口
    e=p['ears']
    for s in(-1,1): A.put(SKIN,polys=[[R(s*1.4,-8),R(s*(3.4+e),-15.4),R(s*(6.4+e*1.6),-16.6),R(s*(8.2+e*1.4),-13),R(s*6.6,-8.8),R(s*3.4,-5.6)]],rad=1.7,shade=.8 if s<0 else 1,blot=.6,blotc=SKD,drop=.5);A.tint(MEAT,.7,[[P(R(s*(5.4+e),-14),.9),P(R(s*(5.8+e*.8),-10.6),1.1),P(R(s*4.2,-8),.6)]],blur=.4)
    A.put(SKIN,[[P(R(0,-8.6),4.8),P(R(.3,-5.4),4.6)]],rad=3.6,blot=.6,blotc=SKD,drop=.6)
    A.tint(SKD,.7,[[P(R(-2.6,-10.2),1),P(R(-1.4,-10),.8)],[P(R(2.4,-10.2),1),P(R(1.4,-10),.8)]],blur=.5)   # 皮でふさがった目のあと
    for x in(-2.2,2.0):
        for i in range(3): A.tint(BLK,.8,[[P(R(x-.9+i*.8,-11),.22),P(R(x-.9+i*.8,-9.2),.22)]],blur=.05)
    m=1.6+p['mouth']*2.8;c2=R(.3,-5.2);A.put(MEAT,[[P(c2,m+.9)]*2],rad=1.2,drop=.3);A.put(BLK,[[P(c2,m*.72)]*2],rad=.6,drop=0)
    for i in range(9): g=i/9*2*math.pi+.3;A.put(BONE,[[P((c2[0]+math.cos(g)*m,c2[1]+math.sin(g)*m),.42),P((c2[0]+math.cos(g)*m*.48,c2[1]+math.sin(g)*m*.48),.14)]],rad=.4,drop=.2)
    return Image.fromarray(A.finish(lift=.5),'RGBA')
fly=[Q(w=a,fold=f,y=y,mouth=.2) for a,f,y in((-52,.0,1.4),(-24,0,.4),(8,.05,-1),(36,.25,-2),(10,.5,-1.4),(-28,.35,0))]
echo=[Q(w=-40,mouth=.4,ears=.4,rot=-6),Q(w=-20,mouth=1,ears=1.4,rot=-12),Q(w=-14,mouth=1.2,ears=1.8,rot=-14),Q(w=-20,mouth=1,ears=1.4,rot=-12)]
dive=[Q(w=-58,fold=.35,rot=38,mouth=1),Q(w=-66,fold=.45,rot=42,mouth=1.2)]
latch=[Q(w=-8,fold=.8,rot=-16,mouth=1),Q(w=22,fold=.85,rot=-10,mouth=.6),Q(w=6,fold=.8,rot=-20,mouth=1.1)]
hang=[Q(hang=1),Q(hang=1.04,rot=2),Q(hang=1.08),Q(hang=1.04,rot=-2)];wake=[Q(hang=1.3,rot=8),Q(hang=1.5,rot=-8),Q(w=30,fold=.8,rot=150,mouth=.6),Q(w=-20,fold=.3,rot=60,mouth=.8)]
hurt=[Q(w=-60,fold=.5,rot=-34,mouth=1.2),Q(w=20,fold=.5,rot=-18,mouth=.8)];death=[Q(w=-66,fold=.4,rot=-40,mouth=1.2),Q(w=-80,fold=.6,rot=-110,mouth=1),Q(w=-76,fold=.8,rot=-168,mouth=.8),Q(w=-20,fold=.4,rot=180,mouth=.6,y=2)]
ANIMS=dict(idle=(12,1,fly),walk=(16,1,fly),hang=(4,1,hang),wake=(10,0,wake),echo=(10,1,echo),dive=(12,1,dive),latch=(12,1,latch),hurt=(10,0,hurt),death=(8,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'skin_bat',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[fly[0],fly[2],fly[3],fly[4],echo[0],echo[2],dive[0],latch[0],latch[1],hang[0],wake[1],wake[2],hurt[0],death[1],death[2],death[3]]
        o=Image.new('RGB',(W*4*4,H*4*4),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),4);o.paste(m,(i%4*W*4,i//4*H*4),m)
        o.save(sys.argv[1])
    else: save()
