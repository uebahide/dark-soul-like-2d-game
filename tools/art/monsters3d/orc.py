# 肉切りのオーク（立体）：人の顔の皮のエプロンをつけた、太った豚の大男。大きな肉切り包丁と、くさりの鉤。動きの名前・秒数は tools/art/monsters/orc.py と同じ
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import *
from motion import *
H_=dict(th=.37,sh=.35,ua=.33,fa=.31,to=.52,sw=.30,hw=.135,an=.10);KS=1.40;SIZE=(190,130,118,80);KIT=Kit();G={}
def shape(d,J):
    limb(d,J,(.108,.082),(.088,.056),(.150,.100),(.096,.066),calf=.03,bi=.022,foot=1.35,sd=(.125,.12,.12),k=.03)
    C,p=J['C'],J['pel'];d.ball(p+V(0,0,-.02),(.185,.235,.15),k=.05).ball(p+V(.075,0,.12),(.245,.285,.225),k=.06).ball(C+V(.02,0,.20),(.205,.285,.20),k=.06).ball(C+V(-.06,0,.34),(.16,.26,.13),k=.06).cap(C+V(-.02,0,.38),J['neck']+V(.03,0,.0),.125,.11,k=.05)
    for s in(1,-1): d.ball(C+V(.125,s*.105,.235),(.09,.115,.085),k=.03).cap(C+V(-.05,s*.10,.40),C+V(-.03,s*.24,.36),.08,.07,k=.04).ball(p+V(-.13,s*.09,-.06),(.10,.11,.11),k=.04)
