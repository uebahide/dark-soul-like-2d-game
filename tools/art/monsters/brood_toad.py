"""背卵のひきがえる（w3_toad）。背中の皮のあなに、たまごのかわりに 人の顔がつまっている。よく見ると、前足は人の手。
長い舌で引きよせる。動きは scripts/enemies/brood_toad.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=300,140,128,120
SK=(122,116,70);SKD=(40,40,38);SKL=(186,170,96);BEL=(196,176,130);BELD=(110,84,80);HOLE=(26,14,24);FACE=(206,188,166);FAD=(110,76,84);EYE=(236,176,50);BLK=(6,6,12);TON=(196,72,90);TOD=(96,22,48);WART=(150,110,80);POI=(150,90,190);SLM=(170,196,90)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=33,rot=-14,t=0.,j=.05,tg=0.,tgy=0.,ff=(34,0),bf=(-24,0),up=0,sq=0.,out=0.,puff=0.,dead=0.)
def Q(**k): d=dict(D);d.update(k);return d
def face(A,o,s,an,mo,sh=1,ey=1):
    b=math.radians(an);V=lambda u,v:(o[0]+(u*math.cos(b)-v*math.sin(b))*s,o[1]+(u*math.sin(b)+v*math.cos(b))*s)
    A.put(FACE,[[P(V(0,-1.6),4.6*s),P(V(0,2.6),3.4*s)]],rad=3*s,shade=sh,blot=.45,blotc=FAD,grit=.1,drop=.5)
    for z in(-1,1): A.put(BLK,[[P(V(z*2,-1.6),1.25*s)]*2],rad=.4,drop=0)
    if ey: [A.put((255,240,190),[[P(V(z*2+.3,-1.5),.5*s)]*2],rad=.3,shade=1.3,drop=0) for z in(-1,1)]
    A.put(BLK,[[P(V(0,2.6),1*s),P(V(0,3.2+2.2*mo),(1+.6*mo)*s)]],rad=.4,drop=0)
def hand(A,o,an,s,sh=1,c=SK,cd=SKD):
    for z in range(4): m=X(o,an-30+z*20,6*s);A.put(c,[[P(o,2.6*s),P(m,2*s),P(X(m,an-22+z*20+14,6*s),1.2*s)]],rad=1.6,shade=sh,blot=.5,blotc=cd,drop=.4)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);u0=p['up'];pf=1+.1*p['puff'];o=(CX+p['x'],G-p['h']-u0);a=math.radians(p['rot']);sq=p['sq'];R=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*(1+sq*.14)*pf,o[1]+(x*math.sin(a)+y*math.cos(a))*(1-sq*.18)*pf);fy=G-u0;dd=p['dead']
    B=lambda tt=(),polys=(),sh=1,**k:A.put(SK,tt,polys,shade=sh,**dict(dict(rad=10,blot=.55,blotc=SKD,grit=.36,drop=.55),**k))
    def fore(dx,far):
        sh=.62 if far else .98;s=R(20+dx,6);f=(o[0]+p['ff'][0]+dx,fy-4-p['ff'][1]);k=add(mid(s,f,.5),(-7,1));B([[P(s,8),P(k,5.4),P(f,4)]],sh=sh,rad=5);hand(A,f,14 if p['ff'][1]<6 else 60,1.05,sh)
    def hind(dx,far):
        sh=.62 if far else 1;s=R(-24+dx*.6,8);f=(o[0]+p['bf'][0]+dx,fy-4-p['bf'][1]);k=(s[0]-13-abs(p['bf'][0]+24)*.3,min(s[1]+2,fy-20)) if u0<8 else mid(s,f,.45,-4);B([[P(s,13),P(k,9),P(add(f,(-7,-3)),5)]],sh=sh,rad=8);B([[P(add(f,(-9,0)),4),P(add(f,(8,1)),3.4)]],sh=sh,rad=3)
        for z in range(3): B([[P(add(f,(6,0)),2.4),P(add(f,(17+z*2,-3+z*2.6)),1.2)]],sh=sh,rad=1.6)
    fore(9,True);hind(8,True)
    # 体
    B([[P(R(-30,2),19),P(R(-12,-3),26),P(R(8,-2),23),P(R(24,-3),17)]],rad=18);A.put(BEL,[[P(R(-12,17),10),P(R(8,16),12),P(R(25,11),8)]],rad=9,blot=.5,blotc=BELD,grit=.16,drop=.1)
    if p['puff']: A.put(BEL,[[P(R(24,15),11*p['puff'])]*2],rad=9,shade=1.08,blot=.45,blotc=POI,drop=.4)
    # 背中のあなと 顔
    hs=[(-38,-7,.9,-50),(-28,-17,1.15,-30),(-14,-22,1.3,-12),(1,-21,1.15,6),(-24,-3,1.,-24),(-9,-8,1.2,-6),(6,-8,.95,8),(-36,8,.75,-30)]
    for i,(x,y,s,an) in enumerate(hs):
        q=R(x,y);A.put(SKL,[[P(q,7*s)]*2],rad=2.4,shade=.92,blot=.5,blotc=SKD,drop=.4);A.put(HOLE,[[P(q,5.7*s)]*2],rad=1,shade=.7,drop=0);ou=p['out']*(3+i%3*2);n=X(q,-90+an,ou+.8*math.sin(t+i));face(A,n,s,an,.4+.5*math.sin(t*1.4+i*1.9)+p['out']*.4,1.,dd<.6)
        if ou>4: A.put(FACE,[[P(X(q,-90+an+40,4*s),1.4),P(X(n,-90+an+70,6*s),1)]],rad=.8,shade=.95,drop=.2)
    for z in range(22): u=z*2.399;q=R(-6+math.cos(u)*(12+z*1.2),2+math.sin(u)*(8+z*.5));A.put(WART,[[P(q,1.2+z%3*.6)]*2],rad=1.2,blot=.4,blotc=SKD,drop=.35)
    # 頭
    j=p['j'];up=-9*j;dn=9*j
    A.put(TOD,polys=[[R(16,0),R(52,-3+up*.5),R(53,3+dn),R(20,9+dn*.5)]],rad=2,shade=.8,drop=.1);B([[P(R(16,8+dn*.4),9),P(R(36,8+dn*.8),7),P(R(50,5+dn),4)]],rad=6,sh=.92);A.tint(BEL,.55,[[P(R(24,14+dn*.6),4),P(R(44,11+dn),3)]],blur=2)
    if p['tg']>0:
        s=R(24,3);e=(s[0]+p['tg'],fy-14-p['tgy']);m1=mid(s,e,.35);m2=mid(s,e,.7);L=spline([s,add(m1,(0,-5+3*w)),add(m2,(0,4)),e],8);A.put(TON,[[P(q,4.4-1.2*i/len(L)) for i,q in enumerate(L)]],rad=2.6,blot=.4,blotc=TOD,drop=.45);A.tint((255,190,190),.6,[[P(add(q,(0,-1.4)),.7) for q in L]],blur=.3);hand(A,e,0,1.05,1.05,TON,TOD);A.put(TON,[[P(e,5)]*2],rad=3,blot=.4,blotc=TOD,drop=.3)
    B([[P(R(10,-7+up*.3),16),P(R(30,-7+up*.7),12),P(R(47,-3+up),6)]],rad=10);A.tint(SKD,.8,[[P(R(18,3+up*.2),.8),P(R(36,2+up*.7),.9),P(R(51,1+up),.7)]],blur=.3)
    for x,y in((46,-5),(42,-7)): A.put(BLK,[[P(R(x,y+up),.8)]*2],rad=.3,drop=0)
    e=R(24,-19+up*.6);B([[P(e,8.4)]*2],rad=6,sh=1.06);A.put(EYE,[[P(add(e,(1.4,.6)),5.6)]*2],rad=4,shade=1.12 if dd<.6 else .6,blot=.35,blotc=(170,70,30),drop=.2);A.put(BLK,[[P(add(e,(-1,.8)),1.5),P(add(e,(4.2,.8)),1.5)]],rad=.6,drop=0);B([[P(add(e,(-5,-4.4)),2.6),P(add(e,(5,-4.6)),2)]],sh=.95,rad=2)
    for z in range(3): q=R(30+z*7,9+dn*.8);A.put(SLM,[[P(q,1.2),P(add(q,(w,7+z%2*5)),.5)]],rad=.8,shade=1.05,drop=.15)
    fore(0,False);hind(0,False)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=33+.8*S(c(i,4)),puff=max(0,.3*S(c(i,4)))) for i in range(4)]
walk=[Q(t=c(i,6),h=34+2*abs(S(c(i,6))),ff=(34+9*C(c(i,6)),max(0,6*S(c(i,6)))),bf=(-24-8*C(c(i,6)),max(0,-5*S(c(i,6)))),rot=-12+3*S(c(i,6))) for i in range(6)]
tongue=[Q(rot=-20,x=-5,j=.3,puff=.5),Q(rot=-24,x=-8,j=.8,puff=.9,t=1),Q(rot=-10,x=4,j=1.5,tg=90,t=2),Q(rot=-8,x=6,j=1.5,tg=132,t=3),Q(rot=-12,x=2,j=1.3,tg=70,t=4)]
hold=[Q(rot=-14,j=1.3,tg=46+[0,4,0,-4][i],t=i*1.5,tgy=2) for i in range(4)]
crouch=[Q(h=27,rot=-6,sq=.8),Q(h=24,rot=-20,sq=1.1,t=1,puff=.4)];leap=[Q(up=8,h=34,rot=-26,bf=(-46,-6),ff=(40,14),j=.5,t=c(i,2),out=.6) for i in range(2)];land=[Q(h=22,sq=1.6,rot=-2,ff=(42,0),bf=(-34,0),j=.6,out=1.),Q(h=26,sq=.9,rot=-6,ff=(38,0),t=1,out=.6)]
hatch=[Q(rot=-4,h=30,out=.5+.5*(i%2),j=.5,t=i*1.5,sq=.3) for i in range(4)]
hurt=[Q(rot=-26,x=-6,j=.9,out=1.2),Q(rot=-18,x=-3,j=.4,out=.6)]
death=[Q(rot=-30,j=1.4,out=1.5,h=36),Q(rot=0,h=24,sq=1.2,j=1,out=1.2,t=1),Q(rot=6,h=19,sq=1.8,j=.7,out=.8,t=2,dead=.7,ff=(44,0),bf=(-38,0)),Q(rot=7,h=17,sq=2.2,j=.5,out=.3,t=2,dead=1,ff=(46,0),bf=(-42,0),tg=40,tgy=-9),Q(rot=7,h=17,sq=2.2,j=.5,out=.2,t=2,dead=1,ff=(46,0),bf=(-42,0),tg=42,tgy=-9)]
ANIMS=dict(idle=(5,1,idle),walk=(8,1,walk),tongue=(7,0,tongue),hold=(10,1,hold),crouch=(6,0,crouch),leap=(8,1,leap),land=(6,0,land),hatch=(8,1,hatch),hurt=(8,0,hurt),death=(7,0,death))
def pole():
    A=Parts(26,26)
    A.put(SKD,[[(3,20,1),(8,19,2.4),(13,14,4)]],rad=2,blot=.4,blotc=SK,drop=.3);A.put(SK,[[(15,12,7)]*2],rad=5,blot=.5,blotc=SKD,drop=.4);face(A,(16,11),1.35,8,.8)
    for z in(-1,1): A.put(SK,[[(14+z*3,17,1.6),(14+z*5,22,1)]],rad=1,drop=.2)
    im=Image.fromarray(A.finish((1,1,1.02),lift=.42),'RGBA');q=np.array(im).astype(float);q[...,:3]=q[...,:3]**2/255;return Image.fromarray(q.astype('uint8'),'RGBA')
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'brood_toad',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()});pole().save(os.path.join(R,'assets/sprites/toadling.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],tongue[1],tongue[3],hold[0],crouch[1],leap[0],land[0],hatch[1],hurt[0],death[1],death[3]]
        o=Image.new('RGB',(W*4*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
