"""魔法のアイコン7つと、サブ武器のアイコン10個。【装備・錬成担当のファイル】
使い方：python3 tools/art/spell_icons.py  →  assets/icons/spell_<魔法>.png（画面で24）と spell_<魔法>_18.png・_28.png（画面で使う大きさごと。どれも2倍の細かさ＝48・36・56ドット。縮めて出すと ドットがつぶれるため）
　　　　python3 tools/art/spell_icons.py /tmp/x.png  →  見本だけ
384×384 で 光・炎・氷を計算して描き、最後に小さくする。足す時は ICONS か SUBS に1つ関数を足す（サブ武器の絵は sub_<名前>.png）。関数は (色[0〜1], こさ[0〜1]) を返す。"""
import os,sys;sys.dont_write_bytecode=True
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from loot_art import fine,etch,studs,stitch,nick,mixc,I,dk,math,WHITE,BLK,STEEL,STEELD,GOLD,GOLDD,GOLDL,LEA,LEAD,CORD,WOOD
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
N=384;K=N/24;sn,cs=np.sin,np.cos
Y,X=np.mgrid[0:N,0:N].astype('f')/K+.5/K
def noise(c,seed):
    r=np.random.RandomState(seed).rand(int(24/c)+5,int(24/c)+5)*255
    m=np.asarray(Image.fromarray(r.astype('uint8')).resize((int(r.shape[1]*c*K),)*2,Image.BICUBIC),'f')/255
    return m[:N,:N]
def fbm(c,seed,o=4): return sum(noise(max(c/2**i,.25),seed+i)/2**i for i in range(o))/sum(1/2**i for i in range(o))
def warp(f,dx,dy): return f[np.clip((Y+dy)*K,0,N-1).astype(int),np.clip((X+dx)*K,0,N-1).astype(int)]
def ramp(t,*cs_):      # 0〜1 を 色のならびに
    t=np.clip(t,0,1)*(len(cs_)-1);c=np.array(cs_,'f')/255;i=np.minimum(t.astype(int),len(cs_)-2);f=(t-i)[...,None];return c[i]*(1-f)+c[i+1]*f
def mask(draw,blur=0):
    im=Image.new('L',(N,N));draw(ImageDraw.Draw(im));im=im.filter(ImageFilter.GaussianBlur(blur*K)) if blur else im;return np.asarray(im,'f')/255
def poly(*p,blur=0): return mask(lambda d:d.polygon([(x*K,y*K) for x,y in p],fill=255),blur)
def line(p,w,blur=0):
    def go(d):
        for i in range(len(p)-1):
            for t in np.linspace(0,1,60):
                x,y=[(a+(b-a)*t)*K for a,b in zip(p[i],p[i+1])];u=(i+t)/(len(p)-1);r=(w(u) if callable(w) else w)*K/2;d.ellipse((x-r,y-r,x+r,y+r),fill=255)
    return mask(go,blur)
