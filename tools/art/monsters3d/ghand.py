# つかむ手（立体）：墓の土からのびる、ひじが2つある巨人のような うで。手のひらに目がある。動きの数字は tools/art/monsters/hand.py の物をそのまま使う
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from m3 import *
from motion import tl,gloop,gline,turning
U=.0356;KS=1.;SIZE=(120,99,89.6,48);KIT=Kit();G={}
FI=((6.,-6.2,-68.,17.,2.1),(13.2,-6.0,-22.5,20.,2.05),(13.6,-2.1,-7.5,23.5,2.15),(13.5,1.9,7.5,22.,2.05),(12.6,5.8,22.5,17.5,1.8));SEG=(.42,.33,.25)
def hand_frame(q):
    a=math.radians(q['a']);u=V(math.cos(a),0,-math.sin(a));l0=V(-math.sin(a),0,-math.cos(a));n0=V(0,-1,0);ph=math.acos(max(-1,min(1,q['vs'])))+math.radians(max(0,min(.7,q['cu']))*48)*(1 if q['vs']>.6 else 0)
    n=n0*math.cos(ph)+l0*math.sin(ph);l=l0*math.cos(ph)-n0*math.sin(ph);Rt=Rz(14);return Rt@u,Rt@l,Rt@n
def joints(q):
    s=q['sink'];P=lambda p,y=0:V(p[0]*U,y*U,(p[1]-s)*U);b=P((0,-8));e1,e2,w=P(q['e1'],1.2),P(q['e2'],-1.0),P(q['w'],0);u,l,n=hand_frame(q);J=dict(b=b,e1=e1,e2=e2,w=w,u=u,l=l,n=n,F=[]);cu=q['cu']
    for i,(x,y,an,L,r) in enumerate(FI):
        t=math.radians(an*q['sp']-(6 if i==0 else 0));c=-.10;p=w+(u*x+l*y)*U;ps=[p]
        for k in SEG:
            d=(u*math.cos(t)+l*math.sin(t))*math.cos(c)+n*math.sin(c);p=p+d*L*k*U;ps.append(p);t+=cu*.34;c+=cu*(1.35 if i else .9)+.06
        ps.append(p+d*.1);J['F'].append(ps)
    return J
def bones(J):
    r=lambda v:v*U;y=V(.1,-1,.1);o=dict(a0=(J['b'],J['e1'],y,r(5.5)),a1=(J['e1'],J['e2'],y,r(4.2)),a2=(J['e2'],J['w'],y,r(3.4)),pl=(J['w'],J['w']+J['u']*12*U,J['n'],r(5.5)))
    for i,ps in enumerate(J['F']):
        for k in range(3): o['f%d%d'%(i,k)]=(ps[k],ps[k+1],J['n'],r(1.6))
    return o
