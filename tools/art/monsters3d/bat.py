# 皮ばりコウモリ（立体）：つばさは、ぬい合わせた人の皮。耳が大きく、目はとても小さい。丸い口に 針のような歯がならぶ。洞窟と城の天井に、つばさで体をつつんで ぶら下がる。
# 体の向き：x＝前（顔の向き）、z＝頭の方。つばさは「外へ o、足の方へ c」の平らな地図で決めて、開いた形か 体に巻いた形に うつす
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
from motion import tl,gloop,gline,turning
U=.0445;KS=1.;SIZE=(96,76,38,48);KIT=Kit()
b=lambda *v:V(*v)*U
def build():
    u=U
    mat('fur',(.16,.112,.092),(.065,.044,.040),.75,.6,24,ao=.05,aod=.9);mat('tu1',(.22,.155,.12),(.095,.064,.055),.75,0,20,ao=.03);mat('tu2',(.085,.058,.052),(.04,.028,.028),.75,0,20,ao=.03);mat('ruff',(.235,.170,.130),(.12,.08,.065),.75,0,20,ao=.02)
    mat('skin',(.34,.215,.165),(.135,.070,.058),.5,.7,20,ao=.04,aod=.9);mat('wing',(.30,.165,.125),(.10,.040,.038),.5,.6,9,ao=.03,aod=.7,lo=.36,hi=.62);mat('fing',(.40,.29,.22),(.17,.10,.08),.5,.4,20,ao=.03)
    mat('ear',(.42,.17,.14),(.20,.06,.055),.5,.4,20,ao=.04);mat('mouth',(.34,.030,.032),(.12,.010,.014),.25,.4,20,ao=.02);mat('dark',(.014,.007,.008),(.006,.003,.003),.5,0,ao=0);mat('tooth',(.82,.75,.58),(.5,.38,.24),.35,.2,20,ao=0);mat('claw',(.060,.045,.040),(.03,.02,.02),.35,0,ao=0);mat('thr',(.035,.022,.022),(.02,.012,.012),.7,0,ao=0);mat('eye',(1.,.16,.03),emit=3.)
    s=Sdf(1.3*u).ball(b(0,0,2.6),b(3.9,4.2,4.4)).ball(b(-.3,0,-2.4),b(3.1,3.3,4.2)).ball(b(-.5,0,-5.8),b(2.2,2.5,2.2)).cap(b(0,0,5),b(.5,0,8),2.9*u,2.6*u)
    for g in(1,-1): s.ball(b(.2,g*3.0,3.8),b(2.2,1.7,2.2)).ball(b(-.4,g*1.9,-5.8),b(1.5,1.3,1.8))
    o=s.mesh('bd','fur',.26*u);dn=lambda p,n:V(-.25,0,-1);P=[o]
    for i,(m,c) in enumerate((('tu1',230),('tu2',190),('fur',170))): P.append(tufts(o,m,c,lambda p:2.5*u,dn,w=.50*u,lift=.35,seed=i+1,tries=30)[0])
    P.append(tufts(o,'ruff',130,lambda p:3.1*u,dn,w=.5*u,lift=.6,seed=8,tries=60,where=lambda p,n:p[2]>4.4*u)[0]);KIT.add('body',*P)
    # 頭（原点＝首、x＝鼻の向き）
    s=Sdf(.8*u).ball(b(.4,0,1.6),b(3.6,3.5,3.4)).ball(b(2.9,0,.7),b(2.3,2.5,2.2)).ball(b(4.4,0,2.2),b(1.0,1.3,.9),k=.5*u)
    for g in(1,-1): s.ball(b(3.3,g*1.7,2.6),b(1.3,1.0,.8),k=.4*u).cap(b(4.6,g*.7,2.2),b(3.7,g*.5,4.4),.55*u,.20*u,k=.3*u).ball(b(4.9,g*.65,2.35),.35*u,k=.15*u,sub=1)
    s.ball(b(5.2,0,-.1),b(1.9,1.75,1.75),k=.35*u,sub=1);o=s.mesh('hd','skin',.18*u);P=[o]
    for i,(m,c) in enumerate((('tu1',110),('tu2',90))): P.append(tufts(o,m,c,lambda p:1.9*u,lambda p,n:V(-1,0,.1),w=.42*u,lift=.45,seed=i+3,tries=40,where=lambda p,n:p[0]<2.3*u)[0])
    P.append(Sdf().ball(b(3.7,0,-.1),b(1.0,1.6,1.6)).mesh('mo','mouth',.16*u));P.append(Sdf().ball(b(4.05,0,-.1),b(.85,1.0,1.0)).mesh('mo','dark',.14*u))
    for i in range(12):
        a=2*math.pi*i/12+.2;c=V(4.75,1.62*math.cos(a),-.1+1.6*math.sin(a))*u;e=V(5.0,.72*math.cos(a),-.1+.7*math.sin(a))*u;l=1.25 if i in(1,4) else 1.;P.append(cone(c,c+(e-c)*l+V(.35 if i in(1,4) else 0,0,-.5 if i in(1,4) else 0)*u,.27*u,'tooth',5))
    for g in(1,-1):
        P.append(Sdf().ball(b(3.75,g*2.2,2.25),b(.42,.36,.36)).mesh('e','eye',.09*u))
        for i in range(3): P.append(tube([b(1.2+i*.8,g*(3.45-i*.25),-.6-i*.2),b(1.5+i*.8,g*(3.55-i*.25),.5-i*.2)],.12*u,'thr',4))
    KIT.add('head',*P)
    for n,g in(('eR',-1),('eL',1)):
        e=Sdf(.5*u).cap(b(0,0,-.3),b(-.2,g*1.1,4.2),1.5*u,2.2*u,sq=(.42,1,1)).cap(b(-.2,g*1.1,4.2),b(-.5,g*2.2,9.4),2.1*u,.25*u,sq=(.42,1,1));e.cap(b(1.0,g*.1,.8),b(.9,g*1.1,4.4),.9*u,1.5*u,k=.3*u,sub=1,sq=(.5,1,1)).cap(b(.9,g*1.1,4.4),b(.5,g*2.1,8.4),1.45*u,.2*u,k=.3*u,sub=1,sq=(.5,1,1))
        if g<0: e.ball(b(0,g*3.2,5.6),b(1.5,.9,.7),k=.2*u,sub=1)      # かけた耳
        i_=Sdf(.3*u).cap(b(.25,g*.3,.6),b(.05,g*1.1,4.2),.9*u,1.5*u,sq=(.25,1,1)).cap(b(.05,g*1.1,4.2),b(-.25,g*2.0,7.8),1.5*u,.2*u,sq=(.25,1,1))
        KIT.add(n,e.mesh('ea','skin',.17*u),i_.mesh('ei','ear',.15*u))