def soft(m,b): return np.asarray(Image.fromarray((np.clip(m,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(b*K)),'f')/255
def dot(x,y,r): return np.exp(-((X-x)**2+(Y-y)**2)/(r*r))
class L:        # 重ねる紙
    def __init__(s): s.c=np.zeros((N,N,3),'f');s.a=np.zeros((N,N),'f')
    def over(s,c,m): m=np.clip(m,0,1);k=m[...,None];a=m+s.a*(1-m);s.c=(np.asarray(c,'f')*k+s.c*(s.a*(1-m))[...,None])/np.maximum(a,1e-4)[...,None];s.a=a;return s
    def add(s,c,m):  # 光を足す
        k=np.clip(m,0,2);a=np.maximum(s.a,np.clip(k,0,1));p=s.c*s.a[...,None]+np.asarray(c,'f')*k[...,None];s.c=p/np.maximum(a,1e-4)[...,None];s.a=a;return s
C=lambda *c:np.array(c,'f')/255

def fire_ball():       # 右上へ尾をひく火の玉
    ax,ay=.70,-.714;u=(X-8.6)*ax+(Y-15.4)*ay;v=(X-8.6)*-ay+(Y-15.4)*ax
    n1=fbm(4,3)-.5;n2=fbm(2.2,11)-.5;v2=v+n1*(1.2+np.clip(u,0,20)*.75)+n2*np.clip(u,0,20)*.3;w=np.where(u>0,6.6*np.clip(1-u/19,0,1)**.75,6.6)
    d=np.where(u>0,np.abs(v2)/np.maximum(w,.05),np.hypot(u+n2*.8,v2)/6.6);t=np.clip(1.15-d,0,1)*np.where(u>0,np.clip(1.08-u/20,0,1),1)
    lick=np.clip(.5+1.9*(fbm(3,23)-.5)+.4,0,1);t=t*np.where(u>0,.45+.55*lick,1);core=dot(8.4,15.6,3.4);t=np.clip(t*.92+core*.5,0,1)
    p=L().over(C(60,10,6),soft(t>.1,.7)*.75).over(ramp(t**.9,(70,8,8),(176,30,10),(240,92,14),(255,176,40),(255,236,150),(255,255,236)),np.clip((t-.1)*7,0,1))
    crust=np.clip((fbm(2.4,41)-.52)*7,0,1)*np.clip(1-np.hypot(X-8.6,Y-15.4)/6,0,1);p.over(C(120,22,8),crust*.6*(1-core))
    for x,y,r in ((20.4,9,.55),(15,2.6,.5),(21.8,4.6,.4),(17.6,13.6,.45),(5,7.6,.4)): p.add(C(255,170,60),dot(x,y,r)*1.4)
    return p
def ice_spear():       # 面のある氷のやり。先は右上
    ax=np.array((.7071,-.7071));no=np.array((.7071,.7071));o=np.array((11.6,12.4));q=lambda a,b:tuple(o+ax*a+no*b)
    p=L().over(C(12,40,84),poly(q(15.4,0),q(6,-4.8),q(-5,-3.2),q(-14.6,0),q(-5,3.4),q(6,4.8),blur=.8)*.8)
    for pts,c in ((((-8,-1),(-2,-6.4),(-1,-2)),(70,140,206)),(((-9,1),(-4,6.8),(-1.6,2)),(38,96,172))): p.over(C(*c),poly(*[q(*z) for z in pts])).over(C(200,240,255),line([q(*pts[0]),q(*pts[1])],.45)*.8)
    F=((((15,0),(5.6,-4.2),(4,-.8)),(206,242,255)),(((5.6,-4.2),(4,-.8),(-14,0),(-5,-2.8)),(120,196,240)),(((15,0),(4,-.8),(5.4,4.2)),(74,152,220)),(((4,-.8),(5.4,4.2),(-5,3),(-14,0)),(34,88,170)))
    tex=fbm(1.6,7)
    for pts,c in F: p.over(C(*c)*(.82+.36*tex)[...,None],poly(*[q(*z) for z in pts]))
    p.over(C(232,252,255),line([q(15,0),q(4,-.8),q(-14,0)],lambda u:.7*(1-u*.7))*.9).over(C(236,252,255),line([q(14.6,-.2),q(5.6,-4.1),q(-4,-2.8)],lambda u:.55*(1-u*.8))*.9)
    p.add(C(150,220,255),line([q(9,1),q(1,1.4),q(-6,.8)],.7,.5)*.5).add(C(180,236,255),(dot(*q(10.4,-1),2.6)*.5))
    return star(p,*q(12,-1.2),2.4,C(255,255,255))
def star(p,x,y,r,c,k=1.):
    m=np.exp(-np.abs(X-x)/(r*.5)-np.abs(Y-y)/(r*.09))+np.exp(-np.abs(Y-y)/(r*.5)-np.abs(X-x)/(r*.09));return p.add(c,m*k)
def thunder():         # 黒い雲から落ちる いなずま
    B=[(14.6,4.6),(9.4,11.6),(13.4,11.2),(6.6,22.6)]
    p=L();cl=np.zeros((N,N),'f')
    for x,y,r in ((6.4,6.6,3.6),(11,4.8,4.4),(16.4,5.4,4),(20,7.6,2.6),(3.8,8.2,2)): cl=np.maximum(cl,1-np.hypot(X-x+(fbm(2,5)-.5)*2.4,(Y-y)*1.25+(fbm(2,9)-.5)*2.4)/r)
    lit=np.clip(.32+cl*.5+(5.4-Y)*.085+(fbm(1.8,31)-.5)*.7,0,1);p.over(ramp(lit,(22,20,40),(56,56,92),(112,116,160),(196,202,230)),np.clip(cl*7,0,1))
    g=line(B,1.6,1.7);p.over(C(30,40,120),np.clip(g*1.3,0,1)*.55).add(C(90,120,255),g*.95)
    for b in ([(9.4,11.6),(5.4,13.4),(4.2,16.6)],[(12.4,12.6),(16,15),(15.4,18),(18.4,20.4)]): p.add(C(120,150,255),line(b,lambda u:1-u*.6,.5)*.8).over(C(226,234,255),line(b,lambda u:.7*(1-u*.7)))
    p.over(C(255,206,70),poly((16.4,3.6),(7.4,12.8),(11.6,12.4),(5.6,23.6),(17.4,10),(12.8,10.2),(17.6,4.2),blur=.14)).over(C(255,252,226),poly((15.6,4.6),(9,12),(12.6,11.6),(7.2,21),(15.4,10.6),(11.4,11),blur=.18))
    return p.add(C(255,226,140),dot(6.2,21.4,1.7)*.8).add(C(190,200,255),dot(14.6,5.4,3)*.5)
def light_blade():     # 光をまとった剣
    ax=np.array((.7071,-.7071));no=np.array((.7071,.7071));o=np.array((12,12));q=lambda a,b:tuple(o+ax*a+no*b)
    hal=line([q(-4,0),q(15,0)],lambda u:5.2-3.6*u,1.5);p=L().over(C(90,48,6),np.clip(hal*1.1,0,1)*.6).add(C(255,176,50),hal*.75)
    u=(X-12)*.7071-(Y-12)*.7071;v=(X-12)*.7071+(Y-12)*.7071
    aura=np.clip(1-np.abs(v+(fbm(3,13)-.5)*4)/(4.2-u*.16),0,1)*(u>-4)*np.clip((15-u)/5,0,1);p.add(C(255,206,90),aura*.55)
    p.over(C(255,250,226),poly(q(15.6,0),q(12,-1.7),q(-4.6,-1.7),q(-4.6,0))).over(C(255,214,116),poly(q(15.6,0),q(12,1.7),q(-4.6,1.7),q(-4.6,0))).over(C(255,255,255),line([q(14,0),q(-4,0)],.55))
    p.over(C(74,40,14),line([q(-4.8,-5.4),q(-5.2,0),q(-4.8,5.4)],2.5)).over(C(232,176,66),line([q(-4.8,-5.2),q(-5.2,0),q(-4.8,5.2)],1.7)).over(C(255,240,176),line([q(-4.6,-5),q(-4.8,0)],.5))
    p.over(C(74,40,14),line([q(-6,0),q(-13.6,0)],2.5)).over(C(126,66,38),line([q(-6,0),q(-12.6,0)],1.6)).over(C(232,176,66),mask(lambda d:d.ellipse([z*K for z in (q(-13.2,0)[0]-1.4,q(-13.2,0)[1]-1.4,q(-13.2,0)[0]+1.4,q(-13.2,0)[1]+1.4)],fill=255)))
    p.add(C(255,240,190),dot(*q(-4.8,0),1.3)*.9)
    return star(p,*q(11.4,0),5.4,C(255,248,214),1.2)
def flame_sword():     # 大きな炎をまとった剣。炎は刃から左上へ のぼる
    ax=np.array((.7071,-.7071));no=np.array((.7071,.7071));o=np.array((11.4,13.2));q=lambda a,b:tuple(o+ax*a+no*b);u=(X-11.4)*.7071-(Y-13.2)*.7071;v=(X-11.4)*.7071+(Y-13.2)*.7071
    n1=fbm(5,61)-.5;n2=fbm(2.2,67)-.5;k=np.clip((u+5)/18,0,1);top=(2.6+8.6*np.clip(np.sin(np.pi*np.clip(k,0,1)**.75),0,1)**.8)*(1+1.5*n1+.9*n2);up=-(v+n1*2);d=np.where(up>0,up/np.maximum(top,.3),-up/3.4)
    t=np.clip(1.12-d,0,1)*np.clip((u+5.6)/2,0,1)*np.clip((15.4-u+n2*3)/3,0,1);t=np.clip(t-np.clip(up/9,0,1)*np.clip(.62-fbm(2.6,71),0,1)*1.3,0,1)
    p=L().over(C(60,10,6),soft(t>.08,.8)*.8).over(ramp(t**1.05,(60,6,8),(160,24,10),(236,84,14),(255,160,36),(255,226,120),(255,252,226)),np.clip((t-.07)*7,0,1))
    p.add(C(255,150,40),np.exp(-(v/2.6)**2)*np.clip((u+5)/3,0,1)*np.clip((15-u)/4,0,1)*.6)
    p.over(C(255,252,232),poly(q(14.8,0),q(11.4,-1.7),q(-4.4,-1.7),q(-4.4,0))).over(C(255,190,84),poly(q(14.8,0),q(11.4,1.7),q(-4.4,1.7),q(-4.4,0))).over(C(255,255,255),line([q(13.4,0),q(-4,0)],.5)).over(C(206,70,18),line([q(13.6,.9),q(-4,1.6)],.5)*.8)
    p.over(C(40,18,12),line([q(-4.6,-5),q(-5,0),q(-4.6,5)],2.6)).over(C(176,96,40),line([q(-4.6,-4.8),q(-5,0),q(-4.6,4.8)],1.7)).over(C(255,214,120),line([q(-4.4,-4.6),q(-4.6,0)],.5))
    p.over(C(40,18,12),line([q(-6,0),q(-12.6,0)],2.5)).over(C(98,44,32),line([q(-6,0),q(-11.8,0)],1.6)).over(C(200,120,48),mask(lambda d:d.ellipse([z*K for z in (q(-12.4,0)[0]-1.4,q(-12.4,0)[1]-1.4,q(-12.4,0)[0]+1.4,q(-12.4,0)[1]+1.4)],fill=255)))
    for x,y,r in ((3.6,4.4,.5),(8.4,1.8,.45),(13.6,1.4,.4),(1.8,9.6,.4)): p.add(C(255,176,64),dot(x,y,r)*1.4)
    return star(p,*q(9,-.4),4,C(255,236,180),.9)
def heal():            # 光の輪から立ちのぼる、いやしの光
    p=L();col=np.exp(-((X-12)/(5.6-(19-Y)*.05))**4)*np.clip((Y-1)/12,0,1)*(Y<19.4);ray=.55+.9*(noise(1.2,3)[8:9,:]*np.ones((N,1),'f'));p.over(C(8,60,40),col*.55).add(C(70,220,130),col*ray*.42)
    e=np.hypot((X-12)/9.6,(Y-18.8)/3.7);ring=np.exp(-((e-1)/.11)**2);p.over(C(20,120,74),np.clip(1.25-e,0,1)*.8).add(C(60,210,120),np.exp(-((e-1)/.24)**2)*.7).over(ramp(ring,(40,170,100),(150,255,180),(240,255,226)),ring);r2=np.exp(-((e-.6)/.07)**2);p.add(C(120,250,160),r2*.6)
    cr=lambda g,b=0:mask(lambda d:[d.polygon([(x*K,y*K) for x,y in pts],fill=255) for pts in (((9.3-g,1.4-g),(14.7+g,1.4-g),(13.8+g,8),(14.7+g,14.6+g),(9.3-g,14.6+g),(10.2-g,8)),((5.4-g,5.3-g),(12,6.2-g),(18.6+g,5.3-g),(18.6+g,10.7+g),(12,9.8+g),(5.4-g,10.7+g)))],b)
    p.over(C(6,60,38),cr(.8,.3)*.9).add(C(90,240,150),cr(.8,1.2)*.6).over(ramp(np.clip((15-Y)/13+(12-X)*.045+(fbm(2,8)-.5)*.3,0,1),(30,160,92),(92,226,136),(214,255,196),(255,255,240)),cr(0)).over(C(255,255,250),soft(cr(-.9),.4)*.85)
    return p
def barrier():         # ガラスのような守りの玉
    r=np.hypot(X-12,Y-12)/10.6;z=np.sqrt(np.clip(1-r*r,0,1));inn=np.clip((1-r)*30,0,1);p=L().add(C(60,140,255),np.exp(-((r-1)/.10)**2)*.7)
    p.over(ramp(np.clip(r**2.4,0,1),(16,40,104),(24,72,170),(60,144,240),(190,236,255)),inn*(.62+.38*np.clip(r**3,0,1)))
    hx=(X-12)/(.42+.58*z);hy=(Y-12)/(.42+.58*z);s=4.7;best=np.full((N,N),9.,'f');b2=best.copy()     # 六角形のもよう。はしほど つまって見える
    for i in range(-7,8):
        for j in range(-7,8):
            d=np.hypot(hx-s*(i+j*.5)*1.732/1.5,hy-s*j);m=d<best;b2=np.where(m,best,np.minimum(b2,d));best=np.where(m,d,best)
    e=np.exp(-((b2-best)/.42)**2)*inn;p.add(C(110,200,255),e*(.35+.55*np.clip(1-(X+Y-8)/26,0,1)));cell=noise(3.4,19);p.add(C(90,170,255),inn*np.clip(cell-.62,0,1)*1.1)
    p.over(C(226,248,255),np.exp(-((r-.96)/.05)**2)*np.clip(.35+(12-Y)*.05+(12-X)*.04,0.1,1))
    p.add(C(255,255,255),np.exp(-((X-7.6+(Y-7)*.75)/2.4)**2-((Y-7-(X-7.6)*.55)/1.15)**2)*.95).add(C(130,210,255),np.exp(-((np.hypot(X-12,Y-12)-8.6)/.6)**2)*np.clip((X+Y-29)/7,0,1)*1.1)
    return star(p,17.8,5,3,C(235,250,255),.9)
def wind_blade():      # うずをまく 風の刃
    p=L();dx,dy=X-12,Y-12;R=np.hypot(dx,dy);A=np.arctan2(dy,dx);tot=np.zeros((N,N),'f')
    vort=np.clip(1-R/11,0,1);p.over(C(14,70,70),np.clip(1.25-R/10.6,0,1)*.8)
    st=.5+.5*sn(A*3-R*1.15+fbm(3,5)*2.4);p.add(C(120,235,200),st**3*vort*.95)
    for k,(rad,a0,w) in enumerate(((10.2,-.5,3.7),(10.2,-.5+2.094,3.7),(10.2,-.5+4.189,3.7))):
        a=(A-a0+np.pi)%(2*np.pi)-np.pi;t=np.clip((a+1.15)/2.1,0,1);on=(a>-1.15)&(a<.95);ro=rad+.8-(1-t)*2.6;wd=w*np.maximum(sn(np.pi*np.clip(t,0,1)**1.5),0)**.8+.02;d=(ro-R)/np.maximum(wd,.05)
        m=np.where(on,np.clip(d*10,0,1)*np.clip((1-d)*3,0,1),0);p.over(C(4,40,44),soft(m,.5)*.7).over(ramp(np.clip(1-d*1.05,0,1),(48,168,146),(130,236,196),(222,255,236),(255,255,255)),soft(m,.1))
    p.add(C(190,255,225),dot(12,12,2)*.9)
    return p
ICONS=dict(light_blade=light_blade,fire_ball=fire_ball,flame_sword=flame_sword,ice_spear=ice_spear,thunder=thunder,heal=heal,barrier=barrier,wind_blade=wind_blade)
# ================================================================ サブ武器10種
# 物の形は loot_art.py の道具（管と面に光をつける）で描き、火や光は上の L で足す
def thing(draw,more=None):       # 物の絵を L にする
    A=I();draw(A);more(A) if more else None;f=lambda x:np.asarray(Image.fromarray(x.astype('f')).resize((N,N),Image.BICUBIC),'f')
    p=L();p.a=np.clip(f(A.a),0,1);p.c=np.clip(np.stack([f(A.rgb[...,i]) for i in range(3)],-1)/255*1.12,0,1)
    b=L().over(C(10,8,14),soft(p.a>.3,.55)*.75);return b.over(p.c,p.a)
STR=(226,220,200);DW=(74,46,30)
def bow(A):
    A.t(STR,(17.8,2.6,.32),(5.6,20,.32),rad=.4,drop=0)
    A.t(WOOD,(17.6,2,.6),(20.6,7,1.3),(18.6,13.4,1.7),(13,18.6,1.5),(5,20.6,.6),rad=1.4,blot=.4,blotc=DW,lines=.15,ang=120);A.t(LEA,(20,9.4,1.7),(19,12.8,1.8),(17.2,15,1.7),rad=1.3,lines=.2,ang=30)
    for q in ((20.2,5.4),(9.4,20)): A.t(GOLD,(*q,1.2),rad=.8)
    A.t((196,168,120),(3.4,3.8,.5),(17.6,17.4,.5),rad=.5);A.g(STEEL,(22.6,22.4),(16.6,19.6),(17.9,17.9),(19.6,16.4),rad=.7,drop=.4)
    for i in range(3): x=3+i*1.3;A.g((170,44,40),(x,x+.4),(x-1.6,x+2.4),(x-.4,x+3),(x+1.2,x+1.4),rad=.4,drop=.1);A.g((206,70,56),(x+.4,x),(x+2.6,x-1.4),(x+3,x-.2),(x+1.4,x+1.2),rad=.4,drop=.1)
    A.hl((19.2,4.4,.25),(20.4,8,.3),k=.7)
def knife(A):
    for dx,dy,k in ((-3.4,-2.6,.95),(2.6,3,1.2)):
        q=lambda x,y:(x+dx,y+dy);A.g(dk(STEEL,1.15*k),q(20.8,2.6),q(18.8,8.8),q(11,15.6),q(8.8,13.2),rad=.9,drop=.5);A.g(dk(STEELD,1.2*k),q(20.8,2.6),q(18.8,8.8),q(11,15.6),q(9.9,14.4),rad=.6,drop=0)
        A.hl((*q(19.8,3.6),.25),(*q(9.6,13),.35),k=.95);A.t(dk(LEA,k),(*q(9.4,14.8),1.35),(*q(5.6,18.6),1.2),rad=.9,lines=.3,ang=45);A.t(dk(GOLD,k),(*q(8.6,13),.6),(*q(11.2,15.8),.6),rad=.5);A.t(dk(STEEL,k),(*q(4.4,19.8),1.4),rad=.8);A.glow(BLK,(*q(4.4,19.8),.5),k=1,blur=.1)
def bomb(A):
    A.t((48,50,60),(10.8,14.4,7.6),rad=7.4,blot=.3,blotc=(26,26,34),grit=.12);A.hl((7,10.4,1.1),(9.4,8.6,.8),k=.75,blur=.5);A.glow((90,110,160),(14.6,19.4,1),(17,16.2,.7),k=.5,blur=.7)
    A.t((92,94,106),(15,8.4,1.9),(16.4,6.8,1.9),rad=1);A.t(CORD,(16.4,6.6,.7),(17.6,3.8,.6),(20.2,4,.5),rad=.6,lines=.3,ang=20)
def torch(A):
    A.t(WOOD,(5,21.6,1.2),(12.4,12.4,1.7),rad=1.3,blot=.5,blotc=DW,lines=.3,ang=130)
    for t in (.62,.8,.98): x,y=5+7.4*t,21.6-9.2*t;A.t((190,168,128),(x-1.7,y-1.1,.55),(x+1.7,y+1.3,.55),rad=.5)
    A.t((60,34,24),(12.2,12.6,2.6),(13.6,10.8,2.8),rad=1.6,blot=.5,blotc=(24,14,12))
def whip(A):
    c=(140,80,46)
    A.t(dk(c,.8),*[(13.4+(7.2-i*.13)*math.cos(i*.42-.4),9.6+(6.2-i*.12)*math.sin(i*.42-.4),1.15-i*.008) for i in range(28)],rad=1,lines=.35,ang=50,drop=.8)
    A.t(c,(16.6,11,.9),(20.6,14.6,.8),(20,19,.65),(15.6,20.6,.5),(12.4,18.6,.3),rad=.8,lines=.35,ang=40);A.t(LEAD,(9.4,13.6,1.4),(3.4,21,1.5),rad=1.1,lines=.4,ang=130)
    for q in ((9.4,13.6),(3.2,21.2)): A.t(GOLD,(*q,1.7),rad=1,blot=.3,blotc=GOLDD)
    A.hl((9,5.6,.25),(13,3.8,.3),(17,5,.25),k=.6)
def boomerang(A):
    c=(168,104,56);A.g(c,(2.4,17.4),(4,9),(8,3.6),(13,2.4),(19,4.4),(22,9.4),(19.6,10.6),(16,8.6),(12,8.8),(9,11.6),(6.4,18.6),(4,19.6),rad=2,blot=.35,blotc=DW,lines=.25,ang=100)
    for p in (((2.6,16),(3.1,13.4),(8,14.4),(7,17)),((18.6,4.2),(20.4,6.2),(18.4,9.9),(16.4,8.8))): A.g((150,40,36),*p,rad=.6,drop=.2);A.hl((*p[0],.2),(*p[1],.2),c=GOLDL,k=.8)
    A.g(STEEL,(2.4,17.4),(2.8,15.6),(6.8,17.2),(6.4,18.6),(4,19.8),rad=.8,drop=.3);A.g(STEEL,(20,5.8),(22.4,9.4),(19.6,10.8),(18,9.8),rad=.8,drop=.3);A.hl((5.4,8.6,.35),(9,4.6,.4),(13,3.4,.35),k=.7);A.t(GOLD,(9.4,8,1.3),rad=.9);A.glow((180,30,40),(9.4,8,.6),k=1,blur=.15)
def hookshot(A):
    A.t((92,96,112),(3.4,20.6,1.7),(9.6,14.4,1.9),rad=1.3,lines=.1,ang=135);A.t(LEAD,(5.4,18.6,1.9),(7.2,16.8,1.9),rad=1.2,lines=.35,ang=45);A.t(GOLD,(9.8,14.2,2.3),rad=1.3,blot=.3,blotc=GOLDD)
    for i in range(3): x=11.4+i*1.5;A.t((150,156,172),(x-.5,25-x-1.4+.5,.55),(x+.6,25-x-1.4-.6,.55),rad=.5)
    A.t(STEEL,(15,8.8,1.5),rad=1)
    for p in (((15,8.6,1.1),(18,4.4,1),(22,2.6,.3)),((14.4,8.2,1),(12.2,4.4,.9),(15.4,1.6,.25)),((15.6,9.2,1),(19.6,11.4,.9),(22.4,8.2,.25))): A.t(STEEL,*p,rad=.9,blot=.3,blotc=STEELD)
    A.hl((15.6,7.4,.25),(18.4,4,.2),k=.95);A.hl((4,19.4,.3),(8.6,14.4,.3),k=.5)
def hammer(A):
    A.t(dk(WOOD,1.2),(3,22,1.4),(13.4,11.2,1.5),rad=1.2,blot=.4,blotc=DW,lines=.25,ang=130);A.t(LEAD,(3.4,21.6,1.8),(6.4,18.4,1.8),rad=1,lines=.4,ang=40)
    A.g((136,144,164),(4.8,8.2),(11.4,1.4),(23,12),(16.6,18.8),rad=2.1,blot=.4,blotc=(76,74,90),grit=.2);A.g((182,192,212),(4.8,8.2),(11.4,1.4),(13.8,3.6),(7.2,10.4),rad=.9,drop=.2);A.g((92,98,120),(20.6,9.8),(23,12),(16.6,18.8),(14.2,16.6),rad=.9,drop=.2)
    A.t(GOLD,(9,11.8,.6),(15.4,5.2,.6),rad=.6);A.t(GOLD,(12.6,15,.6),(19,8.4,.6),rad=.6);A.hl((5.6,8,.3),(11.4,2,.35),k=.95);A.hl((14,4.2,.3),(20.4,10,.25),k=.6);A.t((206,60,46),(14,10,1.6),rad=1.1);A.hl((13.6,9.4,.4),k=.95)
def gun(A):
    A.g(WOOD,(3,20.4),(5.4,12.6),(10,9.6),(14.6,9.6),(14,13),(9.6,14),(7.4,21.4),rad=1.6,blot=.4,blotc=DW,lines=.25,ang=110);A.t((104,110,126),(8.4,9.4,1.6),(22,5,1.4),rad=1.2,blot=.2,blotc=(50,52,66));A.t(GOLD,(20.8,5.4,1.9),(22.2,5,1.9),rad=1,blot=.3,blotc=GOLDD);A.glow(BLK,(23,4.8,.8),k=1,blur=.15)
    A.t(GOLD,(11.6,8.6,2),(13,8.2,2),rad=.8,blot=.3,blotc=GOLDD);A.t((84,88,102),(8.6,8,1.2),(7.2,5.2,.9),(8.8,4,.6),rad=.8);A.t(GOLD,(11,13.4,.45),(12.4,16.4,.5),(15,15.8,.45),(14.6,12.4,.4),rad=.5);A.t((90,94,108),(12.8,12.8,.4),(12.4,15,.35),rad=.4)
    A.hl((9.6,8.2,.3),(20,4.6,.25),k=.85);A.t(GOLD,(5.2,19.6,1.6),(6,17.4,1),rad=.8)
def mirror(A):
    A.t(GOLD,(12,12,10.6),rad=2,blot=.35,blotc=GOLDD);A.t((96,58,28),(12,12,8.6),rad=.6,drop=.3);A.t((96,150,196),(12,12,7.9),rad=1,grit=0)
    A.g((190,226,246),(5.6,15.6),(15.6,5.2),(18.4,7.4),(8,18.4),rad=.4,drop=0,grit=0);A.glow((230,246,255),(7.4,8.4,1.4),(9.8,6.4,1),k=.8,blur=.5);A.glow((40,80,130),(15,18,1.2),(18.4,14.6,1),k=.6,blur=.7)
    for a in range(4): t=a*math.pi/2;x,y=12+9.6*math.sin(t),12-9.6*math.cos(t);A.t((186,40,52),(x,y,1.35),rad=1);A.hl((x-.3,y-.4,.3),k=.9)
    A.hl(*[(12+9.9*math.sin(a),12-9.9*math.cos(a),.3) for a in np.linspace(-1.3,-.3,8)],c=GOLDL,k=.9)
def flame_(p,x0,y0,h,w):
    v=(X-x0)+(fbm(3,3)-.5)*np.clip(y0-Y,0,20)*.75;u=(y0-Y)/h;d=np.abs(v)/(w*np.where(u>0,np.clip(1-u,0,1)**.8*(1+.5*np.clip(u,0,.4)),1));d=np.where(u>0,d,np.hypot(v/w,(Y-y0)/(w*.8)));t=np.clip(1.2-d,0,1)*np.clip(1.15-u*.8,0,1)
    p.add(C(255,110,20),soft(t>.15,1.5)*.45);return p.over(ramp(t**.85,(90,10,8),(210,44,10),(250,120,20),(255,204,80),(255,248,200)),np.clip((t-.12)*7,0,1))
def sub(name):
    p=thing(globals()[name],DETAIL.get(name))
    if name=='torch': flame_(p,13.6,10.6,10.6,4.4)
    if name=='bomb': p.add(C(255,150,40),dot(20.6,4,2.4)*.9);star(p,20.6,4,5,C(255,240,180),1.2)
    if name=='mirror': star(p,16.6,6.4,4.6,C(255,255,255))
    if name=='knife': star(p,22.2,6.8,3.4,C(240,248,255),.7)
    return p
def _wrap(A,a,b,w,n,c):      # 持ち手に まいた糸
    d=(b[0]-a[0],b[1]-a[1]);l=math.hypot(*d);u=(-d[1]/l*w,d[0]/l*w)
    for i in range(n): x,y=a[0]+d[0]*i/n,a[1]+d[1]*i/n;fine(A,c,(x-u[0],y-u[1]),(x+u[0]+d[0]*.04,y+u[1]+d[1]*.04),r=.14,k=.75)
def d_bow(A): _wrap(A,(20,9.4),(17.4,15),1.5,7,DW);nick(A,2,9,17,3,20.6,9,DW,1.6,1.2,.6);nick(A,3,9,6,17,17,21,DW,1.6,.3,.6);etch(A,STEEL,(22.2,21.9),(18.4,18.2),k=.6)
def d_boom(A): nick(A,2,16,4,5,21,19,DW,2,None,.45)
def d_whip(A): _wrap(A,(9.2,14),(4,20.6),1.3,8,(196,140,90))
def d_gun(A): nick(A,4,12,4,11,13,20,DW,2,1.9,.55);etch(A,(104,110,126),(10,9.3),(20.4,5.8),k=.7);etch(A,(104,110,126),(14.6,6.4),(15.2,8.6),k=.6);etch(A,(104,110,126),(18,5.2),(18.6,7.4),k=.6);studs(A,GOLD,(9.6,12.4),(7,16),r=.4)
def d_hook(A): nick(A,5,10,3,3,21,20,(40,34,40),1.6,None,.5)
def d_bomb(A): etch(A,(62,64,76),*[(10.8+7*math.sin(a),14.6+2.2*math.cos(a)) for a in np.linspace(-1.4,1.4,14)],k=.6);studs(A,(120,122,136),(5.4,16),(8.8,17),(12.8,17),(16.2,16),r=.32);nick(A,6,9,6,10,16,20,(20,20,28),1.6,None,.5)
def d_knife(A):
    for dx,dy in ((-3.4,-2.6),(2.6,3)): _wrap(A,(9.2+dx,15+dy),(6+dx,18.2+dy),1.1,5,DW);nick(A,int(7+dx),4,11+dx,6+dy,18+dx,12+dy,STEELD,1.6,-.8,.6)
def d_torch(A): nick(A,8,12,5,13,12,21,DW,2,-.9,.6);studs(A,(150,120,80),(8,17.4),r=.3)
def d_hammer(A): nick(A,9,12,5,4,20,14,(40,38,46),1.8,None,.5)
def d_mirror(A): etch(A,GOLD,*[(12+8.9*math.sin(a),12+8.9*math.cos(a)) for a in np.linspace(0,6.3,30)],k=.6);studs(A,mixc(GOLD,WHITE,.3),*[(12+9.6*math.sin(a),12+9.6*math.cos(a)) for q in range(4) for a in (q*1.571+.5,q*1.571+1.07)],r=.36)
DETAIL=dict(bow=d_bow,boomerang=d_boom,whip=d_whip,gun=d_gun,hookshot=d_hook,bomb=d_bomb,knife=d_knife,torch=d_torch,hammer=d_hammer,mirror=d_mirror)
SUBS=['bow','boomerang','whip','gun','hookshot','bomb','knife','torch','hammer','mirror']
def small(p,n):
    a=np.clip(p.a,0,1);c=np.clip(p.c,0,1.0);f=lambda x:np.asarray(Image.fromarray(x.astype('f')).resize((n,n),Image.BOX if N%n==0 else Image.LANCZOS),'f')
    al=np.clip(f(a),0,1);pm=np.stack([f(c[...,i]*a) for i in range(3)],-1);col=pm/np.maximum(al,.02)[...,None]
    im=Image.fromarray((np.clip(col,0,1)*255).astype('uint8'));b=np.asarray(im.filter(ImageFilter.GaussianBlur(.8)),'f')/255;col=np.clip(col+(col-b)*.55,0,1);col=np.clip((col-.5)*1.08+.5,0,1)
    al=np.where(al<.06,0,al**.85);return Image.fromarray((np.dstack([col,al])*255).round().astype('uint8'),'RGBA')
if __name__=='__main__':
    P={**{'spell_'+k:f() for k,f in ICONS.items()},**{'sub_'+k:sub(k) for k in SUBS}}
    if len(sys.argv)>1:
        Q=[p for k,p in P.items() if k.startswith(sys.argv[2] if len(sys.argv)>2 else '')];o=Image.new('RGB',(len(Q)*176,420),(34,30,38))
        for i,p in enumerate(Q):
            big=Image.fromarray((np.dstack([np.clip(p.c,0,1),np.clip(p.a,0,1)])*255).astype('uint8'),'RGBA').resize((160,160),Image.LANCZOS);o.paste(big,(i*176+8,4),big)
            m=small(p,48).resize((168,168),0);o.paste(m,(i*176+4,168),m);x=i*176+4
            for n in (18,24,28): m=small(p,n*2);o.paste(m,(x,360),m);x+=n*2+4
        o.save(sys.argv[1])
    else:
        d=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','icons','')
        for k,p in P.items():
            for n in (18,24,28): small(p,n*2).save(d+k+('' if n==24 else '_%d'%n)+'.png')