def build():
    u=U;sk=((.345,.335,.245),(.115,.130,.085));mat('skin',*sk,.58,.8,10,ao=.08,aod=.95,attr='rest',lo=.34,hi=.62);mat('vein',(.125,.095,.145),(.07,.055,.085),.5,.3,14,ao=.02);mat('nail',(.070,.048,.040),(.03,.02,.018),.3,.2,16,ao=0);mat('meat',(.34,.035,.028),(.12,.012,.014),.25,.6,16,ao=.04);mat('bone',(.70,.62,.46),(.30,.16,.09),.5,.3,18,ao=.03)
    mat('soil',(.15,.095,.058),(.045,.028,.018),1.,1.2,16,ao=.12);mat('stone',(.25,.25,.265),(.085,.10,.075),.85,.8,10,ao=.05);mat('iron',(.19,.165,.155),(.10,.05,.03),.45,.5,16,metal=.5,ao=.02);mat('white',(.72,.64,.48),(.55,.22,.16),.18,0,9,ao=.03,lo=.45,hi=.75);mat('iris',(1.,.33,.02),(.6,.12,.01),.3,0,emit=.45);mat('dark',(.008,.004,.005),(.004,.002,.002),.3,0,ao=0)
    q=dict(e1=(-5,24),e2=(3,44),w=(0,61),a=-90,sp=1,cu=.0,vs=1,sink=0);J=joints(q);G['J']=J;d=Sdf(1.2*u);c=lambda a,b,ra,rb,k=None,sub=0:d.cap(a,b,ra*u,rb*u,k=None if k is None else k*u,sub=sub);b_,e1,e2,w,U_,L_,N_=[J[k] for k in('b','e1','e2','w','u','l','n')];m=lambda a,b,t:a+(b-a)*t
    c(b_,m(b_,e1,.5),6.6,6.0);c(m(b_,e1,.5),e1,6.0,3.9);d.ball(e1,4.6*u);c(e1,m(e1,e2,.42),4.0,4.8);c(m(e1,e2,.42),e2,4.8,3.0);d.ball(e2,3.7*u);c(e2,m(e2,w,.4),3.3,3.8);c(m(e2,w,.4),w,3.8,2.5)
    for g in(1,-1):      # うき出た すじと骨
        for a,b2,r in((b_,e1,5.4),(e1,e2,4.0),(e2,w,3.0)): c(m(a,b2,.2)+V(g*.45*r*u,-r*u*.86,0),m(a,b2,.92)+V(g*.25*r*u,-r*u*.62,0),.62,.45,.5)
    d.ball(e1+V(-3.4*u,-1.6*u,0),(1.9*u,1.9*u,2.3*u)).ball(e2+V(2.6*u,-1.6*u,0),(1.6*u,1.6*u,2.*u))
    H=lambda x,y,z=0:w+(U_*x+L_*y+N_*z)*u;c(H(0,0),H(4,-2.4),3.0,4.0);c(H(0,0),H(4,2.4),3.0,3.9)
    for (x,y,an,L,r),ps in zip(FI,J['F']):
        if x>8: c(H(3,y*.55),ps[0],3.0,2.35,1.0)
        else: c(H(2,-2),ps[0],3.0,2.6,1.)
    d.ball(H(4.4,-4.6,1.6),(2.8*u,1.4*u,3.6*u),k=1.2*u).ball(H(4.6,5.0,1.2),(1.9*u,1.2*u,4.2*u),k=1.2*u);d.ball(H(8.2,0,2.9),(2.7*u,2.3*u,2.5*u),k=.7*u,sub=1)
    for (x,y,an,L,r),ps in zip(FI,J['F']):
        for k in range(3): r0=r*(1-.17*k);c(ps[k],ps[k+1],r0*.92,r0*.78,.5);d.ball(ps[k],r0*1.10*u,k=.5*u)
    wp=m(b_,e1,.64);d.ball(wp+V(1.*u,-5.4*u,0),(1.9*u,2.0*u,5.4*u),k=.5*u,sub=1)
    o=d.mesh('hand','skin',.34*u);B=bones(J);P=G['P']=[Skin('hand',o,B,1.5*u)]
    def add(o,*ks): P.append(Skin('x',o,{k:B[k] for k in ks},1.5*u))
    for (x,y,an,L,r),ps,i in zip(FI,J['F'],range(5)): t=norm(ps[3]-ps[2]);add(Sdf(.3*u).cap(ps[3]-t*1.1*u-N_*.5*u,ps[3]+t*2.2*u-N_*.3*u,1.05*u*r/2,.72*u*r/2).cap(ps[3]+t*2.2*u-N_*.3*u,ps[3]+t*5.2*u+N_*.9*u,.7*u*r/2,.10*u).mesh('nl','nail',.22*u),'f%d2'%i)
    add(Sdf(.5*u).ball(wp+V(1.*u,-4.0*u,0),(2.1*u,1.5*u,5.8*u)).mesh('wd','meat',.3*u),'a0');add(tube([wp+V(.2*u,-5.1*u,-3.4*u),wp+V(1.5*u,-5.0*u,2.6*u)],[.62*u,.5*u],'bone',7),'a0')
    for a,b2,r,k in((b_,e1,5.9,'a0'),(e1,e2,4.5,'a1'),(e2,w,3.5,'a2')):
        for g in(1,-1): add(tube(curve([m(a,b2,t)+V((g*.62+math.sin(t*9+g)*.22)*r*u,-math.sqrt(max(.05,1-(g*.62+math.sin(t*9+g)*.22)**2))*r*u*(1.06 if .2<t<.7 else .90),0) for t in(.12,.35,.58,.8)]),.30*u,'vein',5),k)
    for i,ps in enumerate(J['F'][1:]): add(tube([H(1,(i-1.5)*1.2,-2.6),ps[0]-N_*1.9*u],[.5*u,.4*u],'skin',5),'pl')
    A=KIT.add;A('socket',Sdf(.4*u).ball((0,0,0),(1.3*u,2.9*u,3.3*u)).ball((1.3*u,0,0),(1.3*u,2.0*u,2.5*u),sub=1,k=.3*u).mesh('so','meat',.22*u));e=[Sdf().ball((0,0,0),2.35*u).mesh('ev','white',.2*u),Sdf().ball((1.35*u,0,0),(1.25*u,1.35*u,1.35*u)).mesh('ir','iris',.15*u),Sdf().ball((2.05*u,0,0),(.75*u,.42*u,1.15*u)).mesh('pu','dark',.11*u)];A('eye',*e);A('lid',Sdf(.3*u).cap((0,-2.9*u,0),(0,2.9*u,0),1.5*u,1.5*u).cap((1.2*u,-2.3*u,0),(1.2*u,2.3*u,0),.42*u,.42*u,sub=1,k=.2*u).mesh('ld','meat',.2*u))
    A('ring',K.ring('r',3.3*u,-.9*u,'iron',t=.55*u),K.ring('r',3.25*u,.9*u,'iron',t=.55*u))
    for i in range(4): A('ch%d'%i,K.obj('l',*torus(1.25*u,.42*u,.62),'iron'))
    r=np.random.RandomState(7)
    for i in range(13):
        s=Sdf(.6*u);R_=r.uniform(1.8,3.0)
        for j in range(4): s.ball(r.randn(3)*R_*.38*u,R_*u*r.uniform(.5,.8),k=.4*u)
        A('m%d'%i,s.mesh('so','soil',.35*u))
    s=Sdf(1.2*u).ball((0,0,0),(12.5*u,4.5*u,7.*u));[s.ball((r.uniform(-9,9)*u,r.uniform(-4,2)*u,r.uniform(1,5)*u),r.uniform(1.4,2.4)*u) for i in range(14)];A('heap',s.mesh('hp','soil',.45*u))
    for i in range(5): A('d%d'%i,Sdf(.3*u).ball((0,0,0),1.15*u).ball((.8*u,.3*u,.2*u),.7*u).mesh('so','soil',.3*u))
    for n,(w_,h) in(('s0',(3.4,6.)),('s1',(2.9,4.))): A(n,K.obj('st',[V(x*w_,y*.9,z*h)*u for y in(-1,1) for x,z in((-1,-1),(1,-1),(1,.55),(.35,1),(-.2,.7),(-1,.9))],[tuple(range(6)),tuple(range(6,12))[::-1]]+[(i,i+6,(i+1)%6+6,(i+1)%6) for i in range(6)],'stone',False))
