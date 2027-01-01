# 墓場の骸骨（立体）。動きの名前・秒数・届く距離は前の絵（tools/art/monsters/skeleton.py）と同じ。血ぬれの怨骨は fiend.py がこれを使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
from motion import *
DIG=dict(helm=1,bone=(.66,.58,.42),stain=(.20,.125,.06),eye=(.10,.62,.95),eyeE=2.6,rag=(.15,.085,.06),rag2=(.05,.03,.025),iron=(.215,.125,.085),iron2=(.13,.055,.03),wood=(.20,.115,.06),link=(.2,.8,1.),skull=1.34,claw=0,hair=0,horn=0)
ST=DIG;KIT=Kit();H_=dict(HUM,sw=.17)
def bone(L,r,m='bone',knob=1.5):
    s=Sdf(.012);s.cap((0,0,0),(0,0,L),r*.72).cap((0,0,-.0),(0,0,.045),r*1.15,r*.8).cap((0,0,L-.05),(0,0,L),r*.8,r*1.1)
    for y in(1,-1): s.ball((.004,y*r*.85,L-.004),r*knob*.78).ball((0,y*r*.62,.004),r*knob*.7)
    return s.mesh('bone',m,.0055)
def pair(L,r,off,m='bone'):
    return tube(curve([(0,off,0),(0,off*1.5,L*.5),(0,off,L)]),[r*1.5,r*1.3]+[r]*8+[r*1.2,r*1.5,r*1.4][:3],m,8),tube(curve([(.006,-off,0),(.0,-off*1.4,L*.5),(.0,-off,L)]),[r*1.3,r]+[r*.8]*8+[r,r*1.2,r*1.2],m,8),Sdf(.01).ball((0,0,.0),(r*1.7,off*1.5+r,r*1.6)).ball((0,0,L),(r*1.5,off*1.3+r,r*1.5)).mesh('kn',m,.0055)
def foot():
    s=Sdf(.012).ball((-.03,0,-.055),(.045,.03,.03)).cap((-.02,0,-.03),(.05,0,-.045),.03,.024).ball((0,0,-.012),.032)
    for i,y in enumerate((-.032,-.012,.010,.032)): s.cap((.045,y*.7,-.045),(.115,y*1.15,-.066),.0125,.011).cap((.118,y*1.18,-.066),(.165-abs(i-1.2)*.008,y*1.35,-.073),.011,.008)
    return s.mesh('foot','bone',.0055)
def hand(claw=0,grip=1):
    """ものを にぎった手（z＝指の向き）"""
    os_=[Sdf(.01).ball((0,0,.02),(.022,.034,.032)).mesh('pl','bone',.005)]
    for i,y in enumerate((-.030,-.010,.010,.030)):
        if grip: p=[(0,y*.8,.04),(.0,y,.085),(.036,y,.092),(.045,y,.058)]
        else: p=[(0,y*.8,.04),(.004,y*1.3,.085),(.018,y*1.6,.125),(.045,y*1.7,.155)]
        os_.append(tube(p,[.0115,.012,.0105,.008],'bone',7))
        if claw and not grip: os_.append(cone(p[-1],V(*p[-1])+V(.05,y*.3,.02),.010,'claw'))
    os_.append(tube([(0,-.03,.02),(.03,-.045,.045),(.045,-.03,.07)],[.011,.011,.008],'bone',7));return os_
def skull(S):
    c=Sdf(.018);c.ball((-.026,0,.158),(.094,.072,.074)).ball((.018,0,.140),(.066,.062,.060)).cap((.060,-.040,.150),(.060,.040,.150),.016,.016)        # 頭と まゆの骨
    for s in(1,-1): c.cap((.075,s*.030,.098),(.030,s*.064,.100),.013,.012,k=.012).cap((.030,s*.064,.100),(-.02,s*.068,.105),.011,.009,k=.01)           # ほお骨
    c.cap((.074,-.024,.066),(.074,.024,.066),.028,.028,k=.02)                                                                                         # 上あご
    for s in(1,-1):
        c.ball((.090,s*.036,.116),(.046,.031,.031),k=.005,sub=1)                                                                                     # 目の穴
        c.ball((.012,s*.088,.118),(.032,.022,.030),k=.012,sub=1)                                                                                      # こめかみ
    c.ball((.104,0,.088),(.026,.015,.021),k=.004,sub=1).ball((-.01,0,.045),(.06,.05,.03),k=.01,sub=1)
    if S['claw']: c.cap((.01,.02,.25),(-.02,-.02,.20),.012,.006,k=.004,sub=1).cap((-.03,-.07,.20),(.01,-.05,.235),.008,.004,k=.003,sub=1)
    else: c.cap((-.02,-.088,.19),(.01,-.05,.245),.006,.0035,k=.003,sub=1).cap((-.02,-.085,.19),(-.045,-.078,.215),.005,.003,k=.002,sub=1)
    o=[c.mesh('skull','bone',.0042),Sdf().ball((.022,0,.118),(.040,.055,.040)).mesh('sk2','core',.008)]
    fa=S['claw'];n=8
    for i in range(n):
        a=(i/(n-1)*2-1);y=a*.032;x=.092-abs(a)**2*.022;l=.020+(.022 if fa and i in(1,6) else 0);o.append(cone((x,y,.050),(x+.002,y,.050-l-.006),.0068,'tooth',6) if fa else K.bevel_box('t',(.009,.0078,l),'tooth',.002,off=(x+.004,y,.038)))
    for s in(1,-1): o.append(K.lathe('ey',[(.001,-.0105),(.0075,-.0075),(.0105,0),(.0075,.0075),(.001,.0105)],'eye',n=10)); [setattr(v,'co',(v.co.x+.072,v.co.y+s*.034,v.co.z+.116)) for v in o[-1].data.vertices]
    if S['horn']:
        for s in(1,-1): o.append(tube(curve([(-.01,s*.05,.215),(-.03,s*.10,.27),(.0,s*.13,.34),(.05,s*.12,.39)]),np.linspace(.024,.003,19),'horn',9))
    j=Sdf(.012)
    for s in(1,-1): j.cap((0,s*.058,.0),(.012,s*.054,-.045),.011,.013).cap((.012,s*.054,-.045),(.088,s*.018,-.058),.013,.015)
    j.ball((.092,0,-.060),(.018,.026,.018));oj=[j.mesh('jaw','bone',.005)]
    for i in range(7):
        a=(i/6*2-1);y=a*.030;x=.096-abs(a)**2*.024;oj.append(cone((x,y,-.046),(x+.003,y,-.018-(.012 if i in(0,6) else 0)),.0065,'tooth',6) if fa else K.bevel_box('t',(.008,.0078,.018),'tooth',.002,off=(x,y,-.038)))
    return o,oj
