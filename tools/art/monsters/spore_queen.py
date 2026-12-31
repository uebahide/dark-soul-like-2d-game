"""胞子の女王（boss_w3_queen）。大きなきのこの かさを かぶった、やせた女王。レースのような菌のスカートの下で、死人の手が 女王をはこんでいる。
第2形態（b のつく動き）は、かさが めくれて 黒い墨にとけはじめ、かさの裏の顔が 目をさます。動きは scripts/enemies/spore_queen.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=250,178,168,120
CA=(150,44,66);CAD=(52,14,40);CAL=(232,150,140);WA=(226,206,176);GI=(206,150,150);GID=(70,30,52);SK=(206,196,190);SKD=(96,76,96);LA=(236,226,176);UN=(44,22,50);UND=(18,10,26);BR=(172,112,62);BRD=(70,40,32);BRL=(236,204,150);HA=(150,140,140);HAD=(62,50,66);INK=(36,28,54);INL=(104,92,146);GLO=(255,150,210);BLK=(6,4,10);MY=(214,206,196)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
def ang(a,b): return math.degrees(math.atan2(b[1]-a[1],b[0]-a[0]))
D=dict(k=1,x=0,y=0,h=60.,lean=2.,t=0.,hd=4.,cap=0.,rh=(40,-74),lh=(-30,-62),re=9,le=-9,fan=-60.,fo=1.,sk=1.,sw=0.,lift=0.,reach=0.,mouth=.35,sink=0.,drip=.4,pud=0.)
def Q(**k): d=dict(D);d.update(k);return d
def B(**k): d=dict(D);d.update(k=2,h=60.,lean=8.,mouth=1.,rh=(46,-50),lh=(-26,-46),drip=1.,pud=1.,hd=10.);d.update(k);return d
def ghand(A,w,h,sh,ph,ink=0):      # 地面をはう 死人の手
    c=mid((0,0),(0,0),0);col,dk=(INK,INL) if ink else (HA,HAD)
    A.put(col,[[P(w,2.6),P(mid(w,h,.5,1.5),2.2),P(h,2.3)]],rad=1.8,shade=sh,blot=.5,blotc=dk,grit=.2,drop=.45)
    for z in range(4): e=(h[0]+4+z*1.6,h[1]+2.4-(1.6-z)*.5 if z<3 else h[1]+2);A.put(col,[[P(h,1.5),P((h[0]+2.6+z,h[1]-1.4+z*.4),1.2),P((e[0]+1,min(G-1,e[1])),.7)]],rad=.8,shade=sh,blot=.5,blotc=dk,drop=.3)
def hand(A,e,h,sh,n=5,l=9,cl=0,col=SK,dk=SKD):
    an=ang(e,h);A.put(col,[[P(h,2.6),P(X(h,an,2.5),2.4)]],rad=1.6,shade=sh,blot=.4,blotc=dk,drop=.35)
    for z in range(n): b=an-44+z*88/(n-1);m=X(h,b,l*.55);A.put(col,[[P(h,1.3),P(m,1.15),P(X(m,b+(26 if cl else 8),l*.6),.45)]],rad=.7,shade=sh,blot=.4,blotc=dk,drop=.3)
def fanm(A,h,an,s,sh=1):           # さるのこしかけの おうぎ
    if s<.1: return
    for r,c in((21,BRL),(17.5,BR),(13,BRL),(9.5,BRD),(6,BR)):
        A.put(c,polys=[[h]+[X(h,an-52*s+104*s*z/8,r*(1+.05*((z*5)%3))) for z in range(9)]],rad=1.8,shade=sh,blot=.45,blotc=BRD,grit=.25,lines=.4,ang=an,drop=.35 if r==21 else .2)
def cap(A,o,an,s,k,t,drip):
    a=math.radians(an);V=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*s,o[1]+(x*math.sin(a)+y*math.cos(a))*s)
    if k==1:
        # 裏のひだ
        A.put(GI,polys=[[V(48*math.cos(b),2+7.5*math.sin(b)) for b in np.linspace(0,math.tau,22)]],rad=2,shade=.8,blot=.4,blotc=GID,drop=.5)
        for z in range(23): x=-44+z*4;A.put(GID,[[P(V(x,3+7*math.sqrt(max(0,1-(x/48)**2))),.6),P(V(x*.25,-1),.5)]],rad=.3,shade=.9,drop=0)
        A.tint(GLO,.55,[[P(V(-14,3),4),P(V(18,3),4)]],blur=3)
    top=[V(-49,2),V(-46,-9),V(-36,-20),V(-20,-28),V(0,-31),V(20,-28),V(36,-20),V(46,-9),V(49,2),V(34,-1.4),V(14,-3),V(-14,-3),V(-34,-1.4)]
    # 王冠（細い きのこ）
    for z,(x,l) in enumerate(((-20,9),(-11,13),(0,18),(11,13),(20,9))):
        b=V(x,-26);e=V(x*1.45+math.sin(t+z),-28-l);A.put(MY,[[P(b,1.7),P(mid(b,e,.5,.6),1.3),P(e,1.1)]],rad=.9,blot=.4,blotc=SKD,drop=.35);A.put(BR if k==1 else INK,polys=[[add(e,(-4.4,1.4)),add(e,(-2.6,-3)),add(e,(0,-5.6)),add(e,(2.6,-3)),add(e,(4.4,1.4)),add(e,(0,.4))]],rad=1.6,shade=1.1,blot=.4,blotc=BRD if k==1 else INL,drop=.3)
    A.put(CA,polys=[top],rad=13,blot=.55,blotc=CAD,grit=.26,lines=.25,ang=an+90,drop=.6)
    A.tint(CAD,.6,[[P(V(-44,-2),3.4),P(V(-20,-6),3),P(V(20,-6),3),P(V(44,-2),3.4)]],blur=2.4);A.tint(CAL,.4,[[P(V(-26,-20),3),P(V(-4,-26),4)]],blur=2.4)
    for x,y,r in((-34,-12,3),(-22,-20,4),(-9,-13,3.2),(3,-23,4.4),(15,-14,3.6),(27,-20,3.4),(38,-10,2.8),(-3,-6,2),(-24,-8,2.2),(27,-8,2.2)): A.put(WA,[[P(V(x,y),r)]*2],rad=r*.6,blot=.5,blotc=BR,grit=.35,drop=.4)
def cap2(A,o,an,s,t,drip):          # めくれて とけた かさ：裏の ひだに 顔がならぶ
    a=math.radians(an);V=lambda x,y:(o[0]+(x*math.cos(a)-y*math.sin(a))*s,o[1]+(x*math.sin(a)+y*math.cos(a))*s)
    rim=[V(48*math.cos(b),-24+(9+2*math.sin(b*5+t))*math.sin(b)) for b in np.linspace(0,math.tau,26)]
    A.put(CA,polys=[[V(-49,-24),V(-40,-8),V(-20,2),V(0,5),V(20,2),V(40,-8),V(49,-24),V(30,-15),V(0,-12),V(-30,-15)]],rad=8,shade=.8,blot=.6,blotc=INK,grit=.3,drop=.6)
    A.put(GI,polys=[rim],rad=4,shade=.85,blot=.55,blotc=INK,drop=.4)
    for z in range(25): b=z*math.tau/25;A.put(GID,[[P(V(46*math.cos(b),-24+8*math.sin(b)),.7),P(V(10*math.cos(b),-22+2*math.sin(b)),.5)]],rad=.3,drop=0)
    # 顔のかべ（かさの前がわに ならぶ 死人の顔）
    for z,(x,y,r) in enumerate(((-33,-14,5),(-19,-6.5,6),(-2,-4,6.6),(15,-6.5,6),(31,-13.5,5))):
        c0=V(x,y);A.put(SK,[[P(c0,r),P(add(c0,(0,r*.5)),r*.74)]],rad=r*.6,shade=.95,blot=.45,blotc=CAD,grit=.2,drop=.5)
        for e in(-.38,.38): A.put(BLK,[[P(add(c0,(r*e,-r*.15)),r*.22)]*2],rad=.4,drop=0)
        A.put(BLK,[[P(add(c0,(0,r*.6)),r*.24),P(add(c0,(0,r*(.8+.2*math.sin(t+z*2)))),r*.26)]],rad=.4,drop=0);A.put(GLO,[[P(add(c0,(r*.38,-r*.15)),.55)]*2],rad=.3,shade=1.4,drop=0)
    # とけた墨のしずく
    for z in range(11):
        x=-47+z*9.4;y=-24+13*(1-abs(x)/48);l=(7+(z*7)%15+3*math.sin(t+z*1.7))*drip;A.put(INK,[[P(V(x,y-5),2.6),P(V(x,y+l*.5),1.7),P(V(x,y+l),2.1)]],rad=1.2,blot=.35,blotc=INL,drop=.35);A.tint((170,150,220),.5,[[P(V(x-.8,y+l-1),.6)]*2],blur=.3)
    for z,(x,l) in enumerate(((-24,15),(-9,22),(8,24),(24,14))): b=V(x,-26);e=V(x*1.7+2*math.sin(t+z),-30-l);A.put(INK,[[P(b,2),P(mid(b,e,.5,2),1.5),P(e,.6)]],rad=1,blot=.4,blotc=INL,drop=.35)
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);k=p['k'];ink=k==2;O=(CX+p['x'],G+p['sink']);wst=(O[0]+p['lean']*.4,O[1]-p['h']+p['y']);a=math.radians(p['lean']);R=lambda x,y:(wst[0]+x*math.cos(a)-y*math.sin(a),wst[1]+x*math.sin(a)+y*math.cos(a))
    nk=R(2,-31);hd=(nk[0]+3+p['hd']*.15,nk[1]-11);s1,s2=R(9,-27),R(-9,-27);rh=(O[0]+p['rh'][0],O[1]+p['rh'][1]);lh=(O[0]+p['lh'][0],O[1]+p['lh'][1])
    e1=X(mid(s1,rh,.5),ang(s1,rh)+90,p['re']);e2=X(mid(s2,lh,.5),ang(s2,lh)+90,p['le'])
    hem=G-9-p['lift'];sw=p['sw'];SW=40*p['sk']
    if p['pud']: # 墨だまり
        L=54*p['pud'];A.put(INK,polys=[[(CX+p['x']+L*math.cos(b)*(1+.06*math.sin(b*7+t)),G-2.2+4.4*math.sin(b)) for b in np.linspace(0,math.tau,30)]],rad=1.4,blot=.4,blotc=INL,drop=0)
        for z in range(5): x=CX+p['x']+(-.7+z*.35)*L;A.tint((150,130,200),.5,[[P((x,G-4),.5),P((x+7,G-4.3),.5)]],blur=.3)
    if p['sink']<40:
        for z in range(7):  # うしろの手
            q=t*(1 if p['k']==1 else .7)+z*2.2;x=-34+z*11.4;ghand(A,(O[0]+x*.8+sw*.4,hem+2),(O[0]+x+4*math.cos(q),G-3-max(0,3*math.sin(q))),.62,q,ink)
    def arm(s,e,h,sh,f):
        c,d=(SK,SKD) if k==1 else (SK,INK)
        # たれた そで（菌のうすいまく）
        m=mid(s,e,.6);A.put(MY if k==1 else INK,polys=[[add(s,(0,-3)),e,mid(e,h,.45),(mid(e,h,.3)[0]-3+2*w,mid(e,h,.3)[1]+15),(m[0]-2+w,m[1]+9),(e[0]-4+2*w,e[1]+21),(m[0]-5,m[1]+7)]],rad=1.6,shade=sh*.8,blot=.5,blotc=SKD if k==1 else INL,lines=.6,ang=85,drop=.45)
        A.put(c,[[P(s,3.6),P(mid(s,e,.5),2.6),P(e,2.7),P(mid(e,h,.5),2.1),P(h,1.9)]],rad=2.2,shade=sh,blot=.45,blotc=d,grit=.2,drop=.5)
        A.put(CA if k==1 else INK,[[P(add(s,(0,-2)),5.6),P(add(s,(0,2)),5)]],rad=3.4,shade=sh,blot=.5,blotc=CAD if k==1 else INL,drop=.45)
        if f: fanm(A,h,p['fan'],p['fo'],sh)
        hand(A,e,h,sh,5,8 if not ink else 14,ink,SK,INK if ink else SKD)
    arm(s2,e2,lh,.72,0)
    # 下のスカート（暗い布）と 中の柄
    A.put(UN,polys=[[R(-7,-2),R(7,-2),(wst[0]+18*p['sk']+sw*.3,(wst[1]+hem)/2-6),(O[0]+SW*.86+sw,hem-2),(O[0]+SW*.4+sw,hem+3),(O[0]+sw,hem),(O[0]-SW*.45+sw,hem+3),(O[0]-SW*.88+sw,hem-2),(wst[0]-18*p['sk']+sw*.3,(wst[1]+hem)/2-6)]],rad=6,shade=.9,blot=.55,blotc=UND if k==1 else INK,grit=.25,lines=.7,ang=88,drop=.5)
    if k==1 and p['lift']<30: A.tint(GLO,.3,[[P((O[0]+sw,hem-8),6)]*2],blur=5)
    # レースのスカート：ジグザグの糸を ならべて あみ目にする
    n=9;rows=7;br=(ink)
    def lace(u,v):  # u=-1..1 よこ、v=0..1 たて
        ww=(8+(SW-8)*(math.sin(v*1.45)/math.sin(1.45)))*u;yy=wst[1]-2+(hem-wst[1]+2)*v+5*(1-u*u)*v;return (wst[0]*(1-v)+O[0]*v+ww+sw*v*v,yy+1.2*math.sin(t+u*6)*v)
    for z in range(n):
        for s in(1,-1):
            if br and (z*3+(s>0))%5<2: continue
            L=[]
            for r in range(rows+1):
                if br and r>3+(z*5)%4: break
                u=(-1+2*z/(n-1))+s*(.125 if r%2 else -.125)*(1 if 0<z<n-1 else 0);L.append(P(lace(max(-1,min(1,u)),r/rows),1.05))
            if len(L)>1: A.put(LA if not br else SKD,[L],rad=.7,shade=.95,blot=.3,blotc=BR if not br else INK,drop=.4)
    if not br: A.put(LA,[[P(lace(-1+2*z/16,1.0+.03*(z%2)),1.7) for z in range(17)]],rad=1,blot=.35,blotc=BR,drop=.4)
    if p['sink']<40:
        for z in range(6):
            q=t*(1 if k==1 else .7)+z*2.6+1;x=-28+z*12.4;ghand(A,(O[0]+x*.85+sw*.7,hem+1),(O[0]+x+5*math.cos(q),G-2.4-max(0,4*math.sin(q))),1.,q,ink)
    if p['reach']:   # スカートの下から のびる手のむれ
        for z in range(7): l=p['reach']*(.55+.45*((z*4)%7)/6);y=G-3-(z%3)*3.4;b=(O[0]+20,hem+3-z%2*2);h=(O[0]+30+l,y);A.put(HA,[[P(b,3),P((mid(b,h,.5)[0],y-4-z%3*2),2.6),P(h,2.2)]],rad=1.8,shade=.75+.05*z,blot=.5,blotc=HAD,grit=.2,drop=.45);ghand(A,mid(b,h,.9),h,.85+.03*z,0)
    # 胴：やせた あばらと、さるのこしかけの 帯
    A.put(SK,[[P(R(0,0),6.4),P(R(1,-10),5.2),P(R(1,-20),8.4),P(R(1,-27),8)]],rad=5,blot=.45,blotc=SKD,grit=.22,drop=.55)
    for z in range(5): A.put(SKD,[[P(R(-6,-15-z*3),.6),P(R(1,-13.6-z*3),.7),P(R(8,-16-z*3),.6)]],rad=.3,shade=.9,drop=0)
    for y,r in((1,11),(-3.4,9.4),(-7.4,7.6)): A.put(BR if k==1 else INK,[[P(R(-r,y-1),1.4),P(R(0,y+1.6),2.7),P(R(r,y-1),1.4)]],rad=1.7,blot=.5,blotc=BRL if k==1 else INL,grit=.25,drop=.45)
    if ink: A.tint(INK,.75,[[P(R(-3,-12),5),P(R(4,-6),5)]],blur=2);A.put(GLO,[[P(R(2,-21),2.6+.4*w)]*2],rad=1.4,shade=1.4,drop=0)
    # 首・髪（菌糸）・顔
    for z in range(9): b=(hd[0]-9+z*1.4,hd[1]-6);l=30+(z*7)%15;A.put(MY if k==1 else INL,[[P(b,1.5),P((b[0]-5-z%3+w,b[1]+l*.5),1.1),P((b[0]-8+z*.5+3*math.sin(t+z),b[1]+l),.4)]],rad=.8,shade=.75,blot=.4,blotc=SKD if k==1 else INK,drop=.35)
    A.put(SK,[[P(nk,3.4),P(mid(nk,hd,.6),3)]],rad=2,shade=.85,blot=.4,blotc=SKD,drop=.4);A.put(LA if k==1 else INK,[[P(add(nk,(-7,1)),1.8),P(add(nk,(0,3.4)),2.3),P(add(nk,(8,.6)),1.8)]],rad=1.2,blot=.4,blotc=BR,drop=.4)
    m=p['mouth'];A.put(SK,[[P(add(hd,(1,-3)),8.4),P(add(hd,(2.4,3)),6.6),P(add(hd,(3.4,8+4*m)),3.6)]],rad=5,shade=1.05,blot=.3,blotc=SKD,grit=.12,drop=.55)
    A.put(BLK,[[P(add(hd,(3.4,5)),1.2+m),P(add(hd,(4,6+5*m)),.8+2.2*m)]],rad=.5,drop=0);A.put(BLK,[[P(add(hd,(-1,4.6)),.6),P(add(hd,(8.4,4)),.6)]],rad=.3,drop=0)
    for z in range(5): A.put(GI,[[P(add(hd,(.6+z*1.4,4.4)),.55),P(add(hd,(1+z*1.3,5.8+m*2)),.35)]],rad=.3,shade=1.1,drop=0)
    # 目のあなから 生えた きのこ
    for x,y,l in((-1.6,-2,5),(5.6,-2.4,6)):
        q=add(hd,(x,y));A.put(BLK,[[P(q,2.3)]*2],rad=.4,drop=0)
        for z in range(2): e=add(q,(1+z*3.4,-1+z*2.6+.5*w));A.put(MY,[[P(q,.8),P(e,.7)]],rad=.5,drop=.2);A.put(GLO if ink else CA,[[P(add(e,(-1.2,0)),1),P(add(e,(0,-.7)),1.5),P(add(e,(1.2,0)),1)]],rad=.8,shade=1.2,blot=.2,blotc=CAD,drop=.25)
    c0=add(hd,(-1,-8))
    if k==1: cap(A,add(c0,(-2,-5)),p['cap']+p['hd']*.3,.98,1,t,0)
    else: cap2(A,add(c0,(-1,-4)),p['cap']+p['hd']*.3,.96,t,p['drip'])
    arm(s1,e1,rh,1.,k==1)
    im=A.finish((1.03,1.,1.02),lift=.42).copy();im[(int(G)+4)*HD:]=0;return Image.fromarray(im,'RGBA')
def pud(p):       # もぐっているあいだの 墨だまり（かさの王冠だけ のぞく）
    A=Parts(W,H);t=p['t'];L=p['L'];A.put(INK,polys=[[(CX+L*math.cos(b)*(1+.07*math.sin(b*7+t)),G-2.6+(5+p['u'])*math.sin(b)) for b in np.linspace(0,math.tau,30)]],rad=1.8,blot=.45,blotc=INL,drop=0)
    for z in range(6): x=CX+(-.7+z*.28)*L;h=p['u']*(3+(z*5)%4)*(.7+.3*math.sin(t*2+z));A.put(INK,[[P((x,G-4),3.2),P((x+1,G-6-h*.6),2),P((x+2*math.sin(t+z),G-7-h),.8)]],rad=1.4,blot=.45,blotc=INL,drop=.3)
    for z in range(4): x=CX+(-.5+z*.33)*L;A.put(GLO,[[P((x,G-5-p['u']),1.1)]*2],rad=.6,shade=1.4,drop=0)
    im=A.finish((1.03,1.,1.02),lift=.42).copy();im[(int(G)+4)*HD:]=0;return Image.fromarray(im,'RGBA')
def draw(p): return pud(p) if 'L' in p else fig(p)
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),y=1.5*S(c(i,4)),sw=2*S(c(i,4)),hd=4+4*S(c(i,4)),rh=(38,-76+2*S(c(i,4)+1)),fan=-58+6*S(c(i,4)),lh=(-28,-58+2*S(c(i,4)))) for i in range(4)]
walk=[Q(t=c(i,4),y=-1.5*abs(S(c(i,4))),lean=6,sw=-5+2*S(c(i,4)),hd=6+3*S(c(i,4)),rh=(40,-74),fan=-50,lh=(-30,-56),cap=2*S(c(i,4))) for i in range(4)]
fan=[Q(t=1,lean=-8,rh=(-16,-112),re=-10,fan=-140,hd=-8,sw=4),Q(t=2,lean=-12,rh=(-26,-108),re=-12,fan=-160,hd=-12,sw=5,mouth=.7),Q(t=3,lean=18,rh=(66,-46),re=8,fan=14,hd=14,sw=-8,x=6,mouth=1),Q(t=4,lean=20,rh=(54,-26),re=10,fan=56,hd=16,sw=-6,x=7,mouth=.8)]
cast=[Q(t=1,lean=-4,rh=(34,-108),fan=-90,lh=(-36,-106),le=9,hd=-14,cap=-8),Q(t=2,lean=-6,y=-5,rh=(44,-118),fan=-70,lh=(-46,-114),le=9,hd=-20,cap=-10,mouth=1)]
curt=[Q(t=1,h=50,lean=16,hd=22,cap=6,rh=(42,-40),fan=10,lh=(-42,-40),sk=1.08,lift=2),Q(t=2,h=54,lean=6,hd=10,rh=(50,-54),fan=-20,lh=(-50,-54),sk=1.35,lift=17,reach=14,mouth=.8),Q(t=3,h=54,lean=10,hd=14,rh=(52,-58),fan=-10,lh=(-52,-58),sk=1.4,lift=20,reach=74,mouth=1)]
dance=[Q(t=c(i,4),y=-6-3*S(c(i,4)),sk=1.4,sw=[8,0,-8,0][i],lift=7,lean=[8,0,-8,0][i],hd=[10,0,-10,0][i],cap=[7,0,-7,0][i],rh=[(60,-66),(20,-94),(-46,-70),(14,-60)][i],re=[6,-8,-6,8][i],fan=[0,-80,180,60][i],lh=[(-52,-70),(-20,-60),(48,-74),(-14,-94)][i],mouth=.7) for i in range(4)]
stag=[Q(t=c(i,3),h=40,lean=26,hd=34+5*S(c(i,3)),cap=12,rh=(50,-12),fan=70,lh=(8,-10),le=-6,sk=1.12,mouth=.9,lift=-3) for i in range(3)];hurt=[Q(t=2,lean=-14,hd=-24,cap=-9,rh=(28,-90),lh=(-40,-80),sw=6,x=-5,mouth=1)]
melt=[Q(t=1,lean=-10,hd=-30,cap=-14,rh=(20,-104),re=-12,fo=0,lh=(-20,-102),le=12,mouth=1),B(t=2,h=48,lean=22,hd=30,rh=(26,-60),lh=(-10,-60),drip=.5,pud=.6),B(t=3,h=64,lean=-6,hd=-26,cap=-8,rh=(58,-104),lh=(-56,-100),le=10,drip=1.3,pud=1)]
bidle=[B(t=c(i,4),y=2*S(c(i,4)),hd=12+5*S(c(i,4)),rh=(46,-52+3*S(c(i,4))),lh=(-28,-46+3*S(c(i,4)+1)),drip=1+.15*S(c(i,4))) for i in range(4)]
bwalk=[B(t=c(i,4),lean=14,sw=-6,hd=14+4*S(c(i,4)),rh=(50+6*S(c(i,4)),-48),lh=(-20-6*S(c(i,4)),-44)) for i in range(4)]
bclaw=[B(t=1,lean=-8,rh=(-10,-118),re=-12,hd=-10,lh=(-36,-60)),B(t=2,lean=24,rh=(72,-26),re=10,hd=20,x=6),B(t=3,lean=-2,lh=(20,-116),le=12,rh=(40,-30),hd=-6),B(t=4,lean=26,lh=(74,-34),le=-10,rh=(20,-20),hd=22,x=8)]
bsink=[B(t=1,h=44,lean=14,hd=24,sink=8,pud=1.1),B(t=2,h=44,lean=10,sink=38,hd=16,pud=1.15),B(t=3,h=44,lean=0,sink=74,hd=0,pud=1.15,rh=(40,-90),lh=(-40,-90))]
bpud=[dict(L=48,u=0,t=c(i,3)) for i in range(3)];bboil=[dict(L=54,u=3,t=c(i,3)) for i in range(3)]
brise=[B(t=1,h=60,sink=34,rh=(36,-124),lh=(-34,-122),le=10,hd=-20,drip=1.4,pud=1.2),B(t=2,h=72,y=-2,lean=-4,rh=(48,-132),re=-6,lh=(-46,-128),le=6,hd=-26,cap=-6,drip=1.5,pud=1.25)]
bcast=[B(t=1,h=58,lean=-4,rh=(40,-112),lh=(-44,-108),le=9,hd=-24,cap=-8,drip=1.3),B(t=2,h=62,lean=-6,rh=(50,-122),lh=(-54,-118),le=9,hd=-30,cap=-10,drip=1.5)]
bstag=[B(t=c(i,3),h=36,lean=28,hd=38+5*S(c(i,3)),cap=10,rh=(54,-8),lh=(6,-8),le=-6,pud=1.15) for i in range(3)];bhurt=[B(t=2,lean=-14,hd=-24,rh=(30,-84),lh=(-40,-76),x=-5)]
death=[B(t=1,lean=-16,hd=-36,cap=-12,rh=(26,-108),lh=(-34,-104),le=10,drip=1.5,x=-4),B(t=2,h=36,lean=26,hd=36,cap=12,sink=6,rh=(50,-14),lh=(0,-14),pud=1.2),B(t=3,h=26,lean=34,hd=50,cap=20,sink=30,rh=(56,-34),lh=(4,-30),pud=1.35),dict(L=70,u=0,t=2)]
ANIMS=dict(idle=(5,1,idle),walk=(7,1,walk),fan=(7,0,fan),cast=(4,0,cast),curtsy=(5,0,curt),dance=(11,1,dance),stagger=(5,1,stag),hurt=(6,0,hurt),melt=(3,0,melt),bidle=(5,1,bidle),bwalk=(7,1,bwalk),bclaw=(7,0,bclaw),bsink=(8,0,bsink),bpud=(8,1,bpud),bboil=(12,1,bboil),brise=(9,0,brise),bcast=(4,0,bcast),bstagger=(5,1,bstag),bhurt=(6,0,bhurt),death=(4,0,death))
def save():
    R=os.path.join(HERE,'..','..','..');import multiprocessing as mp
    with mp.Pool() as po: J={n:(f,l,po.map(draw,ps)) for n,(f,l,ps) in ANIMS.items()}
    sheet(R,'spore_queen',J,cols=15)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],fan[1],fan[2],cast[1],curt[1],curt[2],dance[0],stag[0],melt[1],bidle[0],bclaw[1],bclaw[3],bsink[1],bboil[0],brise[1],bcast[1],bstag[0],death[2],death[3]]
        import multiprocessing as mp
        with mp.Pool() as po: F=po.map(draw,T)
        w,h=int(W*1.5),int(H*1.5);o=Image.new('RGB',(w*5,h*4),(48,52,66))
        for i,f in enumerate(F): m=preview(f,2).resize((w,h));o.paste(m,(i%5*w,i//5*h),m)
        o.save(sys.argv[1])
    else: save()
