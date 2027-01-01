"""肉のある人の形（立体）：止まった姿勢で体を1つの形にして、関節に合わせて曲げる。弓兵・這いずる屍・オーク・トロールが使う"""
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
def bones_of(J,h,R=None):
    """関節 → 皮を動かす骨（a,b,x向き,太さ）"""
    R=R or {};o={};r=lambda k,d:R.get(k,d);Rp,Rc,pel,C=J['Rp'],J['Rc'],J['pel'],J['C']
    for s in 'LR':
        a,k,n,Rf=J['leg'+s];x=J['legx'+s];o['th'+s]=(a,k,x,r('th',.07));o['sh'+s]=(k,n,x,r('sh',.05));o['ft'+s]=(n,n+Rf@V(.14,0,-.05),Rf@V(0,0,1),r('ft',.03))
        S,e,H=J['arm'+s];out=norm(np.cross(e-S,Rc@V(0,1,0))+V(1e-3,0,0));
        if np.linalg.norm(np.cross(e-S,Rc@V(0,1,0)))<.05: out=Rc@V(1,0,0)
        o['ua'+s]=(S,e,out,r('ua',.05));o['fa'+s]=(e,H,out,r('fa',.04))
    o['pel']=(pel+Rp@V(0,0,-.10),pel+Rp@V(0,0,.06),Rp@V(1,0,0),r('pel',.12));o['bel']=(pel+Rp@V(0,0,.06),C+Rc@V(0,0,.06),norm(Rp@V(1,0,0)+Rc@V(1,0,0)),r('bel',.11));o['che']=(C+Rc@V(0,0,.06),C+Rc@V(0,0,.34),Rc@V(1,0,0),r('che',.14))
    o['nk']=(C+Rc@V(0,0,.36),J['neck']+J['Rh']@V(0,0,.06),norm(Rc@V(1,0,0)+J['Rh']@V(1,0,0)),r('nk',.05));return o
REST=dict(lean=0,lF=4,kF=-6,lB=4,kB=-6,loF=9,loB=9,aF=6,eF=8,aB=6,eB=8,oF=48,oB=48,pF=44,pB=44,fF=0,fB=0)
class Man:
    def __init__(s,h,shape,m,res=.011,R=None,soft=.045,rest=None,fur=None):
        """shape(sdf, J)＝止まった姿勢の関節から、肉をもる"""
        s.h=h;s.R=R;s.J=J=hum(dict(REST,**(rest or {})),h);d=Sdf(.03);shape(d,J);o=d.mesh('body',m,res);s.skin=Skin('body',o,bones_of(J,h,R),soft);s.fur=None
        if fur: f,rt=tufts(o,**fur);s.fur=Skin('fur',f,bones_of(J,h,R),soft,rt)
    def put(s,J,on=True):
        b=bones_of(J,s.h,s.R)
        if not on: b={k:(a-V(0,0,50),c-V(0,0,50),x,r) for k,(a,c,x,r) in b.items()}
        s.skin.deform(b)
        if s.fur: s.fur.deform(b)
def limb(d,J,ua=(.055,.045),fa=(.05,.034),th=(.095,.062),sh=(.062,.040),calf=.02,bi=.012,foot=1.,sd=None,k=.02):
    """うで・足の肉"""
    for s,g in(('L',1),('R',-1)):
        a,e,H=J['arm'+s];u=norm(e-a);f=norm(H-e);d.cap(a,e,ua[0],ua[1]);d.cap(e,H,fa[0]*.95,fa[1]);d.ball(a+u*.10+V(.012,0,0),(ua[0]+bi,ua[0]+bi*.6,ua[0]+.03)).ball(e+f*.07,fa[0]+bi*.5)
        if sd: d.ball(a+V(0,g*.005,.0),sd)
        p,q,n,Rf=J['leg'+s];u=norm(q-p);f=norm(n-q);d.cap(p,q,th[0],th[1]);d.cap(q,n,sh[0],sh[1]);d.ball(p+u*.14+V(.02,0,0),(th[0]+.012,th[0]+.006,.13));d.ball(q+f*.12+V(-.022,0,0),(sh[0]+calf*.4,sh[0]+calf*.3,.10));d.ball(q+V(.016,0,0),sh[0]*.92)
        z=.085;d.cap(n+V(-.02,0,-z+.032*foot),n+V(.13*foot,0,-z+.022*foot),.036*foot,.024*foot);d.cap(n,n+V(.05*foot,0,-z*.55),sh[1]*1.05,.034*foot);d.ball(n+V(-.035*foot,0,-z+.034*foot),.034*foot)
        for i in range(4): y=(-.030+i*.020)*foot;d.cap(n+V(.12*foot,y,-z+.020*foot),n+V((.185-abs(i-(2.2 if g<0 else .8))*.012)*foot,y*1.25,-z+.012*foot),.0145*foot,.010*foot,k=.008)
