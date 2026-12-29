"""大口の影魚（w2_deepfish）。体より大きな口をもつ深海魚。ふだんは影にとけて、歯と目だけが見える。
動きは scripts/enemies/shadow_gulper.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=216,144,126,66
G=CY
BK=(52,46,74);BKD=(14,12,30);BKL=(104,96,134);POU=(134,72,104);POUD=(54,22,56);GUM=(150,44,66);TOOTH=(226,232,220);EYE=(150,240,255);DOT=(120,220,255);LURE=(255,110,120);BLK=(4,4,10);HND=(178,140,160)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,y=0,jaw=.15,full=0.,t=0.,rot=0,wv=7,curl=0.,dead=0.,st=1.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX+p['x'],CY+p['y']);a=math.radians(p['rot']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));j=p['jaw'];fu=p['full']
    B=lambda tt=(),polys=(),sh=1,**k:A.put(BK,tt,polys,shade=sh,**dict(dict(rad=5,blot=.5,blotc=BKD,grit=.1,drop=.4),**k))
    # 胴：細長い おび
    n=22;L=[]
    for i in range(n): u=i/(n-1);L.append((R(-8-u*98*p['st'],-4+math.sin(t-u*5.2)*p['wv']*u+p['curl']*u*u*30),(9.5+6*fu*(1-u)**2)*(1-u)**.75+1))
    for i in range(1,n-1):
        q,r=L[i]
        if i%2: A.put(BKL,[[P(add(q,(0,-r*.7)),.8),P(add(q,(-4,-r-5-2*math.sin(t+i))),.35)]],rad=.5,shade=.8,drop=0);A.put(BKL,[[P(add(q,(0,r*.7)),.8),P(add(q,(-4,r+4+2*math.sin(t+i))),.35)]],rad=.5,shade=.6,drop=0)
    B([[P(q,r) for q,r in L]]);A.tint(BKL,.35,[[P(add(q,(0,-r*.5)),r*.3) for q,r in L]],blur=1.5)
    for i in range(1,n-2,2): q,r=L[i];A.put(DOT,[[P(add(q,(0,r*.3)),.9*(1-p['dead']*.8))]*2],rad=.5,shade=1.2,drop=0)
    q=L[-1][0];A.tint(LURE,.6,[[P(q,3.4)]*2],blur=2);A.put(LURE,[[P(q,2.2)]*2],rad=1.4,shade=1.3,drop=0)
    # 口：上あごと、ふくろのような下あご
    up=-16-22*j;dn=20+40*j;hg=R(-12,2);ut=R(40-6*j,up*.62);lt=R(38-10*j,dn*.62)
    if fu>0:
        c=R(8,16+4*math.sin(t));r=20+7*fu;A.put(POU,[[P(R(0,10),r*.8),P(c,r),P(R(20,10),r*.72)]],rad=r*.9,blot=.5,blotc=POUD,grit=.08,drop=.4);A.tint((226,150,170),.35,[[P(add(c,(-4,-6)),r*.4)]*2],blur=6)
        for hx,hy,an in((-6,18,120),(12,26,75),(22,12,20)):       # 中から おす手のかたち
            h=R(hx,hy);A.put(HND,[[P(h,3.2)]*2],rad=2.4,shade=1.02,blot=.4,blotc=POU,drop=.25)
            for z in range(4): b=X(h,an+(z-1.5)*20,3);A.put(HND,[[P(b,1.1),P(X(b,an+(z-1.5)*18,4.4),.7)]],rad=.8,shade=1.05,drop=.2)
        for z in range(5): A.tint(POUD,.6,[[P(R(-10+z*8,-2),.5),P(R(-8+z*8.5,16),.8),P(R(-2+z*6,32),.5)]],blur=.6)
        A.put(BLK,[[P(R(4,-5),.9),P(R(36,-7),1.1)]],rad=.5,drop=0)
        for z in range(8): A.put(TOOTH,[[P(R(8+z*3.9,-6.4),.8),P(R(8.6+z*3.9,-2.6),.3)]],rad=.5,drop=.2)
        lt=R(38,-4);ut=R(40,-8)
    else:
        A.put(BLK,polys=[[hg,mid(hg,ut,.5),ut,R(43-8*j,0),lt,R(16-4*j,dn*.86),R(-4,dn*.5)]],rad=1,drop=.4)
        A.tint(GUM,.75,polys=[[R(-6,2),R(12,up*.3),R(18,0),R(10,dn*.4)]],blur=4)
        # 下あごの ふくろ
        A.put(POU,polys=[[hg,R(0,10+dn*.12),R(14,dn*.52),lt,R(38-10*j,dn*.72),R(22-6*j,dn*1.02),R(0,dn*.92),R(-12,dn*.5)]],rad=6,blot=.55,blotc=POUD,grit=.1,drop=.5)
        for z in range(6): u=z/5;A.tint(POUD,.7,[[P(R(-8+u*36,8+u*dn*.5),.6),P(R(-10+u*36,dn*(.5+.25*u)),1),P(R(-8+u*32,dn*(.76+.1*math.sin(u*3.1))),.6)]],blur=.7)
        B([[P(hg,4),P(R(12,dn*.42),2.6),P(lt,2.2)]],rad=2.4,sh=.95)
        for z in range(9):
            u=.2+z*.095;b=mid(R(-2,dn*.16),lt,u);l=(5+5*(z%3==0)+3*j)*(.7+u*.5);A.put(TOOTH,[[P(b,1.25),P(add(b,(-1.5*math.cos(a),-l*.6)),.9),P(add(b,(-2.6,-l)),.3)]],rad=.8,shade=1.05,drop=.3)
    # 上あごと頭
    uh=up if fu<=0 else -13
    B([[P(R(-12,-5),11),P(R(2,uh*.6),9.4),P(R(20,uh*.72),6.4),P(ut,3)]],rad=7);A.tint(BKL,.4,[[P(R(-6,-13),3),P(R(10,uh*.95),2.4),P(R(26,uh*.86),1.4)]],blur=2.4)
    if fu<=0:
        for z in range(9):
            u=.16+z*.1;b=mid(R(0,uh*.36),R(40-6*j,uh*.5),u);l=(5.4+5*(z%3==1)+3*j)*(.7+u*.5);A.put(TOOTH,[[P(b,1.25),P(add(b,(-1.2,l*.6)),.9),P(add(b,(-2.4,l)),.3)]],rad=.8,shade=1.1,drop=.3)
    e=R(19,uh*.78-2.4);A.put(BLK,[[P(e,4.4)]*2],rad=1.4,drop=.2);A.put(EYE,[[P(e,3)]*2],rad=2,shade=1.25*(1-.7*p['dead']),drop=0);A.put(BLK,[[P(add(e,(.6,.2)),1)]*2],rad=.4,drop=0)
    e=R(28,uh*.72-1);A.put(EYE,[[P(e,1.3)]*2],rad=.8,shade=1.1*(1-.7*p['dead']),drop=0)
    fn=R(-10,3);A.put(BKL,polys=[[fn,add(fn,(-12,5+3*math.sin(t))),add(fn,(-15,10+3*math.sin(t))),add(fn,(-7,9)),add(fn,(-1,6))]],rad=1,shade=.85,blot=.5,blotc=BKD,lines=.4,ang=160,drop=.3)
    return Image.fromarray(A.finish((1.,1.,1.05),lift=.44),'RGBA')
c=lambda i,n:i*math.tau/n
swim=[Q(t=c(i,6),jaw=.12+.05*math.sin(c(i,6))) for i in range(6)];show=[Q(jaw=.3,t=0),Q(jaw=.6,t=1,rot=-6,x=-3),Q(jaw=.9,t=2,rot=-10,x=-6),Q(jaw=1.1,t=3,rot=-12,x=-8),Q(jaw=1.15,t=4,rot=-12,x=-9)]
gulp=[Q(jaw=1.2+.08*(i%2),t=c(i,3)*1.,wv=4,x=4,st=1.06) for i in range(3)];snap=[Q(jaw=.5,x=6,t=1),Q(jaw=0,x=8,t=2,full=.3)];full=[Q(full=.9+.12*math.sin(c(i,6)),t=c(i,6),wv=4,rot=6,curl=.3) for i in range(6)]
hurt=[Q(jaw=.7,rot=-20,x=-5,t=2,wv=10),Q(jaw=.4,rot=-10,x=-2,t=3)];death=[Q(jaw=1,rot=-24,t=1,wv=11),Q(jaw=.9,rot=10,t=2.5,curl=.4,dead=.4),Q(jaw=.8,rot=20,t=4,curl=.2,wv=4,dead=.8),Q(jaw=.7,rot=26,t=4.4,curl=-.2,wv=3,dead=1),Q(jaw=.7,rot=28,t=4.6,curl=-.4,wv=2,dead=1)]
ANIMS=dict(idle=(7,1,swim),walk=(9,1,swim),show=(9,0,show),gulp=(12,1,gulp),snap=(10,0,snap),full=(7,1,full),hurt=(8,0,hurt),death=(8,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'shadow_gulper',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[swim[0],swim[3],show[1],show[4],gulp[0],snap[0],snap[1],full[0],full[3],hurt[0],death[1],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
