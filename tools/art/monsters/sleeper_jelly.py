"""ねむり首の海月（w2_jelly）。すきとおった かさの中で、おぼれた人の首がねむっている。のびた髪が足になり、電気をためると目をあける。
動きは scripts/enemies/sleeper_jelly.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=100,132,50,42
BELL=(146,190,222);BELLD=(70,84,150);RIM=(226,180,226);SK=(196,204,196);SKD=(110,122,140);HAIR=(60,52,86);HAIR2=(150,140,196);BLK=(7,7,16);ZAP=(190,240,255);WHT=(248,255,255);FLESH=(214,128,170)
P=lambda q,r:(q[0],q[1],r)
D=dict(sq=0.,y=0,x=0,ch=0.,eye=0.,sway=0.,ln=1.,tilt=0,jaw=0.,ruin=0.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    sq=p['sq'];bw,bh=25*(1+sq*.16),23*(1-sq*.2);a=math.radians(p['tilt']);c=(CX+p['x'],CY+p['y']);T=lambda u,v:(c[0]+u*math.cos(a)-v*math.sin(a),c[1]+u*math.sin(a)+v*math.cos(a))
    A=Parts(W,H);ph=p['sway'];ch=p['ch']
    def ten(u,l,r,col,sh,i):
        pts=[]
        for k in range(7): t=k/6;pts.append(P(T(u*(1-.25*t)+math.sin(ph*2*math.pi+i*1.3+t*4.2)*(1+5*t),6+l*t*p['ln']),max(.35,r*(1-t*.8))))
        A.put(col,[pts],rad=1,shade=sh,blot=.4,blotc=BLK,drop=.2);return pts
    TT=[ten([-17,-11,-4,4,11,17][i],[44,60,52,66,56,42][i],1.6,HAIR2 if i%2 else HAIR,.7,i) for i in range(6)]
    # 首
    j=p['jaw'];A.put(FLESH,[[P(T(-2,10),3),P(T(-1,19),2),P(T(-3,27),1)],[P(T(3,10),2.4),P(T(4,18),1.5),P(T(2,24),.7)]],rad=1.4,shade=.75,blot=.5,blotc=(110,40,90),drop=.2)
    A.put(HAIR,[[P(T(0,-4),11)]*2,[P(T(-9,-2),3),P(T(-11,10),2.2),P(T(-9,24),1)],[P(T(9,-2),3),P(T(11,9),2.2),P(T(10,22),1)]],rad=3,lines=.6,ang=80,shade=.95,drop=.3)
    A.put(SK,[[P(T(0,-2),8),P(T(0,4),6.4)],[P(T(0,7),4.4),P(T(0,8.6+j*3),3.4)]],rad=4,blot=.6,blotc=SKD,grit=.08,drop=.4);A.put(SK,[[P(T(0,.4),1.1),P(T(0,3),1.4)]],rad=.9,shade=1.08,drop=.3)
    for s in(-1,1):
        q=T(s*3.6,.4);A.tint(SKD,.8,[[P(q,2.3)]*2],blur=.7)
        if p['eye']>.3: A.put(BLK,[[P(q,1.9)]*2],rad=.6,drop=0);A.tint(WHT,1,[[P(q,.8+.5*p['eye'])]*2],blur=.35)
        else: A.tint(BLK,.95,[[P(T(s*5.2,.6),.35),P(T(s*3.6,1.6),.55),P(T(s*2,.8),.35)]],blur=.1)
        A.put(HAIR,[[P(T(s*1,-9),1.6),P(T(s*6,-6),2),P(T(s*8,1),1.3)]],rad=1.2,lines=.6,ang=70,drop=.3)
    A.put(BLK,[[P(T(-1.6,7.4),.6+j*.5),P(T(1.6,7.4),.6+j*.5)],[P(T(0,7.6),.5+j),P(T(0,8+j*3),.4+j*1.2)]],rad=.5,drop=0)
    im=Image.fromarray(A.finish((.95,1.,1.08),lift=.42),'RGBA')
    # すきとおった かさ
    B=Parts(W,H);dome=[T(bw*math.cos(math.radians(t)),4-bh*1.15*math.sin(math.radians(t))) for t in range(0,181,12)]
    B.put(BELL,polys=[dome+[T(-bw*.9,8),T(-bw*.5,5.5),T(0,8.4),T(bw*.5,5.5),T(bw*.9,8)]],rad=9,blot=.55,blotc=BELLD,shade=1.05)
    for u in(-.72,-.38,0,.38,.72): B.tint(BELLD,.6,[[P(T(bw*u*.45,-bh*.98),.5),P(T(bw*u*.95,-bh*.4),.7),P(T(bw*u*1.02,4),.6)]],blur=.4)
    B.tint(WHT,.75,[[P(T(-bw*.55,-bh*.55),1.4),P(T(-bw*.2,-bh*.86),1.2)]],blur=.7)
    if ch: B.tint(ZAP,min(1,ch*.75),polys=[dome],blur=2)
    g=B.finish((1,1,1.03),lift=.42).copy();yy,xx=np.mgrid[0:H*HD,0:W*HD]/HD;d=np.hypot((xx-c[0])/bw,(yy-c[1]-2)/(bh*1.1));al=np.clip(.24+.62*np.clip((d-.62)/.36,0,1),0,1)*(1-p['ruin']*.5);g[...,3]=(g[...,3]*al).astype('uint8');im=Image.alpha_composite(im,Image.fromarray(g,'RGBA'))
    R=Parts(W,H);fr=[P(T(bw*u,(8 if i%2 else 5.6)+math.sin(ph*6.28+i)*.7),1.5) for i,u in enumerate([-1,-.75,-.5,-.25,0,.25,.5,.75,1])];R.put(RIM,[fr],rad=1.2,blot=.4,blotc=FLESH,drop=0)
    for i,u in enumerate([-.9,-.62,-.35,-.1,.15,.4,.65,.9]): R.put(RIM,[[P(T(bw*u,7),.8),P(T(bw*u+math.sin(ph*6.28+i),13),.4)]],rad=.6,drop=0,shade=.9)
    if ch:
        rs=np.random.RandomState(int(ch*100)+int(ph*50))
        for i in range(int(3+5*ch)):
            t=TT[rs.randint(6)];k=rs.randint(1,5);q=t[k][:2];z=[P(q,.7)]
            for _ in range(3): q=add(q,(rs.rand()*8-4,rs.rand()*6-1));z.append(P(q,.45))
            R.put(ZAP,[z],rad=.4,shade=1.7,drop=0)
        for t in TT: R.put(WHT,[[P(t[int(ph*5+t[0][0])%6][:2],1)]*2],rad=.5,shade=1.6,drop=0)
    return Image.alpha_composite(im,Image.fromarray(R.finish((1,1,1.04),lift=.42),'RGBA'))
N=8;pul=lambda i:math.sin(i/N*2*math.pi)
idle=[Q(sq=pul(i),sway=i/N,ln=1+.08*pul(i),y=-pul(i)*1.5,tilt=2*pul(i+2)) for i in range(N)]
charge=[Q(sq=.2+.4*(i%2),sway=i/6,ch=.35+.12*i,eye=min(1,.3+.2*i),ln=.92,jaw=.1*i) for i in range(6)];zap=[Q(sq=1.1,sway=i/4,ch=1.3,eye=1,jaw=1.1,ln=1.1) for i in range(4)]
spent=[Q(sq=-.5+.25*pul(i*2),sway=i/4*.6,ln=.8,tilt=8+3*pul(i*2),y=2,jaw=.4) for i in range(4)];hurt=[Q(sq=1.3,tilt=-16,eye=1,jaw=1,ln=.85,sway=.3),Q(sq=.6,tilt=-8,eye=.6,jaw=.5,ln=.9,sway=.5)]
death=[dict(hurt[0]),Q(sq=-.6,tilt=14,jaw=.8,ln=.75,ruin=.3),Q(sq=1.5,tilt=26,jaw=.6,ln=.6,ruin=.7,y=4),Q(sq=1.9,tilt=34,jaw=.4,ln=.45,ruin=1,y=8),Q(sq=2.2,tilt=38,jaw=.3,ln=.35,ruin=1,y=10)]
ANIMS=dict(idle=(8,1,idle),walk=(9,1,idle),charge=(9,1,charge),zap=(14,1,zap),spent=(5,1,spent),hurt=(8,0,hurt),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'sleeper_jelly',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[2],idle[6],charge[2],charge[5],zap[0],zap[1],spent[0],hurt[0],death[3]]
        o=Image.new('RGB',(W*5*3,H*2*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%5*W*3,i//5*H*3),m)
        o.save(sys.argv[1])
    else: save()