def build():
    mat('skin',(.275,.215,.145),(.085,.095,.045),.5,.7,8,ao=.10,aod=.85,attr='rest',lo=.30,hi=.62);mat('pink',(.30,.135,.10),(.13,.06,.04),.4,.4,16,ao=.03);mat('apr',(.36,.255,.165),(.13,.022,.016),.75,.5,8,ao=.08,attr='rest',lo=.36,hi=.6)
    mat('cloth',(.085,.060,.055),(.03,.02,.02),.95,.6,22,ao=.06);mat('iron',(.33,.315,.31),(.15,.06,.035),.38,.4,9,metal=.55,ao=.03,lo=.34,hi=.55);mat('edge',(.72,.70,.68),(.4,.25,.2),.25,.1,20,metal=.7,ao=0);mat('blood',(.22,.012,.012),(.10,.006,.008),.3,.3,30,ao=0)
    mat('wood',(.18,.10,.055),(.06,.03,.018),.8,.5,16,stretch=(1,1,.15));mat('bone',(.66,.57,.40),(.24,.13,.06),.5,.3,20,ao=.04);mat('dark',(.012,.006,.006),(.005,.003,.003),.8,0,ao=0);mat('eye',(1.,.26,.02),emit=3.);mat('hair',(.045,.032,.026),(.018,.012,.01),.7,0,ao=0);mat('scar',(.24,.06,.05),(.1,.02,.02),.5,0,ao=0)
    M=G['man']=Man(H_,shape,'skin',.016,soft=.07,R=dict(th=.13,sh=.085,ua=.095,fa=.07,pel=.18,bel=.22,che=.2,nk=.1),fur=dict(m='hair',count=420,L=lambda p:.075 if p[2]<2 else 0,flow=lambda p,n:V(-.5,0,-1),w=.007,lift=.5,where=lambda p,n:n[0]<-.35 and abs(p[1])<.22 and p[2]>.75))
    C,p=M.J['C'],M.J['pel'];top=C[2]+.30;bot=p[2]-.36;rows=[top+(bot-top)*i/11 for i in range(12)];T3=('pel','bel','che')
    G['apr']=drape('apron',M,'apr',T3,rows,-82,82,21,hem=(.05,.10,.0,.07,.02,.12,.04),far=.42)
    vs=[];fs=[]
    for a,z,k in((-22,C[2]+.05,1.15),(24,C[2]-.02,.9),(-4,p[2]-.14,1.)):      # ぬいあわせた顔：目と口のあな
        for da,dz,rx,rz in((-9,.045,.026,.030),(9,.045,.026,.030),(0,-.045,.034,.052)):
            v,f=spot(M,a+da*k,z+dz*k,rx*k,rz*k,.045);n=len(vs);vs+=v;fs+=[tuple(i+n for i in t) for t in f]
    G['holes']=skin_part('holes',M,vs,fs,'dark',T3);vs=[];fs=[]
    for i in range(13):
        v,f=spot(M,-70+i*11.5,p[2]+.045+.012*(i%2),.007,.040,.047,6);n=len(vs);vs+=v;fs+=[tuple(i+n for i in t) for t in f]
    G['st']=skin_part('st',M,vs,fs,'dark',T3)
    A=KIT.add;A('hdR',*hand('skin',None,1,th=.021),k=1.42);A('hdL',*hand('skin',None,1,th=.021),k=1.42)
    # 頭：豚
    s=Sdf(.03).ball((-.01,0,.115),(.135,.125,.125)).ball((.05,0,.075),(.115,.108,.085)).cap((.07,0,.065),(.165,0,.055),.072,.058).ball((-.03,0,.02),(.12,.13,.09),k=.05)
    for g in(1,-1): s.cap((.098,g*.018,.146),(.072,g*.100,.172),.030,.026,k=.014).ball((.055,g*.085,.045),(.06,.045,.05)).ball((.112,g*.052,.126),(.038,.030,.024),k=.008,sub=1).ball((.02,g*.11,.02),(.07,.05,.06))
    sn=Sdf(.012).cap((.165,0,.055),(.196,0,.050),.054,.049);[sn.ball((.222,g*.021,.055),(.028,.014,.020),k=.005,sub=1) for g in(1,-1)];[sn.cap((.15+i*.018,-.045,.10),(.15+i*.018,.045,.10),.012,.012,k=.006) for i in range(2)]
    o=[s.mesh('head','skin2',.008),sn.mesh('snout','pink',.006),Sdf().ball((.10,0,.125),(.03,.07,.03)).mesh('d','dark',.01)]
    for g in(1,-1):
        o.append(Sdf(.01).cap((-.02,g*.10,.18),(-.055,g*.165,.235),.040,.010,sq=(1,.45,1)).cap((-.055,g*.165,.235),(-.02,g*.215,.215),.022,.006,sq=(1,.5,1)).mesh('ear','pink',.006));o.append(Sdf().ball((.118,g*.050,.128),.0115).mesh('e','eye',.005))
        o.append(tube(curve([(.125,g*.062,.005),(.160,g*.085,.035),(.165,g*.088,.085),(.150,g*.080,.125)]),np.linspace(.019,.003,19),'bone',7))
    for i in range(3): o.append(tube([(.02+i*.02,-.128+i*.006,.16-i*.045),(.045+i*.02,-.118+i*.006,.18-i*.045)],.005,'dark',5))
    o.append(tube(curve([(.005,-.122,.09),(.045,-.118,.135),(.06,-.095,.19),(.05,-.06,.22)]),.006,'scar',6));r=np.random.RandomState(2)
    for i in range(46):
        a=r.rand()*.9-.15;y=(r.rand()-.5)*.10;b=V(.06-.20*a,y,.225-.10*a*a);o.append(cone(b,b+V(-.03-.03*r.rand(),y*.4,.055+.02*r.rand()),.006,'hair',4))
    A('head',*o,k=1.30)
    jw=Sdf(.02).cap((-.0,-.075,-.005),(.115,-.030,-.035),.042,.034).cap((.0,.075,-.005),(.115,.030,-.035),.042,.034).cap((.12,-.03,-.03),(.12,.03,-.03),.036,.036).ball((.04,0,-.035),(.08,.08,.04));oj=[jw.mesh('jaw','skin2',.007),Sdf().ball((.06,0,.0),(.075,.055,.014)).mesh('mo','blood',.008)]
    for i in range(6): y=-.045+i*.018;oj.append(cone((.135-abs(y)*.5,y,-.008),(.140-abs(y)*.5,y,.022),.008,'bone',5))
    A('jaw',*oj,k=1.30)
    # 肉切り包丁（z＝先、x＝刃の向き）
    w=.015;pts=[(-.075,.17),(-.095,.30),(-.105,.92),(-.075,.985),(.135,.975),(.168,.93),(.160,.80),(.185,.60),(.168,.45),(.180,.30),(.150,.20),(.05,.17)];n=len(pts);vs=[V(x,-w*(1 if x<.1 else .25),z) for x,z in pts]+[V(x,w*(1 if x<.1 else .25),z) for x,z in pts]
    fs=[tuple(range(n)),tuple(range(n,2*n))[::-1]]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)];bl=K.obj('cleaver',vs,fs,'iron',False);eg=tube([(x+.004,0,z) for x,z in pts[4:11]],.0085,'edge',5)
    bd=[]
    for y in(w,-w):
        d=Sdf(.02)
        for x,z,rx,rz in((.145,.90,.045,.075),(.13,.80,.050,.07),(.15,.70,.040,.08),(.16,.60,.050,.06),(.13,.52,.055,.05),(.15,.43,.035,.07),(.06,.83,.07,.012),(.03,.60,.09,.014),(.05,.50,.06,.011)): d.ball((x,y,z),(rx,.008,rz))
        bd.append(d.mesh('bd','blood',.006))
    A('wep',bl,eg,*bd,tube([(0,0,-.17),(0,0,.20)],[.028,.030],'wood',9),K.ring('r',.030,-.15,'iron',t=.02),K.ring('r',.032,.17,'iron',t=.02),Sdf().ball((-.055,0,.90),(.022,.03,.022)).mesh('hole','dark',.006))
    hk=tube(curve([(0,0,0),(.0,0,.16),(.03,0,.30),(.13,0,.36),(.22,0,.30),(.215,0,.20),(.175,0,.155)]),np.r_[np.full(30,.026),np.linspace(.024,.004,7)],'iron',8);A('hook',hk,Sdf().ball((.20,0,.20),(.03,.032,.05)).mesh('b','blood',.008))
    for i in range(4): A('ch%d'%i,K.obj('l',*torus(.040,.0115,.6),'iron'))
    for i,(x,y,z,a,L) in enumerate(((-.19,-.10,.30,120,.26),(-.22,.03,.22,100,.24),(-.14,-.04,.43,150,.27),(-.18,.15,.34,126,.22))): A('sp%d'%i,tube(curve([(0,0,0),(0,0,L*.5),(.03,0,L)]),np.linspace(.030,.003,13),'bone',7))
