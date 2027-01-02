# 百本指の大ムカデ（立体）：洞窟の天井を はい回る。つやのある黒赤のこうら、足は ぜんぶ 人の指。
# 体は「しっぽ → 頭」の道（p＝7つの点）にそって、同じ長さの節をならべる。up＝1 は床、−1 は天井（CE の高さ）をはう
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
from motion import tl,gloop,gline,turning
U=.0445;KS=1.;CE=112;SIZE=(156,126,118,78);KIT=Kit()
N=13;STEP=7.5;HK=1.4;b=lambda *v:V(*v)*U
SZ=[1.45*(.66+.38*math.sin(math.pi*min(1,(i+1.5)/(N+1)*1.05)**.8)) if i<N-3 else 1.45*(1.-.05*(i-N+4)) for i in range(N)]      # 節の太さ
def build():
    u=U
    mat('sh',(.155,.032,.022),(.045,.010,.011),.26,.5,16,ao=.05,aod=.9,lo=.36,hi=.64);mat('rim',(.40,.20,.085),(.19,.075,.035),.4,.4,20,ao=.03);mat('bel',(.115,.045,.034),(.05,.018,.017),.55,.5,18,ao=.04);mat('head',(.34,.070,.030),(.12,.022,.016),.24,.5,16,ao=.04)
    mat('skin',(.27,.165,.12),(.11,.058,.046),.55,.6,20,ao=.04,aod=.9);mat('nail',(.10,.065,.05),(.05,.03,.025),.3,0,ao=0);mat('fang',(.055,.020,.016),(.02,.008,.008),.16,0,ao=0);mat('eye',(1.,.30,.04),emit=5.);mat('dark',(.012,.007,.008),(.005,.003,.003),.5,0,ao=0);mat('ant',(.30,.085,.040),(.14,.035,.02),.35,0,ao=0)
    for i in range(N):
        k=SZ[i]*u;v=lambda *a:V(*a)*k;s=Sdf(.7*k).ball(v(0,0,1.1),v(3.5,5.3,2.8)).ball(v(-1.6,0,1.2),v(2.1,5.3,2.6))
        for g in(1,-1): s.cap(v(-2.4,g*1.8,3.3),v(2.0,g*1.6,3.0),.35*k,.30*k,k=.5*k,sub=1).ball(v(-2.2,g*4.9,.8),v(1.5,.8,1.0),k=.5*k)
        r=tube([v(-3.0,5.2*math.cos(a),1.1+2.55*math.sin(a)) for a in np.linspace(-.25,math.pi+.25,13)],.42*k,'rim',6);be=Sdf(.6*k).ball(v(0,0,-.6),v(2.6,4.0,1.8));KIT.add('s%d'%i,s.mesh('sg','sh',.22*u),r,be.mesh('be','bel',.26*u))
    s=Sdf(.8*u).ball(b(1.6,0,1.0),b(4.6,4.4,2.5)).ball(b(4.0,0,.8),b(3.0,3.6,2.1))
    for g in(1,-1): s.ball(b(3.6,g*2.6,1.9),b(1.1,.9,.9),k=.4*u).cap(b(5.4,g*.5,1.9),b(1.0,g*.7,3.2),.35*u,.3*u,k=.5*u,sub=1)
    P=[s.mesh('hd','head',.18*u),Sdf().ball(b(5.6,0,-.6),b(1.6,2.2,1.2)).mesh('mo','dark',.18*u)]
    for g in(1,-1):
        for x,y,z,r in((4.3,2.75,2.25,.55),(3.2,3.1,2.1,.45),(4.9,2.1,2.2,.40)): P.append(Sdf().ball(b(x,g*y,z),r*u).mesh('e','eye',.1*u))
        P.append(tube([b(6.2,g*1.0,-.5),b(6.9,g*.9,-1.4),b(6.9,g*.5,-2.2)],[.5*u,.42*u,.3*u],'skin',6))      # 口もとの 小さな指
    KIT.add('head',*P,k=HK)
    for n,g in(('mR',-1),('mL',1)): KIT.add(n,tube(curve([b(0,0,0),b(3.0,g*1.9,-.5),b(6.4,g*1.6,-.9)]),np.linspace(1.5*u,.95*u,13),'head',8),tube(curve([b(6.2,g*1.7,-.9),b(8.6,g*.9,-1.3),b(9.9,-g*.9,-1.7)]),np.r_[np.linspace(.95*u,.6*u,8),np.linspace(.5*u,.05*u,5)],'fang',8),cone(b(5.8,g*.6,-.9),b(7.0,-g*.3,-1.1),.4*u,'fang',5),k=HK)
