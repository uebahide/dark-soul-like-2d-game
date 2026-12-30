"""海鳴りの剣聖（第2ワールド・沈んだ町のわき道の中ボス）。町が沈んだ夜から、ずっと剣をふりつづけている人。目は布でかくれ、ぬれた白い髪が腰までのびる。左腕のかわりに 海の生き物の足が さやを持つ。
動きは scripts/enemies/tide_saint.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from slim import *
W,H,G,CX=236,136,116,102;Z=1.22
BLK=(8,8,14);RB=(58,62,104);RBD=(22,22,46);HEM=(196,214,224);IN=(150,44,58);HR=(226,236,240);HRD=(128,150,170);SKN=(186,196,196);SKD=(98,112,126);CL=(206,192,160);ST=(226,240,248);STD=(110,140,176);TEN=(120,70,110);TED=(56,26,58);SUC=(222,176,186);SHE=(30,26,40);GLD=(214,170,84);BL=(120,220,255);TOE=(120,110,100)
def katana(A,h,an,sh=1,L=58):
    n=9;c=[X(X(h,an,3+(L-3)*t/n),an-90,-7*(t/n)**2+7*(t/n)) for t in range(n+1)];w=[1.35]*(n-1)+[1.1,.15]
    A.put(ST,polys=[[X(q,an-90,v) for q,v in zip(c,w)]+[X(q,an+90,v*.9) for q,v in list(zip(c,w))[::-1]]],rad=1,shade=1.2*sh,blot=.3,blotc=STD,drop=.25);A.tint((255,255,255),.95*sh,[[P(X(q,an-90,.5),.34) for q in c]],blur=.12);A.tint(BL,.5,[[P(X(q,an+90,.7),.3) for q in c]],blur=.2)
    A.put(GLD,[[P(X(X(h,an,2.6),an+90,2.2),.8),P(X(X(h,an,2.6),an-90,2.2),.8)]],rad=.8,shade=sh);A.put(SHE,[[P(X(h,an,1.6),1.1),P(X(h,an,-10),1)]],rad=.8,shade=sh*1.3,lines=.6,ang=an+45)
def sheath(A,h,an,full=0,sh=1):
    a=X(h,an,-14);c=X(h,an,16);e=X(h,an,44);A.put(SHE,[[P(a,1.7),P(X(c,an-90,1.8),1.8),P(e,1.2)]],rad=1.3,shade=1.35*sh,blot=.3,blotc=(70,60,90));A.put(GLD,[[P(a,1.9),P(X(a,an,2),1.9)],[P(e,1.4),P(X(e,an,-3),1.5)]],rad=.8,shade=sh);A.put(IN,[[P(X(a,an,7),2),P(X(a,an,8.6),2)]],rad=.8,shade=sh)
    if full: A.put(GLD,[[P(X(X(a,an,-1),an+90,2.4),.8),P(X(X(a,an,-1),an-90,2.4),.8)]],rad=.8);A.put(SHE,[[P(X(a,an,-2),1.2),P(X(a,an,-13),1.1)]],rad=.8,shade=1.4,lines=.6,ang=an+45)
def fig(p):
    b=Body(p,W,H,G,CX,Z);A,T,R=b.A,b.T,b.R;f=p['fl'];z=p['k'];sw=p.get('sw',1);sa=p.get('sa',205);hx=p.get('hx',f)
    # 長い髪（うしろ）
    for i in range(5):
        o=R(-3.4+i*.4,-2+i*.7);a0=100+min(64,hx*8)+i*-6;l=(30-i*2.4)*Z;m=X(o,a0+6,l*.5);A.put(HR,[[P(o,2),P(add(m,(math.sin(i*2+f)*1.4,0)),1.9),P(add(X(o,a0-6,l*.8),(math.sin(i*1.7+f)*2.4,0)),1.2),P(add(X(o,a0-12,l),(math.sin(i+f)*3,0)),.25)]],rad=1.3,shade=.62+.08*i,lines=.7,ang=a0,blot=.35,blotc=HRD)
    # 着物のすそ：奥
    for i,(u,l) in enumerate(((-5,19),(-1.6,20.5),(2.4,18))): o=T(u,3);an=98+min(58,f*7)+i*-9;l*=Z;q=X(o,an,l);A.put(RB,polys=[[add(o,(-4,0)),X(X(o,an,l*.55),an+90,5),X(q,an+90,4.6),X(X(o,an,l*.92),an+90,1.6),q,X(X(o,an,l*.88),an-90,2),X(q,an-90,4.6),X(X(o,an,l*.55),an-90,4.6),add(o,(4,0))]],rad=2.4,shade=.55+.08*i,lines=.35,ang=an,blot=.6,blotc=RBD)
    b.leg(1,SKN,SKD,TOE);b.leg(0,SKN,SKD,TOE)
    # 触手の腕とさや（奥）
    s=b.sf;h=b.hf;m=mid(s,h,.5,0);m=add(m,(2,5));A.put(TEN,[[P(s,2.9),P(m,2.4),P(h,1.9),P(add(h,(3,-2)),1.5),P(add(h,(1.4,-4)),1),P(add(h,(-1.6,-3)),.5)]],rad=1.8,shade=.8,blot=.7,blotc=TED);
    for t in(.25,.45,.65,.85): A.put(SUC,[[P(add(mid(s,h,t),(1.2+math.sin(t*3)*1.6,3.6*math.sin(t*3.1))),.75)]*2],rad=.5,shade=.8,drop=0)
    sheath(A,h,sa,0 if sw else 1,.8)
    # 胴：着物、はだけた肩
    A.put(RB,[[P(T(0,1),4),P(T(.2,8),3.5),P(T(.4,15),5),P(T(.6,20),3.8)]],rad=3.6,blot=.6,blotc=RBD,grit=.12,lines=.3,ang=78)
    A.put(SKN,polys=[[T(1,21),T(4.6,19.5),T(4.6,13),T(2,9)]],rad=1.4,blot=.6,blotc=SKD);
    for v in(12.4,14.6,16.8): A.tint(SKD,.9,[[P(T(2.2,v),.4),P(T(4.6,v+.5),.35)]],blur=.12)
    A.put(HEM,[[P(T(-.4,21.5),.9),P(T(2.2,14),.9),P(T(1.4,7),.8)]],rad=.8);A.put(IN,polys=[[T(-4.4,2.4),T(4.4,2.4),T(4,6.4),T(-3.8,6.4)]],rad=1.4,lines=.5,ang=0,blot=.4,blotc=(80,16,34));A.put(IN,[[P(T(-3.6,4),1.3),P(add(T(-6,-3),(-f*1.2,0)),1.2),P(add(T(-7,-10),(-f*2.4,-f*.6)),.4)]],rad=.9,shade=.9)
    # すそ：手前。波のもよう
    for i,(u,l) in enumerate(((-4.6,21.5),(-1,23),(2.6,20))):
        o=T(u,3);an=96+min(60,f*7.4)+i*-10;l*=Z;q=X(o,an,l);A.put(RB,polys=[[add(o,(-3.4,0)),X(X(o,an,l*.55),an+90,4.6+z),X(q,an+90,4.2),X(X(o,an,l*.9),an+90,1.4),q,X(X(o,an,l*.87),an-90,1.8),X(q,an-90,4.2),X(X(o,an,l*.55),an-90,4.2),add(o,(3.4,0))]],rad=2.4,shade=.88+.08*i,lines=.4,ang=an,blot=.55,blotc=RBD)
        w_=[X(X(o,an,l*(.8+.05*(j%2))),an+90,4-j*1.6) for j in range(6)];A.tint(HEM,.95,[[P(q_,.45) for q_ in w_]],blur=.15);w_=[X(X(o,an,l*(.7+.04*(j%2))),an+90,3.6-j*1.4) for j in range(6)];A.tint(BL,.45,[[P(q_,.3) for q_ in w_]],blur=.2)
    # 頭
    A.put(SKN,[[P(T(1,20.4),1.9),P(R(-.4,2),2.1)]],rad=1.4,shade=.8);A.put(HR,[[P(R(-1.6,-1.8),4.3),P(R(.6,-2.4),3.6)]],rad=2.6,lines=.6,ang=130,blot=.3,blotc=HRD)
    A.put(SKN,[[P(R(1.4,-1),3),P(R(2.2,1.6),2.3),P(R(2.4,3.6),1.3)]],rad=2,blot=.45,blotc=SKD,shade=1.05);A.put(SKN,[[P(R(4,-.2),.9),P(R(5,1),.6)]],rad=.6)
    A.put(CL,polys=[[R(-3.4,-2.6),R(4.6,-2),R(4.8,.2),R(-3.2,.2)]],rad=1,lines=.6,ang=8+p['hd'],blot=.4,blotc=(130,100,70));A.put(CL,[[P(R(-3.4,-1.2),.9),P(add(R(-8,.4),(-f*.8,0)),.9),P(add(R(-12,2.6),(-f*1.8,0)),.3)]],rad=.7,shade=.9)
    e=p.get('eye',.5);A.tint(BL,min(1,e),[[P(R(3.2,-.9),.8)]*2],blur=.45);A.tint((120,20,30),.7,[[P(R(2.8,.2),.3),P(R(2.6,3.4),.2)]],blur=.15);A.tint(BLK,.9,[[P(R(3,2.7),.3),P(R(4.4,2.6),.25)]],blur=.08)
    for o_,m_,e_x,r_ in(((-1.6,-5),(-4,-1),(-5,9),1.5),((-.6,-5.4),(-2.4,-1.4),(-2.6,8),1.3),((1,-5.6),(4,-4.2),(6.4,5.4),.8)): i=0;o=R(*o_);A.put(HR,[[P(o,r_),P(R(*m_),r_*.8),P(add(R(*e_x),(-hx*.6,0)),.3)]],rad=.9,shade=1.02+.03*i,lines=.6,ang=100,blot=.25,blotc=HRD,drop=.35)
    # 手前の腕：そで と 剣
    s,e_,h=b.sn,b.en,b.hn;A.put(SKN,[[P(e_,1.9),P(mid(e_,h,.4),2.1),P(h,1.4)]],rad=1.6,blot=.6,blotc=SKD)
    if sw: katana(A,h,p['wa'])
    A.put(SKN,[[P(h,1.9),P(X(h,20,1.8),1.6)]],rad=1.1,shade=1.06)
    g=mid(e_,h,.25);d=(-f*1.1,0);A.put(RB,polys=[[add(s,(-3.4,-2.4)),add(s,(3.6,-1.6)),add(g,(2.6,-1.4)),add(g,(2.4,3)),add(add(mid(s,e_,.8),d),(-2,13+z*2)),add(add(mid(s,e_,.3),d),(-4,9))]],rad=2.4,blot=.55,blotc=RBD,lines=.35,ang=80,shade=1.08)
    q1,q2=add(g,(2.4,2)),add(add(mid(s,e_,.8),d),(-2,12+z*2));A.tint(HEM,.9,[[P(q1,.5),P(q2,.5)]],blur=.15)
    if p['spin']:
        q=p['spin'];o=T(2,13);smear(A,(208,240,255) if p.get('hot',0)==0 else (255,170,160),o,p.get('r1',58),66,p.get('a0',-abs(q)*.95),p.get('a1',abs(q)*.4))
    return Image.fromarray(A.finish((.98,1.,1.05),lift=.4),'RGBA')
I=dict(na=(13,6),fa=(9,12),wa=36,sa=150)
idle=[Q(h=22+[0,.4,.8,.4][i],lean=6,nfx=-7,ffx=8,fl=1.4+[0,.5,0,-.5][i],hd=6,**I) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(h=21+abs(math.sin(t))*.8,lean=14,nfx=1+math.cos(t)*10,nfy=max(0,math.sin(t))*3,ffx=1-math.cos(t)*10,ffy=max(0,-math.sin(t))*3,fl=3+math.sin(t),hd=2,**dict(I,na=(-4,5),wa=152,sa=158)))
k0=Q(h=15,lean=34,nfx=-15,ffx=13,na=(3,7),fa=(1,7),sw=0,sa=168,hd=-6,fl=1,eye=1);k1=dict(k0,h=14,lean=40,eye=1.4,na=(1.6,7));ready=[k0,k1,dict(k1,fl=1.5)]
c0=Q(h=14,lean=48,nfx=-24,ffx=19,na=(20,16),fa=(-3,8),wa=-6,sa=168,fl=8,hx=8.6,eye=1.4,x=4,spin=110,hd=2);cut=[c0,dict(c0,spin=0),dict(c0,spin=0,fl=5),Q(h=17,lean=24,nfx=-16,ffx=14,na=(18,6),fa=(0,10),wa=40,sa=165,fl=2)]
u0=Q(h=19,lean=-6,na=(-7,27),fa=(9,13),wa=-140,sa=150,nfx=-10,ffx=11,fl=.6,hd=6);u1=Q(h=16,lean=30,na=(17,5),fa=(2,12),wa=42,sa=165,nfx=-17,ffx=15,x=4,fl=5,spin=120,hd=0);v0=Q(h=16,lean=16,na=(-8,4),fa=(8,14),wa=165,sa=150,nfx=-12,ffx=13,x=5,fl=2);v1=Q(h=18,lean=4,na=(12,27),fa=(4,12),wa=-62,sa=160,nfx=-12,ffx=15,x=8,fl=3,spin=-120)
w0=Q(h=20,lean=-14,na=(2,33),fa=(9,14),wa=-112,sa=150,nfx=-9,ffx=12,x=8,fl=-1,hd=10,eye=1.2);w1=Q(h=13,lean=46,na=(19,2),fa=(0,11),wa=28,sa=165,nfx=-22,ffx=19,x=12,fl=7,spin=130,hot=1,eye=1.2);combo=[u0,u0,u1,dict(u1,spin=0),v0,v1,dict(v1,spin=0),w0,w0,w1,dict(w1,spin=0),dict(w1,spin=0,fl=4),Q(h=18,x=8,lean=16,fl=2,**I)]
g0=Q(h=18,lean=-4,na=(12,20),fa=(6,12),wa=-96,sa=150,nfx=-12,ffx=12,fl=1,hd=8,eye=1.2);parry=[g0,dict(g0,h=17.6,fl=1.5)]
wv0=dict(v0,x=0,eye=1.2);wv1=dict(v1,x=2,spin=-130);wave=[wv0,wv0,wv1,dict(wv1,spin=0),dict(u1,x=3,spin=0),dict(u1,x=3)]
j0=Q(h=12,lean=30,na=(2,4),fa=(4,8),wa=150,sa=170,nfx=-12,ffx=11,fl=1);j1=Q(h=23,lean=-6,na=(1,33),fa=(6,16),wa=-105,sa=150,nfx=-3,nfy=8,ffx=9,ffy=7,fl=-3,hx=-3);j2=Q(h=22,lean=32,na=(18,8),fa=(2,14),wa=82,sa=170,nfx=-10,nfy=9,ffx=6,ffy=8,fl=8,hx=9,eye=1.4);j3=Q(h=11,lean=34,na=(16,3),fa=(0,12),wa=74,sa=165,nfx=-18,ffx=17,fl=3,x=2);leap=[j0,j1,j2,j3,dict(j3,h=12)]
kn=Q(h=9,lean=26,na=(14,10),fa=(4,8),wa=88,sa=160,nfx=-15,ffx=10,hd=30,fl=.6,eye=.1);kneel=[kn,dict(kn,lean=28,h=8.8,hd=33)]
rr=Q(h=22,lean=-20,na=(11,18),fa=(12,24),wa=-30,sa=120,nfx=-11,ffx=13,hd=-24,fl=-3,hx=-4,k=1,eye=1.6);roar=[Q(h=18,lean=20,hd=20,**I),rr,dict(rr,fl=-4),rr,dict(rr,fl=-4)]
hurt=[Q(h=20,lean=-16,hd=-20,na=(12,16),fa=(12,18),wa=-10,sa=140,nfx=-7,ffx=12,fl=-3,hx=-4),Q(h=20,lean=-2,hd=-6,**I)]
death=[hurt[0],dict(kn,hd=36),dict(kn,h=8,lean=40,hd=48),Q(h=5,lean=74,hd=60,na=(16,8),fa=(8,14),wa=6,sa=176,nfx=-19,ffx=-8,fl=3,eye=0),Q(h=4,lean=86,hd=72,na=(15,8),fa=(8,14),wa=4,sa=178,nfx=-20,ffx=-12,fl=9,hx=9,x=-6,eye=0)]
ANIMS=dict(idle=(5,1,idle),walk=(9,1,walk),ready=(8,0,ready),cut=(12,0,cut),combo=(12,0,combo),parry=(6,1,parry),wave=(10,0,wave),leap=(8,0,leap),kneel=(4,1,kneel),roar=(8,0,roar),hurt=(9,0,hurt),death=(6,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'tide_saint',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        L=[idle[0],walk[1],k1,c0,u0,u1,v0,v1,w0,w1,parry[0],j1,j2,j3,kneel[0],rr,hurt[0],death[4]]
        o=Image.new('RGB',(W*4*2,H*5*2),(38,40,52))
        import multiprocessing as mp
        with mp.Pool() as pool:
            for i,m in enumerate(pool.map(fig,L)): m=preview(m,2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
