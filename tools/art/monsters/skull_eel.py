"""どくろ宿のうつぼ（w2_eel）。さんごのはえた大きな頭の骨に すみついた うつぼ。のどの奥から、もう一つの口が飛び出す。
free＝骨がこわれて外へ出た姿。動きは scripts/enemies/skull_eel.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=260,112,102,86
EEL=(156,132,62);EELD=(70,46,40);SPOT=(48,30,36);BEL=(212,192,132);BONE=(200,190,166);BONED=(104,86,92);COR=(206,84,88);CORD=(110,34,62);COR2=(222,150,92);BLK=(8,6,12);GUM=(158,54,72);TOOTH=(240,232,206);EYE=(210,246,255);WHT=(255,255,250);WEED=(74,112,84);BARN=(196,192,176);SAND=(168,150,124)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,sk=1,hd=(34,28),ha=8,jaw=.35,inn=0.,wob=0.,out=1,eye=1.,tilt=0,bend=None,r=1.,br=0.)
def Q(**k): d=dict(D);d.update(k);return d
def head(A,h,an,j,inn,eye,sh=1):
    r=math.radians(an);R=lambda x,y,q=0:(h[0]+x*math.cos(r+q)-y*math.sin(r+q),h[1]+x*math.sin(r+q)+y*math.cos(r+q));u=-j*.42;l=j*.62;U=lambda x,y:R(x,y,u);L=lambda x,y:R(x,y,l)
    E=lambda t=(),polys=(),s=1,**k:A.put(EEL,t,polys,shade=sh*s,**dict(dict(rad=3.4,blot=.75,blotc=SPOT,grit=.18,drop=.5),**k))
    if j>.12:
        A.put(GUM,polys=[[R(0,-3),U(18,1),L(17,0),R(0,5)]],rad=1.4,shade=sh*.65,drop=0);A.put(BLK,polys=[[R(1,-1),U(11,1),L(10,0),R(1,3)]],rad=.8,drop=0)
        if inn>0:   # のどの奥の、もう一つの口
            b=R(4+inn*15,1);c=R(9+inn*15,1);A.put(GUM,[[P(R(2,1),2.2),P(b,2),P(c,2.5)]],rad=1.6,shade=sh*1.1,drop=.2);A.put(BLK,[[P(R(11+inn*15,1),1.2)]*2],rad=.6,drop=0)
            for s in(-1,1): A.put(TOOTH,polys=[[R(8.6+inn*15,1+s*2.4),R(15+inn*15,1+s*1.6),R(11+inn*15,1+s*.4)]],rad=.5,shade=1.1,drop=0)
    E(polys=[[L(-4,2),L(6,1),L(18,.6),L(19,2.6),L(10,5),L(-3,7.4)]],s=.85,rad=2,blotc=EELD)
    for i in range(5): A.put(TOOTH,polys=[[L(5+i*3,1.4),L(6.6+i*3,-3+(i%2)*1.2),L(7.4+i*3,1.4)]],rad=.5,shade=1.1*sh,drop=0)
    E([[P(R(-7,0),7.6),P(R(-1,-1.6),7.4)]],polys=[[U(-6,-7),U(3,-8),U(12,-5.6),U(20,-2.6),U(21,0),U(10,1.2),U(-2,1.6)]]);A.tint(EELD,.8,[[P(U(6,-6),.5),P(U(14,-3.6),.5),P(U(19,-1.8),.4)]],blur=.3)
    for i in range(6): A.put(TOOTH,polys=[[U(4+i*2.8,.6),U(5.4+i*2.8,4.8-(i%2)*1.5),U(6.4+i*2.8,.6)]],rad=.5,shade=1.12*sh,drop=0)
    e=U(7,-4);A.put(BLK,[[P(e,2.1)]*2],rad=1,drop=.2);A.tint(EYE,eye,[[P(e,1.4)]*2],blur=.25);A.put(BLK,[[P(e,.6)]*2],rad=.3,drop=0);A.put(EEL,[[P(U(19,-2.4),.9),P(U(21.4,-4.4),.6)]],rad=.6,shade=1.1,drop=0)
    for x in(-6,-9): A.put(BLK,[[P(R(x,2),1)]*2],rad=.5,drop=0)
def body(A,pts,r0=6.2,sh=1):
    s=spline(pts,8);n=len(s);t=[P(q,(r0*(.72+.28*min(1,i/n*2.2)))) for i,q in enumerate(s)]
    # 背びれ
    for i in range(0,n-2,2):
        a,b=s[i],s[min(n-1,i+2)];an=math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]));A.put(EELD,polys=[[X(a,an-90,r0*.7),X(mid(a,b,.4),an-90,r0*1.45),X(b,an-90,r0*.75)]],rad=1,shade=sh*1.2,drop=0)
    A.put(EEL,[t],rad=4.4,shade=sh,blot=.8,blotc=SPOT,grit=.2,drop=.5);A.tint(BEL,.55,[[P(X(q,90,r0*.45),r0*.3) for q in s]],blur=1.2)
def skull(A,c,tilt,br):
    a=math.radians(tilt);T=lambda u,v:(c[0]+u*math.cos(a)+v*math.sin(a),c[1]-v*math.cos(a)+u*math.sin(a))
    B=lambda t=(),polys=(),s=1,**k:A.put(BONE,t,polys,shade=s,**dict(dict(rad=5,blot=.55,blotc=BONED,grit=.16,drop=.5),**k))
    B([[P(T(-10,8),18),P(T(2,10),19),P(T(10,4),13)]],rad=14);B(polys=[[T(4,-2),T(24,0),T(26,-9),T(20,-14),T(4,-14)]],rad=4,s=.95);B([[P(T(-14,-4),9),P(T(-6,-10),6)]],rad=5,s=.85);B([[P(T(4,-16),3.4),P(T(18,-17),3.4),P(T(24,-13.6),2.4)]],rad=2.6,s=.9)
    for i in range(6): B(polys=[[T(7+i*2.8,-10.4),T(9.4+i*2.8,-10.4),T(9+i*2.8,-15.4),T(7.4+i*2.8,-15.2)]],rad=.8,s=1.05,drop=.3)
    A.put(BLK,[[P(T(11,7),7),P(T(14,5.6),6)]],rad=2,drop=0);A.put(BLK,polys=[[T(22,1),T(25,-1),T(24,-6),T(20.6,-5)]],rad=.8,drop=0);B([[P(T(3,15),2.2),P(T(11,16),2.4),P(T(20,12),1.8)]],rad=1.8,s=1.05,drop=.3)
    A.tint(BONED,.9,[[P(T(-18,18),.5),P(T(-10,12),.6),P(T(-12,5),.5),P(T(-5,1),.4)]],blur=.15)
    for u,v,l,an,col in((-22,16,15,-128,COR),(-12,25,18,-104,COR),(-2,28,13,-78,COR2),(-26,4,11,-160,COR2),(6,27,9,-60,COR)):   # さんご
        o=T(u,v);e=X(o,an+tilt,l);A.put(col,[[P(o,2.7),P(mid(o,e,.6),2),P(e,1.5)]],rad=1.6,blot=.5,blotc=CORD,grit=.2,drop=.4)
        for z,s in((.4,-1),(.62,1),(.8,-1)): q=mid(o,e,z);w=X(q,an+tilt+s*46,l*.42);A.put(col,[[P(q,1.6),P(w,1.1)]],rad=1.2,blot=.4,blotc=CORD,shade=1.05,drop=.2)
    for u,v,r in((-20,-2,2),(-17,-6,1.5),(-4,22,1.7)): A.put(BARN,[[P(T(u,v),r)]*2],rad=1.4,blot=.5,blotc=BONED,drop=.4);A.put(BLK,[[P(T(u,v+.2),r*.36)]*2],rad=.3,drop=0)
    for u,l in((-16,10),(-24,8)): A.put(WEED,[[P(T(u,6),1.3),P(add(T(u,6),(-1,l*.6)),1),P(add(T(u,6),(.6,l)),.4)]],rad=.9,shade=.9,drop=.3)
    return T
def fig(p):
    A=Parts(W,H);b=(CX+p['x'],G);w=p['wob']
    if p['sk']:
        T=skull(A,(b[0],b[1]-19),p['tilt'],p['br']);o=T(9,6)
        if p['out']:
            h=(b[0]+p['hd'][0],b[1]-p['hd'][1]);L=math.dist(o,h);bend=p['bend'] if p['bend'] is not None else 12
            pts=[o,add(mid(o,h,.3),(0,-bend*.7+math.sin(w)*2)),add(mid(o,h,.68),(0,bend*.5*(L/90)+math.cos(w)*2)),X(h,p['ha']+180,6)];body(A,pts,6.4*p['r']);head(A,h,p['ha'],p['jaw'],p['inn'],p['eye'])
            A.put(BONE,[[P(T(4,1),2.4),P(T(10,-1),2.6),P(T(17,1),2)]],rad=1.8,shade=1,blot=.5,blotc=BONED,drop=.5)
        elif p['eye']: 
            for u in(9,14): A.tint(EYE,p['eye'],[[P(T(u,7),1.2)]*2],blur=.5)
    else:
        pts=[(b[0]+u,b[1]-7-v) for u,v in p['bend']];body(A,pts,7);h=(b[0]+p['hd'][0],b[1]-p['hd'][1]);head(A,h,p['ha'],p['jaw'],p['inn'],p['eye'])
        q=pts[0];A.put(EELD,polys=[[add(q,(2,-5)),add(q,(-9,-3)),add(q,(-14,1)),add(q,(-8,4)),add(q,(2,5))]],rad=2,shade=1.1,drop=.3)
        # 首に残った骨のかけら
        z=mid(pts[-2],pts[-1],.4);A.put(BONE,[[P(add(z,(-1,-8)),2),P(add(z,(1.5,0)),2.2),P(add(z,(0,7)),1.8)]],rad=1.6,blot=.5,blotc=BONED,drop=.5)
    if p['br']:
        rs=np.random.RandomState(5);k=p['br']
        for i in range(14):
            an=rs.rand()*180+180;l=rs.rand()*46*k;q=(b[0]+math.cos(math.radians(an))*l*1.3,min(G-2,b[1]-20+math.sin(math.radians(an))*l*.8+30*k*k));z=2+rs.rand()*3.6;A.put(BONE if i%3 else COR,polys=[[X(q,i*50,z),X(q,i*50+110,z*.9),X(q,i*50+230,z)]],rad=1,blot=.5,blotc=BONED,drop=.4)
    im=A.finish((1.,1.,1.02),lift=.42);return Image.fromarray(im,'RGBA')
hid=Q(out=0,eye=0);peek=[Q(out=0,eye=.5),Q(hd=(24,26),ha=4,jaw=.1),Q(hd=(32,30),ha=-6,jaw=.7)]
idle=[Q(hd=(36+[0,2,3,1][i],32+[0,1.5,3,1.5][i]),ha=6+[0,-3,-5,-2][i],jaw=[.2,.35,.55,.35][i],wob=i*1.57) for i in range(4)]
ready=[Q(hd=(20,29),ha=-4,jaw=.15,bend=5,eye=1),Q(hd=(18,28),ha=-2,jaw=.3,bend=4),Q(hd=(17,28),ha=0,jaw=.45,bend=4)]
low=[ready[0],ready[1],ready[2],ready[2],Q(hd=(118,13),ha=6,jaw=1,inn=1,bend=10),Q(hd=(122,12),ha=5,jaw=.7,inn=.5,bend=8,wob=1)]
rh=[Q(hd=(22,40),ha=-22,jaw=.2,bend=3),Q(hd=(20,44),ha=-26,jaw=.5,bend=3),Q(hd=(19,45),ha=-28,jaw=.7,bend=3)];high=[rh[0],rh[1],rh[2],rh[2],Q(hd=(108,44),ha=2,jaw=1.1,inn=1,bend=14),Q(hd=(112,42),ha=4,jaw=.8,inn=.6,bend=12,wob=1)]
loose=[Q(hd=(104+[0,2,-1,1][i],10+[0,1,0,2][i]),ha=[14,20,12,18][i],jaw=[.7,.4,.8,.5][i],bend=[-4,2,-6,0][i],wob=i*1.5,eye=.6) for i in range(4)];back=[Q(hd=(76,20),ha=0,jaw=.2,bend=16),Q(hd=(48,26),ha=-6,jaw=.1,bend=14)]
hurt=[Q(hd=(30,44),ha=-60,jaw=1.1,tilt=-5,x=-2,bend=6),Q(hd=(32,38),ha=-34,jaw=.8,tilt=-2,bend=8)]
br=[Q(hd=(30,46),ha=-70,jaw=1.2,tilt=-8,bend=4),Q(hd=(30,48),ha=-74,jaw=1.3,tilt=6,bend=4)]
S=lambda ph,n=5,L=74,am=7:[(-52+L*i/(n-1),am*.35+am*.65*max(-0.4,math.sin(ph+i*1.9))) for i in range(n)]
def F(**k): d=Q(sk=0,hd=(38,24),ha=4,bend=S(0)+[(30,14)]);d.update(k);return d
fi=[F(bend=S(i*.4)+[(26,15+i%2)],hd=(37,25+[0,1,2,1][i]),ha=2-i,jaw=[.3,.5,.7,.5][i]) for i in range(4)];brk=br+[F(br=.35,hd=(34,34),ha=-20,jaw=1.2,bend=S(0)+[(20,24)]),F(br=.7,hd=(36,30),ha=-10,jaw=1.1,bend=S(.5)+[(22,20)]),F(br=1,jaw=.8)]
fw=[F(bend=S(-i*math.pi/4,am=9)+[(26,11+2*math.sin(i*.785))],hd=(38,18+2*math.sin(i*.785)),ha=3,jaw=.4) for i in range(8)]
fb0=F(bend=[(-34,2),(-14,10),(-28,20),(-12,28),(4,24)],hd=(14,34),ha=-8,jaw=.6);fb1=F(bend=[(-40,2),(-20,3),(6,8),(30,9),(50,9)],hd=(62,17),ha=4,jaw=1.1,inn=1);fbite=[F(bend=[(-46,2),(-24,8),(-22,14),(0,16),(12,18)],hd=(22,28),ha=-4),fb0,fb0,fb0,fb1,fb1,dict(fb1,jaw=.3,inn=.2),fi[0]]
fh=[F(bend=S(0)+[(16,24)],hd=(22,38),ha=-64,jaw=1.2),F(bend=S(.6)+[(22,18)],hd=(32,31),ha=-30,jaw=.8)]
death=[fh[0],F(bend=[(-40,1),(-22,12),(-4,3),(14,12),(26,20)],hd=(34,24),ha=30,jaw=1.2),F(bend=[(-46,1),(-26,7),(-6,1),(14,5),(32,8)],hd=(42,11),ha=16,jaw=1,eye=.6),F(bend=[(-48,0),(-28,2),(-8,0),(14,1),(34,2)],hd=(45,8),ha=8,jaw=.9,inn=.5,eye=.2),F(bend=[(-48,0),(-28,1),(-8,0),(14,0),(34,1)],hd=(45,7),ha=6,jaw=.95,inn=.9,eye=0)]
ANIMS=dict(idle=(5,1,idle),walk=(5,1,idle),hidden=(1,1,[hid]),peek=(8,0,peek),low=(10,0,low),high=(10,0,high),loose=(8,1,loose),back=(10,0,back),hurt=(8,0,hurt),crack=(8,0,brk),freeidle=(6,1,fi),freewalk=(13,1,fw),freebite=(11,0,fbite),freehurt=(8,0,fh),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'skull_eel',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[hid,idle[0],low[2],low[4],rh[2],high[4],loose[0],hurt[0],brk[3],fi[0],fw[2],fw[5],fb0,fb1,fh[0],death[4]]
        o=Image.new('RGB',(W*4*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