# つばさの地図：(外へ, 足の方へ)。ひらいた形・たたんだ形・体に巻いた形
OPEN=dict(s=(2.4,-3.2),e=(9.,-1.0),w=(15.5,-7.5),t1=(33.5,-2.5),t2=(30.,11.),t3=(19.,16.5),f=(2.6,10.5),h=(1.8,4.))
FOLD=dict(s=(2.4,-3.2),e=(5.2,3.2),w=(6.6,-6.0),t1=(11.5,11.5),t2=(8.8,14.),t3=(6.,14.5),f=(2.4,10.),h=(1.8,4.))
WRAP=dict(s=(1.,-4.),e=(4.2,3.),w=(6.4,-6.6),t1=(14.5,8.),t2=(12.4,13.),t3=(8.,14.),f=(1.,11.),h=(0.,4.))
N_,M_=7,7
def wing(n,g,S,R,q):
    f=max(0,min(1,q['fold']));h=max(0,min(1,q['wrap']));P2={k:(V(*OPEN[k],0)*(1-f)+V(*FOLD[k],0)*f)*(1-h)+V(*WRAP[k],0)*h for k in OPEN}
    a=math.radians(q['w']+(7 if g>0 else 0));sw=math.radians(q['sw']);rr=math.radians(-q['w']*.30)
    def at(p,lift=0.):
        o,c=p[0],p[1];bend=max(0,o-9)/24*math.radians(q['bend']*1.7)      # 先のほうは おくれて しなう
        x=-o*math.sin(sw)-max(0,o-12)*.10+lift+c*math.sin(rr)*.5;out=o*math.cos(sw)+1.6;flat=V(x,g*out*math.cos(a+bend),out*math.sin(a+bend)-c)
        if h<=0: return S+R@(flat*U)
        r=5.0+lift*.5+(.55 if g<0 else 0);t=o/r*1.02-.15;cyl=V(r*.92*math.sin(t),g*r*math.cos(t),-c*.95);z=c+4;cyl[:2]*=(1-.30*max(0,z-10)/9)
        return S+R@((flat*(1-h)+cyl*h)*U)
    L=lambda a_,b_,u_:P2[a_]*(1-u_)+P2[b_]*u_
    pan=[(('w','t1'),('w','t2')),(('w','t2'),('w','t3')),(('w','t3'),('e','f')),(('e','f'),('s','h'))];vs=[];fs=[];rnd=np.random.RandomState(5 if g<0 else 9)
    for k,(A,B) in enumerate(pan):
        o0=len(vs)
        for i in range(N_):
            u_=i/(N_-1)
            for j in range(M_):
                v=j/(M_-1);m=math.sin(math.pi*v);uu=u_*(1-(.24 if k<3 else .30)*m*(1-.5*max(f,h)));p=L(*A,uu)*(1-v)+L(*B,uu)*v;vs.append(at(p,(1.5 if h<=0 else .25)*q['puff']*m*math.sin(math.pi*min(1,u_*.9+.1))))
        for i in range(N_-1):
            for j in range(M_-1):
                if i==N_-2 and k<3 and (j+k*2+(3 if g>0 else 0))%7==2: continue      # やぶれた所
                if k==1 and i==3 and j==(3 if g<0 else 2): continue
                fs.append((o0+i*M_+j,o0+i*M_+j+1,o0+(i+1)*M_+j+1,o0+(i+1)*M_+j))
    dyn(n+'mb',vs,fs,'wing',.10*U)
    K_={k:at(P2[k],.15) for k in P2};mid=lambda a_,b_,u_,l_=.4:at(L(a_,b_,u_),l_)
    tubes(n+'arm',[at(P2['s']),mid('s','e',.5),K_['e'],mid('e','w',.5),K_['w']],[1.5*U,1.15*U,.95*U,.72*U,.85*U],'fing',7)
    for t,r in(('t1',.60),('t2',.50),('t3',.50)): tubes(n+t,[K_['w'],mid('w',t,.33),mid('w',t,.66),at(P2[t])],[r*U,r*1.05*U,r*.75*U,.14*U],'fing',6)
    up=R@V(0,0,1);tubes(n+'th',[K_['w'],K_['w']+(up*1.6+R@V(.9,0,0))*U,K_['w']+(up*2.1+R@V(2.5,0,0))*U],[.55*U,.42*U,.08*U],'claw',6)
    for k in range(2):      # ぬい目
        A,B=pan[1+k]
        for i in range(5):
            uu=.25+i*.13;c=.35+.3*k;pa=lambda v,du:at(L(*A,uu+du)*(1-v)+L(*B,uu+du)*v,(1.5 if h<=0 else .25)*q['puff']*math.sin(math.pi*v)*math.sin(math.pi*min(1,uu*.9+.1))+.15);tubes(n+'st%d%d'%(k,i),[pa(c-.07,-.03),pa(c,0),pa(c+.07,.03)],[.15*U]*3,'thr',4)
