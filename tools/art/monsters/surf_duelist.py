"""波乗りの双剣士（第2ワールドの細身で強い敵）。頭が おうむ貝になった、おぼれた剣士。2本の曲がった剣と、波のような長いコート。
動きは scripts/enemies/surf_duelist.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from slim import *
W,H,G,CX=164,104,90,74
BLK=(6,10,16);CO=(38,92,118);COD=(14,38,60);LIN=(214,190,122);SKN=(142,170,168);SKD=(66,98,110);SH=(232,218,190);SHB=(176,84,54);TEN=(196,126,128);TED=(120,62,84);ST=(204,226,232);STD=(90,124,146);BT=(62,54,64);GLD=(220,176,86);FOAM=(226,244,250);WAT=(70,170,206);EYE=(255,214,90)
def saber(A,h,an,sh=1,cv=1):
    p=[X(X(h,an,28*t),an-90,cv*(5.5*t*t-2.2*t)) for t in(0,.25,.5,.75,1)];w=[1.2,1.5,1.7,1.4,.2]
    A.put(ST,polys=[[X(q,an-90,v) for q,v in zip(p,w)]+[X(q,an+90,v) for q,v in list(zip(p,w))[::-1]]],rad=1,shade=1.12*sh,blot=.4,blotc=STD,drop=.3);A.tint((255,255,255),.8*sh,[[P(X(q,an-90,.6),.28) for q in p]],blur=.15)
    A.put(GLD,[[P(X(h,an,1),1.1),P(add(X(h,an,1.6),(0,0)),2)],[P(X(X(h,an,1.4),an+90,2.4),.7),P(X(X(h,an,-3),an+90,2.6),.6),P(X(h,an,-3.6),.8)]],rad=.8,shade=sh)
def fig(p):
    b=Body(p,W,H,G,CX);A,T,R=b.A,b.T,b.R;f=p['fl'];z=p['k']
    if z:     # 足もとの波
        gx=b.hip[0];A.put(WAT,polys=[[(gx-44,G),(gx-34,G-5-z*2),(gx-16,G-6-z*5),(gx+4,G-5-z*4),(gx+17,G-5-z*9),(gx+27,G-3-z*12),(gx+31,G-1-z*6),(gx+24,G-z*4),(gx+27,G+1)]],rad=4,shade=1,blot=.6,blotc=(26,92,140),lines=.5,ang=-12,grit=.1,drop=0)
        for i in range(9): u=-40+i*8;y=G-4-z*(2+i*.6);A.put(FOAM,[[P((gx+u,y),1.2+.5*(i%2)),P((gx+u+5,y-1),1)]],rad=.9,drop=0)
        A.put(FOAM,[[P((gx+17,G-6-z*9),1.6),P((gx+27,G-4-z*12),1.8),P((gx+32,G-1-z*7),1.4)]],rad=1,drop=0)
    # コートのすそ：奥
    for i,(u,l) in enumerate(((-4,20),(-1.4,22),(1.4,18))): o=T(u,3);an=100+min(62,f*8)+i*-7;q=X(o,an,l);A.put(CO,polys=[[add(o,(-3,0)),X(X(o,an,l*.5),an+90,3.6),X(q,an+90,3),q,X(X(o,an,l*.86),an-90,1.6),X(q,an-90,3.4),X(X(o,an,l*.5),an-90,3),add(o,(3,0))]],rad=2,shade=.6+.1*i,lines=.35,ang=an,blot=.6,blotc=COD)
    saber(A,b.hf,p['wb'],.75);b.arm(1,CO,COD,SKN,lambda e,h,s:A.put(LIN,[[P(mid(e,h,.86),1.7),P(mid(e,h,.7),1.8)]],rad=.8,shade=s,drop=0))
    kn=lambda k,q,s:A.put(GLD,[[P(add(k,(.6,-.6)),1.5),P(add(k,(.8,1)),1.1)]],rad=.9,shade=s,drop=.2)
    b.leg(1,(66,78,88),(30,38,50),BT,kn);b.leg(0,(82,96,106),(36,46,60),(84,72,82),kn)
    # 胴：ほそい腰、長いコート、金のボタン、わき腹の ふじつぼ
    A.put(CO,[[P(T(0,1),3.8),P(T(.4,8),3.2),P(T(.6,15),4.8),P(T(.8,20),3.8)]],rad=3.4,blot=.6,blotc=COD,grit=.12,lines=.2,ang=80)
    A.put((190,186,170),polys=[[T(1.4,20.5),T(4,19),T(4.4,12),T(2.6,6),T(1.2,12)]],rad=1,shade=.95,lines=.4,ang=80);A.put(COD,[[P(T(-3.4,4.6),1),P(T(3.8,5),1)]],rad=.8);A.put(GLD,[[P(T(2.8,5),1.3)]*2],rad=.7)
    for v in(9,12,15,18): A.put(GLD,[[P(T(.6,v),.5)]*2],rad=.4,drop=0)
    for i,(u,l) in enumerate(((-4.4,24),(-2,27),(.6,23))): o=T(u,4);an=98+min(66,f*8.6)+i*-8;q=X(o,an,l);m=X(o,an,l*.55);A.put(CO,polys=[[add(o,(-2.6,0)),X(m,an+90,3.8+z*.6),X(q,an+90,2.6),q,X(X(o,an,l*.84),an-90,1.2),X(q,an-90,3),X(m,an-90,2.8),add(o,(2.6,0))]],rad=2.2,shade=.9+.08*i,lines=.4,ang=an,blot=.55,blotc=COD);A.tint(LIN,.85,[[P(X(q,an+90,2.2),.4),P(X(X(o,an,l*.84),an-90,1),.3),P(X(q,an-90,2.6),.4)]],blur=.2)
    # 肩：さんごの かざり
    A.put(CO,[[P(b.sn,3.1),P(add(b.sn,(2,1)),2.8)]],rad=2,shade=1.05,blot=.5,blotc=COD)
    A.put(COD,[[P(T(-2.8,20.4),2),P(T(3.4,20.4),2)]],rad=1.4,shade=1.2)
    # 頭：おうむ貝。口から 触手のひげ
    A.put(SKD,[[P(T(1,20),2),P(R(0,2),2.4)]],rad=1.4)
    for i in range(6):
        a0=70+i*13+p['hd']+min(50,f*4);o=R(3.6-i*.5,1.6+i*.2);l=9.5-abs(i-2)*1.1;m=X(o,a0-10,l*.5);A.put(TEN,[[P(o,1.3),P(add(m,(math.sin(i*2+f)*1,0)),1),P(add(X(o,a0+14,l),(math.sin(i*2+f)*1.6,0)),.35)]],rad=.8,shade=.8+.07*i,blot=.5,blotc=TED,drop=.3)
    c=R(-2.6,-3.4);A.put(SH,[[P(X(c,a_+p['hd'],r1),r2) for a_,r1,r2 in((40,6.6,3),(-10,6.2,3.6),(-60,5.8,4),(-115,5.2,3.9),(-170,4.4,3.4),(130,3.2,2.8),(80,1.6,2.2),(40,.6,1.4))]],rad=3,blot=.25,blotc=(196,170,130),shade=1.08,grit=.08)
    for a_ in(-150,-122,-96,-70,-46,-24): r=math.radians(p['hd']);a=a_+p['hd'];A.tint(SHB,.95,[[P(X(c,a,9.4),.9),P(X(c,a+9,6.4),.75),P(X(c,a+22,3.6),.3)]],blur=.18)
    A.tint((90,60,50),.8,[[P(X(c,p['hd']+t,1+t/90),.3) for t in range(0,300,40)]],blur=.15)
    A.put(SKN,[[P(R(3.2,-.4),2.6),P(R(3.6,1.6),2.2)]],rad=1.6,blot=.4,blotc=SKD);A.put(BLK,[[P(R(4.2,-.8),1.7)]*2],rad=.6,drop=0);A.tint(EYE,1,[[P(R(4.6,-.8),1)]*2],blur=.2);A.tint(BLK,1,[[P(R(4,-.8),.22),P(R(5.2,-.8),.22)]],blur=.05)
    b.arm(0,CO,COD,SKN,lambda e,h,s:A.put(LIN,[[P(mid(e,h,.86),1.8),P(mid(e,h,.68),1.9)]],rad=.8,shade=s,drop=0));saber(A,b.hn,p['wa'])
    if p['spin']:
        q=p['spin'];c_=(214,244,255);smear(A,c_,T(3,12),32,38,-abs(q)*.9,abs(q)*.35)
    return Image.fromarray(A.finish((.98,1.,1.03),lift=.4),'RGBA')
idle=[Q(h=21+[0,.4,.8,.4][i],lean=8,na=(15,10),fa=(-6,8),wa=-24,wb=150,nfx=-9,ffx=9,fl=1.6+[0,.5,0,-.5][i],hd=[0,1,2,1][i]) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(h=20+abs(math.sin(t)),lean=16,nfx=1+math.cos(t)*12,nfy=max(0,math.sin(t))*5,ffx=1-math.cos(t)*12,ffy=max(0,-math.sin(t))*5,na=(13,9),fa=(-8,8),wa=-10,wb=165,fl=3.4+math.sin(t)))
c1=Q(h=18,lean=-4,na=(-9,24),fa=(8,16),wa=-120,wb=-30,nfx=-9,ffx=11,fl=1);c2=Q(h=16,lean=30,na=(16,6),fa=(0,14),wa=40,wb=-70,nfx=-15,ffx=15,x=4,fl=5,spin=120);c3=Q(h=16,lean=24,na=(-4,8),fa=(18,14),wa=140,wb=-10,nfx=-12,ffx=17,x=7,fl=4,spin=-110);c4=Q(h=18,lean=-8,na=(2,30),fa=(6,30),wa=-110,wb=-80,nfx=-8,ffx=12,x=7,fl=0);c5=Q(h=13,lean=42,na=(17,4),fa=(18,8),wa=36,wb=14,nfx=-20,ffx=17,x=12,fl=6,spin=130)
combo=[c1,c1,c2,dict(c2,spin=0),c3,dict(c3,spin=0),c4,c4,c4,c5,dict(c5,spin=0),dict(c5,spin=0),Q(h=18,x=8,lean=18)]
g=Q(h=17,lean=-6,na=(12,20),fa=(14,14),wa=-75,wb=-112,nfx=-13,ffx=12,fl=1,hd=6);parry=[g,dict(g,h=16.6,fl=1.4)]
r1=Q(h=15,lean=36,na=(19,14),fa=(17,18),wa=-4,wb=6,nfx=-22,ffx=17,x=8,fl=7);riposte=[dict(c1,h=17),r1,r1,dict(r1,x=9),Q(h=18,lean=20,x=5)]
w=Q(h=14,lean=30,na=(16,12),fa=(-12,12),wa=-8,wb=172,nfx=-13,ffx=13,fl=7,k=1,hd=-2);surf=[dict(w,k=.35,h=13,fl=2),dict(w,k=.7,h=13.4,fl=4),w,dict(w,h=14.6,fl=7.8,k=1.12),dict(w,k=.4,h=16)]
j0=Q(h=13,lean=30,na=(2,6),fa=(4,8),wa=120,wb=140,nfx=-10,ffx=9,fl=1);j1=Q(h=21,lean=-10,na=(-6,30),fa=(-2,31),wa=-140,wb=-120,nfx=-2,nfy=9,ffx=10,ffy=7,fl=-3);j2=Q(h=20,lean=70,na=(18,12),fa=(18,16),wa=70,wb=50,nfx=-16,nfy=8,ffx=2,ffy=10,fl=9,spin=150);j3=Q(h=11,lean=40,na=(18,2),fa=(19,6),wa=50,wb=30,nfx=-16,ffx=16,fl=5,x=3)
leap=[j0,j1,j2,dict(j2,spin=0),j3,dict(j3,h=12)]
hurt=[Q(h=19,lean=-18,hd=-20,na=(12,16),fa=(12,22),wa=-20,wb=-60,nfx=-7,ffx=12,fl=-3),Q(h=19,lean=-2,hd=-8,na=(12,10),fa=(10,14))]
death=[hurt[0],Q(h=12,lean=20,hd=26,na=(9,0),fa=(12,2),wa=80,wb=70,nfx=-9,ffx=7,fl=0),Q(h=8,lean=54,hd=44,na=(14,6),fa=(12,10),wa=20,wb=10,nfx=-17,ffx=-4,fl=2),Q(h=4.6,lean=84,hd=70,na=(8,14),fa=(6,18),wa=4,wb=-4,nfx=-20,ffx=-12,fl=9,x=-8),Q(h=4.2,lean=86,hd=74,na=(8,14),fa=(6,18),wa=4,wb=-4,nfx=-20,ffx=-12,fl=9.4,x=-8)]
ANIMS=dict(idle=(5,1,idle),walk=(11,1,walk),combo=(13,0,combo),parry=(6,1,parry),riposte=(12,0,riposte),surf=(10,0,surf),leap=(10,0,leap),hurt=(9,0,hurt),death=(8,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'surf_duelist',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        L=[idle[0],walk[1],c1,c2,c3,c4,c5,parry[0],r1,surf[1],w,j1,j2,j3,death[1],death[4]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        import multiprocessing as mp
        with mp.Pool() as pool:
            for i,m in enumerate(pool.map(fig,L)): m=preview(m,3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
