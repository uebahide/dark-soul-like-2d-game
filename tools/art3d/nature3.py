"""見本（hero-3d の森の一場面）の自然さを、精密な部品で作る：木は地面から生え、墓は奥ゆきをばらして かたむけて うめる。根もとに土の盛り上がり・こけ・草"""
from b3 import *
import props3 as P3
from props3 import *
S=PX/2
LAYOUT={  # ゲームの横の位置(ドット), 奥ゆき(m), 形
 1:[('tree',548,2.1,1),('tree',655,5.2,2),('tree',792,2.9,3),('tree',905,6.3,4),('tree',1004,2.2,5),
    ('grave',596,1.35,0),('grave',630,3.1,2),('lantern',672,1.4,0),('cross',724,1.55,1),('grave',752,4.2,1),('grave',836,1.3,3),('grave',868,2.9,0),('cross',884,4.8,0),('grave',936,1.45,2),('cross',968,3.4,1),('grave',706,5.6,3),
    ('fence',580,4.4,0),('fence',838,3.7,1),('sign',566,1.25,0),('log',700,3.3,0),('log',975,5.2,1),('stump',816,5.3,0),('graveF',775,-1.28,1),('bush',620,5.8,0),('bush',925,2.3,1),('bush',740,2.5,2)]}
def bigtree(R,k):
    """画面の上まで のびる太い木。根が地面を つかむ"""
    T=Tube();H=R.uniform(11.5,13.5);r=R.uniform(.33,.46);lean=R.uniform(-.13,.13);n=34;tl=H*R.uniform(.36,.5);pts=[];rs=[]
    for i in range(n+1): t=i/n;pts.append(V(lean*t*t*tl+math.sin(t*6+k)*r*.35*t,math.sin(t*3.7+k)*r*.3*t,-.3+t*(tl+.3)));rs.append(r*(1.55-.55*min(1,t*7)**.6-.30*t))
    T.limb(pts,rs,26,.13,k);roots(T,R,r*.95,8,3.4,.62)
    a=pts[-1]
    for s,w in((-1,.72),(1,.66)): grow(T,R,a-V(0,0,.15),norm(V(s*R.uniform(.35,.75),R.uniform(-.3,.3),1)),(H-tl)*.55,rs[-1]*w,4,.2,.07,(2,3),.014)
    for t in(.55,.72,.86):
        if R.random()<.8: i=int(t*n);s=R.choice([-1,1]);grow(T,R,pts[i],norm(V(s,R.uniform(-.4,.4),R.uniform(.2,.9))),R.uniform(1.2,2.2),rs[i]*R.uniform(.16,.34),3,.3,.05,(1,2),.01)
    os=[T.obj()]
    for _ in range(9): an=R.uniform(3.5,5.9);z=R.uniform(.05,1.1);q=r*(1.35-.2*z);os.append(put(rock(R,R.uniform(.04,.09),'mossd',14,.8),(math.cos(an)*q,math.sin(an)*q,z)))
    return os
def grave(R,k):
    """大きさ・形・欠け方の ちがう墓石（面に 段のふちと ほった字）"""
    w=[.72,.62,.8,.66][k];h=[1.18,1.0,1.02,1.3][k];t=.2;n=14
    def out(s):
        a=w/2*s;zt=h-(1-s)*w/2
        if k==2: return [(-a,-.35),(-a,zt-.16),(-a*.72,zt),(a*.72,zt),(a,zt-.16),(a,-.35)]
        return [(-a,-.35),(-a,zt-a*.9)]+[(-math.cos(i*math.pi/n)*a,zt-a*.9+math.sin(i*math.pi/n)*a*.9) for i in range(1,n)]+[(a,zt-a*.9),(a,-.35)]
    def slab(s,y0,y1,m,b=.022):
        q=out(s);c=len(q);vs=[V(x,y,z) for y in(y0,y1) for x,z in q];o=K.obj('gs',vs,[tuple(range(c)),tuple(range(c,2*c))[::-1]]+[(i,c+i,c+(i+1)%c,(i+1)%c) for i in range(c)],m,False);e=o.modifiers.new('b','BEVEL');e.width=b;e.segments=3;return o
    os=[slab(1,-t/2,t/2,'grave'),slab(.80,-t/2-.022,0,'grave2',.01)];y=-t/2-.026
    if k in(0,3): os+=[box((.055,.02,.34),'dark',(0,y,h*.66),.006),box((.22,.02,.055),'dark',(0,y,h*.72),.006)]
    for i in range(3): L=w*R.uniform(.3,.5);os+=[box((L*R.uniform(.25,.45),.014,.026),'dark',(-w*.2+j*w*.2,y,h*(.44-.09*i)),.003) for j in range(3)]
    return os
