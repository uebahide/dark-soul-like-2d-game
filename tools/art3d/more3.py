"""大きな飾り（乗れる木・枝・根・橋・柱・こわれた建物・お城）。makeの決まりは props3.py と同じ。
ここの形は、いまの絵と同じ場所に 足場の線・柱・口がくるように、2倍の絵のドットで場所を決める（pt）"""
from props3 import *
import props3 as P3
def pt(x,y,d=0.): return V(x/PX,d,(-y/PX-d*SP)/CP)     # 絵のドット（原点から右・下）→ 世界。d＝奥ゆき
def reg(n,W,H,g,cx=None): SIZE[n]=(W,H,g,W/2 if cx is None else cx)
# ---------- 木と枝
def limb(T,R,pts,rs,twigs=0,tl=.5,up=.2,n=12):
    k=len(pts);q=[];r=[]                                                   # なめらかに つなぐ
    for i in range(k-1):
        a,b,c,d=pts[max(i-1,0)],pts[i],pts[i+1],pts[min(i+2,k-1)]
        for t in np.linspace(0,1,7)[:-1]: q.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3));r.append(rs[i]*(1-t)+rs[i+1]*t)
    q.append(pts[-1]);r.append(rs[-1]);T.limb(q,r,n,.10,R.uniform(0,6))
    for i in range(twigs):
        j=R.randrange(len(q)//4,len(q));s=R.choice([-1,-1,1]) if i%3 else 1;grow(T,R,q[j],norm(V(R.uniform(-.8,.8),R.uniform(-.5,.7),s*R.uniform(.5,1))),tl*R.uniform(.6,1.2),max(.012,r[j]*.3),1,.3,up*s,(1,2),.008)
def b_perch_tree(R):
    T=Tube();D=2.2;p=lambda x,y,d=0: pt(x-216,y-304,d);t2=lambda x,y: pt(x-216,y-304-SP*D*PX,D);tr=[t2(216,308),t2(212,270),t2(204,230),t2(198,186),t2(197,148),t2(195,112)];limb(T,R,tr,[.30,.23,.19,.175,.16,.12],0,n=18);T2=Tube();roots(T2,R,.20,6,3.2,.5);rt=put(T2.obj(),(0,D,.04))
    limb(T,R,[t2(198,176),p(170,142,1.1),p(132,126),p(92,124.5),p(56,124),p(30,116),p(10,100)],[.14,.125,.10,.085,.07,.045,.015],9,.45,n=12)
    for d,l,r in((V(-.35,.1,1),1.15,.1),(V(.45,.2,.9),1.2,.10),(V(.05,.4,1),1.2,.09)): grow(T,R,t2(196,120),norm(d),l,r,3,.28,.05)
    return [T.obj(),rt]
reg('perch_tree',320,312,8,216)
def moss_on(R,x0,x1,z,n): return [put(rock(R,R.uniform(.05,.11),'moss',14,.5),(R.uniform(x0,x1),R.uniform(-.06,.05),z-.03)) for _ in range(n)]
# 乗れる枝のある木。k → (種, 幹の長さ, 枝[(足場の はじめ, おわり, 地面からの高さ)…])。単位はゲームのドットで、幹が 0、左は マイナス。build_project.gd の BOUGH_TREES と同じにする
BT={1:(3,128,[(-88,-24,48),(24,104,80)]),2:(8,172,[(-104,-24,96),(24,104,128)]),3:(5,206,[(-104,-24,128),(24,104,160)]),4:(13,190,[(-104,-24,128),(24,104,144)]),5:(21,186,[(-104,-8,144)])}
def bough_tree(k):
    sd,tl,bs=BT[k];W,H=720,int((tl+175)*2)
    def b(R):
        R=random.Random(sd);T=Tube();B=Tube();p=lambda x,y,d=0: pt(x*2,-y*2,d);r0=.25+tl*.0006;w=[R.uniform(-5,5) for _ in range(7)];w[0]=0;n=7;D=2.3;tp=lambda x,y: pt(x*2,-y*2-SP*D*PX,D)      # 幹は 道の奥（2.3m）に立つ。枝だけ 道の上へ のびる
        cx=lambda y: float(np.interp(y/tl,np.linspace(0,1,n),w))                        # 幹は ゆるく くねる
        limb(T,R,[tp(0,-3)]+[tp(cx(tl*i/n),tl*i/n) for i in range(1,n+1)],[r0*1.35]+[r0*(1-.58*i/n) for i in range(1,n+1)],0,n=20);T2=Tube();roots(T2,R,r0*.85,7,3.2,.5);rt=put(T2.obj(),(0,D,.04))
        for x0,x1,h in bs:                                                              # 幹の下の方から出て、弓なりに上がって 水平に のび、先は細く 上へ そる
            s=1 if x1>0 else -1;q0,q1=(x0,x1) if s>0 else(-x1,-x0);L=q1-q0;y0=h-R.uniform(21,27);r=r0*(1-.58*y0/tl)*.80;f=lambda u: q0+L*u
            P=[tp(cx(y0)-s*1,y0-9),p(s*q0*.48,y0+(h-y0)*.60,1.35),p(s*(q0+2),h-1.5,.35),p(s*f(.28),h-.2,-.05),p(s*f(.62),h-.6,.03),p(s*f(.93),h+.2),p(s*(q1+10),h+6),p(s*(q1+21),h+15+R.uniform(-2,4))]
            q=[r*1.12,r*.96,r*.84,r*.72,r*.56,r*.38,r*.22,.014]
            P=[P[0]]+[P[i]-V(0,0,q[i]*(.9 if i>1 else 0)) for i in range(1,8)]                 # 足場の線＝枝の上の面
            limb(B,R,P,q,0,n=14)
            for u,sz,uz in((.30,.55,-.9),(.52,.75,.55),(.70,.6,-.7),(.90,.95,.35),(1.02,.8,.6)):           # 小枝：下へ たれるものと、奥へ上がるもの
                j=p(s*f(u),h-3,.02);grow(B,R,j,norm(V(s*R.uniform(.5,1.),R.uniform(.3,.9) if uz>0 else R.uniform(-.3,.3),uz)),sz*R.uniform(.8,1.25),max(.018,r*(.9-.6*u)*.38),2,.3,.06 if uz>0 else -.04,(1,2),.007)
        top=tp(cx(tl),tl)
        for d,l,r in((V(-.75,.1,1),1.75,.42),(V(.7,.2,.95),1.85,.44),(V(.08,.4,1),2.0,.38)): grow(T,R,top-V(0,0,.05),norm(d+V(R.uniform(-.2,.2),0,0)),l*R.uniform(.9,1.15),r0*r,3,.24,.07,(1,2,2))
        for t,s in((.72,-1),(.86,1)): grow(T,R,tp(cx(tl*t),tl*t),norm(V(s,R.uniform(.2,.6),.8)),R.uniform(.8,1.2),r0*.26,3,.3,.05)
        return [T.obj(),B.obj('barkx'),rt]
    nm='bough_tree%d'%k;P3.__dict__['b_'+nm]=b;globals()['b_'+nm]=b;reg(nm,W,H,8)
for _k in BT: bough_tree(_k)
def root(n,lid):
    def b(R):
        T=Tube();L=n*32;W=L+40;e=W if lid else L+20
        for j,(dy,r) in enumerate(((0,.11),(.13,.085),(-.14,.075))):
            f=lambda t:r*(1-(0 if lid else .55)*t);limb(T,R,[V(e*t/PX*(1-.08*j*(not lid)),dy+.05*math.sin(t*7+j*2),-f(t)-.02*j-.03*abs(math.sin(t*5+j))) for t in np.linspace(0,1,7)],[f(t) for t in np.linspace(0,1,7)],0)
        for i in range(n*2): x=R.uniform(20,L+12)/PX;grow(T,R,V(x,R.uniform(-.1,.1),-.14),norm(V(R.uniform(-.4,.4),0,-1)),R.uniform(.25,.6),.022,1,.3,-.2,(1,2),.006)
        return [T.obj('barkx')]+moss_on(R,.5,(L-10)/PX,0,n)
    nm='root_%s%d'%('lid' if lid else 'step',n);P3.__dict__['b_'+nm]=b;globals()['b_'+nm]=b;reg(nm,n*32+40,68,56,0)
root(2,0);root(4,1);root(5,1)
# ---------- 岩
def b_boulder(R):
    o=rock(R,.66,'stone2',46,1.1);return [put(o,(0,0,0))]
reg('boulder',68,68,34)
def b_rockslide(R):
    os=[];
    for i in range(26): x=-2.4+4.8*i/25;h=1.7*math.exp(-((x-.05)/1.7)**2);os.append(put(rock(R,.34+h*.24,'stone2'),(x,.75,h*.42),K.Rz(R.uniform(0,360))))
    for i in range(84):
        x=R.uniform(-3.1,3.1);h=1.95*math.exp(-((x-.05)/1.7)**2);u=R.random();y=R.uniform(-.1,1.1)*(1-u*.6);r=R.uniform(.14,.40)*(1.1-.12*abs(x));os.append(put(rock(R,r,'stone2'),(x,y,max(r*.3,h*u-.1)),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-25,25))))
    os+=[log(V(-2.5,-.2,.3),V(1.6,.3,2.25),.13,.09,'bark',R),log(V(.3,.2,1.3),V(.1,.3,2.35),.055,.03,'bark',R)];return os
