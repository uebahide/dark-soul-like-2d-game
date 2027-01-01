# 人面鴉（立体）：人の顔の皮をかぶった、大きなカラス。足は、やせた人の手。動きの数字は tools/art/monsters/crow.py の物をそのまま使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import hand
from m3 import *
from motion import tl,gloop,gline,turning
U=.0356;KS=1.;SIZE=(96,88,44.8,48);KIT=Kit();G={}
b=lambda *v:V(*v)*U
def leaf(vs,fs,p,d,n,L,w):
    """羽1枚：p から d の方へ。n＝面の向き"""
    d=norm(d);s=norm(np.cross(n,d));n=norm(np.cross(d,s));k=len(vs)
    for u,a,h in((0,.35,0),(.3,.9,.10),(.65,1.,.10),(.9,.62,.03)): vs+=[p+d*L*u+s*w*a-n*h*w,p+d*L*u+n*h*w*1.6,p+d*L*u-s*w*a-n*h*w]
    vs.append(p+d*L-n*.05*L)
    for i in range(3): q=k+i*3;fs+=[(q,q+1,q+4,q+3),(q+1,q+2,q+5,q+4)]
    fs+=[(k+9,k+10,k+12),(k+10,k+11,k+12)]
def build():
    u=U
    for i,(a,c) in enumerate((((.050,.052,.078),(.022,.022,.034)),((.082,.085,.125),(.035,.036,.055)),((.032,.032,.046),(.014,.014,.02)))): mat('fe%d'%i,a,c,.36,.35,14,ao=.04,lo=.35,hi=.6)
    mat('skin',(.44,.36,.255),(.19,.145,.095),.55,.6,16,ao=.05,aod=.9);mat('hnd',(.32,.265,.19),(.12,.095,.065),.6,.5,16,ao=.05);mat('nail',(.06,.045,.04),(.03,.02,.02),.35,0,ao=0);mat('beak',(.070,.058,.054),(.028,.022,.022),.28,.4,14,ao=.03);mat('meat',(.28,.035,.030),(.10,.012,.012),.3,.3,20,ao=.02)
    mat('dark',(.010,.006,.007),(.004,.003,.003),.6,0,ao=0);mat('eye',(1.,.50,.06),emit=5.);mat('hair',(.022,.017,.021),(.010,.008,.010),.45,.2,ao=0);mat('thr',(.10,.065,.05),(.05,.03,.03),.7,0,ao=0);mat('blood',(.18,.014,.012),(.08,.006,.006),.3,.2,20,ao=0)
    s=Sdf(1.5*u).ball(b(-3,0,-.2),b(7.,4.9,5.4)).ball(b(4,0,.8),b(6.0,5.0,5.4)).ball(b(-9,0,-.4),b(3.6,2.6,2.6)).cap(b(6,0,2.2),b(11,0,5.4),4.4*u,3.7*u);o=s.mesh('bd','fe2',.3*u);P=[o]
    for i,(c,sd) in enumerate(((230,1),(190,2),(150,3))): P.append(tufts(o,'fe%d'%i,c,lambda p:4.4*u if p[0]<7*u else 3.0*u,lambda p,n:V(-1,0,-.12) if p[0]<6*u else V(-.8,0,-.7),w=1.05*u,lift=.24,seed=sd,tries=30,jit=.2)[0])
    # 尾羽（ぼろぼろ）
    for i in range(7): vs,fs=[],[];a=math.radians((i-3)*9);leaf(vs,fs,b(-8.6,(i-3)*.5,.2+.25*(i%2)),V(-math.cos(a),math.sin(a),-.06),V(0,0,1),(15,19,17,21,18,20,14)[i]*u,1.55*u);P.append(K.obj('tl',vs,fs,'fe%d'%(i%3)))
    KIT.add('body',*P)
    # 頭：カラスの頭に、人の顔の皮をぬいつけた
    s=Sdf(1.0*u).ball(b(-.9,0,0),b(4.3,4.0,4.5));o=s.mesh('hb','fe2',.25*u);P=[o,tufts(o,'fe0',90,lambda p:3.6*u,lambda p,n:V(-1,0,-.35),w=.9*u,lift=.45,tries=40,where=lambda p,n:p[0]<1.2*u)[0],tufts(o,'fe1',60,lambda p:3.2*u,lambda p,n:V(-1,0,-.35),w=.8*u,lift=.5,seed=5,tries=40,where=lambda p,n:p[0]<1.2*u)[0]]
    f=Sdf(.7*u).ball(b(.9,0,.9),b(3.6,3.7,4.3)).ball(b(1.3,0,-2.7),b(2.6,2.7,2.7)).cap(b(4.15,-2.0,2.7),b(4.15,2.0,2.7),.75*u,.75*u,k=.6*u)
    for g in(1,-1): f.ball(b(4.3,g*1.75,1.5),b(1.5,1.15,1.05),k=.35*u,sub=1).ball(b(3.0,g*2.6,-.6),b(1.3,1.0,1.2),k=.6*u).ball(b(3.2,g*2.3,-2.6),b(1.0,.8,1.3),k=.6*u,sub=1)
    f.cap(b(3.4,-1.5,-3.5),b(3.4,1.5,-3.5),.55*u,.55*u,k=.4*u);P.append(f.mesh('fc','skin',.19*u))
    for g in(1,-1):
        P+=[Sdf().ball(b(3.55,g*1.75,1.5),b(1.05,1.1,1.0)).mesh('d','dark',.17*u),Sdf().ball(b(4.15,g*1.80,1.45),.50*u).mesh('e','eye',.12*u),tube(curve([b(4.35,g*1.9,.7),b(4.25,g*2.0,-.8),b(3.75,g*1.9,-2.6)]),np.linspace(.26*u,.12*u,13),'blood',5)]
        for i in range(6): z=3.8-i*1.35;x=1.0-abs(i-2)*.25;r=(3.75,3.95,3.9,3.5,3.0,2.5)[i];P.append(tube([b(x-.9,g*(r-.1),z+.2),b(x,g*(r+.25),z),b(x+.9,g*(r-.05),z-.1)],.15*u,'thr',4))
    P.append(tube(curve([b(3.2,-3.0,3.4),b(3.9,-1.2,4.0),b(3.8,.6,4.3)]),.10*u,'thr',4))
    bk=Sdf(.5*u).cap(b(3.9,0,.3),b(8.0,0,-.3),1.75*u,1.25*u).cap(b(8.0,0,-.3),b(12.4,0,-2.4),1.2*u,.32*u);P.append(bk.mesh('bk','beak',.2*u));KIT.add('head',*P)
    KIT.add('jaw',Sdf(.4*u).cap(b(0,0,0),b(4.2,0,-.2),1.15*u,.8*u).cap(b(4.2,0,-.2),b(7.6,0,-.7),.8*u,.25*u).mesh('jw','beak',.2*u),Sdf().ball(b(2.8,0,.75),b(3.4,.75,.35)).mesh('tg','meat',.16*u))
    for n in('ftR','ftL'): KIT.add(n,*hand('hnd','nail',0,th=.014,cl=.055),k=1.12)
    KIT.add('only',*[K.obj('f',*lf,m) for lf,m in((one_leaf(18,2.3),'fe1'),)],tube([b(-1,0,.3),b(8,0,.55),b(16,0,.2)],[.35*u,.28*u,.1*u],'hnd',5))
