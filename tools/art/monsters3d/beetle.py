# 岩かつぎの甲虫（立体）：こうらが岩にそっくりの、大きな甲虫。じっとしていると ただの岩に見える。腹の すじが にぶい緑に光る。ひっくり返ると、やわらかい腹が見える。
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
from motion import tl,gloop,gline,turning
U=.0445;KS=1.;SIZE=(100,66,58,48);KIT=Kit();b=lambda *v:V(*v)*U
tau_=2*math.pi
def build():
    u=U
    mat('rock',(.30,.275,.25),(.105,.095,.092),.85,.9,7,ao=.07,aod=.9,lo=.34,hi=.64);mat('moss',(.15,.17,.065),(.06,.075,.03),.9,.7,18,ao=.04);mat('sh',(.085,.075,.085),(.028,.024,.032),.25,.5,16,ao=.05,aod=.9);mat('leg',(.15,.11,.10),(.055,.038,.038),.32,.5,18,ao=.04);mat('horn',(.19,.135,.105),(.06,.04,.035),.3,.5,12,ao=.04)
    mat('bel',(.30,.255,.155),(.12,.10,.06),.45,.5,16,ao=.04);mat('glow',(.30,1.,.22),emit=2.4);mat('eye',(1.,.42,.05),emit=5.);mat('dark',(.012,.010,.010),(.005,.004,.004),.5,0,ao=0);mat('ant',(.20,.12,.07),(.09,.05,.03),.4,0,ao=0)
    r=np.random.RandomState(4);s=Sdf(1.6*u).ball(b(-4,0,5.5),b(17.5,12.5,11.5)).ball(b(-9,2,8.5),b(11,9,10)).ball(b(3,-2.5,8),b(9,9,7.5)).ball(b(-15,0,3.5),b(7,8,6.5))
    for i in range(17):      # 岩の角ばった こぶ と 割れ目
        a=r.rand()*2*math.pi;e=r.rand()*1.35;d=V(math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e));c=V(-4,0,6)+d*V(16.5,11.8,11.);R=r.rand()*3.6+2.8;s.ball(b(*c),b(R*1.35,R*1.2,R),k=.5*u)
    s.ball(b(-4,0,-9),b(30,20,9.5),k=.5*u,sub=1);o=s.mesh('rk','rock',.34*u)
    n=len(o.data.vertices);co=np.empty(n*3,'f');o.data.vertices.foreach_get('co',co);p=co.reshape(-1,3).astype(float);C=b(-4,0,4)   # 平らな面で けずって、割れた岩の角を出す
    for i in range(60):
        a=r.rand()*tau_;e=r.rand()*1.5-.12;d=V(math.cos(a)*math.cos(e),math.sin(a)*math.cos(e),math.sin(e));t=(p-C)@d;m=np.quantile(t,.945+.05*r.rand());p-=np.outer(np.maximum(0,t-m)*.93,d)
    for i in range(3):      # 割れ目
        a=r.rand()*math.pi;d=V(math.cos(a),math.sin(a)*.6,r.rand()*.8-.4);d/=np.linalg.norm(d);t=(p-C)@d-(r.rand()*20-10)*u;up_=np.clip((p[:,2]-3*u)/(3*u),0,1);p-=(p-C)*(np.exp(-(t/(.5*u))**2)*.085*up_)[:,None]
    o.data.vertices.foreach_set('co',p.astype('f').ravel());o.data.update();P=[o,tufts(o,'moss',150,lambda p:1.6*u,lambda p,n:V(0,0,1)+n*.4,w=.55*u,lift=.6,seed=3,tries=40,where=lambda p,n:n[2]>.62 and math.sin(p[0]*31+p[1]*17)>.1)[0]]
    for g in(1,-1): P.append(tube(curve([b(11,g*6.,4.2),b(2,g*12.2,2.6),b(-10,g*11.8,2.4),b(-19,g*6.5,2.2)],6),1.15*u,'sh',7))
    KIT.add('shell',*P)
    s=Sdf(1.*u).ball(b(-3,0,0),b(15.5,9.6,4.0)).ball(b(8,0,.4),b(6.,7.0,3.6))
    for i in range(5): s.cap(b(6-i*4.6,-8.5,-3.0),b(6-i*4.6,8.5,-3.0),.55*u,.55*u,k=.7*u,sub=1)
    P=[s.mesh('be','bel',.3*u)]
    for i in range(4): P.append(Sdf(.4*u).cap(b(3.7-i*4.6,-5.2+.5*i,-3.1),b(3.7-i*4.6,5.2-.5*i,-3.1),1.15*u,1.15*u).mesh('gl','glow',.25*u))
    KIT.add('belly',*P)
    s=Sdf(1.*u).ball(b(2,0,1.2),b(5.6,5.6,4.4)).ball(b(6.0,0,.4),b(3.2,3.6,2.8)).ball(b(-1.5,0,2.2),b(4.,7.,4.6));P=[s.mesh('hd','sh',.24*u),tube(curve([b(5.5,0,2.6),b(11,0,4.0),b(16,0,8.5),b(18.6,0,14.5)],6),np.r_[np.linspace(2.4*u,1.5*u,13),np.linspace(1.35*u,.25*u,6)],'horn',9)]
    for g in(1,-1):
        P+=[Sdf().ball(b(5.4,g*3.1,1.9),b(.95,.7,.8)).mesh('e','eye',.13*u),tube(curve([b(7.4,g*1.9,-.8),b(11.5,g*3.2,-1.6),b(13.8,g*1.2,-1.8)],5),np.linspace(1.15*u,.2*u,11),'horn',7),tube(curve([b(7.2,g*2.4,1.4),b(10.5,g*5.0,2.0),b(12.5,g*7.2,4.6)],5),np.linspace(.42*u,.5*u,11),'ant',5),Sdf().ball(b(12.7,g*7.4,5.0),b(.9,.5,1.3)).mesh('an','ant',.14*u)]
        P.append(tube(curve([b(13.5,g*.6,6.2),b(15.5,g*3.0,9.0),b(16.8,g*3.6,12.)],5),np.linspace(.95*u,.15*u,11),'horn',7))
    KIT.add('head',*P)
