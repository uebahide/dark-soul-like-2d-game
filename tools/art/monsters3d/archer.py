# 骨の弓の射手（立体）：布ぶくろをかぶせられた死体。自分のあばらの弓で、自分の背中にささった矢をぬいて撃つ。動きの名前・秒数は tools/art/monsters/archer.py と同じ
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import *
from motion import *
H_=dict(HUM,sw=.19);KS=1.16;SIZE=(130,100,90,56);KIT=Kit();G={}
def shape(d,J):
    limb(d,J,(.046,.036),(.040,.026),(.074,.048),(.050,.030),calf=.016,bi=.008)
    C,p=J['C'],J['pel'];d.ball(p+V(0,0,-.01),(.095,.140,.095)).ball(p+V(.0,0,.12),(.066,.092,.10)).ball(C+V(-.005,0,.20),(.100,.150,.150)).ball(C+V(-.03,0,.33),(.075,.165,.065)).cap(C+V(-.015,0,.36),J['neck'],.050,.042)
    for s in(1,-1): d.ball(C+V(.055,s*.065,.275),(.045,.075,.045)).ball(C+V(-.075,s*.08,.27),(.03,.07,.08))
    for i in range(5):      # 皮の上に うき出た あばら
        for s in(1,-1):
            z=.10+i*.042;d.cap(C+V(-.06,s*.125,z+.02),C+V(.055,s*.105,z-.012),.0125,.011,k=.010).cap(C+V(.055,s*.105,z-.012),C+V(.090,s*.035,z-.028),.011,.009,k=.010)
    d.ball(C+V(.085,-.045,.185),(.075,.072,.105),k=.010,sub=1)      # 胸にあいた穴（あばらを ぬき取った あと）
    for i in range(9): d.ball(p+V(-.085+.0*i,0,.0+i*.05),.016,k=.012)
def arrow(L=.80):
    o=[tube([(0,0,0),(0,0,L)],.0095,'wood',6),cone((0,0,L-.01),(0,0,L+.09),.024,'iron',5)]
    for i in range(3): a=i*2.094;c,s=math.cos(a),math.sin(a);o.append(K.solid(K.obj('fe',[(c*.006,s*.006,.01),(c*.045,s*.045,-.015),(c*.045,s*.045,.10),(c*.006,s*.006,.16)],[(0,1,2,3)],'feather'),.005))
    return o