reg('rockslide',300,124,8)
# ---------- こわれた木の橋
def planks(R,x0,x1,w=.36,skip=(),y0=-.62,y1=.66,brk=()):
    os=[];x=x0;i=0
    while x<x1-.12:
        ww=min(R.uniform(.8,1.2)*w,x1-x)
        if i not in skip:
            o=K.bevel_box('pk',(ww-.03,y1-y0+R.uniform(-.16,.10),.085),'woody',.014);[setattr(v.co,'x',v.co.x+R.uniform(-.015,.015)) for v in o.data.vertices];os.append(put(o,(x+ww/2,(y0+y1)/2+R.uniform(-.06,.06),-.045+R.uniform(-.015,.008)),K.Rz(R.uniform(-2.5,2.5))@K.Ry(R.uniform(-2,2))@K.Rx(R.uniform(-1,1))))
        x+=ww;i+=1
    return os
def b_bridge(R,W,l,r,skip):
    a,b=-W/PX,W/PX;os=planks(R,a,b,.34,skip)
    for y in(-.52,.5): os.append(log(V(a+(.05 if l else 0),y,-.2),V(b-(.05 if r else 0),y,-.2+R.uniform(-.02,.02)),.095,.09,'wood',R))
    for e,d,on in((a,-1,l),(b,1,r)):
        if on:
            for q in range(4): y=-.5+.3*q;o=K.bevel_box('sp',(R.uniform(.16,.36),.11,.05),'woody',.006,taper=lambda v:V(v[0],v[1]*(1.-.8*(v[0]*d>0)),v[2]*(1-.7*(v[0]*d>0))));os.append(put(o,(e+d*.10,y,-.06),K.Ry(R.uniform(-8,14)*d)))
    for x in(a+.3,b-.3):
        for dx in(-.05,.05): os.append(put(K.lathe('rp',[(.125,-.03),(.14,0),(.125,.03)],'rope',n=14),(x+dx,-.52,-.18),K.Ry(90)))
    return os+moss_on(R,a+.3,b-.3,.02,4)
