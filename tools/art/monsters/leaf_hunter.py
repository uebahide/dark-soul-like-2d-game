"""木の葉の狩人（第3ワールドの すばやい敵）。森に入った人を狩る、細い体。割れた木の面から枝の角がのび、体は落ち葉でできている。弓の両はしに刃がある。
動きは scripts/enemies/leaf_hunter.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from slim import *
W,H,G,CX=156,112,96,72
BLK=(10,8,10);BK=(104,80,62);BKD=(48,36,32);LV=[(206,112,40),(184,70,34),(222,160,60),(140,54,36)];LVD=(96,34,26);MOS=(98,122,58);MSK=(224,206,170);MSKD=(120,88,62);ANT=(136,104,78);ST=(206,216,206);STD=(98,110,104);EYE=(170,255,120);STR=(230,232,210);WR=(120,116,84)
def leaf(A,o,an,l,i,sh=1,w=.3): m=X(o,an,l*.5);A.put(LV[i%4],polys=[[o,X(X(o,an,l*.25),an-90,l*w*.8),X(m,an-90,l*w),X(X(o,an,l*.75),an-90,l*w*.55),X(o,an,l),X(X(o,an,l*.75),an+90,l*w*.55),X(m,an+90,l*w),X(X(o,an,l*.25),an+90,l*w*.8)]],rad=l*w*.6,shade=sh,blot=.4,blotc=LVD,drop=.45);A.tint(LVD,.8,[[P(X(o,an,l*.1),.22),P(X(o,an,l*.85),.18)]],blur=.12)
def bow(A,h,an,pull=None,sh=1):
    """an＝弓の向き（矢のとぶ向き）。pull＝引いた手の場所"""
    up=X(X(h,an-90,17),an,-7);dn=X(X(h,an+90,17),an,-7);u1=X(X(h,an-90,9),an,1.2);d1=X(X(h,an+90,9),an,1.2)
    for t in((up,dn) if not pull else (up,pull,dn)): pass
    q=[up]+([pull] if pull else [])+[dn];A.put(STR,[[P(a,.35),P(b,.35)] for a,b in zip(q,q[1:])],rad=.3,drop=0,shade=sh)
    A.put(BK,[[P(up,1),P(u1,1.5),P(h,1.8),P(d1,1.5),P(dn,1)]],rad=1.2,shade=1.1*sh,blot=.4,blotc=BKD,lines=.3,ang=an+90)
    for e,s in((up,-1),(dn,1)):
        a=an+s*90-s*28;A.put(ST,polys=[[X(e,a+90,1.5),X(X(e,a,7),a+s*90*-1,1.6),X(e,a,15),X(X(e,a,7),a+s*90,1.4),X(e,a-90,1.5)]],rad=.9,shade=1.15*sh,blot=.4,blotc=STD);A.put(WR,[[P(X(e,a,-1.4),1.4),P(X(e,a,1),1.3)]],rad=.8,shade=sh,drop=0)
def arrow(A,h,an,l=24): A.put(BK,[[P(h,.6),P(X(h,an,l),.55)]],rad=.5,shade=1.2,drop=0);A.put(ST,polys=[[X(X(h,an,l),an-90,1.6),X(h,an,l+5),X(X(h,an,l),an+90,1.6)]],rad=.6,shade=1.2);leaf(A,X(h,an,4),an+180-18,6,2)
def fig(p):
    b=Body(p,W,H,G,CX);A,T,R=b.A,b.T,b.R;f=p['fl'];z=p['k'];rnd=np.random.RandomState(4)
    base=96+min(70,f*9)
    for r,(v,l,n) in enumerate(((3,11,5),(8,11,6),(13,11,6),(17.5,10,5))):    # 落ち葉のマント
        for i in range(n):
            u=-6.4+i*1.5-r*.2;j=r*7+i;leaf(A,add(T(u,v),(-z*rnd.rand()*8,z*(rnd.rand()-.5)*8)),base+(n/2-i)*(9+z*10)+math.sin(j*2.3+f)*9,l+math.sin(j*1.7)*2,j,.62+.1*r)
    wr=lambda k,q,s:A.put(MOS,[[P(mid(k,q,.2),1.9),P(mid(k,q,.5),1.7)]],rad=.9,shade=s,lines=.6,ang=70,drop=.2)
    b.arm(1,BK,BKD,BKD);b.leg(1,BK,BKD,BKD,wr);b.leg(0,BK,BKD,(70,52,42),wr)
    A.put(BK,[[P(T(0,0),3.2),P(T(.4,8),2.6),P(T(.6,15),4.2),P(T(.6,20),3)]],rad=2.8,blot=.6,blotc=BKD,grit=.2,lines=.5,ang=80+p['lean'])
    for v in(12,14.6,17.2): A.tint(BKD,.8,[[P(T(-.6,v),.5),P(T(3.6,v-.6),.4)]],blur=.15)
    A.put(WR,[[P(T(-3.6,18.4),.9),P(T(3.6,6),.9)]],rad=.7,shade=.9);A.put(MOS,[[P(T(-3,3),1.5),P(T(3.4,3.4),1.5)]],rad=1)
    for i in range(6): leaf(A,T(-3.4+i*1.4,3),92+f*3+(2.5-i)*10,9+i%2*2.4,i+1,1)
    # えびら（矢の筒）
    q=T(-5,12);an=-112+p['lean'];A.put((120,72,48),[[P(X(q,an+180,6),2),P(X(q,an,8),2.3)]],rad=1.6,shade=.85,lines=.4,ang=an)
    for i in range(3): leaf(A,X(add(X(q,an,8),(i*1.3-1.3,0)),an,1.4),an+(i-1)*12,5.4,2+i,.95)
    for i in range(6): leaf(A,T(-5.4+i*1.9,20.2-abs(i-2.4)*.5),base+30-i*22,9.5,i,1.08,.34)
    # 頭：割れた木の面と 枝の角
    A.put(BKD,[[P(T(1,20),1.9),P(R(-.6,1),2.6),P(R(-1.2,-2),3.6)]],rad=2)
    def ant(o,s,sh):
        a=R(o[0]-2,o[1]-5.0);c=R(o[0]-6.4*s,o[1]-9.4);A.put(ANT,[[P(R(*o),1.5),P(a,1.2),P(c,.9),P(R(o[0]-5*s,o[1]-13.0),.35)],[P(a,1),P(R(o[0]+3,o[1]-8.6),.7),P(R(o[0]+4,o[1]-11.5),.3)],[P(c,.8),P(R(o[0]-11*s,o[1]-10.4),.3)]],rad=.9,shade=sh,blot=.4,blotc=BKD);leaf(A,R(o[0]-11*s,o[1]-10.4),150,5,1,sh);leaf(A,c,60,4.6,0,sh)
    ant((1,-4),.6,.7)
    M=lambda x,y:R(x*1.3-.6,y*1.2-.4)
    A.put(MSK,polys=[[M(-1.6,-5.6),M(2.4,-6),M(5,-3),M(5.6,.4),M(4.2,4.4),M(1.6,7),M(-1,4),M(-2.4,-1)]],rad=2.2,blot=.5,blotc=MSKD,shade=1.06,lines=.35,ang=82+p['hd'],grit=.12)
    A.put(BLK,polys=[[M(1.8,-1.8),M(4.8,-.4),M(4.4,.8),M(1.8,.2)],[M(-1,-1.6),M(.4,-1.6),M(.2,.2),M(-.8,0)]],rad=.5,drop=0);A.tint(EYE,1,[[P(M(3.4,-.4),.75)]*2,[P(M(-.3,-.8),.45)]*2],blur=.25);A.tint(BLK,.9,[[P(M(3,-6),.3),P(M(2,-3.6),.35),P(M(2.6,-2),.25)],[P(M(1.4,3.4),.35),P(M(3.6,3),.3)]],blur=.1);A.tint((196,60,40),.85,[[P(M(4.6,1.4),.5),P(M(3.6,4),.3)],[P(M(.2,1),.4),P(M(.2,4),.25)]],blur=.15)
    ant((-1.6,-4.4),1,1.05)
    # 弓（手前の手）。引くときは 奥の手
    pl=b.hf if p['wb'] else None
    if pl: arrow(A,pl,p['wa'],max(20,math.hypot(b.hn[0]-pl[0],b.hn[1]-pl[1])+3))
    bow(A,b.hn,p['wa'],pl);b.arm(0,BK,BKD,(84,62,48),lambda e,h,s:A.put(MOS,[[P(mid(e,h,.3),1.7),P(mid(e,h,.7),1.6)]],rad=.8,shade=s,lines=.6,ang=60,drop=.2))
    if p['spin']: smear(A,(255,236,190),T(2,12),29,35,-abs(p['spin'])*.95,abs(p['spin'])*.4)
    return Image.fromarray(A.finish((1.02,1.,.97),lift=.4),'RGBA')
idle=[Q(h=20+[0,.4,.8,.4][i],lean=18,na=(13,9),fa=(8,8),wa=28,wb=0,nfx=-9,ffx=10,hd=2+[0,1,2,1][i],fl=1.4+[0,.6,0,-.6][i]) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(h=18.6+abs(math.sin(t))*1.4,lean=36,nfx=1+math.cos(t)*15,nfy=max(0,math.sin(t))*7,ffx=1-math.cos(t)*15,ffy=max(0,-math.sin(t))*7,na=(12,8),fa=(-6,8),wa=60,wb=0,hd=2,fl=5+math.sin(t)))
a0=Q(h=18,lean=-2,na=(18,19),fa=(12,19),wa=0,wb=1,nfx=-13,ffx=12,fl=.6);a1=dict(a0,fa=(-4,20),lean=-4);a2=dict(a0,wb=0,fa=(-7,21),lean=-1,fl=-1);shot_=[a0,dict(a0,fa=(4,19.6)),a1,a1,a1,a2,a2,Q(wb=0,h=19)]
j0=Q(h=13,lean=30,na=(9,4),fa=(8,2),wa=60,wb=0,nfx=-9,ffx=9,fl=1);j1=Q(h=20,lean=10,na=(16,16),fa=(8,16),wa=30,wb=1,nfx=-3,nfy=9,ffx=9,ffy=11,fl=-3.6,hd=16);j2=dict(j1,na=(17,12),fa=(-3,20),wa=48,lean=24,hd=26,fl=-2);j3=dict(j2,wb=0,fa=(-7,21));air=[j0,j1,j2,j2,j3,Q(h=15,lean=24,nfx=-10,ffx=11,fl=-4,na=(12,9),wa=40)]
s0=Q(h=18,lean=-6,na=(-6,24),fa=(6,16),wa=-150,wb=0,nfx=-9,ffx=11,fl=0);s1=Q(h=15,lean=36,na=(18,10),fa=(4,12),wa=30,wb=0,nfx=-18,ffx=15,fl=6,x=5,spin=130);s2=Q(h=17,lean=20,na=(14,22),fa=(6,12),wa=-60,wb=0,nfx=-12,ffx=14,fl=3,x=7,spin=-120);slash=[s0,s0,s1,dict(s1,spin=0),s2,dict(s2,spin=0),Q(wb=0,x=4,h=18)]
gone=[Q(wb=0,h=18,k=.3,fl=1),Q(wb=0,h=17,k=1.2,fl=3,hd=10),Q(wb=0,h=15,k=2.6,fl=5,hd=16)]
hurt=[Q(h=18,lean=-18,hd=-22,na=(12,14),fa=(10,22),wa=-30,wb=0,nfx=-6,ffx=12,fl=-3,k=.7),Q(wb=0,h=18,lean=0,hd=-8,k=.3)]
death=[hurt[0],Q(h=12,lean=24,hd=26,na=(9,2),fa=(10,0),wa=80,wb=0,nfx=-9,ffx=7,fl=0,k=.8),Q(h=7,lean=60,hd=44,na=(13,8),fa=(12,6),wa=84,wb=0,nfx=-17,ffx=-4,fl=2,k=1.4),Q(h=4.4,lean=84,hd=70,na=(8,13),fa=(6,18),wa=88,wb=0,nfx=-19,ffx=-12,fl=8,k=2,x=-6),Q(h=4,lean=86,hd=74,na=(8,13),fa=(6,18),wa=88,wb=0,nfx=-19,ffx=-12,fl=9,k=2.4,x=-6)]
ANIMS=dict(idle=(5,1,idle),walk=(13,1,walk),shoot=(10,0,shot_),air=(10,0,air),slash=(12,0,slash),gone=(10,0,gone),hurt=(9,0,hurt),death=(8,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'leaf_hunter',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        L=[idle[0],walk[1],walk[5],a0,a1,a2,j0,j1,j2,s0,s1,s2,gone[1],gone[2],hurt[0],death[3]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        import multiprocessing as mp
        with mp.Pool() as pool:
            for i,m in enumerate(pool.map(fig,L)): m=preview(m,3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
