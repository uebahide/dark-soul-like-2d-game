"""顔真珠の大貝（w2_clam）。真珠の表面に、のみこまれた人の顔がうかんでいる。身のふちには目がならぶ。
動きは scripts/enemies/pearl_clam.gd。face_pearl.png も作る"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=156,132,118,74
SH=(128,124,140);SHD=(54,48,72);SHL=(196,186,178);MAN=(84,74,150);MAND=(34,22,66);TEAL=(74,190,186);FL=(196,136,142);FLD=(110,52,80);PR=(226,218,222);PRD=(140,126,158);BLK=(8,6,14);WHT=(255,252,248);EYE=(250,214,110);COR=(196,84,92);CORD=(96,32,58);MOSS=(74,110,84);BARN=(196,192,176);SAND=(160,146,122);TOOTH=(222,214,196)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,y=0,op=0.,rot=0,pearl=1,look=0.,mo=.3,wob=0.,glow=0.,foot=0.,crack=0.)
def Q(**k): d=dict(D);d.update(k);return d
def pearl(A,c,r,a=0,mo=.3,glow=0,sh=1):
    R=lambda x,y:(c[0]+(x*math.cos(a)-y*math.sin(a))*r,c[1]+(x*math.sin(a)+y*math.cos(a))*r);k=r/10
    A.put(PR,[[P(c,r)]*2],rad=r*.95,shade=sh*1.02,blot=.4,blotc=PRD,grit=.05,drop=.4);A.tint((150,190,214),.5,[[P(R(-.5,.5),r*.3)]*2],blur=r*.2);A.tint((226,170,190),.45,[[P(R(.55,-.5),r*.28)]*2],blur=r*.2)
    F=lambda t,s=1.08,**q:A.put(PR,t,rad=1.4*k,shade=sh*s,blot=.3,blotc=PRD,drop=.35,**q)
    for z in(-1,1): A.tint((84,70,108),1,[[P(R(z*.38,-.14),r*.24)]*2],blur=r*.07);F([[P(R(z*.62,-.3),.7*k),P(R(z*.36,-.42),1.2*k),P(R(z*.12,-.3),.9*k)]]);A.put(BLK,[[P(R(z*.54,-.08),.45*k),P(R(z*.38,-.02),.75*k),P(R(z*.22,-.1),.45*k)]],rad=.4,drop=0);A.tint((110,92,130),.9,[[P(R(z*.5,.14),.6*k),P(R(z*.36,.5),.8*k)]],blur=.6*k)
    F([[P(R(0,-.32),.8*k),P(R(.03,.06),1.3*k)]]);F([[P(R(-.24,.3),.8*k),P(R(0,.2),.9*k),P(R(.24,.3),.8*k)],[P(R(-.2,.62+.2*mo),.8*k),P(R(0,.72+.24*mo),.9*k),P(R(.2,.62+.2*mo),.8*k)]],1.);A.put(BLK,polys=[[R(-.2,.36),R(0,.3),R(.2,.36),R(.17,.56+.2*mo),R(0,.64+.24*mo),R(-.17,.56+.2*mo)]],rad=.6,drop=0);A.put(WHT,[[P(R(-.45,-.66),r*.1)]*2],rad=.6,shade=1.3,drop=0)
def fig(p):
    A=Parts(W,H);b=(CX+p['x'],G-p['y']);a0=math.radians(p['rot']);T=lambda u,v:(b[0]+u*math.cos(a0)+v*math.sin(a0),b[1]-v*math.cos(a0)+u*math.sin(a0));op=p['op'];hg=T(-27,17);oa=a0-math.radians(op*62)
    U=lambda u,v:(hg[0]+(u+27)*math.cos(oa)+(v-17)*math.sin(oa),hg[1]-(v-17)*math.cos(oa)+(u+27)*math.sin(oa))
    S=lambda t=(),polys=(),sh=1,**k:A.put(SH,t,polys,shade=sh,**dict(dict(rad=5,blot=.55,blotc=SHD,grit=.24,drop=.5),**k))
    edge=[(32,17),(27,22),(21,16.5),(14,21.5),(7,16),(-1,20.5),(-9,16),(-17,19)]     # かみ合う ふち
    if op>.04:
        # 上の殻の うちがわ
        A.put(PRD,polys=[[U(-27,18),U(-10,17),U(10,17),U(30,19),U(25,32),U(6,41),U(-14,38)]],rad=4,shade=.6,blot=.5,blotc=MAND,drop=0)
        A.put(FLD,polys=[[T(-25,15),T(26,14),mid(T(24,16),U(24,18),.34),mid(T(6,18),U(8,18),.5),mid(T(18,16),U(26,18),.8),U(26,20),U(-12,21)]] if op<.45 else [[T(-25,15),T(16,15),mid(T(4,18),U(6,18),.3),mid(T(-6,18),U(-4,18),.5),mid(T(2,18),U(8,18),.78),U(20,20),U(-12,21)]],rad=4,shade=.75,blot=.6,blotc=(40,12,34),grit=.1,drop=0)
        for uu,g in((-16,.7),(-8,1.1),(1,.9),(10,1.2),(19,.8)):
            m0,m1=T(uu,17),U(uu+2,17);q=mid(m0,m1,.5);A.put(FL,[[P(m0,g+.6),P(add(q,(-3+math.sin(uu+p['wob']),2)),g*.55),P(m1,g+.5)]],rad=.8,shade=.95,blot=.4,blotc=FLD,drop=.2)
        # 上の身
        A.put(MAN,[[P(U(-20,17),3),P(U(-4,15.6),4),P(U(12,16.6),4),P(U(27,17.4),2.8)]],rad=2.6,blot=.6,blotc=MAND,shade=.9,drop=.3)
    # 下の身
    if op>.04:
        A.put(FL,[[P(T(-18,12),6),P(T(-2,11),8),P(T(16,12),6.4)]],rad=5,blot=.5,blotc=FLD,grit=.1,drop=.2);A.put(MAN,[[P(T(-22,18),3.2),P(T(-10,20.5+math.sin(p['wob'])),4),P(T(4,20+math.sin(p['wob']+2)),4.2),P(T(18,20.5+math.sin(p['wob']+4)),3.8),P(T(28,18),2.6)]],rad=2.6,blot=.6,blotc=MAND,drop=.3)
        if p['pearl']: r=11.5;c=T(3,21+r*.5+op*1.6);pearl(A,c,r*min(1,.62+op*.6),a0+p['look'],p['mo'],p['glow']);A.tint((255,240,200),p['glow'],[[P(c,r)]*2],blur=2)
        A.put(MAN,[[P(T(-14,20),2.6),P(T(-3,19.6+math.sin(p['wob']+1)),3.4),P(T(10,19.4+math.sin(p['wob']+3)),3.4),P(T(24,19.4),2.6)]],rad=2.2,blot=.6,blotc=MAND,shade=1.05,drop=.3)
        for i,(u,v) in enumerate(((-13,20.6),(-6,20),(2,19.6),(10,19.8),(18,20),(25,20))): q=T(u,v+math.sin(p['wob']+i)*.7);A.put(TEAL,[[P(q,1.9)]*2],rad=1,shade=1.1,drop=.2);A.put(EYE,[[P(q,1.2)]*2],rad=.8,shade=1.2,drop=0);A.put(BLK,[[P(add(q,(.4,0)),.5)]*2],rad=.3,drop=0)
        for i,u in enumerate((-8,2,12,22)): q=U(u,16);A.put(TEAL,[[P(q,1.5)]*2],rad=1,drop=.2);A.put(BLK,[[P(q,.5)]*2],rad=.3,drop=0)
    if p['foot']: k=p['foot'];A.put(FL,[[P(T(24,14),4),P(T(24+16*k,12+3*k),4.4),P(T(24+34*k,5),3.2)]],rad=3,blot=.5,blotc=FLD,drop=.4)
    def shell(F,up):
        sg=1 if up else -1
        # 扇のあぜ
        out=[(-31,17),(-32,17+sg*7),(-25,17+sg*(20 if up else 13)),(-10,17+sg*(28 if up else 16)),(8,17+sg*(28 if up else 16)),(23,17+sg*(20 if up else 12)),(32,17+sg*(8 if up else 5))]
        S(polys=[[F(*q) for q in out]+[F(*q) for q in edge]],rad=8,sh=1 if up else .82)
        for i,(eu,ev) in enumerate([(32,17+sg*3),(25,17+sg*(17 if up else 10)),(11,17+sg*(26 if up else 14)),(-5,17+sg*(28 if up else 15.5)),(-20,17+sg*(22 if up else 13))]):
            n=F(-29,17+sg*2);m=F((eu-29)/2+3,17+sg*2+(ev-17)*.62);A.put(SH,[[P(n,1.4),P(m,3.4),P(F(eu,ev),3.8)]],rad=2.8,shade=1.08 if up else .86,blot=.55,blotc=SHD,grit=.22,drop=.6)
            for t in(.45,.7,.92): z=mid(n,F(eu,ev),t);A.tint(SHD,.65,[[P(add(z,(-1.4,-2)),.5),P(add(z,(1.4,2)),.5)]],blur=.4)
        A.put(SHL,[[P(F(*q),1.5) for q in edge]],rad=1.1,shade=1.02,blot=.4,blotc=SHD,drop=.3)
    shell(T,False);shell(U,True)
    A.put(SHD,[[P(hg,4.4)]*2],rad=3,shade=1.2,blot=.5,blotc=BLK,drop=.5)
    for u,v,l,an in((-14,42,11,-108),(-5,45,14,-84),(5,44,8,-62)):
        o=U(u,v);e=X(o,an+math.degrees(oa),l);A.put(COR,[[P(o,2.3),P(e,1.3)]],rad=1.4,blot=.5,blotc=CORD,grit=.2,drop=.4)
        for z,s in((.45,-1),(.7,1)): q=mid(o,e,z);A.put(COR,[[P(q,1.4),P(X(q,an+math.degrees(oa)+s*50,l*.4),.9)]],rad=1,blot=.4,blotc=CORD,drop=.2)
    for u,v,r in((14,37,2),(18,33,1.5),(-20,32,1.8),(-24,8,1.7)): F=U if v>17 else T;A.put(BARN,[[P(F(u,v),r)]*2],rad=1.3,blot=.5,blotc=SHD,drop=.4);A.put(BLK,[[P(F(u,v+.2),r*.36)]*2],rad=.3,drop=0)
    for u,l in((-26,9),(-4,7),(20,8)): q=U(u,24);A.put(MOSS,[[P(q,1.3),P(add(q,(-.8,l*.6)),1),P(add(q,(.4,l)),.4)]],rad=.8,shade=.85,drop=.3)
    A.tint(MOSS,.45,[[P(U(-26,24),3),P(U(-12,40),3)]],blur=2)
    if p['crack']>0:
        for q in((U(0,44),U(4,36),U(-1,30),U(6,22)),(U(4,36),U(14,32),U(18,26)),(T(-6,4),T(0,9),T(6,5))): A.tint(BLK,p['crack'],[[P(z,.9) for z in q]],blur=.1)
    if p['y']<=0:
        for i in range(8): u=-34+i*9;A.put(SAND,[[P((b[0]+u,G+1-abs(math.sin(i*2.1))),2.2),P((b[0]+u+5,G+1.4),1.6)]],rad=1.4,grit=.4,drop=0)
    im=A.finish((1.,1.,1.03),lift=.41).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
closed=[Q()];lure=[Q(op=.3+[0,.03,.06,.03][i],wob=i*1.57,glow=[0,.25,.5,.25][i],mo=.1) for i in range(4)]
snap=[Q(op=.6,mo=.8),Q(op=.95,rot=-8,mo=1),Q(op=1.05,rot=-10,mo=1,x=-1),Q(op=1.1,rot=-12,mo=1,x=-3),Q(op=0,rot=8,x=12),Q(op=.08,rot=4,x=10),Q(op=0,x=5)]
spit=[Q(op=.3,x=-1),Q(op=.5,rot=-6,x=-3,mo=.6),Q(op=.7,rot=-10,x=-5,mo=1,glow=.5),Q(op=.8,rot=-12,x=-6,mo=1,glow=.9),Q(op=1,rot=4,x=3,mo=1),Q(op=.95,rot=2,x=1,mo=1)];gape=[Q(op=.85+[0,.05,.1,.05][i],wob=i*1.57,mo=[.5,.8,1,.7][i],look=[-.1,0,.1,0][i]) for i in range(4)]
hop=[Q(rot=-6),Q(rot=-14,op=.3,x=-3),Q(y=2,rot=-24,op=.1),Q(y=4,rot=-10,op=0),Q(y=4,rot=14,op=0),Q(rot=0,op=.12)]
stun=[Q(op=1.25+[0,.06,0,-.06][i],rot=-4+[0,3,0,-3][i],wob=i*1.57,mo=1,look=i*.5-.7,crack=.7) for i in range(4)];hurt=[Q(rot=-12,x=-4,op=.25,mo=1),Q(rot=-5,x=-2,op=.1)];shut=[Q(rot=[0,-2][i],x=[0,-1][i]) for i in range(2)]
death=[Q(op=.6,rot=-14,x=-4,mo=1,crack=.6),Q(op=1.2,rot=6,mo=1,crack=.9),Q(op=1.4,rot=2,mo=.8,crack=1,look=.4),Q(op=1.55,rot=0,mo=.6,crack=1,look=.9,wob=1),Q(op=1.6,rot=0,mo=.4,crack=1,look=1.1,wob=2)]
ANIMS=dict(idle=(1,1,closed),walk=(1,1,closed),lure=(5,1,lure),snap=(11,0,snap),spit=(8,0,spit),gape=(6,1,gape),hop=(9,0,hop),stun=(7,1,stun),shut=(12,1,shut),hurt=(8,0,hurt),death=(7,0,death))
def pearl_img():
    A=Parts(20,20);pearl(A,(10,10),7,0,1);return Image.fromarray(A.finish((1,1,1.03),lift=.42),'RGBA')
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'pearl_clam',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()});pearl_img().save(os.path.join(R,'assets/sprites/face_pearl.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[closed[0],lure[2],snap[3],snap[4],spit[3],gape[2],hop[2],hop[4],stun[0],hurt[0],death[2],death[4]]
        o=Image.new('RGB',(W*4*3,H*3*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