SP=((-.19,-.10,.30,120),(-.22,.03,.22,100),(-.14,-.04,.43,150),(-.18,.15,.34,126))
def pose(q): return q['J'] if q.get('J') else hum(q,H_)
def draw(q):
    g=lambda k,d=0:q.get(k,d);J=pose(q);T={}
    if g('only'):
        G['man'].put(J,False);KIT.put({'hook':(V(-.02,0,1.),Rz(K.CAMYAW)@Ry(90)@Rz(180))})
        for n in('apr','holes','st'): G[n].o.location=(0,0,-50)
        for o in DYN.values(): o.location=(0,0,-50)
        return
    M=G['man'];M.put(J);b=bones_of(J,H_,M.R)
    for n in('apr','holes','st'): G[n].deform(b)
    put_hands(T,J,pal=((.3,1,0),(.2,-1,0)));hp=J['neck']+J['Rh']@V(.03,0,.0);T['head']=(hp,J['Rh']);T['jaw']=(hp+J['Rh']@V(.01,0,-.01),J['Rh']@Ry(g('jaw')*26))
    h=J['armR'][2]+norm(J['hfR'])*.10;w=norm(J['sdir']);e=norm(np.cross(V(0,1,0),w)) if abs(w[1])<.75 else V(0,0,-1);T['wep']=(h,frame(w,norm(e+V(0,-.18,0))))
    Rc,C=J['Rc'],J['C']
    for i,(x,y,z,a) in enumerate(SP): T['sp%d'%i]=(C+Rc@V(x*.9,y,z),frame(Rc@V(-math.sin(math.radians(a)),y*.5,-math.cos(math.radians(a))),V(0,1,0)))
    if g('hook',1)>=.5:
        p=J['armL'][2]+norm(J['hfL'])*.10;v=V(*g('hv',(.12,0,-1)));v=norm(v)
        for i in range(4): p2=p+v*(.045+i*.062);T['ch%d'%i]=(p2,frame(v,V(1,0,.1) if i%2 else V(0,1,.1)))
        T['hook']=(p+v*.27,frame(v,V(1,-.3,0)))
    KIT.put(T);t=g('t')*6.28;pel,Rp=J['pel'],J['Rp']
    for i,(x,y,w_,L) in enumerate(((-.06,-.27,.09,.36),(-.20,-.15,.10,.42),(-.235,.0,.10,.36),(-.20,.15,.10,.42),(-.06,.27,.09,.34))):
        n=norm(Rp@V(x,y,0));strip('r%d'%i,pel+Rp@V(x,y,.02),np.cross(V(0,0,1),n),lambda u:V(0,0,-1)+n*.25*(1-u)+V(.08,0,0)*math.sin(t+i*1.7+u*2),w_,L,'cloth',i,th=.012)
    for s in 'LR':
        a,k,n,_=J['leg'+s];wraps('wl'+s,J,(k,n),(.35,.6,.85),(.118,.080),'cloth',.018,3);S,e,H=J['arm'+s];wraps('wa'+s,J,(e,H),(.62,.80,.95),(.083,.062),'wood',.016,5)
