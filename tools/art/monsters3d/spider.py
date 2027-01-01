# 墓蜘蛛（立体）：背中に死人の頭がい骨をくくりつけた、大きな蜘蛛。動きの数字は tools/art/monsters/spider.py の物をそのまま使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
U=2/44.9;KS=1.;SIZE=(130,92,82,62);KIT=Kit();G={}
ATT=((8,1),(5,1.4),(1.5,1.4),(-1.8,1.))
def legbones(p): return {'a':(p[0],p[1],V(0,0,1)+V(.1,.1,0),.5*U),'b':(p[1],p[2],V(0,0,1)+V(.1,.1,0),.3*U),'c':(p[2],p[3],V(1,0,.1),.1*U)}
def build():
    sh=((.155,.115,.105),(.060,.040,.045));mat('shell',*sh,.42,.7,14,ao=.05,lo=.34,hi=.62);mat('abd',(.17,.12,.105),(.055,.034,.042),.5,.8,7,ao=.08,lo=.36,hi=.58);mat('hair',(.075,.052,.050),(.030,.020,.022),.7,0,ao=0);mat('hair2',(.23,.17,.145),(.12,.085,.08),.7,0,ao=0);mat('band',(.42,.29,.19),(.24,.15,.10),.5,.3,20,ao=.02)
    mat('bone',(.72,.64,.48),(.30,.19,.10),.5,.4,14,ao=.05);mat('dark',(.012,.007,.008),(.005,.003,.003),.5,0,ao=0);mat('silk',(.62,.63,.66),(.45,.46,.50),.6,0,ao=.02);mat('fang',(.060,.022,.018),(.02,.01,.01),.18,0,ao=0);mat('chel',(.24,.115,.085),(.10,.045,.04),.35,.4,16,ao=.03);mat('eye',(1.,.06,.02),emit=2.6);mat('eye2',(1.,.45,.16),emit=3.2);mat('ven',(.35,.8,.10),emit=1.6)
    u=U;b=lambda *v:V(*v)*u
    # 頭と胸（x＝前、z＝上）
    s=Sdf(1.2*u).ball(b(3.5,0,.6),b(6.6,4.6,3.7)).ball(b(9.2,0,.2),b(3.6,3.2,3.0)).ball(b(-2.4,0,0),b(2.4,1.7,1.7))
    for g in(1,-1):
        for i,(x,z) in enumerate(ATT): s.cap(b(x*.8+1,g*2.4,.6),b(x,g*4.4,-.1),1.5*u,1.35*u,k=.5*u)
        s.cap(b(3.4,g*.5,4.1),b(3.2,g*3.6,2.6),.35*u,.25*u,k=.5*u,sub=1)
    o=s.mesh('thx','shell',.28*u);f,_=tufts(o,'hair2',150,lambda p:2.0*u,lambda p,n:V(-.6,0,.2),w=.30*u,lift=.9,tries=20,where=lambda p,n:n[2]>.1);f2,_=tufts(o,'hair',150,lambda p:2.4*u,lambda p,n:V(-.6,0,.2),w=.30*u,lift=.9,seed=4,tries=20,where=lambda p,n:n[2]>-.1)
    os_=[o,f,f2]
    for x,y,z,r,m in((11.9,1.25,1.5,.62,'eye2'),(12.3,.5,.7,.5,'eye'),(10.9,2.1,2.1,.55,'eye'),(9.6,2.7,2.1,.48,'eye')):
        for g in(1,-1): os_.append(Sdf().ball(b(x,g*y,z),r*u).mesh('e',m,.16*u))
    for g in(1,-1): os_.append(tube(curve([b(10.6,g*2.2,-1.4),b(13.5,g*3.2,-.4),b(15.6,g*3.0,-3.2),b(16.2,g*2.6,-5.4)]),np.linspace(.85*u,.45*u,19),'shell',7))
    KIT.add('thx',*os_)
    for n in('fgR','fgL'): KIT.add(n,Sdf(.5*u).cap(b(0,0,0),b(1.3,0,-2.4),1.55*u,1.25*u).mesh('ch','chel',.2*u),tube(curve([b(1.5,0,-2.9),b(2.6,0,-5.0),b(1.7,0,-7.8),b(.1,0,-9.2)]),np.r_[np.linspace(.85*u,.55*u,12),np.linspace(.5*u,.05*u,7)],'fang',7),cone(b(.9,0,-2.2),b(2.4,0,-1.6),.4*u,'hair2',5))
    KIT.add('drop',Sdf().ball((0,0,0),(.55*u,.55*u,.9*u)).mesh('dr','ven',.15*u))
    # 腹：中心が原点
    s=Sdf(1.4*u).ball(b(0,0,0),b(9.6,8.4,8.4)).ball(b(7.2,0,-1.6),b(3.6,3.4,3.4)).ball(b(-8.6,0,-3.2),b(2.4,2.6,2.2))
    for i in range(5): s.cap(b(5-i*2.8,-3.-math.sin(i)*.6,7.2-abs(i-1.6)*.9),b(5-i*2.8,3.+math.sin(i)*.6,7.2-abs(i-1.6)*.9),.7*u,.7*u,k=.7*u)
    for g in(1,-1): s.cap(b(-10,g*1.0,-3.4),b(-12.2,g*1.2,-4.2),.6*u,.3*u)
    o=s.mesh('ab','abd',.36*u);wh=lambda p,n:not(p[1]<-4.5*u and -5.6*u<p[0]<5.4*u and p[2]>-5*u) and n[2]>-.8
    KIT.add('abd',o,tufts(o,'hair',330,lambda p:2.7*u,lambda p,n:V(-1,0,-.1),w=.34*u,lift=.7,tries=20,where=wh)[0],tufts(o,'hair2',200,lambda p:2.3*u,lambda p,n:V(-1,0,-.1),w=.32*u,lift=.7,seed=6,tries=20,where=wh)[0])
    # くくりつけた頭がい骨（x＝顔の向き）
    s=Sdf(.7*u).ball(b(-.6,0,1.4),b(5.1,4.9,4.9)).ball(b(2.0,0,-2.2),b(3.0,3.2,2.6)).cap(b(3.6,-1.5,-4.4),b(3.6,1.5,-4.4),1.35*u,1.35*u).cap(b(4.1,-2.9,1.5),b(4.1,2.9,1.5),.75*u,.75*u,k=.6*u)
    for g in(1,-1): s.ball(b(4.4,g*2.0,-.2),b(1.9,1.45,1.55),k=.3*u,sub=1).cap(b(3.3,g*3.5,-1.6),b(1.0,g*4.3,-1.0),.6*u,.5*u).ball(b(1.6,g*4.1,-3.2),b(2.0,1.0,1.4),k=.5*u,sub=1)
    s.ball(b(5.0,0,-2.1),b(1.4,.75,1.05),k=.2*u,sub=1);o=[s.mesh('sk','bone',.22*u)]
    for g in(1,-1): o.append(Sdf().ball(b(3.5,g*2.0,-.2),b(1.3,1.4,1.5)).mesh('d','dark',.2*u))
    o.append(Sdf().ball(b(4.1,0,-2.1),b(.9,.65,.95)).mesh('d','dark',.16*u))
    for i in range(7): o.append(tube([b(4.75-abs(i-3)*.2,-2.1+i*.7,-4.0),b(4.8-abs(i-3)*.2,-2.1+i*.7,-5.5)],.10*u,'dark',4))
    o.append(tube([b(3.9,1.6,4.6),b(4.6,.9,3.4),b(4.3,1.5,2.6)],.13*u,'dark',4));KIT.add('skull',*o)
    # 糸：腹と頭がい骨をまとめてしばる輪
    r=np.random.RandomState(3);o=[]
    for (ax,az,off,rr) in((34,0,-5.,9.2),(-38,6,5.5,9.5),(64,0,2.4,10.2),(-58,8,-1.6,10.2),(86,0,-1.0,10.6)):
        pts=[];F=Ry(ax)@Rx(az)
        for i in range(25):
            a=2*math.pi*i/24;d=F@V(0,math.cos(a),math.sin(a));c=F@V(off,0,0);R_=1/math.sqrt((d[0]/9.9)**2+(d[1]/8.7)**2+(d[2]/8.7)**2);g=max(0,-d[1]-.30)*7.6*(1 if abs((d*9)[0])<6 else .4);pts.append((c+d*(R_*.995+g))*u)
        o.append(tube(pts,.17*u,'silk',5))
    KIT.add('silk',*o)
    # 足：止まった形（まっすぐ前へのびた足）を作って曲げる
    for n in range(8):
        p=[b(0,0,0),b(9,0,7),b(18,0,1),b(23,0,-9)];s=Sdf(.5*u).cap(p[0],p[0]*.5+p[1]*.5,1.15*u,1.55*u).cap(p[0]*.5+p[1]*.5,p[1],1.55*u,1.0*u).cap(p[1],p[1]*.6+p[2]*.4,1.0*u,1.15*u).cap(p[1]*.6+p[2]*.4,p[2],1.15*u,.72*u).cap(p[2],p[3],.70*u,.16*u)
        o=s.mesh('leg','shell',.26*u);B=legbones(p);L=[Skin('leg',o,B,.35*u)]
        for m,sd in(('hair',n),('hair2',n+9)): x,rt=tufts(o,m,46,lambda p:1.9*u,lambda p,n:V(1,0,-.3),w=.24*u,lift=1.3,seed=sd,tries=40,where=lambda p,n:p[0]<20*u);L.append(Skin('lh',x,B,.35*u,rt))
        for c,r,k in((p[1],1.28,'a'),(p[2],.95,'b')): q=Sdf().ball(c,r*u).mesh('bd','band',.25*u);L.append(Skin('bd',q,{k:B[k]},.3*u))
        G[n]=L