def hand(m,claw=None,grip=0,k=1.,th=.014,cl=.05,res=.005):
    """手（z＝指の向き、x＝てのひらの向き）。grip 1＝にぎる、0＝つかみかかる、-1＝のばす"""
    s=Sdf(.012).ball((0,0,.035),(.026,.044,.046)).cap((0,0,-.03),(0,0,.03),.028,.032)
    o=[]
    for i,y in enumerate((-.033,-.011,.011,.033)):
        L=(.9,1.05,1.,.85)[i]
        if grip==1: p=[(.0,y,.07),(.014,y*1.05,.105),(.048,y*1.05,.100),(.052,y,.062)]
        elif grip==0: p=[(0,y,.07),(.004,y*1.5,.07+.045*L),(.026,y*1.8,.07+.085*L),(.060,y*1.9,.07+.105*L)]
        else: p=[(0,y,.07),(.002,y*1.3,.07+.05*L),(.008,y*1.5,.07+.095*L),(.020,y*1.6,.07+.135*L)]
        for a,b,r in zip(p,p[1:],(th,th*.95,th*.8)): s.cap(a,b,r,r*.9,k=.007)
        if claw and grip<1: e=V(*p[-1]);d=norm(e-V(*p[-2]));o.append(cone(e-d*.01,e+d*cl*.75+V(cl*.5,0,-.0),th*.72,claw,7))
    p=[(.01,-.035,.02),(.03,-.055,.045),(.05,-.05,.075)] if grip<1 else [(.01,-.035,.02),(.040,-.040,.05),(.056,-.018,.075)]
    for a,b in zip(p,p[1:]): s.cap(a,b,th*1.1,th*.9,k=.008)
    if claw and grip<1: o.append(cone(p[-1],V(*p[-1])+V(.03,0,.03),th*.7,claw,7))
    return [s.mesh('hand',m,res)]+o
def put_hands(T,J,names=('hdR','hdL'),pal=None):
    """手を腕の先に置く。pal＝てのひらの向き（右, 左）"""
    for s,n,i in(('R',names[0],0),('L',names[1],1)):
        f=norm(J['hf'+s]);p=V(*pal[i]) if pal else V(.3,(1 if s=='R' else -1),-.2);p=p-f*(p@f);T[n]=(J['arm'+s][2],frame(f,p))
def reach(J,s,tg,h,pole=(-.3,0,-1)):
    """手を tg へ（ひじは pole の向きに曲げる）"""
    S,_,_=J['arm'+s];e,H=K.ik(S,V(*tg),h['ua'],h['fa'],V(*pole));J['arm'+s]=(S,e,H);J['hf'+s]=norm(H-e);return J
def wraps(name,J,seg,us,r,m,w=.012,seed=0):
    """うで・すねに巻いた布ひも"""
    a,b=seg;ax=norm(b-a);F=frame(ax,V(1,.1,.1));rs=np.random.RandomState(seed)
    vs=[];n=10;fs=[]
    for i,u in enumerate(us):
        t=rs.randn()*.25;c=a+(b-a)*u;rr=r[0]*(1-u)+r[1]*u
        for z in(-w,w):
            for j in range(n): q=2*math.pi*j/n;vs.append(c+F@V(math.cos(q)*rr,math.sin(q)*rr,z+math.cos(q)*t*rr*.9))
        k=i*2*n;fs+=[(k+j,k+(j+1)%n,k+n+(j+1)%n,k+n+j) for j in range(n)]
    dyn(name,vs,fs,m,.010)
def drape(name,man,m,names,rows,a0,a1,N=17,off=.022,hang=.9,hem=None,th=.010,ax=0.,far=1.5):
    """体の前にかけた布・皮（エプロンなど）。rows＝上から下の高さ（止まった姿勢の z）、a0..a1＝前を0とした角度。下へ行くほど、上のふくらみから まっすぐ たれる"""
    from mathutils.bvhtree import BVHTree
    o=man.skin.o;me=o.data;t=BVHTree.FromPolygons([tuple(v) for v in man.skin.v],[tuple(p.vertices) for p in me.polygons]);vs=[];last=np.zeros(N)
    for i,z in enumerate(rows):
        for j in range(N):
            a=math.radians(a0+(a1-a0)*j/(N-1));d=V(math.cos(a),math.sin(a),0);h=t.ray_cast(tuple(V(ax,0,z)+d*far),tuple(-d),far);r=np.linalg.norm(V(*h[0])-V(ax,0,z)) if h[0] is not None else 0;r=max(r,last[j]*hang);last[j]=r
            zz=z-(hem[j%len(hem)] if hem and i==len(rows)-1 else 0);vs.append(V(ax,0,zz)+d*(r+off))
    return skin_part(name,man,vs,[(i*N+j,i*N+j+1,(i+1)*N+j+1,(i+1)*N+j) for i in range(len(rows)-1) for j in range(N-1)],m,names,th)
def skin_part(name,man,vs,fs,m,names,th=0):
    o=K.obj(name,vs,fs,m)
    b=bones_of(man.J,man.h,man.R);s=Skin(name,o,{k:b[k] for k in names},.06)
    if th: K.solid(o,th)
    return s
def spot(man,a,z,rx,rz,off=.03,n=10,ax=0.):
    """体の表面に はった丸（あな・しみ）の点と面"""
    from mathutils.bvhtree import BVHTree
    t=BVHTree.FromPolygons([tuple(v) for v in man.skin.v],[tuple(p.vertices) for p in man.skin.o.data.polygons]);vs=[]
    for i in range(n+1):
        q=2*math.pi*i/n;e=0 if i==n else 1;aa=math.radians(a+math.degrees(rx*math.cos(q)*e/.3));zz=z+rz*math.sin(q)*e;d=V(math.cos(aa),math.sin(aa),0);h=t.ray_cast(tuple(V(ax,0,zz)+d*1.5),tuple(-d),1.5);r=np.linalg.norm(V(*h[0])-V(ax,0,zz)) if h[0] is not None else .2;vs.append(V(ax,0,zz)+d*(r+off))
    return vs,[(i,(i+1)%n,n) for i in range(n)]
