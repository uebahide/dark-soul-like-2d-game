"""子守り花の口（w3_flower 食人花）。舌の先に ひざをかかえた子どもの人形をぶらさげて、人をさそう花。花びらは人の皮、口の中は人の歯が二重。
根もとの ふくろに、のみこんだ人が すけて見える。動きは scripts/enemies/lullaby_flower.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=272,176,164,112
ST=(98,124,70);STD=(30,40,34);PE=(204,72,88);PED=(84,16,44);PEL=(238,170,150);MO=(112,16,40);BLK=(8,5,14);TO=(238,226,190);TOD=(160,120,80);TG=(206,86,104);TGD=(110,24,52);SK=(206,176,152);SKD=(104,66,74);BU=(166,156,92);BUD=(70,54,40);TH=(204,188,140);LE=(74,112,60);LED=(22,40,34);GL=(255,214,120);RAG=(190,184,170);RT=(92,70,50);RTD=(34,26,26);HR=(48,30,30)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
# hx,hy=根もとから見た花の場所  ha=向き  op=ひらき  tg=舌の先（花から。なければ短い）  bu=ふくろのふくらみ
D=dict(hx=26,hy=-86,ha=20.,op=.45,tg=(34,34),doll=1.,bu=1.,t=0.,bend=-26.,dead=0.,hold=0.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);o=(CX,G-4);h=(CX+p['hx'],G+p['hy']);op=p['op'];b=p['bu'];ha=p['ha'];F=lambda f,n:(h[0]+math.cos(math.radians(ha))*f-math.sin(math.radians(ha))*n,h[1]+math.sin(math.radians(ha))*f+math.cos(math.radians(ha))*n)
    # 根（人の指のように 地面をつかむ）
    for z,l in((-1,44),(1,40),(-.55,30),(.6,28)):
        e=(o[0]+z*l,G-1);A.put(RT,[[P((o[0]+z*6,G-12),5),P((o[0]+z*l*.55,G-13+3*abs(z)),3.8),P(e,1.4)]],rad=2.6,shade=.7 if abs(z)==1 else .9,blot=.55,blotc=RTD,grit=.3,drop=.4)
    # 葉
    for s,l,y in((-1,54,-18),(1,50,-14)):
        q=(o[0]+s*10,G-14);e=(o[0]+s*l,G+y-6*w*s*.5);m=(o[0]+s*l*.55,G+y-20);A.put(LE,[[P(q,2),P(mid(q,m,.6),7),P(m,10),P(mid(m,e,.6),6),P(e,1)]],rad=5,shade=.72,blot=.55,blotc=LED,grit=.2,drop=.5);A.tint(LED,.8,[[P(q,.8),P(m,.8),P(e,.5)]],blur=.4)
        for z in range(5): u=mid(q,m,.3+z*.2) if z<4 else mid(m,e,.6);A.put(TH,[[P((u[0],u[1]-7),1.3),P((u[0]+s*2,u[1]-13),.4)]],rad=.7,shade=.8,drop=.2)
    # 茎
    k=(o[0]+p['bend'],G-52+(p['hy']+86)*.35);neck=[(o[0]-2,G-26),(o[0]+p['bend']*.7,G-40),k,(mid(k,h,.55)[0],mid(k,h,.55)[1]-10),F(-15,0)];L=spline(neck,8);n=len(L)
    A.put(ST,[[P(q,8.6-3*i/n) for i,q in enumerate(L)]],rad=5.4,blot=.5,blotc=STD,grit=.26,drop=.6)
    A.tint(PED,.45,[[P((q[0]-2,q[1]-1),1.2) for q in L[n//3:]]],blur=1)
    for i in range(3,n-3,4):
        an=math.degrees(math.atan2(L[i+1][1]-L[i][1],L[i+1][0]-L[i][0]));s=1 if i%8<4 else -1;q=X(L[i],an+90*s,5);A.put(TH,[[P(q,2),P(X(q,an+70*s,8),.4)]],rad=1,drop=.3)
    # ふくろ（中に人）
    c0=(o[0],G-19);R=(25*b,19*b)
    A.put(BU,polys=[[(c0[0]+math.cos(math.radians(z))*R[0],min(G-1,c0[1]+math.sin(math.radians(z))*R[1])) for z in range(0,360,12)]],rad=12,blot=.55,blotc=BUD,grit=.2,drop=.6)
    A.tint((235,150,90),.5,[[P((c0[0]+3,c0[1]+2),11*b)]*2],blur=4)
    fc=(c0[0]+8+w,c0[1]-2);A.tint(SKD,.55,[[P(fc,7),P((fc[0]-1,fc[1]+4),5)],[P((fc[0]-12,fc[1]+10),4),P((fc[0]-4,fc[1]+13),4)]],blur=1);A.tint(SK,.75,[[P(fc,5.6),P((fc[0],fc[1]+4),4)]],blur=.8)
    A.tint(BLK,.95,[[P((fc[0]-2.6,fc[1]-1),1.5)]*2,[P((fc[0]+2.8,fc[1]-1),1.5)]*2,[P((fc[0],fc[1]+4),1.5),P((fc[0],fc[1]+6+w),1.7)]],blur=.3)
    for s,x,y in((1,17,4),(-1,-12,-3)):
        q=(c0[0]+x*b,c0[1]+y)
        for z in range(4): A.tint(SK,.8,[[P(q,2),P(X(q,-60-60*(s<0)+z*24-20,6.5),1)]],blur=.4)
    for z in(-70,-35,0,35,70): A.tint(BUD,.6,[[P((c0[0]+math.sin(math.radians(z))*6,c0[1]-R[1]),.8),P((c0[0]+math.sin(math.radians(z))*R[0]*.9,c0[1]),.9),P((c0[0]+math.sin(math.radians(z))*R[0]*.8,G-4),.7)]],blur=.5)
    # 花。口は F 向きの だ円。花びら8枚
    RN,RF=20+9*op,8+10*op;
    def petal(th,sh):
        a=math.radians(th);n0,f0=math.cos(a),math.sin(a);ba=F(f0*RF-3,n0*RN*.8);Lp=31;
        mx=F(f0*RF+Lp*(.55-.3*op),n0*(RN+Lp*(.12+.62*op)));tp=F(f0*(RF+9*op)+Lp*(1.02-1.0*op)+3*math.sin(t+th),n0*(RN*(.25+.75*op)+Lp*(1.12*op)));cu=F(f0*(RF+9*op)+Lp*(1.02-1.0*op)-6*op,n0*(RN*(.25+.75*op)+Lp*1.12*op+3))
        A.put(PE,[[P(ba,6),P(mid(ba,mx,.55),9.5),P(mx,10.5),P(mid(mx,tp,.6),7),P(tp,1.6)]],rad=5,shade=sh,blot=.6,blotc=PED,grit=.18,drop=.6)
        A.tint(PEL,.55,[[P(mid(mx,tp,.3),4),P(mid(mx,tp,.8),2)]],blur=1.6)
        for z in(-1,0,1): q=mid(mx,tp,.2);A.tint(PED,.7,[[P(ba,.7),P((mid(ba,mx,.6)[0]+z*3,mid(ba,mx,.6)[1]+z*2),.7),P((q[0]+z*4,q[1]+z*2),.5)]],blur=.5)
        A.put(TH,[[P(tp,1.5),P(X(tp,math.degrees(math.atan2(cu[1]-mx[1],cu[0]-mx[0])),6),.4)]],rad=.8,shade=sh,drop=.2)
    A.put(ST,[[P(F(-17,0),6),P(F(-7,0),13)]],rad=7,shade=.85,blot=.5,blotc=STD,grit=.2,drop=.5)
    for th in(220,320,190,350,270): petal(th,.62)
    rim=lambda k,ff=0:[F(math.sin(math.radians(z))*RF*k+ff,math.cos(math.radians(z))*RN*k) for z in range(0,360,15)]
    if op>.12:
        A.put(MO,polys=[rim(1.02)],rad=4,blot=.5,blotc=BLK,drop=.4);A.put(BLK,polys=[rim(.66)],rad=2,drop=0)
        for ring,kk,ln in((0,.96,8),(1,.66,6)):
            for z in range(0,360,24 if ring==0 else 32):
                a=math.radians(z);q=F(math.sin(a)*RF*kk,math.cos(a)*RN*kk);e=F(math.sin(a)*RF*kk*.3+2.5,math.cos(a)*(RN*kk-ln*min(1,.4+op)));A.put(TO,[[P(q,2.3-.4*ring),P(mid(q,e,.7),1.9-.3*ring)]],rad=1.2,shade=1 if ring==0 else .7,blot=.4,blotc=TOD,drop=.35)
        # 舌と 人形
        if p['tg']:
            e=(h[0]+p['tg'][0],h[1]+p['tg'][1]);A.put(TG,[[P(F(1,3),5),P(F(12,5),4.6),P((mid(F(12,5),e,.6)[0]+5,mid(F(12,5),e,.5)[1]-4),3),P(e,2)]],rad=2.8,blot=.5,blotc=TGD,drop=.5)
            if p['doll']:
                d=(e[0]+w,e[1]+5);A.tint(GL,.5,[[P(d,13)]*2],blur=5)
                A.put(RAG,[[P((d[0]-2,d[1]+7),5),P((d[0]-1,d[1]+13),6)]],rad=3.4,blot=.45,blotc=(110,96,90),grit=.2,drop=.5)
                A.put(SK,[[P((d[0]+1,d[1]+8),1.8),P((d[0]+7,d[1]+8),2),P((d[0]+5,d[1]+16),1.7)]],rad=1.2,blot=.4,blotc=SKD,drop=.4);A.put(SK,[[P((d[0]-1,d[1]+7),1.5),P((d[0]+4,d[1]+13),1.4),P((d[0]+8,d[1]+11),1.2)]],rad=1,shade=.9,drop=.35)
                A.put(SK,[[P(d,5.2),P((d[0]+1,d[1]+2),4.4)]],rad=3.6,blot=.35,blotc=SKD,drop=.45);A.put(HR,[[P((d[0]-3,d[1]-3),3),P((d[0]-5,d[1]+3),2.4),P((d[0]-6,d[1]+9),1.2)],[P((d[0]-2,d[1]-4),2.6),P((d[0]+3,d[1]-3.6),1.8)]],rad=1.6,drop=.3)
                A.put(BLK,[[P((d[0]+3.6,d[1]+.6),1.2)]*2,[P((d[0]+.4,d[1]+.8),1.2)]*2,[P((d[0]+1.4,d[1]+3.8),.6),P((d[0]+3.6,d[1]+3.6),.6)]],rad=.4,drop=0)
    if p['hold']:   # のみこんだ足が 出ている
        for z in(-1,1): q=F(12,z*5);A.put((110,112,124),[[P(q,3.4),P(F(26,z*7+5*w*z),2.8),P(F(38,z*6-6*w*z),2)]],rad=2,blot=.5,blotc=(40,40,56),drop=.4)
    for th in((150,30,90) if op<.3 else (160,20)): petal(th,1. if th==90 else .92)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin
idle=[Q(t=c(i,4),hy=-86+2*S(c(i,4)),hx=26+2*S(c(i,4)+1),tg=(34+2*S(c(i,4)+2),34+3*S(c(i,4))),op=.42+.05*S(c(i,4)),bu=1+.02*S(c(i,4))) for i in range(4)]
bite=[Q(hx=-14,hy=-92,ha=-6,op=.6,tg=None,bend=-40,t=1),Q(hx=-22,hy=-94,ha=-10,op=.8,tg=None,bend=-46,t=2),Q(hx=-23,hy=-94,ha=-11,op=.84,tg=None,bend=-47,t=2.6),Q(hx=82,hy=-50,ha=14,op=.75,tg=None,bend=2,t=3),Q(hx=88,hy=-36,ha=24,op=.1,tg=None,bend=6,t=4)]
flop=[Q(hx=80,hy=-32,ha=26,op=.36,tg=None,bend=2,t=c(i,3)) for i in range(3)]
wide=[Q(hx=16,hy=-84,ha=30,op=.8,tg=(24,16),doll=0,bend=-30,t=1),Q(hx=18,hy=-82,ha=36,op=1.05,tg=(20,22),doll=0,bend=-32,bu=.94,t=2),Q(hx=19,hy=-81,ha=36,op=1.1,tg=(22,18),doll=0,bend=-32,bu=.9,t=4)]
snap=[Q(hx=44,hy=-50,ha=60,op=.7,tg=None,bend=-20,t=1),Q(hx=48,hy=-40,ha=66,op=.02,tg=None,bend=-18,t=2)]
hold=[Q(hx=30,hy=-88+3*(i%2),ha=-50+8*(i%2),op=.12,tg=None,hold=1,bend=-24,t=i*2.2,bu=1.05) for i in range(3)]
spit=[Q(hx=2,hy=-84,ha=-20,op=.12,tg=None,bend=-34,bu=1.12,t=1),Q(hx=0,hy=-82,ha=-26,op=.1,tg=None,bend=-36,bu=1.18,t=2),Q(hx=22,hy=-94,ha=-38,op=.7,tg=None,bend=-22,bu=.9,t=3)]
choke=[Q(hx=34+3*(i%2),hy=-58,ha=52+6*(i%2),op=.55,tg=(16,30),doll=0,bend=-18,bu=.95+.06*(i%2),t=i*2.) for i in range(3)]
hurt=[Q(hx=-4,hy=-88,ha=-40,op=.8,tg=None,bend=-34,t=1),Q(hx=12,hy=-86,ha=-10,op=.5,tg=None,bend=-30,t=2)]
death=[Q(hx=-6,hy=-94,ha=-60,op=1.,tg=None,bend=-30,t=1),Q(hx=40,hy=-60,ha=30,op=.7,tg=None,bend=-14,bu=.85,t=2),Q(hx=66,hy=-32,ha=30,op=.3,tg=None,bend=0,bu=.6,t=3),Q(hx=66,hy=-25,ha=34,op=.16,tg=None,bend=0,bu=.5,t=3)]
ANIMS=dict(idle=(5,1,idle),bite=(8,0,bite),flop=(6,1,flop),wide=(6,0,wide),snap=(14,0,snap),hold=(8,1,hold),spit=(6,0,spit),choke=(8,1,choke),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'lullaby_flower',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],bite[2],bite[3],flop[0],wide[2],snap[1],hold[0],spit[2],death[3]]
        o=Image.new('RGB',(W*3*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
