"""森の終わりの建物（ステージ担当）：こわれた家・塔・石橋・お城の外門・お城の正面。python3 tools/art/castle_out.py [名前…]
お城の石積みの絵（tiles/real/castle_rock）を切りぬいて、影と光をつけて重ねる。細かさは2倍。単位はゲームのドット"""
import sys,os,math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H0=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H0,H0+'/monsters']
import hd
K=4;Z=2
TEX=np.asarray(hd.load('tiles/real/castle_rock').convert('RGB'),'f')
def blur(a,r): return np.asarray(Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(r)),'f')/255
def noise(h,w,seed,s):
    r=np.random.RandomState(seed);o=np.zeros((h,w),'f')
    for k,g in((s,1.),(s/2,.5),(s/4,.3)): o+=np.asarray(Image.fromarray(r.rand(int(h/k)+3,int(w/k)+3).astype('f')).resize((w,h),Image.BICUBIC),'f')*g
    return (o-o.mean())/o.std()
class Wall:
    def __init__(s,w,h,seed=1): s.w,s.h=w,h;s.C=np.zeros((h*Z,w*Z,3),'f');s.A=np.zeros((h*Z,w*Z),'f');s.r=np.random.RandomState(seed);s.seed=seed
    def mask(s,polys,cut=()):
        im=Image.new('L',(s.w*Z*K,s.h*Z*K));d=ImageDraw.Draw(im);q=Z*K
        for p in polys: d.polygon([(x*q,y*q) for x,y in p],fill=255)
        for p in cut: d.polygon([(x*q,y*q) for x,y in p],fill=0)
        return np.asarray(im.resize((s.w*Z,s.h*Z),Image.BOX),'f')/255
    def lay(s,m,c,sh=.55,rng=9):       # 下の物に影を落として、上に重ねる
        if sh: d=np.roll(np.roll(blur(m,rng),4,0),5,1);s.C*=(1-sh*d*(1-m))[...,None]
        s.C=s.C*(1-m[...,None])+c*m[...,None];s.A=np.maximum(s.A,m)
    def stone(s,polys,cut=(),b=1.,tint=(1.,.95,.92),round_=0.,off=None,sh=.55,moss=.5,size=.62,edge=1.,x0=None,x1=None):
        """石積み。b＝明るさ、round_＝まるい塔のふくらみ（x0〜x1）"""
        s.seed+=1;m=s.mask(polys,cut);H,W=m.shape;ox,oy=off or (s.r.randint(900),s.r.randint(900))
        yy,xx=np.mgrid[0:H,0:W];
        if round_: u=np.clip((xx/Z-x0)/(x1-x0)*2-1,-1,1);tx=np.arcsin(u)*(x1-x0)*Z*.55
        else: tx=xx
        c=TEX[((yy/size+oy).astype(int))%1023,((tx/size+ox).astype(int))%1023]*1.25*b
        n=noise(H,W,s.seed,60);d=blur(m,3);gx=np.roll(d,-3,1)-np.roll(d,3,1);gy=np.roll(d,-3,0)-np.roll(d,3,0)
        L=1+n*.09+(gx*.9+gy*1.1)*edge
        if round_: L=L*(1.12-.62*np.clip(u+.35,0,1.4)**1.5*round_-.35*round_*np.clip(-u-.55,0,1))
        c=c*np.clip(L,.2,2.2)[...,None]*np.array(tint,'f')
        g=np.clip((noise(H,W,s.seed+50,40)-(1.5-moss))*.9,0,.55)[...,None];c=c*(1-g)+np.array((62,74,44),'f')*b*g*(c.mean(2,keepdims=True)/70)
        s.lay(m,c,sh);return m
    def flat(s,polys,col,sh=.4,cut=(),var=.12,lit=.8):
        m=s.mask(polys,cut);s.seed+=1;H,W=m.shape;d=blur(m,1.6);L=1+noise(H,W,s.seed,14)*var+((np.roll(d,-2,1)-np.roll(d,2,1))+(np.roll(d,-2,0)-np.roll(d,2,0)))*lit
        s.lay(m,np.array(col,'f')*np.clip(L,.2,2)[...,None],sh,4)
    def dark(s,polys,col=(12,10,18),glow=None):      # 口・窓。glow＝中の明かり
        m=s.mask(polys);H,W=m.shape;c=np.ones((H,W,1),'f')*np.array(col,'f')
        if glow:
            ys,xs=np.where(m>.5);y0,y1=ys.min(),ys.max();t=((np.mgrid[0:H,0:W][0]-y0)/(y1-y0+1))[...,None];c=c*(1-.9*t)+np.array(glow,'f')*np.clip(.35+t*.75,0,1)
        inn=blur(m,2);s.lay(m,c*np.clip(inn*1.5-.3,.25,1)[...,None],0)
        if glow: g=np.clip(blur(m,16)*1.6,0,1)*(1-m)*(s.A>.5);s.C+=np.array(glow,'f')*g[...,None]*.5
    def lines(s,ps,col,w=1.,sh=.35):
        im=Image.new('L',(s.w*Z*K,s.h*Z*K));d=ImageDraw.Draw(im);q=Z*K
        for p in ps:
            d.line([(x*q,y*q) for x,y in p],fill=255,width=max(1,int(w*q)),joint='curve')
        m=np.asarray(im.resize((s.w*Z,s.h*Z),Image.BOX),'f')/255;s.seed+=1;dd=blur(m,1.2);L=1+(np.roll(dd,-1,1)-np.roll(dd,1,1)+np.roll(dd,-1,0)-np.roll(dd,1,0))*1.2+noise(*m.shape,s.seed,10)*.14
        s.lay(m,np.array(col,'f')*np.clip(L,.3,1.8)[...,None],sh,2)
    def ivy(s,x,y,L,n=5,col=(70,82,46)):      # たれさがる つた
        r=s.r
        for i in range(n):
            px,py=x+r.uniform(-7,7),y;pts=[(px,py)];l=L*r.uniform(.4,1.1);lv=[]
            while py<y+l:
                px+=r.uniform(-1.4,1.4);py+=r.uniform(2,4);pts.append((px,py))
                for _ in range(2): a=r.uniform(0,6.3);q=r.uniform(1,2.3);cx,cy=px+math.cos(a)*2.2,py+math.sin(a)*1.6;lv.append([(cx-q,cy),(cx,cy-q*.8),(cx+q,cy+.2),(cx,cy+q)])
            s.lines([pts],(48,40,32),.6,.2);k=r.uniform(.75,1.15);s.flat(lv,tuple(v*k for v in col),.35)
    def grass(s,y,x0=0,x1=None,h=6,n=1.2):
        x1=x1 or s.w;r=s.r;P=[[],[]]
        for i in range(int((x1-x0)*n)): x=r.uniform(x0,x1);q=r.uniform(.4,1)*h;d=r.uniform(-2.4,2.4);P[i%2].append([(x-.6,y+1),(x+d*.4-.4,y-q*.6),(x+d,y-q),(x+d*.4+.4,y-q*.6),(x+.6,y+1)])
        s.flat(P[0],(70,72,42),.2);s.flat(P[1],(110,104,58),.2)
    def haze(s,col,k0,k1):       # 上ほど かすませて、奥の空気になじませる
        t=np.linspace(k0,k1,s.h*Z)[:,None,None];s.C=s.C*(1-t)+np.array(col,'f')*t
    def save(s,name):
        a=np.clip(s.A,0,1);im=Image.fromarray(np.dstack([np.clip(np.round(s.C/4)*4,0,255),np.where(a>.4,255,0)]).astype('uint8'));hd.save(im,'props/'+name,Z)