def draw(q):
    O=V(q['x'],0,-q['y'])*U;R=Rz(q['yaw'])@Ry(q['pitch'])@Rx(q['roll']);B=lambda *p:O+R@b(*p);T={'body':(O,R)};nk=B(.4,0,8.4);Rh=Rz(q['yaw']*(.8+.2*q['wrap']))@Ry(q['hd'])@Rx(q['roll'])
    T['head']=(nk,Rh);e=q['ears']
    for n,g in(('eR',-1),('eL',1)): T[n]=(nk+Rh@b(-.3,g*2.0,4.0),Rh@Rx(-g*(14+e*16))@Ry(-8-e*6))
    KIT.put(T);wing('wR',-1,B(0,0,1.4),R,q);wing('wL',1,B(0,0,1.4),R,q);l=q['leg']
    for n,g in(('lR',-1),('lL',1)):
        hp=B(-.4,g*1.8,-6.6);kn=B(.9*(1-l),g*(2.3-l*.6),-8.6-l*.9);ft=B(-.8*(1-l),g*(2.2-l*.7),-10.2-l*3.2);tubes(n,[hp,kn,ft],[1.0*U,.72*U,.50*U],'skin',7)
        for i in range(3): d=R@b((i-1)*.9+.3,0,-1.0-l*.3);tubes(n+'t%d'%i,[ft,ft+d*.75,ft+d*1.25+R@b(.5,0,.25*l)],[.34*U,.28*U,.05*U],'claw',5)
