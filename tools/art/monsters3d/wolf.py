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
if __name__=='__main__': run('hungry_wolf',dense(old('wolf').ANIMS,2),draw,build,SIZE,k=KS,spp=44,clip=lambda q:111)
