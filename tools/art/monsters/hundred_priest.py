"""百手の司祭（priest）。顔をぬいつけられた白いベールの司祭。背中から生えた たくさんの手が、光の輪のようにならんで いのっている。足はなく、床から少し浮く。
動きは scripts/enemies/priest.gd、落ちてくる光の手は scripts/enemies/judging_hand.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=170,134,120,80
ROBE=(168,160,150);ROBED=(84,74,80);RED=(116,26,34);REDD=(48,12,22);GOLD=(188,146,70);SKIN=(176,166,152);ROT=(110,96,100);VEIL=(206,200,188);BLK=(8,5,10);LIGHT=(255,226,140);WAX=(214,202,170)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,y=0,lean=6,fan=1,spin=0,ha=70,he=110,na=74,ne=108,hd=8,glow=.6,fl=0,cen=0,drop=0)
def Q(**k): d=dict(D);d.update(k);return d
def handp(A,o,an,s=1,sh=1,open_=0,c=SKIN):
    X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);A.put(c,[[P(o,2*s),P(X(o,an,2.6*s),2.1*s)]],rad=1.4*s,shade=sh,blot=.35,blotc=ROT,drop=.35)
    for j in range(4): b=an+(j-1.5)*(7+open_*16);q=X(X(o,an,2.4*s),an+90,(j-1.5)*1.1*s);A.put(c,[[P(q,.85*s),P(X(q,b,4.6*s),.6*s)]],rad=.7*s,shade=sh*1.05,drop=.2)
    A.put(c,[[P(X(o,an-60,1.6*s),.8*s),P(X(o,an-40-open_*20,4*s),.5*s)]],rad=.6*s,shade=sh,drop=.2)
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-40+p['y']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    R_=lambda t=(),polys=(),sh=1,c=ROBE,d=ROBED,**k:A.put(c,t,polys,shade=sh,**dict(dict(rad=3,lines=.24,ang=84,blot=.45,blotc=d,drop=.5),**k));f=p['fl'];g=p['glow']
    # 背中の手の輪
    o=T(-3,20);n=11
    for ring,(L,s,sh) in enumerate(((31,1.15,.55),(24,1,.8))):
        for i in range(n):
            an=-90+(i-(n-1)/2)*(27 if ring==0 else 25)*p['fan']+(ring*12)+math.sin(p['spin']+i*.9)*4;l=L*(.45+.55*p['fan']) ;e=X(o,an+10*math.sin(p['spin']+i),l*.55);h=X(o,an,l)
            if an>78 or an<-258: continue
            A.put(SKIN,[[P(o,2.6),P(e,2.1),P(h,1.4)]],rad=1.6,shade=sh*.85,blot=.45,blotc=ROT,drop=.4);A.put(GOLD,[[P(X(o,an,l*.86),1.9)]*2],rad=1.1,shade=sh);handp(A,h,an,s,sh,open_=.2+.5*(ring==0)*max(0,g-.8))
            if g>.9 and ring==0: A.tint(LIGHT,.5*(g-.6),[[P(X(h,an,4),2.4)]*2],blur=1)
    # 衣：下はちぎれて、中は空っぽ
    hem=[];m=9
    for i in range(m): u=-13+i*3.2;hem.append(add(T(u-f*(1+(i%2)*.6),-28-(i%2)*7-(abs(i-4)<2)*2+p['drop']*.3),(0,0)))
    R_(polys=[[T(-8,24),T(-10,4)]+hem+[T(12,2),T(9,24)]]);A.tint(ROBED,.8,[[P(T(-4,2),.6),P(T(-6-f,-24),.8)],[P(T(1,0),.6),P(T(0-f,-28),.8)],[P(T(6,2),.6),P(T(8-f,-24),.7)]],blur=.5)
    A.tint(BLK,.75,[[P(add(q,(0,-.5)),2)]*2 for q in hem],blur=1.6)
    R_([[P(T(0,4),8.6),P(T(0,16),8.4),P(T(0,24),6.6)]])
    # 赤い肩かけ（金のふち）
    R_(polys=[[T(-10,27),T(10,27),T(12.6,18),T(6,12),T(0,9),T(-6,12),T(-12.6,18)]],c=RED,d=REDD,sh=1.1);A.put(GOLD,[[P(T(-12.6,17.6),.8),P(T(-6,11.6),.8),P(T(0,8.6),.8),P(T(6,11.6),.8),P(T(12.6,17.6),.8)]],rad=.8)
    R_(polys=[[T(1,12),T(6,12),add(T(8,-14),(-f*.5,0)),add(T(3,-17),(-f*.5,0))]],c=RED,d=REDD);A.put(GOLD,[[P(T(4,4),.7),P(T(4,-4),.7)],[P(T(2.4,1.4),.7),P(T(5.8,1.2),.7)]],rad=.7)
    # 頭：ベール、ぬい目、いばらの金の輪
    q=math.radians(p['hd']);c=T(2,33);R=lambda x,y:(c[0]+x*math.cos(q)-y*math.sin(q),c[1]+x*math.sin(q)+y*math.cos(q))
    A.put(SKIN,[[P(T(0,25),3.6),P(R(-1,4),3)]],rad=2.4,shade=.6)
    A.put(VEIL,[[P(R(-.6,-1.6),6.8),P(R(1,1.6),6)]],[[R(-7,-1),R(7.4,-1),R(8,8),add(R(6,15),(-f*.4,0)),add(R(3,11),(-f*.4,0)),add(R(0,17),(-f*.6,0)),add(R(-4,12),(-f*.7,0)),add(R(-8,17),(-f,0)),R(-8.6,6)]],rad=4,lines=.22,ang=86+p['hd'],blot=.3,blotc=ROBED,drop=.5)
    A.tint(BLK,.4,[[P(R(1.6,0),1.8)]*2,[P(R(5.4,.2),1.5)]*2,[P(R(3.4,5.4),1.7)]*2],blur=.9);A.tint(RED,.75,[[P(R(1.6,1),.7),P(R(1.4,6),.35)],[P(R(5.6,1),.6),P(R(5.6,7),.3)]],blur=.3)
    for k in range(5): z=R(.6+k*1.5,5.4+(k%2)*.3);A.tint(BLK,.95,[[P(add(z,(0,-1.4)),.35),P(add(z,(0,1.4)),.35)]],blur=.08)
    A.put(GOLD,[[P(R(-7.4,-4),1.1),P(R(0,-5.6),1.3),P(R(7.4,-4.2),1.1)]],rad=1);[A.put(GOLD,[[P(R(x,-5),.9),P(R(x*1.25,-10-(x==0)*3),.3)]],rad=.8) for x in(-6,-3,0,3,6)]
    # 前の2本の手（合わせていのる／かかげる）
    for s,an,el,sh in((T(7,21),p['ha'],p['he'],.7),(T(-5,21),p['na'],p['ne'],1)):
        e=X(s,an,12);b=an-el;h=X(e,b,12);R_([[P(s,4.6),P(e,4)],[P(e,4),P(X(e,b,8),5.4)]],sh=sh,ang=an);A.put(GOLD,[[P(X(X(e,b,8.6),b+90,5),.9),P(X(X(e,b,8.6),b-90,5),.9)]],rad=.8,shade=sh);A.put(SKIN,[[P(X(e,b,8),2),P(h,1.8)]],rad=1.4,shade=sh);handp(A,h,b,1.15,sh,open_=max(0,g-.8))
    im=A.finish(lift=.46)
    if g>.3:
        n_=16
        for i in range(n_):
            an=i/n_*360+p['spin']*20;q_=X(c,an,13);px(im,q_,(255,226,140) if i%2 else (210,160,70))
        if g>.9:
            for i in range(30): an=i*12+p['spin']*30;px(im,X(o,an,41+(i%3)*2),((255,240,190),(255,206,110),(220,160,70))[i%3])
    return Image.fromarray(im,'RGBA')
idle=[Q(y=[0,1,2,1][i],spin=i*1.57,fl=[0,1,1.4,.6][i],hd=8+[0,1,2,1][i]) for i in range(4)]
walk=[Q(y=[0,1,2,1][i],spin=i*1.57,lean=12,fl=4+[0,1,2,1][i],hd=4) for i in range(4)]
pray=[Q(lean=0,y=-3+[0,1,2,1][i],hd=16,spin=i*1.57,glow=1.3+.2*(i%2),fan=1.12,fl=1) for i in range(4)]
j0=Q(lean=-6,ha=-70,he=20,na=-80,ne=20,hd=-16,glow=1.2,fan=1.15,y=-3);j1=Q(lean=12,ha=20,he=-30,na=26,ne=-30,hd=10,glow=1.7,fan=1.2,y=0,fl=3)
judge=[Q(lean=0,ha=0,he=50,na=0,ne=50,glow=.8),j0,dict(j0,spin=1,glow=1.5),dict(j0,spin=2,glow=1.7),j1,dict(j1,spin=1),dict(j1,spin=2)]
k0=Q(lean=-10,ha=60,he=140,na=70,ne=140,x=-4,glow=1,fan=.75,hd=0);k1=Q(lean=20,ha=-4,he=0,na=4,ne=0,x=7,glow=1.8,fan=1.2,fl=5,hd=6);push=[k0,k0,dict(k0,x=-5),k1,dict(k1,spin=1),Q(lean=10,ha=30,he=40,na=34,ne=40,x=3)]
broke=[Q(lean=26+i*3,y=16+i,ha=100,he=30,na=110,ne=20,hd=30+i*4,glow=0,fan=.5,spin=i*2,fl=-1,drop=16) for i in range(2)]
hurt=[Q(lean=-14,ha=20,he=40,na=10,ne=30,hd=-16,x=-4,glow=.2,fan=.85,fl=-3)]
death=[hurt[0],Q(lean=14,y=14,ha=60,he=20,na=70,ne=20,hd=20,glow=0,fan=.6,drop=14),Q(lean=44,y=24,ha=50,he=10,na=60,ne=10,hd=40,glow=0,fan=.4,drop=40,x=4),Q(lean=74,y=33,ha=30,he=6,na=40,ne=6,hd=70,glow=0,fan=.25,x=-6),Q(lean=80,y=35,ha=26,he=4,na=36,ne=4,hd=78,glow=0,fan=.15,x=-8)]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),pray=(5,1,pray),judge=(9,0,judge),push=(10,0,push),broke=(4,1,broke),hurt=(8,0,[hurt[0],hurt[0]]),death=(6,0,death))
def bighand():     # 落ちてくる光の手（てのひらが下）
    A=Parts(64,92)
    A.put(WAX,[[P((32,0),9),P((32,26),9.6),P((32,40),11)]],rad=8,drop=.3,blot=.2,blotc=GOLD);A.put(GOLD,[[P((21,16),3),P((32,18),3.2),P((43,16),3)],[P((22,24),1.4),P((42,24),1.4)]],rad=2.2)
    A.put(WAX,[[P((25,46),9),P((32,49),9.6),P((40,46),9)]],rad=8,blot=.2,blotc=GOLD)
    for i,(x,x2,l) in enumerate(((20,15,30),(28,26,36),(36,38,36),(44,49,30))): A.put(WAX,[[P((x,52),4.4),P(((x+x2)/2,52+l*.55),3.9),P((x2,52+l),2.8)]],rad=3.2,blot=.2,blotc=GOLD,drop=.5);A.tint((150,110,70),.6,[[P(((x+x2)/2-2.6,52+l*.5),.4),P(((x+x2)/2+2.6,52+l*.5),.4)]],blur=.3)
    A.put(WAX,[[P((48,42),4.6),P((56,52),3.8),P((59,64),2.6)]],rad=3,blot=.2,blotc=GOLD)
    A.put(BLK,polys=[[(26,45),(32,41),(39,45),(32,49)]],rad=1);A.put(LIGHT,[[P((32,45),2)]*2],rad=1.2,drop=0);A.tint(RED,.8,[[P((27,48),.8),P((26,56),.4)],[P((36,48),.8),P((37,58),.4)]],blur=.3)
    return Image.fromarray(A.finish((1.02,.98,.86),.4),'RGBA')
def save():
    R=os.path.join(HERE,'..','..','..');sheet(R,'hundred_priest',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()});bighand().save(os.path.join(R,'assets','sprites','judging_hand.png'))
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],pray[1],j0,j1,k0,k1,broke[0],hurt[0],death[1],death[2],death[4]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        m=preview(bighand(),3);o.paste(m,(20,H*9),m);o.save(sys.argv[1])
    else: save()
