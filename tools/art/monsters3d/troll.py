# 墓背負いのトロール（立体）：背中に墓石が3つめりこんだ、こけだらけの巨人。引きぬいた木をこん棒にしている。動きの名前・秒数は tools/art/monsters/troll.py と同じ
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import *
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
def pose(q): return hum(q,H_)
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
def fill2(snap,ps,k):
    """snap のコマは まぜない（ためている間の ふるえ。同じ絵は1枚ですむ）"""
    o=fill(ps,k)
    for i in snap: o[i*k+1]=ps[i]
    return o
def o(**k):
    """前の絵の数字から"""
    d=dict(h=36,lean=24,nfx=-13,nfy=0,ffx=15,ffy=0,ca=70,ce=30,ka=17,ha=70,he=26,hd=4,jaw=.15,rock=0,x=0);e={}
    for a in list(k):
        if a not in d: e[a]=k.pop(a)
    d.update(k);q=dict(lean=d['lean'],skr=d['hd'],jaw=d['jaw'],rock=d['rock'],x=d['x']*U,aF=90-d['ca'],eF=d['ce'],wep=90-d['ka'],aB=90-d['ha'],eB=d['he'],oF=22,oB=22,loF=10,loB=10,tw=-10,hy=-16,pk=.4,ck=1.05,n=3,ho=0,**legs(d,H_,34.));q.update(e);return q
def frames():
    idle=[o(t=0),o(h=35.4,hd=7,ca=76,ha=72,t=.25),o(h=35,hd=10,ca=78,ha=74,t=.5),o(h=35.4,hd=7,ca=76,ha=72,t=.75)]
    walk=[o(nfx=-18,ffx=18,h=34.6,tw=-2,ca=70,t=0),o(nfx=-5,nfy=5,ffx=6,h=36,lean=27,ca=76,ha=60,tw=-8,t=.17),o(nfx=12,nfy=3,ffx=-7,h=35.6,lean=26,ca=82,ha=54,tw=-16,t=.33),o(nfx=18,ffx=-17,h=34.6,ca=82,ha=58,tw=-20,t=.5),o(nfx=6,ffx=-4,ffy=5,h=36,lean=27,ca=76,ha=72,tw=-12,t=.67),o(nfx=-8,ffx=13,ffy=3,h=35.6,lean=26,ca=68,ha=82,tw=-6,t=.83)]
    u=dict(oF=26,tw=-34);s=[o(ca=-98,ce=30,ka=-128,lean=2,nfx=-17,ffx=14,hd=-6,jaw=.6,**u),o(ca=-108,ce=34,ka=-146,lean=-5,nfx=-18,ffx=15,hd=-10,jaw=1,h=35,**u),o(ca=24,ce=12,ka=4,lean=46,nfx=-23,ffx=24,h=28,hd=8,jaw=.7,x=6,tw=26,oF=6),o(ca=32,ce=12,ka=5,lean=50,nfx=-23,ffx=24,h=27,hd=16,jaw=.3,x=6,tw=28,oF=6)]
    sw=lambda y,**k:o(ca=22,ce=8,ka=-2,ywF=y,ww=y-12,oF=4,**k);p=[sw(-112,lean=16,nfx=-14,ffx=17,jaw=.4,tw=-46),sw(-120,lean=9,nfx=-14,ffx=17,hd=-5,jaw=.6,tw=-54),sw(4,lean=34,nfx=-19,ffx=21,h=31,hd=2,jaw=.7,x=5,tw=22),sw(50,lean=28,nfx=-18,ffx=20,h=32,jaw=.5,x=5,tw=42)]
    t=[o(ha=-140,he=30,lean=20,hd=10,jaw=.5,tw=16,ho=1,oB=10),o(ha=-112,he=36,lean=6,hd=-6,jaw=.8,nfx=-16,ffx=15,tw=24,oB=16,ho=1),o(ha=-122,he=36,lean=2,hd=-6,jaw=.8,nfx=-16,ffx=15,tw=26,oB=16,ho=1),o(ha=-10,he=0,lean=40,hd=0,jaw=.9,nfx=-20,ffx=22,h=31,ca=96,ka=40,tw=-38,ho=1)]
    kn=[o(h=20,lean=46,hd=24,jaw=.5,nfx=-22,ffx=17,ca=50,ce=34,ka=-6,ha=74,he=10),o(h=19,lean=50,hd=30,jaw=.7,nfx=-22,ffx=17,ca=52,ce=34,ka=-7,ha=76,he=10)]
    hu=o(lean=6,hd=-20,jaw=1.1,ca=92,ha=96,h=35,x=-4,tw=-30)
    de=[hu,kn[1],o(lean=70,h=15,x=4,hd=40,nfx=-32,ffx=-16,ca=40,ce=0,ka=2,ha=36,jaw=.5),o(lean=84,h=6,x=2,hd=60,ca=14,ce=0,ka=0,ha=14,he=0,jaw=.3,lF=-84,kF=-4,lB=-80,kB=-8,fF=50,fB=50,lift=.20,ck=1.04,pk=.98)]
    b=dict(idle=(8,1,fill(idle,2,True)),walk=(14,1,fill(walk,2,True)),slam=(24,0,fill2({2,3,4,5},[mixq(idle[0],s[0],.5),s[0],s[0],s[1],s[0],s[1],s[1],s[2],s[3],s[3]],2)),down=(10,1,fill([s[3],dict(s[3],skr=22,jaw=.6)],2,True)),
      sweep=(24,0,fill([mixq(idle[0],p[0],.5),p[0],p[0],p[1],p[1],p[1],p[2],p[3],p[3],idle[0]],2)),take=(18,0,fill2({3,4,5},[mixq(idle[0],t[0],.5),t[0],t[0],t[1],t[2],t[1],t[2],t[3],t[3]],2)),kneel=(10,1,fill(kn,2,True)),hurt=(16,0,fill([hu,mixq(hu,idle[0],.5)],2)),death=(12,0,fill(de,2)))
    A={}
    for n in(3,2,1,0):
        for k,(f,l,ps) in b.items():
            if k=='take' and n==0: continue
            A[k+('' if n==3 else '_%d'%n)]=(f,l,[dict(x,n=n-(k=='take' and i>=6),rock=1. if k=='take' and 6<=i<14 else 0.) for i,x in enumerate(ps)])
    A['_grave']=(1,0,[o(only=1)]);return A
def tip(q): J=pose(q);h=J['armR'][2]+norm(J['hfR'])*.13;w=norm(J['sdir']);return [pix(h+w*l,SIZE[0]*2,0,SIZE[2]*2,SIZE[3]*2,KS) for l in(1.15,.45)]
if __name__=='__main__':
    A=frames();tb={}
    for n in('','_2','_1','_0'): tb['slam'+n]=((12,15),);tb['sweep'+n]=((11,15),)
    run('grave_troll',A,draw,build,SIZE,k=KS,spp=32,clip=lambda q:326,post=swinger(A,tb,tip,(1.,.93,.84)),extra=lambda im,n,i:small(im,'troll_grave',52,60))
