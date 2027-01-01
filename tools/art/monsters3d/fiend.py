# 血ぬれの怨骨（立体）：墓場の骸骨の、強くて凶悪な なかま。大きな ぎざぎざの剣（右の肩口に立てて持つ＝案2）・つめ・きば・長い髪・赤い目
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import skeleton as S
from skeleton import *
S.WALK=32
S.ST=dict(DIG,helm=0,bone=(.64,.55,.45),stain=(.20,.035,.022),eye=(1.,.035,.01),eyeE=1.9,lo=.38,rag=(.12,.022,.025),rag2=(.035,.010,.014),iron=(.20,.10,.08),link=(1.,.12,.05),skull=1.52,claw=1,hair=1,shield=0,blade=(1.22,.060,2.6),belly=.5,ragl=1.25,ragw=1.1,swing=(1.,.45,.35))
S.H_.update(sw=.20,ua=.31,fa=.30);S.KS=1.2;S.SIZE=(200,128,118,70)
def a_slam(t):
    """怪物の動き：低くねじって止まり、とびあがって 一気にたたきつける"""
    S_=swing('Sword_Regular_Combo',[(0,.86),(.20,1.10),(.40,1.19),(.47,1.45),(.53,1.60),(.66,1.64),(.86,1.80),(1.3,2.1)],bl(t,0,.16)*(1-bl(t,.90,1.26)),t)
    k=spline([(0,dict(l=0,t=0,h=0)),(.2,dict(l=10,t=-16,h=20)),(.40,dict(l=14,t=-34,h=48)),(.53,dict(l=12,t=22,h=-30)),(.64,dict(l=18,t=30,h=-38)),(.78,dict(l=8,t=14,h=24)),(.95,dict(l=3,t=4,h=-8)),(1.3,dict(l=0,t=0,h=0))],t)
    j=np.random.RandomState(int(t*30+.5)).randn(4)*(1 if .22<t<.42 else .5 if .62<t<.8 else 0);S_=bend(S_,k['l']+j[0]*2,k['t']+j[1]*3,0,k['h']*.6+j[2]*8)
    e=spline([(0,dict(e=0)),(.46,dict(e=0)),(.525,dict(e=1)),(.68,dict(e=1)),(.84,dict(e=0)),(1.3,dict(e=0))],t)['e'];return rec(S_,1.05*e,hr=k['h']*.7+j[3]*5,jaw=.3+4*bl(t,.2,.42)*(1-bl(t,.7,.95)),t=t)
def a_up(t):
    """下から上へ斬り上げる（のびる腕のあとに つづく）"""
    S_=swing('Sword_Regular_A',[(0,.13),(.12,.18),(.24,.205),(.31,.26),(.38,.285),(.55,.31),(1.,.43)],bl(t,0,.10)*(1-bl(t,.62,.98)),t);k=spline([(0,dict(l=0,t=0,h=0)),(.22,dict(l=20,t=-26,h=-30)),(.34,dict(l=-8,t=16,h=26)),(.46,dict(l=-16,t=22,h=34)),(.7,dict(l=-3,t=4,h=-8)),(1.,dict(l=0,t=0,h=0))],t)
    e=spline([(0,dict(e=0)),(.23,dict(e=0)),(.31,dict(e=1)),(.44,dict(e=.9)),(.60,dict(e=0)),(1.,dict(e=0))],t)['e'];q=rec(bend(S_,k['l'],k['t'],0,0),0,hr=k['h'],jaw=.3+4*bl(t,.15,.3)*(1-bl(t,.5,.8)),t=t);J=q['J']
    if e>.01:
        a,el,H=J['armR'];u=bl(t,.25,.42);d=norm(V(.94,-.05,-.20+1.0*u));d=norm(norm(H-el)*(1-min(1,e)*.85)+d*min(1,e)*.85);H=el+d*(H_['fa']+e);H[2]=max(H[2],.15);J['armR']=(a,el,H);w=norm(J['sdir']*(1-min(1,e))+norm(V(.9-.5*u,0,-.1+1.1*u))*min(1,e));J['sdir']=land(H,w,1.34);q['ext']=e
    return q
