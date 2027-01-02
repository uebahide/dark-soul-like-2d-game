# 赤眼の人喰い狼（第1ステージのボス、立体）：飢えた狼（wolf.py）と同じ体を、墓守の大狼と同じ大きさにしたもの。目が赤く、牙が口の外まで出ている。
# 動きは「ためて、大きく動いて、息を切らす」。息を切らす所（skid・tired）が主人公の攻めどき
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from beast import *
from motion import tl,gloop,gline,turning
KS=3.84/(U*44.9);SIZE=(232,141,131.2,107.2);KIT=Kit();G={};HS=1.12
def build():
    u=U;fu=((.205,.180,.170),(.080,.070,.072));mat('fur',*fu,.75,.6,24,ao=.06,aod=.9,stretch=(.35,1,1));mat('tuft',(.245,.215,.20),(.115,.098,.095),.75,0,20,ao=.03);mat('dfur',(.050,.041,.046),(.020,.017,.021),.75,0,20,ao=.03);mat('pale',(.36,.32,.275),(.22,.19,.165),.75,0,20,ao=.02);mat('hfur',(.160,.138,.130),(.055,.047,.050),.75,.6,26,ao=.05,aod=.9,stretch=(.35,1,1))
    mat('dark',(.012,.009,.010),(.005,.004,.005),.35,0,ao=0);mat('eye',(1.,.006,.004),emit=3.2);mat('pup',(1.,.20,.10),emit=5.);mat('tooth',(.80,.71,.53),(.46,.32,.19),.35,.3,20,ao=.01);mat('mouth',(.25,.030,.032),(.09,.010,.014),.25,.4,20,ao=.02);mat('tongue',(.52,.13,.13),(.30,.06,.07),.28,0,ao=0);mat('claw',(.62,.54,.40),(.30,.24,.17),.4,0,ao=0)
    mat('ribm',(.30,.265,.24),(.17,.145,.135),.6,.3,20,ao=.03);mat('flank',(.060,.050,.054),(.035,.028,.032),.8,.4,24,ao=.03);mat('scar',(.34,.135,.115),(.17,.055,.05),.45,.5,20,ao=.02)
    fl=lambda p,n:V(-1,0,-.55) if p[2]>7*u else V(-.35,0,-1);rib=lambda p,n:abs(n[1])>.45 and -9*u<p[0]<5*u and p[2]<25*u
    G['b']=b=Beast(WOLF,res=.0085,furs=[dict(m='tuft',count=1500,tries=26,L=lambda p:2.5*u if p[2]>11*u else 1.1*u,flow=fl,w=.40*u,seed=1,lift=.30,where=lambda p,n:p[2]>4*u and not rib(p,n) and n[2]<.6),
      *[dict(m=m_,count=330,tries=60,L=lambda p:(.95 if p[2]>2*u else .6)*u,flow=lambda p,n:V(.1,0,-1) if p[2]>2*u else V(1,0,-.4),w=.30*u,seed=sd,lift=.2,where=lambda p,n:p[2]<8*u and (p[2]>2.*u or n[2]>.2)) for m_,sd in (('tuft',21),('fur',22),('dfur',23))],
      dict(m='fur',count=1250,tries=26,L=lambda p:2.3*u if p[2]>11*u else 1.0*u,flow=fl,w=.40*u,seed=7,lift=.30,where=lambda p,n:p[2]>4*u and not rib(p,n) and n[2]<.6),
      dict(m='dfur',count=1150,tries=36,L=lambda p:(2.4+3.6*max(0,min(1,(p[0]/u-1)/9))*(1 if p[0]<22*u else .55))*u,flow=lambda p,n:V(-1,0,.22),w=.52*u,seed=2,lift=.78,where=lambda p,n:n[2]>.36 and p[2]>15.5*u and p[0]>-20*u),
      dict(m='dfur',count=230,tries=90,L=lambda p:4.0*u,flow=lambda p,n:V(-1,0,-.5),w=.5*u,seed=3,lift=.6,where=lambda p,n:p[0]<-20*u),dict(m='tuft',count=220,tries=90,L=lambda p:3.8*u,flow=lambda p,n:V(-1,0,-.7),w=.5*u,seed=5,lift=.6,where=lambda p,n:p[0]<-19*u),
      dict(m='pale',count=420,tries=40,L=lambda p:3.2*u,flow=lambda p,n:V(-.6,0,-1),w=.44*u,seed=4,lift=.3,where=lambda p,n:n[2]<-.2 and p[2]>7*u and p[0]>3*u)])
    b.ribcage('ribm',.46);body=('hip','loi','rib','che')
    for g in(1,-1): b.add('fk',Sdf(.5*u).ball(b.T(1.5,-.9,g*2.7),(8.6*u,1.55*u,4.3*u)).mesh('fk','flank',.25*u),body)
    for i in range(3): b.add('sc',tube(curve([b.T(-9.6-i*1.5,-6.0+i*.3,-3.5),b.T(-11.2-i*1.5,-3.4,-4.55),b.T(-11.8-i*1.5,-.6,-4.5)],5),[.12*u]+[.30*u]*(len(curve([0*V(0,0,0)]*3,5))-2)+[.10*u],'scar',6),('hip',))      # 古い爪のあと
    b2=lambda p,n:V(-1,0,-.25)
    def hd(n,*o,**k_):      # 頭にも短い毛、ほおには長い毛
        if n in('head','jaw'):
            x=[tufts(o[0],m=m_,count=c,tries=40,L=L_,flow=b2,w=.30*u,seed=sd,lift=.22,where=wh)[0] for m_,c,L_,sd,wh in (('tuft',210,lambda p:(.75 if p[0]>4*u else 1.1)*u,11,lambda p,n:p[0]<9*u and n[0]<.8),('fur',210,lambda p:(.75 if p[0]>4*u else 1.1)*u,12,lambda p,n:p[0]<10*u and n[0]<.8),('dfur',120,lambda p:1.0*u,13,lambda p,n:n[2]>.6 and p[0]<9*u),('tuft',90,lambda p:2.7*u,14,lambda p,n:p[0]<.8*u and abs(n[1])>.3))];o=(*o,*x)
        KIT.add(n,*o,k=HS)
    head(hd,skin='hfur')
    f=[];j=[];v=lambda *a:V(*a)*u
    for g in(1,-1):      # 口の外まで のびた牙
        P=curve([v(10.7,g*1.30,-.35),v(11.25,g*1.78,-2.3),v(10.9,g*1.86,-4.5),v(9.8,g*1.66,-6.3)],6);f.append(tube(P,list(np.interp(np.linspace(0,1,len(P)),[0,.45,.8,1],[.66*u,.52*u,.30*u,.05*u])),'tooth',9))
        P=curve([v(8.0,g*.95,-.5),v(8.75,g*1.75,.9),v(8.9,g*2.02,2.3),v(8.5,g*2.0,3.5)],6);j.append(tube(P,list(np.interp(np.linspace(0,1,len(P)),[0,.5,.8,1],[.55*u,.42*u,.25*u,.05*u])),'tooth',9))
        f+=[Sdf().ball(v(4.75,g*2.62,1.66),v(.86,.42,.56)).mesh('e','eye',.1*u),Sdf().ball(v(4.95,g*2.98,1.70),v(.30,.16,.26)).mesh('e','pup',.07*u)]
    KIT.add('fang',*f,k=HS);KIT.add('jfang',*j,k=HS)
