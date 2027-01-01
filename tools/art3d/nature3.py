"""見本（hero-3d の森の一場面）の自然さを、精密な部品で作る：木は地面から生え、墓は奥ゆきをばらして かたむけて うめる。根もとに土の盛り上がり・こけ・草"""
from b3 import *
import props3 as P3,json
from props3 import *
_k=set(P3.__dict__);_s=dict(SIZE);_e=P3.EXTRA if hasattr(P3,'EXTRA') else None
import more4 as MO4                                                            # 黒い木と、遠くの町の家
for _n in set(P3.__dict__)-_k: del P3.__dict__[_n]
P3.EXTRA=_e
S=PX/2
# 場所ごとの こさ（始まりの x, 木の間, 木の奥ゆき, 手前の墓の間, 奥の墓の間, 遠い木の間）。0＝置かない。はじめは まばらな野原、進むほど濃い林、墓地、壊れた建物、城
ZONES=[(0,250,(2.7,6.2),200,170,210),(520,100,(2.6,6.6),70,62,120),(1540,104,(3.,8),130,100,105),(3090,112,(2.6,7),140,110,115),(3700,118,(2.6,7),110,90,125),(4480,165,(2.6,7),0,300,170),(5860,54,(2.6,8.4),52,30,50),(8745,300,(3.,7),0,0,0),(9650,480,(4.5,8),330,230,0),(11400,900,(5,8),0,0,0),(11834,0,(3,7),0,0,0)]
PITS=[(6101,6187),(6773,6859),(8405,8491)]                                       # 地下への くずれた穴
GAPS=[(3425,3712),(3998,4486),(8740,9650),(11834,12824)]+PITS
END=11834;SPIDER=(1352,2360,3272);YARD=(5860,8740);TOWN=(9700,11750)                                     # 大狼の広場の手前／集団墓地／城下町
BAKE=('gravestone','cross','dead_tree','big_tree','big_tree2','road_fence','road_lantern','road_sign','rockslide','rubble')      # 絵の中に いっしょに写す飾り（ゲームからは外す。build_project.gd の BAKED と同じ）
def zone(x): return [z for z in ZONES if x>=z[0]][-1]
def layout(d):
    """置き場所。layout_forest.json に しまってある物を使う（飾りや看板を少し動かしても、ほかの木が ずれないように）。まるごと作り直す時は そのファイルを消して layout0 の結果を しまい直す"""
    f=os.path.join(os.path.dirname(os.path.abspath(__file__)),'layout_forest.json');o=[tuple(q) for q in json.load(open(f))] if os.path.exists(f) else layout0(d)
    camp=[p['x'] for p in d['props'] if p['t']=='bonfire' and p['x']<END]          # かがり火の野営（鍛冶屋・荷物・魔導士）の場所は あけておく
    return [q for q in o if not any(c-40<q[1]<c+172 and q[2]<7 for c in camp)]