def weapon(A):
    """さびた剣（z＝先、x＝刃の向き）・板の盾（x＝おもて、z＝上）・さびたかぶと"""
    bl,bw,nt=ST.get('blade',(.98,.036,1.));L=bl;vs=[];fs=[];N=int(15*max(1,bl));r=np.random.RandomState(6)
    for i in range(N):
        u=i/(N-1);w=bw*(1-.25*u+ST.get('belly',0)*math.sin(u*3.1)*u)*(1 if u<.86 else max(.02,(1-u)/.14));n1,n2=(r.rand(2)<.3)*r.rand(2)*.014*nt*(u<.85)
        vs+=[(-w+n1,0,.10+u*(L-.10)),(0,.0095*(1-u*.6),.10+u*(L-.10)),(w-n2,0,.10+u*(L-.10)),(0,-.0095*(1-u*.6),.10+u*(L-.10))]
    for i in range(N-1):
        for j in range(4): a=i*4+j;b=i*4+(j+1)%4;fs.append((a,b,b+4,a+4))
    A('wep',K.obj('blade',vs,fs,'edge',False),tube([(-.115,0,.085),(0,0,.095),(.115,0,.085)],[.014,.017,.014],'iron',8),tube([(0,0,-.10),(0,0,.09)],.0165,'wood',8),Sdf().ball((0,0,-.115),.027).mesh('pm','iron',.006))
    vs=[];fs=[];N=15;M=11
    for j in range(N):
        t=j/(N-1);z=.25-.56*t;wd=.20*(1 if t<.42 else math.sqrt(max(0,1-((t-.42)/.6)**2.1)))
        for i in range(M): u=i/(M-1)*2-1;y=u*max(wd,.01);ch=.05*max(0,1-abs(u-.55)*5)*(j==0);vs.append((-.9*y*y*1.1,y,z-ch))
    for j in range(N-1):
        for i in range(M-1): a=j*M+i;fs.append((a,a+1,a+1+M,a+M))
    o=K.solid(K.obj('sh',vs,fs,'plank',False),.018);rim=[vs[i] for i in range(M)]+[vs[j*M+M-1] for j in range(1,N)]+[vs[j*M] for j in range(N-1,0,-1)]
    A('shd',o,tube(rim+rim[:1],.0125,'iron',7,cap=False),Sdf().ball((.012,0,.02),(.030,.062,.062)).mesh('boss','iron',.007),K.bevel_box('b1',(.012,.37,.030),'iron',.004,off=(.006,0,.13)),K.bevel_box('b2',(.012,.33,.030),'iron',.004,off=(.008,0,-.09)))
