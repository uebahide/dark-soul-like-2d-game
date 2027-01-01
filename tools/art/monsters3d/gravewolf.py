# 墓守の大狼（第1ステージのボス、立体）：たてがみは死人のうで、わき腹の穴の中で青い魂の火がもえる。首に墓守のかね、背中に負けた者たちの剣。前足は人の手の形。
# 動きの数字は tools/art/monsters/big_wolf.py の物をそのまま使う。_2 のついた動きは第2形態（目が赤く、うでがさわぎ、火が強い）
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from beast import *
from motion import tl,gloop,gline,turning,bl as bl
from flesh import hand
KS=3.84/(U*44.9);SIZE=(232,141,131.2,107.2);KIT=Kit();G={};r_=math.radians
def sword(L,w=.95,broken=0):
    """z＝柄の方、原点＝ささった所"""
    u=U;b=lambda *v:V(*v)*u;t=.26;pts=[(-w*.8,-3),(w*.8,-3),(w,L*.66),(-w,L*.66)];o=[K.obj('bl',[V(x,y*t*(1 if abs(x)<.1 else .35),z)*u for y in(-1,1) for x,z in pts]+[V(0,-t,-3)*u,V(0,-t,L*.66)*u,V(0,t,-3)*u,V(0,t,L*.66)*u],[(0,8,9,3),(8,1,2,9),(4,7,11,10),(10,11,6,5),(0,3,7,4),(1,5,6,2)],'iron',False)]
    o+=[tube([b(-2.9,0,L*.66),b(0,0,L*.69),b(2.9,0,L*.66)],[.42*u,.55*u,.42*u],'rust',6),tube([b(0,0,L*.66),b(0,0,L*.97)],[.42*u,.38*u],'grip',7),Sdf().ball(b(0,0,L),.78*u).mesh('pm','rust',.2*u)];return o