AT=((8,7.4,0),(0,9.0,-.2),(-9,8.4,0))
def draw(q):
    R=Ry(q['pitch'])@Rx(q['roll']);O=V(q['x'],0,q['h'])*U;B=lambda v:O+R@(V(*v)*U);T={'shell':(O+R@b(0,0,q['lift']),R@Ry(-q['lift']*1.2)),'belly':(O+R@b(0,0,3.2*q['tuck']),R)};T['head']=(B((11.5-q['tuck']*20,0,1.0+q['tuck']*2.)),R@Ry(q['hd'])*(1-.45*q['tuck']))
    KIT.put(T);ph=q['ph'];flip=abs(q['roll'])>75
    for n in range(6):
        i=n%3;g=-1 if n<3 else 1;f=ph+(0 if (i+(g>0))%2 else math.pi);sw=math.sin(f);lf=max(0,math.cos(f));k=1-q['tuck'];a=B((AT[i][0],AT[i][1]*g*.8,AT[i][2]-1.2));dx=(5.5,0.5,-6.)[i]
        if flip:
            w=q['wig'];c=[(AT[i][0]+dx*.4+sw*1.5*w,g*10.5,-4.5),(AT[i][0]+dx*.9+sw*4*w,g*(10.5+lf*3*w),-10.5),(AT[i][0]+dx*1.3+sw*6.5*w,g*(7.5+lf*6*w),-14.5)];P=[a]+[B(z) for z in c]
        else:
            fx=(AT[i][0]+dx+sw*4.2*q['stp']);e=V(q['x']*q['slide']+fx,g*(14.5+abs(i-1)*-.8),.9+lf*3.0*q['stp'])*U;kn=a*.45+e*.55+V(dx*.10,g*2.2,6.2+lf*1.5)*U;k2=kn*.25+e*.75+V(0,g*1.2,1.0)*U
            tk=B((AT[i][0]*.7,g*5,1.5));P=[a]+[z*k+(tk+V(0,0,-.01*j))*(1-k) for j,z in enumerate((kn,k2,e))]
        p,k1,k2,e=P;tubes('l%d'%n,[p,p*.5+k1*.5,k1,k1*.6+k2*.4,k2,k2*.4+e*.6,e],[1.5*U,1.9*U,1.15*U,1.35*U,.80*U,.62*U,.40*U],'leg',7);d=norm(k2-k1)
        for j in range(3): c=k1*(1-.25*j-.15)+k2*(.25*j+.15);tubes('sp%d%d'%(n,j),[c,c+V(-.3,g*.2,-.9 if not flip else .9)*U*1.2,c+V(-.7,g*.3,-1.9 if not flip else 1.9)*U*1.2],[.42*U,.28*U,.05*U],'leg',4)
