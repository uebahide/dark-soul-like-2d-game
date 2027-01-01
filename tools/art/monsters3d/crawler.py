# 這いずる屍（立体）：腰から下がちぎれ、背骨とはらわたを引きずって、長いうでで這う死体。動きの数字は tools/art/monsters/crawler.py の物をそのまま使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from flesh import *
H_=dict(th=.40,sh=.38,ua=.60,fa=.58,to=.66,sw=.185,hw=.09,an=.085);KS=1.15;SIZE=(140,80,70,62);U=2/(44.9*KS);KIT=Kit();G={}
def bones(J,h=H_,R=None): return {k:v for k,v in bones_of(J,h,R).items() if k[:2] not in('th','sh','ft')}
def shape(d,J):
    C,p=J['C'],J['pel']
    for s,g in(('L',1),('R',-1)):
        a,e,H=J['arm'+s];u=norm(e-a);f=norm(H-e);d.cap(a,e,.050,.036,k=.02).cap(e,H,.040,.024,k=.02).ball(a+u*.12,(.055,.05,.11)).ball(e+f*.13,(.046,.042,.11)).ball(e,.042).ball(a,(.065,.065,.06)).cap(C+V(-.05,g*.03,.40),C+V(-.055,g*.15,.36),.035,.03)
    d.ball(C+V(.0,0,.24),(.105,.155,.20),k=.04).ball(C+V(.0,0,.40),(.085,.15,.08),k=.04).ball(p+V(0,0,.12),(.070,.105,.16),k=.05).ball(p+V(0,0,-.01),(.085,.115,.07),k=.03).cap(C+V(-.01,0,.44),J['neck']+V(.01,0,.02),.045,.040,k=.025)
    for i in range(9): z=-.02+i*.085;d.ball(p+V(-.088-.022*math.sin(i/8*3.1),0,z),(.022,.017,.024),k=.010,sub=0)
    for g in(1,-1):
        d.ball(C+V(-.085,g*.085,.27),(.030,.055,.10),k=.02)
        for i in range(5): z=.30-i*.060;d.cap(C+V(-.055,g*.145,z+.02),C+V(.085,g*.085,z-.03),.014,.012,k=.010,sub=0)
    for g,z in((-1,.055),(1,.02)): d.ball(p+V(.02,g*.09,z),(.06,.03,.05),k=.015,sub=1)