def b_rail(R,W,l,r):
    a,b=-W/PX,W/PX;os=[];xs=[a+.27,b-.27] if W<70 else [a+.27,0,b-.27];T=Tube();Y=.6;pp=[]
    for x in xs: h=R.uniform(1.25,1.5);t=R.uniform(-.1,.1);A,B=V(x,Y,-.3),V(x+t,Y,h);os.append(log(A,B,.085,.065,'wood',R));pp.append((A,B,h))
    for z in(1.08,.55):
        q=[A+(B-A)*((z+.3)/(h+.3))+V(0,-.07,0) for A,B,h in pp]
        for s,e in zip(q,q[1:]): T.limb([s+(e-s)*u-V(0,0,math.sin(u*3.14)*.30) for u in np.linspace(0,1,12)],[.026]*12,7)
        os+=[put(K.lathe('rp',[(.088,-.05),(.105,0),(.088,.05)],'rope',n=12),c+V(0,.07,0)) for c in q]
        for c,d,on in((q[0],-1,l),(q[-1],1,r)):
            if on: T.limb([c+V(d*.25*math.sin(u*1.6),0,-.85*u*u) for u in np.linspace(0,1 if z>1 else .6,9)],[.024]*9,7)
    return os+[T.obj('rope')]
for _n,_W,_l,_r,_s in(('l',80,0,1,(7,)),('m',64,1,1,(3,)),('r',80,1,0,(2,))):
    P3.__dict__['b_bridge_'+_n]=lambda R,W=_W,l=_l,r=_r,s=_s:b_bridge(R,W,l,r,s);reg('bridge_'+_n,_W*2+40,48,40)
    P3.__dict__['b_bridge_rail_'+_n]=lambda R,W=_W,l=_l,r=_r:b_rail(R,W,l,r);reg('bridge_rail_'+_n,_W*2+40,96,4)
def b_bridge_plank(R):
    os=planks(R,-.71,.71,.3,(),-.6,.62)+[log(V(-.66,-.5,-.13),V(.1,-.5,-.17),.05,.03,'wood',R),log(V(.2,-.5,-.15),V(.66,-.5,-.13),.03,.05,'wood',R)];return os+[put(box((.02,.5,.01),'dark',(0,0,0),.002),(x,-.3,.004),K.Rz(a)) for x,a in((-.3,25),(.25,-30),(0,10))]
reg('bridge_plank',72,36,28)
def b_bridge_trestle(R):
    os=[];p=lambda x,y,d=0: pt(x-52,y,d)
    for d in(.55,-.40):
        for x,t in((24,-10),(80,10)): os.append(log(p(x+t,304,d),p(x,2,d),.125,.10,'wood',R))
        for y in(18,86,182): os.append(log(p(2,y+4,d)-V(0,0,.0),p(102,y+4,d),.085,.085,'wood',R))
    for y in(18,86,182): os+=[put(K.bevel_box('pk',(2.1,.2,.06),'woodx',.01),p(52,y-1,.05+k*.24)+V(0,0,-.03)) for k in(-1,0,1)]
    for (x0,y0,x1,y1) in((22,80,80,26),(24,174,54,128),(70,110,88,94),(20,262,84,196)): os.append(log(p(x0,y0,-.42),p(x1,y1,-.42),.06,.05,'wood',R))
    for y in(18,86,182):
        for x in(22,82): os+=[put(K.lathe('rp',[(.135,-.035),(.155,0),(.135,.035)],'rope',n=12),p(x,y+4+s*5,-.4),K.Ry(s*28)) for s in(-1,1)]
    return os+[put(rock(R,.16,'moss',14),p(x,292,-.5)) for x in(14,92)]
reg('bridge_trestle',104,300,300)
def b_bridge_rope(R):
    T=Tube()
    for y,s,d in((5,10,.5),(16,14,-.4)): T.limb([pt(-100+200*u,y+math.sin(u*3.1416)*s,0)+V(0,d*.0,0) for u in np.linspace(0,1,24)],[.028]*24,7)
    return [T.obj('rope')]
reg('bridge_rope',200,36,36)
def b_bridge_dangle(R):
    T=Tube();T.limb([pt(20-20+2*math.sin(u*5),u*64) for u in np.linspace(0,1,12)],[.026]*12,7);T.limb([pt(2+4*math.sin(u*4),70+u*28) for u in np.linspace(0,1,8)],[.02]*8,6);return [T.obj('rope'),put(K.bevel_box('pk',(.52,.34,.08),'woodx',.014),pt(-2,62),K.Ry(24)@K.Rz(20))]
