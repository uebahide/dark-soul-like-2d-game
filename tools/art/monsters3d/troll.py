# 墓背負いのトロール（立体）：背中に墓石が3つめりこんだ、こけだらけの巨人。引きぬいた木をこん棒にしている。動きの名前・秒数は tools/art/monsters/troll.py と同じ
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import *
from motion import tl,gloop,gline,turning,gait,arms_from,flow,smooth,land
H_=dict(th=.40,sh=.36,ua=.46,fa=.46,to=.60,sw=.355,hw=.165,an=.11);KS=2.0;SIZE=(250,176,162,112);KIT=Kit();G={};U=.0222
# 墓石：胸（または腰）から見た場所、外への角度（後ろへ）、大きさ、どちらについているか
GR=((-.30,-.12,-.19,66,1.14,'pel'),(-.40,-.06,.13,48,1.34,'che'),(-.24,-.13,.42,22,1.42,'che'))
def shape(d,J):
    limb(d,J,(.135,.100),(.118,.088),(.175,.125),(.130,.098),calf=.03,bi=.03,foot=1.55,sd=(.165,.155,.155),k=.03)
    C,p=J['C'],J['pel'];d.ball(p+V(-.01,0,-.01),(.225,.27,.17),k=.06).ball(p+V(.05,0,.14),(.275,.305,.235),k=.07).ball(C+V(.0,0,.22),(.255,.35,.22),k=.07).ball(C+V(-.10,0,.38),(.235,.32,.17),k=.07).cap(C+V(.0,0,.42),J['neck']+V(.09,0,.0),.15,.125,k=.06)
    for s in(1,-1): d.ball(C+V(.17,s*.13,.25),(.095,.14,.09),k=.03).cap(C+V(-.06,s*.12,.48),C+V(-.02,s*.32,.42),.10,.09,k=.05).ball(p+V(-.15,s*.11,-.05),(.12,.13,.13),k=.04)
    r=np.random.RandomState(5)
    for i in range(34): a=r.uniform(-2.6,2.6);z=r.uniform(.0,.62);d.ball(p+V(.02+.285*math.cos(a),.325*math.sin(a),z),r.uniform(.020,.038),k=.02,sub=0)
