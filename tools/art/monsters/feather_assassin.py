"""黒羽の刺客（第1ワールドの すばやい敵）。墓の からすを殺して、その羽を着た人。顔には 大きな からすの頭の骨。
動きは scripts/enemies/feather_assassin.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from slim import *
W,H,G,CX=132,84,76,60
BLK=(8,6,12);CLO=(74,66,92);CLOD=(30,26,44);WR=(148,132,112);WRD=(84,66,58);FE=(58,56,84);FEB=(92,96,150);BON=(216,204,170);BOND=(130,104,76);RED=(196,34,44);REDD=(98,14,30);ST=(196,204,220);STD=(92,98,124);EYE=(255,70,50);HAN=(150,122,108)
def feather(A,o,an,l,w=1.5,sh=1,c=FE):
    m=X(o,an,l*.55);A.put(c,polys=[[o,X(m,an-90,w),X(o,an,l),X(m,an+90,w)]],rad=w*.7,shade=sh,lines=.4,ang=an+35,drop=.45);A.tint(FEB,.6,[[P(X(o,an,l*.15),.25),P(X(o,an,l*.85),.2)]],blur=.15)
def knife(A,h,an,l=17,sh=1):
    b=[X(h,an,2),X(X(h,an,l*.55),an+90,1.5),X(X(h,an,l),an-90,2.6),X(X(h,an,l*.5),an-90,1.2),X(X(h,an,2),an-90,1.2)];A.put(ST,polys=[b],rad=.9,shade=1.15*sh,blot=.3,blotc=STD,drop=.3);A.put(BLK,[[P(X(h,an,-2.6),.9),P(X(h,an,1.6),.9)]],rad=.6,drop=0);A.tint((255,255,255),.8*sh,[[P(X(h,an,5),.3),P(X(h,an,l*.8),.3)]],blur=.15)
def fig(p):
    b=Body(p,W,H,G,CX);A,T,R=b.A,b.T,b.R;f=p['fl'];z=p['k']
    # 羽のマント：うしろへ なびく
    base=95+min(70,f*9);
    for r,(v,l,n) in enumerate(((6,20,5),(11,20,6),(15,17,6),(19,13,5))):
        for i in range(n): u=-5+i*1.6-r*.3;feather(A,T(u,v),base+(r*5)+(n/2-i)*(8+z*14)+math.sin(i*2.1+r+f)*6,l+math.sin(i*3+r)*2.5,2.1,.62+.09*r)
    knife(A,b.hf,p['wb'],15,.75);b.arm(1,CLO,CLOD,HAN,lambda e,h,s:A.put(WR,[[P(mid(e,h,.3),1.7),P(mid(e,h,.9),1.4)]],rad=.9,shade=s,lines=.7,ang=60,drop=0))
    wr=lambda k,q,s:[A.put(WR,[[P(mid(k,q,t),1.9-t*.5),P(mid(k,q,t+.12),1.8-t*.5)]],rad=.8,shade=s,drop=.2) for t in(.15,.4,.62)]
    b.leg(1,CLO,CLOD,(60,44,46),wr);b.leg(0,CLO,CLOD,(76,56,54),wr)
    A.put(CLO,[[P(T(0,0),4),P(T(.6,8),3.4),P(T(.6,15),4.8),P(T(1,20),3.6)]],rad=3.4,blot=.6,blotc=CLOD,grit=.14,lines=.2,ang=70)
    A.put(CLOD,[[P(T(-3.6,3),.9),P(T(4,4.6),.9)],[P(T(-4.4,17),.8),P(T(4,7),.8)]],rad=.8);A.put(BON,[[P(T(3.6,3.6),1.3),P(T(3.2,1),.6)]],rad=.8)   # 帯と 小さい骨
    A.put(CLOD,polys=[[T(-3,2),T(4,2),add(T(4,-7),(-f*.4,0)),add(T(1,-5),(-f*.4,0)),add(T(-2,-9),(-f*.7,0))]],rad=1.4,shade=1.1,lines=.3,ang=90)
    # 赤い えりまき
    s0=T(-1,21.5);A.put(RED,[[P(s0,1.9),P(add(s0,(-6-f*.8,-1.5+f*.1)),1.8),P(add(s0,(-12-f*1.4,1.5-f*.5+math.sin(f)*2)),1.5),P(add(s0,(-18-f*1.9,2.5-f*.7)),.5)]],rad=1.2,shade=.95,blot=.5,blotc=REDD,lines=.3,ang=0)
    A.put(CLOD,[[P(T(1.4,20),2.4),P(R(-1,1),2.6)]],rad=1.6)
    A.put(CLOD,[[P(R(-1.6,-1),4.6),P(R(1,-.6),4)]],rad=2.6,shade=1.1)
    for i,(x,y,an,l) in enumerate(((-3,-4,205,9),(-4,-2,190,10),(-4,1,172,10),(-2,-5,222,8),(-3.6,3,155,8))): feather(A,R(x,y),an+p['hd']-f*1.5,l,1.7,.95)
    A.put(RED,[[P(T(-3,20.4),2.2),P(T(1.4,20.6),2.6),P(T(4.6,20),1.8)]],rad=1.6,blot=.5,blotc=REDD,lines=.4,ang=20)
    # からすの頭の骨
    A.put(BON,[[P(R(-1,-2.4),3.6),P(R(1.6,-1.8),3.2)]],polys=[[R(1,-4.8),R(5.6,-3.6),R(11,-.6),R(14.6,3.6),R(10,1.9),R(4,1.8),R(0,2)]],rad=2.2,blot=.6,blotc=BOND,shade=1.05,grit=.2);A.put(BOND,polys=[[R(1.4,1.8),R(9,2.4),R(12.4,4.4),R(7.4,4.4),R(1.6,4)]],rad=1,shade=.9)
    A.put(BLK,[[P(R(1.6,-1.6),1.9)]*2,[P(R(6.4,-1.6),.7),P(R(8,-.9),.4)]],rad=.6,drop=0);A.tint(EYE,1,[[P(R(1.9,-1.5),.85)]*2],blur=.3);A.tint(BOND,.8,[[P(R(-1.6,-5),.25),P(R(-.4,-3.4),.3),P(R(-1.2,-1.6),.2)]],blur=.1)
    b.arm(0,CLO,CLOD,HAN,lambda e,h,s:A.put(WR,[[P(mid(e,h,.25),1.8),P(mid(e,h,.9),1.5)]],rad=.9,shade=s,lines=.7,ang=60,drop=0));knife(A,b.hn,p['wa'])
    for i in range(4): feather(A,T(-5+i*1.7,20.4-abs(i-1.5)*.7),110+i*-16+base-95,8.5,1.7,1.12)
    if p['spin']: smear(A,(255,214,190) if p['spin']>0 else (255,120,100),T(3,12),25,32,-abs(p['spin'])*.9,abs(p['spin'])*.35)
    return Image.fromarray(A.finish((1.,.98,1.04),lift=.4),'RGBA')
idle=[Q(h=18+[0,.5,1,.5][i],lean=34,na=(10,3),fa=(15,8),wa=60,wb=20,nfx=-11,ffx=11,hd=4+[0,1,2,1][i],fl=2+[0,.6,0,-.6][i]) for i in range(4)]
run=[]
for i in range(8): t=i/8*2*math.pi;run.append(Q(h=17+abs(math.sin(t))*1.5,lean=52,nfx=1+math.cos(t)*16,nfy=max(0,math.sin(t))*7,ffx=1-math.cos(t)*16,ffy=max(0,-math.sin(t))*7,na=(-9,9),fa=(-6,6),wa=175,wb=165,hd=2,fl=6+math.sin(t)))
c0=Q(h=12,lean=60,nfx=-16,ffx=8,na=(-6,3),fa=(4,2),wa=190,wb=150,hd=-6,fl=1.5,k=.4)
d1=Q(h=15,lean=72,nfx=-26,nfy=2,ffx=16,ffy=1,na=(6,24),fa=(-8,4),wa=0,wb=170,hd=-2,fl=8.5,x=6,spin=150);d2=dict(d1,spin=0,na=(4,22),wa=-15)
dash=[c0,c0,dict(c0,h=11.4),d1,d1,d2,Q(h=13,lean=20,nfx=-18,ffx=14,na=(4,2),fa=(10,16),wa=100,wb=-40,fl=-2,hd=10),Q(h=16,lean=28,nfx=-13,ffx=12,hd=6)]
s1=Q(h=17,lean=40,na=(16,14),fa=(2,8),wa=10,wb=120,spin=120,nfx=-14,ffx=14,x=3,fl=4);s2=Q(h=17,lean=36,na=(2,6),fa=(18,14),wa=140,wb=-10,spin=-120,nfx=-10,ffx=16,x=6,fl=3);s0=Q(h=17,lean=20,na=(-6,24),fa=(6,14),wa=230,wb=-60,nfx=-12,ffx=10,hd=4)
flurry=[s0,s0,s1,dict(s1,spin=0),s2,dict(s2,spin=0),dict(s1,x=9),dict(s1,x=9,spin=0),dict(s0,x=8),dict(s0,x=8),dict(s0,x=8),dict(s1,x=13,lean=54,h=15,nfx=-20,ffx=18),dict(s1,x=13,lean=54,h=15,spin=0),Q(x=8,h=17)]
hop=[Q(h=16,lean=10,nfx=6,nfy=8,ffx=14,ffy=5,na=(-4,24),fa=(12,20),wa=250,wb=-50,fl=-4,k=.5,hd=8),Q(h=17,lean=16,nfx=2,nfy=7,ffx=13,ffy=7,na=(-7,26),fa=(12,20),wa=240,wb=-40,fl=-5,k=.7),Q(h=17,lean=44,nfx=-8,nfy=5,ffx=10,ffy=6,na=(17,17),fa=(10,16),wa=0,wb=0,fl=3,k=.5)]
v0=Q(h=14,lean=40,na=(8,14),fa=(8,16),wa=-80,wb=-100,hd=16,fl=0,k=1.2);vanish=[v0,dict(v0,h=12,k=2)]
st0=Q(h=20,lean=4,na=(4,30),fa=(8,29),wa=80,wb=70,hd=10,nfx=-6,ffx=9,fl=-3,k=1);st1=Q(h=14,lean=50,na=(17,8),fa=(18,10),wa=60,wb=50,hd=12,nfx=-15,ffx=13,fl=6,spin=-90,x=4);back=[st0,st0,st0,st1,dict(st1,spin=0),dict(st1,spin=0),Q(h=16)]
hurt=[Q(h=18,lean=-14,hd=-20,na=(12,18),fa=(14,22),wa=-40,wb=-70,nfx=-6,ffx=12,fl=-4,k=.6),Q(h=17,lean=6,hd=-6,na=(10,12),fa=(12,14))]
death=[hurt[0],Q(h=12,lean=30,hd=30,na=(8,2),fa=(10,2),wa=70,wb=80,nfx=-8,ffx=6,fl=0,k=.6),Q(h=7,lean=66,hd=50,na=(12,10),fa=(12,14),wa=20,wb=10,nfx=-16,ffx=-4,fl=-2,k=.8),Q(h=4.4,lean=84,hd=74,na=(10,12),fa=(8,16),wa=8,wb=2,nfx=-19,ffx=-11,fl=-3,k=1,x=-6),Q(h=4,lean=86,hd=80,na=(10,12),fa=(8,16),wa=8,wb=2,nfx=-19,ffx=-11,fl=-3.4,k=1,x=-6)]
ANIMS=dict(idle=(5,1,idle),walk=(14,1,run),dash=(12,0,dash),flurry=(14,0,flurry),hop=(9,0,hop),vanish=(9,0,vanish),back=(10,0,back),hurt=(9,0,hurt),death=(8,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'feather_assassin',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        L=[idle[0],run[1],run[4],c0,d1,s0,s1,s2,hop[1],hop[2],v0,st0,st1,hurt[0],death[2],death[4]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        import multiprocessing as mp
        with mp.Pool() as pool:
            for i,m in enumerate(pool.map(fig,L)): m=preview(m,3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