def build():
    u=U;fu=((.20,.185,.195),(.080,.072,.084));mat('fur',*fu,.75,.6,22,ao=.06,aod=.9,stretch=(.35,1,1));mat('hfur',(.165,.15,.16),(.060,.053,.062),.75,.6,26,ao=.05,aod=.9,stretch=(.35,1,1));mat('tuft',(.25,.235,.245),(.115,.105,.118),.75,0,20,ao=.03);mat('dfur',(.058,.050,.062),(.024,.021,.028),.75,0,20,ao=.03);mat('pale',(.36,.335,.325),(.22,.20,.20),.75,0,20,ao=.02)
    mat('dark',(.012,.009,.012),(.005,.004,.006),.35,0,ao=0);mat('eye',(1.,.50,.05),emit=5.);mat('eyr',(1.,.03,.015),emit=6.);mat('tooth',(.74,.66,.50),(.36,.25,.15),.4,.4,22,ao=.02);mat('bone',(.66,.58,.44),(.27,.18,.11),.5,.4,20,ao=.04);mat('mouth',(.24,.030,.032),(.09,.010,.014),.28,.4,20,ao=.02);mat('tongue',(.50,.13,.13),(.30,.06,.07),.3,0,ao=0);mat('claw',(.30,.26,.22),(.10,.08,.07),.4,0,ao=0)
    mat('skin',(.40,.375,.315),(.155,.15,.125),.6,.8,20,ao=.04,aod=.9);mat('nail',(.055,.042,.042),(.025,.018,.018),.3,0,ao=0);mat('iron',(.27,.26,.27),(.15,.07,.04),.4,.5,16,metal=.55,ao=.03,lo=.4,hi=.6);mat('rust',(.22,.105,.05),(.08,.035,.02),.6,.6,20,metal=.3,ao=.03);mat('grip',(.10,.06,.04),(.04,.025,.02),.8,.5,30,ao=.02);mat('bell',(.42,.29,.10),(.13,.14,.08),.35,.4,16,metal=.6,ao=.04)
    mat('fire',(.06,.36,1.),emit=5.);mat('hot',(.30,.75,1.),emit=8.);mat('cav',(.05,.012,.018),(.02,.006,.01),.5,.5,20,ao=.02)
    def more(d,T,J): 
        d.ball(T(.8,-.4,-4.6),(8.0*u,3.6*u,4.5*u),k=.9*u,sub=1).ball(T(.8,-.4,4.6),(7.*u,2.*u,4.*u),k=.9*u,sub=1)
    hole=lambda p,n:abs(p[1])>1.5*u and -9*u<p[0]-.8*u<9*u and abs(p[2]/u-21)<5.4
    fl=lambda p,n:V(-1,0,-.55) if p[2]>10*u else V(-.35,0,-1)
    G['b']=b=Beast(BIG,res=.0105,more=more,furs=[dict(m='tuft',count=1150,tries=24,L=lambda p:3.0*u if p[2]>13*u else 1.5*u,flow=fl,w=.50*u,seed=1,lift=.30,where=lambda p,n:p[2]>5*u and not hole(p,n) and n[2]<.6),
      dict(m='fur',count=950,tries=24,L=lambda p:2.8*u if p[2]>13*u else 1.4*u,flow=fl,w=.50*u,seed=7,lift=.30,where=lambda p,n:p[2]>5*u and not hole(p,n) and n[2]<.6),
      dict(m='dfur',count=800,tries=30,L=lambda p:(3.0+2.4*max(0,min(1,(p[0]/u-2)/9)))*u,flow=lambda p,n:V(-1,0,.1),w=.62*u,seed=2,lift=.6,where=lambda p,n:n[2]>.35 and p[2]>20*u and p[0]>-21*u),
      dict(m='dfur',count=300,tries=90,L=lambda p:4.2*u,flow=lambda p,n:V(-1,0,-.6),w=.6*u,seed=3,lift=.5,where=lambda p,n:p[0]<-20.5*u),
      dict(m='pale',count=300,tries=40,L=lambda p:3.8*u,flow=lambda p,n:V(-.6,0,-1),w=.5*u,seed=4,lift=.3,where=lambda p,n:n[2]<-.2 and p[2]>10*u and p[0]>6*u)])
    b.ribs=[[p+V(.0,0,0) for p in q] for q in b.ribs];b.ribcage('bone',.60);body=('hip','loi','rib','che')
    b.add('cv',Sdf(.5*u).ball(b.T(.8,-.4,0),(8.4*u,1.5*u,4.7*u)).mesh('cv','cav',.3*u),body)
    for i in range(10): p=b.T(10-i*2.9,-8.9+1.9*math.sin(i/9*math.pi));b.add('sp',cone(p,p+V(-.9,0,2.5-.1*i)*u,1.05*u,'bone',6),body)
    for n in('fR','fL'):      # 人の手のように長い前足の指
        f=b.J[n][3];g=-1 if n=='fR' else 1
        for i in range(4):
            y=(-1.5+i*1.0);L=(4.2,5.2,5.3,4.5)[i];a=f+V(1.0,y*.7,-.1)*u;k=f+V(1+L*.45,y*1.1,.45)*u;t=f+V(1+L*.85,y*1.3,-.75)*u;b.add('fg',tube(curve([a,k,t],4),[.72*u]*3+[.62*u]*3+[.5*u]*(len(curve([a,k,t],4))-6),'skin',7),(n+'3',));b.add('nl',cone(t,t+V(1.9,y*.1,-.35)*u,.46*u,'nail',6),(n+'3',))
    for (x,a,l,s,w) in((-9,-118,15,2.2,1.),(-2,-74,17,1.6,1.05),(-14.5,-150,11.5,-3.2,1.)):
        p=b.T(x,-5.6 if s>0 else -4.2,s);d=V(math.cos(r_(a)),-.10 if s>0 else -.42,-math.sin(r_(a)));F=frame(d,V(.75,-.66,0));os_=sword(l,w)
        for o in os_:
            v=np.zeros(len(o.data.vertices)*3,'f');o.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)@F.T+p;o.data.vertices.foreach_set('co',v.astype('f').ravel());o.data.update();b.add('sw',o,('hip',) if x<-5 else ('loi',))
        b.add('wd',Sdf(.4*u).ball(p+d*1.5*u,(1.7*u,1.4*u,1.0*u)).mesh('wd','mouth',.25*u),('hip',) if x<-5 else ('loi',))
    head(KIT.add,big=1,skin='hfur')
    A=KIT.add
    for i in range(15): A('hd%d'%i,*hand('skin','nail',0 if i%3 else -1,th=.0135,cl=.03,res=.006),k=.80)
    for i in range(15): A('sb%d'%i,Sdf(.3*u).ball((0,0,0),(1.5*u,1.5*u,1.0*u)).mesh('sb','mouth',.3*u))
    A('col',K.ring('c',5.3*u,0,'iron',t=.85*u),*[cone((math.cos(a)*5.6*u,math.sin(a)*5.6*u,0),(math.cos(a)*7.6*u,math.sin(a)*7.6*u,0),.6*u,'iron',5) for a in np.linspace(0,6.28,9)[:-1]])
    bl=Sdf(.25*u).ball((0,0,-1.1*u),(1.15*u,1.15*u,1.0*u)).cap((0,0,-1.3*u),(0,0,-3.4*u),1.15*u,1.75*u,k=.3*u)
    for i in range(5): bl.ball((0,0,(-3.4-i*.38)*u),((1.8+i*.30)*u,(1.8+i*.30)*u,.34*u),k=.2*u)
    A('bell',bl.mesh('bl','bell',.2*u),K.obj('l',*torus(.75*u,.24*u,1.),'iron'),Sdf().ball((0,0,-4.9*u),.85*u).mesh('ck','dark',.2*u))
    for i in range(6): A('ch%d'%i,K.obj('l',*torus(1.25*u,.36*u,.62),'iron'))
