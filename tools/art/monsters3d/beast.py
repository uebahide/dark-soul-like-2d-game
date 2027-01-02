"""四つ足の体（立体）：狼と墓守の大狼が使う。関節の場所は前の絵（tools/art/monsters/wolf.py・big_wolf.py）と同じ数字で決め、左右の奥行きを足す。
長さの単位は「前の絵の1ドット」で、U(m) をかけて立体の長さにする"""
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
from motion import flow,line,once,loop,bl,turning,LEAD
U=.0356
def vv(a,l): a=math.radians(a);return (math.sin(a)*l,math.cos(a)*l)
def ad(p,q): return (p[0]+q[0],p[1]+q[1])
def P3(p,s=0.): return V(p[0]*U,s*U,-p[1]*U)
WOLF=dict(fl=(7.,9.,4.6),bl=(8.6,8.6,6.2),fo=((12,1),(14,1)),bo=((-14,-1),(-12,-1)),pad=1.6,low=8.2,low2=8.2,rump=(-18,-3.4),loin=(-6,-2.6),chest=(7,-1.6),nb=(13,-3.6),nl=12.,tail=(5,5,5,4),tw=(2.9,3.7),hs=1.)
BIG=dict(fl=(8.,10.,3.4),bl=(9.,9.,6.6),fo=((13,1),(15.5,.4)),bo=((-15,0),(-12.6,0)),pad=1.5,low=8.6,low2=7.4,rump=(-19,-3.8),loin=(-6,-2.8),chest=(7,-1.),nb=(15,-4.6),nl=12.5,tail=(6,6,6,5),tw=(3.6,4.4),hs=1.22)
GND=(-.3,.75)      # 絵の中で、前足と後ろ足の下のはしが 同じ高さになるための ずれ（カメラが少し上から見ているぶん。下が＋）
def reach(p,y):
    """足先の高さを y にする（骨の長さはそのまま、関節の曲がる向きも そのまま）"""
    l=[math.dist(a,b) for a,b in zip(p,p[1:])];o=p[0];t=(p[3][0],y);m=sum(l)*.985;dy=y-o[1];dx=t[0]-o[0]
    if math.hypot(dx,dy)>m: dx=math.copysign(math.sqrt(max(0.,m*m-dy*dy)),dx);t=(o[0]+dx,y)
    q=list(p);to=lambda a,b,r:(a[0]+(b[0]-a[0])*r/max(1e-6,math.dist(a,b)),a[1]+(b[1]-a[1])*r/max(1e-6,math.dist(a,b)))
    for _ in range(60):
        q[3]=t;q[2]=to(q[3],q[2],l[2]);q[1]=to(q[2],q[1],l[1]);q[0]=o;q[1]=to(q[0],q[1],l[0]);q[2]=to(q[1],q[2],l[1]);q[3]=to(q[2],q[3],l[2])
        if abs(q[3][1]-y)+abs(q[3][0]-t[0])<.02: break
    return q
def ground(A,plant,snap=('walk','run','turn')):
    """地面にいる動きは 4本の足を地面につける。plant＝{動き: 秒→0〜1}（ない動きは そのまま）"""
    for n,(fps,l,qs) in A.items():
        if n in snap: A[n]=(fps,l,[dict(q,snap=1) for q in qs])
        elif n in plant: f=plant[n];A[n]=(fps,l,[dict(q,plant=f(i/fps) if callable(f) else f) for i,q in enumerate(qs)])
    return A
