"""第2ステージの 草むら（森）と 岩の洞窟に置く物。ground3.py が よぶ。
草むら：絵4〜7（128〜255列）。太い木・やぶ・背の高い草、行き止まりに 岩山の洞窟の入口（247.5列）。洞窟：絵8〜16（256〜543列）。岩・つらら石・石筍だけ"""
from nature3 import *
import nature3 as N3
GATE=132.5*16;MOUTH=247.5*16;INNER2=(261.5*16,30)
BAKE=()
def light(kind,spp):
    if kind=='wood':
        setup(spp,3.6,1.25,.80,.10,(.50,1.,.55));bg=(.16,.21,.38,1);sun_=(.52,.66,1.)
    else: setup(spp,2.0,2.3,.95,.25,(.35,-.8,.9));bpy.context.scene.cycles.max_bounces=2;bg=(.20,.21,.27,1);sun_=(.86,.86,1.)
    bpy.context.scene.world.node_tree.nodes['Background'].inputs[0].default_value=bg
    for l in bpy.data.lights:
        if l.type=='SUN': l.color=sun_
def layout(G):
    R=random.Random(202);o=[];x=128*16
    while x<256*16:                                                              # 太い木（橋のそばは まばら、奥ほど 暗く しげる）
        x+=R.uniform(52,104)
        if abs(x-GATE)>50 and abs(x-MOUTH)>95: o.append(('yew' if R.random()<.3 else 'tree',x,R.uniform(3.2,7.4),R.randrange(40)))
    for t,n in(('bush',58),('log',5),('stump',5),('thin',12),('grave',3)):
        for _ in range(n):
            x=R.uniform(130*16,254*16);y=R.uniform(1.7,6)
            if abs(x-GATE)>45 and (abs(x-MOUTH)>70 or y>5): o.append((t,x,y,R.randrange(3)))
    return [q+(9000+i,) for i,q in enumerate(o)]