def build():
    sk=((.36,.35,.255),(.115,.125,.085));mat('skin',*sk,.55,.6,11,ao=.07,aod=.9,attr='rest',lo=.34,hi=.62);mat('skin2',*sk,.55,.6,13,ao=.05,aod=.9,lo=.34,hi=.6);mat('wound',(.30,.028,.022),(.09,.010,.012),.28,.6,16,ao=.03);mat('gut',(.42,.13,.115),(.19,.035,.04),.22,.5,14,ao=.04);mat('bone',(.66,.57,.41),(.27,.13,.07),.5,.3,20,ao=.03)
    mat('dark',(.014,.006,.006),(.005,.003,.003),.8,0,ao=0);mat('eye',(.85,.95,.72),emit=1.7);mat('hair',(.022,.017,.021),(.010,.008,.010),.45,.3,ao=0,stretch=(1,1,.1));mat('rag',(.125,.10,.098),(.045,.030,.032),.95,.7,18,ao=.05,attr='rest');mat('nail',(.09,.055,.045),(.04,.02,.02),.4,0,ao=0)
    J=hum(dict(REST,skr=0),H_);d=Sdf(.025);shape(d,J);o=d.mesh('body','skin',.011);G['R']=R=dict(ua=.05,fa=.04,pel=.10,bel=.085,che=.12,nk=.04);G['b']=bones(J,R=R);G['body']=Skin('body',o,G['b'],.04)
    class M: pass
    M.skin=G['body'];M.J=J;M.h=H_;M.R=R;C,p=J['C'],J['pel'];z0=C[2]+.37;rows=[z0-i*.052 for i in range(10)]
    from mathutils.bvhtree import BVHTree
    N=19;t=BVHTree.FromPolygons([tuple(v) for v in M.skin.v],[tuple(q.vertices) for q in o.data.polygons]);vs=[];last=np.zeros(N);rs=np.random.RandomState(4)
    for i,z in enumerate(rows):
        for j in range(N):
            a=math.radians(72+(236-72)*j/(N-1));q=V(math.cos(a),math.sin(a),0);h=t.ray_cast(tuple(V(0,0,z)+q*.8),tuple(-q),.8);r=min(.185,np.linalg.norm(V(*h[0])-V(0,0,z))) if h[0] is not None else .1;r=max(r,last[j]*.96);last[j]=r
            vs.append(V(0,0,z-(rs.rand()*.13 if i==len(rows)-1 else 0))+q*(r+.014))
    hole=set((i,j) for i,j in((2,13),(3,13),(3,14),(4,14),(6,9),(7,9),(7,10),(5,4),(6,4),(8,15),(8,14),(8,5),(8,11)))
    o2=K.obj('rag',vs,[(i*N+j,i*N+j+1,(i+1)*N+j+1,(i+1)*N+j) for i in range(len(rows)-1) for j in range(N-1) if (i,j) not in hole],'rag');G['rag']=Skin('rag',o2,{k:G['b'][k] for k in('pel','bel','che')},.06);K.solid(o2,.008)
    A=KIT.add
    for n in('hdR','hdL'): A(n,*hand('skin2','nail',-1,th=.0125,cl=.045),k=1.28)
    rb=[tube(curve([(-.055,-.120,z+.03),(-.01,-.165,z+.01),(.055,-.150,z-.02),(.095,-.095,z-.045),(.105,-.045,z-.05)]),.0120,'bone',7) for z in(.33,.275,.22,.165,.11)];A('rib',Sdf(.02).ball((.012,-.085,.205),(.082,.068,.155)).mesh('cv','wound',.009),*rb)
    wd=Sdf(.015).ball((0,0,-.045),(.080,.108,.045)).ball((.03,-.05,-.075),(.04,.045,.04)).ball((-.03,.05,-.08),(.035,.04,.045)).cap((0,-.08,-.05),(-.01,-.09,-.14),.02,.006).cap((.04,.03,-.06),(.06,.03,-.15),.022,.006);A('wd',wd.mesh('wd','wound',.008))
    for i in range(10): s=1-.055*i;A('v%d'%i,Sdf(.008).ball((0,0,0),(.032*s,.034*s,.026*s)).cap((0,0,.02*s),(-.012,0,.080*s),.015*s,.006*s).cap((0,-.02,0),(0,-.062*s,.012),.011*s,.006).cap((0,.02,0),(0,.062*s,.012),.011*s,.006).mesh('v','bone',.006))
    # 頭：こけた女の死体。落ちくぼんだ目、さけた口
    s=Sdf(.02).ball((-.015,0,.115),(.100,.080,.098)).ball((.045,0,.075),(.055,.062,.070)).cap((.060,0,.030),(.085,0,.018),.036,.026)
    s.ball((.094,0,.062),(.018,.012,.026),k=.012).cap((.086,-.045,.112),(.086,.045,.112),.015,.015,k=.012)
    for g in(1,-1): s.ball((.096,g*.031,.088),(.027,.023,.024),k=.008,sub=1).ball((.052,g*.060,.040),(.034,.020,.030),k=.012,sub=1).cap((.03,g*.066,.072),(.078,g*.045,.066),.014,.014,k=.010)
    o=[s.mesh('head','skin2',.0065),Sdf().ball((.074,0,.088),(.018,.050,.018)).mesh('d','dark',.007),Sdf(.01).ball((.060,0,.030),(.040,.046,.028)).mesh('gm','wound',.007)]
    for g in(1,-1): o.append(Sdf().ball((.091,g*.031,.087),.0095).mesh('e','eye',.004))
    for i in range(9): a=math.radians(-76+i*19);o.append(cone((.050+.047*math.cos(a),.040*math.sin(a),.022),(.050+.049*math.cos(a),.041*math.sin(a),-.006),.0072,'bone',5))
    A('head',*o,k=1.28)
    jw=Sdf(.014).cap((-.01,-.058,.0),(.078,-.022,-.030),.017,.018).cap((-.01,.058,.0),(.078,.022,-.030),.017,.018).cap((.078,-.02,-.030),(.078,.02,-.030),.019,.019);oj=[jw.mesh('jaw','skin2',.006),Sdf().ball((.035,0,-.018),(.045,.036,.010)).mesh('mo','wound',.006),Sdf(.01).ball((.050,0,-.006),(.036,.017,.009)).mesh('tg','gut',.006)]
    for i in range(7): a=math.radians(-66+i*22);oj.append(cone((.030+.054*math.cos(a),.036*math.sin(a),-.016),(.030+.055*math.cos(a),.037*math.sin(a),.008),.0066,'bone',5))
    A('jaw',*oj,k=1.28)