def joints(q,S):
    """前の絵と同じ計算 → 立体の関節"""
    pr=math.radians(q['pitch']);c,s=math.cos(pr),math.sin(pr);rot=lambda x,y:(x*c-y*s,x*s+y*c);a,b,d=S['fl'];e_,f_,g_=S['bl']
    def fleg(o,ak): an,k=ak;e=ad(o,vv(an*.5-16,a));w=ad(e,vv(an+4,b));return [o,e,w,ad(w,vv(an+k+2,d))]
    def bleg(o,ak): an,k=ak;n=ad(o,vv(an,e_));h=ad(n,vv(an+k,f_));return [o,n,h,ad(h,vv(an+k+46,g_))]
    L=[fleg(rot(*S['fo'][0]),q['f1']),fleg(rot(*S['fo'][1]),q['f2']),bleg(rot(*S['bo'][0]),q['b1']),bleg(rot(*S['bo'][1]),q['b2'])];low=max(l[3][1] for l in L)
    O=(q['x'],min(-S['pad']-low,-(S['low2'] if q.get('flat') else S['low']))+q['y']);T=lambda x,y:ad(O,rot(x,y));J={}
    w_=q.get('plant',0);far=[0.,0.]
    if w_>0:      # 足を地面につけて立つ：浮いている高さの平均だけ体を下げて、足ごとに ひざを曲げのばしする
        hs=[-S['pad']-(O[1]+l[3][1]) for l in L];O=(O[0],O[1]+min(sum(hs)/4,max(0.,-S['low']*.86-O[1]))*w_)
    sn=q.get('snap')
    for i,(n,sd) in enumerate((('fR',-1),('fL',1),('bR',-1),('bL',1))):
        p=[ad(O,z) for z in L[i]];h=-S['pad']-p[3][1];g=GND[i//2]*(w_ or (1 if sn else 0))
        if w_>0: h*=w_
        elif sn and 0<h<2.6: h*=1-max(0.,(h-1.1)/1.5)      # 歩く・走る：地面の近くの足は つける。運んでいる足だけ上がる
        else: h=0
        if w_>0 and sd>0: m_=(p[3][0]-far[i//2])*.91+2.5;p[3]=(p[3][0]+(6. if i<2 else -7.5)*w_*math.exp(-(m_/3.5)**2),p[3][1])      # むこう側の足が 画面で重なって 2本足に見えないように、前足は前へ・後ろ足は後ろへ ずらす
        if w_>0 or sn: p=reach(p,p[3][1]+h+g)
        if sd<0: far[i//2]=p[3][0]
        p=[(x,min(y,-1.25+max(0.,g))) for x,y in p];w=S['tw'][i//2]*sd;k=(1.,.95,.85,.85) if i<2 else (.95,1.05,.85,.85);J[n]=[P3(z,w*k[j]) for j,z in enumerate(p)]
    cv=q['curve'];J['rump']=P3(T(*S['rump']));J['loin']=P3(T(S['loin'][0],S['loin'][1]+cv));J['mid']=P3(T(.5,(S['loin'][1]+S['chest'][1])/2+cv*.8));J['chest']=P3(T(*S['chest']));J['nb']=P3(T(*S['nb']))
    an=math.radians(q['neck']);J['n1']=J['nb']+V(math.cos(an),0,-math.sin(an))*S['nl']*U;J['up']=V(math.sin(pr),0,math.cos(pr));J['fw']=V(math.cos(pr),0,-math.sin(pr))
    t=T(S['rump'][0],S['rump'][1]-.3);p=t;J['tail']=[P3(t)]
    for i,l in enumerate(S['tail']): p=ad(p,vv(q['tail']-18+i*7,l));p=(p[0],min(p[1],-1.1));J['tail'].append(P3(p,math.sin(q.get('sway',0)*.5+i*.5)*.5*i))
    J['Rh']=Rz(q.get('hy',-10))@Ry(q['head']);J['nk']=V(math.cos(an),0,-math.sin(an));J['nu']=V(math.sin(an),0,math.cos(an));return J
def bones(J,big=0):
    up=J['up'];r=lambda v:v*U;o=dict(hip=(J['rump'],J['loin'],up,r(4.)),loi=(J['loin'],J['mid'],up,r(3.4)),rib=(J['mid'],J['chest'],up,r(4.8)),che=(J['chest'],J['nb'],up,r(5.)),nk=(J['nb'],J['n1'],J['nu'],r(3.6)))
    for n in('fR','fL'): p=J[n];o[n+'0']=(p[0],p[1],V(1,0,.2),r(2.2));o[n+'1']=(p[1],p[2],V(1,0,.2),r(1.5));o[n+'2']=(p[2],p[3],V(1,0,.2),r(1.2));o[n+'3']=(p[3],p[3]+V(3*U,0,-.4*U),V(0,0,1),r(1.1))
    for n in('bR','bL'): p=J[n];o[n+'0']=(p[0],p[1],V(1,0,.2),r(3.4));o[n+'1']=(p[1],p[2],V(1,0,.2),r(1.6));o[n+'2']=(p[2],p[3],V(1,0,.2),r(1.1));o[n+'3']=(p[3],p[3]+V(3*U,0,-.4*U),V(0,0,1),r(1.1))
    t=J['tail']
    for i in range(len(t)-1): o['t%d'%i]=(t[i],t[i+1],V(0,0,1)+V(.3,0,0),r(1.6))
    return o
REST=dict(x=0,y=0,pitch=0,neck=-30,head=0,jaw=0,f1=(4,0),f2=(4,0),b1=(18,-46),b2=(18,-46),tail=-40,curve=0,sway=0)
class Beast:
    def __init__(s,S,m='fur',res=.012,ribs=7,more=None,furs=(),soft=.05,thin=1.):
        s.S=S;s.J=J=joints(REST,S);d=Sdf(1.4*U);u=U;c=lambda a,b,ra,rb,k=None:d.cap(a,b,ra*u,rb*u,k=None if k is None else k*u);T=lambda x,y,z=0:(J['loin']+(J['fw']*(x-S['loin'][0])-J['up']*(y-S['loin'][1]))*u+V(0,z*u,0));s.T=T
        # 胴：深い胸、えぐれた腹、ごつごつした腰
        big=S is BIG;g=1.14 if big else 1.
        d.ball(T(8,-.8*g),(8.6*u*g,4.3*u*g*thin,7.0*u*g),k=2*u).ball(T(13.5,-1),(4.8*u*g,3.9*u*g,6.2*u*g),k=2*u).ball(T(1,-1.8),(7*u,3.8*u*g*thin,5.0*u*g),k=2*u).ball(T(-6.5,-3.2),(6.5*u,2.5*u*g,2.7*u*g),k=2*u).ball(T(-14,-3),(5.8*u*g,3.9*u*g,4.5*u*g),k=2*u)
        c(J['nb'],J['n1'],4.9*g,3.2*g,2);c(T(11,-4),J['nb']+J['nk']*3*u,5.6*g,4.4*g,2)
        for i in range(13): p=T(13-i*2.5,-7.5*g+(1.7*math.sin(i/12*math.pi)));d.ball(p,(1.0*u,.75*u,1.1*u),k=.5*u,sub=0)
        s.ribs=[]
        for sd in(1,-1):
            for i in range(ribs): x=10.2-i*2.5;h=3.8*g-i*.10;s.ribs.append([T(x+.4,-5.6*g,sd*h*.62),T(x-.8,-3.4*g,sd*h*1.06),T(x-1.5,-.6,sd*h*1.16),T(x-1.2,(2.4-i*.5)*g,sd*h*1.02),T(x-.3,(4.6-i*.8)*g,sd*h*.66)])
            d.ball(T(-12,-6.4*g,sd*2.5*g),(2.2*u,.9*u,1.1*u),k=.7*u).ball(T(-8.5,-2.,sd*3.4),(3.0*u,1.*u,2.6*u),k=1.2*u,sub=1)
        for n,sd in(('fR',-1),('fL',1)):
            p=J[n];d.ball(p[0]+V(.0,-sd*.6*u,1.5*u),(3.3*u*g,1.9*u*g,5.2*u*g),k=1.2*u);c(p[0],p[1],2.6*g,1.75*g);c(p[1],p[2],1.7*g,1.0*g);c(p[2],p[3],.98*g,.95*g);d.ball(p[1]+V(-.5*u,0,0),1.55*u*g).ball(p[2],1.25*u*g)
        for n,sd in(('bR',-1),('bL',1)):
            p=J[n];d.ball(p[0]+V(-.6*u,-sd*.8*u,-1.*u),(4.6*u*g,2.2*u*g,5.4*u*g),k=1.3*u);c(p[0],p[1],3.1*g,1.8*g);c(p[1],p[2],1.7*g,.90*g);c(p[2],p[3],.95*g,.9*g);d.ball(p[1]+V(.6*u,0,0),1.65*u*g).ball(p[2]+V(-.5*u,0,.2*u),1.15*u*g)
        for n in('fR','fL','bR','bL'):
            f=J[n][3];L=1.0 if n[0]=='f' else .9
            d.cap(f,f+V(1.6*u,0,-.35*u),1.25*u*g,1.15*u*g,k=.6*u)
            for i in range(4): y=(-.95+i*.63)*u*g;d.cap(f+V(1.5*u,y*.8,-.35*u),f+V((3.4-abs(i-1.5)*.35)*u*L*g,y*1.25,-.65*u),.62*u*g,.52*u*g,k=.25*u,sub=0)
        t=J['tail'];
        for i,(a,b) in enumerate(zip(t,t[1:])): c(a,b,(1.7,1.6,1.4,1.0)[i],(1.6,1.4,1.0,.4)[i])
        if more: more(d,T,J)
        o=d.mesh('body',m,res);B=bones(J);s.skin=Skin('body',o,B,soft);s.parts=[s.skin]
        for f in furs:
            x,rt=tufts(o,**f)
            if len(rt): s.parts.append(Skin('fur',x,B,soft,rt))
        s.claws=[]
        for n in('fR','fL','bR','bL'):
            f=J[n][3]
            for i in range(4): y=(-.95+i*.63)*u*g;x=(3.4-abs(i-1.5)*.35)*u*g*(1. if n[0]=='f' else .9);o2=cone(f+V(x,y*1.25,-.45*u),f+V(x+1.5*u*g,y*1.3,-1.0*u),.42*u*g,'claw',5);s.parts.append(Skin('cl',o2,{k:v for k,v in B.items() if k==n+'3'},soft))
    def ribcage(s,m,r=.55):
        for p in s.ribs: s.add('rb',tube(curve(p,5),r*U,m,6),('hip','loi','rib','che'))
    def add(s,name,o,only=None):
        B=bones(s.J);s.parts.append(Skin(name,o,{k:v for k,v in B.items() if not only or k in only},.05))
    def put(s,q,on=True):
        J=joints(q,s.S);B=bones(J)
        if not on: B={k:(a-V(0,0,50),b-V(0,0,50),x,r) for k,(a,b,x,r) in B.items()}
        for p in s.parts: p.deform({k:B[k] for k in p.names})
        return J
HK=1.22
LEG4=('f1','f2','b1','b2')
def flat(q):
    """足の (ももの角度, ひざの角度) を、1つずつの数字にばらす（曲線でつなぐため）"""
    o={k:v for k,v in q.items() if k not in LEG4}
    for l in LEG4: o[l+'a'],o[l+'k']=q[l]
    return o
def pack_(q):
    o={k:v for k,v in q.items() if k[:2] not in LEG4 or len(k)==2}
    for l in LEG4: o[l]=(q[l+'a'],q[l+'k'])
    return o
BL=dict(neck=-.25,head=-.4,jaw=0,tail=-.7,sway=0,bell=-.5,arms=-.5)      # 首・しっぽは 体に おくれてついてくる
def bflow(ps,k,loop=False,lead=None): return [pack_(q) for q in flow([flat(p) for p in ps],k,loop,dict(BL,**(lead or {})))]
BT=dict(neck=-.015,head=-.03,hr=-.03,hy=-.03,tail=-.07,arms=-.05,bell=-.05)
def bline(keys,t):
    """keys＝[(秒, コマの数字)…]"""
    ks=[(a,flat(q)) for a,q in keys];return pack_(line(ks,min(max(t,ks[0][0]),ks[-1][0]),BT))
def muzzle(b):
    """むき出しの鼻の骨と、まわりの肉"""
    u=U;m=Sdf(.5*u).cap(b(4.9,0,1.7),b(12.2,0,.75),1.75*u,1.05*u).ball(b(5.6,0,1.6),b(1.9,2.1,1.35));n=Sdf(.5*u).cap(b(6.0,0,1.95),b(12.3,0,1.02),1.50*u,.98*u).ball(b(5.7,0,2.2),b(1.5,1.45,1.0))
    for g in(1,-1): n.ball(b(11.4,g*.95,1.35),b(1.3,.45,.5),k=.2*u,sub=1).cap(b(6.2,g*1.3,1.6),b(11,g*1.1,.2),.5*u,.45*u,k=.3*u)
    n.cap(b(6.4,0,3.5),b(11.6,0,2.05),.12*u,.10*u,k=.15*u,sub=1);return [m.mesh('mt','mouth',.18*u),n.mesh('mz','tooth',.15*u)]
# ---------- 頭（x＝鼻の向き、単位は U） ----------
def head(A,big=0,skin='fur',dark='dfur'):
    u=U;b=lambda *v:V(*v)*u;s=Sdf(.9*u);E={}
    s.ball(b(-1,0,.9),b(4.1,3.3,3.7)).ball(b(2.2,0,.6),b(3.6,2.9,3.1)).cap(b(4.6,0,.3),b(12.0,0,-.3),2.0*u,1.35*u,k=1.2*u).ball(b(12.3,0,-.1),b(1.4,1.25,1.25))
    for g in(1,-1):
        s.ball(b(4.3,g*2.05,1.6),b(1.45,1.0,1.0),k=.3*u,sub=1).cap(b(1.6,g*1.5,3.5),b(5.4,g*1.3,2.6),.95*u,.8*u,k=.5*u).ball(b(1.4,g*2.7,-.6),b(2.6,.9,2.0)).ball(b(7.0,g*1.9,-.5),b(2.6,.6,.7),k=.5*u,sub=1)
        for i in range(3): s.cap(b(8+i*1.3,g*1.55,.9),b(7.6+i*1.3,g*1.75,-.6),.22*u,.22*u,k=.2*u)
    o=[s.mesh('head',skin,.20*u),Sdf().ball(b(13.2,0,.35),b(.85,.95,.75)).mesh('nose','dark',.15*u)]
    for g in(1,-1):
        o+= [Sdf().ball(b(4.3,g*2.05,1.55),b(1.1,.8,.72)).mesh('d','dark',.15*u),]
        ey=lambda m:Sdf().ball(b(4.6,g*2.42,1.62),b(.60,.50,.48)).mesh('e',m,.1*u)
        if big: E.setdefault('eye',[]).append(ey('eye'));E.setdefault('eyr',[]).append(ey('eyr'))
        else: o.append(ey('eye'))
        e=Sdf(.4*u).cap(b(-2.2,g*1.9,3.2),b(-4.2,g*3.1,8.8),1.75*u,.25*u,sq=(1,.45,1)).cap(b(-1.6,g*2.5,3.6),b(-3.5,g*3.5,7.6),1.0*u,.2*u,k=.2*u,sub=1);o.append(e.mesh('ear',dark,.16*u))
        for x,l,r in((3.6,1.1,.36),(4.8,1.2,.36),(6.1,1.1,.36),(7.4,1.2,.36),(8.8,1.1,.34),(10.9,2.9,.48),(12.2,1.3,.30)): y=g*(1.75-.07*x+(.15 if x<6 else 0));o.append(cone(b(x,y,-.75),b(x-.1,y*1.02,-.75-l),r*u,'tooth',5))
    s=Sdf(.4*u).ball(b(6.8,0,-1.15),b(5.4,1.35,.32));o.append(s.mesh('pal','mouth',.16*u))
    if big: o+=muzzle(b)
    A('head',*o,k=HK if big else 1.)
    for n,l in E.items(): A(n,*l,k=HK)
    j=Sdf(.6*u)
    for g in(1,-1): j.cap(b(-1,g*2.3,-.3),b(8.6,g*.75,-.9),1.15*u,.72*u)
    j.cap(b(8.4,-.6,-.9),b(8.4,.6,-.9),.8*u,.8*u).ball(b(3.5,0,-1.1),b(3.6,1.8,.8));o=[j.mesh('jaw',skin,.18*u),Sdf().ball(b(4.4,0,-.32),b(4.2,1.25,.4)).mesh('mo','mouth',.15*u),Sdf(.3*u).ball(b(4.6,0,.08),b(3.4,.8,.38)).mesh('tg','tongue',.14*u)]
    for g in(1,-1):
        for x,l in((2.6,.9),(3.8,1.),(5.0,1.),(6.2,.9),(8.3,2.3),(9.1,.8)): y=g*(2.0-.155*x);o.append(cone(b(x,y,-.25),b(x,y,-.25+l),(.45 if l>2 else .33)*u,'tooth',5))
    A('jaw',*o,k=HK if big else 1.)
def put_head(T,J,q,k=1.,jaw=44.): R=J['Rh']@Rx(q.get('hr',0));p=J['n1']+R@V(0,0,.0);T['head']=(p,R);T['jaw']=(p+R@(V(1,0,-1.5)*U*k),R@Ry(q['jaw']*jaw))