def build():
    S=ST;mat('bone',S['bone'],S['stain'],.62,.35,17,ao=.07,aod=.82,lo=S.get('lo',.30),hi=S.get('lo',.30)+.26);mat('tooth',tuple(min(1,c*1.25) for c in S['bone']),S['stain'],.45,0,30,ao=.02,aod=.7)
    mat('eye',S['eye'],emit=S['eyeE']);mat('rag',S['rag'],S['rag2'],.95,.6,26,ao=.08);mat('iron',S['iron'],S['iron2'],.55,.5,24,metal=.55,ao=.05,aod=.6);mat('edge',(.50,.47,.45),(.20,.10,.06),.42,.3,22,metal=.45,ao=0,lo=.32,hi=.5)
    mat('wood',S['wood'],tuple(c*.35 for c in S['wood']),.8,.6,14,stretch=(1,1,.12));mat('link',S['link'],emit=3.2);mat('plank',(.19,.11,.06),(.05,.028,.018),.85,.6,9,stretch=(1,5,.35),ao=.04);mat('soil',(.105,.062,.04),(.03,.018,.014),.95,.9,22,ao=.05);mat('stone',(.17,.14,.12),(.07,.05,.045),.9,.5,20);mat('core',(.022,.012,.012),(.008,.005,.006),.9,0,20,ao=0);mat('flesh',(.20,.05,.035),(.06,.015,.012),.5,.5,40)
    if S['claw']: mat('claw',(.55,.44,.33),(.2,.1,.06),.4,.2,30,ao=0)
    if S['hair']: mat('hair',(.035,.028,.045),(.010,.008,.014),.6,.3,40,stretch=(1,1,.1))
    if S['horn']: mat('horn',(.20,.15,.11),(.06,.04,.03),.5,.5,30)
    A=KIT.add
    for s in 'LR':
        A('th'+s,bone(H_['th'],.030));A('sh'+s,*pair(H_['sh'],.0165,.021));A('kn'+s,Sdf().ball((.012,0,0),(.030,.030,.034)).mesh('k','bone',.006));A('ft'+s,foot())
        A('ua'+s,bone(H_['ua'],.024));A('fa'+s,*pair(H_['fa'],.0135,.015));A('el'+s,Sdf().ball((-.006,0,0),(.024,.026,.026)).mesh('k','bone',.006));A('so'+s,Sdf().ball((0,0,0),.036).mesh('k','bone',.006))
    A('hdR',*hand(S['claw'],1),k=1.25);A('hdL',*hand(S['claw'],1),k=1.15);A('hdO',*hand(S['claw'],0),k=1.25)
    p=Sdf(.018)
    for s in(1,-1): p.ball((-.02,s*.085,.045),(.050,.022,.062),R=Rz(s*28)@Ry(-15)).cap((.02,s*.075,-.005),(.055,s*.02,-.045),.017,.014).cap((-.03,s*.05,-.01),(.02,s*.045,-.085),.017,.015).ball((.0,s*.095,-.02),.03)
    p.cap((-.065,0,.07),(-.075,0,-.03),.040,.018);A('hip',p.mesh('pelvis','bone',.0065))
    # あばら：背から回って、前へ下がる
    rb=[];Z=(.10,.145,.19,.235,.28,.325,.36);Wd=(.118,.136,.146,.146,.136,.118,.090)
    for i,(z,w) in enumerate(zip(Z,Wd)):
        for s in(1,-1):
            if i==2 and s<0: a1=70       # 折れたあばら
            else: a1=158 if i>1 else 120
            pts=[]
            for a in np.linspace(0,a1,13): t=math.radians(a);pts.append((-.080+.088*(1-math.cos(t)),s*w*math.sin(t)**.8*(.98 if a<90 else 1),z+.022-.085*(a/158)**1.35))
            rb.append(tube(pts,[.0105]*3+[.0118]*7+[.0105,.0095,.0085],'bone',7,sq=1.25))
    st_=Sdf(.01).cap((.096,0,.325),(.108,0,.175),.016,.013,sq=(1,1.5,1)).ball((.095,0,.34),(.016,.034,.022)).mesh('st','bone',.006)
    cl=[tube(curve([(.092,s*.022,.352),(.060,s*.08,.378),(.0,s*.15,.372),(-.015,s*.178,.352)]),.0135,'bone',8) for s in(1,-1)]
    sc=Sdf(.01);[sc.cap((-.095,s*.055,.335),(-.10,s*.085,.215),.012,.010).cap((-.095,s*.055,.335),(-.05,s*.165,.352),.013,.016).cap((-.10,s*.085,.215),(-.05,s*.165,.345),.010,.012).ball((-.098,s*.088,.30),(.009,.040,.060)) for s in(1,-1)]
    core=Sdf(.02).ball((-.015,0,.245),(.070,.098,.140)).ball((-.02,0,.12),(.05,.06,.08)).mesh('core','core',.01)
    A('chest',core,*rb,st_,*cl,sc.mesh('sc','bone',.006))
    for i in range(11): A('v%d'%i,Sdf(.008).ball((0,0,0),(.026,.030,.018)).cap((-.01,0,0),(-.052,0,-.014),.009,.006).cap((-.01,-.045,.0),(-.01,.045,.0),.008,.008).mesh('vt','bone',.006))
    hd,jw=skull(S)
    if S['helm']: hd.append(K.solid(K.lathe('hm',[(.001,.262),(.05,.250),(.086,.215),(.096,.178),(.132,.160),(.138,.152)],'iron',sx=1.10,sy=.98,n=22,bend=lambda p:p+V(-.012,0,.012*math.sin(math.atan2(p[1],p[0])*3+1)*(p[2]<.16)+p[0]*.06)),.008))
    A('head',*hd,k=S['skull']);A('jaw',*jw,k=S['skull'])
    weapon(A)
    for i in range(7): A('ex%d'%i,bone(.15,.020))
    # 掘りおこした土
    rs=np.random.RandomState(4);N=26;M=12;vs=[];fs=[]
    for i in range(N):
        for j in range(M):
            u=i/(N-1)*2-1;v=j/(M-1)*2-1;r=math.hypot(u,v);h=max(0,1-r*r)**.8*(1+.35*rs.randn()*.6);vs.append((u*.62,v*.34,h*1.-.02))
    for i in range(N-1):
        for j in range(M-1): a=i*M+j;fs.append((a,a+M,a+M+1,a+1))
    KIT.soil=K.obj('soil',vs,fs,'soil');KIT.clod=[]
    for i in range(26): r=.018+.03*rs.rand();o=K.obj('clod',[V(*(norm(rs.randn(3))*r)) for _ in range(9)],[],'soil') ;KIT.clod.append(None);bpy.data.objects.remove(o)
    KIT.clods=[Sdf(.01).ball((0,0,0),(.03,.022,.02)).ball((.015,.01,.008),.02).mesh('cl','soil' if i%3 else 'stone',.008) for i in range(22)];KIT.rs=[(rs.rand(),rs.rand(),rs.rand(),rs.rand()*360) for _ in KIT.clods]