def build():
    mat('skin',(.31,.31,.20),(.085,.085,.045),.6,.6,11,ao=.07,aod=.85,attr='rest',lo=.32,hi=.6);mat('wound',(.24,.03,.025),(.06,.008,.01),.35,.5,30,ao=.04);mat('bone',(.66,.58,.42),(.22,.12,.06),.6,.35,20,ao=.05)
    mat('sack',(.34,.24,.13),(.13,.07,.035),.95,.7,24,ao=.06,lo=.34,hi=.6);mat('rag',(.105,.085,.08),(.03,.022,.024),.95,.6,26,ao=.07);mat('wood',(.22,.13,.07),(.08,.04,.025),.8,.4,20);mat('iron',(.38,.36,.35),(.16,.10,.07),.45,.3,30,metal=.5);mat('feather',(.42,.035,.03),(.16,.012,.014),.8,.3,40,ao=0)
    mat('dark',(.008,.006,.008),(.004,.003,.004),.9,0,ao=0);mat('eye',(1.,.07,.01),emit=3.);mat('eye0',(.25,.05,.01),emit=.8);mat('gut',(.62,.45,.34),(.3,.1,.08),.5,0,ao=0)
    G['man']=Man(H_,shape,'skin',.0095);A=KIT.add
    rb=[tube(curve([(.01,-.135,z+.02),(.075,-.105,z),(.112,-.045,z-.018),(.108,.01,z-.022)][:n]),.0125,'bone',7) for z,n in((.255,4),(.205,3),(.155,4),(.110,3))]
    A('cav',Sdf(.02).ball((.035,-.045,.185),(.065,.075,.105)).mesh('cv','wound',.008),*rb)
    A('hdR',*hand('skin',None,1),k=.95);A('hdL',*hand('skin',None,1),k=.95)
    s=Sdf(.03).ball((.01,0,.145),(.120,.100,.135)).ball((.03,0,.085),(.100,.090,.095)).cap((-.005,0,-.03),(0,0,.04),.060,.085).ball((-.05,.045,.265),(.045,.03,.07),k=.03).ball((-.02,-.05,.27),(.035,.03,.06),k=.03).ball((.03,.0,.25),(.05,.06,.05),k=.03)
    for i in range(7): a=i*.9;s.cap((math.cos(a)*.10,math.sin(a)*.085,-.01),(math.cos(a+.3)*.105,math.sin(a+.3)*.09,.20),.010,.006,k=.02)      # 布のしわ
    s.ball((.120,-.050,.150),(.035,.035,.037),k=.008,sub=1);o=[s.mesh('sack','sack',.0065),Sdf().ball((.045,-.02,.145),(.070,.062,.060)).mesh('in','dark',.01)]
    for i in range(6): y=-.06+i*.022;o.append(tube([(.118-abs(y)*.35,y,.060),(.124-abs(y)*.35,y+.004,.088)],.005,'dark',5))
    o.append(tube(curve([(.110,-.066,.072),(.128,-.01,.074),(.112,.052,.076)]),.0055,'dark',5));o.append(Sdf(.012).ball((.10,-.03,.045),(.030,.045,.040)).ball((.085,-.05,.01),(.022,.02,.04)).mesh('bl','wound',.007))
    o.append(K.ring('rope',.070,.0,'wood',t=.014));A('head',*o,k=1.12);A('eyeA',Sdf().ball((.108,-.050,.150),.0165).mesh('e','eye',.005),k=1.12);A('eyeB',Sdf().ball((.106,-.050,.150),.0125).mesh('e','eye0',.005),k=1.12)
    for i in range(5): A('bk%d'%i,*arrow(.62))
    A('arr',*arrow(.86))
def bow(T,J,q):
    B=J['armL'][2]+norm(J['hfL'])*.055;an=math.radians(q.get('ba',0));yw=math.radians(-6);u=V(math.cos(an)*math.cos(yw),math.sin(yw),math.sin(an));v=norm(np.cross(np.cross(u,V(0,0,1)),u));v=norm(v-u*(v@u));dr=q.get('dr',0);P=lambda a,b:B+u*a+v*b
    st=P(-.20-.50*dr,0)
    for s in(1,-1):      # あばらの うで。引くと しなる
        pts=curve([P(.01,0),P(.075-dr*.02,s*.20),P(.02-dr*.08,s*.42),P(-.13-dr*.10,s*.60-dr*.03*1),P(-.12-dr*.10,s*.69-dr*.04)],4);rs=np.interp(np.linspace(0,1,len(pts)),[0,.3,.7,.9,1],[.030,.030,.022,.014,.007]);vs=[];n=7;N=len(pts)
        for i,(p,r) in enumerate(zip(pts,rs)):
            F=frame(pts[min(i+1,N-1)]-pts[max(i-1,0)],V(0,1,.01));vs+=[p+F@V(math.cos(2*math.pi*j/n)*r*.75,math.sin(2*math.pi*j/n)*r,0) for j in range(n)]
        dyn('bow%d'%s,vs,[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(N-1) for j in range(n)],'bone')
        a,b=P(-.13-dr*.10,s*.60-dr*.03),st;F=frame(b-a,V(0,1,.1));dyn('str%d'%s,[c+F@V(math.cos(t)*.011,math.sin(t)*.011,0) for c in(a,b) for t in(0,2.1,4.2)],[(0,1,4,3),(1,2,5,4),(2,0,3,5)],'gut')
        for k_,z in enumerate((.10,.24,.38)): c=P(.055-z*.05-dr*z*.16,s*z);wraps('bw%d%d'%(s,k_),None,(c-v*.03,c+v*.03),(.3,.7),(.030,.028),'wound',.007,k_)
    for i in range(4): T['vb%d'%i]=(P(.0,-.075+i*.05),frame(v,u))
    return st,u