def draw(q):
    J=hum(dict(aF=10,aB=10),H_);a=math.radians(-q['pitch']);O=V(q['x']*U,0,max(.135,(q['h']-6)*.066+.135));fl=min(1,max(0,(q['h']-6.5)/2.5));R=Ry(90+q['pitch']);ax=R@V(0,0,1)
    J['Rp']=Ry(90+q['pitch']*.55);J['Rc']=R@Rz(7);C=J['C']=O-ax*.16;J['pel']=C-R@V(0,0,.02)-J['Rp']@V(0,0,.13);J['pel'][2]=max(.11,J['pel'][2]);k=H_['to']/.5
    na=math.radians(-q['nk']);N0=C+J['Rc']@V(0,0,.47*k);J['neck']=N0+V(math.cos(na),0,math.sin(na))*.15;J['neck'][2]=max(.13,J['neck'][2]);J['Rh']=Rz(-20)@Ry(q['hd'])
    for s,g,h in(('R',-1,q['n']),('L',1,q['f'])):
        S=C+J['Rc']@V(0,g*H_['sw'],.345*k);J['arm'+s]=(S,S,S);tg=V(O[0]+h[0]*U-.10,g*(.24 if s=='R' else .20),.045+h[1]*U);d=tg-S;L=np.linalg.norm(d)
        reach(J,s,tg,H_,pole=(-.25,g*(.55+.6*(1-fl)),.25+.75*fl));J['hf'+s]=norm(V(1,g*-.12,-.10-.25*q['open']+(.35*q['open'] if h[1]>1 else 0)))
    b=bones(J,R=G['R']);G['body'].deform(b);G['rag'].deform(b);T={};put_hands(T,J,pal=((0,0,-1),(0,0,-1)));T['rib']=(C,J['Rc']);T['wd']=(J['pel'],J['Rp']);T['head']=(J['neck'],J['Rh']);T['jaw']=(J['neck']+J['Rh']@V(.0,0,.012),J['Rh']@Ry(6+q['jaw']*36))
    dr=q['drag'];p=J['pel'];bk=J['Rp']@V(0,0,-1);gz=.050
    def path(y0,ph,L,w,r,n=18):
        o=[p+J['Rp']@V(.01,y0*.5,-.05)]
        for i in range(1,n+1): u=i/n;x=p[0]-.06-u*L;y=y0+math.sin(u*7+ph+dr)*w*u+.02*math.sin(u*15+ph);z=max(r+.006,(p[2]-.02)*(1-u*4.2)+r);o.append(V(x,y,z+abs(math.sin(u*9+ph+dr*.5))*.018*min(1,u*3)))
        return o
    sp=path(0,.4,1.02,.10,.055,24)
    for i in range(10): j=1+i*2.3;k0=int(j);P=sp[k0]*(1-j+k0)+sp[k0+1]*(j-k0);t=norm(sp[k0]-sp[k0+1]);T['v%d'%i]=(P+V(0,0,.050),np.column_stack([-norm(np.cross(np.cross(t,V(0,0,1)),t)),np.cross(t,-norm(np.cross(np.cross(t,V(0,0,1)),t))),t])@Rx(0)@np.array([[0,0,-1.],[0,1,0],[1,0,0]]))
    KIT.put(T)
    tubes('g1',path(-.085,1.7,1.10,.13,.034),np.r_[.030,np.linspace(.036,.014,18)]*(1+.16*np.sin(np.arange(19)*2.1)),'gut');tubes('g2',path(.07,3.4,.86,.15,.030),np.r_[.026,np.linspace(.032,.012,18)]*(1+.16*np.sin(np.arange(19)*2.3)),'gut');tubes('g3',path(-.03,5.1,.60,.12,.026),np.r_[.02,np.linspace(.028,.010,18)],'wound')
    Rh=J['Rh'];hc=J['neck'];r=np.random.RandomState(3)
    for i in range(20):
        a=math.radians(28+i*15.5);d=V(math.cos(a),math.sin(a),0);face=abs(((i*15.5+28+180)%360)-180)<52;o=hc+Rh@(V(-.02,0,.185)+V(d[0]*.085,d[1]*.075,-.02-.02*r.rand()))*1.;o=hc+Rh@(V(-.02+d[0]*.105,d[1]*.092,.19)*1.18);out=Rh@d;L=(.30+.22*r.rand())*(.45 if face else 1);z0=o[2]
        def dirs(u,o=o,out=out,L=L,i=i):
            z=o[2]-L*u*.9;f=V(0,0,-1) if z>.05 else V(-.9,.25*((i%3)-1),-.02);return f+out*.55*(1-u)**2+V(-.16*u,0,0)+V(.10*math.sin(dr+i+u*3),0,0)
        strip('h%d'%i,o,np.cross(V(0,0,1),out)+V(1e-3,0,0),dirs,.030,min(L,max(.12,z0*1.25)),'hair',i,th=.010,n=8,tear=.5)
    for s in 'LR': S,e,H=J['arm'+s];wraps('wa'+s,J,(e,H),(.60,.72),(.050,.036),'rag',.018,3)
if __name__=='__main__':
    run('torn_corpse',dense(old('crawler').ANIMS,2),draw,build,SIZE,k=KS,spp=40,clip=lambda q:142)