reg('bridge_dangle',40,104,104)
# ---------- 石積み
def wall(R,x0,x1,z0,z1,keep,y=0.,t=.5,h=.36,w=(.45,.95),m='brick',bend=None,rough=.10,brk=None):
    """石を段々に積む。keep(x,z) が False の所は あき。bend(u,y,z)→位置 で丸い塔にする。目地は少しおくの暗い面。
    上が くずれている所（brk。高さ1m以上の壁は自動）は、段々のままにせず、ななめに割れた石と 小さな かけらで ぎざぎざにする"""
    vs=[];fs=[];mv=[];mf=[];B=bend or (lambda u,q,z:V(u,q,z))
    F=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
    def blk(V_,F_,a,b,c,d,g,y0,y1,j):
        k=len(V_)
        for yy in(y0,y1):
            for zz in(c+g,d-g):
                for xx in(a+g,b-g): V_.append(B(xx+R.uniform(-j,j),yy,zz+R.uniform(-j,j)))
        F_.extend(tuple(k+q for q in f) for f in F)
    def cut(V_,F_,ps,y0,y1):                                                   # 上が割れた石。ps＝前の面の点（左下・右下・右上 … 左上）
        k=len(V_);n=len(ps)
        for yy in(y0,y1): V_.extend(B(px_,yy+(R.uniform(-.05,.05) if yy==y1 else 0),pz) for px_,pz in ps)
        F_.append(tuple(range(k,k+n)));F_.append(tuple(range(k+n,k+2*n))[::-1]);F_.extend((k+q,k+n+q,k+n+(q+1)%n,k+(q+1)%n) for q in range(n))
    gx=np.arange(x0-.001,x1+.05,.05);zs_=np.arange(z0+.03,z1,.06);tp=np.array([max([z for z in zs_ if keep(min(x,x1),z)] or [z0-.3]) for x in gx]);full=tp>z1-.12;br=(z1-z0>1. if brk is None else brk) and bend is None and not full.all()
    if br:
        ph=[R.uniform(0,9) for _ in range(5)];T_=np.where(full,z1+.3,tp+.03);pad=np.pad(T_,9,mode='edge');ker=np.hanning(13);sm=np.convolve(pad,ker/ker.sum(),'same')[9:-9]
        nz=.13*np.sin(gx*2.3+ph[0])+.11*np.sin(gx*5.1+ph[1])+.075*np.sin(gx*11+ph[2])+.05*np.sin(gx*23+ph[3]);gap=tp<z0;sm=np.minimum(sm,T_+.22)+np.where(full,0,nz);sm=np.where(gap,z0-.3,sm);TP=lambda x: float(np.interp(x,gx,sm))
    z=z0
    while z<z1-.06:
        hh=min(h*R.uniform(.85,1.18),z1-z);zc=z+hh/2;xs=np.arange(x0,x1+.001,.03)
        on=[keep(x,zc) or (br and z<TP(x)-.02 and zc>np.interp(x,gx,tp)-.30) for x in xs] if br else [keep(x,zc) for x in xs];i=0
        while i<len(xs):
            if not on[i]: i+=1;continue
            j=i
            while j+1<len(xs) and on[j+1]: j+=1
            a,b=xs[i],xs[j]+.03;i=j+1;x=a if b-a>.3 or b-a>=x1-x0-.05 else b
            while x<b-.02:
                ww=R.uniform(*w)*(hh/h);e=x+ww if b-x-ww>.22 else b;f=R.uniform(0,rough)
                if br and min(TP(q) for q in np.linspace(x,e,6))<z+hh-.01:
                    nn=max(3,int((e-x)/.11));q=[(u,min(z+hh-.018,TP(u)+R.uniform(-.045,.045))) for u in np.linspace(e-.018,x+.018,nn)]
                    if max(v for _,v in q)>z+.07:
                        ps=[(x+.018,z+.018),(e-.018,z+.018)]+[(u,max(z+.035,v)) for u,v in q];cut(vs,fs,ps,y-f,y+t-R.uniform(0,.12));cut(mv,mf,[(x,z),(e,z)]+[(u,max(z+.01,v-.05)) for u,v in q],y+.045,y+t-.06)
                else: blk(vs,fs,x,e,z,z+hh,.018,y-f,y+t,.008);blk(mv,mf,x,e,z,z+hh,-.004,y+.045,y+t-.03,0)
                x=e
        z+=hh
    if not vs: return []
    o=K.obj('wl',vs,fs,m,False);b=o.modifiers.new('b','BEVEL');b.width=.045 if not br else .022;b.segments=2;b.limit_method='ANGLE';os=[o,K.obj('mo',mv,mf,'mortar',False)]
    if br:                                                                     # 割れ口に のこった 小さな石
        x=x0
        while x<x1:
            x+=R.uniform(.05,.17);q=float(np.interp(x,gx,full.astype(float)))
            if q>.5 or TP(x)<z0+.05: continue
            r=R.choice([.05,.07,.09,.12,.15])*R.uniform(.8,1.2);os.append(put(rock(R,r,m if m!='brick' else R.choice(['brick','brick','stone2'])),(x,y+R.uniform(.02,t*.9),TP(x)-r*.25),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-40,40))))
    return os
def cyl(cx,r,cy=0.): return lambda u,q,z:V(cx+math.sin(u/r)*(r-q),cy-math.cos(u/r)*(r-q),z)
def round_tower(R,cx,r,z0,z1,cy=0.,crown=True,keep=None,top=True):
    a=r*math.pi*.62;os=wall(R,-a,a,z0,z1,keep or(lambda x,z:True),0,.3,bend=cyl(cx,r,cy))
    if crown:
        rr=r+.13;os+=wall(R,-a*1.05,a*1.05,z1-.02,z1+.5,lambda x,z:True,0,.35,.25,bend=cyl(cx,rr,cy));os+=wall(R,-a*1.05,a*1.05,z1+.5,z1+.95,lambda x,z:(x/.42)%2<1.15,0,.3,.45,(.5,.6),bend=cyl(cx,rr,cy));os.append(put(K.lathe('tp',[(.001,0),(rr,0)],'dark',n=20),(cx,cy,z1+.5)))
    return os