D_=dict(x=0,h=6.,pitch=0,roll=0,hd=0,tuck=0,lift=0,ph=0.,stp=1.,wig=1.,slide=1.)
def Q(**k): return dict(D_,**k)
def frames():
    A={};tau=2*math.pi;w=lambda q,**o:dict(q,**o);lp=lambda f,n,fps:(fps,1,[f(i/n) for i in range(n)]);LG=dict(hd=.03,lift=.03);ps=lambda k:(lambda t,q:dict(q,ph=t*k))
    rk=Q(tuck=1,h=1.6,stp=0,hd=16)
    A['rock']=lp(lambda u:w(rk,h=1.6+.12*math.sin(tau*u)),6,4)
    A['wake']=tl(.6,24,[(0,rk),(.10,w(rk,h=3.,pitch=3)),(.18,w(rk,h=1.8,pitch=-2)),(.32,w(Q(),tuck=.4,h=5.5,stp=.5,pitch=-4)),(.45,w(Q(),h=7.6,hd=-16)),(.6,Q())],LG,(),ps(8))
    A['hide']=tl(.5,20,[(0,Q()),(.25,w(Q(),tuck=.6,h=4.)),(.5,rk)],LG)
    A['idle']=lp(lambda u:Q(h=6.+.5*math.sin(tau*u),hd=5*math.sin(tau*u-.7),stp=0,lift=.25+.25*math.sin(tau*u)),14,10)
    A['walk']=lp(lambda u:Q(ph=tau*u,h=6.3+.35*math.sin(tau*u*2),pitch=1.5*math.sin(tau*u),hd=3*math.sin(tau*u*2)),12,20)
    A['ready']=tl(.75,20,[(0,Q(stp=0)),(.20,Q(x=-4,h=5.,hd=18,pitch=3,stp=.3,lift=1.2)),(.75,Q(x=-7,h=4.6,hd=26,pitch=6,stp=.5,lift=1.8))],LG,(),lambda t,q:dict(q,ph=t*26,x=q['x']+.5*math.sin(t*60)*(t>.3)))
    A['charge']=lp(lambda u:Q(ph=tau*u,stp=1.5,h=5.6+.6*math.sin(tau*u*2),hd=24,pitch=5),8,30)
    A['attack']=tl(1.5,24,[(0,Q(stp=.3)),(.20,Q(x=-4,h=5,hd=22,pitch=6,stp=.3)),(.44,Q(x=-7,h=4.4,hd=34,pitch=10,stp=.3)),(.50,Q(x=-7,h=4.4,hd=35,pitch=10,stp=.3)),(.58,Q(x=7,h=8.5,hd=-38,pitch=-16,stp=.3)),(.68,Q(x=8,h=8.8,hd=-46,pitch=-20,stp=.3)),(.92,Q(x=6,h=7.,hd=-20,pitch=-8,stp=.3)),(1.15,Q(x=3,h=5.2,hd=12,pitch=3,stp=.3)),(1.5,Q(stp=.3))],LG)
    bounce=Q(x=-3,h=8.,pitch=-14,hd=-20,stp=.4);A['hurt']=tl(.3,26,[(0,bounce),(.12,Q(x=-4,h=5.,pitch=3,hd=8,stp=.4)),(.3,Q(stp=.3))],LG)
    A['guard']=tl(.3,26,[(0,Q(x=-2,h=4.,tuck=.35,stp=.2,lift=-.3)),(.10,Q(x=-3,h=3.6,tuck=.5,stp=.2)),(.3,Q(stp=.2))],LG)
    fb=lambda u:Q(roll=180,h=15.+.5*math.sin(tau*u*2),pitch=6*math.sin(tau*u),ph=tau*u*2,hd=14*math.sin(tau*u*2),wig=1.2)
    A['tip']=tl(.45,26,[(0,Q(x=4,h=8,pitch=-18,hd=-20)),(.14,Q(x=5,h=19,roll=70,pitch=-16,wig=1.3)),(.27,Q(x=4,h=17,roll=178,pitch=-6,wig=1.5)),(.34,Q(x=4,h=14.4,roll=180,pitch=5,wig=1.5)),(.45,w(fb(0),x=3))],LG,(),ps(20))
    A['flip']=lp(fb,14,16);A['rise']=tl(.45,26,[(0,fb(0)),(.10,Q(roll=180,h=14.5,pitch=-10,wig=1.5)),(.24,Q(roll=90,h=19,wig=1.2)),(.34,Q(h=7.5,pitch=5)),(.38,Q(h=4.6)),(.45,Q())],LG,(),ps(18))
    A['death']=tl(1.1,22,[(0,bounce),(.14,Q(x=-4,h=19,roll=80,wig=1.5)),(.28,Q(x=-5,h=15,roll=180,wig=1.6)),(.60,Q(x=-5,h=14.4,roll=180,wig=1.,hd=10)),(.95,Q(x=-5,h=14.,roll=180,wig=.25,hd=24)),(1.1,Q(x=-5,h=14.,roll=180,wig=.15,hd=26))],LG,(),lambda t,q:dict(q,ph=18*t*(1-.42*t)))
    A['turn']=turning(lambda u:Q(ph=tau*u));return A
def same(n,i): return i if n in('walk','charge','turn','tip','rise','hurt','guard') or i%2==0 or n=='attack' and 9<=i<=17 else i-1
if __name__=='__main__': run('rock_beetle',frames(),draw,build,SIZE,k=KS,spp=40,same=same,fin=dict(base=.44))