def draw(q):
    J=G['b'].put(q);T={};put_head(T,J,q,HS);T['fang']=T['head'];T['jfang']=T['jaw'];KIT.put(T)
_O=old('wolf');P_=_O.Q
def k(f1,f2,b1,b2,**o): return P_(f1=f1,f2=f2,b1=b1,b2=b2,**dict(dict(hy=-10,hr=0,sway=0),**o))
def frames():
    A={};st=dict(_O.idle[0],hy=-10,hr=0,neck=-22,head=12,jaw=.16);w=lambda q,**o:dict(dict(st,**q),**o)
    LG=dict(neck=.02,head=.045,hr=.04,hy=.03,tail=.08,pitch=-.03,x=-.03,curve=-.03);ST=('eye','hack')
    mk=lambda T,fps,ks,add=None:tl(T,fps,[(a,w(q)) for a,q in ks],LG,ST,add);lp=lambda ps,n,fps,lag:(lambda r:(r[0],1,[dict(q,sway=6.283*i/n) for i,q in enumerate(r[2])]))(gloop([w(q,sway=0) for q in ps],n,fps,lag,ST))
    shk=lambda a,b,m=1.:(lambda t,q:dict(q,neck=q['neck']+m*1.0*math.sin(t*84),head=q['head']+m*1.4*math.sin(t*97),x=q['x']+.2*m*math.sin(t*90)) if a<t<b else q)
    A['idle']=lp([dict(st),dict(st,neck=-19,head=14,curve=-.35,jaw=.22),dict(st,neck=-17,head=15,curve=-.5,jaw=.24),dict(st,neck=-20,head=13,curve=-.2)],12,8,dict(neck=.05,head=.1,tail=.12))
    A['walk']=lp([dict(q,neck=q['neck']+2) for q in _O.prowl],16,13,dict(neck=.06,head=.1,tail=.12));A['run']=lp([dict(q,jaw=.55) for q in _O.run],10,18,dict(neck=.06,head=.09,tail=.12))
    low=k((46,-36),(33,-36),(67,-107),(55,-104),neck=12,head=0,pitch=4,x=-4,jaw=.5,tail=-20,curve=-1.2);deep=dict(low,neck=17,head=-4,pitch=8,x=-8,jaw=.75,curve=-2.)
    A['crouch']=mk(1.0,14,[(0,st),(.14,k((22,-10),(4,-16),(40,-74),(26,-72),neck=-18,head=8,x=1)),(.36,low),(.58,deep),(1.0,dict(deep,x=-9,jaw=.95))],shk(.45,1.1,.8))
    up=k((52,-74),(38,-84),(-22,-24),(-8,-30),neck=-24,head=4,pitch=-19,x=2,jaw=.5,tail=-60,curve=1.4);air=k((84,4),(66,2),(-56,-14),(-42,-20),neck=-20,head=-12,pitch=-6,jaw=1.2,tail=-92,curve=.9);dn=k((66,6),(50,6),(-30,-44),(-20,-50),neck=-4,head=4,pitch=13,x=3,jaw=1.25,tail=-84,curve=-.2)
    A['leap']=mk(.84,16,[(0,dict(up,pitch=-22)),(.13,dict(up,f1=(74,-20),f2=(58,-28),b1=(-50,-10),b2=(-36,-14))),(.38,air),(.62,dn),(.84,dict(dn,pitch=16))])
    ld=k((46,8),(30,8),(10,-80),(22,-86),neck=8,head=22,pitch=14,jaw=.1,tail=-96,curve=-1.8);sq=k((56,-28),(42,-32),(64,-100),(52,-100),neck=10,head=18,pitch=7,x=1,jaw=.3,tail=-40,curve=-2.6)
    # 息を切らす：頭が下がり、舌を出して、背中が上下する
    t0=k((18,-14),(-2,-12),(40,-74),(24,-70),neck=22,head=6,pitch=5,x=0,jaw=.62,tail=-8,curve=-.9);t1=dict(t0,neck=17,head=10,jaw=.82,curve=.7,pitch=4)
    A['tired']=lp([t0,t1],8,10,dict(neck=.08,head=.14,jaw=.05,tail=.12))
    A['slam']=mk(.62,20,[(0,ld),(.07,dict(ld,neck=14,head=30,pitch=12)),(.20,sq),(.40,dict(sq,pitch=4,curve=-1.4)),(.62,t0)])
    hi=k((20,-16),(0,-18),(46,-86),(32,-84),neck=-58,head=-6,pitch=-9,x=-9,jaw=1.15,tail=-30,curve=.8,hy=-24,hr=10);sp=k((40,6),(-10,6),(0,-30),(-16,-26),neck=-2,head=2,pitch=6,x=9,jaw=1.25,tail=-60,curve=.2,hy=4,hr=-14);cl=dict(sp,neck=14,head=14,jaw=.02,x=11,pitch=9,hr=-20,hy=0)
    A['slash']=mk(1.5,20,[(0,st),(.14,dict(st,neck=-8,head=20,x=-2)),(.38,hi),(.50,dict(hi,x=-10.5,neck=-62)),(.57,sp),(.63,cl),(.73,dict(cl,hy=22,hr=18,neck=6)),(.84,dict(cl,hy=-26,hr=-16,neck=12)),(1.02,dict(t0,x=5)),(1.28,dict(t1,x=2)),(1.5,st)],shk(.34,.52))
    s0=k((60,16),(44,14),(66,-88),(54,-92),neck=-26,head=24,pitch=10,x=2,jaw=.3,tail=-70,curve=-2.8);s1=k((50,12),(36,10),(58,-96),(46,-94),neck=-14,head=20,pitch=4,x=1,jaw=.45,tail=-36,curve=-.8)
    A['skid']=mk(.9,18,[(0,w(_O.run[3])),(.10,s0),(.34,dict(s0,pitch=8)),(.56,s1),(.72,dict(s1,neck=-6,hy=18)),(.9,t0)])
    h=_O.howl;top=dict(h[1],jaw=.95)
    A['roar']=mk(1.5,16,[(0,st),(.18,w(_O.up,neck=10,head=22)),(.42,w(h[0],jaw=.6)),(.54,w(top)),(.80,w(top,neck=top['neck']-4,head=top['head']-5)),(1.08,w(top)),(1.25,w(h[0],jaw=.5)),(1.5,st)],lambda t,q:dict(q,neck=q['neck']+(1.6*math.sin(t*26) if .5<t<1.15 else 0)))
    g0=w(_O.hurt[1],neck=20,head=30,pitch=7,jaw=.5,f1=(40,-52),f2=(24,-56),b1=(34,-64),b2=(18,-60),hy=-26);g1=dict(g0,neck=27,head=20,jaw=.8,hy=20,pitch=9,curve=-1.4)
    A['stagger']=lp([g0,g1,dict(g0,neck=15,hy=6),g1],12,8,dict(head=.06,jaw=.05,tail=.1))
    d=_O.death;A['death']=mk(1.5,16,[(0,st),(.12,d[0]),(.26,dict(d[0],neck=-64,head=-36,jaw=1.1,pitch=-13)),(.52,d[1]),(.74,d[2]),(.84,dict(d[2],y=-.6)),(.96,dict(d[2],pitch=2)),(1.2,dict(d[3],eye=1)),(1.5,d[3])])
    def turn(u_): q=gline([(0,w(_O.prowl[0])),(.34,w(_O.prowl[1])),(.67,w(_O.prowl[2])),(1,w(st))],u_,{},ST);b=math.sin(3.14*u_);return dict(q,hy=-10+46*b*(1-u_)+20*b,curve=-1.5*b,pitch=2*b)
    A['turn']=turning(turn);return ground(A,dict(idle=1,crouch=1,tired=1,slash=1,roar=1,stagger=1,slam=lambda t:.4+.6*bl(t,0,.1),skid=lambda t:bl(t,-.04,.1),death=lambda t:1-bl(t,.3,.55)))
FAST=dict(slash=(6,17),slam=(0,5),crouch=(0,6),skid=(0,5),death=(1,15),leap=(0,20),roar=(0,8))      # この間だけ 全部のコマを使う。ほかは2コマに1枚
def same(n,i):
    if n=='roar' and i>8: return 9+(i-9)%4 if i<18 else i-i%2
    if n=='crouch' and i>7: return 8+i%2
    if n in FAST: a,z=FAST[n];return i if a<=i<=z or i%2==0 else i-1
    return i
if __name__=='__main__': run('red_wolf',frames(),draw,build,SIZE,k=KS,spp=44,clip=lambda q:264,same=same)