def o(**k):
    """前の絵の数字から"""
    d=dict(h=24,lean=10,nfx=-8,nfy=0,ffx=11,ffy=0,ca=70,ce=20,ka=-50,ha=62,he=10,hd=6,jaw=.2,hook=1,x=0);e={}
    for a in list(k):
        if a not in d: e[a]=k.pop(a)
    d.update(k);q=dict(lean=d['lean'],skr=d['hd']-2,jaw=d['jaw'],hook=d['hook'],x=d['x']/31.4,aF=90-d['ca'],eF=d['ce'],wep=90-d['ka'],aB=90-d['ha'],eB=d['he'],oF=20,oB=24,loF=9,loB=9,tw=-14,hy=-16,pk=.5,ck=1.05,**legs(d,H_));q.update(e);return q
def frames():
    idle=[o(t=0),o(h=23.4,hd=9,ca=72,t=.25),o(h=23,hd=11,ca=74,t=.5),o(h=23.4,hd=8,ca=72,t=.75)]
    walk=[o(nfx=-12,ffx=13,h=23,tw=-4,t=0),o(nfx=-4,nfy=3,ffx=5,h=24,ca=74,hd=9,tw=-10,t=.17),o(nfx=7,nfy=2,ffx=-4,h=23.8,ca=80,tw=-18,t=.33),o(nfx=13,ffx=-11,h=23,ca=78,tw=-24,t=.5),o(nfx=5,ffx=-3,ffy=3,h=24,hd=9,tw=-18,t=.67),o(nfx=-5,ffx=8,ffy=2,h=23.8,ca=66,tw=-10,t=.83)]
    u=dict(oF=26,tw=-34);c=[o(ca=-104,ce=30,ka=-150,lean=-6,nfx=-12,ffx=9,hd=-8,jaw=.6,**u),o(ca=-112,ce=34,ka=-168,lean=-11,nfx=-13,ffx=10,h=23,hd=-12,jaw=.9,**u),o(ca=20,ce=8,ka=14,lean=34,nfx=-17,ffx=17,h=19,hd=14,jaw=.8,x=5,tw=26,oF=4),o(ca=34,ce=6,ka=30,lean=40,nfx=-17,ffx=17,h=18,hd=20,jaw=.4,x=6,tw=30,oF=4)]
    sw=lambda y,**k:o(ca=12,ce=6,ka=-4,ywF=y,ww=y-14,oF=4,**k);s=[sw(-112,lean=0,nfx=-10,ffx=12,hd=0,jaw=.4,tw=-50),sw(-120,lean=-4,nfx=-10,ffx=12,hd=-4,jaw=.5,tw=-56),sw(4,lean=22,nfx=-15,ffx=16,h=20,hd=4,jaw=.8,x=4,tw=22),sw(52,lean=18,nfx=-14,ffx=15,h=21,jaw=.5,x=4,tw=44)]
    hv=lambda a:(math.sin(math.radians(a)),-.1,-math.cos(math.radians(a)))
    t=[o(ha=-150,he=30,lean=-8,hd=-4,jaw=.4,nfx=-12,ffx=10,tw=24,hv=hv(250)),o(ha=-100,he=60,lean=-12,hd=-8,jaw=.7,nfx=-12,ffx=10,tw=30,hv=hv(150)),o(ha=-4,he=0,lean=20,hd=2,jaw=.9,hook=0,nfx=-15,ffx=16,h=21,ca=120,ce=40,ka=-60,tw=-40)]
    p=[o(ha=20,he=40,lean=-6,hd=2,jaw=.6,hook=0,nfx=-13,ffx=14,h=21,ca=110,ce=50,ka=-70,tw=-20),o(ha=40,he=70,lean=-14,hd=-4,jaw=.8,hook=0,nfx=-13,ffx=14,h=20,ca=118,ce=50,ka=-64,tw=0)]
    eat=[o(ha=36,he=96,lean=18,hd=26,jaw=.9,h=20,nfx=-12,ffx=13,oB=-16,tw=-20,hv=(-.2,0,1)),o(ha=30,he=108,lean=20,hd=20,jaw=.1,h=20,nfx=-12,ffx=13,oB=-16,tw=-20,hv=(-.2,0,1))]
    hu=[o(lean=-18,hd=-24,jaw=1,ca=100,ha=100,h=22,x=-3,tw=-34),o(lean=-4,hd=-6,jaw=.4,h=22.6)]
    de=[hu[0],o(lean=26,h=15,hd=30,ca=80,ha=70,nfx=-14,ffx=8,jaw=.6),o(lean=62,h=10,x=2,hd=44,ca=50,ce=0,ka=-4,ha=40,nfx=-20,ffx=-8,jaw=.4,lo=1),o(lean=84,h=6,x=0,hd=70,ca=12,ce=0,ka=0,ha=14,he=0,jaw=.3,lo=1,lF=-84,kF=-4,lB=-80,kB=-8,fF=50,fB=50,lift=.16,ck=1.04,pk=.98)]
    c3=c[3];st=[c3,o(ca=34,ce=6,ka=30,lean=36,nfx=-17,ffx=17,h=19,hd=12,jaw=.7,x=6,tw=24,oF=4),o(ca=34,ce=6,ka=30,lean=42,nfx=-17,ffx=17,h=18,hd=22,jaw=.4,x=6,tw=30,oF=4),o(ca=34,ce=6,ka=30,lean=33,nfx=-17,ffx=17,h=19.4,hd=6,jaw=.9,x=6,tw=20,oF=4)]
    ro=[o(lean=-14,hd=-22,jaw=1.1,ca=116,ce=40,ka=-60,ha=110,he=40,h=22,tw=0,oF=44,oB=44),o(lean=-17,hd=-26,jaw=1.3,ca=122,ce=40,ka=-64,ha=116,he=40,h=21.6,tw=0,oF=48,oB=48)]
    I=lambda u:hum(flow(idle,5,True)[int(u*20+.5)%20],H_);S0=I(0);F0=dict(idle[0]);hg=lambda a:(math.sin(math.radians(a)),-.1,-math.cos(math.radians(a)))
    def wk(u): J=arms_from(gait(u,H_,lean=9,drop=.03,stride=1.18,tw=7,spread=1.35,low=.56),S0,1.,.05*math.sin(u*6.283));return dict(F0,J=J,t=u,jaw=.25+.2*max(0,math.sin(u*12.57)),hv=hg(6+22*math.sin(u*6.283-.9)))
    HK=lambda t,k:hg(spline(k,t)['a'])
    def hurt(t): q=spline([(0,hu0(hu[0])),(.06,hu0(dict(hu[0],lean=-24))),(.20,hu0(hu[1])),(.45,hu0(idle[0]))],t);return dict(F0,**{k:v for k,v in q.items()},hv=HK(t,[(0,dict(a=40)),(.1,dict(a=70)),(.25,dict(a=-30)),(.45,dict(a=8))]))
    hu0=lambda q:{k:v for k,v in q.items() if isinstance(v,(int,float))}
    def chop(t):
        c=warp([(0,2.30),(.34,2.40),(.44,2.45),(.53,2.74),(.74,2.80),(1.2,3.1)],t);k=spline([(0,dict(l=0,t=0,h=0)),(.38,dict(l=-9,t=-8,h=8)),(.44,dict(l=-10,t=-10,h=8)),(.55,dict(l=7,t=6,h=-8)),(.68,dict(l=1,t=2,h=0)),(.80,dict(l=3,t=3,h=-3)),(1.2,dict(l=0,t=0,h=0))],t)
        J=mixJ(S0,clip3('Sword_Heavy_Combo',c,k),bl(t,0,.26)*(1-bl(t,.80,1.16)));return dict(F0,J=J,t=t*.8,jaw=.2+.7*bl(t,.2,.42)*(1-bl(t,.55,.9)),hv=HK(t,[(0,dict(a=8)),(.3,dict(a=-35)),(.45,dict(a=-50)),(.62,dict(a=44)),(.8,dict(a=-22)),(1.,dict(a=14)),(1.2,dict(a=8))]))
    def stuck(t):
        y=max(0,math.sin(t*9.5))**2*(1-bl(t,.60,.66));k=dict(l=3-22*y,t=3-16*y,h=-3+26*y);A=clip3('Sword_Heavy_Combo',2.81,k);o_=bl(t,.66,.78);B=clip3('Sword_Heavy_Combo',2.95,dict(l=-14*o_,t=-10,h=6));J=mixJ(mixJ(A,B,o_),S0,bl(t,.80,1.18));return dict(F0,J=J,t=t*.8,jaw=.3+.7*y,hv=hg(10+30*math.sin(t*9)*(1-bl(t,.7,1.1))))
    def sweep(t):
        c=warp([(0,0),(.34,.12),(.41,.16),(.47,.225),(.56,.28),(.72,.34),(1.15,.53)],t);k=spline([(0,dict(l=0,t=0,h=0)),(.34,dict(l=-6,t=-14,h=12)),(.41,dict(l=-7,t=-16,h=14)),(.54,dict(l=5,t=10,h=-10)),(.7,dict(l=3,t=8,h=-4)),(1.15,dict(l=0,t=0,h=0))],t)
        J=mixJ(S0,clip3('Sword_Regular_B',c,k),bl(t,0,.22)*(1-bl(t,.72,1.1)));return dict(F0,J=J,t=t*.8,jaw=.2+.6*bl(t,.2,.42)*(1-bl(t,.55,.9)),hv=HK(t,[(0,dict(a=8)),(.38,dict(a=-30)),(.58,dict(a=60)),(.8,dict(a=-26)),(1.15,dict(a=8))]))
    T2=hum(t[2],H_)
    def throw(t_):
        S_=mir(ual('OverhandThrow',warp([(0,.10),(.30,.30),(.44,.36),(.58,.46),(.7,.5)],t_))[0]);J=arms_from(retarget(S_,H_,spread=1.25,low=.56),S0,0);Z=mixJ(S0,J,bl(t_,0,.16));return dict(F0,J=mixJ(Z,T2,bl(t_,.44,.58)),t=t_,jaw=.4+.5*bl(t_,.3,.55),hook=1,hv=hg(20-980*t_ if t_<.5 else -470+170*bl(t_,.5,.6)))
    def eating(t_): L=flow(eat,8,True);q=L[int(t_*19)%16];return dict(q,J=mixJ(mixJ(S0,hum(q,H_),bl(t_,0,.25)),S0,bl(t_,1.5,1.8)),t=t_)
    return dict(idle=loop(20,11,lambda u:dict(F0,J=I(u),t=u,jaw=.2+.12*math.sin(u*6.283),hv=hg(8+4*math.sin(u*6.283)))),walk=loop(20,22,wk),chop=once(1.2,30,chop),stuck=once(1.2,30,stuck),swing=once(1.16,30,sweep),
      throw=once(.62,30,throw),hookout=(8,1,[t[2],dict(t[2],jaw=.7,lean=21),dict(t[2],jaw=.9,lean=21.5),dict(t[2],jaw=.7,lean=21)]),pull=(24,1,flow(p,5,True)),eat=once(1.82,20,eating),roar=(18,1,fill(ro,2,True)),hurt=once(.46,30,hurt),death=(24,0,flow(de,5)[:-3]),
      turn=turning(lambda u:dict(F0,J=arms_from(gait(.1+.45*u,H_,lean=9,drop=.05,spread=1.35,low=.56),S0),t=u)),_hook=(1,0,[o(only=1)]))