def arch(R,cx,zs,r,y=0.,t=.5,w=.30,n=11,a0=0,a1=180,rz=1.,m='brick'):
    os=[]
    for i in range(n):
        a=math.radians(a0+(a1-a0)*i/n+1.2),math.radians(a0+(a1-a0)*(i+1)/n-1.2);rr=w*R.uniform(.95,1.12);f=R.uniform(.03,.09);vs=[]
        for yy in(y-f,y+t):
            for q in(r,r+rr):
                for b in a: vs.append(V(cx+math.cos(b)*q,yy,zs+math.sin(b)*q*rz))
        o=K.obj('vs',vs,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)],m,False);b=o.modifiers.new('b','BEVEL');b.width=.022;b.segments=2;os.append(o)
    return os
def arched(cx,zb,zs,r,x,z): return abs(x-cx)<r and z>zb and (z<zs or (x-cx)**2+(z-zs)**2<r*r)
def window(R,cx,zb,w,h,y=0.,lit=False,bend=None):
    """細い アーチ窓。うしろを暗く（lit なら明かり）"""
    r=w/2;zs=zb+h-r;os=arch(R,cx,zs,r,y,.2,.10,7);
    for s in(-1,1): os.append(box((.10,.24,h-r),'stone',(cx+s*(r+.05),y+.05,(zb+zs)/2),.015))
    os.append(box((w+.36,.3,.10),'stone',(cx,y+.01,zb-.05),.02));os.append(put(K.obj('wd',[V(-r,0,0),V(r,0,0)]+[V(math.cos(a)*r,0,h-r+math.sin(a)*r) for a in np.linspace(0,3.1416,9)],[tuple(range(11))],'lit' if lit else 'dark',False),(cx,y+.26,zb)))
    if lit: os+=[box((.025,.03,h),'dark',(cx,y+.2,zb+h/2),.004),box((w,.03,.025),'dark',(cx,y+.2,zb+h*.5),.004)]
    return os
def holes(ws): return lambda x,z: not any(arched(c,b-.02,b+h-w/2,w/2,x,z) for c,b,w,h in ws)
def ivy(R,x,z,n,L,y=-.05,sp=.22):
    vs=[];fs=[]
    for s in range(n):
        px=x+R.gauss(0,sp);pz=z+R.uniform(-.1,.15);l=L*R.uniform(.35,1.)
        while l>0:
            l-=.045;pz-=.045;px+=R.gauss(0,.03)
            for k in range(2): c=V(px+R.gauss(0,.05),y-R.uniform(.0,.10),pz+R.gauss(0,.03));a=R.uniform(0,6.28);u=V(math.cos(a),R.uniform(-.5,.5),math.sin(a))*.055;v=V(-math.sin(a),R.uniform(-.5,.2),math.cos(a))*.042;i=len(vs);vs+=[c-u,c+v,c+u,c-v];fs.append((i,i+1,i+2,i+3))
    return [K.obj('iv',vs,fs,'ivy',False)]
def banner(R,cx,z,w,h,y):
    nx,nz=10,24;vs=[V(cx-w/2+w*i/nx,y+.05*math.sin(i*1.3+j*.12)*(j/nz+.2)-.03,z-h*j/nz+(.16*(1-abs(i/nx*2-1))*(j==nz))) for j in range(nz+1) for i in range(nx+1)];o=K.obj('bn',vs,[(j*(nx+1)+i,j*(nx+1)+i+1,(j+1)*(nx+1)+i+1,(j+1)*(nx+1)+i) for j in range(nz) for i in range(nx)],'cloth')
    return [o,log(V(cx-w*.62,y,z+.02),V(cx+w*.62,y,z+.02),.03,.03,'iron'),box((.05,.03,h*.5),'goldy',(cx,y-.09,z-h*.45),.006),box((w*.56,.03,.05),'goldy',(cx,y-.09,z-h*.34),.006)]
def rubs(R,x0,x1,n,y=(-.5,-.15),r=(.10,.26)): return [put(rock(R,q:=R.uniform(*r),'stone2'),(R.uniform(x0,x1),R.uniform(*y),q*.35),K.Rz(R.uniform(0,360))) for _ in range(n)]
def grassline(R,x0,x1,y=-.35,n=26): return [put(tuft(R,int(n*(x1-x0)),(x1-x0)/2,.14,.26,0),((x0+x1)/2,y,0))]
def steps(ps): return lambda x,z: z<next((h for a,h in ps if x<a),0)
def beam(a,b,r=.09,m='wood',R=None): return log(a,b,r,r*.9,m,R)
def extra():
    rich('barkx',(.03,.018,.016),(.17,.115,.09),(.42,.31,.24),7,(.16,1,1),1.,.10,top=(.13,.17,.06),topk=.93)
    rich('woody',(.05,.026,.015),(.27,.16,.095),(.52,.35,.21),8,(1,.13,1),1.,.04,top=(.13,.15,.06),topk=.99)
    rich('brick',(.12,.11,.115),(.34,.32,.315),(.56,.53,.50),7,bump=1.,dist=.09,island=True,top=(.12,.16,.055),topk=.88)
    rich('mortar',(.03,.027,.027),(.07,.062,.06),(.11,.10,.095),8,bump=.6);rich('ivy',(.02,.035,.01),(.07,.11,.028),(.15,.20,.06),9,bump=.2);rich('cloth',(.10,.006,.008),(.28,.016,.02),(.42,.04,.035),6,bump=.3)
    rich('roof',(.035,.03,.045),(.11,.095,.13),(.21,.18,.23),9,(1,1,2.2),bump=1,dist=.05,crack=3.2);rich('goldy',(.20,.11,.03),(.55,.34,.10),(.8,.58,.25),8,bump=.3,rough=.45);glow('lit',(1,.40,.09),1.5)