def soil(h,q=None):
    """h＝土の高さ（m）。0 なら見えない。fly＝はね上がった土"""
    o=KIT.soil;o.location=(0,0,0) if h>0 else (0,0,-50);o.scale=(1,1,max(h,.001))
    for c,(a,b,d,r) in zip(KIT.clods,KIT.rs):
        x,y=(a*2-1)*.56,(b*2-1)*.26-.05;z=h*max(0,1-(x/.62)**2-(y/.34)**2)**.8+(q or {}).get('fly',0)*d*(1.1-abs(x));c.location=(x*(1+(q or {}).get('fly',0)*.5),y,z) if h>0 else (0,0,-50);c.rotation_euler=(r,r*.7,0);c.scale=(.6+d,)*3
def place(J,q):
    T={};g=lambda k,d=0:q.get(k,d)
    for s in 'LR':
        h,k,a,Rf=J['leg'+s];T['th'+s]=(h,frame(k-h,J['legx'+s]));T['sh'+s]=(k,frame(a-k,J['shinx'+s]));T['kn'+s]=(k+norm(J['legx'+s])*.018,frame(a-h,J['legx'+s]));T['ft'+s]=(a,Rf)
        S,e,H=J['arm'+s];out=norm(e-(S+H)/2+J['Rc']@V(-.1,0,0));T['so'+s]=(S,np.eye(3));T['ua'+s]=(S,frame(e-S,out));T['el'+s]=(e,frame(H-e,-out))
        if s=='R' and g('ext')>.05:      # 腕の骨がはずれて、光でつながったまま のびる
            d=H-e;L=np.linalg.norm(d);u=d/L;n=min(7,int(round(L/.215)));F=frame(d,out);w=V(0,0,-1)
            for i in range(n): sag=math.sin(math.pi*(i+.5)/n)*.05;T['ex%d'%i]=(e+u*(L/n)*(i+.12)+w*sag,F)
            dyn_link=[e+u*L*t+w*math.sin(math.pi*t)*.05 for t in np.linspace(0,1,9)]
        else: T['fa'+s]=(e,frame(H-e,out)); dyn_link=None
        if s=='R': KIT.link=dyn_link
        T['hdO' if s=='L' and (g('back') or not ST.get('shield',1)) else 'hd'+s]=(H,frame(J['hf'+s],np.cross(norm(J['hf'+s]),V(0,1,0)) if s=='R' else out*-1))
    Rc,C,pel=J['Rc'],J['C'],J['pel'];T['hip']=(pel,J['Rp']);T['chest']=(C,Rc)
    a=pel+J['Rp']@V(-.055,0,.06);b=C+Rc@V(-.088,0,.10);c=C+Rc@V(-.085,0,.38);d=J['neck']+J['Rh']@V(-.02,0,.02);P=curve([a,b,(b+c)/2,c,d],5);P=[P[int(round(i*(len(P)-1)/10))] for i in range(11)]
    for i,p in enumerate(P): t=P[min(i+1,10)]-P[max(i-1,0)];T['v%d'%i]=(p,frame(t,Rc@V(1,0,0)))
    if g('head',1)>=.5:
        hp,Rh=(V(*q['sk']),Ry(g('skr'))@Rz(g('hy'))) if q.get('sk') else (J['neck']+J['Rh']@V(.01,0,-.03),J['Rh']);T['head']=(hp,Rh);k=ST['skull'];T['jaw']=(hp+Rh@V(-.005,0,.080)*k,Rh@Ry(g('jaw')*8+3))
    w=norm(J['sdir']);hd=J['armR'][2]+norm(J['hfR'])*.085;T['wep']=(hd,frame(w,norm(np.cross(V(-.15,1,0),w))+V(0,.25,0)));S,e,H=J['armL'];yn=math.radians(24-g('shy',-22) if LEFT else g('shy',-22));ny=V(math.cos(yn),math.sin(yn),g('shz',.08));T['shd']=(J['C']+J['Rc']@V(-.19,0,.20),J['Rc']@Rz(180)) if g('back') else (e*.35+H*.65+norm(ny)*(.12 if LEFT else .07),frame(V(g('shr',-.10),0,1),ny))
    if not ST.get('shield',1): T['shd']=HIDE
    return T
def cloth(T,J,q,on=True):
    off=V(0,0,0) if on else V(0,0,-50);pel,Rp=J['pel'],J['Rp'];sw=q.get('sway',0);back=-V(1,0,0)*(.12+.2*abs(sw))
    for i,(x,y,w,L) in enumerate(((.10,-.06,.05,.24),(.08,-.11,.045,.34),(.0,-.135,.05,.26),(-.07,-.11,.05,.36),(-.10,0,.07,.30),(-.07,.11,.05,.28),(.06,.10,.05,.30),(.115,.02,.045,.20))):
        t=pel+Rp@V(x,y,.055)+off;n=norm(Rp@V(x,y,0));side=np.cross(V(0,0,1),n);lg=J['legR' if y<0 else 'legL'];f=norm(lg[1]-lg[0]);strip('rag%d'%i,t,side,lambda u:V(0,0,-1)+n*.25*(1-u)+f*(.55 if x>0 else .25)+back*u+V(1,0,0)*.12*math.sin(q.get('t',0)*6.28+i*1.7+u*2),w*ST.get('ragw',1),L*ST.get('ragl',1),'rag',i)
    # 肩にかかった ぼろ布
    Rc,C=J['Rc'],J['C']
    for i,(x,y,w,L) in enumerate(((-.115,-.05,.05,.24),(-.12,.03,.07,.34),(-.10,.11,.06,.24))):
        t=C+Rc@V(x,y,.385)+off;strip('sh%d'%i,t,Rc@V(0,1,0),lambda u:norm(V(0,0,-1)*(.5+u)+Rc@V(-.55*(1-u)-.15,0,-.2)+V(.1,0,0)*math.sin(q.get('t',0)*6.28+i+u*2)),w,L*ST.get('ragl',1),'rag',20+i)