def clip3(name,c,k):
    """記録の動きに、ためと行きすぎ（l＝たおす、t＝ねじる、h＝顔の向き）を足して、オークの体に写す"""
    J=retarget(bend(ual(name,c)[0],k['l'],k['t'],0,k['h']),H_,spread=1.25,low=.56);a,e,h=J['armR']
    if h[2]<.22: h=V(h[0],h[1],.22);J['armR']=(a,e,h)
    J['sdir']=land(h+norm(J['hfR'])*.10,J['sdir'],1.0);return J
TRAIL=dict(chop=(.445,.535),swing=(.42,.53));ANIM={}
def post(im,n,i,q):
    if n not in TRAIL: return im
    a,b=TRAIL[n];t=i/30
    if not a<t<b+.10: return im
    e=min(t,b)*30;L=ANIM[n][2];S=[]
    for j in range(49): f=max(a*30,e-j*3.2/48);k=int(f);S.append(tip(dict(J=mixJ(L[k]['J'],L[min(k+1,len(L)-1)]['J'],f-k))))
    return swoosh(im,smooth(S,4),(1.,.93,.86),.85*(1-max(0,t-b)/.14))
def tip(q): J=pose(q);h=J['armR'][2]+norm(J['hfR'])*.10;w=norm(J['sdir']);return [pix(h+w*l,SIZE[0]*2,0,SIZE[2]*2,SIZE[3]*2,KS) for l in(1.0,.45)]
if __name__=='__main__':
    K.mat('skin2',(.1,.1,.1)) if False else None
    ANIM.update(frames());run('butcher_orc',ANIM,draw,lambda:(mat('skin2',(.275,.215,.145),(.085,.095,.045),.5,.6,9,ao=.06,aod=.85,lo=.30,hi=.6),build()),SIZE,k=KS,spp=40,clip=lambda q:238,post=post,extra=lambda im,n,i:small(im,'orc_hook',48,40))
