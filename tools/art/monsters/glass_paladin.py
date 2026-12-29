"""硝子の聖騎士（paladin）。白い陶器のよろいに、中から光がもれる。体と同じ大きさのステンドグラスの大盾を持つ。
_a _b は盾にひびが入った絵。_1 は盾がくだけたあと：盾はなく、割れた硝子の破片が左うでにつきささって、片手のつめになる。体のひびから赤い光。動きは scripts/enemies/paladin.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=230,134,122,100
POR=(206,204,204);PORD=(128,124,140);GOLD=(190,150,74);GOLDD=(110,78,40);BLK=(8,6,14);CLO=(48,56,104);CLOD=(18,20,46);EDGE=(244,240,232);LIT=(255,232,170);LEAD=(44,40,50)
GL=[(196,40,50),(44,86,190),(226,170,50),(40,140,110),(130,60,170),(90,170,214)]
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,h=28,lean=6,nfx=-10,nfy=0,ffx=13,ffy=0,ca=78,ce=30,ka=-34,sx=19,sy=-15,sr=4,hd=0,cr=0,brk=0,fl=0,lit=.5,ha=40,he=20)
def Q(**k): d=dict(D);d.update(k);return d
def shield(A,c,r,cr,lit):     # 盾（斜め前から見た形）。cr=ひびの数
    q=math.radians(r);K=lambda x,y:(c[0]+x*math.cos(q)-y*math.sin(q),c[1]+x*math.sin(q)+y*math.cos(q))
    o=[K(-9,-24),K(0,-30),K(10,-25),K(12,-4),K(9,16),K(1,28),K(-7,17),K(-10,-3)];A.put(GOLD,polys=[o],rad=3,blot=.4,blotc=GOLDD,drop=.6)
    i_=[K(-7,-22),K(0,-27),K(8,-23),K(9.8,-4),K(7,15),K(1,24.6),K(-5.4,16),K(-8,-3)];A.put(LEAD,polys=[i_],rad=1,drop=0)
    C=(0,-6);rim=[(-7,-22),(0,-27),(8,-23),(9,-13),(9.8,-4),(8.6,6),(7,15),(1,24.6),(-5.4,16),(-7,6),(-8,-3),(-7.6,-12)]
    for k in range(12):
        a,b=rim[k],rim[(k+1)%12];s=lambda p,t:(p[0]+(C[0]-p[0])*t,p[1]+(C[1]-p[1])*t)
        A.put(GL[k%6],polys=[[K(*s(a,.07)),K(*s(b,.07)),K(*s(b,.5)),K(*s(a,.5))]],rad=.8,shade=1.1+.4*lit,drop=0,blot=.25,blotc=LEAD);A.put(GL[(k+2)%6],polys=[[K(*s(a,.56)),K(*s(b,.56)),K(*s(b,.8)),K(*s(a,.8))]],rad=.8,shade=1.2+.4*lit,drop=0)
    A.put(LIT,[[P(K(*C),2.6)]*2],rad=2,drop=0);A.tint(EDGE,.75,[[P(K(-6,-19),.5),P(K(-7,-6),.4)],[P(K(-9,-22),.4),P(K(0,-28.6),.4),P(K(9,-24),.4)]],blur=.2)
    rs=np.random.RandomState(4)
    for k in range(cr*3):
        z=(rs.rand()*14-6,rs.rand()*38-20)
        for j in range(3): n=(z[0]+(rs.rand()-.5)*10,z[1]+(rs.rand()-.5)*12);A.tint((250,250,255),.95,[[P(K(*z),.4),P(K(*n),.2)]],blur=.08);z=n
def fig(p):
    A=Parts(W,H);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));br=p['brk'];f=p['fl']
    mid=lambda a_,b_,t,o=0:(a_[0]+(b_[0]-a_[0])*t+o,a_[1]+(b_[1]-a_[1])*t);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
    I=lambda t=(),polys=(),sh=1,**k:A.put(POR,t,polys,shade=sh,**dict(dict(rad=3.4,blot=.22,blotc=PORD,grit=.05,drop=.55),**k));O=lambda t=(),polys=(),sh=1,**k:A.put(GOLD,t,polys,shade=sh,**dict(dict(rad=1.2,blot=.3,blotc=GOLDD,drop=.4),**k))
    LC=(255,80,60) if br else LIT;lit=p['lit']
    def crack(q,s=1): A.tint(LC,min(1,lit*.9*s),[[P(z,1.1) for z in q]],blur=.7);A.tint((255,244,214),min(1,lit*1.2*s),[[P(z,.35) for z in q]],blur=.12)
    def bend(o,q,l1,l2,s):
        dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
    def leg(fx,fy,far):
        sh=.52 if far else 1;ft=(hip[0]+fx,min(G-2.8,G-2.8-fy));o=(hip[0]+(3 if far else -3),hip[1]);k=bend(o,ft,14.4,14.6,-1);A.put(LEAD,[[P(o,3.6),P(k,2.4),P(ft,2)]],rad=2,shade=sh)
        I([[P(mid(o,k,.1),5),P(mid(o,k,.8),3.8)]],sh=sh);I([[P(add(k,(.4,1.6)),3.2),P(mid(k,ft,.45,-.6),3.9),P(ft,2.5)]],sh=sh);I([[P(add(k,(.8,-.8)),3.1),P(add(k,(1.2,1)),2.6)]],sh=sh*1.1,rad=2);O([[P(add(k,(-2.6,2.4)),.7),P(add(k,(3.4,2.6)),.7)]],sh=sh)
        I([[P(add(ft,(-2,.4)),2.7),P(add(ft,(3.6,.7)),2.5),P(add(ft,(8.6,1.6)),1)]],sh=sh,rad=2)
        if br: crack([mid(k,ft,.2,1.6),mid(k,ft,.5,-1),mid(k,ft,.8,1)],sh)
    def arm(s,an,el,far):
        sh=.56 if far else 1;e=X(s,an,13);b=an-el;h=X(e,b,13);A.put(LEAD,[[P(s,3),P(e,2.2),P(h,1.8)]],rad=1.8,shade=sh);I([[P(s,4.4),P(mid(s,e,.7),3.5)]],sh=sh);I([[P(e,2.9),P(mid(e,h,.45),3.7),P(h,2.3)]],sh=sh);O([[P(X(mid(e,h,.82),b+90,3),.7),P(X(mid(e,h,.82),b-90,3),.7)]],sh=sh);I([[P(h,2.5),P(X(h,b,2.4),2.2)]],sh=sh,rad=1.6)
        if br: crack([mid(s,e,.1,1),mid(s,e,.45,-1),mid(s,e,.8,1)],sh)
        return X(h,b,1.4),b
    s1,s2=T(7,27),T(-6,28)
    A.put(CLO,polys=[[T(-4,31),T(-11,18),add(T(-13,0),(-f,0)),add(T(-16,-19),(-f*2,0)),add(T(-10,-17),(-f*1.4,0)),add(T(-7,-23),(-f*1.4,0)),add(T(-3,-16),(-f*.6,0)),T(1,0),T(2,28)]],rad=3,lines=.28,ang=82,blot=.4,blotc=CLOD,shade=.9);O([[P(add(T(-16,-18),(-f*2,0)),.6),P(add(T(-10,-16),(-f*1.4,0)),.6),P(add(T(-7,-22),(-f*1.4,0)),.6),P(add(T(-3,-15),(-f*.6,0)),.6)]])
    if br:     # 左うでに硝子の破片
        h,b=arm(s1,p['ha'],p['he'],True)
        for j,(l,c) in enumerate(((17,0),(22,1),(18,5))): d=b+(j-1)*15;A.put(GL[c],polys=[[X(h,d-90,2),X(X(h,d,l*.5),d-90,2.6),X(h,d,l),X(X(h,d,l*.4),d+90,2)]],rad=1,shade=1.3,drop=.3);A.tint(EDGE,.8,[[P(X(X(h,d,l*.3),d-90,2),.35),P(X(h,d,l*.9),.25)]],blur=.1)
    else: arm(s1,40+p['sr'],20,True)
    leg(p['ffx'],p['ffy'],True);leg(p['nfx'],p['nfy'],False)
    A.put(CLO,polys=[[T(-6,4),T(8,3),T(9,-9),T(6,-15),T(2,-10),T(-2,-15),T(-7,-9)]],rad=2.4,lines=.28,ang=86,blot=.4,blotc=CLOD)
    I([[P(T(0,3),6.6),P(T(.6,11),7.2),P(T(1,20),9.4),P(T(1,26),7)]],rad=7);O([[P(T(-7,4),1.1),P(T(0,2.6),1.2),P(T(8,4),1.1)]]);A.tint(PORD,.7,[[P(T(-6,11),.4),P(T(8,10),.4)],[P(T(-6,14.6),.35),P(T(8.6,13.6),.35)]],blur=.15)
    # 胸の丸い硝子窓
    c=T(4.4,20);O([[P((c[0]+4.4*math.cos(t),c[1]+4.6*math.sin(t)),.9) for t in np.linspace(0,6.3,13)]])
    for k in range(6): A.put(GL[k] if not br else (150,30,34),polys=[[c,X(c,k*60,4),X(c,k*60+30,4.2),X(c,k*60+60,4)]],rad=.5,shade=1.2+lit,drop=0)
    A.put(LIT,[[P(c,1.1)]*2],rad=.8,drop=0)
    if br: crack([T(-4,8),T(0,13),T(-2,18),T(0,24)]);crack([T(6,8),T(4,12),T(8,15)])
    # かぶと：顔のない なめらかな仮面、たて1本の光のすきま、光の輪
    q=math.radians(p['hd']);o=T(2.6,33.6);R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q));A.put(LEAD,[[P(T(1,27),3.4),P(R(-.4,3),3)]],rad=2)
    if br<2: O([[P(R(-3+10.6*math.cos(t),-3+10.6*math.sin(t)),.9) for t in np.linspace(.9 if not br else 2.6,.9+5.3 if not br else 5.6,20)]],sh=.95)
    I([[P(R(-1,-2.4),6),P(R(.8,2.6),5)]],[[R(-3,-8),R(3,-8.6),R(6.6,-2),R(5.6,5),R(3,9),R(-2,6)]],rad=4.6,sh=1.05);A.tint(BLK,.9,[[P(R(4,-6),.9),P(R(4.8,0),1),P(R(4,6.4),.6)]],blur=.15);A.tint(LC,min(1,lit*1.3),[[P(R(4.1,-5),.6),P(R(4.8,0),.7),P(R(4.2,5),.35)]],blur=.25)
    O([[P(R(-5.4,-5.6),.8),P(R(0,-8.4),.9),P(R(5,-6.4),.7)]]);I(polys=[[R(-4,-6),R(-13,-13),R(-10,-6),R(-14,-5),R(-9,-1.6),R(-5,0)]],rad=1.4,sh=.95)
    if br: crack([R(-3,-7),R(-1,-3),R(-3,0),R(0,4)]);A.tint((200,40,40),.7,[[P(R(4.6,6),.7),P(R(4,12),.4)]],blur=.3)
    # 盾、手前のうでと 細い剣
    if not br: shield(A,(hip[0]+p['sx'],hip[1]+p['sy']),p['sr'],p['cr'],lit)
    e=X(s2,p['ca'],13);b=p['ca']-p['ce'];h=X(X(e,b,13),b,1.4);k=p['ka'];n=0;L=50
    while h[1]+L*math.sin(math.radians(k))>G-1 and n<120: k+=1 if math.cos(math.radians(k))<0 else -1;n+=1
    K=lambda u,v:(h[0]+u*math.cos(math.radians(k))-v*math.sin(math.radians(k)),h[1]+u*math.sin(math.radians(k))+v*math.cos(math.radians(k)))
    I(polys=[[K(5,-1.9),K(L-9,-1.5),K(L,0),K(L-9,1.5),K(5,1.9)]],rad=1.2,sh=1.1,blotc=GL[5]);A.tint(LC,min(1,.5+lit*.4),[[P(K(8,0),.5),P(K(L-6,0),.35)]],blur=.25);O([[P(K(4,-6),1),P(K(4.6,0),1.3),P(K(4,6),1)],[P(K(-6,0),1.5)]*2]);A.put(LEAD,[[P(K(-5,0),1.1),P(K(3,0),1.1)]],rad=1)
    arm(s2,p['ca'],p['ce'],False);I([[P(add(s2,(-1.4,-.6)),5.2),P(add(s2,(1,1.2)),4.6)]],rad=3.6,sh=1.05);O([[P(add(s2,(-5.6,2.4)),.8),P(add(s2,(-1,5)),.9),P(add(s2,(4.4,4)),.8)]])
    im=A.finish((1,.99,1.02),lift=.46)
    if lit>.9: [px(im,X(R(4.8,0),i*30,4+(i%3)),LC) for i in range(12)]
    return Image.fromarray(im,'RGBA')
def seq(br):
    L=lambda **k:Q(**dict(k,brk=br,**({} if not br else dict(lean=k.get('lean',6)+10))))
    idle=[L(h=28-[0,.4,.8,.4][i],fl=[0,.6,0,-.4][i],lit=.5+.1*(i%2)+br*.3,ha=60,ca=78) for i in range(4)];walk=[]
    for i in range(8): t=i/8*2*math.pi;s=1.3 if br else 1;walk.append(L(nfx=1+math.cos(t)*10*s,nfy=max(0,math.sin(t))*4*s,ffx=1-math.cos(t)*10*s,ffy=max(0,-math.sin(t))*4*s,h=27+abs(math.sin(t))*1.2,lean=8+math.sin(t)*1.6,sy=-15+math.sin(t*2)*.8,ca=80+math.sin(t)*8,ha=60-math.sin(t)*20,fl=2+br*3+math.sin(t),lit=.5+br*.4))
    hurt=[L(lean=-12,h=26,ca=40,x=-4,sx=14,sy=-12,sr=-12,hd=-12,fl=-3,ha=20,cr=1)]
    return L,idle,walk,hurt
L,idle,walk,hurt=seq(0)
s0=L(lean=-4,ca=150,ce=60,ka=4,x=-3,sx=16,sr=-2,h=27,lit=1);s1=L(lean=26,ca=28,ce=10,ka=9,x=6,sx=12,sy=-12,h=25,nfx=-14,ffx=17,fl=4,lit=1);stab=[L(ca=110,ce=40,ka=0),s0,s0,s0,dict(s0,x=-4),s1,s1,s1,idle[0]]
b0=L(lean=-8,sx=12,sy=-14,sr=-8,x=-4,h=26,lit=.8);b1=L(lean=22,sx=29,sy=-15,sr=10,x=8,h=25,nfx=-15,ffx=16,fl=5,ca=110,lit=1);bash=[b0,b0,b0,dict(b0,x=-5),b1,b1,dict(b1,x=7),idle[0]]
flash=[L(lean=0,sx=20,sy=-19,sr=0,lit=.8+i*.35,ca=96,h=28.4) for i in range(3)]
guard=[dict(idle[0],cr=0),dict(idle[0],cr=1),dict(idle[0],cr=2)]
L1,idle1,walk1,hurt1=seq(1)
brk=[L(lean=-14,sx=16,sr=-20,cr=3,x=-3,h=26,hd=-10,lit=1),L1(lean=-22,h=24,x=-6,ha=20,he=0,ca=40,hd=-16,lit=1.3,fl=-3),L1(lean=8,h=17,nfx=-14,ffx=12,ha=80,ca=84,ce=20,ka=20,hd=20,lit=.7),L1(lean=10,h=16.4,nfx=-14,ffx=12,ha=84,ca=86,ce=20,ka=20,hd=24,lit=.5),L1(lean=4,h=20,nfx=-13,ffx=12,ha=50,ca=80,ka=0,hd=4,lit=1.2)]
r0=L1(lean=10,h=22,ca=160,ce=40,ka=20,ha=150,he=40,nfx=-15,ffx=14,x=-6,lit=1.3);r1=L1(lean=34,h=20,ca=20,ce=6,ka=6,ha=4,he=0,nfx=-21,ffx=19,x=10,fl=8,lit=1.3);r2=L1(lean=26,h=23,ca=100,ce=20,ka=60,ha=20,he=-30,nfx=-17,ffx=18,x=8,fl=4,lit=1.1);rush=[r0,r0,r0,r1,r1,r1,r2,idle1[0]]
c0=L1(lean=-6,ha=-70,he=30,ca=110,x=-3,lit=1.2,h=26);c1=L1(lean=26,ha=36,he=0,ca=120,x=6,h=24,nfx=-14,ffx=16,fl=5,lit=1.2);claw=[c0,c0,c0,c1,dict(c1,ha=60,x=7),dict(c1,ha=60,ca=-50,ce=20,ka=-80,lean=4),dict(c1,ha=80,ca=30,ce=4,ka=30,lean=20,x=9),dict(c1,ha=80,ca=60,ka=50,x=9)]
death=[dict(hurt1[0]),L1(lean=10,h=15,nfx=-14,ffx=11,ca=80,ka=20,ha=70,hd=20,lit=.8),L1(lean=40,h=11,nfx=-18,ffx=2,ca=50,ka=6,ha=60,hd=40,lit=.6),L1(lean=66,h=11,nfx=-24,ffx=-16,ca=20,ce=4,ka=4,ha=40,hd=66,x=-8,lit=.3),L1(lean=70,h=10,nfx=-24,ffx=-16,ca=14,ce=4,ka=2,ha=34,hd=74,x=-8,lit=0)]
CR=lambda ps,c:[dict(p,cr=c) for p in ps]
ANIMS=dict(idle=(4,1,idle),walk=(7,1,walk),stab=(11,0,stab),bash=(11,0,bash),flash=(6,0,flash),hurt=(8,0,[hurt[0]]*2),shatter=(6,0,brk),idle_1=(5,1,idle1),walk_1=(11,1,walk1),rush_1=(11,0,rush),claw_1=(12,0,claw),hurt_1=(8,0,[hurt1[0]]*2),death=(6,0,death))
for _n in ('idle','walk','stab','bash','flash','hurt'):
    for _s,_c in (('_a',1),('_b',2)): ANIMS[_n+_s]=ANIMS[_n][:2]+(CR(ANIMS[_n][2],_c),)
def one(p): return fig(p)
def save(): 
    from multiprocessing import Pool
    with Pool() as q: sheet(os.path.join(HERE,'..','..','..'),'glass_paladin',{n:(f,l,q.map(fig,ps)) for n,(f,l,ps) in ANIMS.items()},12)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],s0,s1,b0,b1,flash[2],guard[2],brk[0],brk[1],brk[2],idle1[0],walk1[1],r0,r1,c1,claw[6],death[4]]
        o=Image.new('RGB',(W*5*2,H*4*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%5*W*2,i//5*H*2),m)
        o.save(sys.argv[1])
    else: save()