P3.EXTRA=extra
def px(x,cx): return (x-cx)/PX
def b_ruin_wall(R):
    k=steps([(-2.45,1.05),(-2.0,1.5),(-1.45,1.75),(-1.0,1.2),(-.3,.95),(.2,1.25),(.9,1.5),(1.3,1.1),(1.7,.75),(2.1,.45),(2.45,.25)])
    return wall(R,-2.6,2.45,-.1,1.9,k,0,.5)+ivy(R,-1.7,1.6,7,1.1)+rubs(R,.2,2.4,7)+grassline(R,-2.6,2.6)
reg('ruin_wall',240,112,6)
def b_ruin_arch(R):
    zs=2.35;r=1.42
    def k(x,z):
        if abs(x)<r and (z<zs or x*x+(z-zs)**2<(r+.28)**2): return False
        return (abs(x)>1.42 and z<(4.75 if x<-1.9 else 3.4 if x>1.9 else 4.6 if x<0 else 3.9) and abs(x)<2.55) or (abs(x)<1.7 and z<(4.55 if x<.3 else 4.35-.35*(x-.3)) )
    os=wall(R,-2.5,2.5,-.1,5.0,k,0,.6)+arch(R,0,zs,r,-.04,.68,.30,15)
    for s in(-1,1): os.append(box((1.35,.8,.14),'stone',(s*1.95,.2,zs-.05),.025))
    return os+ivy(R,-2.0,4.5,8,2.2)+ivy(R,.25,4.1,5,1.0,-.08,.14)+ivy(R,2.1,3.2,6,1.2)+rubs(R,-2.5,-1.5,4)+rubs(R,1.4,2.5,5)+grassline(R,-2.6,-1.4)+grassline(R,1.4,2.6)
reg('ruin_arch',260,260,6)
def b_ruin_house1(R):
    W=[(-1.95,1.85,.72,1.05),(.88,1.85,.78,1.1)];h=holes(W)
    def k(x,z): return h(x,z) and z<(3.6 if x<-3. else 5.45-abs(x+.75)*1.12+(.12 if int(x*3)%2 else -.1)) and not(x>2.9 and z>1.6)
    os=wall(R,-4.0,3.9,-.1,5.5,k,0,.5)
    for c,b,w,hh in W: o=window(R,c,b,w,hh,-.02);os+=[q for q in o if q.name[:2]!='wd']
    os+=wall(R,-4.05,-3.2,-.1,3.7,lambda x,z:True,-.18,.3);os+=[beam(V(-3.1,-.32,3.35),V(2.7,-.34,2.45),.10,R=R),beam(V(-1.7,-.3,3.0),V(-.95,-.1,5.2),.07,R=R),beam(V(2.2,-.35,2.5),V(3.3,-.5,.1),.08,R=R),beam(V(.25,-.3,2.9),V(-.35,-.05,5.2),.07,R=R)]
    return os+ivy(R,-3.6,3.5,10,2.4,-.22)+ivy(R,-.1,5.0,8,1.9)+ivy(R,3.2,1.5,7,1.2)+rubs(R,-1.2,3.8,12)+grassline(R,-4.1,4.1)
reg('ruin_house1',380,280,6)
def b_ruin_house2(R):
    c=(.05,0,1.15,2.0);W=[(1.4,1.55,.72,.95)];h=holes(W)
    def k(x,z): return h(x,z) and not arched(.05,-1,1.35,.62,x,z) and z<(4.15 if x<-2.1 else 5.5-max(0,x+.9)*.95+(.12 if int(x*3)%2 else -.1) if x>-1.25 else 9) and not(x>1.85 and z>3.0)
    os=wall(R,-2.9,2.9,-.1,5.6,lambda x,z:k(x,z) and not(-2.1<x<-1.2 and z>5.2),0,.5)+arch(R,.05,1.35,.62,-.04,.5,.24,9)
    o=window(R,*W[0],-.02);os+=[q for q in o if q.name[:2]!='wd']
    os+=wall(R,-2.55,-1.45,-.1,7.25,lambda x,z:True,-.25,.9)+[box((1.4,1.2,.16),'stone',(-2.,.2,7.3),.03),box((1.3,1.1,.14),'stone',(-2.,.2,6.45),.03)]+wall(R,-2.35,-1.65,7.35,7.85,lambda x,z:x<-1.9 or z<7.6,-.1,.6)
    os+=wall(R,2.1,2.95,-.1,2.9,lambda x,z:True,-.15,.3)+[beam(V(-1.3,-.32,3.7),V(2.3,-.34,2.35),.09,R=R),beam(V(-.55,-.2,.3),V(.65,-.2,1.75),.065,R=R),beam(V(-.5,-.24,1.65),V(.6,-.24,.2),.065,R=R)]
    return os+ivy(R,-2.,5.9,9,2.8,-.3)+ivy(R,1.1,3.7,7,1.5)+rubs(R,1.3,2.9,7)+grassline(R,-3.1,3.1)