def draw(q):
    g=lambda k,d=0:q.get(k,d);J=dict(q['J']) if q.get('J') else hum(q,H_);T={}
    B=J['C']+J['Rc']@V(0,0,0);st,u=bow(T,J,q)
    if g('str',1): J=reach(J,'R',st-norm(u)*.03-V(0,.02,0),H_,(-.55,-.5,-.25 if g('dr')>.4 else -.9));J['hfR']=norm(u*.9+V(0,.45,0))
    G['man'].put(J);put_hands(T,J,pal=((.2,1,0),(.2,-1,0)));T['hdL']=(J['armL'][2],frame(J['hfL'],V(.2,-1,-.1)))
    hp=J['neck']+J['Rh']@V(0,0,-.005);T['head']=(hp,J['Rh']);T['eyeA' if g('eye',.4)>.6 else 'eyeB']=(hp,J['Rh'])
    if g('ar'): T['arr']=(st,frame(u,V(0,1,0)))
    if g('held'):
        d=D(g('ha',90),g('ho',0));h=J['armR'][2]+norm(J['hfR'])*.075;T['arr']=(h-d*.28,frame(d,V(0,1,0)))
    Rc,C=J['Rc'],J['C'];T['cav']=(C,Rc)
    for i in range(int(round(g('n',5)))):      # 背中にささった矢
        x,y,z,a,o=((-.06,-.05,.30,128,16),(-.07,.05,.24,104,-14),(-.05,-.10,.20,92,30),(-.06,.0,.14,80,2),(-.05,.09,.33,146,-22))[i];d=norm(Rc@V(-math.sin(math.radians(a)),-math.sin(math.radians(o))*.8,-math.cos(math.radians(a))));p=C+Rc@V(x,y,z);T['bk%d'%i]=(p+d*.60,frame(-d,V(0,1,0)))
    KIT.put(T);t=g('t')*6.28;pel,Rp=J['pel'],J['Rp'];wv=V(*g('wind',(-.1,0,0)))
    for i,(x,y,w,L) in enumerate(((.085,-.05,.05,.24),(.06,-.115,.055,.34),(-.02,-.145,.055,.27),(-.08,-.09,.05,.38),(-.095,.03,.06,.30),(-.05,.12,.05,.34),(.05,.12,.05,.26),(.10,.03,.045,.30))):
        n=norm(Rp@V(x,y,0));lg=J['legR' if y<0 else 'legL'];f=norm(lg[1]-lg[0]);strip('r%d'%i,pel+Rp@V(x*1.05,y*1.05,.085),np.cross(V(0,0,1),n),lambda u:V(0,0,-1)+n*.3*(1-u)+f*(.6 if x>0 else .25)+wv*u+V(.1,0,0)*math.sin(t+i*1.7+u*2),w,L,'rag',i)
    for i,(x,y,w,L) in enumerate(((-.09,-.10,.075,.50),(-.105,-.01,.085,.78),(-.09,.09,.075,.62),(-.03,-.17,.06,.26),(-.03,.17,.06,.24))):
        strip('c%d'%i,C+Rc@V(x,y,.375),Rc@V(0 if i<3 else 1,1 if i<3 else 0,0),lambda u:norm(V(0,0,-1)*(.6+u)+Rc@V(-.45*(1-u) if i<3 else 0,0 if i<3 else .5*np.sign(y)*(1-u),0)+wv*u*1.5+V(.14,0,0)*math.sin(t+i+u*2.5)*u),w,L,'rag',30+i,tear=.25)
    for s in 'LR':
        a,k,n,_=J['leg'+s];wraps('wl'+s,J,(k,n),(.3,.46,.62,.78),(.058,.036),'rag',.014,3);S,e,H=J['arm'+s];wraps('wa'+s,J,(e,H),(.45,.62,.8),(.042,.031),'rag',.012,5)