def draw(q):
    on=q['arm']>=.5;J=joints(q);B=bones(J)
    if not on: B={k:(a-V(0,0,60),b-V(0,0,60),x,r) for k,(a,b,x,r) in B.items()}
    for s in G['P']: s.deform({k:B[k] for k in s.names})
    T={};u=U
    if on:
        w,U_,L_,N_=J['w'],J['u'],J['l'],J['n'];Rf=np.column_stack([N_,np.cross(U_,N_),U_]);o=max(0,min(1,q['eye']));c=w+U_*8.2*u;T['socket']=(c+N_*2.1*u,Rf)
        if o>.06: T['eye']=(c+N_*(.6+1.5*o)*u,Rf)
        if o<.75: T['lid']=(c+N_*(2.0-o*1.3)*u+U_*(2.6*o)*u,Rf);
        t=norm(w-J['e2']);p=J['e2']+(w-J['e2'])*.74;T['ring']=(p,frame(t,V(0,-1,.1)));p=p+V(.6,-3.5,0)*u
        for i in range(4): p2=p-V(-.06*math.sin(q['wob']+i),0,1)*2.0*u;T['ch%d'%i]=((p+p2)/2,np.column_stack([V(1,0,0),V(0,1,0),V(0,0,1)])@Ry(90)@Rx(90*(i%2)));p=p2
    up=q['mound'];wb=q['wob']
    for i in range(13): a=i*2.4;x=-15.5+i*2.55+math.sin(wb+i*2)*wb*.10;h=max(0,1-abs(i-6)/6.4);T['m%d'%i]=(V(x,(-5.2 if i%2 else 3.5)*(1-.4*h*(up>0))+math.sin(a)*1.4,-.9+h*.9+up*h*(1.45 if i%3==0 else .95 if i%3==1 else .45))*u,Ry(a*40+wb*14)@Rz(a*30))
    if up>1:
        T['heap']=(V(0,1.5,-7.5+up*1.25)*u,Ry(3*math.sin(wb*2)))
        for i in range(5): x=-13+i*6.6;y=5+up*1.1+((i*5+wb*3)%7);T['d%d'%i]=(V(x,-3+i%3*2,y)*u,Ry(i*50+wb*40))
    k=up*.45;T['s0']=(V(17,1.5,1.0+k)*u,Ry(14)@Rz(-22));T['s1']=(V(-16.5,-1.0,.5+k)*u,Ry(-16)@Rz(10));KIT.put(T)