def draw(q):
    u=U;J=G['b'].put(q);T={};g=q['rage'];put_head(T,J,q,HK);T['eyr' if g>.5 else 'eye']=T['head']
    if not q['eye']>=.5: T.pop('eyr',0);T.pop('eye',0)
    nk,nu=J['nk'],J['nu'];N=lambda s,o,y=0:J['nb']+(nk*s+nu*o+V(0,y,0))*u;ar=q['arms']+g*.45;sw=q['sway'];base=q['neck']-90
    for i in range(15):
        far=i<7
        if far: a=base-62+ar*48+math.sin(i*2.1+sw*.5)*13;l=4.4+ar*1.5+(i%3)*.6;cl=(-34 if i%2 else 26)*(1-ar*.6);o=N(-6+i*2.7,4.0-i*.15,(1.2,3.6,.2)[i%3]);la=(.10,.50,-.15)[i%3]
        else: j=i-7;a=base-78+ar*58+math.sin(j*1.7+sw*.5+1)*17;l=4.6+ar*1.6+(j*2%3)*.6;cl=(30 if j%2 else -38)*(1-ar*.6);o=N(-7+j*2.5,(2.6,-.2,1.4)[j%3],-(4.2,5.0,4.7)[j%3]);la=-(.35,.65,.5)[j%3]*(1-.3*ar)
        d=lambda b_:norm(V(math.cos(r_(b_)),la,-math.sin(r_(b_))));e=o+d(a)*l*u;h=e+d(a+cl)*l*.95*u;f=d(a+cl*1.25);s=norm(e-o)
        tubes('am%d'%i,curve([o-s*.8*u,o*.5+e*.5,e,e*.5+h*.5,h],3),np.interp(np.linspace(0,1,13),[0,.25,.5,.62,1],[1.15*u,1.08*u,.86*u,.98*u,.58*u]),'skin',8)
        T['hd%d'%i]=(h+f*.1*u,frame(f,V(.2,-.5 if i%2 else .6,-.8)));T['sb%d'%i]=(o+s*.1*u,frame(s,V(0,1,.1)))
    c=N(8.2,-.2);T['col']=(c,frame(nk,V(0,1,.1)));bt=c-nu*5.6*u+V(0,-1.6,0)*u;t=r_(q['bell']*26);T['bell']=(bt+V(math.sin(t),0,-math.cos(t))*1.5*u,Ry(-math.degrees(t)))
    p=c+nu*4.4*u+V(-.2,-3.4,0)*u
    for i in range(6): d=V(-math.sin(r_(-20+i*7+sw*2)),-.16 if i<3 else .05,-math.cos(r_(-20+i*7)));p2=p+norm(d)*1.9*u;T['ch%d'%i]=((p+p2)/2,frame(V(0,1,0) if i%2 else V(1,.2,0),norm(d))@Ry(90));p=p2
    KIT.put(T);m=J['mid']*.55+J['chest']*.45;fw,up=J['fw'],J['up'];k=.8+.45*g
    for i,(x,z,h_,rr) in enumerate(((3.6,-3.4,6.4,2.2),(-.4,-2.8,5.6,1.9),(-4.2,-2.2,4.4,1.5),(6.2,-2.6,4.6,1.5))):
        o=m+(fw*(x-4.)+up*z)*u;w=math.sin(sw*1.3+i*2.1);P=[o+(up*h_*k*v+fw*(-.9*v*v+w*.9*v)+V(0,-1.9+w*.3*v,0))*u for v in(0,.18,.4,.65,1.)];R_=np.array([.5,1.,.82,.45,.04])*rr*k*u;tubes('fr%d'%i,P,R_,'fire',8);tubes('ht%d'%i,[o+(a_-o)*.62+V(0,-.5,0)*u for a_ in P],R_*.52,'hot',7)
    if not q['eye']>=.5:
        for i in range(4):
            for n in('fr','ht'): DYN[n+str(i)].location=(0,0,-60)
    else:
        for i in range(4):
            for n in('fr','ht'): DYN[n+str(i)].location=(0,0,0)
