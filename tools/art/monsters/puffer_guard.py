"""針ふぐの銛兵（w2_fishman）。人の歯がならんだ ふぐの兵。やせた手足に、ふくらむ体。おこると針の玉になる。
動きは scripts/enemies/puffer_guard.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=196,132,118,88
BK=(98,108,84);BKD=(42,52,46);BEL=(216,204,170);BELD=(146,112,104);SPOT=(34,38,40);SK=(136,142,104);SKD=(66,74,66);BONE=(214,204,174);BONED=(110,94,90);BLK=(7,8,12);EYE=(206,220,206);WHT=(255,252,236);GUM=(150,104,96);TOOTH=(238,228,196);COR=(150,66,74);CORD=(92,30,54);LEA=(82,58,50);LEAD=(30,22,26);FIN=(120,96,88);IRON=(110,116,120)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,y=0,lg=23,pf=.12,rot=0,nfx=-7,nfy=0,ffx=8,ffy=0,gx=12,gy=-8,sa=-20,sp=1,ox=-14,oy=2,eye=1.,mo=.2,limp=0,legs=1,cross=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(math.atan2(dy,dx))*L_,o[1]+math.sin(math.atan2(dy,dx))*L_)
def trident(A,g,an):
    b=lambda l,o=0:X(X(g,an,l),an+90,o);A.put(BONE,[[P(b(-26),1.2),P(b(-8),1.6),P(b(12),1.5),P(b(30),1.8)]],rad=1.1,blot=.5,blotc=BONED,lines=.3,ang=an,drop=.4)
    for l in(-20,-6,6,18): A.put(BONE,[[P(b(l,-1),1.7),P(b(l,1),1.7)]],rad=1,shade=1.05,blot=.4,blotc=BONED,drop=.2)
    A.put(LEA,[[P(b(26,-2),1.4),P(b(29,2),1.4)],[P(b(29,-2),1.4),P(b(26,2),1.4)]],rad=.9,drop=.3);A.put(COR,[[P(b(30,-7),1.6),P(b(30,7),1.6)]],rad=1.2,blot=.5,blotc=CORD,drop=.4)
    for o,l in((-7,46),(0,54),(7,46)): A.put(COR,polys=[[b(29,o-1.7),b(29,o+1.7),b(l-6,o*1.1+1.3),b(l,o*1.12),b(l-6,o*1.1-1.3)]],rad=1,shade=1.15,blot=.4,blotc=CORD,drop=.4);A.put(BONE,polys=[[b(l-7,o*1.1+3),b(l,o*1.12),b(l-7,o*1.1-3),b(l-5,o*1.1)]],rad=.8,shade=1.1,drop=.2)
def fig(p):
    A=Parts(W,H);pf=p['pf'];R=18.5+14*pf;by=p['lg']*(p['legs']>0)+R*.92+p['y'];c=(CX+p['x'],G-by);a=math.radians(p['rot']);T=lambda u,v:(c[0]+u*math.cos(a)+v*math.sin(a),c[1]-v*math.cos(a)+u*math.sin(a));sx=1+.1*(1-pf);sy=1.08-.08*pf
    S=lambda t=(),polys=(),sh=1,**k:A.put(SK,t,polys,shade=sh,**dict(dict(rad=1.6,blot=.65,blotc=SKD,grit=.16,drop=.5),**k))
    def leg(fx,fy,far):
        if not p['legs']:
            sh=.55 if far else 1;o=T(-4 if not far else 5,-R*.86);k=T(-8 if not far else 11,-R-7);f=T(-3 if not far else 15,-R-11)
        else: sh=.55 if far else 1;o=(c[0]+(4 if far else -4),c[1]+R*.78);f=(CX+p['x']+fx,min(G-2,G-2-fy-max(0,p['y'])));k,f=ik(o,f,13,13.5,-1)
        S([[P(o,3.2),P(k,2.3)],[P(k,2.4),P(f,1.6)]],sh=sh);A.put(LEA,[[P(mid(k,f,.3),2.6),P(mid(k,f,.8),2.2)]],rad=1.2,shade=sh,blot=.5,blotc=LEAD,lines=.5,ang=0,drop=.3)
        for d in(-1,3,7): S(polys=[[add(f,(-2,-1.6)),add(f,(d+1,-.4)),add(f,(d+2.6,1.8)),add(f,(d-1.4,1.6)),add(f,(-2.6,1.6))]],sh=sh*.95,rad=1,drop=.2)
    def arm(s,h,far):
        sh=.58 if far else 1;e,h=ik(s,h,11,12,1);S([[P(s,2.8),P(mid(s,e,.5),2.5),P(e,1.9)],[P(e,2),P(mid(e,h,.4),2.2),P(h,1.5)]],sh=sh);A.put(COR,[[P(mid(e,h,.15),2.9),P(mid(e,h,.75),2.3)]],rad=1.4,shade=sh,blot=.6,blotc=CORD,grit=.3,drop=.4)
        for z,s_ in((.25,-1),(.5,1),(.7,-1)): q=mid(e,h,z);A.put(COR,[[P(q,1.2),P(X(q,math.degrees(math.atan2(h[1]-e[1],h[0]-e[0]))+s_*70,5),.6)]],rad=.8,shade=sh*1.1,drop=.2)
        S([[P(h,2.1),P(add(h,(1,.6)),1.9)]],sh=sh,rad=1.3);return h
    # 尾と ひれ
    t0=T(-R*.98,-2);t1=T(-R-9,1);A.put(BK,[[P(t0,5),P(t1,2.8)]],rad=3,blot=.6,blotc=BKD,drop=.4);A.put(FIN,polys=[[t1,T(-R-19,11),T(-R-16,3),T(-R-21,-2),T(-R-15,-5),T(-R-17,-11),T(-R-8,-3)]],rad=1.2,lines=.6,ang=10+p['rot'],blot=.4,blotc=(56,40,52),drop=.3)
    A.put(FIN,polys=[[T(-R*.55,R*.8*sy),T(-R*.75,R*sy+9),T(-R*.3,R*sy+6),T(0,R*sy+8),T(R*.1,R*.9*sy)]],rad=1.2,lines=.6,ang=80+p['rot'],blot=.4,blotc=(56,40,52),drop=.3)
    s1,s2=T(R*.2,-R*.25),T(-R*.34,-R*.12)
    if p['cross']: g=T(R*.5,-R*.2)
    else: g=(c[0]+p['gx'],c[1]-p['gy'])
    if not p['cross']: arm(s1,(c[0]+p['gx']+math.cos(math.radians(p['sa']))*10,c[1]-p['gy']+math.sin(math.radians(p['sa']))*10) if p['sp'] else (c[0]+R+6,c[1]-p['oy']),True)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    # 針（うしろの列）
    ln=2+13*pf
    def quill(an,r0,l,w=1.5,sh=1): q=(c[0]+math.cos(math.radians(an))*r0*sx,c[1]+math.sin(math.radians(an))*r0*sy);e=X(q,an,l*(1-p['limp']*.7));e=add(e,(0,p['limp']*l*.4));A.put(BONE,polys=[[X(q,an+90,w),e,X(q,an-90,w)]],rad=.8,shade=sh,blot=.5,blotc=BONED,drop=.15)
    for i in range(22): quill(i*360/22+p['rot']+6,R*.93,ln,1.7,.85)
    # 体：せなかは緑、腹は白
    el=lambda k,oy=0,f=1:[(c[0]+math.cos(t)*R*sx*k*f,c[1]+oy+math.sin(t)*R*sy*k) for t in np.linspace(0,2*math.pi,26)[:-1]]
    A.put(BK,polys=[el(1)],rad=R*.75,blot=.7,blotc=BKD,grit=.18,drop=.6)
    A.put(BEL,polys=[[T(math.cos(t)*R*sx*.97,math.sin(t)*R*sy*.97) for t in np.linspace(math.radians(188),math.radians(365),16)]+[T(R*.6,-R*.12),T(0,-R*.26),T(-R*.6,-R*.16)]],rad=R*.4,blot=.5,blotc=BELD,grit=.14,drop=0)
    for u,v,r in((-.5,.5,.16),(-.1,.72,.13),(-.75,.15,.12),(-.25,.3,.12),(.2,.55,.09),(-.45,.05,.08)): A.tint(SPOT,.85,[[P(T(u*R*sx,v*R*sy),r*R+.6)]*2],blur=.5)
    rs=np.random.RandomState(4)
    for i in range(24):    # 手前の針
        u,v=rs.rand()*1.7-.85,rs.rand()*1.7-.85
        if u*u+v*v>.74 or (u>.25 and -.45<v<.6): continue
        q=T(u*R*sx,v*R*sy);an=math.degrees(math.atan2(-v,u))+p['rot'];l=(1.6+9*pf)*(.5+.6*math.hypot(u,v));A.put(BONE,polys=[[X(q,an+90,1.2),add(X(q,an,l*(1-p['limp']*.6)),(0,p['limp']*2)),X(q,an-90,1.2)]],rad=.7,shade=1.08,blot=.4,blotc=BONED,drop=.3)
    # 顔：ふぐの目、人の歯
    e=T(R*.5,R*.36);rr=3.6+1.2*pf;A.put(BK,[[P(e,rr+1.6)]*2],rad=2,shade=1.1,blot=.4,blotc=BKD,drop=.4);A.put(BLK,[[P(e,rr+.7)]*2],rad=1,drop=0);A.put(WHT,[[P(e,rr)]*2],rad=2,shade=.95,drop=.1);A.tint(EYE,p['eye'],[[P(e,rr*.7)]*2],blur=.4);A.put(BLK,[[P(add(e,(.6,0)),rr*.2)]*2],rad=.5,drop=0);A.put(BK,polys=[[T(R*.5-rr-1.6,R*.36+rr+1.4),T(R*.5+rr+1.8,R*.36+rr*.9),T(R*.5+rr+1.4,R*.36+rr*.15),T(R*.5-rr-1,R*.36+rr*.75)]],rad=1,shade=.9,drop=.3)
    mo=p['mo'];m=T(R*.9*sx,-R*.12);r0=a;M=lambda x,y:(m[0]+x*math.cos(r0)-y*math.sin(r0),m[1]+x*math.sin(r0)+y*math.cos(r0));z=1+.25*pf
    A.put(GUM,[[P(M(-5,0),4.4*z+mo*2),P(M(2,.4),3.8*z+mo*2.4)]],rad=2.4,blot=.4,blotc=(84,48,58),drop=.5);A.put(BLK,polys=[[M(-6.4,-.8-mo*2),M(5.4,-1-mo*2),M(5.4,1.4+mo*2.6),M(-6.4,1.2+mo*2.6)]],rad=.5,drop=0)
    for i in range(6): x=-5.4+i*2.15;A.put(TOOTH,polys=[[M(x-.9,-3.4-mo*2),M(x+.9,-3.4-mo*2),M(x+1,.1-mo*1.4),M(x-1,.1-mo*1.4)]],rad=.6,shade=1.12,drop=.15);A.put(TOOTH,polys=[[M(x-1,.5+mo*2),M(x+1,.5+mo*2),M(x+1,3.6+mo*2.6),M(x-1,3.6+mo*2.6)]],rad=.6,shade=1.02,drop=.15)
    q=[T(R*u,-R*(.62-.12*math.cos(u*3))) for u in(-.55,-.25,.05,.35)];A.tint((96,30,40),.95,[[P(z,.8) for z in q]],blur=.25)
    for u in(-.5,-.3,-.1,.1,.28): z=T(R*u,-R*(.62-.12*math.cos(u*3)));A.put(LEAD,[[P(add(z,(-.8,-2.6)),.55),P(add(z,(.8,2.6)),.55)]],rad=.4,drop=0)
    if p['sp']: trident(A,g if not p['cross'] else T(0,-R*.5),p['sa']+(p['rot'] if p['cross'] else 0))
    arm(s2,g,False)
    im=A.finish((1.,1.,1.),lift=.42).copy();im[(int(G)+2)*HD:]=0;return Image.fromarray(im,'RGBA')
idle=[Q(pf=.12+[0,.04,.08,.04][i],mo=[.1,.2,.35,.2][i],sa=-24+i%2*2) for i in range(4)];walk=[]
for i in range(8): t=i/8*2*math.pi;walk.append(Q(nfx=1+math.cos(t)*9,nfy=max(0,math.sin(t))*5,ffx=1-math.cos(t)*9,ffy=max(0,-math.sin(t))*5,lg=22.4+abs(math.sin(t))*1.6,rot=math.sin(t)*6,gy=-8+math.sin(t),mo=.2))
t0=Q(rot=-10,gx=-16,gy=-6,sa=-4,x=-4,nfx=-11,ffx=9,mo=.8,lg=20);t1=Q(rot=12,gx=20,gy=-7,sa=2,x=8,nfx=-18,ffx=14,mo=1,lg=19);thrust=[Q(gx=0),t0,t0,t0,t1,t1,dict(t1,gx=17),Q(gx=12)]
n0=Q(pf=.5,mo=.9,rot=-14,gx=4,gy=12,sa=-80,lg=20);puff=[Q(pf=.3,mo=1,rot=-6,sa=-60),dict(n0,x=1),dict(n0,pf=.62,x=-1),dict(n0,pf=.72,x=1),dict(n0,pf=1,rot=0,mo=.1,x=0),dict(n0,pf=1.05,rot=0,mo=0,x=0),dict(n0,pf=1,rot=2,mo=0)]
hold=[dict(n0,pf=1,rot=[-2,2][i],mo=0,eye=1) for i in range(2)];ball=[Q(pf=.95,legs=0,cross=1,rot=i*45,sa=20,mo=.1,y=-1) for i in range(8)]
leak=[Q(pf=[.75,.6,.45,.3][i],rot=-20-i*8,legs=1,mo=1,limp=.3+.2*i,lg=18,x=-2+i%2*3,gx=14,gy=-4,sa=30) for i in range(4)];tired=[Q(pf=.02+[0,.06,.1,.04][i],rot=-58,lg=6,nfx=12,ffx=20,mo=[.6,1,.8,.5][i],limp=.9,gx=-14,gy=-2,sa=4,eye=.6,y=4) for i in range(4)]
hurt=[Q(rot=-18,x=-4,mo=1,pf=.2,gx=12,gy=10,sa=-60),Q(rot=-8,x=-2,mo=.6,pf=.16,gx=14,gy=7,sa=-40)]
death=[dict(hurt[0]),Q(pf=.4,rot=-26,mo=1,lg=19,limp=.4,sa=20),Q(pf=.0,rot=-50,mo=1,lg=7,limp=.8,nfx=12,ffx=20,gx=14,gy=-6,sa=12,eye=.6),Q(pf=-.12,rot=-80,mo=.8,lg=2,limp=1,nfx=16,ffx=22,gx=12,gy=-8,sa=6,eye=.3,y=-1),Q(pf=-.2,rot=-86,mo=.7,lg=1,limp=1,nfx=16,ffx=22,gx=12,gy=-8,sa=4,eye=0,y=-1)]
ANIMS=dict(idle=(5,1,idle),walk=(10,1,walk),thrust=(11,0,thrust),puff=(8,0,puff),hold=(12,1,hold),ball=(14,1,ball),leak=(9,0,leak),tired=(5,1,tired),hurt=(8,0,hurt),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'puffer_guard',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],t0,t1,puff[2],puff[5],ball[0],ball[3],leak[1],tired[1],hurt[0],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