def hair(T,q):
    if not ST['hair']: return
    a,Rh=T.get('head',HIDE);k=ST['skull'];t=q.get('t',0)*6.28;far=a[2]<-10
    for i,(x,y,z,w,L) in enumerate(((-.02,-.070,.20,.030,.44),(-.06,-.062,.19,.034,.56),(-.10,-.040,.18,.034,.62),(-.118,.0,.17,.036,.66),(-.10,.040,.18,.034,.58),(-.06,.062,.19,.034,.5),(-.02,.070,.20,.030,.42),(.03,-.070,.19,.018,.30),(-.07,-.03,.225,.03,.42),(-.07,.03,.225,.03,.4))):
        b=a+Rh@V(x,y,z)*k;n=norm(Rh@V(x,y*1.3,.06));fl=q.get('hairv',V(-.15,0,0));strip('hair%d'%i,b,norm(np.cross(n,V(0,0,1)))*1,lambda u:n*(1-u)**2*.8+V(0,0,-1)*(.35+u*2.2)+V(*fl)*u*1.5+V(.16,0,0)*math.sin(t+i*.9+u*3)*u,w,(L*k*.8) if not far else .01,'hair',50+i,th=.012,tear=.3)
def belt(J,on=True):
    vs=[];n=20;pel=J['pel'];Rp=J['Rp']
    for z in(.045,.085):
        for i in range(n): a=2*math.pi*i/n;vs.append(pel+Rp@V(math.cos(a)*.108-.012,math.sin(a)*.142,z+.008*math.sin(i*2.3))-(V(0,0,0) if on else V(0,0,50)))
    dyn('belt',vs,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],'rag',.014)
def link(P):
    if not P: P=[V(0,0,-50)+V(0,0,i*.01) for i in range(9)]
    vs=[]
    for i,p in enumerate(P): vs+=[p+V(0,math.cos(a)*.010,math.sin(a)*.010) for a in(0,1.57,3.14,4.71)]
    dyn('link',vs,[(i*4+j,i*4+(j+1)%4,i*4+4+(j+1)%4,i*4+4+j) for i in range(8) for j in range(4)],'link')
# ---------- くずれた骨 ----------
def heap(T,t,spread=0,shake=0,head=1,seed=3):
    """t＝0 立っている → 1 地面に積もった骨。spread＝まわりへ飛びちる"""
    r=np.random.RandomState(seed);o={}
    for n in sorted(T):
        p,R=T[n];a,b,c,d,e=r.rand(5);L=.0;X,Y=(a-.5)*1.0+.02,(b-.5)*.36+.05
        if n in('fl',): continue
        long=n[:2] in('th','sh','ua','fa') and len(n)==3;yaw=c*360;fl=Rz(yaw)@Ry(90 if long else 0)@Rz(d*360)
        if long: X-=.2*math.cos(math.radians(yaw));Y-=.2*math.sin(math.radians(yaw))*.6
        z=.05+.10*max(0,1-abs(X)*1.5)*e
        if n=='chest': X,Y,z,fl=-.12,.06,.115,Rz(200)@Ry(82)
        if n=='hip': X,Y,z,fl=.28,.08,.09,Rz(-30)@Ry(65)
        if n=='head': X,Y,z,fl=.10,-.10,.035+.0,Rz(-22)@Ry(4)@Rx(8)
        if n=='jaw': X,Y,z,fl=.0,0,0,np.eye(3)
        if n=='wep': X,Y,z,fl=.05,-.27,.03,Rz(-6)@Ry(88)@Rz(90)
        if n=='shd': X,Y,z,fl=-.38,-.06,.10,Rz(-60)@Ry(-62)
        if n.startswith('ex'): o[n]=HIDE;continue
        if n=='ftR' or n=='ftL': z=.09
        dly=.28*(1-min(1,p[2]/1.4))*.0+.22*d;u=min(1,max(0,(t-dly)/(1-dly)));tg=V(X*(1+spread*1.3),Y*(1+spread*.5),z+ (spread*(1-spread)*1.6*e if 0<spread<1 else 0));w=u*u if p[2]>tg[2] else u
        q=p+(tg-p)*V(u,u,w);M=R*(1-ss(u))+fl*ss(u);U,_,W=np.linalg.svd(M);M=U@W
        if np.linalg.det(M)<0: U[:,-1]*=-1;M=U@W
        if shake: q=q+V(.012*math.sin(a*50+shake*3),0,.014*abs(math.sin(b*40+shake)));M=Ry(shake*5*(a-.5)*2)@M
        o[n]=(q,M)
    if 'head' in o:
        p,R=o['head'];k=ST['skull'];o['jaw']=(p+R@V(-.005,0,.080)*k,R@Ry(3+(14 if shake>0 else 0)))
        if not head: o['head']=o['jaw']=HIDE
    return o
