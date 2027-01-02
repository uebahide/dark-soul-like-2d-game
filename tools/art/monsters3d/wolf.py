# 飢えた狼（立体）：やせて、あばらが浮き出た狼。動きの数字は tools/art/monsters/wolf.py の物をそのまま使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from beast import *
KS=1.;SIZE=(96,61,54.4,44.8);KIT=Kit();G={}
def build():
    fu=((.215,.195,.185),(.095,.085,.085));mat('fur',*fu,.75,.6,26,ao=.05,aod=.9,stretch=(.35,1,1));mat('tuft',(.25,.225,.21),(.12,.105,.10),.75,0,20,ao=.03);mat('dfur',(.060,.050,.056),(.026,.022,.026),.75,0,20,ao=.03);mat('pale',(.40,.36,.31),(.25,.22,.19),.75,0,20,ao=.02)
    mat('dark',(.012,.009,.010),(.005,.004,.005),.4,0,ao=0);mat('eye',(1.,.52,.05),emit=6.);mat('tooth',(.80,.72,.55),(.5,.38,.24),.35,.2,20,ao=0);mat('mouth',(.20,.030,.032),(.08,.010,.014),.3,.3,20,ao=.02);mat('tongue',(.50,.13,.13),(.30,.06,.07),.3,0,ao=0);mat('claw',(.35,.31,.26),(.12,.10,.08),.4,0,ao=0)
    u=U;bk=lambda p,n:n[2]>.45
    fl=lambda p,n:V(-1,0,-.55) if p[2]>6*u else V(-.35,0,-1)
    mat('ribm',(.34,.30,.27),(.20,.17,.16),.6,.2,20,ao=.03);mat('flank',(.060,.050,.054),(.035,.028,.032),.8,.4,24,ao=.03)
    rib=lambda p,n:abs(n[1])>.45 and -10*u<p[0]<9*u and p[2]<27*u
    G['b']=b=Beast(WOLF,res=.0095,furs=[dict(m='tuft',count=560,tries=30,L=lambda p:2.9*u if p[2]>11*u else 1.0*u,flow=fl,w=.62*u,seed=1,lift=.30,where=lambda p,n:p[2]>5*u and not rib(p,n) and n[2]<.6),
      dict(m='fur',count=420,tries=30,L=lambda p:2.6*u if p[2]>11*u else .9*u,flow=fl,w=.60*u,seed=7,lift=.30,where=lambda p,n:p[2]>5*u and not rib(p,n) and n[2]<.6),
      dict(m='dfur',count=420,tries=40,L=lambda p:(2.6+3.0*max(0,min(1,(p[0]/u-2)/9))*(1 if p[0]<22*u else .6))*u,flow=lambda p,n:V(-1,0,.15),w=.85*u,seed=2,lift=.75,where=lambda p,n:n[2]>.42 and p[2]>15.5*u and p[0]>-20*u),
      dict(m='dfur',count=70,tries=90,L=lambda p:3.6*u,flow=lambda p,n:V(-1,0,-.5),w=.8*u,seed=3,lift=.6,where=lambda p,n:p[0]<-20*u),dict(m='tuft',count=90,tries=90,L=lambda p:3.6*u,flow=lambda p,n:V(-1,0,-.7),w=.8*u,seed=5,lift=.6,where=lambda p,n:p[0]<-19*u),
      dict(m='pale',count=150,tries=40,L=lambda p:3.0*u,flow=lambda p,n:V(-.6,0,-1),w=.65*u,seed=4,lift=.3,where=lambda p,n:n[2]<-.2 and p[2]>7*u and p[0]>3*u)])
    b.ribcage('ribm',.50)
    for g in(1,-1): b.add('fk',Sdf(.5*u).ball(b.T(1.5,-.9,g*2.7),(8.6*u,1.55*u,4.3*u)).mesh('fk','flank',.25*u),('hip','loi','rib','che'))
    mat('hfur',(.17,.15,.14),(.060,.052,.054),.75,.6,26,ao=.04,aod=.9,stretch=(.35,1,1));head(KIT.add,skin='hfur')