def draw(q):
    sy=-1 if q['flip']>=.5 else 1;R=Ry(q['pitch'])@(Rx(180) if sy<0 else np.eye(3));O=V(q['x']*U,0,(q['h']+1)*U);a=math.radians(q['pitch']);o2=(q['x'],q['h']+1)
    T2=lambda x,y:(o2[0]+x*math.cos(a)-y*sy*math.sin(a),o2[1]-(x*math.sin(a)+y*sy*math.cos(a)))      # 横から見た場所（zは上が＋）
    T={'thx':(O,R)};c=O+R@(V(-15.2,0,3.2-q['ab'])*U);Ra=R@Rx(0)@Ry(-6);T['abd']=(c,Ra);T['silk']=(c,Ra);T['skull']=(c+Ra@(V(-.2,-8.6*sy,2.4)*U),Ra@Rz(-84*sy)@Ry(-10))
    fa=q['fang']
    for n,g in(('fgR',-1),('fgL',1)): T[n]=(O+R@(V(11.4,g*1.5,-1.6)*U),R@Rz(g*6)@Ry(8-fa*40))
    if fa>.6 and sy>0: T['drop']=(O+R@(V(13.4+fa*5.,-1.6,-10.6+fa*1.6)*U),np.eye(3))
    KIT.put(T);hang=q['thr']>=.5
    for n in range(8):
        far=n>3;i=n%4;g=1 if far else -1;fx,fy=(q['b'] if far else q['f'])[i];at=ATT[i];o=T2(*at);f=(o2[0]+fx,(1.2+fy-.9) if sy>0 else o2[1]+fy)
        dx,dy=f[0]-o[0],f[1]-o[1];L=max(1,math.hypot(dx,dy));bend=(13 if not far else 15)*(1-min(.7,max(0,L-26)/40))
        if hang or sy<0: k=(o[0]+dx*.62+(4 if dx>0 else -4)*(1 if not far else .6),o[1]+dy*.42)
        else: k=(o[0]+dx*.42,max(o[1],f[1])+bend-abs(dx)*.06)
        m=(f[0]-(f[0]-k[0])*.36,f[1]-(f[1]-k[1])*.42+1.5);w=(7.5,9.5,9.5,7.)[i]*(1-.55*min(1,max(0,fy-12)/20) if sy>0 else min(1.,abs(fx)/16+.25));y0=4.2*g*(1 if sy>0 else 1)
        P=[V(o[0],y0,o[1])*U,V(k[0],y0+g*w*.62,k[1])*U,V(m[0],y0+g*w*.9,m[1])*U,V(f[0],y0+g*w,f[1])*U];B=legbones(P)
        for s in G[n]: s.deform({z:B[z] for z in s.names})
if __name__=='__main__': run('grave_spider',dense(old('spider').ANIMS,2),draw,build,SIZE,k=KS,spp=40,clip=lambda q:167)