DQ=dict(lean=8,tw=-46,py=-8,skr=6,hy=-10,lF=-16,kF=-14,lB=26,kB=-22,loF=8,loB=8,aB=58,eB=26,oB=0,pB=-8,ywB=0,ba=-14,dr=0,n=5,str=1,eye=.4,aF=30,eF=60)
def Q(**k): d=dict(DQ);d.update(k);return d
W_=dict(lF=-24,kF=-12,lB=34,kB=-30)
idle=[Q(t=0),Q(lF=-17,kF=-17,lB=27,kB=-26,skr=10,ba=-18,aB=55,t=.25),Q(lF=-17,kF=-19,lB=28,kB=-28,skr=13,ba=-20,aB=53,t=.5),Q(lF=-17,kF=-17,lB=27,kB=-25,skr=9,ba=-17,aB=56,t=.75)]
aim=[Q(ar=1,dr=.1,aB=70,eB=18,ba=-8,eye=.7),Q(ar=1,aB=84,eB=8,ba=0,dr=.45,lean=4,skr=0,eye=.8,**W_),Q(ar=1,aB=90,eB=3,ba=0,dr=.75,lean=0,skr=-2,eye=1,**W_)]+[Q(ar=1,aB=90,eB=2,ba=0,dr=d,lean=-2,skr=-2,eye=1,**W_) for d in(1,1.,.98,1)]
loose=[Q(aB=91,eB=2,ba=4,dr=-.1,str=0,aF=-60,eF=70,yF=0,oF=30,lean=-4,skr=-2,eye=1,wind=(-.5,0,.2),**W_),Q(aB=80,eB=14,ba=-8,str=0,aF=-30,eF=66,oF=24,lean=3,eye=.7),Q()]
sky=[Q(ar=1,aB=100,eB=4,ba=18,dr=.3,lean=-2,skr=-10,eye=.8),Q(ar=1,aB=122,eB=3,ba=36,dr=.5,lean=-8,skr=-22,eye=.8,**W_),Q(ar=1,aB=126,eB=2,ba=40,dr=.78,lean=-10,skr=-26,eye=1,**W_),Q(ar=1,aB=128,eB=2,ba=42,dr=1,lean=-12,skr=-28,eye=1,**W_),Q(ar=1,aB=128,eB=2,ba=42,dr=1,lean=-12,skr=-28,eye=1,**W_),Q(aB=126,eB=4,ba=40,dr=-.1,str=0,aF=-70,eF=80,oF=30,lean=-10,skr=-28,eye=1,**W_),Q(aB=118,eB=8,ba=32,str=0,aF=-50,eF=80,oF=26,lean=-6,skr=-20,eye=.9,**W_)]
bk=dict(str=0,oF=34)
pull=[Q(aF=150,eF=70,lean=18,skr=22,aB=50,eB=20,ba=-34,n=5,**bk),Q(aF=168,eF=96,lean=24,skr=28,aB=44,eB=20,ba=-40,n=5,eye=.2,**bk),Q(aF=176,eF=60,lean=10,skr=-16,aB=50,eB=20,ba=-30,n=4,held=1,ha=130,eye=1,**bk),Q(aF=150,eF=40,lean=4,skr=-8,aB=54,eB=20,ba=-22,n=4,held=1,ha=104,eye=.8,**bk)]
sb=dict(str=0,n=4,held=1,eye=1);rd=Q(aF=-40,eF=100,oF=40,ha=96,lean=-10,skr=-4,tw=-60,aB=46,eB=30,ba=-40,lF=-20,kF=-14,lB=22,kB=-26,**sb);hit_=Q(aF=82,eF=4,oF=4,ha=88,lean=30,skr=4,tw=36,aB=-20,eB=20,ba=-60,lF=46,kF=-50,lB=-36,kB=-8,wind=(-.7,0,.2),x=.10,**sb)
hop=[Q(lean=22,lF=40,kF=-80,lB=54,kB=-88,skr=14,aB=50,eB=20,ba=-26,eye=.8),Q(lean=-6,lF=30,kF=-60,lB=52,kB=-50,lift=.22,aB=82,eB=8,dr=.5,ar=1,ba=0,skr=0,eye=1,wind=(.5,0,.3))]
empty=[Q(n=0,str=0,aF=36,eF=50,lean=22,skr=24,lF=-20,kF=-34,lB=44,kB=-64,aB=40,eB=16,ba=-44),Q(n=0,str=0,aF=30,eF=44,lean=28,skr=32,lF=-22,kF=-38,lB=48,kB=-74,aB=36,eB=14,ba=-50,eye=.2)];empty+=[empty[0],dict(empty[1],skr=38)]
ref=[Q(n=0,str=0,held=1,aF=96,eF=30,ha=120,lean=-4,skr=-26,aB=46,eB=20,ba=-30,eye=1),Q(n=0,str=0,held=1,aF=104,eF=36,ha=126,lean=-6,skr=-28,aB=46,eB=20,ba=-30,eye=1)]
walk=[Q(lF=-26,kF=-18,lB=32,kB=-20,t=0,tw=-40),Q(lF=-16,kF=-56,lB=16,kB=-12,t=.17,tw=-42),Q(lF=18,kF=-56,lB=-4,kB=-12,t=.33,tw=-46,ba=-17),Q(lF=32,kF=-20,lB=-26,kB=-18,t=.5,tw=-50),Q(lF=16,kF=-12,lB=-16,kB=-56,t=.67,tw=-48),Q(lF=-4,kF=-12,lB=18,kB=-56,t=.83,tw=-44,ba=-17)]
hurt=[Q(lean=-22,skr=-26,str=0,aF=40,eF=50,oF=40,aB=70,eB=30,ba=-44,eye=.2,x=-.10,lF=-8,kF=-28,lB=34,kB=-20),Q(lean=-6,skr=8,str=0,aF=30,eF=50,aB=60,eB=26,ba=-28,x=-.04)]
death=[hurt[0],Q(lean=20,skr=34,str=0,aF=40,eF=40,aB=56,eB=20,ba=-60,lF=50,kF=-118,lB=34,kB=-104,eye=.2),Q(lean=58,skr=60,str=0,aF=60,eF=20,aB=70,eB=10,ba=-82,lF=30,kF=-112,lB=16,kB=-100,eye=.2,x=.12),Q(lean=84,skr=84,ck=1.04,pk=.96,str=0,aF=92,eF=6,aB=88,eB=6,ba=-88,lF=-78,kF=-12,lB=-82,kB=-8,fF=60,fB=60,x=.34,eye=.1,low=1,lift=.07)]
I0=idle[0];T_=lambda ks:(lambda t:dict(line(ks,t),t=t))
def wk(u): q=dict(line([(k/6,dict(walk[k%6],lF=-16,kF=-14,lB=26,kB=-22)) for k in range(7)],u,{}),t=u);q['tw']=-45+7*math.sin(u*6.283);g=gait(u,H_,'Walk_Loop',lean=6,drop=.05,stride=1.,low=.3);q['J']=legs_from(hum(q,H_),g);return q
AI=[(0,I0),(.16,aim[0]),(.34,aim[1]),(.52,aim[2]),(.70,aim[3]),(.85,dict(aim[3],dr=.985,lean=-2.6)),(1.02,aim[3]),(1.08,aim[3])]
LO=[(0,aim[3]),(.03,loose[0]),(.12,dict(loose[0],aF=-72,lean=-7,ba=7)),(.24,loose[1]),(.36,dict(pull[0],aF=90,lean=10,skr=12))]
SK=[(0,I0),(.14,sky[0]),(.30,sky[1]),(.44,sky[2]),(.56,sky[3]),(.62,sky[4]),(.65,sky[5]),(.78,sky[6]),(.97,dict(pull[0],aF=110,lean=8,skr=8))]
PU=[(0,dict(pull[0],aF=90,lean=10,skr=12)),(.10,pull[0]),(.22,pull[1]),(.34,pull[2]),(.44,pull[3]),(.56,dict(I0,str=0,n=4,held=1,ha=96)),(.58,I0)]
SB=[(0,I0),(.14,dict(pull[2],aF=130,lean=6)),(.30,rd),(.385,dict(rd,lean=-12)),(.45,hit_),(.55,dict(hit_,lean=33,x=.13)),(.68,mixq(hit_,pull[3],.35)),(.84,dict(pull[3],str=0)),(.98,I0)]
SB[-3]=(.68,dict(mixq(hit_,pull[3],.35),held=1,str=0,n=4))
HO=[(0,hop[0]),(.10,dict(hop[1],dr=.1,ar=1)),(.24,dict(hop[1],dr=1)),(.27,dict(hop[1],dr=-.1,str=0,ar=0,aF=-50,eF=70,oF=30)),(.42,dict(hop[0],str=0,ar=0,lean=14)),(.56,dict(hop[0],str=0,ar=0))]
EM=[(0,empty[0]),(.35,dict(empty[1],aF=44,eF=62)),(.6,dict(empty[1],aF=20,eF=36,tw=-38)),(.85,empty[3]),(1.1,dict(empty[1],aF=40,eF=30,tw=-52)),(1.4,empty[0])]
RE=[(0,empty[0]),(.12,ref[0]),(.22,ref[1]),(.36,dict(I0,n=4)),(.37,I0)]
HU=[(0,hurt[0]),(.06,dict(hurt[0],lean=-28,skr=-34)),(.20,hurt[1]),(.42,I0)]
DE=[(0,hurt[0]),(.10,dict(hurt[0],lean=-26)),(.34,death[1]),(.62,death[2]),(.84,death[3]),(.92,dict(death[3],lean=82.5)),(1.,death[3])]
ANI=dict(idle=loop(16,8,lambda u:dict(line([(0,idle[0]),(.25,idle[1]),(.5,idle[2]),(.75,idle[3]),(1,idle[0])],u,{}),t=u)),walk=loop(18,20,wk),aim=once(1.06,20,T_(AI)),loose=once(.37,30,T_(LO)),sky=once(.97,22,T_(SK)),pull=once(.58,24,T_(PU)),stab=once(1.,28,T_(SB)),hop=once(.56,20,T_(HO)),
  empty=loop(16,11.4,lambda u:dict(line(EM,u*1.4),t=u)),refill=once(.38,24,T_(RE)),hurt=once(.44,26,T_(HU)),death=once(1.02,22,T_(DE)),turn=turning(lambda u:dict(wk(.1+.45*u),t=u)))
ANIM={}
ZERO=('idle','walk','loose','hop','empty','hurt','death')      # 矢が1本もない時に出る動き
for n in(4,2,0):      # 背中の矢：4本（4・3）、2本（2・1）、なし（archer.gd の _sync_ammo）
    for k,(f,l,ps) in ANI.items():
        if k=='turn' and n<4 or n==0 and k not in ZERO: continue
        ANIM[k+('' if n==4 else '_%d'%n)]=(f,l,[dict(p,n=max(0,n+(1 if k not in('aim','sky','stab') and p.get('n',5)==5 and n else 0))) for p in ps])
ANIM['_arrow']=(1,0,[Q(only=1)])
def draw_(q):
    draw(q)
    if q.get('only'):
        KIT.put({'arr':(V(-.45,0,1.),frame(V(.9135*1,-.0,0)*1,V(0,1,0)))});G['man'].put(hum(q,H_),False)
        for n,o in DYN.items(): o.location=(0,0,-50)
if __name__=='__main__':
    run('bone_archer',ANIM,draw_,build,SIZE,k=KS,spp=40,extra=lambda im,n,i:small(im,'bone_arrow',56,18),post=None,clip=lambda q:182 if q.get('low') else None)