def one_leaf(L,w): vs,fs=[],[];leaf(vs,fs,b(0,0,0),V(1,0,0),V(0,0,1),L*U,w*U);return vs,fs
def wing(n,g,S,R,q):
    """つばさ：sp＝ひらき（0でたたむ）、wing＝上げ下げの角度"""
    sp=max(0,min(1,q['sp']));e=sp*sp*(3-2*sp);w=math.radians(-66+(q['wing']+(6 if g>0 else 0)+66)*min(1,sp*1.9));mx=lambda a,c:V(*a)*(1-e)+V(*c)*e
    dr=q['wing']/60.*.45*e;out=V(-.25*e-max(0,dr)*.35,g*math.cos(w),math.sin(w));out=norm(out);bk=norm(V(-1,0,-.10+.06*dr)-out*(V(-1,0,-.10)@out));nn=np.cross(bk,out)*g
    P=lambda s,c:S+R@((out*s+bk*c)*U);el=mx((1.,5.,0),(6.,3.2,0));wr=mx((1.4,-1.6,0),(12.5,.2,0));tp=mx((1.6,4.6,0),(17.5,1.6,0));N=R@nn;dv=lambda a:R@(out*math.cos(a)+bk*math.sin(a))
    F=[([],[]) for _ in range(3)];add=lambda i,p,a,L,w_,h:leaf(*F[i%3],p+N*h*U,dv(a)+N*-.05,N,L*U,w_*U)
    for i in range(9): u=i/8;p=wr*(1-u)+tp*u;add(i,P(p[0],p[1]),math.radians((88-u*3)*(1-e)+(74-u*66)*e),(13.5+5.5*math.sin(u*2.2+.3))*(.9+.1*e),1.75,.10*i)
    for i in range(8): u=i/7;p=el*u+wr*(1-u) if i<5 else el*(1-(i-4)/3.5);add(i+1,P(p[0],p[1]),math.radians(90*(1-e)+(78+u*16)*e),12.5-u*1.5,1.9,.25+.06*i)
    for i in range(10): u=i/9;p=tp*(1-u/.3)+wr*(u/.3) if u<.3 else wr*(1-(u-.3)/.35)+el*((u-.3)/.35) if u<.65 else el*(1-(u-.65)/.35);add(i+2,P(p[0],p[1]),math.radians(90*(1-e)+(60+u*30)*e),7.5,1.75,.9)
    for i in range(10): u=i/9;p=tp*(1-u/.3)+wr*(u/.3) if u<.3 else wr*(1-(u-.3)/.35)+el*((u-.3)/.35) if u<.65 else el*(1-(u-.65)/.35);add(i,P(p[0],p[1]-.6),math.radians(90*(1-e)+(64+u*26)*e),4.6,1.5,1.35)
    for i in range(3): dyn(n+str(i),*F[i],'fe%d'%i,.004)
    tubes(n+'arm',[P(0,0)+N*.3*U,P(el[0],el[1])+N*.4*U,P(wr[0],wr[1])+N*.5*U,P(tp[0],tp[1])+N*.4*U],[1.9*U,1.6*U,1.3*U,.5*U],'fe2')