def path(p):
    """7つの点 → 同じ間の、節の場所と向き（しっぽから頭へ）。最後が頭の付け根"""
    c=np.array(curve([(x,0,z) for x,z in p],14));d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))];L=STEP*N;s0=max(0,d[-1]-L);o=[]
    for i in range(N+1):
        s=s0+i*STEP
        if s>d[-1]: e=norm(c[-1]-c[-3]);o.append(c[-1]+e*(s-d[-1]))
        else: o.append(V(*[np.interp(s,d,c[:,k]) for k in range(3)]))
    return o
def finger(n,P,r,k=1.):
    a,j1,j2,e=P;tubes(n,[a,a*.55+j1*.45,j1,j1*.5+j2*.5,j2,j2*.35+e*.65,e],[r*U*z for z in(.95,.80,.98,.70,.86,.66,.42)],'skin',7);d=norm(e-j2);tubes(n+'n',[e-d*.55*U,e+d*.55*U,e+d*1.25*U],[r*.50*U,r*.42*U,.05*U],'nail',5)
def draw(q):
    up=1 if q['up']>0 else -1;P=path(q['p']);ph=q['ph'];T={};pos=[];wv=q['wv'];g_=0. if up>0 else CE
    for i in range(N+1): P[i]=P[i]+V(0,wv*math.sin(i*.85-ph)*(.5+.5*i/N),up*2.4)
    rl=math.radians(q['roll'])
    def fr(i):
        t=norm(P[min(i+1,N)]-P[max(i-1,0)]);y=norm(np.cross(V(-t[2],0,t[0])*up,t));n=np.cross(t,y);R=np.stack([t,y,n],1);return R@Rx(q['roll']+q['tw']*math.sin(i*.7-ph*2))
    for i in range(N):
        R=fr(i);c=P[i]*U;T['s%d'%i]=(c,R);k=SZ[i];t,y,n=R[:,0],R[:,1],R[:,2]
        gap=abs(P[i][2]-g_);free=max(0,min(1,(gap-12.)/6.));
        if abs(q['roll'])>60: free=1
        for g in(1,-1):
            f=ph*1.0-i*1.05+(1.2 if g>0 else 0);sw=math.sin(f);lf=max(0,math.cos(f));a=(P[i]+(y*g*4.6-n*.1)*k)
            w1=math.sin(ph*2+i*1.3+g)*q['wig'];wk=(1-free);L=k*(1. if i>1 else 1.35)
            out=y*g;kn=a+(out*3.9+n*(2.6+lf*.9*wk)+t*(sw*1.5*wk+w1*1.2*free))*L;k2=a+(out*6.6+n*(.9+lf*1.3*wk-1.0*free)+t*(sw*3.0*wk+w1*2.4*free))*L;e=a+(out*(7.4-1.2*free)+n*(-4.4+lf*2.2*wk-.9*free)+t*(sw*3.9*wk+w1*3.6*free+.9))*L
            if wk>.5 and abs(q['roll'])<30: z=g_+up*(.5+lf*2.0);e=V(e[0],e[1],z if (e[2]-z)*up<0 or lf<.05 else e[2])
            finger('l%d%d'%(i,g),[a*U,kn*U,k2*U,e*U],1.05*(.55+.45*k))
    R=fr(N)@Ry(-q['hd']*up if 0 else q['hd']);c=P[N]*U;T['head']=(c,R);jw=q['jaw']
    for n,g in(('mR',-1),('mL',1)): T[n]=(c+R@b(2.4,g*2.9,-.9)*HK,R@Rz(g*(4+jw*34))@Ry(4))
    for g in(1,-1):      # 長い触角と、しっぽの長い2本
        w=math.sin(ph+g*.8)*q['ant'];a=c+R@b(5.0,g*1.5,1.9)*HK;tubes('an%d'%g,curve([a,a+R@b(5,g*(3.0+w),4.6+w),a+R@b(11,g*(6.0+w*2),3.4-w*1.5),a+R@b(17,g*(7.5+w*3),-.6-w*2.4)],4),np.linspace(.62*U,.14*U,13),'ant',5)
        R0=fr(0);a=P[0]*U+R0@b(-2.,g*1.8,.3);w=math.sin(ph*.7+g)*1.5;finger('tl%d'%g,[a,a+R0@b(-5.2,g*(3.4),3.0),a+R0@b(-10.5,g*(4.8)+w*.4,2.4+w*.3),a+R0@b(-16,g*(4.8)+w,-2.)],1.3)
    KIT.put(T)