reg('ruin_house2',300,380,6)
def b_ruin_tower(R):
    X=lambda x:px(x,170);Z=lambda y:(594-y)/PX/CP;W=[(X(78),Z(150),.62,1.0),(X(104),Z(298),.78,1.22),(X(202),Z(462),.76,1.2)];h=holes(W)
    tp=lambda x:Z(40) if x<X(62) else (Z(85+(x-X(62))*PX*.95) if x<X(266) else Z(290))
    k=lambda x,z:h(x,z) and not arched(X(146),-1,Z(535),.78,x,z) and z<tp(x)+(.14 if int(x*3.1)%2 else -.12)
    D=.62;os=wall(R,X(20),X(318),-.1,Z(40),k,D,.5)
    for w in W: os+=window(R,*w,D-.02)
    os+=arch(R,X(146),Z(535),.78,D-.05,.5,.26,11)+[box((1.6,.1,3.),'dark',(X(146),D+.4,1.),.01)]
    os+=wall(R,X(14),X(62),-.1,Z(38),lambda x,z:True,-.1,.9)+wall(R,X(276),X(322),-.1,Z(292),lambda x,z:True,-.1,.9)
    for y,x0,x1 in((498,40,268),(338,40,268),(178,40,172)):
        z=Z(y);a,b=X(x0),X(x1);os+=[put(o,(0,0,z)) for o in planks(R,a,b,.34,(),-.45,D)]
        os+=[beam(V(a,-.38,z-.2),V(b,-.38,z-.2),.085,R=R)]+[beam(V(a+.3+i*(b-a-.6)/2,-.45,z-.13),V(a+.3+i*(b-a-.6)/2,D,z-.13),.06,R=R) for i in range(3)]
    return os+ivy(R,X(40),Z(70),12,4.,-.16)+ivy(R,X(298),Z(310),8,2.2,-.16)+ivy(R,X(150),Z(140),6,1.,D-.1)+rubs(R,X(215),X(320),9)+grassline(R,-3.7,3.7)
reg('ruin_tower',340,600,6)
def b_stone_bridge(R):
    cx=328;X=lambda x:px(x,cx);Z=lambda y:-(y-40)/PX/CP;ac,r=X(328),(540-116)/2/PX;zs=Z(300)
    sl=lambda x:Z(260)-(abs(x-ac)-(X(600)-ac))*0          # 外がわの ななめの線
    def k(x,z):
        if (abs(x-ac)<r and (z<zs or (x-ac)**2+(z-zs)**2*.94<(r+.02)**2)): return False
        o=abs(x-ac)-(r+60/PX);return o<0 or z>zs+o*(Z(120)-zs)/((328-272)/PX)*.55
    y=-.75;os=wall(R,X(0),X(656),Z(384),-.14,k,y,1.5)+arch(R,ac,zs,r,y-.05,1.6,.42,27,rz=1.03)
    os+=[box((.95,1.75,.14),'stone',(ac+s*(r+.68),0,Z(300)),.025) for s in(-1,1)]+[box((1.25,1.9,.16),'stone',(ac+s*(r+.68),0,Z(372)),.025) for s in(-1,1)]
    x=X(0)
    while x<X(654):                                                # 石だたみの床と、へりの石
        w=min(R.uniform(.5,.8),X(656)-x)
        for a,b in((-.86,-.5),(-.5,.1),(.1,.62),(.62,.95)): os.append(box((w-.02,b-a-.02,.16),'stone',(x+w/2,(a+b)/2,-.085+R.uniform(-.012,.006)),.022))
        x+=w
    def pk(x,z): i=int((x-X(0))*2.1);return z<(.85 if min(abs(x-X(c)) for c in(16,328,640))<.36 else(.12 if i in(5,6,11,17,18,24) else .40+.16*((i*7)%3)))
    os+=wall(R,X(0),X(656),-.02,.9,pk,.72,.28,.3,(.35,.6));return os+ivy(R,X(44),-.05,9,2.7,y-.06)+ivy(R,X(160),-.05,7,1.9,y-.06)+ivy(R,X(505),-.05,10,2.6,y-.06)+ivy(R,X(360),-.1,5,.7,y-.06)
reg('stone_bridge',656,380,340)
def b_castle_gatehouse(R):
    X=lambda x:px(x,208);Z=lambda y:(472-y)/PX/CP;c,r=X(207),124/PX;zs=Z(392)
    W=[(X(154),Z(236),.46,.84),(X(260),Z(236),.46,.84)];h=holes(W)
    k=lambda x,z:h(x,z) and not(abs(x-c)<r and (z<zs or ((x-c)/r)**2+((z-zs)/(46/PX))**2<1)) ;y=0.35
    os=wall(R,X(80),X(334),-.1,Z(122),k,y,.5)+arch(R,c,zs,r,y-.05,.6,.28,19,rz=46/124);[os.extend(window(R,*w,y-.02)) for w in W]
    os+=wall(R,X(84),X(330),Z(122),Z(98),lambda x,z:((x-X(84))/.37)%2<1.1,y-.12,.4,.5,(.5,.6))+[box((X(330)-X(84),.3,.14),'stone',(c,y,Z(152)),.03)]
    os+=wall(R,X(84),X(330),-.7,Z(330),lambda x,z:True,y+1.5,.3)                   # 通り道の おくの壁
    for x in(42,372): cc=X(x);ws=[(0,Z(210),.36,.9),(0,Z(340),.36,.9)];hh=holes(ws);os+=round_tower(R,cc,.92,-.1,Z(88),y+.25,keep=hh);[os.extend(put(o,(cc,y+.25-.92,0)) for o in window(R,*w,0)) for w in ws]
    os+=banner(R,c,Z(178),1.05,2.0,y-.1);return os+ivy(R,X(78),Z(125),11,3.4,y-.45)+ivy(R,X(300),Z(170),8,2.2,y-.06)+ivy(R,X(366),Z(120),11,2.8,y-.72)+rubs(R,X(5),X(75),5,(-.9,-.7))+grassline(R,-4.6,X(80),-.75)+grassline(R,X(332),4.6,-.75)