def draw(q):
    if q.get('J'): J=q['J']
    elif q.get('mo'):      # 動きの記録から
        n,t,lp=q['mo'];S,_=moves.ual(n,t,lp)
        if q.get('pre'): S=q['pre'](S) if callable(q['pre']) else S
        J=moves.toJ(S,0);J=carry(J,q)
    else: J=hum(q,H_)
    T=place(J,q)
    if 'heap' in q: T=heap(T,q['heap'],q.get('spread',0),q.get('shake',0),q.get('head',1))
    if q.get('soilonly'): T={}
    if q.get('only'): T={k:T[k] for k in('head','jaw')}
    KIT.put(T);on='heap' not in q and not q.get('soilonly') and not q.get('only');cloth(T,J,q,on);belt(J,on);link(KIT.link if on else None);soil(q.get('soil',0),q);hair(T,q)
    if 'heap' in q:      # 布も くずれ落ちる
        pel=T['hip'][0];J2=dict(J,pel=V(.1,0,.10),Rp=Rz(20)@Ry(80),C=V(-.25,0,.05),Rc=Ry(75));u=q['heap']
        cloth(T,dict(J2,pel=J['pel']*(1-u)+J2['pel']*u,C=J['C']*(1-u)+J2['C']*u),q,True)
def carry(J,q):
    """記録の動きの上半身を、スコップを前に かまえた形にする"""
    for s,n,sg in(('R','F',-1),('L','B',1)):
        if 'a'+n not in q: continue
        S,e,H=J['arm'+s];Y=Rz(q.get('yw'+n,0));o=q.get('o'+n,10);E=S+Y@D(q['a'+n],o,sg)*H_['ua'];d=Y@D(q['a'+n]+q['e'+n],q.get('p'+n,o*.3),sg);J['arm'+s]=(S,E,E+d*H_['fa']);J['hf'+s]=d
    w=D(q.get('wep',80),q.get('wo',0),-1);J['sdir']=w
    if 'skr' in q: J['Rh']=Rz(q.get('hy',0))@Ry(q['skr'])@Rx(q.get('hr',0))
    return J
# ---------- 動き ----------
Dq=dict(x=0,lean=27,skr=4,aF=4,eF=118,aB=34,eB=52,lF=32,kF=-46,lB=-14,kB=-36,wep=166,oF=16,oB=8,ywB=-14,tw=-16,hy=-16,ext=0.,head=1,bury=0.,jaw=.3,loB=5,loF=5,shy=-22)
def Q(**k): d=dict(Dq);d.update(k);return d
def zombie(name,T,n,**k):
    o=[]
    for i in range(n): t=i/n*T;o.append(dict(mo=(name,t,True),t=i/n,**k));
    return o
# ---------- 人の動きの記録から作る動き（motion.py）。立ち姿から始まって、立ち姿に なめらかに戻る ----------
def up(S_,w=.92): return moves.front(S_,0,2,w=w)                       # 剣を右の肩口に立てて持つ
def stance(u=0.): return up(bend(ual('Zombie_Idle_Loop',(u%1)*1.333,True)[0],-4+1.5*math.sin(u*6.283),0,0,0))
def rec(S_,ext=0.,low=None,hr=0.,**k):
    """記録の関節 → コマの数字。ext＝腕の骨がはずれて のびる長さ"""
    J=retarget(S_,H_);a,e,H=J['armR'];L_=ST.get('blade',(.98,))[0]*1.1;f=(low or .20) if ext>.01 else 0
    if ext>.01:
        u=norm(H-e);m=min(1,ext);w=norm(J['sdir']);d=norm(u*(1-m*.85)+V(.96,-.05,-f)*m*.85);H=e+d*(H_['fa']+ext)
        if m>.3 and w[0]<.5: w=norm(w*(1-m)+V(.9,0,-.05)*m)
        J['sdir']=w
    H[2]=max(H[2],.15);J['armR']=(a,e,H);J['sdir']=land(H,J['sdir'],L_);J['Rh']=J['Rh']@Rx(hr);return Q(J=J,ext=ext,**k)
def swing(c,keys,w,t): return mixS(stance(0),ual(c,warp(keys,t))[0],w)
def a_cut(t):
    S_=swing('Sword_Attack',[(0,0),(.30,.30),(.42,.345),(.52,.505),(.62,.60),(.80,.72),(1.3,1.15)],bl(t,0,.18)*(1-bl(t,.88,1.26)),t)
    return rec(S_,1.02*spline([(0,dict(e=0)),(.40,dict(e=0)),(.49,dict(e=1)),(.66,dict(e=1)),(.86,dict(e=0)),(1.3,dict(e=0))],t)['e'],jaw=.3+2.2*bl(t,.34,.46)*(1-bl(t,.6,.9)),t=t)
def a_bite(t):
    k=spline([(0,dict(l=0,d=0,s=1,h=0,j=.3,x=0)),(.19,dict(l=-30,d=.02,s=.85,h=-10,j=4.6,x=-.14)),(.26,dict(l=-33,d=.03,s=.85,h=-14,j=5,x=-.16)),(.35,dict(l=24,d=.10,s=1.6,h=14,j=.1,x=.26)),(.47,dict(l=27,d=.11,s=1.65,h=8,j=0,x=.28)),(.86,dict(l=0,d=0,s=1,h=0,j=.3,x=0))],t,dict(j=.02,h=.02))
    S_=moves.style(stance(0),k['l'],k['d'],k['s'],-k['l']*.5);return dict(rec(S_,jaw=k['j'],t=t),J=shift(rec(S_)['J'],k['x'],-k['h']))
def shift(J,x,nod=0):
    J=dict(J);v=V(x,0,0)
    for a in('pel','C','neck'): J[a]=J[a]+v
    for s_ in'LR': J['leg'+s_]=tuple(p+v for p in J['leg'+s_][:3])+(J['leg'+s_][3],);J['arm'+s_]=tuple(p+v for p in J['arm'+s_])
    J['Rh']=J['Rh']@Ry(nod);return J