def a_claw(t,**k): S_=mixS(stance(0),up(mir(ual('Zombie_Scratch',warp([(0,.30),(.18,.50),(.32,.82),(.44,.95),(.9,1.8)],t))[0]),.8),bl(t,0,.1)*(1-bl(t,.45,.72)));S_=bend(S_,-14*bl(t,0,.16)+38*bl(t,.18,.32)-24*bl(t,.4,.7),16*bl(t,0,.16)-30*bl(t,.18,.32)+14*bl(t,.4,.7),0,0);return rec(S_,t=t,**k)
def keyed(q): return hum(q,H_)
def fly(l):
    """髪は、頭の動きに おくれて なびく"""
    p=None
    for q in l:
        if 'J' not in q: continue
        c=q['J']['neck']+q['J']['Rh']@V(.05,0,.2);v=V(0,0,0) if p is None else np.clip((p-c)*5.5,-1.3,1.3);p=c;q['hairv']=tuple(V(-.15,0,0)+v)
    return l
def frames():
    a=S.frames();Dq.update(lean=30,aB=22,eB=40,oB=22,ywB=-6);Q=S.Q;hl=dict(head=0);an=S.frames()
    for q in an['attack'][2][10:20]:
        if q.get('ext',0)>.3 and q['wep']<90: q['aF']+=5;q['wep']+=9
    cr=dict(lean=74,lF=74,kF=-120,lB=32,kB=-112,aF=-46,eF=26,wep=-62,aB=52,eB=14,skr=-22,jaw=3.5,tw=-20,hairv=(-.2,0,.1))
    st=dict(lF=46,kF=-44,lB=-34,kB=-14)
    sweep=[Q(lean=50,aF=20,eF=30,wep=52,tw=-30),Q(lean=60,aF=-14,eF=14,wep=-66,jaw=2,tw=-44,**st),Q(lean=62,aF=-18,eF=14,wep=-70,jaw=2,tw=-48,**st),Q(aF=70,eF=4,ext=1.0,wep=72,lean=50,jaw=4,tw=10,hairv=(-.9,0,.3),**st),Q(aF=112,eF=6,ext=1.0,wep=118,lean=28,jaw=4,tw=30,hairv=(-.7,0,0),**st),Q(aF=117,eF=6,ext=1.0,wep=124,lean=25,jaw=4,tw=32,**st),Q(aF=80,eF=40,ext=.4,wep=130,lean=30,tw=10),Q()]
    claw=[Q(aB=146,eB=30,lean=14,tw=30,**hl),Q(aB=166,eB=30,lean=4,tw=40,**hl),Q(aB=95,eB=2,lean=56,tw=-30,**st,**hl),Q(aB=50,eB=2,lean=62,tw=-40,**st,**hl),Q(aB=46,eB=8,lean=54,tw=-34,lF=40,kF=-40,lB=-30,kB=-16,**hl)]
    up=lambda b,h,f=.5:Q(soil=h/22,fly=f,bury=b,aF=140,eF=26,wep=200,aB=150,eB=14,lean=20,jaw=4,skr=-22,hairv=(-.2,0,-.3))
    rb=lambda s,y:Q(lean=s,skr=-32+y,jaw=4.6+y*.1,aF=50,eF=60,wep=150+y,aB=66,eB=46,oF=40,oB=44,lF=24,kF=-26,lB=-24,kB=-18,tw=0,hy=-26)
    an.update(attack3=(22,0,fill(sweep,2)),claw=(22,0,fill(claw,2)),tunnel=(20,1,[dict(soilonly=1,soil=h/22,fly=f) for h,f in((4,.1),(5.4,.2),(6.4,.3),(5.4,.15),(5,.1),(6.2,.25),(7,.35),(5.4,.2))]),
      burst=(28,0,[dict(soilonly=1,soil=.5,fly=.2),dict(soilonly=1,soil=.52,fly=.6)]+fill([up(1.5,12),up(.72,10,.9),up(.1,6,1.),up(0,4,.8),Q(lean=16,aF=130,eF=26,wep=200,aB=130,eB=20,jaw=4,skr=-22),Q(lean=30,jaw=3)],2)),
      crouch=(24,1,[Q(**dict(cr,x=.02*i,jaw=3.5-i*.3)) for i in(0,1,2,1)]),
      pounce=(16,1,fill([Q(lean=70,lF=-44,kF=-40,lB=-66,kB=-14,aF=128,eF=14,wep=130,aB=108,eB=6,skr=-18,jaw=4,lift=.30,tw=-16,hairv=(-1.2,0,.5)),Q(lean=74,lF=-50,kF=-30,lB=-62,kB=-20,aF=124,eF=14,wep=126,aB=102,eB=10,skr=-20,jaw=4.4,lift=.30,tw=-16,hairv=(-1.2,0,.3))],2,True)),
      stuck=(10,1,fill([Q(lean=76,lF=62,kF=-92,lB=-20,kB=-50,aF=34,eF=14,wep=22,aB=40,eB=6,skr=20),Q(lean=72,lF=62,kF=-92,lB=-20,kB=-50,aF=38,eF=10,wep=22,aB=44,eB=8,skr=10,jaw=2)],2,True)),
      roar=(20,1,fill([rb(-6,0),rb(-10,-5)],2,True)))
    st0=stance(0);S0=rec(st0)['J'];C=an['crouch'][2];P=an['pounce'][2];K_=an['stuck'][2];R_=an['roar'][2];mx=lambda A,B,u,q,**k:dict(q,J=mixJ(A,B,u),**k)
    def crouch(t): q=C[int(t*24)%len(C)];return mx(S0,keyed(q),bl(t,0,.20)*(1+.0),dict(q,x=0,lean=q['lean']+4*bl(t,.2,.55)),t=t)
    def pounce(t): a,b=keyed(C[0]),keyed(P[0]);c=keyed(P[2]);d=keyed(K_[0]);J=mixJ(mixJ(a,b,bl(t,0,.12)),c,bl(t,.12,.34));return dict(P[0],J=mixJ(J,d,.45*bl(t,.38,.52)),t=t)
    def stuck(t):
        y=max(0,math.sin(t*15))*(1-bl(t,.62,.72));q=mixq(K_[0],K_[2],y);return dict(q,J=mixJ(mixJ(keyed(P[2]),keyed(q),.5+.5*bl(t,0,.07)),S0,bl(t,.70,1.0)),t=t)
    def roar(t): q=mixq(R_[0],R_[2],.5+.5*math.sin(t*50));return dict(q,J=mixJ(S0,keyed(q),bl(t,0,.14)*(1-bl(t,.52,.76))),t=t)
    b=an['burst'][2][:10];B=keyed(b[-1]);an.update(attack=once(1.3,30,a_slam),attack3=once(1.,30,a_up),claw=once(.72,30,lambda t:a_claw(t,**hl)),crouch=once(.6,30,crouch),pounce=once(.54,30,pounce),stuck=once(1.02,30,stuck),roar=once(.78,30,roar),burst=(28,0,b+[dict(Q(),J=mixJ(B,S0,bl(j,0,9)),jaw=4*(1-j/10),hairv=(0,0,0)) for j in range(1,10)]))
    for n in an: fly(an[n][2])
    an['_skull']=(1,0,[Q(only=1,lean=0,hy=-20,skr=4,jaw=3.5,hairv=(-1.2,0,.2))]);return an
if __name__=='__main__':
    S.ANIM=frames();S.TRAIL.update(attack=(a_slam,.475,.545),attack3=(a_up,.235,.40));run('bone_fiend',S.ANIM,draw,build,S.SIZE,clip=clip,post=post,k=S.KS,spp=40,extra=lambda im,n,i:small(im,'fiend_skull',68,68))