def frames():
    """怪物の動き：低く ねじって ためて ぴたりと止まり、一気にはじける。終わったら立ち姿へ ゆっくり戻る。
    前の絵の数字（big_wolf.py）を、時間を決めた曲線でつなぐ"""
    O=old('big_wolf');P=O.Q;w=lambda q,**o:dict(q,**o);A={};st=('eye','rage');I=O.idle;i0=I[0];C0,C1=O.crouch;L0,L1,L2=O.leap;S0,S1,S2=O.slam;s_=O.slash;v=O.sweep;R=O.roar;k0,k1,k2=O.skid;g0,g1=O.stagger;D=O.death
    i0=w(i0,hy=0,hr=0);LG=dict(neck=.02,head=.045,hr=.04,hy=.03,jaw=.0,tail=.08,arms=.06,bell=.05,pitch=-.03,x=-.03,curve=-.03);X=lambda q:dict(dict(hy=0,hr=0),**q)
    def mk(T,fps,keys,add=None): return tl(T,fps,[(a,X(q)) for a,q in keys],LG,st,add)
    sw=lambda q,t,f=4.:w(q,sway=q['sway']+t*f)
    shk=lambda a,b,k=1.:(lambda t,q:w(q,neck=q['neck']+k*1.1*math.sin(t*84),head=q['head']+k*1.6*math.sin(t*97),x=q['x']+.25*k*math.sin(t*90),arms=q['arms']+.05*math.sin(t*60)) if a<t<b else q)
    lp=lambda ps,n,fps,lag:(lambda r:(r[0],1,[w(q,sway=6.283*i/n) for i,q in enumerate(r[2])]))(gloop([X(w(q,sway=0)) for q in ps],n,fps,lag,st))
    A['idle']=lp(I,12,9,dict(neck=.05,head=.1,tail=.12,bell=.1));A['walk']=lp(O.walk,14,14,dict(neck=.06,head=.1,tail=.12,bell=.06));A['run']=lp([w(O.run[0],hy=0),O.run[1],O.run[2],O.run[3]],10,20,dict(neck=.06,head=.09,tail=.12,bell=.08))
    c_=w(C0,neck=9,head=6,arms=.2);cl=w(C1,x=-5,neck=15,head=-2,jaw=.7,arms=.75,curve=-1.6,hy=-14)
    A['crouch']=mk(1.0,14,[(0,i0),(.14,w(i0,neck=-22,head=6,y=-1,arms=.3)),(.34,c_),(.55,cl),(1.0,w(cl,x=-6,jaw=.85,arms=.9))],shk(.45,1.0,.7))
    A['leap']=mk(.62,18,[(0,w(L0,pitch=-20,f1=(60,-60),f2=(46,-64),b1=(-30,-20),b2=(-20,-20),jaw=.6,curve=1.8)),(.12,L0),(.30,L1),(.46,w(L2,pitch=11)),(.60,w(L2,pitch=16,neck=16,head=4))])
    A['slam']=mk(.84,20,[(0,w(S0,pitch=13,y=0,neck=20,head=10)),(.07,w(S0,pitch=9,neck=8,head=26,jaw=.9)),(.18,S1),(.34,w(S1,neck=6,pitch=6)),(.56,S2),(.84,i0)])
    b_=s_[3];hi=w(b_,neck=-60,head=-12,x=-10,pitch=-5,jaw=1.15,arms=.7,curve=1.,hy=-26,hr=10)
    A['slash']=mk(1.12,24,[(0,i0),(.10,w(s_[0],neck=-4,head=24,x=-2,pitch=2)),(.25,w(hi,x=-8,neck=-54)),(.33,hi),(.38,w(hi,x=-10.5,neck=-61)),(.435,w(s_[4],neck=0,head=0,jaw=1.2,x=8,pitch=5,hr=-16,hy=6)),(.48,w(s_[5],x=11,neck=15,pitch=7,hr=-20)),(.56,w(s_[5],x=10,neck=4,head=18,hr=16,hy=18)),(.64,w(s_[5],x=9,neck=12,head=8,hr=-14,hy=-20)),(.80,w(s_[6],x=6,pitch=2)),(.94,w(s_[7],x=2)),(1.12,i0)],shk(.27,.39))
    up=w(v[3],pitch=-26,x=-4,neck=-56,head=24,arms=.7,jaw=.7,hy=-12)
    A['sweep']=mk(1.04,24,[(0,i0),(.10,w(v[0],pitch=3,neck=-4,f1=(14,-30))),(.24,w(v[3],pitch=-20)),(.32,up),(.38,w(up,pitch=-27)),(.44,w(v[4],x=7,neck=4,jaw=1,hy=10)),(.52,w(v[5],x=9,pitch=8,f1=(20,-4),neck=8,hr=12)),(.66,w(v[5],x=8,pitch=5,f1=(18,-6))),(.82,w(v[6],x=4)),(1.04,i0)],shk(.27,.385))
    r0=w(R[1] if len(R)>1 else R[0]);top=R[-1];lowp=w(i0,neck=14,head=26,pitch=3,arms=-.1)
    def rs(t,q): a=bl(t,.5,.62)*(1-bl(t,2.45,2.6));return w(q,neck=q['neck']+a*2.2*math.sin(t*22),head=q['head']+a*3*math.sin(t*27+1),jaw=q['jaw']+a*.14*math.sin(t*31),arms=q['arms']+a*.14*math.sin(t*19),bell=q['bell']*(1-a)+a*1.25*math.sin(t*14),sway=q['sway']+t*3)
    A['roar']=mk(3.0,12,[(0,i0),(.22,lowp),(.42,w(top,neck=-56,head=-44,jaw=.6,arms=.7)),(.54,w(top,neck=-70,head=-64,jaw=1.0,arms=1.35)),(1.2,w(top,neck=-60,head=-52)),(1.8,w(top,neck=-68,head=-62,arms=1.3)),(2.45,w(top,neck=-62,head=-54)),(2.72,w(i0,neck=-26,head=-2,jaw=.5,arms=.4)),(3.0,i0)],rs)
    Ts=1.15;A['skid']=mk(Ts,16,[(0,w(O.run[3],arms=.3)),(.09,w(k0,pitch=10,neck=-26,head=22,curve=-2)),(.28,k0),(.46,w(k1,hy=16)),(.66,w(k2,hy=-16)),(.86,w(k1,neck=6)),(.98,w(k1,f1=(34,0),f2=(18,0),b1=(42,-74),b2=(30,-72),pitch=3,neck=-10,head=14)),(Ts,i0)],lambda t,q:sw(q,t))
    f,l,ps=gloop([X(w(g0,sway=0)),X(w(g1,sway=0)),X(w(g0,sway=0,neck=14,jaw=.8)),X(w(g1,sway=0,neck=24))],12,7.5,dict(head=.06,jaw=.05,tail=.1),st);A['stagger']=(f,l,[w(q,sway=6.283*i/12) for i,q in enumerate(ps)])
    A['death']=mk(1.5,18,[(0,i0),(.10,D[0]),(.24,w(D[0],neck=-66,head=-40,jaw=1.2,arms=1.5,pitch=-14)),(.46,D[1]),(.66,D[2]),(.76,w(D[3],pitch=3)),(.84,w(D[3],y=-.6)),(.94,D[3]),(1.15,D[4]),(1.45,D[5])],lambda t,q:sw(q,t,2))
    W=O.walk;A['turn']=turning(lambda u:X(gline([(0,X(W[1])),(.33,X(W[2])),(.66,X(W[3])),(1,i0)],u,{},st)))
    for n in list(A):
        if n not in('death','turn'): f,l,ps=A[n];A[n+'_2']=(f,l,[w(q,rage=1) for q in ps])
    return A
FAST=dict(slash=(8,13,0),sweep=(8,13,0),slam=(0,4,0),crouch=(0,5,0),skid=(0,5,0),death=(11,16,1),leap=(0,5,0))      # この間だけ 全部のコマを使う（はやい所）。ほかは2コマに1枚
def same(n,i):
    b=n.replace('_2','')
    if b=='roar': return 9+(i-9)%6 if 9<=i<28 else i if i<9 or i%2==0 else i-1      # ほえている間は 8枚をくり返す
    if b=='stagger': return i-(i%3==2)
    if b=='crouch' and i>8: return 8+i%2
    if b in FAST: a,z,k=FAST[b];return i if a<=i<=z or i%2==k%2 or i==0 else i-1
    return i
if __name__=='__main__': run('grave_wolf',frames(),draw,build,SIZE,k=KS,spp=44,clip=lambda q:264,same=same)
