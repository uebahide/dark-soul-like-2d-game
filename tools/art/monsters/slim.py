"""細身で すばやい敵の体の組み立て（刺客・双剣士・狩人・剣聖で使う）。頭・布・武器は、それぞれのファイルが自分で描く。
姿勢 p：x,h＝腰の場所、lean＝前かがみ、nfx/nfy・ffx/ffy＝手前と奥の足、na/fa＝手前と奥の手（胴から見た場所）、wa/wb＝武器の向き、hd＝頭の向き、fl＝布のなびき"""
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from realistic import *
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1),(o[0]+math.cos(math.atan2(dy,dx))*L_,o[1]+math.sin(math.atan2(dy,dx))*L_)
D=dict(x=0,y=0,h=21,lean=16,nfx=-8,nfy=0,ffx=10,ffy=0,na=(11,8),fa=(14,14),wa=20,wb=-20,hd=0,fl=2,k=0,spin=0)
def Q(**k): d=dict(D);d.update(k);return d
class Body:
    """1つの姿勢の 関節の場所"""
    def __init__(s,p,W,H,G,CX,z=1.):
        s.A=Parts(W,H);s.p=p;s.z=z;s.G=G;s.W=W;s.hip=(CX+p['x'],G-p['h']*z-p['y']);s.a=math.radians(p['lean'])
        c=s.T(1.6,23);n=math.radians(p['lean']*.35);s.hc=(c[0]+math.sin(n)*5*z+1,c[1]-math.cos(n)*5*z);s.r=math.radians(p['hd'])
        s.sn=s.T(-2.6,18.5);s.sf=s.T(4,18.5);s.en,s.hn=ik(s.sn,s.T(*p['na']),10.5*z,10.5*z,1);s.ef,s.hf=ik(s.sf,s.T(*p['fa']),10.5*z,10.5*z,1)
    def T(s,u,v): u*=s.z;v*=s.z;return (s.hip[0]+v*math.sin(s.a)+u*math.cos(s.a),s.hip[1]-v*math.cos(s.a)+u*math.sin(s.a))
    def R(s,x,y): x*=s.z;y*=s.z;return (s.hc[0]+x*math.cos(s.r)-y*math.sin(s.r),s.hc[1]+x*math.sin(s.r)+y*math.cos(s.r))
    def leg(s,far,c,cb,boot,kn=None):
        z=s.z;p=s.p;A=s.A;sh=.55 if far else 1;fx,fy=(p['ffx'],p['ffy']) if far else (p['nfx'],p['nfy']);f=(s.hip[0]+fx*z,min(s.G-1.6,s.G-1.6-fy*z-p['y']));o=(s.hip[0]+(1.8 if far else -1.6)*z,s.hip[1]);k,f=ik(o,f,11*z,11.6*z,-1)
        A.put(c,[[P(o,3.3*z),P(mid(o,k,.55),2.9*z),P(k,1.9*z)]],rad=2*z,shade=sh,blot=.6,blotc=cb,grit=.12);A.put(c,[[P(k,1.9*z),P(mid(k,f,.35,-.5),2*z),P(f,1.3*z)]],rad=1.6*z,shade=sh,blot=.6,blotc=cb,grit=.12)
        A.put(boot,[[P(mid(k,f,.45),1.9*z),P(f,1.5*z)],[P(add(f,(-1,.2)),1.4*z),P(add(f,(2*z,.4)),1.3*z),P(add(f,(5*z,.8)),.7*z)]],rad=1.3*z,shade=sh,grit=.15)
        if kn: kn(k,f,sh)
    def arm(s,far,c,cb,hand,wrap=None):
        z=s.z;A=s.A;sh=.58 if far else 1;o,e,h=(s.sf,s.ef,s.hf) if far else (s.sn,s.en,s.hn)
        A.put(c,[[P(o,2.5*z),P(mid(o,e,.5),2.1*z),P(e,1.6*z)]],rad=1.6*z,shade=sh,blot=.6,blotc=cb,grit=.12);A.put(c,[[P(e,1.6*z),P(mid(e,h,.35),1.8*z),P(h,1.1*z)]],rad=1.4*z,shade=sh,blot=.6,blotc=cb,grit=.12)
        if wrap: wrap(e,h,sh)
        A.put(hand,[[P(h,1.6*z),P(X(h,20,1.4*z),1.4*z)]],rad=1*z,shade=sh*1.05)
def smear(A,c,o,r1,r2,a0,a1,k=.8,W=None):
    """剣の あとに のこる 三日月の光"""
    N=18;pts=[X(o,a0+(a1-a0)*i/N,r2) for i in range(N+1)]+[X(o,a1+(a0-a1)*i/N,r2-(r2-r1)*math.sin(math.pi*(1-i/N)**.6)) for i in range(N+1)]
    A.put(c,polys=[pts],rad=1.2,shade=1.25,drop=0,grit=0)