def box(x0,y0,x1,y1): return [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
def hole(cx,by,r,h,pt=1.18): return [(cx-r,by),(cx-r,by-h)]+[(cx+math.cos(a)*r,by-h+math.sin(a)*r*pt) for a in np.linspace(math.pi,2*math.pi,26)]+[(cx+r,by-h),(cx+r,by)]
def crag(r,x0,x1,y0,y1,step=7,j=6):      # くずれた石のふち（左から右へ、y0 から y1）。石の段々になる
    p=[];x=x0;y=y0
    while x<x1: p.append((x,y));x2=min(x1,x+r.uniform(.7,1.3)*step);p.append((x2,y));x=x2;t=(x-x0)/(x1-x0);y=y0+(y1-y0)*t+r.choice([-1,-.4,0,.5,1])*j
    return p
def rim(s,polys,col=(150,138,140),w=3.4): # 出っぱった石の帯
    s.stone(polys,b=1.35,moss=.2,sh=.7,edge=1.6)
def tooth(s,x0,x1,y,w=9,h=10,gap=6,b=1.1,**k): # のこぎり形のかべ
    P=[];x=x0
    while x+w<=x1+1: P.append(box(x,y-h,x+w,y+2));x+=w+gap
    s.stone(P,b=b,sh=.4,edge=1.3,**k)
def rubble(s,x0,x1,y,n,h=10):
    r=s.r
    for i in range(n):
        x=r.uniform(x0,x1);q=r.uniform(3,8);t=1-abs((x-x0)/(x1-x0)*2-1);yy=y-r.uniform(0,1)*h*t;a=[(x+math.cos(k)*q*r.uniform(.8,1.15),yy-q*.35+math.sin(k)*q*.62*r.uniform(.8,1.15)) for k in np.linspace(0,6.28,8)[:-1]]
        s.stone([a],b=r.uniform(.9,1.5),sh=.6,edge=1.8,moss=.4)
def windows_(s,cx,by,r,h,glow=None): s.stone([hole(cx,by+1.5,r+2.4,h)],b=1.45,edge=1.6,sh=.5,moss=0);s.dark([hole(cx,by,r,h)],glow=glow)
def ruins():       # こわれた家2つ・かべ・塔（中に足場の段）・アーチ
    s=Wall(190,140,11);r=s.r                 # 家1：奥のかべと、三角の屋根あと
    s.stone([[(16,140)]+[(16,70)]+crag(r,16,60,66,30,7,5)+[(60,30),(74,14),(82,8),(92,20)]+crag(r,96,170,34,92,8,7)+[(174,140)]],cut=[hole(58,96,8,16),hole(122,100,9,16)],b=.62,sh=0)
    s.stone([box(8,58,30,140)]+[[(8,58)]+crag(r,8,30,52,60,7,4)+[(30,60)]],b=1.,edge=1.4);s.stone([[(150,140),(150,104)]+crag(r,150,184,100,112,7,4)+[(184,140)]],b=1.02,edge=1.4)
    s.stone([hole(58,98,11.4,17)],cut=[hole(58,99,8,16)],b=1.2,sh=.3,edge=1.6);s.stone([hole(122,102,12.4,17)],cut=[hole(122,103,9,16)],b=1.2,sh=.3,edge=1.6)
    s.lines([[(28,64),(150,82)]],(70,52,42),5);s.lines([[(60,72),(74,28)],[(98,78),(84,30)]],(62,46,38),3.6);s.lines([[(140,81),(170,136)]],(76,56,44),4.4)
    s.ivy(20,60,50,5);s.ivy(92,24,40,4);s.ivy(166,104,24,4);rubble(s,60,186,138,20,12);s.grass(139,4,188,8);s.save('ruin_house1')
    s=Wall(150,190,17);r=s.r                 # 家2：煙突と 戸口の のこった 家
    s.stone([[(20,190),(20,96)]+crag(r,20,64,92,58,7,5)+crag(r,64,132,60,116,8,8)+[(134,190)]],cut=[hole(76,190,14,28),hole(108,152,7,10)],b=.7,sh=0)
    s.stone([box(26,16,48,190)],b=1.05,edge=1.4);rim(s,[box(22,28,52,33),box(23,10,51,16)]);s.dark([box(32,6,42,11)]);s.stone([hole(76,190,18,30)],cut=[hole(76,191,14,28)],b=1.25,edge=1.6);s.stone([hole(108,154,10,11)],cut=[hole(108,155,7,10)],b=1.2,edge=1.6)
    s.stone([box(120,120,142,190),[(120,122)]+crag(r,120,142,114,122,7,4)+[(142,124)]],b=1.,edge=1.4);s.lines([[(50,104),(128,132)]],(70,52,42),5);s.lines([[(66,170),(92,146)],[(64,150),(88,178)]],(84,62,46),5)
    s.ivy(37,34,60,5);s.ivy(100,92,36,4);rubble(s,84,148,188,13,10);s.grass(189,4,148,8);s.save('ruin_house2')
    s=Wall(120,56,23);r=s.r;s.stone([[(4,56)]+crag(r,4,116,20,38,9,9)+[(116,56)]],b=.95,edge=1.4,sh=0);rubble(s,40,118,54,12,8);s.ivy(24,22,26,5);s.grass(55,2,118,7);s.save('ruin_wall')
    s=Wall(130,130,29);r=s.r                 # アーチ：道が くぐる
    s.stone([box(8,34,34,130),box(96,50,122,130)],b=1.,edge=1.4,sh=0);s.stone([hole(65,80,46,14,.92)],cut=[hole(65,81,31,12,.95)],b=1.05,edge=1.5)
    s.stone([crag(r,8,76,20,24,8,6)+[(76,40),(8,44)]],b=1.08,edge=1.4);rim(s,[box(4,74,38,80),box(92,74,126,80)]);s.ivy(22,24,50,5);s.ivy(66,34,26,4);s.ivy(110,54,34,4);rubble(s,86,128,128,8,6);s.grass(129,2,128,6);s.save('ruin_arch')
    s=Wall(170,300,31);r=s.r                 # 塔：内がわが見える。床は 下から48（y=252）・128（y=172）・208（y=92）
    s.stone([[(20,300),(20,40)]+crag(r,20,60,34,58,8,8)+crag(r,60,146,60,130,9,10)+[(150,300)]],b=.55,sh=0)
    for y in(92,172,252): s.dark([box(26,y,150 if y>100 else 92,y+7)],(20,16,20))
    windows_(s,64,150,8,18);windows_(s,112,232,8,18);windows_(s,50,76,6,14)
    s.stone([box(10,30,34,300),[(10,32)]+crag(r,10,34,20,32,8,5)+[(34,34)]],b=1.,edge=1.4);s.stone([[(140,300),(140,150)]+crag(r,140,164,140,158,8,5)+[(164,300)]],b=1.,edge=1.4)
    for y,x1 in((92,92),(172,142),(252,142)):
        s.lines([[(30,y+4),(x1,y+4)]],(92,68,50),7);s.lines([[(30,y+1.2),(x1-1,y+1.2)]],(150,120,88),1.4,0)
        for x in range(40,x1,24): s.lines([[(x,y+9),(x,y+13)]],(60,44,36),5)
    s.dark([hole(84,300,16,26)]);s.stone([hole(84,300,20,28)],cut=[hole(84,301,16,26)],b=1.2,edge=1.6);s.ivy(22,34,90,7);s.ivy(152,150,60,6);s.ivy(70,66,30,4);rubble(s,104,168,298,12,10);s.grass(299,2,168,8);s.save('ruin_tower')
def stone_bridge():      # 1つめの橋：古い石のアーチ橋。床の上の面は y=20、幅18マス
    s=Wall(328,190,41);r=s.r
    s.stone([[(0,20),(328,20),(328,60),(300,150),(300,190),(270,190),(270,130),(262,96),(236,66),(200,48),(164,44),(128,48),(92,66),(66,96),(58,130),(58,190),(28,190),(28,150),(0,60)]],b=.9,edge=1.3,sh=0)
    n=25
    for i in range(n):       # アーチの石
        a,b=[math.pi+(math.pi)*(i+q)/n for q in(.06,.94)];f=lambda q,t:(164+math.cos(t)*q,132+math.sin(t)*q*.84);s.stone([[f(104,a),f(118+(i%2)*3,a),f(118+(i%2)*3,b),f(104,b)]],b=r.uniform(1.1,1.4),edge=1.6,sh=.3)
    rim(s,[box(0,20,328,27)]);s.stone([box(26,150,60,156),box(268,150,302,156)],b=1.4,edge=1.6)
    P=[]                     # 手すりのかべ（こわれて 低くなった所がある）
    for x in range(4,322,16):
        if x in(116,132,212,276): continue
        P.append(box(x,8+r.uniform(-1,2),x+14.6,21))
    s.stone(P,b=1.15,edge=1.7,sh=.4)
    for x in(0,154,310): s.stone([box(x,-0,x+18,21)],b=1.2,edge=1.6);
    s.ivy(80,28,44,6);s.ivy(250,28,60,7);s.ivy(180,28,16,4);s.ivy(20,28,70,5);s.save('stone_bridge')
def gatehouse():         # お城の外門：道が 中を通りぬける。地面は y=236。口は 上まで64
    s=Wall(208,240,51);r=s.r;H=(1.,.93,.9)
    s.stone([box(20,40,188,240)],b=.62,sh=0,tint=H);s.dark([hole(104,240,70,42,.42)],(16,14,20));s.stone([hole(104,240,62,40,.42)],b=.34,sh=0)      # 奥のかべ（通路の中）
    s.stone([box(18,60,190,214)],cut=[hole(104,240,62,42,.42)],b=.92,edge=1.4,tint=H)
    for x0,x1 in((0,42),(166,208)):
        s.stone([box(x0+3,44,x1-3,240)],b=1.02,round_=1.,x0=x0+3,x1=x1-3,tint=H);s.stone([box(x0,32,x1,48)],b=1.2,round_=1.,x0=x0,x1=x1,tint=H);tooth(s,x0,x1,32,8,11,4.6);s.stone([box(x0+1,226,x1-1,240)],b=1.2,round_=1.,x0=x0,x1=x1);windows_(s,(x0+x1)/2-2,104,3.4,16);windows_(s,(x0+x1)/2-2,170,3.4,16)
    rim(s,[box(40,74,168,80)]);tooth(s,42,168,62,10,13,7);windows_(s,78,116,5,12);windows_(s,130,116,5,12)
    s.flat([[(92,88),(116,88),(116,132),(110,127),(104,137),(98,127),(92,132)]],(118,34,34),.6);s.lines([[(104,96),(104,120)],[(98,103),(110,103)]],(190,160,96),1.8)
    s.ivy(30,60,90,8);s.ivy(150,82,50,6);s.ivy(188,60,70,7);rubble(s,2,40,238,7,5);s.grass(239,0,38,7);s.grass(239,172,208,7);s.save('castle_gatehouse')
def front():             # お城の正面。地面は y=356。門の口は x=170（gate_exit を重ねる）
    s=Wall(400,360,61);r=s.r;H=(1.,.92,.9);G=(255,176,88)
    # 奥の高い塔
    for x0,x1,y,rf in((96,140,70,60),(222,262,46,42),(300,336,92,50)):
        s.stone([box(x0,y,x1,260)],b=.66,round_=1.,x0=x0,x1=x1,tint=H,sh=0);s.flat([[(x0-6,y+2),((x0+x1)/2,y-rf),(x1+6,y+2)]],(58,50,66),.5,var=.16);s.stone([box(x0-3,y,x1+3,y+8)],b=.85,round_=1.,x0=x0-3,x1=x1+3)
        c=(x0+x1)/2;windows_(s,c-3,y+44,4,14,G);windows_(s,c-3,y+92,4,14,G if x0!=300 else None)
    s.haze((150,116,124),.42,.12);s.C*=(s.A>.4)[...,None]
    # 主館
    s.stone([box(60,132,400,360)],b=.84,edge=1.3,tint=H);rim(s,[box(56,150,400,157)]);tooth(s,58,398,134,12,15,8,1.)
    for x in(92,122,218,248,300,330,370): windows_(s,x,206,6,22,G if x in(122,218,330) else None)
    rim(s,[box(60,226,400,231)])
    for x in(74,268,392): s.stone([[(x-9,360),(x-7,176),(x+7,166),(x+9,360)]],b=1.05,edge=1.5,tint=H)
    # 門の塔（2本）と、まん中の張り出し
    s.stone([box(118,150,222,360)],b=.98,edge=1.4,tint=H);rim(s,[box(114,176,226,183)]);tooth(s,115,226,152,11,14,7.4)
    windows_(s,150,220,5,17,G);windows_(s,190,220,5,17,G)
    for x0,x1 in((84,122),(218,256)):
        s.stone([box(x0,118,x1,360)],b=1.05,round_=1.,x0=x0,x1=x1,tint=H);s.stone([box(x0-4,104,x1+4,122)],b=1.22,round_=1.,x0=x0-4,x1=x1+4,tint=H);tooth(s,x0-4,x1+4,104,8,12,4.6);s.stone([box(x0-3,344,x1+3,360)],b=1.25,round_=1.,x0=x0-3,x1=x1+3)
        for y in(166,226,290): windows_(s,(x0+x1)/2-3,y,3.2,17,G if y==226 else None)
    for x in(103,237): s.flat([[(x-10,184),(x+8,184),(x+8,266),(x-1,252),(x-10,266)]],(112,30,32),.6);s.lines([[(x-1,196),(x-1,232)],[(x-8,206),(x+6,206)]],(186,156,92),2)
    s.stone([box(60,340,400,360)],cut=[box(118,330,222,360)],b=1.2,edge=1.5)
    s.ivy(66,140,120,8);s.ivy(270,232,80,8);s.ivy(320,156,70,7);s.ivy(230,122,50,5);s.ivy(140,184,26,5);rubble(s,262,330,358,12,8);s.grass(359,56,116,7);s.grass(359,224,400,8);s.save('castle_front')
def far():               # 遠くに見えるお城（近づくほど大きくなる。scripts/world/castle_view.gd）。岩山の上に、塔がいくつも立つ
    s=Wall(400,300,71);r=s.r;H=(1.12,.92,1.02);G=(255,206,130);q=.3
    def tw(x0,x1,y,rf,b,base=250,win=(),mer=0):
        s.stone([box(x0,y,x1,base)],b=b,round_=.9,x0=x0,x1=x1,tint=H,size=q,sh=.4,moss=0)
        if mer: s.stone([box(x0-2,y-2,x1+2,y+4)],b=b*1.15,round_=.9,x0=x0-2,x1=x1+2,tint=H,size=q,moss=0);tooth(s,x0-2,x1+2,y-2,3.4,5,2.6,b*1.1,size=q,tint=H,moss=0)
        else: s.flat([[(x0-3,y+1),((x0+x1)/2,y-rf),(x1+3,y+1)]],(74*b*1.2,58*b*1.2,84*b*1.2),.4,var=.1);s.lines([[((x0+x1)/2,y-rf-7),((x0+x1)/2,y-rf+2)]],(70,56,70),.9,0)
        for yy in win: c=(x0+x1)/2;s.dark([hole(c-1,yy,1.5,5)],glow=G)
    tw(188,208,64,46,.66,win=(84,112));tw(236,250,100,34,.62,win=(116,));tw(142,156,104,34,.62,win=(122,))
    s.haze((206,164,158),.32,.32);s.C*=(s.A>.4)[...,None]
    s.stone([box(150,136,262,250)],b=.74,tint=H,size=q,moss=0);tooth(s,150,262,137,5,6,3.6,.8,size=q,tint=H,moss=0)
    for x in(162,176,220,232,246): s.dark([hole(x,164,2,8)],glow=G if x in(176,232) else None)
    tw(168,186,108,38,.82,win=(130,158));tw(206,232,92,0,.86,win=(118,150),mer=1);tw(258,276,126,34,.8,win=(146,));tw(120,136,140,30,.78,win=(160,))
    s.stone([box(96,180,304,262)],b=.8,tint=H,size=q,moss=.2);tooth(s,96,304,181,5,6,3.6,.86,size=q,tint=H,moss=0)
    for x0,x1,y in((92,110,166),(184,198,164),(214,228,164),(290,308,166)): tw(x0,x1,y,0,.92,264,(188,),1)
    s.dark([hole(206,236,6,14)],glow=(200,130,70))
    # 岩山
    def rock(y0,b,j):
        x=0;P=[(0,300)];h=lambda x:y0+34*abs((x-200)/200)**1.6*1.6+34*max(0,abs(x-200)-108)/92
        while x<=400: P.append((x,h(x)+r.uniform(-j,j)));x+=r.uniform(5,13)
        P+=[(400,300)];m=s.mask([P]);H_,W_=m.shape;n=noise(H_,W_,80+j,26);n2=noise(H_//3+1,W_,90+j,8).repeat(3,0)[:H_];d=blur(m,4);L=1+n*.16+n2*.10+(np.roll(d,-4,0)-np.roll(d,4,0))*1.1+(np.roll(n,-3,1)-np.roll(n,3,1))*.5
        s.lay(m,np.array((112,90,104),'f')*b*np.clip(L,.3,1.8)[...,None],.3)
    rock(236,.82,5);rock(256,1.,4)
    s.lines([[(206,238),(216,246),(196,254),(224,264),(186,276),(236,292)]],(196,160,142),2.2,.3)     # つづら折りの道
    Y=np.mgrid[0:600,0:800][0]/2;t=np.clip((Y-236)/60,0,1)[...,None]*.85+.16;s.C=s.C*(1-t)+np.array((226,180,156),'f')*t      # ふもとの もや
    s.C=np.clip(s.C*1.12+np.array((14,8,12),'f')*(s.A>.4)[...,None],0,255);a=np.clip(s.A,0,1)*np.clip((300-Y)/34,0,1)
    hd.save(Image.fromarray(np.dstack([np.clip(np.round(s.C/4)*4,0,255),a*255]).astype('uint8')),'props/castle_far',Z)
ALL=['far','ruins','stone_bridge','gatehouse','front']
if __name__=='__main__':
    for n in sys.argv[1:] or ALL: globals()[n]()
