"""溶けた者（ooze）。溶鉱炉に落ちた人々が、とけた鉄とまざって1つになったもの。顔と腕がうかんでは しずむ。
_1 は冷えて黒い岩のように固まった姿。動きは scripts/enemies/ooze.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=170,110,98,78
SLAG=(150,52,26);CRUST=(44,26,28);COLD=(74,66,72);COLDD=(26,22,28);FIRE=(255,128,34);YEL=(255,232,140);BLK=(12,4,4);ASH=(150,140,136)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
D=dict(w=30,h=32,sx=0,t=0,cold=0,arm=((-14,-120,.7),(10,-60,1.)),op=2,cr=0,x=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);w,h,sx,t,cold=p['w'],p['h'],p['sx'],p['t'],p['cold'];cx=CX+p['x'];base=COLD if cold else SLAG;bl=COLDD if cold else CRUST
    M=lambda tb=(),polys=(),sh=1,**k:A.put(base,tb,polys,shade=sh,**dict(dict(rad=6,blot=.75,blotc=bl,grit=.3 if cold else .08,drop=.5),**k))
    K=lambda u,v:(cx+u*w+sx*v*v,G-2-v*h)       # u:-1..1, v:0..1
    glow=0 if cold else 1
    def arm(u,an,s,sh):
        o=K(u/30,.62);e=X(o,an+math.sin(t+u)*8,14*s);hd=X(e,an+(40 if an>-90 else -40)+math.sin(t*1.3+u)*10,13*s);hd=(hd[0],min(G-9,hd[1]));M([[P(o,5*s),P(e,3.2*s),P(hd,2.4*s)]],rad=2.6,sh=sh)
        b=math.degrees(math.atan2(hd[1]-e[1],hd[0]-e[0]))
        for j in range(4): M([[P(hd,1.8*s),P(X(hd,b+(j-1.5)*24,5*s),1.2*s),P(X(hd,b+(j-1.5)*30,8.6*s),.5*s)]],rad=1,sh=sh*1.05,drop=.2)
        if glow: A.tint(FIRE,.7,[[P(X(hd,b,7*s),1),P(add(X(hd,b,7*s),(0,5)),.5)]],blur=.4)
    for u,an,s in p['arm'][1:]: arm(u,an,s*.9,.7)
    out=[(-1.12,0),(-1.05,.08),(-.86,.22),(-.72,.5),(-.5,.8),(-.2,.97),(.1,1),(.42,.86),(.66,.55),(.84,.24),(1.06,.09),(1.14,0)]
    M(polys=[[K(u+math.sin(t+i)*.025,v) for i,(u,v) in enumerate(out)]],rad=12)
    for i,(u,l) in enumerate(((-1.1,.25),(-.5,.4),(.3,.42),(1.02,.3))): M([[P(K(u-l*.5,.03),2.4),P(K(u,.09+.03*math.sin(t+i*2)),4),P(K(u+l*.5,.03),2.2)]],rad=3)
    # 流れ：とけた すじ
    r=np.random.RandomState(5)
    for i in range(9):
        u=-.8+i*.2;v0=max(.12,.92-abs(u)*.9-r.rand()*.1);q=[P(K(u*.8+math.sin(t+i+k)*.03,v0*(1-k/4)),1.6-(k%2)*.5) for k in range(4)]
        if glow: A.tint(FIRE,.85,[q],blur=.7);A.tint(YEL,.8,[[(x,y,z*.4) for x,y,z in q]],blur=.3)
        else: A.tint(COLDD,.9,[[(x,y,z*.5) for x,y,z in q]],blur=.2)
    if cold and p['cr']:
        for i in range(7): u=-.7+i*.23;q=[P(K(u+(k%2)*.12-.06,.05+k*.15*(1-abs(u)*.5)),.9) for k in range(5)];A.tint(FIRE,1,[q],blur=.4);A.tint(YEL,1,[[(x,y,.4) for x,y,_ in q]],blur=.1)
    def face(u,v,s,op,an=0):
        o=K(u,v);q=math.radians(an);R=lambda x,y:(o[0]+(x*math.cos(q)-y*math.sin(q))*s,o[1]+(x*math.sin(q)+y*math.cos(q))*s)
        M([[P(R(0,-3),6.4*s),P(R(1,3+op*.4),5*s)]],rad=4*s,sh=1.12);A.put(BLK,polys=[[R(-4,-4),R(-.8,-3),R(-1.4,-.4),R(-3.8,-1)]],rad=.6,drop=0);A.put(BLK,polys=[[R(1.6,-3.2),R(5,-4),R(4.6,-1),R(2,-.6)]],rad=.6,drop=0)
        A.put(BLK,[[P(R(.6,3),1.8*s),P(R(.8,3.4+op),(1.4+op*.22)*s)]],rad=1,drop=0)
        if glow: A.tint(FIRE,1,[[P(R(-2.6,-2.4),.9*s)]*2,[P(R(3.4,-2.4),.9*s)]*2,[P(R(.7,3+op*.7),1.1*s)]*2],blur=.6)
        A.tint(bl,.6,[[P(R(-5,1),.5),P(R(-3,6),.4)],[P(R(5.6,1),.5),P(R(4,6),.4)]],blur=.3)
    op=p['op'];face(-.42,.42,.8,op*.6,-14);face(.5,.26,.72,op*.8,16);face(.16,.68,1.25,op,4)
    for u,an,s in p['arm'][:1]: arm(u,an,s,1.05)
    for i in range(3):      # とけのこった鉄くず（剣・かぶと）
        o=K((-.62,.02,.78)[i],(.5,.16,.42)[i]);A.put((112,108,112),[[P(o,1.3),P(X(o,(-130,-20,-50)[i],9),.8)]],rad=1,blot=.6,blotc=bl,grit=.3)
    im=A.finish((1.04,.98,.96),lift=.44)
    if glow:
        for i in range(8): px(im,(cx+r.randint(-w,w),G-h*.5-r.randint(0,30)),[(255,160,50),(255,226,130),(220,70,20)][i%3])
    return Image.fromarray(im,'RGBA')
idle=[Q(t=i*1.57,h=32+math.sin(i*1.57)*1.6,w=30-math.sin(i*1.57),op=2+i%2*1.5) for i in range(4)];walk=[Q(t=i*1.05,h=26+math.sin(i*1.05)*5,w=33-math.sin(i*1.05)*4,sx=6+math.sin(i*1.05)*4,arm=((14,-30+math.sin(i*1.05)*16,1),(-12,-140,.7))) for i in range(6)]
sink=[Q(h=20,w=36,arm=((-14,-150,.6),(10,-30,.6))),Q(h=9,w=44,arm=((-14,-160,.4),),op=0),Q(h=5,w=47,arm=((0,-90,.3),),op=0,t=1),Q(h=6,w=46,arm=((0,-90,.3),),op=0,t=3)]
w0=Q(h=58,w=23,sx=-10,op=7,arm=((14,-110,1.3),(-10,-120,1.2)),t=1);w1=Q(h=30,w=34,sx=34,op=8,arm=((24,0,1.3),(10,-20,1.2)),t=2,x=8);wave=[Q(h=22,w=35),dict(w0,h=44),w0,w0,dict(w0,t=2),w1,dict(w1,h=20,w=40,sx=30),dict(w1,h=18,w=42,sx=20)]
cold=[Q(cold=1,h=24,w=36,sx=16,op=5,arm=((22,-14,1),(-12,-130,.7)),x=4,cr=c) for c in(0,0,0,1)];crk=[dict(cold[0],cr=1,x=3),dict(cold[0],cr=1,x=5)]
hurt=[Q(h=36,w=26,sx=-10,op=6,arm=((14,-80,1),(-14,-130,.9)))]*2
death=[Q(h=40,w=25,op=8,arm=((12,-80,1.2),(-12,-110,1.1))),Q(h=26,w=34,op=6,arm=((14,-60,1),(-12,-120,.8)),cold=0),Q(cold=1,h=15,w=42,op=3,arm=((12,-70,.9),),cr=1),Q(cold=1,h=8,w=46,op=0,arm=((8,-80,.8),)),Q(cold=1,h=6,w=47,op=0,arm=((8,-80,.7),))]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),sink=(9,0,sink),wave=(10,0,wave),cold=(2,0,cold),crack=(12,1,crk),hurt=(8,0,hurt),death=(6,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'molten_ones',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],sink[0],sink[2],w0,w1,cold[0],crk[0],hurt[0],death[1],death[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