D_=dict(up=1,ph=0.,wv=1.6,roll=0,tw=0,hd=0,jaw=.1,wig=.5,ant=1.)
FL=((-62,5),(-42,5),(-22,5),(-2,5.4),(18,6.),(34,7.),(44,8.5))
TC=lambda *p:tuple((x,CE-z) for x,z in p)
CL=TC((-62,5),(-42,5),(-22,5),(-2,5),(18,5),(34,5.5),(45,7.))
def Q(**k): return dict(D_,p=FL,**{**k}) if 'p' not in k else dict(D_,**k)
def frames():
    A={};tau=2*math.pi;w=lambda q,**o:dict(q,**o);LG=dict(jaw=-.02,hd=.02)
    def loop_(f,n,fps): return (fps,1,[f(i/n) for i in range(n)])
    mv=lambda P,dz,u,a=1.:tuple((x,z+a*dz[i]*math.sin(tau*u-i*.9)) for i,(x,z) in enumerate(P))
    A['idle']=loop_(lambda u:Q(p=mv(FL,(0,0,0,.2,.6,1.2,1.8),u),ph=tau*u*0+.35*math.sin(tau*u),jaw=.2+.2*math.sin(tau*u),hd=4*math.sin(tau*u-.6),ant=1.6,wv=1.6),16,11)
    A['walk']=loop_(lambda u:Q(ph=tau*u,wv=2.6,p=mv(FL,(0,0,0,0,.3,.6,.9),u),jaw=.25),12,22)
    A['cling']=loop_(lambda u:Q(up=-1,p=mv(CL,(0,0,0,-.2,-.5,-1.,-1.6),u),ph=.35*math.sin(tau*u),jaw=.2+.2*math.sin(tau*u),hd=4*math.sin(tau*u),ant=1.6),16,11)
    A['creep']=loop_(lambda u:Q(up=-1,p=CL,ph=tau*u,wv=2.6,jaw=.25),12,22)
    A['warn']=loop_(lambda u:Q(up=-1,p=TC((-46,5),(-32,5),(-18,5),(-5,7),(6,15),(14,20),(22,18)),ph=tau*u*2,wv=1.2,jaw=.9+.3*math.sin(tau*u),hd=10*math.sin(tau*u),wig=1.4,ant=2.2),8,26)
    # 天井から ぶら下がって かみつく。p の終わりの点が頭
    wn=A['warn'][2][0]['p'];d1=TC((-46,5),(-32,5),(-17,5.5),(-4,13),(3,34),(8,56),(14,72));d2=TC((-40,5),(-28,5),(-15,6),(-3,18),(0,46),(2,74),(8,100));d3=TC((-40,5),(-28,5),(-15,6),(-4,18),(-2,44),(-1,70),(4,93))
    phs=lambda k:(lambda t,q:dict(q,ph=t*k))
    A['strike']=tl(.55,28,[(0,Q(up=-1,p=wn,jaw=1.1,wig=1.4)),(.08,Q(up=-1,p=TC((-46,5),(-32,5),(-18,5),(-6,7),(4,12),(8,20),(16,26)),jaw=1.3,wig=1.4,hd=-16)),(.20,Q(up=-1,p=d1,jaw=1.4,hd=-10)),(.30,Q(up=-1,p=d2,jaw=1.2,wv=1.)),(.36,Q(up=-1,p=d2,jaw=-.1,wv=1.)),(.55,Q(up=-1,p=d3,jaw=.2,wv=1.4))],LG,('up',),phs(9))
    def dg(u): s=math.sin(tau*u);return Q(up=-1,p=tuple((x+s*(0,0,0,.5,2.5,5.,8.)[i],z-abs(s)*(0,0,0,0,0,.4,1.)[i]) for i,(x,z) in enumerate(d3)),ph=tau*u*2,jaw=.5+.4*math.sin(tau*u*2),hd=10*math.sin(tau*u-.5),wig=1.5,wv=1.6,ant=2)
    A['dangle']=loop_(dg,16,14);A['pull']=tl(.55,22,[(0,dict(dg(0))),(.16,Q(up=-1,p=d1,jaw=.3)),(.34,Q(up=-1,p=wn,jaw=.2)),(.55,Q(up=-1,p=CL))],LG,('up',),phs(12))
    # 落ちる・ひっくり返って もがく・起きる
    bk=((-48,6),(-32,5),(-16,7),(0,5.5),(16,6),(30,9),(38,15));bk2=((-46,12),(-32,6),(-16,5),(0,7.5),(16,5.5),(30,6),(40,8));
    A['fall']=loop_(lambda u:Q(p=((-44,20),(-30,26),(-15,24+3*math.sin(tau*u)),(0,18),(15,15-3*math.sin(tau*u)),(28,19),(38,26)),ph=tau*u*2,roll=200,wig=1.8,jaw=1,ant=2.4),6,20)
    def fl(u): s=.5+.5*math.sin(tau*u);return Q(p=tuple((a[0]*(1-s)+c[0]*s,a[1]*(1-s)+c[1]*s) for a,c in zip(bk,bk2)),roll=180,ph=tau*u*2,wig=1.9,tw=9,jaw=.5+.5*s,hd=12*math.sin(tau*u),wv=2.6,ant=2.2)
    A['flip']=loop_(fl,14,15);A['rise']=tl(.45,24,[(0,fl(0)),(.16,Q(p=((-44,8),(-30,9),(-16,12),(0,13),(16,11),(30,8),(40,8)),roll=90,wig=1.5,wv=2)),(.32,Q(roll=10,wv=2.4)),(.45,Q())],LG,('up',),phs(14))
    # 床：体の前半分を高くおこし、ためて、たたきつけるように かみつく。歯がささって 抜けない
    r1=((-58,5),(-40,5),(-24,5),(-9,9),(0,22),(3,36),(12,42));r2=((-56,5),(-38,5),(-23,5),(-11,10),(-8,26),(-8,42),(4,49));hit=((-50,5),(-30,5),(-10,8),(10,17),(27,23),(40,21),(50,13));stk=((-52,5),(-32,5),(-12,6),(8,13),(25,19),(38,18),(48,12))
    def sh(t,q):
        q=dict(q,ph=t*(10 if t<.55 else 5));
        if .40<t<.56: q['hd']+=3*math.sin(t*90)
        if .78<t<1.5: q['hd']+=7*math.sin(t*24);q['p']=q['p'][:-2]+tuple((x,z+1.6*math.sin(t*24)*k) for (x,z),k in zip(q['p'][-2:],(1,.3)))
        return q
    A['attack']=tl(1.9,24,[(0,Q()),(.22,Q(p=r1,hd=18,jaw=.7,wig=1.2)),(.44,Q(p=r2,hd=10,jaw=1.3,wig=1.5,ant=2)),(.56,Q(p=r2,hd=2,jaw=1.4,wig=1.5,ant=2)),(.64,Q(p=hit,hd=26,jaw=1.2)),(.70,Q(p=hit,hd=30,jaw=0)),(.85,Q(p=stk,hd=30,jaw=.1)),(1.5,Q(p=stk,hd=28,jaw=.1)),(1.62,Q(p=((-54,5),(-35,5),(-16,5),(3,7),(20,13),(34,17),(44,18)),hd=-10,jaw=.8)),(1.9,Q())],LG,('up',),sh)
    A['hurt']=tl(.34,26,[(0,Q(p=((-58,5),(-40,7),(-23,6),(-6,10),(8,17),(18,26),(26,32)),hd=-24,jaw=1.3,wig=1.8)),(.14,Q(p=((-60,5),(-42,5),(-24,7),(-6,7),(12,11),(26,15),(36,17)),hd=8,jaw=.8,wig=1.4)),(.34,Q())],LG,('up',),phs(20))
    cu=((-26,13),(-30,5),(-16,4.5),(2,5),(15,9),(13,20),(-1,21));A['death']=tl(1.1,22,[(0,Q(p=r1,hd=-30,jaw=1.3,wig=1.8)),(.16,Q(p=r2,hd=-40,jaw=1.4,roll=30,wig=2)),(.34,Q(p=bk,roll=150,wig=2,jaw=1,wv=3)),(.55,Q(p=bk2,roll=180,wig=1.8,tw=8)),(.85,Q(p=cu,roll=185,wig=.8,jaw=.5)),(1.1,Q(p=cu,roll=185,wig=.2,jaw=.2,wv=.6))],LG,('up',),lambda t,q:dict(q,ph=16*t*(1-.4*t)))
    A['turn']=turning(lambda u:Q(ph=tau*u,wv=2));return A
def same(n,i): return i if n in('strike','walk','creep','warn','fall','turn','hurt') or i%2==0 or n=='attack' and 9<=i<=17 else i-1
if __name__=='__main__': run('hundred_finger',frames(),draw,build,SIZE,k=KS,spp=40,same=same,fin=dict(base=.53))