D_=dict(roll=0,x=0,y=0,yaw=-42,pitch=30,hd=10,w=0,sw=8,bend=0,fold=0,wrap=0,puff=1,ears=0,leg=.25)
def Q(**k): return dict(D_,**k)
def frames():
    A={};LG=dict(hd=.03,ears=.03,leg=.05,bend=0,y=.02);w=lambda q,**o:dict(q,**o);tau=2*math.pi
    fl=[Q(w=58,fold=.10,bend=-10,y=1.6,puff=.3),Q(w=30,fold=0,bend=16,y=.2,puff=1.5,sw=2),Q(w=-8,fold=0,bend=18,y=-1.6,puff=1.7,sw=-4),Q(w=-44,fold=.12,bend=2,y=-2.2,puff=1.,sw=-10),Q(w=-22,fold=.50,bend=-24,y=-.8,puff=.3,sw=10),Q(w=24,fold=.42,bend=-26,y=.8,puff=-.2,sw=20)]
    A['idle']=gloop(fl,12,24,dict(hd=.06,leg=.1,pitch=.05,ears=.08));A['walk']=gloop([w(q,pitch=46,hd=14,leg=.5) for q in fl],10,26,dict(hd=.06,leg=.1,pitch=.05,ears=.08))
    hg=lambda **o:Q(**dict(dict(yaw=-50,pitch=0,roll=180,hd=-10,fold=1,wrap=1,puff=1,leg=1,y=-1.2,w=0,sw=0),**o))
    def sway(i,n):
        t=i/n;s=math.sin(tau*t);k=max(0,math.sin(tau*(t*2-.1)))**6 if t<.5 else 0;return hg(pitch=2.4*s,hd=-10+4*math.sin(tau*t-.6)-18*k,ears=.25+.9*k,puff=1+.5*math.sin(tau*t*2),yaw=-50+3*s)
    A['hang']=(8,1,[sway(i,24) for i in range(24)])
    A['wake']=tl(.42,28,[(0,hg(ears=.3)),(.06,hg(ears=1.6,hd=-34,puff=2.4,pitch=4)),(.12,hg(ears=1.4,hd=-40,puff=2.6,pitch=-4,wrap=.9)),(.20,hg(wrap=.35,fold=.7,w=-10,y=1,leg=.6,ears=.8,pitch=10,roll=150)),(.28,Q(w=46,fold=.15,pitch=40,roll=80,hd=20,y=3,leg=.4,ears=.4)),(.35,Q(w=10,pitch=50,roll=18,hd=18,bend=16,puff=1.6,y=1)),(.42,fl[2])],LG)
    ec=lambda k,**o:Q(**dict(dict(pitch=14,hd=-10,ears=1.5+.5*k,leg=.4),**o))
    A['echo']=gloop([w(ec(0),w=52,fold=.1,bend=-8,y=1),w(ec(1),w=22,bend=16,puff=1.5),w(ec(1),w=-24,bend=8,y=-1.4,puff=1.2),w(ec(.3),w=6,fold=.45,bend=-22,y=0)],9,26,dict(ears=.1))
    A['dive']=(24,1,[Q(pitch=78+2*math.sin(tau*i/4),hd=34,w=34+5*math.sin(tau*i/4+1),fold=.62,sw=34,bend=-12,ears=-.5,leg=.9,puff=.5) for i in range(4)])
    la=Q(pitch=24,hd=52,w=8,fold=.9,sw=-16,leg=1,puff=.5,ears=.2);A['latch']=gloop([la,w(la,hd=64,w=44,fold=.75,y=-.6),w(la,hd=50,w=20,fold=.85,y=.6),w(la,hd=62,w=-14,fold=.85)],9,20,dict(hd=.1))
    h0=Q(pitch=-38,hd=-36,w=66,fold=.25,bend=-16,x=-3,ears=1.4,leg=.8);h1=Q(pitch=-22,hd=-20,w=10,fold=.5,bend=14,x=-2,ears=.9);A['hurt']=tl(.3,28,[(0,h0),(.05,w(h0,w=76,pitch=-50,x=-5)),(.16,h1),(.3,w(h1,w=34,pitch=-6,hd=0))],LG)
    A['death']=tl(.62,24,[(0,h0),(.10,w(h0,w=80,pitch=-70)),(.26,Q(pitch=-120,hd=-70,w=64,fold=.55,bend=-20,leg=.9)),(.42,Q(pitch=-150,hd=-120,w=70,fold=.8,leg=.3,y=2)),(.62,Q(pitch=-172,hd=-150,w=18,fold=.85,leg=.2,y=3.5))],LG)
    A['turn']=turning(lambda u_:dict(gline([(0,fl[0]),(.5,fl[2]),(1,fl[4])],u_)));return A
if __name__=='__main__': run('skin_bat',frames(),draw,build,SIZE,k=KS,spp=44,fin=dict(base=.55))
