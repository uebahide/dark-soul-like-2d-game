"""誘い灯の魚人（fishman）。暗い水路にすむ魚人。頭からのびた灯りで人をさそい、体の半分もある あごで かみつく。
動きは scripts/enemies/fishman.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=170,104,92,76
SK=(74,92,98);SKD=(28,38,48);BEL=(150,150,128);FIN=(120,66,58);FIND=(56,26,36);TOOTH=(220,212,176);MOUTH=(96,24,36);BLK=(4,5,9);EYE=(206,214,190);SL=(130,170,170)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=19,lean=26,nfx=-7,nfy=0,ffx=10,ffy=0,ha=70,he=50,na=84,ne=50,hd=0,jaw=.25,lx=22,ly=-20,lit=1,tl=0,slide=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a))
    mid=lambda a_,b_,t,o=0:(a_[0]+(b_[0]-a_[0])*t+o,a_[1]+(b_[1]-a_[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    B=lambda t=(),polys=(),sh=1,**k:A.put(SK,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.6,blotc=SKD,grit=.3,drop=.45),**k))
    def web(o,an,l,n,sp,sh=1):
        pts=[X(o,an+(i-(n-1)/2)*sp,l*(1-.12*abs(i-(n-1)/2))) for i in range(n)];poly=[o]
        for i,q in enumerate(pts): poly.append(q);i<n-1 and poly.append(mid(o,mid(q,pts[i+1],.5),.72))
        A.put(FIN,polys=[poly],rad=1.4,shade=sh,blot=.4,blotc=FIND,drop=.3)
        for q in pts: A.put(SK,[[P(o,.9),P(q,.4)]],rad=.7,shade=sh*1.1,drop=.2)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.52 if far else 1;f=(hip[0]+fx,min(G-2.4,G-2.4-fy));o=(hip[0]+(2 if far else -2),hip[1]);k=bend(o,f,11.6,12,-1);B([[P(o,5),P(mid(o,k,.5),4.4),P(k,2.6)]],sh=sh);B([[P(k,2.7),P(mid(k,f,.35,-.8),2.9),P(f,1.6)]],sh=sh);web(add(f,(-1,.4)),6,10,3,16,sh);web(k,200,6,3,24,sh*.9)
    def arm(s,an,el,far):
        sh=.55 if far else 1;e=X(s,an,11);q=an-el;h=X(e,q,11);web(mid(s,e,.8),an+100,9,3,24,sh*.9);B([[P(s,3.6),P(mid(s,e,.5),3),P(e,2.1)]],sh=sh);B([[P(e,2.2),P(mid(e,h,.4),2.6),P(h,1.6)]],sh=sh);web(h,q,8.5,4,22,sh)
        for j in range(4): A.put(TOOTH,[[P(X(h,q+(j-1.5)*22,8),.7),P(X(h,q+(j-1.5)*22+10,11),.25)]],rad=.6,shade=sh,drop=.1)
    s1,s2=T(5,19),T(-3,20);t=p['tl']
    # しっぽと背びれ
    o=T(-6,2);q1=add(o,(-9,4+t));q2=add(q1,(-9,1+t*1.5));B([[P(T(-2,4),6),P(o,4.4),P(q1,2.6),P(q2,1.2)]],sh=.85);web(q2,176-t*4,12,5,20,.95)
    bk=[T(-6,2),T(-9,8),T(-10,15),T(-8,22),T(-3,28)];tip=[add(T(-13-(i%2)*2,3+i*7),(-3-abs(t)*.3,-1)) for i in range(5)];poly=[]
    for i in range(5): poly+= [tip[i]]+([mid(tip[i],tip[i+1],.5,2.4)] if i<4 else [])
    A.put(FIN,polys=[bk[::-1]+poly],rad=1.6,blot=.5,blotc=FIND,drop=.3)
    for i in range(5): A.put(SK,[[P(bk[i],1),P(tip[i],.35)]],rad=.7,shade=1.2,drop=.2)
    arm(s1,p['ha'],p['he'],True);leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    B([[P(T(-.6,0),7),P(T(.4,9),8.6),P(T(-.4,18),8.4),P(T(1,24),7)]],rad=7);A.put(BEL,[[P(T(5,2),3.4),P(T(6,10),4),P(T(5,18),3.6)]],rad=3,blot=.4,blotc=SK,drop=0,lines=.3,ang=p['lean'])
    for i in range(5): A.tint(SKD,.55,[[P(T(3,3+i*3.6),.4),P(T(9,2.4+i*3.6),.3)]],blur=.2)
    for i in range(12): z=T(-6+(i*5)%9,2+i*1.9);A.tint(SL,.5,[[P(z,.6),P(add(z,(1.4,.4)),.4)]],blur=.2)
    # 頭：大きなあご
    q=math.radians(p['hd']);o=add(T(3,25),(4,-1));R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q));j=p['jaw'];ja=math.radians(j*42);J=lambda x,y:R(-4+(x+4)*math.cos(ja)-(y-4)*math.sin(ja),4+(x+4)*math.sin(ja)+(y-4)*math.cos(ja))
    web(R(-6,1),190,11,4,22,.9)
    A.put(MOUTH,polys=[[R(-4,1),R(15,1),J(16,4),J(-3,7)]],rad=1.6,shade=.6,drop=0)
    B([[P(J(-4,5),5),P(J(4,7),4.4),P(J(12,6),3.2),P(J(17,3.4),2)]],rad=3.4,sh=.95);A.put(BEL,[[P(J(-2,8.4),1.6),P(J(8,8.8),1.4),P(J(14,6.4),.8)]],rad=1.4,drop=0,blot=.4,blotc=SK)
    B([[P(R(-5,-2),7.4),P(R(2,-3.4),6.8),P(R(10,-1.6),4.4),P(R(16,.4),2.2)]],rad=6)
    for i in range(8): x=2+i*2;l=4.4+(i%3)*1.6;A.put(TOOTH,polys=[[R(x-.9,2.2-i*.05),R(x+.9,2.2-i*.05),R(x+.6,2.2+l*(.75+.25*min(1,j*2)))]],rad=.7,drop=.15)
    for i in range(7): x=2.6+i*2.2;l=4+((i+1)%3)*1.6;A.put(TOOTH,polys=[[J(x-.9,4.6-i*.12),J(x+.9,4.6-i*.12),J(x+.2,4.6-l)]],rad=.7,drop=.15)
    A.put(EYE,[[P(R(4,-5.4),2.6)]*2],rad=2,drop=.4,blot=.2,blotc=SL);A.tint(BLK,.9,[[P(R(4.8,-5.2),1)]*2],blur=.12);A.tint(SKD,.7,[[P(R(1,-8),.8),P(R(5,-8.4),.7),P(R(7.4,-6),.5)]],blur=.25)
    A.tint(SKD,.8,[[P(R(14,-1.6),.5)]*2,[P(R(-5,1),.4),P(R(-4,5),.4)],[P(R(-7,1),.4),P(R(-6,5),.4)]],blur=.15)
    # 灯り
    r0=R(-1,-9);l_=(o[0]+p['lx'],o[1]+p['ly']);A.put(SK,[[P(r0,1.8),P(add(r0,(-1,-8)),1.2),P(((r0[0]+l_[0])/2,min(r0[1],l_[1])-7),.9),P(add(l_,(0,-3)),.7)]],rad=1,shade=1.2,drop=.2)
    g=p['lit'];A.put((236,236,170) if g else (92,104,90),[[P(l_,3)]*2],rad=2.4,drop=0);A.put(FIN,[[P(add(l_,(-1,-3)),1.2),P(add(l_,(1,-3)),1.2)],[P(add(l_,(0,2.6)),.8),P(add(l_,(-1.4,6)),.3)],[P(add(l_,(.6,2.6)),.8),P(add(l_,(1.8,5.4)),.3)]],rad=.8,drop=0)
    arm(s2,p['na'],p['ne'],False);B([[P(add(s2,(-.6,-.4)),4),P(add(s2,(.8,1)),3.6)]],rad=3)
    im=A.finish(lift=.46)
    if g:
        for dx in(-1,0,1):
            for dy in(-1,0,1): px(im,add(l_,(dx,dy)),(255,255,225) if not dx or not dy else (240,240,150))
        if g>1: [px(im,X(l_,i*45+22,5+(i%2)*2),(200,240,170)) for i in range(8)]
    im[(G+3)*HD:]=0;return Image.fromarray(im,'RGBA')
idle=[Q(h=19-[0,.5,1,.5][i],jaw=[.2,.3,.4,.3][i],lx=22+[0,1,0,-1][i],ly=-20+[0,1,2,1][i],tl=[0,1,0,-1][i]) for i in range(4)]
walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*9,nfy=max(0,math.sin(t))*5,ffx=1-math.cos(t)*9,ffy=max(0,-math.sin(t))*5,h=18.6+abs(math.sin(t))*2,lean=32+math.sin(t)*3,na=84+math.sin(t)*20,ha=70-math.sin(t)*20,tl=math.sin(t)*3,ly=-20+math.sin(t*2)*2,jaw=.25+.1*math.sin(t)))
lure=[Q(lean=14,h=18.4,hd=-6,jaw=.1,lx=30,ly=-12+[0,2,3,1][i],lit=2,na=100,ne=20,ha=96,he=20,tl=[1,2,1,0][i]) for i in range(4)]
b0=Q(lean=0,h=17,hd=-18,jaw=1.5,lx=12,ly=-26,na=30,ne=60,ha=20,he=60,x=-5,nfx=-11,ffx=9,tl=3);b1=Q(lean=54,h=16,hd=6,jaw=1.2,lx=6,ly=-24,na=10,ne=10,ha=0,he=10,x=10,nfx=-17,ffx=14,tl=-3);b2=Q(lean=58,h=15.4,hd=10,jaw=0,lx=20,ly=-20,na=20,ne=10,ha=10,he=10,x=12,nfx=-17,ffx=14,tl=-1)
chomp=[Q(lean=12,jaw=.7,hd=-8),b0,b0,dict(b0,x=-6),b1,b2,b2,Q(lean=34,jaw=.2,x=5)]
claw=[Q(lean=16,na=-60,ne=30,x=-2,jaw=.6)]+[Q(lean=12,na=-80,ne=30,x=-3-i,jaw=.6) for i in range(3)]+[Q(lean=36,na=30,ne=0,x=4,jaw=.5,nfx=-11,ffx=13),Q(lean=38,na=80,ne=10,x=5,nfx=-11,ffx=13),Q(lean=30,na=100,ha=-50,he=20,x=5),Q(lean=38,ha=40,he=0,na=110,x=8,nfx=-12,ffx=14),Q(lean=32,ha=80,x=6)]
slide=[Q(lean=10,h=13,na=-30,ha=-40,jaw=.6,nfx=-9,ffx=9),Q(lean=86,h=8,nfx=-17,nfy=3,ffx=-13,ffy=5,na=160,ne=-10,ha=170,he=-10,hd=-34,jaw=.7,lx=10,ly=-16,tl=-3,x=-8),Q(lean=87,h=8,nfx=-17,nfy=2,ffx=-14,ffy=6,na=168,ne=-10,ha=160,he=-10,hd=-34,jaw=.8,lx=8,ly=-15,tl=1,x=-8)]
stuck=[Q(lean=60,h=13,nfx=-15,ffx=8,na=100,ne=20,ha=90,he=20,hd=30+i*3,jaw=.15+.2*i,lit=0,lx=20+i*2,ly=2+i,tl=i) for i in range(2)]
hurt=[Q(lean=2,hd=-20,jaw=.9,na=20,ha=10,x=-4,tl=3,lx=8,ly=-24)]
death=[hurt[0],Q(lean=30,h=12,nfx=-11,ffx=9,jaw=.9,hd=10,na=60,lx=24,ly=-8),Q(lean=64,h=9,nfx=-15,ffx=0,jaw=.8,hd=20,na=70,lit=1,lx=24,ly=0,x=-3),Q(lean=84,h=8.4,nfx=-18,ffx=-14,jaw=.6,hd=8,na=60,ha=50,lit=0,lx=20,ly=4,x=-8),Q(lean=85,h=8,nfx=-18,ffx=-14,jaw=.45,hd=10,na=62,ha=50,lit=0,lx=20,ly=5,x=-8)]
ANIMS=dict(idle=(5,1,idle),walk=(10,1,walk),lure=(5,1,lure),chomp=(12,0,chomp),claw=(12,0,claw),slide=(10,0,[slide[0],slide[0],slide[0],slide[1],slide[2],slide[1],slide[2]]),stuck=(5,1,stuck),hurt=(8,0,[hurt[0],hurt[0]]),death=(6,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'lure_fishman',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],walk[3],lure[1],b0,b1,b2,claw[1],claw[2],claw[4],slide[0],slide[1],stuck[0],hurt[0],death[2],death[4]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
