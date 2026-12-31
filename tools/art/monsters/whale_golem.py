"""くじら骨のゴーレム（w2_golem）。深海にしずんだ くじらの骨に、骨を食べる赤い虫がすみついて歩かせている。頭はなく、右うでの先が くじらの頭の骨。
あばらの中の赤い虫のかたまりが弱点。頭の骨をのばして かみつく（cast → stuck）。動きは scripts/enemies/whale_golem.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=360,204,192,150
BO=(206,198,172);BOD=(104,88,84);BOL=(240,232,206);WO=(214,44,56);WOD=(84,10,36);WOL=(255,130,110);COR=(196,92,84);CORD=(92,30,52);TEAL=(66,130,130);TED=(20,44,62);BLK=(6,7,13);EYE=(255,214,90);CH=(92,86,84);CHD=(46,34,38);MOSS=(62,96,84)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=44,lean=6,t=0.,s=(70,30),sa=20,j=.15,n=(-46,14),lf=(-16,0),rf=(20,0),ex=.5,dead=0.,fall=0.)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def coral(A,o,an,s,n=3,sh=1):
    for z in range(n):
        a=an+(z-(n-1)/2)*30;m=X(o,a,8*s);A.put(COR,[[P(o,2.6*s),P(m,2*s),P(X(m,a+14,7*s),1.2*s)],[P(m,1.7*s),P(X(m,a-32,5*s),1.1*s)]],rad=1.6,shade=sh,blot=.5,blotc=CORD,grit=.2,drop=.4)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    B=lambda tt=(),polys=(),sh=1,**k:A.put(BO,tt,polys,shade=sh,**dict(dict(rad=5,blot=.5,blotc=BOD,grit=.24,drop=.6),**k))
    def worm(o,an,l,i,r=1.5,sh=1):   # 赤い羽のある虫
        an+=16*math.sin(t+i*1.7);m=X(o,an,l*.55);e=X(m,an+14*math.sin(t*1.3+i),l*.45);A.put(WO,[[P(o,r),P(m,r*.9),P(e,r*.7)]],rad=1.1,shade=sh,blot=.4,blotc=WOD,drop=.35)
        for z in(-52,-26,0,26,52): A.put(WOL if z%4 else WO,[[P(e,.7),P(X(e,an+z,4.6),.45)]],rad=.6,shade=sh*1.1,drop=.15)
    def leg(o,f,s,far):
        sh=.62 if far else .95;fo=(CX+p['x']+f[0],G-7-f[1]);k=ik(o,add(fo,(0,-4)),21,20,s)
        for q0,q1 in((o,k),(k,add(fo,(0,-5)))):
            for z in range(3): q=mid(q0,q1,(z+.4)/3);an=math.degrees(math.atan2(q1[1]-q0[1],q1[0]-q0[0]));B([[P(X(q,an+90,-6),4),P(q,6.4),P(X(q,an+90,6),4)]],sh=sh,rad=3.4)
        B([[P(add(fo,(-10,1)),5.4),P(add(fo,(2,0)),7),P(add(fo,(12,2)),4.4)]],sh=sh);[B([[P(add(fo,(8+z*3,4)),2.4),P(add(fo,(14+z*3,5)),1.4)]],sh=sh,rad=1.4) for z in range(2)]
        A.tint(MOSS,.5,[[P(add(fo,(0,-4)),4)]*2],blur=2)
    # 奥のうで：ひれの骨の手。くさりがまきつく
    s=T(-16,52);h=(CX+p['x']+p['n'][0],G-8-p['n'][1]);k=ik(s,h,30,30,1);B([[P(s,8),P(mid(s,k,.5),5),P(k,7)]],sh=.66);B([[P(k,7),P(mid(k,h,.5),5),P(h,6)]],sh=.7)
    for z in range(4): e=X(h,60+z*26-p['lean'],17-abs(z-1.5)*2);B([[P(h,3.4),P(mid(h,e,.5),2),P(mid(h,e,.55),2.6),P(e,1.2)]],sh=.72,rad=1.8)
    for z in range(5): q=mid(s,k,.15+z*.18);A.put(CH,[[P(add(q,(-6,-2)),1.8),P(add(q,(6,3)),1.8)]],rad=1.2,shade=.75,blot=.4,blotc=CHD,drop=.4)
    leg(T(8,2),p['rf'],-1,True)
    # せなかがわのあばら
    for i in range(5): v=60-i*10.5;B([[P(T(-4,v+4),2.6),P(T(-26,v+1),2.6),P(T(-30,v-9),2),P(T(-18,v-15),1.2)]],sh=.5,rad=1.8)
    # 中の赤い虫のかたまり
    c0=T(2,36);ex=p['ex'];A.put(WO,[[P(T(-4,18),10),P(T(0,36),17+ex*2),P(T(4,52),11)]],rad=10,shade=.85,blot=.7,blotc=WOD,drop=.4)
    if p['dead']<.7: A.tint((255,90,60),.35+.35*ex,[[P(c0,12)]*2],blur=6)
    for i in range(15): u=-15+i*7%31;v=14+i*11%46;worm(T(u*.8,v),-math.degrees(0)+(-90 if v>34 else 70)+u*3,10+4*ex+i%3*2,i,1.5,.9+.02*i)
    e=T(4,38);A.put((250,236,214),[[P(e,6+ex*1.6)]*2],rad=5,blot=.3,blotc=WO,drop=.4)
    if p['dead']<.6: A.put(EYE,[[P(add(e,(1.4,w*.6)),3.4)]*2],rad=2,shade=1.25,drop=0);A.put(BLK,[[P(add(e,(1.8,w*.6-1.8)),.9),P(add(e,(1.8,w*.6+1.8)),.9)]],rad=.6,drop=0)
    # 腰と せぼね
    B([[P(T(-17,2),8),P(T(0,-1),9),P(T(16,3),8)]]);A.put(BLK,[[P(T(-9,2),2.6)]*2,[P(T(10,2),2.4)]*2],rad=.8,drop=0)
    for i in range(7): v=6+i*10;q=T(-15+i*1.2,v);B([[P(X(q,p['lean'],-5),4),P(q,5),P(X(q,p['lean'],5),3)]],sh=.86,rad=2.8);B([[P(X(q,180+p['lean']+10,5),2.6),P(X(q,180+p['lean']+24,14),1)]],sh=.8,rad=1.6)
    leg(T(-9,2),p['lf'],-1,False)
    # 前のあばら（大きく弓なり）
    for i in range(6):
        v=64-i*9.6;o_=ex*4*(1 if i%2 else -.6);r=T(28-abs(i-2)*1.6,v-7+o_);B([[P(T(-12,v+5),3.2),P(T(9,v+6+o_*.5),3.2),P(r,2.8),P(T(20-i,v-18+o_),1.5)]],rad=2.2,drop=.7)
    B([[P(T(-22,68),9),P(T(0,72),10),P(T(20,67),9)]],rad=7);A.tint(MOSS,.55,[[P(T(-14,76),4),P(T(8,78),3)]],blur=2);coral(A,T(-18,74),-112,1.25,3);coral(A,T(2,79),-86,.9,3)
    for z in range(3): worm(T(12+z*5,75),-70+z*14,11,z+20,1.3)
    for z,(u,v) in enumerate(((-8,74),(-2,71),(16,70))): B([[P(T(u,v),2.6)]*2],rad=1.6,sh=1.1);A.put(BLK,[[P(T(u,v),1)]*2],rad=.4,drop=0)
    # 手前のうで → くじらの頭の骨
    s=T(18,60);h=(CX+p['x']+p['s'][0],G-10-p['s'][1]);L=math.hypot(h[0]-s[0],h[1]-s[1]);nv=8;sag=max(0,86-L)*.55
    pt=lambda u:(s[0]+(h[0]-s[0])*u,s[1]+(h[1]-s[1])*u+math.sin(u*3.14)*sag*(.6 if p['s'][1]<60 else -.5));cs=[pt(i/nv) for i in range(nv+1)]
    A.put(WO,[[P(q,3.4) for q in cs]],rad=2,blot=.6,blotc=WOD,drop=.6)
    for i in range(nv+1):
        q=cs[i];n=cs[min(nv,i+1)];q_=cs[max(0,i-1)];an=math.degrees(math.atan2(n[1]-q_[1],n[0]-q_[0]));r=7.4-i*.22;B([[P(X(q,an+90,-r),3),P(q,4.8),P(X(q,an+90,r),3)]],rad=3)
        if i%2: worm(X(q,an-90,r),an-90,7,i+30,1)
    B([[P(s,11),P(add(s,(5,5)),8)]],rad=7);sa=math.radians(p['sa']);j=p['j'];R=lambda x,y:(h[0]+x*math.cos(sa)-y*math.sin(sa),h[1]+x*math.sin(sa)+y*math.cos(sa));up=-15*j;dn=24*j
    B([[P(R(-4,6),6),P(R(16,10+dn*.4),4.4),P(R(40,10+dn),3.6),P(R(64,4+dn*1.2),2)]],sh=.8,rad=3)
    A.put(WOD,polys=[[R(2,0),R(48,-2+up),R(44,7+dn),R(4,7)]],rad=1,shade=.6,drop=.1)
    for z in range(3): worm(R(8+z*6,4+j*4),math.degrees(sa)-20+z*18,8+8*j,z+50,1.4)
    for z in range(6): q=R(18+z*8,8+dn*(.45+z*.12));B([[P(q,1.7),P(add(q,(R(0,-6)[0]-h[0],R(0,-6)[1]-h[1])),.4)]],sh=1,rad=1,drop=.3)
    B([[P(R(-8,-4),12),P(R(8,-8+up*.3),11),P(R(24,-7+up*.6),7.4),P(R(44,-5+up*.9),5.4),P(R(68,-1+up*1.1),2.6)]],rad=8);B([[P(R(2,-16),4),P(R(18,-13+up*.5),3)]],sh=1.1,rad=2.6)
    A.put(BLK,[[P(R(11,-4+up*.4),4.6),P(R(15,-3+up*.45),3.4)]],rad=1.4,drop=0);A.put(BLK,[[P(R(33,-10+up*.8),1.6),P(R(42,-9+up*.9),1)]],rad=.6,drop=0)
    if p['dead']<.6: A.put(EYE,[[P(R(12,-4+up*.4),1.5)]*2],rad=.8,shade=1.35,drop=0);A.tint(EYE,.4,[[P(R(12,-4+up*.4),4)]*2],blur=2)
    for z in range(6): q=R(20+z*8,-1+up*(.55+z*.1));e_=R(20+z*8-1.6,7+up*(.55+z*.1));B([[P(q,2),P(e_,.4)]],sh=1.12,rad=1.2,drop=.3)
    for pts in([R(-6,-12),R(0,-6),R(-2,0)],[R(26,-11+up*.6),R(30,-6+up*.6)],[R(50,-6+up),R(56,-2+up)]): A.tint(BOD,.9,[[P(q,.6) for q in pts]],blur=.2)
    A.tint(MOSS,.55,[[P(R(-8,-12),4)]*2,[P(R(28,-9+up*.6),2.4)]*2],blur=1.8);coral(A,R(-10,-13),math.degrees(sa)-110,.85,2)
    im=A.finish((1.,1.,1.03),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n
idle=[Q(t=c(i,4),h=44+math.sin(c(i,4)),s=(66,20+1.6*math.sin(c(i,4))),sa=14) for i in range(4)]
walk=[Q(t=c(i,6),h=44+2*abs(math.sin(c(i,6))),lf=(-4+16*math.cos(c(i,6)),max(0,9*math.sin(c(i,6)))),rf=(8-16*math.cos(c(i,6)),max(0,-9*math.sin(c(i,6)))),n=(-40-8*math.cos(c(i,6)),16),s=(66+5*math.cos(c(i,6)),18+3*math.sin(c(i,6))),sa=14,lean=8) for i in range(6)]
slam=[Q(s=(40,80),sa=-40,lean=-2,h=46),Q(s=(4,120),sa=-100,lean=-10,h=48,j=.4,ex=.8,t=1),Q(s=(0,122),sa=-106,lean=-12,h=48,j=.5,ex=.9,t=1.4),Q(s=(74,16),sa=16,lean=20,h=38,j=.12,x=6,t=2),Q(s=(76,12),sa=10,lean=22,h=37,j=.05,x=6,t=3),Q(s=(70,14),sa=16,lean=14,h=41,x=3)]
cast=[Q(s=(40,60),sa=-10,lean=-4,j=.3),Q(s=(12,72),sa=-6,lean=-12,j=.9,x=-4,ex=.9,t=1),Q(s=(8,74),sa=-4,lean=-14,j=1.1,x=-6,ex=1,t=1.5),Q(s=(100,42),sa=2,lean=18,j=1.1,x=6,ex=1,t=2),Q(s=(134,24),sa=2,lean=22,j=.7,x=8,ex=1,h=41,t=3)]
stuck=[Q(s=(136,4+[0,1,0,-1][i]),sa=20+[0,3,0,-3][i],lean=22+[0,-3,0,2][i],j=.04,x=[8,5,8,9][i],ex=1.3,h=41,t=c(i,4)*2,n=(-34,10)) for i in range(4)]
ribs=[Q(n=(-40,40),s=(56,34),lean=-4,ex=.7),Q(n=(-34,90),s=(50,40),sa=0,lean=-10,j=.6,ex=1.1,t=1,h=47),Q(n=(-34,94),s=(50,42),sa=-4,lean=-11,j=.7,ex=1.2,t=1.5,h=47),Q(n=(34,0),s=(76,18),sa=20,lean=24,j=.3,h=36,ex=.8,t=2),Q(n=(34,0),s=(76,16),sa=18,lean=24,h=36,ex=.7,t=3)]
hurt=[Q(lean=-12,s=(50,44),sa=-20,j=.6,ex=1,x=-5),Q(lean=-6,s=(58,32),sa=0,j=.3,x=-3)]
death=[Q(lean=-14,s=(40,70),sa=-50,j=1.,ex=1.4,n=(-60,40)),Q(lean=14,s=(70,10),sa=30,j=.8,h=32,ex=1.2,n=(-30,0),lf=(-22,0),rf=(28,0),t=1),Q(lean=34,s=(82,4),sa=24,j=.6,h=22,ex=.8,dead=.8,n=(-20,0),lf=(-30,0),rf=(34,0),t=2),Q(lean=62,s=(92,2),sa=16,j=.4,h=13,ex=.4,dead=1,n=(-10,0),lf=(-34,0),rf=(38,0),t=2),Q(lean=66,s=(93,1),sa=14,j=.3,h=12,ex=.3,dead=1,n=(-8,0),lf=(-34,0),rf=(38,0),t=2)]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),slam=(6,0,slam),cast=(7,0,cast),stuck=(8,1,stuck),ribs=(6,0,ribs),hurt=(8,0,hurt),death=(6,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'whale_golem',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()},cols=8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],slam[2],slam[4],cast[2],cast[3],cast[4],stuck[1],ribs[2],ribs[3],hurt[0],death[3]]
        o=Image.new('RGB',(W*4,H*3*2),(48,52,66));o=Image.new('RGB',(W*3*2,H*4*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
