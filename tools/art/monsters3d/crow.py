# 人面鴉（立体）：人の顔の皮をかぶった、大きなカラス。足は、やせた人の手。動きの数字は tools/art/monsters/crow.py の物をそのまま使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import hand
from m3 import *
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
if __name__=='__main__':
    A=dense(old('crow').ANIMS,2);q0=dict(A['idle'][2][0],only=1);A['_f']=(1,0,[q0]);run('face_crow',A,draw,build,SIZE,k=KS,spp=44,extra=lambda im,n,i:small(im,'crow_feather',40,18))