def dress(G,d,back,front,i):
    import ground3 as g3
    MO4.mats();MO4.M3.extra();R=random.Random(900+i);lo,hi=G.x0+6,G.x0+G.w-6;X=lambda px:(px-G.x0)/S
    at=lambda px,y: G.at(px,y) or 0
    rich('mossd',(.02,.026,.01),(.06,.075,.026),(.12,.14,.05),12,bump=1,dist=.04);rich('soil2',(.03,.019,.013),(.09,.058,.04),(.17,.115,.08),9,bump=1.,dist=.05)
    rich('cave2',(.045,.042,.046),(.145,.135,.14),(.30,.28,.285),5,bump=1.,dist=.08,crack=1.1);glow('lampg',(1,.60,.22),3.5);glow('holeL',(.30,.36,.56),.5);glow('holeD',(.0035,.003,.003),1.)
    spots=sys.modules['__main__'].spots if hasattr(sys.modules['__main__'],'spots') else g3.spots
    if sys.modules['__main__'].KIND=='cave': cave(G,d,back,front,R,lo,hi,X,at,spots);return []
    rich('grave',(.09,.09,.095),(.30,.295,.30),(.54,.525,.51),6,bump=1.,dist=.07,crack=.9,island=True,top=(.12,.16,.055),topk=.80);rich('grave2',(.11,.105,.11),(.34,.335,.335),(.58,.565,.545),8,bump=1.,dist=.05,top=(.12,.16,.055),topk=.9)
    def plant(os,px,y,Rm=None,s=1,sink=.04): place(os,(X(px),y,at(px,y)-sink),Rm,s);back.extend(os)
    def skirt(px,y,w,n,h=.3):
        for _ in range(int(3+w*3)): a=R.uniform(3.3,6.1);r=R.uniform(.07,.15);x=px+math.cos(a)*w*S*.55;yy=y+math.sin(a)*w*.22;back.append(put(rock(R,r*1.3,R.choice(['mossd','soil2']),14,.5),(X(x),yy,at(x,yy)-r*.25),K.Rz(R.uniform(0,360))))
        for _ in range(int(n*1.7)): x=px+R.gauss(0,w*S*.42);yy=y-R.uniform(.05,.3)-.1*w;back.append(put(tuft(R,R.randint(9,18),.08,.05,h*R.uniform(.6,1.2),0,R.choice(['blade','blade2'])),(X(x),yy,at(x,yy))))
    for t,px,y,k,sd in layout(G):
        if not lo<px<hi: continue
        R=random.Random(sd)
        if t=='yew': plant(MO4.yewtree(random.Random(k*17+3),k),px,y,K.Rz(R.uniform(-180,180)),R.uniform(.9,1.2),.08);skirt(px,y-.3,1.2,8)
        elif t=='tree': plant(bigtree(random.Random(k*13+5),k),px,y,K.Rz(R.uniform(-30,30)),1,.12);skirt(px,y-.35,1.5,9)
        elif t=='grave': plant(grave(R,k),px,y,K.Rz(R.uniform(-26,8))@K.Ry(R.uniform(-12,12)),1,.14);skirt(px,y-.1,.75,7)
        elif t=='log': T=Tube();L=1.7;T.limb([V(-L+2*L*u,.1*math.sin(u*5),.16+.05*math.sin(u*7)) for u in np.linspace(0,1,14)],[.2-.07*u for u in np.linspace(0,1,14)],16,.14,k);plant([T.obj('bark')],px,y,K.Rz(R.uniform(-20,20)));skirt(px,y-.2,2.2,10)
        elif t=='stump': T=Tube();T.limb([V(0,0,-.2),V(0,0,.25),V(.02,0,.55),V(.03,0,.72)],[.42,.33,.30,.29],18,.13,2);roots(T,R,.3,7,2.8,.5);plant([T.obj(),put(K.lathe('ct',[(.001,0),(.27,0)],'cut',n=18),(.03,0,.725))],px,y);skirt(px,y-.3,1.1,6)
        elif t=='thin': T=Tube();r=.085;pts=[V(.12*math.sin(u*4+k),0,-.1+2.1*u) for u in np.linspace(0,1,12)];T.limb(pts,[r*(1.3-.7*u) for u in np.linspace(0,1,12)],12,.1,k);[grow(T,R,pts[j],norm(V(R.choice([-1,1])*R.uniform(.5,1),R.uniform(-.4,.4),.8)),R.uniform(.8,1.4),.04,3,.3,.05,(1,2),.007) for j in(6,8,10,11)];plant([T.obj()],px,y);skirt(px,y-.1,.5,5)
        elif t=='bush': T=Tube();[grow(T,R,V(R.uniform(-.15,.15),0,-.05),norm(V(R.uniform(-.8,.8),R.uniform(-.4,.4),1)),R.uniform(.5,1.1),.026,3,.35,.03,(2,3),.005) for _ in range(6)];plant([T.obj()],px,y);skirt(px,y-.05,.8,9,.5)
    if lo-60<GATE<hi+60: plant(waygate(random.Random(5)),GATE,1.9,None,1.14,0);light_pt((X(GATE)+.42,1.55,at(GATE,1.9)+1.6),26,(1,.55,.22),.1)
    if lo-120<MOUTH<hi+120: R=random.Random(77);plant(cavemouth(R),MOUTH,2.35,None,1.25,.05)
    # 背の高い草の しげみ（奥・道ばた・手前）
    wave=lambda px: .5+.5*math.sin(px*.021+1)*math.sin(px*.0077+2)
    for R,px in spots(G,60,601):
        y=R.choice([R.uniform(1.0,1.9),R.uniform(1.1,3.2),R.uniform(1.5,8)])
        if abs(px-MOUTH)<26 and y<3 or math.sin(px*.05+y*2.1)+math.sin(px*.019-y*1.3)<-.7: continue
        back.append(put(tuft(R,R.randint(8,17),.11,.09,R.uniform(.45,.95)*(.7+.9*wave(px))*(1 if y<4 else .8),0,R.choice(['blade','blade','blade','blade2'])),(X(px),y,at(px,y))))
    for R,px in spots(G,7.5,602):
        y=R.uniform(-1.48,-1.02);front.append(put(tuft(R,R.randint(7,14),.10,.06,R.uniform(.22,.44)*(.7+.7*wave(px)),0),(X(px),y,at(px,y))))
    for R,px in spots(G,1.2,603): r=R.uniform(.10,.3);y=R.uniform(1.2,6);back.append(put(rock(R,r,'mossd'),(X(px),y,at(px,y)),K.Rz(R.uniform(0,360))))
    mid=[];RM=random.Random(78);x=128*16-60
    while x<256*16+60:                                                           # 遠くの木立
        x+=78*RM.uniform(.7,1.3);sd,y,dz=RM.randrange(9999),RM.uniform(11,17),RM.uniform(-.3,.3)
        if lo<x<hi: o=bigtree(random.Random(sd),sd%7) if sd%3 else MO4.yewtree(random.Random(sd),sd%7);place(o,(X(x),y,at(x,5)-1.9+dz),None,.9);mid+=o
    return mid
