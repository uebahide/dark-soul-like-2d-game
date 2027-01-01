# 血ぬれの怨骨（立体）：墓場の骸骨の、強くて凶悪な なかま。大きな ぎざぎざの剣（右の肩口に立てて持つ＝案2）・つめ・きば・長い髪・赤い目
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import skeleton as S
from skeleton import *
S.ST=dict(DIG,helm=0,bone=(.64,.55,.45),stain=(.20,.035,.022),eye=(1.,.035,.01),eyeE=1.9,lo=.38,rag=(.12,.022,.025),rag2=(.035,.010,.014),iron=(.20,.10,.08),link=(1.,.12,.05),skull=1.52,claw=1,hair=1,shield=0,blade=(1.22,.060,2.6),belly=.5,ragl=1.25,ragw=1.1,swing=(1.,.45,.35))
S.H_.update(sw=.20,ua=.31,fa=.30);S.KS=1.2;S.SIZE=(200,128,118,70)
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
    an['_skull']=(1,0,[Q(only=1,lean=0,hy=-20,skr=4,jaw=3.5,hairv=(-1.2,0,.2))]);return an
if __name__=='__main__':
    S.ANIM=frames();S.SWING.update(attack3=((5,8),),claw=());run('bone_fiend',S.ANIM,draw,build,S.SIZE,clip=clip,post=post,k=S.KS,spp=40,extra=lambda im,n,i:small(im,'fiend_skull',68,68))