def stone(s=1.):
    w,h,t=.165*s,.25*s,.050*s;pts=[(-w,-h),(w,-h),(w,h*.45)]+[(w*math.cos(a),h*.45+h*.55*math.sin(a)) for a in np.linspace(.25,math.pi-.25,9)]+[(-w,h*.45)];pts[6]=(pts[6][0],pts[6][1]-.03*s);pts[5]=(pts[5][0]-.015,pts[5][1]-.045*s);n=len(pts)
    vs=[V(x*k,y*q,z) for y,k in((-t,.90),(-t*.7,1.),(t*.7,1.),(t,.90)) for x,z in pts for q in(1,)];vs=[V(v[0],v[1],v[2]*(1 if i//n in(1,2) else .95)) for i,v in enumerate(vs)]
    fs=[tuple(range(n)),tuple(range(3*n,4*n))[::-1]]+[(r*n+i,(r+1)*n+i,(r+1)*n+(i+1)%n,r*n+(i+1)%n) for r in range(3) for i in range(n)];o=[K.obj('grave',vs,fs,'stone',False)]
    bx=lambda a,b,r,m='dark':tube([a,b],r,m,5)
    for y in(-t-.001,t+.001): o+=[bx((0,y,h*.62),(0,y,-h*.18),.0165*s),bx((-w*.46,y,h*.34),(w*.46,y,h*.34),.0165*s),bx((w*.72,y,h*.55),(w*.34,y,h*.12),.006*s),bx((w*.34,y,h*.12),(w*.55,y,-h*.35),.006*s)]
    d=Sdf(.03)
    for x,y,z,r in((-.11,-.03,-.20,.065),(.02,-.03,-.225,.06),(.12,.02,-.19,.06),(-.13,.0,.13,.035),(.09,-.03,-.13,.028),(-.05,0,.235,.030)): d.ball((x*s,y*s,z*s),(r*s,r*s*.75,r*s*.8))
    o.append(d.mesh('ms','moss',.010));return o
def skull():
    s=Sdf(.012).ball((0,0,.02),(.050,.046,.050)).cap((.018,-.014,-.030),(.018,.014,-.030),.024,.024);return [s.mesh('sk','bone',.007)]+[Sdf().ball((.040,g*.020,.010),(.016,.014,.016)).mesh('e','dark',.006) for g in(1,-1)]+[Sdf().ball((.050,0,-.016),(.008,.008,.011)).mesh('n','dark',.005)]
def build():
    sk=((.215,.245,.18),(.075,.115,.045));mat('skin',*sk,.6,.9,6,ao=.12,aod=.85,attr='rest',lo=.34,hi=.60);mat('skin2',*sk,.6,.8,8,ao=.07,aod=.85,lo=.34,hi=.6);mat('moss',(.085,.155,.035),(.030,.055,.014),.95,.9,26,ao=.05);mat('stone',(.27,.27,.285),(.085,.105,.075),.85,.8,10,ao=.04,lo=.36,hi=.6)
    mat('bark',(.17,.105,.065),(.045,.028,.02),.9,1.,14,ao=.05,stretch=(1,1,.16));mat('wood',(.40,.27,.15),(.20,.12,.07),.7,.4,18,ao=.0);mat('bone',(.58,.51,.36),(.22,.13,.06),.5,.3,20,ao=.03);mat('dark',(.014,.012,.014),(.006,.005,.006),.9,0,ao=0);mat('eye',(1.,.33,.03),emit=3.2);mat('cloth',(.095,.070,.055),(.035,.026,.022),.95,.6,20,ao=.06);mat('wound',(.26,.022,.018),(.07,.008,.01),.35,.5,18,ao=.03);mat('blood',(.16,.012,.012),(.07,.006,.008),.35,.3,30,ao=0);mat('iron',(.20,.19,.19),(.10,.05,.03),.45,.4,12,metal=.5,ao=0)
    M=G['man']=Man(H_,shape,'skin',.020,soft=.09,R=dict(th=.15,sh=.11,ua=.12,fa=.10,pel=.21,bel=.25,che=.24,nk=.12),fur=dict(m='moss',count=900,L=lambda p:.055,flow=lambda p,n:V(-.3,0,-1)+n*.3,w=.011,lift=.45,where=lambda p,n:(n[2]>.25 and p[2]>1.25) or (n[0]<-.3 and p[2]>.95 and math.sin(p[1]*13+p[2]*9)>.1)))
    A=KIT.add;A('hdR',*hand('skin2',None,1,th=.021),k=1.95);A('hdL',*hand('skin2',None,1,th=.021),k=1.95);A('hdO',*hand('skin2',None,0,th=.021),k=1.95)
    # 頭：小さくて低い。大きな下あご
    s=Sdf(.03).ball((-.02,0,.09),(.125,.125,.115)).ball((.05,0,.065),(.11,.11,.085)).ball((-.05,0,.02),(.13,.14,.10),k=.05).cap((.128,0,.085),(.172,0,.040),.032,.042,k=.02)
    for g in(1,-1): s.cap((.108,g*.020,.118),(.080,g*.105,.136),.034,.028,k=.014).ball((.112,g*.056,.092),(.034,.030,.022),k=.008,sub=1).ball((.07,g*.085,.035),(.06,.04,.045)).ball((.190,g*.022,.026),(.016,.012,.010),k=.005,sub=1)
    o=[s.mesh('head','skin2',.008),Sdf().ball((.105,0,.090),(.028,.080,.028)).mesh('d','dark',.01)]
    for g in(1,-1): o.append(Sdf(.01).cap((-.02,g*.115,.085),(-.075,g*.20,.115),.045,.008,sq=(1,.4,1)).mesh('ear','skin2',.007));o.append(Sdf().ball((.122,g*.056,.090),.0125).mesh('e','eye',.005))
    o.append(Sdf(.03).ball((-.03,.02,.19),(.09,.08,.035)).ball((.03,-.05,.175),(.05,.04,.03)).mesh('ms','moss',.010));A('head',*o,k=1.32)
    jw=Sdf(.03).cap((-.01,-.095,.0),(.125,-.050,-.045),.055,.055).cap((-.01,.095,.0),(.125,.050,-.045),.055,.055).ball((.13,0,-.045),(.065,.085,.055)).ball((.05,0,-.05),(.10,.10,.05));oj=[jw.mesh('jaw','skin2',.008),Sdf().ball((.09,0,-.006),(.085,.065,.018)).mesh('mo','blood',.008)]
    for y,x,L in((-.088,.085,.085),(-.060,.150,.060),(-.022,.178,.045),(.022,.178,.050),(.060,.150,.060),(.088,.085,.085)): oj.append(tube(curve([(x,y,-.02),(x+.016,y*1.06,L*.5),(x+.004,y*1.02,L)]),np.linspace(.0165,.003,13),'bone',7))
    oj.append(Sdf(.03).ball((.10,-.03,-.085),(.07,.05,.03)).ball((.05,.05,-.09),(.06,.04,.03)).mesh('ms','moss',.010));A('jaw',*oj,k=1.32)
    # こん棒：根こそぎにした木
    d=Sdf(.05).cap((0,0,-.20),(0,0,.16),.050,.062).cap((0,0,.16),(.02,0,.55),.065,.115).cap((.02,0,.55),(-.01,.0,1.02),.118,.158)
    for x,y,z,X_,Y_,Z_ in((-.10,0,.60,-.25,-.02,.76),(.12,-.02,.82,.26,-.05,.97),(-.13,-.06,.90,-.26,-.10,1.08),(.08,.1,.70,.16,.22,.82),(.03,-.13,.66,.07,-.24,.76),(.10,0,.48,.20,.03,.58)): d.cap((x,y,z),(X_,Y_,Z_),.045,.014)
    o=[d.mesh('club','bark',.014),K.cyl('cut',.118,.03,(-.01,0,1.165),0,'wood',n=14) if hasattr(K,'cyl') else Sdf().ball((-.01,0,1.15),(.11,.11,.035)).mesh('cut','wood',.012),Sdf(.03).ball((-.11,-.03,.80),(.05,.08,.11)).ball((-.08,-.07,.95),(.05,.06,.07)).mesh('ms','moss',.012),Sdf(.03).ball((.10,-.10,1.0),(.07,.06,.10)).ball((.08,-.12,.84),(.04,.03,.08)).mesh('bd','blood',.010)];A('wep',*o)
    for i,(x,y,z,a,sc,_) in enumerate(GR): A('gr%d'%i,*stone(sc));A('wd%d'%i,Sdf(.02).ball((0,0,0),(.13,.08,.045)).ball((.05,.02,.01),(.06,.06,.04)).mesh('wd','wound',.012),cone((.03,0,.0),(.06,.01,.10),.018,'bone',6),cone((-.05,.01,.0),(-.07,.0,.08),.016,'bone',6))
    A('rock',*stone(1.2))
    for i in range(5): A('sk%d'%i,*skull(),k=1.35)
def pose(q):
    J=dict(q['J']) if 'J' in q else hum(q,H_)
    J['sdir']=land(J['armR'][2]+norm(J['hfR'])*.13,J['sdir'],1.15,.09,.05);return J      # こん棒が地面にもぐらない
def draw(q):
    g=lambda k,d=0:q.get(k,d);J=pose(q);T={};M=G['man']
    if g('only'):
        M.put(J,False);KIT.put({'rock':(V(.0,0,1.2),Rz(K.CAMYAW))})
        for o in DYN.values(): o.location=(0,0,-50)
        return
    M.put(J);rk=g('rock')>=.5;put_hands(T,J,names=('hdR','hdO' if rk or g('ho') else 'hdL'),pal=((.3,1,0),(.2,-1,0)));hp=J['neck']+J['Rh']@V(.13,0,-.01);T['head']=(hp,J['Rh']);T['jaw']=(hp+J['Rh']@V(.01,0,-.02),J['Rh']@Ry(g('jaw')*24))
    h=J['armR'][2]+norm(J['hfR'])*.13;w=norm(J['sdir']);e=norm(np.cross(V(0,1,0),w)) if abs(w[1])<.75 else V(0,0,-1);T['wep']=(h,frame(w,e))
    Rc,C,Rp,pel=J['Rc'],J['C'],J['Rp'],J['pel'];n=int(g('n',3))
    for i,(x,y,z,a,sc,b) in enumerate(GR):
        R=Rc if b=='che' else norm_mix(Rp,Rc);r=math.radians(a);o=V(-math.sin(r),-.10,math.cos(r));p=C+R@V(x,y,z)
        if i<n: T['gr%d'%i]=(p,frame(R@norm(o),R@norm(V(math.cos(r),-.55,math.sin(r)))))
        else: T['wd%d'%i]=(p+R@V(.10 if i<2 else .05,.02,.0 if i<2 else -.10),frame(R@norm(o),R@V(math.cos(r),0,math.sin(r))))
    if rk: f=norm(J['hfL']);T['rock']=(J['armL'][2]+f*.34,frame(norm(f+V(0,0,.25)),V(.9,-.45,0)))
    for i in range(5): a=math.radians(-100+i*36);d=V(.325*math.cos(a)+.035,.335*math.sin(a),.0);T['sk%d'%i]=(pel+Rp@(d+V(0,0,.01+.012*(i%2))),Rp@Rz(math.degrees(a)+8))
    KIT.put(T);t=g('t')*6.28
    for i in range(11):
        a=math.radians(-150+i*30);d=V(math.cos(a),math.sin(a),0);o=pel+Rp@V(.285*d[0]+.025,.315*d[1],.0);nn=norm(Rp@d)
        strip('r%d'%i,o,np.cross(V(0,0,1),nn),lambda u:V(0,0,-1)+nn*.22*(1-u)+V(.06,0,0)*math.sin(t+i*1.7+u*2),.115,.30+.10*((i*7)%3)/2,'cloth',i,th=.014)
    Rh=J['Rh']
    for i in range(5): y=(i-2)*.040;strip('b%d'%i,T['jaw'][0]+T['jaw'][1]@(V(.145-abs(y)*.5,y,-.115)*1.1),Rh@V(0,1,0),lambda u:V(0,0,-1)+V(.10,0,0)*math.sin(t+i+u*2),.030,.13+.05*(i%2),'moss',i+20,th=.010)
    for s in 'LR': S,e,H=J['arm'+s];wraps('wa'+s,J,(e,H),(.66,.80),(.118,.100),'iron',.014,5)
def norm_mix(A,B):
    x=norm(A[:,0]+B[:,0]);y=A[:,1]+B[:,1];y=norm(y-x*(x@y));return np.column_stack([x,y,np.cross(x,y)])
def o(**k):
    """前の絵の数字から"""
    d=dict(h=36,lean=24,nfx=-13,nfy=0,ffx=15,ffy=0,ca=70,ce=30,ka=17,ha=70,he=26,hd=4,jaw=.15,rock=0,x=0);e={}
    for a in list(k):
        if a not in d: e[a]=k.pop(a)
    d.update(k);q=dict(lean=d['lean'],skr=d['hd'],jaw=d['jaw'],rock=d['rock'],x=d['x']*U,aF=90-d['ca'],eF=d['ce'],wep=90-d['ka'],aB=90-d['ha'],eB=d['he'],oF=22,oB=22,loF=10,loB=10,tw=-10,hy=-16,pk=.4,ck=1.05,n=3,ho=0,**legs(d,H_,34.));q.update(e);return q
D0=dict(h=36,lean=24,nfx=-13,nfy=0,ffx=15,ffy=0,ca=70,ce=30,ka=17,ha=70,he=26,hd=4,jaw=.15,rock=0,x=0,t=0,tw=-10,hy=-16,oF=22,oB=22,loF=10,loB=10,ywF=0,ww=0,pk=.4,ck=1.05,ho=0,n=0)
def R_(**k):
    """前の絵の数字。足は地面の同じ所に残す（x＝腰だけが動く）"""
    d=dict(D0,**k);d['nfx']-=d['x']*1.;d['ffx']-=d['x']*1.;return d
ST=('ho','rock','n')
LG=dict(x=-.03,h=-.03,lean=-.03,tw=-.05,nfx=-.03,ffx=-.03,ca=.01,ce=.02,ka=.03,ywF=0,ww=.02,hd=.03,hy=.03,jaw=.01,ha=.04,he=.06)
def frames():
    """怪物の動き：ねじって ためて 止まり、一気にはじける。終わったら ゆっくり立ち姿へ"""
    i0=R_();idle=[i0,R_(h=35.4,hd=7,ca=76,ha=72,t=1.57,lean=25),R_(h=34.8,hd=10,ca=78,ha=74,t=3.14,lean=26,tw=-8),R_(h=35.4,hd=7,ca=75,ha=72,t=4.71,lean=25)]
    w=lambda q,**o:dict(q,**o);lg=LG
    def mk(T,fps,keys,lag=lg,add=None): f,l,ps=tl(T,fps,keys,lag,ST,add);return (f,l,[o_(w(q,t=q['t']+6.283*(i/fps)*.5)) for i,q in enumerate(ps)])
    shk=lambda *ab:(lambda t,q:w(q,ca=q['ca']+1.6*math.sin(t*88),lean=q['lean']+.7*math.sin(t*71),hd=q['hd']+2*math.sin(t*95)) if any(a<t<b for a,b in ab) else q)
    f,l,ps=gloop([w(q,t=0) for q in idle],16,10,dict(hd=.1,ca=.06,ha=.1,jaw=.06),ST);A={'idle':(f,l,[o_(w(q,t=6.283*i/16)) for i,q in enumerate(ps)])}
    S0=hum(A['idle'][2][0],H_)
    def wk(u):
        J=arms_from(gait(u,H_,lean=22,drop=.05,stride=1.0,tw=9,spread=1.5,low=.58),S0,1.,.07*math.sin(u*6.283));return dict(A['idle'][2][0],J=J,t=6.283*u,jaw=.15+.15*max(0,math.sin(u*12.57)))
    A['walk']=(WF,1,[wk(i/20) for i in range(20)])
    u=dict(oF=26);hi=R_(ca=-108,ce=34,ka=-146,lean=-7,nfx=-18,ffx=15,hd=-12,jaw=1,h=35.5,tw=-40,hy=-8,**u);c0=R_(ca=92,ce=18,ka=44,lean=33,h=31,hd=12,tw=-22,x=-2,nfx=-15,ffx=15,jaw=.3);hit=R_(ca=24,ce=12,ka=4,lean=46,nfx=-20,ffx=26,h=28,hd=6,jaw=.9,x=5,tw=28,oF=6);dn=R_(ca=32,ce=12,ka=5,lean=51,nfx=-20,ffx=26,h=26.5,hd=17,jaw=.3,x=6,tw=29,oF=6)
    A['slam']=mk(.86,28,[(0,i0),(.12,c0),(.32,w(hi,ca=-98,lean=0)),(.44,w(hi,lean=-11,ca=-116,tw=-44)),(.52,w(hi,lean=-11,ca=-117,tw=-44)),(.60,hit),(.64,dn),(.71,w(dn,h=28.5,lean=47,hd=8,ca=30)),(.84,dn)],lg,shk((.36,.52)))
    # こん棒が めりこんで ぬけない：2回ひっぱって、3回目に肩へかつぐ
    pl=w(dn,h=30,lean=36,hd=-8,jaw=.9,tw=18,x=2);A['down']=mk(1.1,20,[(0,dn),(.16,w(dn,hd=24,jaw=.6,h=26)),(.32,pl),(.42,w(dn,lean=49)),(.56,w(pl,lean=33,h=31)),(.66,w(dn,lean=47,h=27.5)),(.80,R_(ca=52,ce=22,ka=14,lean=18,h=34,hd=-10,jaw=.8,tw=-6,x=-2,nfx=-17,ffx=19)),(.92,R_(ca=78,ce=34,ka=26,lean=20,h=35,hd=2,tw=-16,nfx=-14,ffx=16)),(1.1,i0)],lg)
    sw=lambda y,**k:R_(**dict(dict(ca=22,ce=8,ka=-2,ywF=y,ww=y-12,oF=4),**k))
    A['sweep']=mk(1.16,28,[(0,i0),(.12,R_(ca=48,ce=22,ka=10,ywF=-20,ww=-30,oF=14,lean=27,h=34,tw=-4)),(.32,sw(-116,lean=12,nfx=-14,ffx=17,hd=-4,jaw=.5,tw=-52,hy=6)),(.44,sw(-126,lean=7,nfx=-14,ffx=17,hd=-7,jaw=.8,tw=-62,hy=12,x=-2)),(.48,sw(-126,lean=7,nfx=-14,ffx=17,hd=-7,jaw=.8,tw=-62,hy=12,x=-2)),(.56,sw(0,lean=35,nfx=-18,ffx=22,h=31,hd=2,jaw=.9,x=4,tw=20)),(.63,sw(58,lean=30,nfx=-18,ffx=21,h=31.5,jaw=.6,x=5,tw=48,hy=-26)),(.76,sw(66,lean=27,nfx=-18,ffx=21,h=32,jaw=.4,x=4,tw=50,hy=-24)),(.94,R_(ca=44,ce=24,ka=12,ywF=24,ww=14,oF=16,lean=26,h=34.5,tw=12)),(1.14,i0)],lg,shk((.36,.49)))
    t1=R_(ha=-122,he=36,lean=0,hd=-8,jaw=.9,nfx=-17,ffx=15,tw=28,oB=16,ho=1,x=-2);t0=R_(ha=-140,he=30,lean=20,hd=10,jaw=.5,tw=16,ho=1,oB=10);t3=R_(ha=-10,he=0,lean=42,hd=0,jaw=1,nfx=-19,ffx=24,h=30.5,ca=96,ka=40,tw=-42,ho=1,x=4)
    gr=lambda q:w(q,rock=1.)
    A['take']=mk(1.1,26,[(0,i0),(.20,t0),(.30,w(t0,lean=26,ha=-144,jaw=.8)),(GT,gr(w(t0,lean=12,ha=-132))),(.52,gr(w(t1,lean=-4))),(.68,gr(w(t1,lean=-8,ha=-128,tw=32))),(.72,gr(w(t1,lean=-8,ha=-128,tw=32))),(.775,w(t3,ha=-40,lean=32)),(.83,t3),(.92,w(t3,ha=14,lean=38,tw=-38)),(1.1,i0)],dict(lg,ha=.01,he=.02),shk((.56,.72)))
    k0=R_(h=20,lean=46,hd=24,jaw=.5,nfx=-22,ffx=17,ca=50,ce=34,ka=-6,ha=74,he=10);k1=R_(h=19,lean=50,hd=30,jaw=.7,nfx=-22,ffx=17,ca=52,ce=34,ka=-7,ha=76,he=10);hu=R_(lean=6,hd=-20,jaw=1.1,ca=92,ha=96,h=35,x=-4,tw=-30)
    A['kneel']=mk(2.4,12,[(0,hu),(.16,w(k1,h=17.5,lean=54)),(.32,w(k0,h=20.5)),(.8,k1),(1.3,k0),(1.75,k1),(1.95,w(k0,h=22,lean=50,hd=14,jaw=.8,ca=44)),(2.2,R_(h=31,lean=36,hd=-4,jaw=.8,nfx=-15,ffx=16)),(2.4,i0)],dict(hd=.06))
    A['hurt']=mk(.5,24,[(0,hu),(.08,w(hu,lean=0,hd=-28,x=-6)),(.22,R_(lean=18,hd=6,jaw=.7,ca=84,ha=88,h=34.5,x=-2,tw=-18)),(.5,i0)],lg)
    d3=dict(lF=-84,kF=-4,lB=-80,kB=-8,fF=50,fB=50,lift=.20,ck=1.04,pk=.98);a=[o(**w(hu,n=0)),o(**w(k1,n=0)),o(lean=70,h=15,x=4,hd=40,nfx=-32,ffx=-16,ca=40,ce=0,ka=2,ha=36,jaw=.5),o(lean=84,h=6,x=2,hd=60,ca=14,ce=0,ka=0,ha=14,he=0,jaw=.3,**d3)];A['death']=(22,0,[dict(q,t=i*.15,n=0) for i,q in enumerate(flow(a,6)[:-4])])
    A['turn']=turning(lambda u_:dict(A['idle'][2][0],J=arms_from(gait(.1+.45*u_,H_,lean=22,drop=.06,spread=1.5,low=.58),S0),t=3*u_))
    B={}
    for k,(f,l,ps) in A.items(): B[k]=(f,l,[dict(q,n=0) for q in ps])
    for g in range(3):
        for k,(f,l,ps) in A.items(): B['%s_g%d'%(k,g)]=(f,l,[dict(q,n=g+1) for q in ps])
    ANIM.update(B);B['_grave']=(1,0,[o(only=1)]);return B
GT=.34;WF=14;ANIM={}
def o_(d): q=o(**{k:v for k,v in d.items()});return q
def tip(q): J=pose(q);h=J['armR'][2]+norm(J['hfR'])*.13;w=norm(J['sdir']);return [pix(h+w*l,SIZE[0]*2,0,SIZE[2]*2,SIZE[3]*2,KS) for l in(1.15,.45)]
CL=lambda q:326
def post(im,n,i,q):
    """墓石は、体の上にかさねる小さな絵に分ける（_g0〜_g2。石が1つ多い絵との ちがいだけ）。4組を1組と少しにして、メモリーを減らす"""
    if '_g' in n and n[0]!='_':
        from PIL import Image
        b,g=n.split('_g');g=int(g);p=b if g==0 else '%s_g%d'%(b,g-1);A=np.asarray(finish('/tmp/m3/grave_troll%s/%s_%03d.png'%('/L' if LEFT else '',p,i),clip=CL(q))).astype(int);B=np.asarray(im).astype(int);m=(np.abs(A[...,:3]-B[...,:3]).max(-1)*(B[...,3]>0)>20)|((A[...,3]==0)&(B[...,3]>0))
        def nb(m): p=np.pad(m,1).astype(int);return sum(np.roll(p,(a,b),(0,1)) for a in(-1,0,1) for b in(-1,0,1))[1:-1,1:-1]
        m&=nb(m)>=5
        # いちばん大きな かたまり（墓石）の近くだけ残す
        c=np.argwhere(m)
        if len(c)<30: return Image.fromarray(np.zeros_like(B).astype('uint8'),'RGBA')
        o=np.median(c,0);far=np.abs(np.argwhere(np.ones_like(m)).reshape(*m.shape,2)-o).max(-1)>70;m&=~far;return Image.fromarray((B*m[...,None]).astype('uint8'),'RGBA')
    T=dict(slam=(.52,.63),sweep=(.48,.63))
    if n not in T: return im
    a,b=T[n];L=ANIM[n][2];t=i/28
    if not a<t<b+.10: return im
    e=min(t,b)*28;S=[]
    for j in range(41): f=max(a*28,e-j*2.6/40);k=int(f);S.append(tip(mixq(L[k],L[min(k+1,len(L)-1)],f-k)))
    return swoosh(im,smooth(S,3),(1.,.93,.84),.85*(1-max(0,t-b)/.14))
if __name__=='__main__': run('grave_troll',frames(),draw,build,SIZE,k=KS,spp=32,clip=CL,post=post,extra=lambda im,n,i:small(im,'troll_grave',52,60))