def spike(R,h,r):
    """石筍・つらら石（下がふとく、ねじれて 先が細い）"""
    n=9;a=R.uniform(0,6);return K.lathe('sp',[(r*(1-.9*(j/n)**.75)*(1+.16*math.sin(j*2.1+a)),h*j/n) for j in range(n)]+[(.004,h)],'cave2',n=11)
def cave(G,d,back,front,R,lo,hi,X,at,spots):
    Z=lambda py:-(py-G.top)/S/CP
    inn=lambda px,py: 0<=py-G.top<G.h and G.back[int(py-G.top),min(G.w-1,max(0,int(px-G.x0)))]>0
    m=G.mask
    for R,px in spots(G,4.2,611):                                                # 天井・床のある高さごとに
        c=min(G.w-1,max(0,int(px-G.x0)));col=m[:,c];tr=np.flatnonzero(np.diff(col.astype(int)))
        for t in tr:
            py=G.top+int(t)+1;y=R.choice([R.uniform(.9,1.5),R.uniform(1.,1.6)]) if not col[t] else R.uniform(-1.4,1.2)
            if col[t]:                                                            # 岩 → 空：天井
                if not inn(px,py+4) or R.random()<.35: continue
                h=R.choice([.35,.5,.7,1.1,1.9])*R.uniform(.7,1.2);o=spike(R,h,h*.17+.05);back.append(put(o,(X(px),y,Z(py)+.22),K.Rx(180)))
            elif inn(px,py-4) and y>0:                                            # 空 → 岩：床（道の奥だけ）
                h=R.choice([.15,.25,.4,.7])*R.uniform(.7,1.3);zz=G.at(px,y,py-20)
                if zz is not None and abs(zz-Z(py))<.9: back.append(put(spike(R,h,h*.24+.05),(X(px),y+.25,zz-.08)))
    for R,px in spots(G,7,612):                                                  # 奥の壁から 出た岩・床のかどの落石
        c=min(G.w-1,max(0,int(px-G.x0)));ys=np.flatnonzero(G.back[:,c])
        if not len(ys): continue
        py=G.top+int(R.choice(ys));r=R.uniform(.12,.55)
        if R.random()<.5: back.append(put(rock(R,r,R.choice(['cave2','cave2','stone2'])),(X(px),1.85+r*.35,Z(py)),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-30,30))))
        else:
            y=R.uniform(1.,1.5);zz=G.at(px,y,py)
            if zz is not None: r=min(r,.3)*R.uniform(.4,1);back.append(put(rock(R,r,'cave2'),(X(px),y,zz+r*.1),K.Rz(R.uniform(0,360))))
    x,row=INNER2
    if lo-60<x<hi+60:
        R=random.Random(x);h=G.at(x,.6,(row-1.5)*16);place(o_:=cavemouth(R,True),(X(x),1.15,h),None,1.15);back.extend(o_);light_pt((X(x),.5,h+1.2),46,(.50,.62,1),.3)