def a_throw(t):
    S_=mixS(stance(0),up(mir(ual('OverhandThrow',warp([(0,0),(.20,.16),(.46,.33),(.60,.43),(.66,.50),(.80,.66),(1.1,1.0)],t))[0]),.9),bl(t,0,.14)*(1-bl(t,.82,1.08)))
    q=rec(S_,jaw=.5+3*bl(t,.3,.55),t=t,back=1 if .10<t<.95 else 0);J=q['J'];H=J['armL'][2]+norm(J['hfL'])*.10;own=J['neck']+J['Rh']@V(.01,0,-.03);m=bl(t,.08,.24)
    if t<.60: q['sk']=tuple(own*(1-m)+(H+V(0,.02,-.02))*m);q['skr']=-30*m;q['hy']=-10*m
    else: q['head']=0
    return q
def a_hurt(t,**k):
    u=spline([(0,dict(l=-26,w=-22,h=-30,d=.06)),(.07,dict(l=-34,w=-30,h=-42,d=.09)),(.24,dict(l=-8,w=-10,h=14,d=.05)),(.38,dict(l=8,w=4,h=10,d=.03)),(.6,dict(l=0,w=0,h=0,d=0))],t,dict(h=.03))
    S_=moves.style(stance(0),u['l'],u['d'],1+u['d']*5,u['w']);q=rec(S_,jaw=.3+4*(1-bl(t,.1,.45)),t=t,**k);q['J']=shift(q['J'],0,u['h']*.6);return q
def motions(an,low,hl):
    st=rec(stance(0));zw=lambda u:ual('Zombie_Walk_Fwd_Loop',u*1.333,True)[0]
    an.update(idle=loop(16,12,lambda u:rec(stance(u),t=u,jaw=.3+.7*max(0,math.sin(u*6.283)))),walk=loop(20,WALK,lambda u:rec(up(zw(u)),t=u,jaw=.4+1.*max(0,math.sin(u*12.57)))),
      attack=once(1.3,30,a_cut),attack2=once(.86,30,a_bite),throw=once(.9,30,a_throw),headless=loop(20,16,lambda u:rec(bend(zw(u),0,14*math.sin(u*6.283)),t=u,**hl)),
      hurt=once(.6,30,a_hurt),hurt_nohead=once(.6,30,lambda t:a_hurt(t,**hl)),turn=turning(lambda u:rec(moves.style(stance(0),7*math.sin(3.14*u),.03*math.sin(3.14*u),1,0),t=u)))
    e=an['emerge'][2][:22];E=hum(e[-1],H_);an['emerge']=(22,0,e+[dict(e[-1],J=mixJ(E,st['J'],u),soil=.05*(1-u),jaw=3*(1-u)) for u in(.25,.6,.88,1.)])
    an['death']=(24,0,[dict(a_hurt(i*.03),heap=u) for i,u in enumerate((.04,.12,.22,.34,.46,.58,.70,.80,.89,.96,1,1))]);an['rise']=(20,0,[dict(st,heap=u) for u in(.96,.90,.80,.68,.54,.40,.27,.16,.07,.02,0)])
    an['rattle']=(28,1,[dict(st,heap=1,shake=s) for s in(1,.3,-1,-.3)]);an['shatter']=(22,0,[dict(st,heap=1,spread=s,head=0) for s in(.06,.2,.36,.5,.63,.74,.83,.9,.95,.98,1,1)])