def frames():
    O=old('hand');Q=O.Q;M=O.M_;I=O.idle;i0=I[0];w=lambda q,**o:dict(q,**o);A={};st=('arm',);H0,H1=O.hide;r0,r1=O.rise;U0,U1=O.up;s0,s1=O.slam;R0,R1=O.reach;g0,g1=O.grab;t0,t1=O.throw;P0,P1=O.pain;LM=O.limp
    LG={'e1':-.03,'e2':-.01,'w':.01,'a':.02,'cu':.04,'sp':.04}      # ひじ → 手首 → 指の順に動く（むちのように）
    tr=lambda a,b,k,f=75:(lambda t,q:w(q,w=(q['w'][0]+k*math.sin(t*f),q['w'][1]+k*.6*math.sin(t*f*1.3)),a=q['a']+k*2*math.sin(t*f+1)) if a<t<b else q)
    A['idle']=gloop([I[0],I[1],w(I[0],cu=.02,sp=1.12),I[2]],22,19,{'w':.05,'a':.09,'cu':.16,'sp':.14},st);A['hide']=gloop(O.hide,8,10,{'cu':.1},st)
    A['rise']=tl(.45,30,[(0,H1),(.06,w(r0,sink=58)),(.15,w(r1,sink=18)),(.23,w(U0,sink=0,sp=1.5,cu=-.2)),(.30,w(U0,a=-98)),(.45,i0)],LG,st)
    A['slam']=tl(.76,30,[(0,i0),(.10,Q(e1=(-5,23),e2=(8,40),w=(6,53),a=-70,cu=.3,eye=.7)),(.30,w(U0,w=(-15,69))),(.42,w(U1,w=(-21,66),a=-122)),(.49,w(U1,w=(-22,65),a=-126)),(.545,Q(e1=(4,29),e2=(23,40),w=(37,26),a=6,sp=1.2,cu=0,vs=.55,eye=1)),(.58,w(s1,e2=(23,26),w=(37,5),a=2,sp=1.5)),(.66,w(s1,w=(36,7.5),sp=1.2)),(.74,s1)],LG,st,tr(.34,.5,.5))
    A['flat']=tl(1.34,20,[(0,s1),(.25,w(s1,sp=1.05,cu=.10)),(.42,w(s1,sp=1.4,cu=-.04)),(.50,w(s1,sp=1.1,cu=.16,w=(34,7))),(.72,w(s1,e1=(3,27),e2=(20,27),cu=.05,eye=.5)),(.92,w(s1,sp=1.45,cu=-.06)),(1.02,w(s1,cu=.2,sp=1.,w=(33,8))),(1.18,w(s1,e1=(1,27),e2=(19,28),cu=.12)),(1.3,w(s1,e1=(1,27),e2=(18,29),w=(34,8),cu=.16))],{'cu':.03},st)
    A['lift_up']=tl(.3,30,[(0,w(s1,e1=(1,27),e2=(18,29),w=(34,8),cu=.16)),(.10,Q(e1=(-7,26),e2=(9,42),w=(27,26),a=10,cu=.4,sp=.8,vs=.6,eye=.8)),(.20,Q(e1=(-10,25),e2=(3,46),w=(7,58),a=-58,cu=.25,eye=.5)),(.3,i0)],{'e1':-.01,'cu':.02},st)
    op=Q(e1=(1,25),e2=(18,37),w=(33,29),a=-4,sp=1.45,cu=-.05,eye=1)
    A['grab']=tl(1.26,28,[(0,i0),(.20,w(R0,w=(0,49))),(.40,R0),(.50,w(R1,w=(-10,47),a=-14,sp=1.55)),(.55,w(R1,w=(-10,47),a=-13,sp=1.55)),(.61,op),(.67,g0),(.76,w(g0,cu=.8,sp=.55,w=(25,27))),(.92,w(g0,cu=.7,sp=.6,w=(21,29),e2=(13,36))),(1.06,Q(e1=(-7,24),e2=(7,42),w=(8,50),a=-50,cu=.3)),(1.24,i0)],LG,st,tr(.3,.54,.5))
    A['hold']=tl(1.0,28,[(0,g0),(.18,g1),(.26,w(g1,cu=.8,sp=.5)),(.40,w(g1,cu=.72,eye=1)),(.5,w(g1,cu=.82)),(.62,t0),(.72,w(t1,sp=1.5)),(.80,w(t1,w=(33,34),a=14)),(1.0,i0)],{'e1':-.02,'cu':.01},st,tr(.2,.5,.6))
    A['pain']=tl(.56,28,[(0,M(i0,P0,.6)),(.05,w(P0,w=(-17,54),sp=1.6)),(.16,P1),(.26,w(P0,w=(-9,56),a=-112)),(.38,w(P1,w=(-11,52),a=-126,cu=.6)),(.54,P1)],LG,st,tr(.0,.5,.9,60))
    A['burrow']=tl(.5,28,[(0,P1),(.10,w(U0,e1=(-10,24),w=(-10,66),sp=1.5,cu=-.1,eye=.3,mound=0)),(.22,w(U0,sink=26,sp=1.4,cu=.1,eye=0,mound=1)),(.36,w(P1,sink=66,mound=3)),(.43,w(P1,sink=88,mound=4)),(.44,Q(arm=0,mound=4)),(.5,Q(arm=0,mound=4.6,wob=2))],{'cu':.03},st)
    A['mound']=(18,1,[Q(arm=0,mound=5+.8*math.sin(6.283*i/12+1),wob=2+1.7*math.sin(6.283*i/12)) for i in range(12)])
    A['burst']=(26,1,[Q(arm=0,mound=10.5+1.5*math.sin(6.283*i/8+1),wob=3+2.8*math.sin(6.283*i/8)) for i in range(8)])
    A['hurt']=tl(.36,28,[(0,P0),(.06,w(P0,w=(-17,53),a=-138)),(.17,P1),(.36,i0)],LG,st)
    A['death']=tl(1.25,24,[(0,P0),(.10,w(P0,w=(-17,54),sp=1.6)),(.26,P1),(.44,w(U0,w=(-6,70),sp=1.5,eye=.4)),(.54,w(U0,w=(-3,69),a=-84,sp=1.4,eye=.2)),(.70,Q(e1=(6,24),e2=(21,27),w=(36,14),a=20,sp=1.,cu=.2,vs=.5,eye=0)),(.77,LM),(.83,w(LM,w=(36.5,7),e2=(24,11))),(.90,LM),(1.18,w(LM,cu=.7,sp=.4))],LG,st,tr(.4,.56,.7))
    A['turn']=turning(lambda u:gline([(0,i0),(.45,Q(e1=(-8,22),e2=(2,40),w=(-2,54),cu=.35,sp=.85)),(1,i0)],u,{},st));return A
if __name__=='__main__': run('grave_hand',frames(),draw,build,SIZE,k=KS,spp=44,clip=lambda q:181)