reg('castle_gatehouse',416,480,8)
def b_castle_front(R):
    X=lambda x:px(x,340);Z=lambda y:(712-y)/PX/CP;os=[];y=.4
    for x,t,r,lw in((236,150,.98,1),(484,105,.92,1),(636,195,.84,1)):                  # おくの塔（三角の屋根）
        cc=X(x);d=4.;w=[(0,Z(t+80),.42,.9)];os+=round_tower(R,cc,r,Z(330),Z(t),d,False,keep=holes(w));[os.extend(put(o,(cc,d-r,0)) for o in window(R,*q,0,True)) for q in w];os.append(put(K.lathe('rf',[(r*1.32,-.05),(r*1.28,.06),(r*.62,1.0),(.02,1.95),(.001,2.0)],'roof',n=26),(cc,d,Z(t))));os.append(put(K.lathe('kn',[(.001,0),(.03,.02),(.02,.35),(.07,.42),(.001,.5)],'goldy',n=8),(cc,d,Z(t)+1.92)))
    wl=[(X(298),Z(440),.50,1.0),(X(380),Z(440),.50,1.0)];wr=[(X(598),Z(412),.52,1.2),(X(660),Z(412),.52,1.2),(X(740),Z(412),.52,1.2)];lit={0,1,3}
    os+=wall(R,X(240),X(440),-.5,Z(305),holes(wl),y+.35,.5)+wall(R,X(510),X(802),-.1,Z(266),holes(wr),y,.5)+wall(R,X(118),X(170),-.1,Z(266),lambda x,z:True,y,.5)
    for i,w in enumerate(wl+wr): os+=window(R,*w,(y+.33) if i<2 else y-.02,i in lit)
    for a,b,t,yy in((240,440,305,y+.25),(510,802,266,y-.1),(114,170,266,y-.1)): os+=wall(R,X(a),X(b),Z(t)-.02,Z(t)+.62,lambda x,z,a=a:((x-X(a))/.44)%2<1.15,yy,.4,.62,(.55,.7));os.append(box((X(b)-X(a),.3,.14),'stone',((X(a)+X(b))/2,yy+.05,Z(t+46)),.03))
    os.append(box((X(802)-X(510),.3,.13),'stone',((X(802)+X(510))/2,y-.05,Z(456)),.03))
    for a,b in((520,552),(768,802)): os+=wall(R,X(a),X(b),-.1,Z(350),lambda x,z:True,y-.4,.5)+[put(box((X(b)-X(a)+.06,.55,.14),'stone',(0,0,0),.02),((X(a)+X(b))/2,y-.2,Z(346)),K.Rx(38))]
    os+=wall(R,X(112),X(245),-.1,Z(682),lambda x,z:True,y-1.1,.5)+wall(R,X(432),X(802),-.1,Z(682),lambda x,z:True,y-.75,.4)
    for x in(206,474): cc=X(x);ws=[(0,Z(332),.34,.95),(0,Z(580),.34,.95)];os+=round_tower(R,cc,.86,-.1,Z(240),y,keep=holes(ws));[os.extend(put(o,(cc,y-.86,0)) for o in window(R,*w,0)) for w in ws];os+=banner(R,cc,Z(370),.8,3.3,y-.98)
    return os+ivy(R,X(138),Z(280),14,5.4,y-.08)+ivy(R,X(452),Z(250),8,2.4,y-.9)+ivy(R,X(634),Z(310),9,3.,y-.1)+ivy(R,X(536),Z(460),9,3.2,y-.45)+rubs(R,X(555),X(650),7,(-.9,-.5))+grassline(R,X(112),X(245),-.9)+grassline(R,X(440),X(800),-.6)
reg('castle_front',800,720,8,340)
# ---------- 地下の柱
def flute(r,n=14): return lambda a:r*(1-.07*abs(math.cos(a*n/2)))
def b_column_mid(R):
    vs=[];N=84;zs=np.linspace(-.3,128/PX/CP+.3,14);r=.40
    for z in zs:
        for i in range(N): a=6.2832*i/N;q=r*(1-.10*abs(math.sin(a*8))**.6);vs.append(V(math.cos(a)*q,math.sin(a)*q,z))
    return [K.obj('cm',vs,[(j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i) for j in range(len(zs)-1) for i in range(N)],'stone')]
reg('column_mid',72,128,0)
def b_column_top(R): return [K.lathe('ct',[(.40,-.05),(.40,.18),(.46,.22),(.46,.30),(.42,.34),(.46,.55),(.62,.80),(.66,.86)],'stone',n=32),box((1.48,1.1,.22),'stone2',(0,0,.97),.04)]
reg('column_top',72,56,0)
def b_column_base(R): return [box((1.5,1.1,.24),'stone2',(0,0,.08),.04),box((1.24,1.0,.16),'stone2',(0,0,.28),.03),K.lathe('cb',[(.58,.34),(.63,.42),(.58,.50),(.48,.54),(.50,.60),(.53,.66),(.48,.72),(.42,.78),(.41,1.4)],'stone',n=32)]
reg('column_base',72,48,6)
P3.__dict__.update({k:v for k,v in globals().items() if k.startswith('b_')})
if __name__=='__main__': P3.main()
