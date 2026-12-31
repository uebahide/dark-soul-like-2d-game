"""水ぶくれの屍（bloated）。水路でおぼれて、ふくれあがった死体。すけた腹の中で、小さな魚とヒルが泳いでいる。
体力がへると、体がどんどんふくらんで走ってきて、はれつする。動きは scripts/enemies/bloated.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=170,110,98,80
SKIN=(146,160,138);ROT=(84,100,92);DARK=(44,54,56);WATER=(70,122,120);DEEP=(22,52,58);VEIN=(82,60,96);BLK=(5,6,9);HAIR=(34,40,38);CLO=(66,60,54);WEED=(52,86,50);TOOTH=(196,186,146);PUS=(176,184,92)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=19,lean=6,nfx=-10,nfy=0,ffx=12,ffy=0,ha=80,he=30,na=96,ne=24,hd=6,jaw=.4,big=0,vom=0,t=0,hang=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));b=p['big'];Z=1+.32*b
    mid=lambda a_,b_,t,o=0:(a_[0]+(b_[0]-a_[0])*t+o,a_[1]+(b_[1]-a_[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    B=lambda t=(),polys=(),sh=1,**k:A.put(SKIN,t,polys,shade=sh,**dict(dict(rad=4,blot=.6,blotc=ROT,grit=.12,drop=.4),**k))
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.5 if far else 1;f=(hip[0]+fx,min(G-2.6,G-2.6-fy));o=(hip[0]+(5 if far else -5),hip[1]);k=bend(o,f,9.6,10,-1);A.put(CLO,[[P(o,7),P(k,5.6)]],rad=4,shade=sh,lines=.2,ang=80,blot=.5,blotc=DARK);B([[P(k,5),P(mid(k,f,.5),5),P(f,3.6)]],sh=sh);B([[P(add(f,(-2,.2)),2.8),P(add(f,(4,.6)),2.8),P(add(f,(8,1)),1.7)]],sh=sh*.95,rad=2.2)
        A.tint(VEIN,.6*sh,[[P(add(k,(1,1)),.5),P(mid(k,f,.6,-1),.4)]],blur=.25)
    def arm(s,an,el,far):
        sh=.52 if far else 1;e=X(s,an,11.5);q=an-el;h=X(e,q,11.5);B([[P(s,5),P(mid(s,e,.5),5.2),P(e,3.6)]],sh=sh);B([[P(e,3.8),P(mid(e,h,.45),4.6),P(h,2.7)]],sh=sh);A.tint(VEIN,.65*sh,[[P(s,.5),P(mid(s,e,.6,1),.5),P(mid(e,h,.6,-1),.35)]],blur=.25)
        B([[P(h,2.9),P(X(h,q,2),2.6)]],sh=sh,rad=2)
        for j in range(4): z=X(h,q+(j-1.5)*24,3);B([[P(z,1.3),P(X(z,q+(j-1.5)*8+26,3.4),.8)]],sh=sh*1.05,rad=1,drop=.3)
        for w in(.35,.8): z=mid(s,e,w);A.put(WEED,[[P(z,.9),P(add(z,(-.6,5)),.7),P(add(z,(.4,9)),.3)]],rad=.7,shade=sh)
    s1,s2=T(9*Z,26+3*b),T(-8*Z,27+3*b)
    arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    B([[P(T(-2,4),12*Z),P(T(2,12),16.4*Z),P(T(1,22+2*b),12.6*Z),P(T(0,28+3*b),9)]],rad=12,drop=.4)
    # すけた腹：中の水と、泳ぐ魚
    c=T(7.6*Z,11+b);r=9.6*Z;A.put(DEEP,[[P(add(c,(-1,-1.6)),r*.92),P(add(c,(0,1.6)),r)]],rad=8,drop=.4);A.put(WATER,[[P(add(c,(.4,3)),r*.84)]*2],rad=7,shade=.85,blot=.4,blotc=DEEP,drop=0)
    for i in range(3 if b<.7 else 4):
        an=p['t']*70+i*125;o=(c[0]+math.cos(math.radians(an))*r*.52,c[1]+1+math.sin(math.radians(an))*r*.45);s=1 if math.sin(math.radians(an))<0 else -1
        A.put((196,120,70) if i%2 else (34,26,40),[[P(add(o,(-2.6*s,0)),.4),P(o,1.4),P(add(o,(2.4*s,.2)),.9)]],[[add(o,(-2.2*s,0)),add(o,(-4.2*s,-1.5)),add(o,(-4.2*s,1.5))]],rad=.9,drop=0);A.tint(BLK,1,[[P(add(o,(1.8*s,-.2)),.35)]*2],blur=.08)
    A.tint((220,250,240),.75,[[P(add(c,(-r*.45,-r*.62)),.9),P(add(c,(-r*.05,-r*.78)),.7)],[P(add(c,(r*.5,r*.5)),.5),P(add(c,(r*.2,r*.7)),.4)]],blur=.3)
    for i in range(7): an=i*51+10;z=X(c,an,r+.6);A.tint(VEIN,.75,[[P(z,.7),P(X(c,an+9,r+4.4),.5),P(X(c,an+3,r+8),.25)]],blur=.25)
    if b>.4: A.tint(PUS,.5*b,[[P(add(c,(0,0)),r*.7)]*2],blur=3);A.tint((230,90,60),.4*b,[[P(X(c,an,r+1),1.2),P(X(c,an+30,r+1),1.2)] for an in range(0,360,45)],blur=1.2)
    A.put(CLO,polys=[[T(-13*Z,3),T(-4,-1),T(13*Z,-1),T(11,-8),T(6,-6),T(2,-11),T(-4,-7),T(-10,-10),T(-13,-4)]],rad=2.6,lines=.25,ang=85,blot=.5,blotc=DARK,shade=.9)
    for u,v in((-10,20),(-12,12),(-4,27),(-7,6)): A.put(PUS,[[P(T(u*Z,v),1.5+b*.8)]*2],rad=1.2,blot=.5,blotc=ROT,drop=.3)
    # 頭
    q=math.radians(p['hd']);o=add(T(5+2*b,33+5*b),(2,p['hang']));R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q));j=p['jaw']
    B([[P(T(3,27+3*b),7),P(R(-1,3),6)]],sh=.85)
    B([[P(R(-1,-2),7.6),P(R(1.6,0),7.2)],[P(R(-1,4.6),4),P(R(3,6+j*4),4),P(R(6.4,5+j*4.6),2.6)]],rad=5.6,sh=1.08);A.put(BLK,polys=[[R(1.6,3),R(8.4,2.4),R(8,4.4+j*5),R(2.6,5+j*4)]],rad=.6,drop=0)
    for x in(3,5,7): A.put(TOOTH,[[P(R(x,3),.7),P(R(x,4.4),.4)]],rad=.6,drop=0)
    A.tint(BLK,.8,[[P(R(3,-1.6),1.9),P(R(5.6,-1.4),1.7)]],blur=.35);A.put((206,206,176),[[P(R(3.6,-1.6),1.5)]*2,[P(R(6.4,-1.4),1.2)]*2],rad=1.2,drop=0);A.tint(BLK,.9,[[P(R(4,-1.4),.45)]*2],blur=.1)
    A.tint(VEIN,.6,[[P(R(-3,-6),.45),P(R(-1,-2),.4),P(R(-2,3),.3)]],blur=.25)
    for i in range(6): A.put(HAIR,[[P(R(-5+i*1.8,-8.4+abs(i-2.5)*.5),1.3),P(R(-8+i*1.4,-3+i%2),1),P(R(-9+i*1.9,5+(i%3)*2),.4)]],rad=.9,shade=1.2+.4*(i%2),lines=.4,ang=95,drop=.3)
    A.put(WEED,[[P(R(-4,-8),1),P(R(2,-8.6),1),P(R(7,-4),.8),P(R(7.6,1),.4)]],rad=.8)
    arm(s2,p['na'],p['ne'],False);B([[P(add(s2,(-1,-.6)),5.6),P(add(s2,(1.4,1.2)),5)]],rad=4)
    im=A.finish(lift=.46);rs=np.random.RandomState(int(p['t']*9)+1)
    if p['vom']:
        m=R(7,5+j*3)
        for i in range(int(110*p['vom'])): u=rs.rand();x=m[0]+u*46*p['vom'];y=m[1]+u*u*26*p['vom']+(rs.rand()-.5)*(3+u*9);cc=((120,170,150),(70,122,120),(176,184,92),(210,235,215))[i%4];px(im,(x,min(y,G)),cc);px(im,(x+1,min(y,G)),cc)
    for i in range(3): z=T(-6+i*7,-4-rs.rand()*8);px(im,z,(120,170,165))
    im[(G+3)*HD:]=0;return Image.fromarray(im,'RGBA')
idle=[Q(h=19-[0,.4,.8,.4][i],t=i,big=[0,.06,.1,.06][i],jaw=[.3,.5,.6,.4][i],hang=[0,.4,.8,.4][i]) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*8,nfy=max(0,math.sin(t))*3,ffx=1-math.cos(t)*8,ffy=max(0,-math.sin(t))*3,h=18.6+abs(math.sin(t))*1.2,lean=6+math.sin(t)*5,t=i,ha=80-math.sin(t)*16,na=96+math.sin(t)*16,hang=abs(math.sin(t))))
v0=Q(lean=-12,hd=-20,jaw=.2,big=.25,na=60,ne=70,ha=50,he=70,h=19.6,x=-3);v1=Q(lean=22,hd=14,jaw=1.5,vom=1,big=.05,na=120,ha=100,x=4,nfx=-13,ffx=15,h=18)
vomit=[Q(lean=0,jaw=.6),v0,dict(v0,big=.35,t=1),dict(v0,big=.4,x=-4,t=2),dict(v1,vom=.6,t=3),dict(v1,t=4),dict(v1,t=5),dict(v1,vom=.7,t=6),Q(lean=12,jaw=.7,hd=12,t=7)]
f0=Q(lean=-10,h=16,na=-40,ne=20,ha=-50,he=20,hd=-10,jaw=.8,nfx=-9,ffx=11);f1=Q(lean=30,h=36,nfy=14,ffy=18,nfx=-15,ffx=-4,na=-10,ne=0,ha=-20,he=0,hd=-10,jaw=1.2,x=6);f2=Q(lean=78,h=14,nfx=-20,ffx=-16,nfy=2,ffy=4,na=20,ne=10,ha=10,he=10,hd=20,jaw=1,x=2,big=.2)
flop=[f0,f0,dict(f0,h=15),f1,dict(f1,lean=54,h=30),f2,dict(f2,big=0,h=13)];flat=[dict(f2,big=.05,h=13,jaw=.5+.3*i,na=30+i*20,ha=20-i*20,t=i) for i in range(2)]
swell=[Q(big=.3+.2*i,lean=-4+(i%2)*6,hd=-10+(i%2)*8,jaw=.8,na=40,ne=-20,ha=30,he=-20,t=i*2) for i in range(4)]
rush=[dict(walk[i*2],big=1,lean=12,jaw=1.2,na=20+i%2*10,ne=20,ha=10,he=20,t=i*2) for i in range(4)]
hurt=[Q(lean=-14,hd=-14,jaw=.9,na=60,ha=40,x=-3,big=.15)];gone=Q(big=-.6,lean=60,h=9,nfx=-18,ffx=-8,na=30,ha=20,hd=50,jaw=.7,x=-6)
death=[hurt[0],Q(lean=14,h=13,big=-.2,vom=.5,jaw=1,hd=20,nfx=-13,ffx=12),Q(lean=40,h=10,big=-.45,vom=.3,jaw=1,hd=36,nfx=-17,ffx=4,x=-3),gone,dict(gone,big=-.75,lean=68,h=8)]
ANIMS=dict(idle=(4,1,idle),walk=(7,1,walk),vomit=(10,0,vomit),flop=(9,0,flop),flat=(4,1,flat),swell=(6,0,swell),rush=(10,1,rush),hurt=(8,0,[hurt[0],hurt[0]]),death=(6,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'water_corpse',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],v0,v1,f0,f1,flop[4],f2,flat[1],swell[1],rush[0],rush[1],hurt[0],death[1],death[2],death[4]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