def draw(q):
    if q.get('only'):
        KIT.put({'only':(b(-8,0,0),Rz(K.CAMYAW)@Rx(62))})
        for o in DYN.values(): o.location=(0,0,-50)
        return
    R=Ry(q['pitch']);O=V(q['x']*U,0,-q['y']*U);B=lambda x,y,z:O+R@b(x,y,z);T={'body':(O,R)};h=q['hd']+q['pitch']*.35;n=B(9,0,4);c=n+b(3.2,0,3.4);Rh=Rz(-26)@Ry(h)
    if abs(q['pitch'])>90: c=n+R@b(2.6,0,2.6);Rh=Rz(-26)@Ry(q['pitch']*.55+q['hd'])
    T['head']=(c,Rh);T['jaw']=(c+Rh@b(3.6,0,-1.5),Rh@Ry(3+q['jaw']*30));l=q['leg']
    for nm,g in(('ftR',-1),('ftL',1)):
        s=B(-1.5,g*2.3,-4.6);k=s+b(-2+l,g*.3,-(3+l*3));f=k+b(3.4-(1-l)*5,g*.2,-(2+l*4.4));tubes('lg'+nm,[s,s*.4+k*.6,k,k*.5+f*.5,f],[1.7*U,1.3*U,.95*U,.8*U,.75*U],'hnd');d=norm(V(.35-q['grab']*.1,g*.05,-1));T[nm]=(f-d*.012,frame(d,V(-1 if q['grab']>.7 else 1,0,.3)))
    KIT.put(T);wing('wR',-1,B(3,-3.4,3.0),R,q);wing('wL',1,B(3,3.4,3.0),R,q)
    for i in range(9):
        a=math.radians(60+i*30);o=c+Rh@b(1.6*math.cos(a)*1.+.2,3.0*math.sin(a),4.3-.3*abs(i-4)*.3);fr=i in(0,8);t=q['wing']*.02+i
        strip('h%d'%i,o,Rh@V(-math.sin(a),math.cos(a),0),lambda u:V(0,0,-1)+(Rh@V(math.cos(a),math.sin(a),0))*.9*(1-u)**2+V(-.55*u,0,0)+V(.15*math.sin(t+u*3),0,0),.55*U,(13,15,11,16,14,12,16,13,12)[i]*(.5 if fr else .85)*U,'hair',i,th=.008,tear=.5)