def layout0(d):
    """森ぜんたいの置き場所。(形, 横の位置, 奥ゆき m, 種類, 乱数の種)。どの絵から作っても同じになる"""
    P=d['props'];top=[p for p in P if not(6030<p['x']<8560 and p['y']>620)];R=random.Random(4);o=[];px=lambda *ts:[p['x'] for p in top if p['t'] in ts]
    far=lambda x,L,r: all(abs(x-q)>r for q in L);free=lambda x,r: all(not(a-r<x<b+r) for a,b in GAPS)
    lan=px('road_lantern');climb=[1704,2016,2408,2712]+px('perch_tree');fire=px('bonfire');sg=[p['x'] for p in top if p['n'].startswith('Sign')];got=[p['x'] for p in P if p['n'].startswith(('pickup','Chest'))]
    tr=[];x=60
    while x<END:                                                              # 太い木
        z=zone(x);x+=z[1]*R.uniform(.62,1.38)
        if free(x,42) and far(x,climb,58) and far(x,fire,46) and far(x,lan,26): y=R.uniform(*z[2]);tr.append((x,y));o.append(('yew' if YARD[0]<x<YARD[1] and R.random()<.62 else 'tree',x,y,R.randrange(40)))
    tx=[q[0] for q in tr if q[1]<4]
    for k,(c,lo,hi) in enumerate(((3,1.28,1.65),(4,2.6,6.6))):                   # 墓と十字架。手前の列と 奥の ばらばら
        x=230
        while x<END:
            z=zone(x);s=z[c]
            if not s: x+=40;continue
            x+=s*R.uniform(.55,1.45)
            if free(x,16) and far(x,fire,38) and far(x,sg if not k else [],22) and far(x,lan if not k else [],20) and far(x,tx if not k else [q[0] for q in tr],22): o.append(('cross' if R.random()<.3 else 'grave',x,R.uniform(lo,hi),R.randrange(4)))
    for q in lan: o.append(('lantern',q,1.4,0))
    for q in px('road_sign'): o.append(('sign',q,1.25,0))
    for q in px('road_fence'):
        for j in range(R.choice([1,2])): o.append(('fence',q+j*64,R.uniform(2.9,4.3),0))
    for q in px('dead_tree'):                                                   # 細い枯れ木は やぶ・切り株・たおれ木に
        t=R.choice(['bush','bush','log','stump','thin']) if q<END else 'thin'
        if q>END or free(q,30): o.append((t,q,R.uniform(2.1,5.5) if t!='thin' else R.uniform(2.4,3.8),R.randrange(3)))
    x=400
    while x<11700:
        x+=R.uniform(260,560)
        if free(x,30) and far(x,fire+sg+got+climb,52) and zone(x)[3]: o.append(('graveF',x,-1.28,R.choice([1,2])))
    o+=[('tree',12166,6.2,11),('tree',12522,5.6,23),('tree',12056,5.0,5),('cross',12132,3.4,0),('grave',12234,4.6,1),('grave',12276,2.9,2),('fence',12344,4.6,0),('fence',12408,4.4,0),('cross',12382,5.8,0),('log',12464,3.2,0),('grave',12494,4.9,3),('stump',12572,3.4,0),('grave',12608,4.2,0),('cross',12084,5.9,0),('bush',12314,5.6,1),('bush',12554,2.4,2)]      # 大狼の広場の奥
    return [q+(1000+i,) for i,q in enumerate(o) if not any(u-4<q[1]<v+4 for u,v in PITS) and not(q[0]=='tree' and any(abs(q[1]-t)<88 for t in SPIDER)) and not(q[0]=='tree' and any(abs(q[1]-t)<46 for t in px('bough_tree1','bough_tree2','bough_tree3','bough_tree4','bough_tree5')))]      # 墓地の まん中の穴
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
    MO4.mats();MO4.M3.extra()
    R=random.Random(40+i);rich('grave',(.09,.09,.095),(.30,.295,.30),(.54,.525,.51),6,bump=1.,dist=.07,crack=.9,island=True,top=(.12,.16,.055),topk=.80);rich('grave2',(.11,.105,.11),(.34,.335,.335),(.58,.565,.545),8,bump=1.,dist=.05,top=(.12,.16,.055),topk=.9)
    def at(px,y): return G.at(px,y) or 0
    def plant(os,px,y,Rm=None,s=1,to=None,sink=.04): place(os,((px-G.x0)/S,y,at(px,y)-sink),Rm,s);(back if to is None else to).extend(os)
    def skirt(px,y,w,n,to=None,h=.3):                                         # 根もと：盛り土・こけ・草のかたまり
        L=back if to is None else to
        for _ in range(int(3+w*3)): a=R.uniform(3.3,6.1);r=R.uniform(.07,.15);x=px+math.cos(a)*w*S*.55;yy=y+math.sin(a)*w*.22;o=rock(R,r*1.3,R.choice(['mossd','soil2','soil2']),14,.5);L.append(put(o,((x-G.x0)/S,yy,at(x,yy)-r*.25),K.Rz(R.uniform(0,360))))
        for _ in range(int(n*1.7)): x=px+R.gauss(0,w*S*.42);yy=y-R.uniform(.05,.3)-.1*w;L.append(put(tuft(R,R.randint(9,18),.08,.05,h*R.uniform(.6,1.2),0,R.choice(['blade','blade','blade2'])),((x-G.x0)/S,yy,at(x,yy))))
    rich('mossd',(.02,.026,.01),(.06,.075,.026),(.12,.14,.05),12,bump=1,dist=.04);rich('soil2',(.03,.019,.013),(.09,.058,.04),(.17,.115,.08),9,bump=1.,dist=.05)
    lo,hi=G.x0+6,G.x0+G.w-6
    for t,px,y,k,sd in layout(d):
        if not lo<px<hi or G.at(px,y) is None: continue
        zs=[G.at(px+q,0) for q in((-34,0,34) if t in('tree','yew','fence','log') else(-15,0,15))]                     # 穴の上・がけのふちには置かない
        if None in zs or max(zs)-min(zs)>1.9: continue
        R=random.Random(sd)
        if t=='yew': plant(MO4.yewtree(random.Random(k*17+3),k),px,y,K.Rz(R.uniform(-180,180)),R.uniform(.9,1.2),sink=.08);skirt(px,y-.3,1.2,8)
        elif t=='tree': plant(bigtree(random.Random(k*13+5),k),px,y,K.Rz(R.uniform(-30,30)),1,sink=.12);skirt(px,y-.35,1.5,9)
        elif t=='grave': plant(grave(R,k),px,y,K.Rz(R.uniform(-26,8))@K.Ry(R.uniform(-9,9))@K.Rx(R.uniform(-10,7)),R.uniform(.92,1.12),sink=R.uniform(.02,.16));skirt(px,y-.1,.75,7)
        elif t=='graveF': plant(grave(R,k),px,y,K.Rz(-16)@K.Ry(-15)@K.Rx(-6),.62,front,.1);skirt(px,y-.02,.5,5,front,.2)
        elif t=='cross': plant(P3.b_cross(R)[:3],px,y,K.Ry(R.uniform(-10,10)),R.uniform(.95,1.15));skirt(px,y-.1,.5,5)
        elif t=='lantern': plant(P3.b_road_lantern(R),px,y);skirt(px,y-.3,.8,6);light_pt(((px-G.x0)/S,y-.55,at(px,y)+1.45),34,(1,.50,.17),.2);light_pt(((px-G.x0)/S,y,at(px,y)+1.48),16,(1,.50,.17),.1)
        elif t=='fence': plant(P3.b_road_fence(R),px,y,K.Rz(R.uniform(-9,9))@K.Ry(R.uniform(-2,2)),1.1);skirt(px,y-.1,2.6,10)
        elif t=='sign': plant(P3.b_road_sign(R)[:-1],px,y,K.Ry(4));skirt(px,y-.05,.3,4)
        elif t=='log': T=Tube();L=1.7;T.limb([V(-L+2*L*u,.1*math.sin(u*5),.16+.05*math.sin(u*7)) for u in np.linspace(0,1,14)],[.2-.07*u for u in np.linspace(0,1,14)],16,.14,k);grow(T,R,V(.6,0,.2),norm(V(.6,-.2,.8)),.9,.06,2,.3);plant([T.obj('bark')],px,y,K.Rz(14 if k else -20));skirt(px,y-.2,2.2,10)
        elif t=='stump': T=Tube();T.limb([V(0,0,-.2),V(0,0,.25),V(.02,0,.55),V(.03,0,.72)],[.42,.33,.30,.29],18,.13,2);roots(T,R,.3,7,2.8,.5);plant([T.obj(),put(K.lathe('ct',[(.001,0),(.27,0)],'cut',n=18),(.03,0,.725))],px,y);skirt(px,y-.3,1.1,6)
        elif t=='thin': T=Tube();r=.085;pts=[V(.12*math.sin(u*4+k),0,-.1+2.1*u) for u in np.linspace(0,1,12)];T.limb(pts,[r*(1.3-.7*u) for u in np.linspace(0,1,12)],12,.1,k);roots(T,R,r,5,2.5,.5);[grow(T,R,pts[j],norm(V(R.choice([-1,1])*R.uniform(.5,1),R.uniform(-.4,.4),.8)),R.uniform(.8,1.4),.04,3,.3,.03,(2,3),.006) for j in(5,7,8,10,11)];plant([T.obj()],px,y);skirt(px,y-.05,.6,6)
        elif t=='bush': T=Tube();[grow(T,R,V(R.uniform(-.15,.15),0,-.05),norm(V(R.uniform(-.8,.8),R.uniform(-.4,.4),1)),R.uniform(.5,.9),.026,3,.35,.03,(2,3),.005) for _ in range(6)];plant([T.obj()],px,y);skirt(px,y-.05,.6,6)
    # 草：かたまって生える。奥の斜面と 道の両わき
    import ground3 as GG
    for R,px in GG.spots(G,24,501):
        y=R.choice([R.uniform(1.0,1.7),R.uniform(1.0,3),R.uniform(1.5,9)])
        if math.sin(px*.05+y*2.1)+math.sin(px*.019-y*1.3)<-.35 or G.at(px,y) is None: continue
        back.append(put(tuft(R,R.randint(6,16),.10,.08,R.uniform(.15,.36)*(1 if y<4 else .8),0,R.choice(['blade','blade','blade','blade2'])),((px-G.x0)/S,y,at(px,y))))
    for R,px in GG.spots(G,3.6,502):
        y=R.uniform(-1.48,-1.02)
        if G.at(px,y) is not None: front.append(put(tuft(R,R.randint(6,14),.10,.05,R.uniform(.14,.30),0),((px-G.x0)/S,y,at(px,y))))
    sg=lambda X0,H,R: H*math.exp(-((X0-.05)/1.7)**2)
    for p in d['props']:                                                        # 落石の山・石のかけら：ひとつずつ その場所の地面に のせる（坂でも 浮かない）
        if p['t'] not in('rockslide','rubble') or not lo-80<p['x']<hi+80: continue
        R=random.Random(int(p['x'])*7+1);c=p['x'];f=-1 if p['f'] else 1;big=p['t']=='rockslide'
        def on(X,Y,Z,r,m='stone2',sink=.25):
            q=c+f*X*S
            if not lo<q<hi: return
            h=G.at(q,Y)
            if h is None or abs(h-at(c,Y))>2.6: return
            back.append(put(rock(R,r,m),((q-G.x0)/S,Y,h+Z-r*sink),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-25,25))))
        if big:
            for i_ in range(26): X=-2.4+4.8*i_/25;h=1.7*math.exp(-((X-.05)/1.7)**2);on(X,2.5,h*.42,.34+h*.24)
            for i_ in range(96): X=R.uniform(-3.1,3.1);h=sg(X,1.95,R);u=R.random();on(X,1.55+R.uniform(-.1,1.1)*(1-u*.6),h*u,R.uniform(.14,.40)*(1.1-.12*abs(X)))
            for i_ in range(16): on(R.uniform(-3.8,3.8),R.uniform(1.15,1.6),0,R.uniform(.06,.14))
            g0=at(c,1.9)
            for a,b_,r0,r1 in((V(-2.5,1.35,.3),V(1.6,1.85,2.25),.13,.09),(V(.3,1.35,1.3),V(.1,1.85,2.35),.055,.03)):
                za=at(c+f*a[0]*S,1.4)+a[2]-.15;zb=max(at(c+f*b_[0]*S,1.9)+b_[2]*.9,g0+b_[2]*.8);back.append(log(V((c-G.x0)/S+f*a[0],a[1],za),V((c-G.x0)/S+f*b_[0],b_[1],zb),r0,r1,'bark',R))
        else:
            for i_ in range(18): X=R.gauss(0,.45);on(X,1.35+R.uniform(-.14,.5),max(0,.30*(1-abs(X))*R.random()),R.uniform(.09,.24)*(1.15-.5*min(1.5,abs(X))))
    for u,mir in((377,1),(424,0),(526,0)):                                         # くずれた穴：岩だなの ふちと下に、落ちて ひっかかった岩
        R=random.Random(u)
        for a,b,r0,r1 in((5,8,0,1),(0,3,3,4),(5,8,6,7),(0,2,9,10),(4,8,12,14)):
            left=a<2;edge=(b+1 if left else a)*16
            for n in range(20):
                if n<9: qx,qy,rr=edge+R.gauss(-3 if left else 3,5),(r0+R.uniform(.25,r1-r0+1))*16,R.uniform(.16,.38)          # 先っぽ
                elif n<16: qx,qy,rr=R.uniform(a,b+1)*16,(r1+1)*16+R.uniform(0,18),R.uniform(.14,.34)                           # 下がわ
                else: qx,qy,rr=R.uniform(a,b+1)*16,r0*16,R.uniform(.07,.15)
                if r1>=14 and 9<=n<16: continue
                px=u*16+(144-qx if mir else qx);py=34*16+qy
                if lo-200<px<hi+200: (back).append(put(rock(R,rr,R.choice(['cave','cave','stone2','soil2'])),((px-G.x0)/S,R.uniform(-1.75,-.9) if n<16 else R.choice([R.uniform(-1.4,-.8),R.uniform(.8,1.4)]),-(py-G.top)/S/CP),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(0,360))))
    mid=[];RM=random.Random(77);x=-100                                          # 遠くの木立（かすむ）
    while x<11700:
        z=zone(max(0,x));x+=(z[5] or 300)*RM.uniform(.7,1.3);sd,y,dz,yw=RM.randrange(9999),RM.uniform(12,17),RM.uniform(-.3,.3),RM.random()<.6
        if not z[5] or not lo<x<hi or any(a-60<x<b+60 for a,b in GAPS if b-a>100): continue
        h=G.at(x,5)
        if h is None: continue
        o=MO4.yewtree(random.Random(sd),sd%7) if yw and YARD[0]<x<YARD[1] else bigtree(random.Random(sd),sd%7);place(o,((x-G.x0)/S,y,h-1.9+dz),None,1.15 if yw and YARD[0]<x<YARD[1] else .86);mid+=o
    x=TOWN[0]-60                                                                # 遠くの 町なみ（かすむ）
    while x<TOWN[1]:
        x+=RM.uniform(120,200);n,y,dz,sd,sc=RM.choice(['town_house3','town_house4','ruin_house1','ruin_house2','town_chapel','ruin_house2','town_house3']),RM.uniform(12,16),RM.uniform(-.2,.5),RM.randrange(9999),RM.uniform(.85,1.1)
        if not G.x0-60<x<G.x0+G.w+60: continue
        h=G.at(min(hi,max(lo,x)),5)
        if h is None: continue
        o=MO4.__dict__['b_'+n](random.Random(sd));place(o,((x-G.x0)/S,y,h-1.7+dz),None,sc);mid+=o
    return mid