WALK=24
def frames():
    hl=dict(head=0,back=1)
    walk=[Q(lF=34,kF=-22,lB=-26,kB=-18,tw=-24,t=0,wep=167),Q(lF=12,kF=-14,lB=4,kB=-62,skr=-4,lean=24,jaw=1.6,tw=-14,t=.25,wep=165),Q(lF=-26,kF=-18,lB=34,kB=-22,skr=8,lean=29,tw=-6,t=.5,wep=163),Q(lF=4,kF=-62,lB=12,kB=-14,skr=-3,lean=24,jaw=1.6,tw=-14,t=.75,wep=165)]
    hi=dict(oF=20,tw=-34,lF=22,kF=-24,lB=-24,kB=-20);arm=[Q(aF=40,eF=92,wep=176,lean=24,tw=-24),Q(aF=128,eF=30,wep=190,lean=18,**hi),Q(aF=160,eF=34,wep=222,lean=8,jaw=2,skr=-6,**hi),Q(aF=164,eF=36,wep=228,lean=6,jaw=2.4,skr=-8,**hi),Q(aF=166,eF=36,wep=230,lean=6,jaw=2.4,skr=-8,**hi),
      Q(aF=94,eF=2,ext=1.05,wep=96,lean=50,jaw=3,tw=26,sl=1,lF=50,kF=-44,lB=-34,kB=-14,x=.05),Q(aF=72,eF=2,ext=1.05,wep=72,lean=56,jaw=3,tw=32,sl=2,lF=54,kF=-48,lB=-38,kB=-12,x=.06),Q(aF=69,eF=2,ext=1.05,wep=69,lean=57,tw=32,lF=54,kF=-48,lB=-38,kB=-12,x=.06),Q(aF=68,eF=2,ext=1.0,wep=68,lean=56,tw=30,lF=54,kF=-48,lB=-38,kB=-12,x=.06),Q(aF=60,eF=8,ext=.45,wep=76,lean=50,tw=12,lF=42,kF=-46,lB=-24,kB=-24,x=.03),Q()]
    bite=[Q(lean=26,skr=-16,jaw=2),Q(lean=14,skr=-26,jaw=4.5,aB=40,eB=60,tw=-16),Q(lean=12,skr=-28,jaw=5,aB=44,eB=64,tw=-18),Q(lean=60,skr=16,jaw=.2,lF=48,kF=-46,lB=-34,kB=-10,aB=-20,eB=30,tw=12),Q(lean=62,skr=18,jaw=0,lF=48,kF=-46,lB=-34,kB=-10,aB=-24,eB=30,tw=12),Q(lean=50,jaw=1)]
    thr=[Q(aB=100,eB=70,lean=30,tw=10),Q(aB=128,eB=60,sk=(.14,.02,1.30),lean=18,skr=-20,tw=20),Q(aB=158,eB=44,sk=(-.10,.06,1.62),lean=4,skr=-40,jaw=3,tw=34),Q(aB=162,eB=44,sk=(-.14,.06,1.64),lean=2,skr=-46,jaw=3.5,tw=36),Q(aB=162,eB=44,sk=(-.14,.06,1.64),lean=2,skr=-46,jaw=3.5,tw=36),Q(aB=84,eB=4,lean=52,tw=-26,sk=(1.0,-.02,1.42),**hl),Q(aB=76,eB=4,lean=50,tw=-24,**hl)]
    for q in thr: q['back']=1
    grope=[Q(aB=(62,104,70,110)[i],eB=(6,24,10,22)[i],aF=(24,48,20,44)[i],ywB=(-22,8,24,-4)[i],wep=(92,112,90,108)[i],lean=(30,20,26,14)[i],lF=(30,8,-22,0)[i],kF=(-24,-16,-18,-58)[i],lB=(-26,0,32,10)[i],kB=(-18,-58,-26,-16)[i],tw=(-18,4,20,0)[i],t=i/4,**hl) for i in range(4)]
    dig=[dict(soilonly=1,soil=h/22,fly=f) for h,f in((1.5,0),(3,.0),(4.6,.12),(4,0),(5.2,.25))]+[Q(soil=.25,fly=.3*(i<2),bury=b,aF=156,eF=14,wep=186,aB=a,eB=24,lean=14,skr=-10,jaw=1.5) for i,(b,a) in enumerate(((1.62,120),(1.38,150),(1.14,154),(.80,150),(.44,138),(.14,96)))]+[Q(lean=18,aF=60,wep=92,jaw=3,skr=-10,soil=.12),Q(lean=22,aF=52,wep=94,jaw=3.5,skr=-12,soil=.05)]
    st=Q();low=Q(lean=68,lF=84,kF=-120,lB=36,kB=-112,skr=20)
    an=dict(idle=(8,1,fill([Q(t=0),Q(lean=28.5,skr=6,t=.25,wep=165),Q(lean=30,skr=8,jaw=1.4,t=.5,aB=37,wep=164),Q(lean=28.5,skr=6,t=.75,wep=165)],2,True)),
      walk=(21,1,fill(walk,3,True,lambda u:u)),
      buried=(1,1,[dict(soilonly=1,soil=.13)]),emerge=(22,0,fill(dig[:5],2)+flow(dig[5:],2)),
      attack=(20,0,fill(arm,2)),attack2=(20,0,fill(bite,2)),throw=(16,0,fill(thr,2)),headless=(18,1,fill(grope,3,True)),
      hurt=(20,0,fill([Q(lean=-4,skr=-26,jaw=3,aF=40,eF=90,wep=150,aB=40,eB=40,tw=-26),Q(lean=18,skr=-10,aF=24,eF=104,wep=158,tw=-18)],2)),
      hurt_nohead=(20,0,fill([Q(lean=-8,aF=40,eF=90,wep=150,aB=50,eB=40,tw=-22,**hl),Q(lean=14,aF=24,eF=104,wep=158,**hl)],2)),
      death=(20,0,[dict(st,heap=u,lean=34) for u in(.10,.28,.45,.62,.80,.93,1,1)]),rattle=(28,1,[dict(st,heap=1,shake=s) for s in(1,.3,-1,-.3)]),
      rise=(18,0,[dict(st,heap=u) for u in(.94,.84,.70,.55)]+fill([dict(low),Q(lean=54,lF=50,kF=-80),Q()],2)),
      shatter=(22,0,[dict(st,heap=1,spread=s,head=0) for s in(.06,.2,.36,.5,.63,.74,.83,.9,.95,.98,1,1)]))
    motions(an,low,hl)
    an['_skull']=(1,0,[Q(only=1,lean=0,hy=-20,skr=4,jaw=1.5)])
    return an
SIZE=(200,110,100,70);KS=1.1;BAD=1
def tip(q):
    J=q['J'];h=J['armR'][2]+norm(J['hfR'])*.085;w=norm(J['sdir']);return [pix(h+w*l,SIZE[0]*2,0,SIZE[2]*2,SIZE[3]*2,KS) for l in(1.08*ST.get('blade',(.98,))[0]/.98,.55)]
TRAIL=dict(attack=(a_cut,.43,.55))      # 動き:(秒→コマ, ふり始め, ふり終わり)
def post(im,n,i,q):
    if n not in TRAIL: return im
    f,a,b=TRAIL[n];t=i/30
    if a<t<b+.10: e=min(t,b);return swoosh(im,smooth([tip(f(max(a,e-j*.11/48))) for j in range(49)],3),ST.get('swing',(.55,.85,1.)),.85*(1-max(0,t-b)/.14))
    return im
ANIM=None
def clip(q): return (SIZE[2]+1)*2 if q.get('bury') or q.get('soil') or 'heap' in q or q.get('soilonly') else None
if __name__=='__main__':
    ANIM=frames();run('bone_digger',ANIM,draw,build,SIZE,clip=clip,post=post,k=KS,spp=40,extra=lambda im,n,i:small(im,'bone_skull',52,52))