def frames():
    O=old('crow');Q=O.Q;F=O.fly;P=O.perch;c0,c1=O.caw;d0,d1=O.dive;s0,s1,s2=O.stuck;A={};LG=dict(hd=.03,leg=.05,jaw=.01,y=.02);w=lambda q,**o:dict(q,**o)
    A['idle']=gloop(F,18,33,dict(hd=.06,leg=.10,y=.05,pitch=.04))
    # とまっている時：鳥らしく、首だけが すばやく動いて 止まる
    A['perch']=(14,1,[gline([(0,P[0]),(.45,w(P[0],hd=18)),(.54,P[1]),(.95,w(P[1],hd=28)),(1.10,P[0]),(1.35,P[0]),(1.47,P[2]),(1.72,w(P[2],hd=60)),(1.79,P[3]),(1.93,P[2]),(2.0,P[3]),(2.14,w(P[2],hd=56)),(2.36,P[0])],i/14) for i in range(33)])
    A['caw']=tl(.5,28,[(0,F[0]),(.07,w(F[2],pitch=-26)),(.17,w(c0,wing=64)),(.30,w(c1,wing=74,hd=-20,jaw=1.25)),(.38,w(c1,wing=62,sp=.95)),(.5,w(d0,pitch=14,wing=44,sp=.78,hd=2,grab=.8))],LG)
    A['dive']=(28,1,[w(d0,wing=21+4*math.sin(i*2.1),sp=.58+.03*math.sin(i*2.1+1),hd=7+1.5*math.sin(i*1.05)) for i in range(6)])
    A['stuck']=tl(1.4,24,[(0,w(d0,pitch=58,wing=30,y=2)),(.06,w(s1,pitch=74,wing=-4)),(.16,w(s0,pitch=63,wing=52)),(.30,w(s0,wing=30,sp=.6,pitch=68)),(.42,s2),(.50,w(s1,wing=-34,pitch=60)),(.58,w(s2,pitch=68)),(.66,w(s1,wing=-34,pitch=58)),(.76,w(s2,wing=40,pitch=71,sp=.55)),(.96,w(s0,wing=34,sp=.5,pitch=71,leg=1)),(1.06,w(s2,wing=70,sp=1,pitch=66)),(1.15,w(s1,wing=-46,sp=1,pitch=52,y=0)),(1.24,w(s2,wing=66,sp=1,pitch=40,y=-1)),(1.33,w(s1,wing=-40,sp=1,pitch=8,y=-3)),(1.4,w(F[4],y=-2))],LG)
    f0,f1=O.fan;A['fan']=tl(.75,28,[(0,F[0]),(.09,w(F[2],pitch=-10)),(.24,w(f0,wing=62)),(.40,w(f0,wing=80,pitch=-40,hd=-8,jaw=.7)),(.46,w(f0,wing=78,pitch=-38,hd=-6,jaw=1)),(.53,w(f1,wing=-38,pitch=2,hd=12,jaw=1)),(.60,w(f1,wing=-46,pitch=0)),(.75,F[0])],LG)
    A['attack']=A['dive'];h=O.hurt[0];A['hurt']=tl(.3,28,[(0,h),(.06,w(h,wing=74,pitch=-70,x=-5)),(.16,w(h,wing=-20,pitch=-36,sp=.9,hd=-4,jaw=.5)),(.3,F[0])],LG)
    D=O.death;A['death']=tl(.84,24,[(0,h),(.10,w(h,wing=70,pitch=-30)),(.26,w(D[1],wing=72,pitch=64,eye=1)),(.42,w(D[1],wing=44)),(.60,D[2]),(.68,w(D[2],wing=30,y=4)),(.80,w(D[2],wing=8,sp=.42))],dict(LG,wing=.02))
    A['turn']=turning(lambda u:w(gline([(0,F[0]),(.3,w(F[2],pitch=-30)),(.6,w(F[3],pitch=-34)),(1,F[0])],u),leg=.5));A['_f']=(1,0,[dict(F[0],only=1)]);return A
if __name__=='__main__': run('face_crow',frames(),draw,build,SIZE,k=KS,spp=44,extra=lambda im,n,i:small(im,'crow_feather',40,18))