def dress(G,d,back,front,i):
    R=random.Random(40+i);rich('grave',(.09,.09,.095),(.30,.295,.30),(.54,.525,.51),6,bump=1.,dist=.07,crack=.9,island=True,top=(.12,.16,.055),topk=.80);rich('grave2',(.11,.105,.11),(.34,.335,.335),(.58,.565,.545),8,bump=1.,dist=.05,top=(.12,.16,.055),topk=.9)
    def at(px,y): return G.at(px,y) or 0
    def plant(os,px,y,Rm=None,s=1,to=None,sink=.04): place(os,((px-G.x0)/S,y,at(px,y)-sink),Rm,s);(back if to is None else to).extend(os)
    def skirt(px,y,w,n,to=None,h=.3):                                         # 根もと：盛り土・こけ・草のかたまり
        L=back if to is None else to
        for _ in range(int(3+w*3)): a=R.uniform(3.3,6.1);r=R.uniform(.07,.15);x=px+math.cos(a)*w*S*.55;yy=y+math.sin(a)*w*.22;o=rock(R,r*1.3,R.choice(['mossd','soil2','soil2']),14,.5);L.append(put(o,((x-G.x0)/S,yy,at(x,yy)-r*.25),K.Rz(R.uniform(0,360))))
        for _ in range(int(n*1.7)): x=px+R.gauss(0,w*S*.42);yy=y-R.uniform(.05,.3)-.1*w;L.append(put(tuft(R,R.randint(9,18),.08,.05,h*R.uniform(.6,1.2),0,R.choice(['blade','blade','blade2'])),((x-G.x0)/S,yy,at(x,yy))))
    rich('mossd',(.02,.026,.01),(.06,.075,.026),(.12,.14,.05),12,bump=1,dist=.04);rich('soil2',(.03,.019,.013),(.09,.058,.04),(.17,.115,.08),9,bump=1.,dist=.05)
    for t,px,y,k in LAYOUT[i]:
        if t=='tree': plant(bigtree(random.Random(k*13+5),k),px,y,K.Rz(R.uniform(-30,30)),1,sink=.12);skirt(px,y-.35,1.5,9)
        elif t=='grave': plant(grave(R,k),px,y,K.Rz(R.uniform(-26,8))@K.Ry(R.uniform(-9,9))@K.Rx(R.uniform(-10,7)),R.uniform(.92,1.12),sink=R.uniform(.02,.16));skirt(px,y-.1,.75,7)
        elif t=='graveF': plant(grave(R,k),px,y,K.Rz(-16)@K.Ry(-15)@K.Rx(-6),.62,front,.1);skirt(px,y-.02,.5,5,front,.2)
        elif t=='cross': plant(P3.b_cross(R)[:3],px,y,K.Ry(R.uniform(-10,10)),R.uniform(.95,1.15));skirt(px,y-.1,.5,5)
        elif t=='lantern': plant(P3.b_road_lantern(R),px,y);skirt(px,y-.3,.8,6);light_pt(((px-G.x0)/S,y-.55,at(px,y)+1.45),34,(1,.50,.17),.2);light_pt(((px-G.x0)/S,y,at(px,y)+1.48),16,(1,.50,.17),.1)
        elif t=='fence': plant(P3.b_road_fence(R),px,y,K.Rz(R.uniform(-9,9))@K.Ry(R.uniform(-2,2)),1.1);skirt(px,y-.1,2.6,10)
        elif t=='sign': plant(P3.b_road_sign(R)[:-1],px,y,K.Ry(4));skirt(px,y-.05,.3,4)
        elif t=='log': T=Tube();L=1.7;T.limb([V(-L+2*L*u,.1*math.sin(u*5),.16+.05*math.sin(u*7)) for u in np.linspace(0,1,14)],[.2-.07*u for u in np.linspace(0,1,14)],16,.14,k);grow(T,R,V(.6,0,.2),norm(V(.6,-.2,.8)),.9,.06,2,.3);plant([T.obj('bark')],px,y,K.Rz(14 if k else -20));skirt(px,y-.2,2.2,10)
        elif t=='stump': T=Tube();T.limb([V(0,0,-.2),V(0,0,.25),V(.02,0,.55),V(.03,0,.72)],[.42,.33,.30,.29],18,.13,2);roots(T,R,.3,7,2.8,.5);plant([T.obj(),put(K.lathe('ct',[(.001,0),(.27,0)],'cut',n=18),(.03,0,.725))],px,y);skirt(px,y-.3,1.1,6)
        elif t=='bush': T=Tube();[grow(T,R,V(R.uniform(-.15,.15),0,-.05),norm(V(R.uniform(-.8,.8),R.uniform(-.4,.4),1)),R.uniform(.5,.9),.026,3,.35,.03,(2,3),.005) for _ in range(6)];plant([T.obj()],px,y);skirt(px,y-.05,.6,6)
    # 草：かたまって生える。奥の斜面と 道の両わき
    for n in range(int(G.w/S*24)):
        px=R.uniform(6,G.w-6)+G.x0;y=R.choice([R.uniform(1.0,1.7),R.uniform(1.0,3),R.uniform(1.5,9)])
        if math.sin(px*.05+y*2.1)+math.sin(px*.019-y*1.3)<-.35: continue
        back.append(put(tuft(R,R.randint(6,16),.10,.08,R.uniform(.15,.36)*(1 if y<4 else .8),0,R.choice(['blade','blade','blade','blade2'])),((px-G.x0)/S,y,at(px,y))))
    for n in range(int(G.w/S*3.6)): px=R.uniform(6,G.w-6)+G.x0;y=R.uniform(-1.48,-1.02);front.append(put(tuft(R,R.randint(6,14),.10,.05,R.uniform(.14,.30),0),((px-G.x0)/S,y,at(px,y))))
    mid=[]                                                                     # 遠くの木立（かすむ）
    for n in range(int(G.w/S/4.6)): RR=random.Random(900+n+i*50);o=bigtree(RR,n);place(o,(1.2+n*4.6+RR.uniform(-1.2,1.2),RR.uniform(12,17),at(G.x0+G.w/2,5)-1.9),None,.86);mid+=o
    return mid
