#!/usr/bin/env python3
"""画面のボタン（PCのキーの案内 key_guide.gd と、スマホの さわるボタン touch_controls.html）の絵を作る。
使い方： python3 tools/art/button_art.py [A|B|C] [作る絵の名前…]   （numpy・Pillow・scipy がいる）
A＝鍛えた道具（鋼・金・革の色の浮き彫り）、B＝古い金のメダル、C＝光る紋章。できる物：assets/ui/buttons/◯◯.png
形のもと：button_shapes.png（512×512 が 4列×3段。game-icons.net、CC BY 3.0。作者は assets/ui/buttons/CREDITS.txt）。色と立体は ここで つける。"""
import os,sys,numpy as np
from PIL import Image,ImageDraw
from scipy import ndimage as nd
HERE=os.path.dirname(os.path.abspath(__file__));NM=['attack','heavy','guard','roll','jump','heal','interact','dash','sub','skill','ring','bag'];M=np.asarray(Image.open(HERE+'/button_shapes.png').convert('L'))/255.
mask={n:M[i//4*512:i//4*512+512,i%4*512:i%4*512+512] for i,n in enumerate(NM)}
# メニューのボタンの形（button_shapes2.png、5列×4段）。できる絵は 96ドット
NM2=['ok','back','forge','up','aim','trash','level','voice','keys','title','fire','gear','light','save','help','tool','start','walk'];M2=np.asarray(Image.open(HERE+'/button_shapes2.png').convert('L'))/255.
mask.update({n:M2[i//5*512:i//5*512+512,i%5*512:i%5*512+512] for i,n in enumerate(NM2)})
S=512
yy,xx=np.mgrid[0:S,0:S].astype(float)
def nrm(h,k):
    gy,gx=np.gradient(h);n=np.dstack([-gx*k,-gy*k,np.ones_like(h)]);return n/np.linalg.norm(n,axis=2,keepdims=True)
def lit(n,L): L=np.array(L,float);L/=np.linalg.norm(L);return np.clip((n*L).sum(2),0,1)
def spec(n,L,p): L=np.array(L,float);L/=np.linalg.norm(L);H=L+np.array([0,0,1.]);H/=np.linalg.norm(H);return np.clip((n*H).sum(2),0,1)**p
def noise(seed,s): r=np.random.default_rng(seed).normal(size=(S,S));g=nd.gaussian_filter(r,s);return g/g.std()
def chisel(m,w=26,soft=2.2):
    d=nd.distance_transform_edt(m>.5);h=np.minimum(d,w);return nd.gaussian_filter(h,soft)
def rgb(*c): return np.array(c,float)
def metal(n,base,hi,rough,seed,warm=(1,.78,.5),cool=(.45,.55,.85)):
    a=lit(n,(-.55,-.75,.6));b=lit(n,(.8,.5,.35));sp=spec(n,(-.5,-.8,.7),34)+.5*spec(n,(.2,-.9,.5),12)
    g=1+rough*(noise(seed,1.2)*.5+noise(seed+1,7)*.5)
    return (base*(.14+1.05*a[...,None])+base*np.array(cool)*.55*b[...,None]+hi*np.array(warm)*.95*sp[...,None])*g[...,None]
STEEL=rgb(.60,.64,.72);GOLD=rgb(.86,.58,.22);LEATHER=rgb(.52,.29,.15);RED=rgb(.78,.16,.10);GREEN=rgb(.18,.62,.30);BLUE=rgb(.26,.50,.86);FIRE=rgb(1.,.42,.08);VIOLET=rgb(.55,.34,.92);SKIN=rgb(.70,.66,.66);WHITE=rgb(.85,.85,.92)
PLAIN={}
def paint(n):
    if n in PLAIN: return np.ones((S,S,3))*PLAIN[n]
    """部品ごとの色（S×S×3）。つながった かたまりごとに塗り分ける"""
    m=mask[n]>.5;c=np.zeros((S,S,3));L,k=nd.label(m);com=nd.center_of_mass(m,L,range(1,k+1));ar=nd.sum(m,L,range(1,k+1))
    def each(f):
        for i in range(k): c[L==i+1]=f(com[i][1],com[i][0],ar[i])
    u=(xx-yy)            # 右上ほど大きい
    if n=='attack': c[:]=STEEL;c[u<-75]=GOLD
    elif n=='heavy': c[:]=STEEL;q=xx+yy;c[q<300]=GOLD;each_=[i for i in range(k)]
    elif n=='guard': each(lambda x,y,a:RED if a<45000 and abs(x-S/2)>30 else STEEL); 
    elif n in('roll','dash'): c[:]=WHITE
    elif n=='jump': c[:]=LEATHER;c[(xx<265)]=WHITE
    elif n=='heal': c[:]=STEEL;c[yy>230]=GREEN
    elif n=='interact': c[:]=STEEL
    elif n=='sub': c[:]=LEATHER;c[abs(xx+yy-S)<46]=STEEL
    elif n=='skill': c[:]=FIRE
    elif n=='ring': c[:]=GOLD
    elif n=='bag': c[:]=LEATHER;c[(abs(xx-S/2)<78)&(yy>90)]=GOLD
    elif n=='ok': c[:]=GOLD
    elif n in('back','walk'): c[:]=LEATHER if n=='walk' else STEEL
    elif n=='forge': c[:]=STEEL;c[(yy<215)&(xx<250)]=LEATHER;c[(yy<230)&(xx>300)]=FIRE
    elif n=='up': c[:]=GREEN
    elif n=='aim': c[:]=STEEL;c[(xx>265)&(yy>250)]=RED
    elif n in('trash','tool','title','gear'): c[:]=STEEL
    elif n=='level': c[:]=STEEL;c[yy>330]=GOLD
    elif n in('voice','light','keys'): c[:]=GOLD if n!='keys' else STEEL
    elif n=='fire': c[:]=FIRE;c[yy>330]=LEATHER
    elif n in('save','help'): c[:]=rgb(.78,.68,.48)
    elif n=='start': c[:]=STEEL;c[yy<150]=GOLD
    for a in range(3): c[...,a]=nd.gaussian_filter(c[...,a],1.5)
    return c
EDGE={'attack':RED,'heavy':RED,'guard':STEEL,'roll':BLUE,'dash':BLUE,'jump':rgb(.72,.60,.36),'interact':rgb(.72,.60,.36),'heal':GREEN,'sub':GOLD,'skill':VIOLET,'ring':GOLD,'bag':rgb(.72,.60,.36)}
def shrink(m,k):
    n=int(S*k);im=Image.fromarray((m*255).astype('uint8')).resize((n,n),Image.LANCZOS);o=Image.new('L',(S,S));o.paste(im,((S-n)//2,(S-n)//2-int(S*.045)));return np.asarray(o)/255.
def shrinkc(c,k): 
    return np.dstack([np.asarray(Image.fromarray(c[...,a].astype('float32')).resize((int(S*k),)*2,Image.BILINEAR)) for a in range(3)])
def place(c,k):
    o=np.zeros((S,S,c.shape[2]));n=int(S*k);q=(S-n)//2;o[q-int(S*.045):q-int(S*.045)+n,q:q+n]=shrinkc(c,k) ;return o
R=np.hypot(xx-S/2+.5,yy-S/2+.5)
disc=np.clip(240-R,0,1)
def rim(col,w=20,r0=240,seed=5):
    """ふちの輪：丸い断面の金属"""
    t=np.clip((r0-R)/w,0,1);h=np.sqrt(np.clip(1-(2*t-1)**2,0,1))*w*.55;m=np.clip(r0-R,0,1)*np.clip(R-(r0-w),0,1);return metal(nrm(nd.gaussian_filter(h,1),1.1),col,rgb(1,1,1),.06,seed),m
def over(b,c,a): a=a[...,None];return b*(1-a)+c*a
def shadow(m,dx,dy,s): return nd.gaussian_filter(np.roll(np.roll(m,dy,0),dx,1),s)
def A(n):                                                                       # 案1 鍛えた道具：鋼・金・革の色の浮き彫り
    k=.66;m=shrink(mask[n],k);c=place(paint(n),k)
    bg=rgb(.085,.08,.11)*(1.6-.9*np.clip(np.hypot(xx-190,yy-160)/330,0,1))[...,None]*(1+.10*noise(3,2.5))[...,None]
    bg=bg+EDGE[n]*.20*np.exp(-(R/150)**2)[...,None]
    o=over(bg,rgb(0,0,0)*np.ones((S,S,1)),shadow(m,7,11,9)*.85)
    o=over(o,rgb(.02,.015,.03)*np.ones((S,S,1)),np.clip(nd.gaussian_filter(nd.grey_dilation(m,size=(7,7)),1)*1.1,0,1)*.9)
    o=over(o,metal(nrm(chisel(m,17,1.6),.62),c,rgb(1,1,1),.05,11),m)
    rc,rm=rim(EDGE[n]*.9);o=over(o,rc,rm);return o,disc
def B(n):                                                                       # 案2 古い金のメダル：ボタン全体が ひとつの金の浮き彫り
    m=shrink(mask[n],.66);h=chisel(m,15,1.8)*1.0
    ring=np.exp(-((R-196)/5)**2)*9;dot=0
    a=np.arctan2(yy-S/2,xx-S/2);dot=np.exp(-((R-214)/6)**2)*np.exp(-((((a*36/(2*np.pi))%1)-.5)/.20)**2)*9
    dish=np.clip(R-205,0,40)*.35
    N=nrm(nd.gaussian_filter(h+ring*.6+dot+dish+noise(8,1.5)*.25+noise(9,9)*.7,1.),.7)
    base=rgb(.62,.42,.17)*np.ones((S,S,1));base=over(base,rgb(.17,.10,.055)*np.ones((S,S,1)),np.clip(1-m,0,1)*np.clip(1-nd.gaussian_filter(m,1),0,1)*.80*(R<190))
    dk=np.clip(nd.gaussian_filter(m,14)-m*.9,0,1);base=over(base,rgb(.05,.03,.025)*np.ones((S,S,1)),dk*.9);base=base*(1-.25*np.clip(noise(21,14),0,2))[...,None]
    o=metal(N,base*1.15,rgb(1,.95,.8),.05,31);o=o*(1+.0*R[...,None]);return o,disc
def C(n):                                                                       # 案3 光る紋章：暗いガラスの中で 紋章が色に光る
    m=shrink(mask[n],.64);col=EDGE[n]/EDGE[n].max();br=.45+.55*col
    bg=rgb(.03,.03,.05)*np.ones((S,S,1))+col*.16*np.exp(-(R/190)**2)[...,None]
    g=nd.gaussian_filter(m,7)*.75+nd.gaussian_filter(m,26)*.9;o=bg+col*g[...,None]
    inn=np.clip(nd.distance_transform_edt(m>.5)/14,0,1)[...,None];o=over(o,br*(.72+.42*inn),m)
    gl=np.clip(1-np.hypot((xx-256)/205,(yy-120)/112),0,1)**.8*.10;o=o+gl[...,None]
    w=np.exp(-((R-231)/4.5)**2);o=o+(col*.5+.45)*w[...,None]*.95+col*np.exp(-((R-224)/17)**2)[...,None]*.35
    return o,disc
def img(o,a): return Image.fromarray((np.dstack([np.clip(o,0,1)**(1/1.25),a])*255).astype('uint8'),'RGBA')

# 十字の矢じりと、停止の2本線（自作）
def own(draw,k=4):
    p=Image.new('L',(512*k,512*k));draw(ImageDraw.Draw(p),k);return np.asarray(p.resize((512,512),Image.LANCZOS))/255.
def arrows(d,k):
    for a in range(4):
        def rot(x,y):
            for _ in range(a): x,y=-y,x
            return (256*k+x*k,256*k+y*k)
        d.polygon([rot(0,-252),rot(66,-150),rot(0,-172),rot(-66,-150)],fill=255)
    for r,f in((78,255),(60,0)): d.ellipse([(256-r)*k,(256-r)*k,(256+r)*k,(256+r)*k],fill=f)
def bars(d,k):
    for x in(150,292): d.rounded_rectangle([x*k,110*k,(x+70)*k,400*k],14*k,fill=255)
mask['pad']=own(arrows);mask['pause']=own(bars)
# メニューの矢印：左右・上下・四方・左・右
def tris(dirs,r1,r0,w):
    def f(d,k):
        for a in dirs:
            p=[(0,-r1),(w,-r0),(-w,-r0)]
            for _ in range(a): p=[(-y,x) for x,y in p]
            d.polygon([((256+x)*k,(256+y)*k) for x,y in p],fill=255)
    return f
for n,q in(('lr',(1,3)),('ud',(0,2))): mask[n]=own(tris(q,250,40,165))
mask['all']=own(tris((0,1,2,3),252,110,112))
for n,q in(('left',(3,)),('right',(1,))): mask[n]=own(tris(q,215,-150,210))
for n,c in(('pad',GOLD),('pause',STEEL),('lr',GOLD),('ud',GOLD),('all',GOLD),('left',GOLD),('right',GOLD)): EDGE[n]=EDGE['bag'];PLAIN[n]=c
for n in NM2: EDGE[n]=EDGE['bag']
EDGE.update(ok=GOLD,back=BLUE,forge=RED,up=GREEN,aim=RED,trash=RED,level=RED,voice=VIOLET,keys=STEEL,title=BLUE,fire=RED,gear=STEEL,light=GOLD,tool=STEEL,start=GOLD)
if __name__=='__main__':
    f={'A':A,'B':B,'C':C}[sys.argv[1] if len(sys.argv)>1 else 'A'];out=os.path.join(HERE,'../../assets/ui/buttons');os.makedirs(out,exist_ok=True)
    for n in sys.argv[2:] or mask:
        o,a=f(n);z=320 if n=='pad' else 160 if n in NM or n=='pause' else 96
        q=img(o,a).crop((14,14,498,498)).resize((z,z),Image.LANCZOS);q.save(f'{out}/{n}.png')          # 丸が 絵の はしまで いっぱい