def draw(q): J=G['b'].put(q);T={};put_head(T,J,q);KIT.put(T)
_O=old('wolf');P_=_O.Q
def k(f1,f2,b1,b2,**o): return P_(f1=f1,f2=f2,b1=b1,b2=b2,**dict(dict(hy=-10,hr=0,sway=0),**o))
def frames():
    A=_O.ANIMS;st=dict(_O.idle[0],hy=-10,hr=0);w=lambda q,**o:dict(dict(st,**q),**o);I=[w(q) for q in _O.idle]
    low=k((44,-36),(30,-36),(64,-104),(54,-104),neck=8,head=2,pitch=3,x=-2,jaw=.25,tail=-26,curve=-.8)
    CR=[(0,st),(.11,k((22,-10),(4,-16),(40,-74),(26,-72),neck=-8,head=8,x=1)),(.27,low),(.37,k((46,-36),(33,-36),(67,-107),(52,-101),neck=9,head=1,pitch=1,x=-3,jaw=.3,tail=-22,curve=-.6)),(.50,k((50,-40),(38,-40),(72,-112),(62,-112),neck=12,head=0,pitch=7,x=-6,jaw=.4,tail=-14,curve=-1.8))]
    air=k((80,4),(64,4),(-52,-20),(-40,-26),neck=-24,head=-18,pitch=-1,jaw=1.25,tail=-92,curve=.6);sn=k((66,6),(50,6),(-34,-44),(-24,-50),neck=14,head=14,pitch=7,x=3,jaw=.05,tail=-84,curve=-.4);ld=k((46,8),(30,8),(10,-80),(22,-86),neck=-2,head=18,pitch=13,jaw=.05,tail=-96,curve=-1.6)
    LE=[(0,CR[-1][1]),(.06,k((52,-74),(38,-84),(-22,-24),(-8,-30),neck=-24,head=4,pitch=-17,x=2,jaw=.4,tail=-60,curve=1.4)),(.17,k((88,4),(70,0),(-60,-8),(-46,-12),neck=-14,head=-8,pitch=-11,x=2,jaw=.8,tail=-88,curve=1.4)),(.30,air),(.36,sn),(.44,ld)]
    BI=[(0,sn),(.07,dict(sn,neck=20,head=20,hy=-34,hr=18,pitch=9)),(.16,dict(sn,neck=6,head=12,hy=22,hr=-22,pitch=6)),(.25,dict(sn,neck=12,head=14,hy=-24,hr=14,pitch=8)),(.34,dict(ld,hy=-10))]
    T=SK
    SD=[(0,ld),(.10,k((60,16),(44,14),(66,-88),(54,-92),neck=-26,head=24,pitch=10,x=2,jaw=.15,tail=-70,curve=-2.8)),(T*.42,k((50,12),(36,10),(58,-96),(46,-94),neck=-18,head=18,pitch=4,x=1,jaw=.3,tail=-36,curve=-.8)),(T*.60,k((44,8),(28,6),(52,-88),(38,-84),neck=-24,head=14,pitch=2,jaw=.35,tail=-40,curve=-.2,hy=-22)),(T,st)]
    b0=w(_O.back[0]);BA=[(0,dict(b0,pitch=-6,neck=-4)),(.08,dict(b0,pitch=-17,f1=(64,-70),f2=(50,-76),b1=(10,-20),b2=(-2,-22),tail=-50)),(.22,dict(b0,pitch=-10,f1=(36,-40),f2=(20,-44),b1=(30,-34),b2=(18,-34))),(.32,k((34,-20),(18,-24),(58,-98),(46,-96),neck=-4,head=10,pitch=-3,jaw=.4,tail=-16,curve=-1.6)),(.5,st)]
    h=[w(q) for q in _O.howl];HW=[(0,st),(.10,w(_O.up,neck=6,head=18)),(.30,h[0]),(.42,h[1]),(.58,dict(h[1],neck=-63,head=-56)),(.72,h[1]),(.86,dict(h[0],jaw=.5)),(1.1,st)]
    s_=[w(q) for q in _O.snap];AT=[(0,st),(.10,s_[0]),(.22,dict(s_[1],curve=1.2,pitch=-4)),(.30,dict(s_[2],pitch=3)),(.37,s_[3]),(.46,dict(s_[3],hy=14,hr=-14)),(.56,s_[4]),(.8,st)]
    u_=[w(q) for q in _O.hurt];HU=[(0,u_[0]),(.06,dict(u_[0],neck=-58,hy=16,curve=1.5)),(.20,u_[1]),(.42,st)];d_=[w(q) for q in _O.death]
    tl=lambda ks:(lambda t:dict(bline(ks,t),sway=2*math.sin(t*8)))
    def turn(u): q=bline([(0,w(_O.prowl[0])),(.34,w(_O.prowl[1])),(.67,w(_O.prowl[2])),(1,st)],u);b=math.sin(3.14*u);return dict(q,hy=-10+46*b*(1-u)+20*b,curve=-1.5*b,pitch=2*b)
    # 待っている間：地面をかぐ（頭を下げて、鼻先を左右へ）・見回す（頭を上げて、こちら側と むこう側を見る）
    lo=w(st,f1=(24,-22),f2=(2,-18),neck=54,head=36,pitch=9,x=1,jaw=.12,tail=-8);SF=[(0,st),(.55,lo),(.85,dict(lo,neck=60,head=28,hy=16)),(1.05,dict(lo,neck=55,head=35,hy=20,jaw=.2)),(1.25,dict(lo,neck=60,head=28,hy=6)),(1.55,dict(lo,neck=56,head=33,hy=-30,jaw=.2)),(1.75,dict(lo,neck=61,head=28,hy=-34)),(1.95,dict(lo,neck=56,head=33,hy=-26)),(2.3,lo),(2.9,st)]
    up=w(st,neck=st['neck']-16,head=st['head']+6,tail=-16);LO=[(0,st),(.35,dict(up,hy=-38)),(1.05,dict(up,hy=-42,hr=4)),(1.5,dict(up,hy=34)),(2.15,dict(up,hy=38,hr=-4,jaw=.2)),(2.6,st)]
    return ground(dict(sniff=once(2.9,14,tl(SF)),look=once(2.6,14,tl(LO)),idle=(10,1,bflow(I,5,True)),walk=(22,1,bflow([w(q) for q in _O.prowl],4,True,dict(neck=-.3,head=-.5))),run=(36,1,bflow([w(q) for q in _O.run],5,True,dict(neck=-.3,head=-.45,tail=-.6))),
      crouch=once(.52,26,tl(CR)),leap=once(.46,28,tl(LE)),bite=once(.35,28,tl(BI)),skid=once(T,24,tl(SD)),howl=once(1.12,20,tl(HW)),attack=once(.8,28,tl(AT)),back=once(.52,26,tl(BA)),hurt=once(.44,26,tl(HU)),death=(28,0,bflow(d_,4)[:-3]),turn=turning(turn)),dict(sniff=1,look=1,idle=1,crouch=1,howl=1,attack=1,hurt=1,bite=lambda t:bl(t,-.04,.07),skid=lambda t:.4+.6*bl(t,0,.1),back=lambda t:bl(t,.24,.34),death=lambda t:1-bl(t,.1,.22)))
SK=.9
if __name__=='__main__': run('hungry_wolf',frames(),draw,build,SIZE,k=KS,spp=44,clip=lambda q:111)
