"""自然のステージの、リアルな地面と遠景（ステージ担当）。石のステージの道具 env_real.py を使う。
使い方：python3 tools/art/env_nature.py forest_tiles forest_bg"""
import sys,math,numpy as np
from PIL import Image,ImageDraw
import env_real as E
from env_real import grid,nz,up,fbm,blur,smooth,light,down,save,mixc,grad,bg_save,clouds,Big,ridge,town,tower,spire,K,VW,VH,R,stonewall,rowset,cap
from env_real import masonry
W2=960
def soil(name,base,seed,stones=26,stone=((96,94,92),(132,128,120)),root=(70,50,36),roots=9,bright=1.,layer=.5,size=(5,15),speck=None,W=512,H=512):
    """土の断面：地層のうねり、うまった石、のびる根。base＝(暗い土, 明るい土)"""
    h,w=H*K,W*K;yy,xx=np.mgrid[0:h,0:w].astype('f')/K;r=np.random.RandomState(seed)
    n1=fbm(h,w,seed,2.1);n2=fbm(h,w,seed+1,1.2,lo=14);n3=fbm(h,w,seed+2,2.8,sx=.5,sy=1.6);clod=np.abs(fbm(h,w,seed+3,1.7,lo=6))
    hm=n1*.7+n2*.28+(1-smooth(0,.25,clod))*-1.1+n3*.6
    t=np.clip(.5+.28*np.sin((yy+n3*9)*2*math.pi*6/H)*layer+n1*.16+n3*.12,0,1)[...,None];col=np.array(base[0],'f')*(1-t)+np.array(base[1],'f')*t
    if E.D>1: cr=1-smooth(0,.05,np.abs(fbm(h,w,seed+21,2.0,lo=3)));hm-=cr*.9;col*=(1-.35*cr*(n3>-.3))[...,None]      # 2倍の絵：かわいた ひび・小石・細い根も描く
    many=stones*5 if E.D>1 else 0;q0=np.random.RandomState(seed+22)
    for i in range(-many,stones):        # うまった石
        cx,cy=(r if i>=0 else q0).uniform(0,W),(r if i>=0 else q0).uniform(0,H);a,b=(r.uniform(*size),r.uniform(*size)*.72) if i>=0 else tuple(q0.uniform(.9,3.4,2)*(1,.8));th=r.uniform(-.6,.6);dx=(xx-cx+W/2)%W-W/2;dy=(yy-cy+H/2)%H-H/2
        q=(np.abs(dx)<a*1.7)&(np.abs(dy)<a*1.7);dx,dy=dx[q],dy[q];u=(dx*math.cos(th)+dy*math.sin(th))/a;v=(-dx*math.sin(th)+dy*math.cos(th))/b;p=r.uniform(2.2,3.4)
        d=1-(np.abs(u)**p+np.abs(v)**p)**(1/p)+n1[q]*.05;m=smooth(0,.08,d);k=r.rand();sc=np.array(stone[0],'f')*(1-k)+np.array(stone[1],'f')*k
        hm[q]=hm[q]*(1-m)+m*(smooth(0,.5,d)*min(a,b)*.55+n2[q]*.18+n1[q]*.3+1);col[q]=col[q]*(1-m[:,None])+sc*m[:,None];g=smooth(-.16,0,d)*(1-m);col[q]*=(1-.5*g)[:,None]
    im=Image.new('L',(w,h));dr=ImageDraw.Draw(im)
    for i in range(roots+(roots*3 if E.D>1 else 0)):         # 根
        x,y=r.uniform(0,W),r.uniform(0,H);a=r.uniform(.6,2.5);ww=r.uniform(1.2,3.) if i<roots else r.uniform(.4,.9);L=int(r.uniform(60,190))
        for s in range(L):
            a+=r.normal(0,.13);a=np.clip(a,.1,3.);x+=math.cos(a);y+=math.sin(a)*.9;q=ww*(1-s/L)+.35
            for ox in(-W,0,W):
                for oy in(-H,0,H): dr.ellipse([(x+ox-q)*K,(y+oy-q)*K,(x+ox+q)*K,(y+oy+q)*K],fill=255)
    rt=blur(np.asarray(im,'f')/255,1.2);m=smooth(.3,.6,rt);hm=hm*(1-m*.6)+rt*3.2;col=mixc(col,root,m)
    L=light(hm,.5);ao=np.clip(1+(hm-blur(hm,6*K))*.12,.45,1.22);c=col*(L*ao*1.2*bright)[...,None]*(1+n2*.05)[...,None]
    if speck is not None:
        s=smooth(2.1,2.7,fbm(h,w,seed+9,.8,lo=40));c=mixc(c,speck,s*.8)
    save(down(c),name)
def cap_grass(name,seed,ground,grass,tip,depth=7.,blade=5.,W=512,H=16,wet=0.):
    """草や苔の生えた地面のふち。grass＝(暗, 明), tip＝先の色"""
    r=np.random.RandomState(seed);h,w=H*K*2,W*K*2;k=K*2;yy,xx=np.mgrid[0:h,0:w].astype('f')/k;e=fbm(h,w,seed+1,1.8);e=np.repeat(fbm(8,w,seed+2,1.6)[:1],h,0)
    c=np.zeros((h,w,3),'f');al=np.zeros((h,w),'f');n=fbm(h,w,seed+3,1.4,lo=8);y0=1.2+e*.35;bot=depth*.62+e*1.1
    t=np.clip((yy-y0)/np.maximum(bot-y0,1),0,1);c[:]=np.array(ground,'f');m=(yy>=y0)&(yy<bot+2);al[m]=1;c*=(1.1-.5*t+n*.09)[...,None]
    sh=(yy>=bot+2)&(yy<bot+7);al[sh]=(.55*(1-(yy-bot-2)/5))[sh];c[sh]=np.array(ground,'f')*.15
    im=Image.fromarray(np.dstack([c,al*255]).clip(0,255).astype('uint8'));d=ImageDraw.Draw(im)
    for q in range(3):
        for i in range(int(W*1.25)):
            x=r.uniform(0,W);y=(1.4+e[0,int(x*k)%w]*.35);ln=r.uniform(.45,1.25)*blade*(1.1-.22*q);dx=r.uniform(-1.5,1.5);u=q/2*.6+r.uniform(0,.4);col=np.array(grass[0],'f')*(1-u)+np.array(grass[1],'f')*u
            if r.rand()<.12: col=np.array(tip,'f')
            for ox in(-W,0,W): d.line([((x+ox)*k,(y-.6)*k),((x+ox+dx*.4)*k,(y+ln*.5)*k),((x+ox+dx)*k,(y+ln)*k)],fill=tuple(int(v) for v in col)+(255,),width=max(1,int(k*.62)))
    for i in range(int(W*.9)):     # 上のふちの明るい草
        x=r.uniform(0,W);u=r.uniform(.55,1.);col=(np.array(grass[1],'f')*(1-u*.5)+np.array(tip,'f')*u*.5)*1.08
        for ox in(-W,0,W): d.line([((x+ox)*k,2.6*k),((x+ox+r.uniform(-1,1))*k,r.uniform(-.4,1.)*k)],fill=tuple(int(min(255,v)) for v in col)+(255,),width=max(1,int(k*.55)))
    a=np.asarray(im,'f');A=a[...,3:]/255;z=E.D;c=(a[...,:3]*A).reshape(H*z,k//z,W*z,k//z,3).mean((1,3));al=A[...,0].reshape(H*z,k//z,W*z,k//z).mean((1,3));c=c/np.maximum(al,.01)[...,None];al=np.where(al>.5,1,al*(np.arange(H*z)[:,None]>4*z))
    E.store(np.dstack([np.round(c.clip(0,255)/6)*6,al*255]),'tiles/real/%s_cap'%name)
class Lay:       # 遠景の重ね紙
    def __init__(s,W=W2): z=s.z=E.D;s.W=W;s.C=np.zeros((VH*z,W*z,3),'f');s.A=np.zeros((VH*z,W*z),'f');s.y,s.x=np.mgrid[0:VH*z,0:W*z].astype('f')/z;s.one=np.ones((VH*z,W*z,1),'f')
    def n(s,seed,beta,**k):
        if s.z>1 and not k: k=dict(sy=s.W/VH)
        return fbm(VH*s.z,s.W*s.z,seed,beta,**k)
    def over(s,col,al):
        al=np.clip(al,0,1)
        if s.z>1:      # すき通る所に重ねても、ふちが黒ずまない
            a=s.A+(1-s.A)*al;w=np.where(al>0,al/np.maximum(a,1e-4),0)[...,None];s.C=s.C*(1-w)+np.array(col,'f')*w;s.A=a;return
        s.C=s.C*(1-al[...,None])+np.array(col,'f')*al[...,None];s.A=s.A+(1-s.A)*al
    def flat(s,col,al,seed=1,rough=3.):
        q=0.
        if s.z>1: z=s.z;m=max(col);d=blur(al,2.6*z);q=np.clip((np.roll(d,-z,1)-np.roll(d,z,1))*.6+(np.roll(d,-z,0)-np.roll(d,z,0))*.9,-.5,.6)*(16+m*.45)+np.clip(s.n(seed+3,2.6),-2,2)*(1+m*.035)      # 左上からの光で まるみを、大きなむらで 重さを出す
        s.over(np.array(col,'f')*s.one+(s.n(seed,1.8)*rough+E.brk(al)*(3+max(col)*.06)+q)[...,None],al)
    def fog(s,col,y,h,k,seed=1,only=True): s.over(np.array(col,'f')*s.one,np.clip(np.exp(-((s.y-y)/h)**2)*k*np.clip(1+.5*s.n(seed,2.6,sx=.4,sy=2.),0,1.6),0,.95)*(s.A if only else 1))
    def rim(s,al,col,k=1.,dx=-2,dy=0): e=np.clip(al-np.roll(np.roll(al,dx*s.z,1),dy*s.z,0),0,1);s.over(np.array(col,'f')*s.one,e*k*al)
    def dots(s,pts,col,w=1,h=2):
        for x,y in pts:
            x,y=int(x)%s.W,int(y)
            if 0<=y<VH-h: s.C[y*s.z:(y+h)*s.z,x*s.z:(x+w)*s.z]=col
    def glow(s,x,y,rad,col,k=1.,add=True):
        dx=(s.x-x+s.W/2)%s.W-s.W/2;q=np.exp(-(dx*dx+(s.y-y)**2)/(rad*rad))*k;s.C=s.C+np.array(col,'f')*q[...,None]
    def save(s,name): bg_save(s.C,s.A,name)
def limb(b,x,y,a,L,w,r,dep,curl=.22,split=.30,up=.0):
    """枝：くねりながら細くなり、わかれる"""
    n=max(3,int(L/max(3,w*1.1)));px,py=x,y;curl=curl*min(1.6,max(1,w*.35)**.5)
    for i in range(n):
        t=i/n;q=w*(1-t*.72);a+=r.normal(0,curl)-up*math.sin(a-0)*.1;nx,ny=px+math.sin(a)*L/n,py-math.cos(a)*L/n;q2=w*(1-(i+1)/n*.72);c,s=math.cos(a),math.sin(a)
        b.poly([(px-c*q,py-s*q),(px+c*q,py+s*q),(nx+c*q2,ny+s*q2),(nx-c*q2,ny-s*q2)]);
        if E.D>1 and q>.5: b.poly([(nx+math.cos(k*.785)*q2,ny+math.sin(k*.785)*q2) for k in range(8)])      # つぎ目を丸く
        px,py=nx,ny
        if dep>0 and t>.25 and r.rand()<split: sd=r.choice([-1,1]);limb(b,px,py,a+sd*r.uniform(.45,1.1),L*r.uniform(.35,.62)*(1-t*.4),q2*.62,r,dep-1,curl*1.15,split)
    if dep>0:
        for sd in(-1,1): limb(b,px,py,a+sd*r.uniform(.2,.6),L*r.uniform(.4,.6),w*.27,r,dep-1,curl*1.15,split)
def tree(b,x,base,h,w,r,dep=3,lean=.12,roots=True):
    ln=r.uniform(-lean,lean)
    if roots and E.D>1:      # 根もと：太さのちがう根が、うねりながら地面へ広がる
        H=min(h,w*13);q=np.random.RandomState(int(abs(x)*7)%9999)
        for sd,k in((-1,1.),(1,.92),(-1,.62),(1,.55),(-1,.3),(1,.25)):
            L=w*2.9*k*q.uniform(.8,1.2);top=base-H*.17*(1.25-k*.5);n=12;P=[]
            for i in range(n+1): t=i/n;P.append((x+math.sin(ln)*(base-top)*(1-t)+sd*(w*.15*(1-t)+L*t),top+(base+3-top)*(1-(1-t)**3.4)+math.sin(t*5+k*9)*w*.05*t,w*(.5*(1-t)**1.1*min(1,.12+t*3.2)+.1)))
            for (x0,y0,a0),(x1,y1,a1) in zip(P,P[1:]): b.poly([(x0,y0-a0),(x1,y1-a1),(x1,y1+a1+1),(x0,y0+a0+1)])
        z=math.sin(ln)*H*.2;b.poly([(x+z-w*.15,base-H*.2),(x+z+w*.15,base-H*.2),(x+w*.95,base-H*.07),(x+w*1.5,base+4),(x-w*1.5,base+4),(x-w*.95,base-H*.07)])
    elif roots:
        for sd in(-1,1): b.poly([(x-w*.6*sd,base-h*.16),(x+w*sd,base-h*.10),(x+w*2.5*sd,base+4),(x-w*sd,base+4)])
    limb(b,x,base,ln,h*.62,w,r,dep,.07,.42)
def trunks(l,seed,xs,base,hw,col,rim=None,dep=3,rough=3.):
    r=np.random.RandomState(seed);b=Big(l.W)
    for x in xs: tree(b,x+r.uniform(-9,9),base+r.uniform(-3,5),r.uniform(*hw[0]),r.uniform(*hw[1]),r,dep)
    al=b.out();l.over(np.array(col,'f')*l.one+(l.n(seed+40,1.6,sx=.25,sy=1.8)*rough)[...,None],al)
    if rim is not None: l.rim(al,rim,.5)
    return al
def rays(c,col,seed,slope=.45,k=.25,y1=230,width=1.):      # 木もれ日・海の中の光のすじ
    yy,xx=np.mgrid[0:c.shape[0],0:c.shape[1]].astype('f')/E.D;W=c.shape[1]/E.D;n=fbm(4,c.shape[1],seed,1.5 if E.D==1 else 2.5)[0];u=(xx+yy*slope)%W;v=np.interp(u.ravel(),np.arange(c.shape[1])/E.D,n).reshape(u.shape);m=smooth(.0,1.9,v)*np.clip(1-yy/y1,0,1)*k*(1. if E.D==1 else np.clip(1+.16*fbm(*c.shape[:2],seed+7,2.6,sy=1.8),.4,1.5))
    return c+np.array(col,'f')*m[...,None]
# ================= 1 枯れ森と墓地 =================
def forest_tiles():
    c,_=stonewall('forest',rowset(53,512,12,22),18,44,511,((62,60,60),(92,86,80)),.4,moss=(54,70,46),bright=.76,cracks=.9);save(c,'tiles/real/forest_wall')
    soil('tiles/real/forest_rock',((62,46,36),(108,82,60)),541,stones=46,roots=13,bright=.98,size=(5,14))
    cap_grass('forest',571,(74,58,42),((52,60,34),(118,118,60)),(182,160,84))
def fir(b,x,y,h,r):        # 遠くの もみの木
    w=h*.24;n=max(4,int(h/2.6));b.rect(x-.35,y-h,x+.35,y+2)
    for i in range(n):
        t=(i+1)/n;yy=y-h+h*t*.95;q=w*t*r.uniform(.75,1.15);b.poly([(x-q,yy+q*.22),(x-q*.3,yy-h/n*.9),(x,yy-h/n*1.25),(x+q*.3,yy-h/n*.9),(x+q*r.uniform(.8,1.1),yy+q*.22),(x,yy-h/n*.1)])
def crow(b,x,y,s=1.,fly=None):
    if fly is None: b.poly([(x-3.2*s,y+.9*s),(x-1.2*s,y-1.*s),(x+.6*s,y-2.3*s),(x+1.5*s,y-2.4*s),(x+2.9*s,y-1.7*s),(x+1.7*s,y-1.4*s),(x+1.3*s,y+.2*s),(x,y+1.1*s),(x-1.5*s,y+.8*s)]);b.rect(x-.1,y+.8*s,x+.25,y+2*s)
    else:
        u=fly*s;b.poly([(x-3*s,y-u),(x-1.3*s,y-u*.95),(x,y),(x+1.3*s,y-u*.95),(x+3*s,y-u),(x+1.2*s,y-u*.35),(x+.3*s,y+.9*s),(x-.3*s,y+.9*s),(x-1.2*s,y-u*.35)])
def blades(b,low,n,hh,r,x0=0,x1=W2,w=.55,bend=4.):        # 草むら
    for i in range(n):
        x=r.uniform(x0,x1);y=low(x)+1.5;h=r.uniform(*hh);dx=r.uniform(-bend,bend);b.poly([(x-w,y),(x+dx*.35-w*.7,y-h*.6),(x+dx,y-h),(x+dx*.35+w*.7,y-h*.6),(x+w,y)])
def fern(b,x,y,s,r):        # しだ
    for a in np.linspace(-1.25,1.25,7):
        a+=r.uniform(-.1,.1);L=s*r.uniform(.8,1.1);n=9
        for i in range(n):
            t=i/n;px=x+math.sin(a)*L*t;py=y-math.cos(a)*L*t+L*t*t*.45;q=s*.2*(1-t)*(.5+t);b.poly([(px-.2,py),(px+math.cos(a)*q,py+q*.8),(px+math.sin(a)*1.1,py-.7)]);b.poly([(px+.2,py),(px-math.cos(a)*q,py+q*.8),(px+math.sin(a)*1.1,py-.7)])
def tomb(b,x,y,h,w,kind,tilt=0.):
    R=lambda q:[(x+(u-x)*math.cos(tilt)-(v-y)*math.sin(tilt),y+(u-x)*math.sin(tilt)+(v-y)*math.cos(tilt)) for u,v in q]
    if kind=='x': b.poly(R([(x-.75,y+2),(x-.75,y-h),(x+.75,y-h),(x+.75,y+2)]));b.poly(R([(x-3.2,y-h*.72),(x-3.2,y-h*.72-1.5),(x+3.2,y-h*.72-1.5),(x+3.2,y-h*.72)]));b.poly(R([(x-1.8,y+2),(x-1.8,y-1),(x+1.8,y-1),(x+1.8,y+2)]))
    elif kind=='o': b.poly(R([(x-w*.55,y+2),(x-w*.55,y-1.4),(x+w*.55,y-1.4),(x+w*.55,y+2)]));b.poly(R([(x-w*.33,y),(x-w*.2,y-h*1.3),(x,y-h*1.3-2),(x+w*.2,y-h*1.3),(x+w*.33,y)]))
    else: b.poly(R([(x-w*.5,y+2),(x-w*.5,y-h*.72)]+[(x+math.sin(t)*w*.5,y-h*.72-math.cos(t)*h*.28) for t in np.linspace(-1.57,1.57,9)]+[(x+w*.5,y+2)]))
def forest_bg():
    """夜明けの霧の森。木のあいだに、遠くの暗いお城が見える。2倍の細かさで描く"""
    z=E.D;SUN=(300,150)
    c=grad([(0,(42,48,80)),(.28,(100,92,122)),(.5,(190,146,134)),(.66,(240,196,146)),(.76,(214,176,150)),(1,(120,112,120))]).repeat(VW*z,1);yy,xx=np.mgrid[0:VH*z,0:VW*z].astype('f')/z
    r=np.random.RandomState(12)
    for i in range(70):         # 消えかけの星
        x,y=r.uniform(0,VW),r.uniform(0,70);k=r.uniform(.12,.5)*(1-y/80);c[int(y*z),int(x*z)]+=np.array((190,190,220),'f')*k
    d=np.hypot((xx-SUN[0]+240)%480-240,(yy-SUN[1])*1.1);k=(np.exp(-d/60)*.62+np.exp(-d/17)*.38)[...,None];c=c*(1-k)+np.array((255,226,170),'f')*k      # 足し算だと黄緑に ころぶので、まぜる
    c=clouds(c,521,-.1,.44,(240,180,152),(66,64,96),SUN,.25,2.);c=clouds(c,527,.18,.56,(255,206,160),(128,104,128),SUN,.12,3.2)
    m=smooth(12.6,11.6,d);c=c*(1-m[...,None])+np.array((255,250,232),'f')*m[...,None]
    c=clouds(c,529,.42,.64,(255,220,172),(168,134,138),SUN,-.02,6.);c=clouds(c,533,.52,.70,(255,226,184),(196,156,146),SUN,-.08,9.)      # 日の前を横切る うすい雲
    bg_save(c,None,'forest_sky')
    l=Lay();X=np.arange(W2*z)/z;up=lambda a:np.interp(X,np.arange(W2+1),np.append(a,a[0]))[None]
    # いちばん遠い山と、もみの木の線
    r=np.random.RandomState(21);rg=ridge(W2,196,58,498,2.2);b=Big(W2);b.poly([(x,rg[x]) for x in range(0,W2,2)]+[(W2,rg[0]),(W2,VH),(0,VH)]);l.flat((176,146,146),b.out(),499);l.fog((236,196,164),200,34,.55,500)
    rg=ridge(W2,190,40,502);g=lambda x:float(rg[int(x)%W2]);b=Big(W2);b.poly([(x,rg[x]) for x in range(0,W2,2)]+[(W2,rg[0]),(W2,VH),(0,VH)])
    for x in np.arange(0,W2,2.7): x+=r.uniform(-1,1);fir(b,x,g(x)+2,r.uniform(5,13),r)
    al=b.out();l.flat((150,126,138),al,503);l.rim(al,(226,180,158),.35,-1)
    # お城：塔・まど・のこぎり壁・控え壁・こわれた橋
    b=Big(W2);G=g(238);Y=lambda q:G-q
    for x,h,w,rf in((205,30,7,15),(214,50,8,22),(226,76,11,30),(240,56,16,0),(258,44,9,20),(271,28,7,13)): tower(b,x,G+6,w,h,rf,rf==0)
    tower(b,229,G-58,5,26,13);b.rect(205,Y(20),278,G+22)
    for x in np.arange(205,278,3.6): b.rect(x,Y(22.6),x+2,Y(19))
    for x in(211,223,238,256,269): b.poly([(x-1.4,G+20),(x-.7,Y(13)),(x+.7,Y(13)),(x+1.4,G+20)])
    for i in range(5): x=280+i*11;b.rect(x,Y(9),x+2.4,G+20);b.poly([(x-.5,Y(11.5)),(x+11.5 if i<4 else x+5,Y(11.5)+(0 if i<4 else 2)),(x+11 if i<4 else x+4,Y(8)),(x+7,Y(6.5)),(x+3,Y(8))])
    al=b.out();n=l.n(504,1.5,sx=.6)*3;row=np.where((l.y*1.%3.2)<.6,-7,0);l.over(np.array((122,102,122),'f')*l.one+(n+row)[...,None],al);l.rim(al,(232,184,156),.7,-1);l.rim(al,(86,72,98),.5,1)
    b=Big(W2)
    for x,q in((218,38),(218,30),(231,64),(231,52),(231,42),(235,60),(246,46),(251,46),(246,36),(251,36),(262,34),(262,26),(208.5,24),(274,22),(216,9),(229,9),(244,9),(262,9)): b.poly([(x-.7,Y(q)+2.4),(x-.7,Y(q)),(x,Y(q)-1),(x+.7,Y(q)),(x+.7,Y(q)+2.4)])
    w=b.out();l.over((255,222,150),w)
    for x,q in((231,58),(249,42),(262,30)): l.glow(x,Y(q),7,(60,34,8),.8)
    l.fog((234,192,162),214,30,.8,505)
    b=Big(W2)
    for x,y,s,u in((172,98,.8,1.),(180,93,.7,.4),(187,100,.75,1.3),(196,90,.6,.8),(203,96,.6,-.5),(620,88,.8,.9),(629,84,.7,.2),(640,90,.7,1.2)): crow(b,x,y,s,u)
    l.over((92,76,96),b.out())
    trunks(l,511,range(0,960,24),238,((60,110),(1.4,2.6)),(142,120,128),dep=3,rough=5.);l.fog((228,190,164),222,34,.72,506)
    al=trunks(l,517,range(12,960,42),246,((100,170),(2.6,4.4)),(100,86,100),(222,170,142),dep=4,rough=7.)
    ys,xs=np.where(al[:230*z]>.9);p=[(xs[i]/z,ys[i]/z) for i in np.random.RandomState(6).randint(0,len(xs),46)];leaves(l,540,[(x,y,r.uniform(3,8),r.uniform(2,5)) for x,y in p],(112,78,74),(214,146,104),.45,(.7,1.3))       # のこった枯れ葉
    l.fog((208,174,158),240,24,.6,507)
    # 遠くの墓地と、くずれた礼拝堂
    r=np.random.RandomState(4);b=Big(W2);low=ridge(W2,248,14,508,3.);lo=lambda x:float(low[int(x)%W2]);b.poly([(x,low[x]) for x in range(0,W2,2)]+[(W2,low[0]),(W2,VH),(0,VH)]);blades(b,lo,2600,(1.5,4.5),r,w=.3,bend=1.6)
    for x in list(range(322,470,13))+list(range(790,930,14))+list(range(96,150,16)):
        k=r.rand();tomb(b,x+r.uniform(-2,2),lo(x)+1,r.uniform(8,15),r.uniform(6,9.5),'x' if k<.4 else('o' if k<.55 else 's'),r.uniform(-.13,.13))
    x=560;y=lo(x)+2                                             # 礼拝堂：とがり窓のあいた壁だけが のこっている
    b.poly([(x-24,y),(x-24,y-26),(x-20,y-30),(x-15,y-29),(x-11,y-38),(x-4,y-44),(x,y-52),(x+4,y-45),(x+9,y-41),(x+13,y-33),(x+16,y-34),(x+18,y-24),(x+25,y-20),(x+27,y-9),(x+31,y)]);b.rect(x-28,y-14,x-22,y);b.rect(x-.5,y-60,x+.6,y-50);b.rect(x-2.4,y-57.4,x+2.5,y-56.2)
    arch=lambda cx,yb,w,h:[(cx-w,yb),(cx-w,yb-h+w*1.4),(cx-w*.6,yb-h+w*.5),(cx,yb-h),(cx+w*.6,yb-h+w*.5),(cx+w,yb-h+w*1.4),(cx+w,yb)]
    b.poly(arch(x,y-11,5.5,24),0);b.poly(arch(x-16,y-9,2.6,14),0);b.poly(arch(x+15,y-8,2.6,13),0);b.rect(x-.4,y-33,x+.4,y-11);b.rect(x-5,y-22,x+5,y-21.2)
    al=b.out();n=l.n(509,1.5)*4;l.over(np.array((76,68,82),'f')*l.one+n[...,None],al);l.rim(al,(222,166,132),.65,-1);l.rim(al,(206,154,128),.45,0,1)
    b=Big(W2);crow(b,x-15,y-31,.9);crow(b,389,lo(389)-14,.8);l.over((48,42,56),b.out());l.fog((198,164,150),258,12,.45,510);l.save('forest_far')
    # 手前の大きな木
    l=Lay();r=np.random.RandomState(531);b=Big(W2);T=(50,170,380,520,700,870);top=[]
    for x in T: tree(b,x+r.uniform(-9,9),268+r.uniform(-3,5),r.uniform(190,250),r.uniform(6,10),r,5)
    al=b.out();barkover(l,al,(44,39,52),571,1.5);bk=l.n(573,1.3,sx=.25,sy=1.6);l.over((20,17,28),al*smooth(.5,1.6,bk)*.5);l.over((92,74,80),al*smooth(1.2,2.2,-bk)*.45);l.rim(al,(196,136,112),.75,-1);l.rim(al,(110,82,86),.4,-3)
    m=al>.95;cand=np.argwhere(m[:int(200*z)]);b=Big(W2);R2=np.random.RandomState(8)
    for i in R2.randint(0,len(cand),150):       # 枝からたれる こけ
        y,x=cand[i]/z;h=R2.uniform(5,20);w=R2.uniform(.35,.8);dx=R2.uniform(-1.5,1.5);b.poly([(x-w,y),(x+w,y),(x+dx+w*.4,y+h*.7),(x+dx,y+h),(x+dx-w*.6,y+h*.6)])
    a2=b.out();l.over(np.array((58,56,56),'f')*l.one+(l.n(575,1.,sx=.2)*5)[...,None],a2*.9);l.rim(a2,(150,120,96),.4,-1)
    p=[cand[i]/z for i in R2.randint(0,len(cand),90)];leaves(l,541,[(q[1],q[0],R2.uniform(3,9),R2.uniform(2,6)) for q in p],(62,42,44),(190,106,66),.5,(.8,1.6))
    b=Big(W2)
    for x in(392,512,694,860):          # 枝の上の からす
        col=np.argwhere(al[:int(190*z),int(x*z)]>.8)
        if len(col): crow(b,x,col[0][0]/z-1.4,1.35)
    l.over((22,19,28),b.out())
    b=Big(W2);low=ridge(W2,262,16,533,2.4);lo=lambda x:float(low[int(x)%W2]);b.poly([(x,low[x]) for x in range(0,W2,2)]+[(W2,low[0]),(W2,VH),(0,VH)])
    r=np.random.RandomState(9);blades(b,lo,2200,(3,9),r,w=.45,bend=3.);blades(b,lo,320,(9,17),r,w=.5,bend=6.)
    for i in range(26): x=r.uniform(0,W2);fern(b,x,lo(x)+2,r.uniform(9,17),r)
    for x,h,w,k,t in((110,24,15,'s',-.08),(134,22,0,'x',.12),(446,26,16,'s',.07),(596,20,14,'o',-.05),(622,23,15,'s',.14),(800,24,0,'x',-.1),(822,22,15,'s',.05)): tomb(b,x,lo(x)+3,h,w,k,t)
    for x0 in(300,680):         # こわれた鉄のさく
        for x in range(x0,x0+90,6):
            if r.rand()<.86: y=lo(x)+3;h=r.uniform(20,25);t=r.uniform(-.6,.6);b.poly([(x-.55,y),(x+t-.55,y-h),(x+t+.55,y-h),(x+.55,y)]);b.poly([(x+t-1.5,y-h),(x+t,y-h-4.4),(x+t+1.5,y-h)]);b.poly([(x+t-1.9,y-h+1.6),(x+t,y-h+.4),(x+t+1.9,y-h+1.6),(x+t,y-h+2.4)])
        for q in(13.5,4.5): b.poly([(x0-3,lo(x0)-q),(x0+90,lo(x0+90)-q),(x0+90,lo(x0+90)-q+1.1),(x0-3,lo(x0)-q+1.1)])
    al=b.out();l.over(np.array((34,31,42),'f')*l.one+(l.n(534,1.4)*3.5)[...,None],al);l.rim(al,(156,112,96),.6,-1);l.rim(al,(140,102,92),.5,0,1);l.fog((150,130,136),264,14,.3,535);l.save('forest_near')
# ================= 水と木の世界で使う地面 =================
def rockface(name,base,seed,bright=1.,moss=None,speck=None,scale=1.,W=512,H=512):
    """ごつごつした天然の岩。大小のわれ目と、面のかたむき"""
    h,w=H*K,W*K;hm=np.zeros((h,w),'f');wx=fbm(h,w,seed+20,3.2)*13*scale;wy=fbm(h,w,seed+21,3.2)*13*scale;yy,xx=np.mgrid[0:h,0:w].astype('f')/K;r=np.random.RandomState(seed)
    def cells(n,sd):
        q=np.random.RandomState(sd);px,py=q.uniform(0,W,n),q.uniform(0,H,n);best=np.full((h,w),1e9,'f');sec=np.full((h,w),1e9,'f');ID=np.zeros((h,w),'i')
        for i in range(n):
            dx=(xx+wx-px[i]+W*1.5)%W-W/2;dy=((yy+wy-py[i]+H*1.5)%H-H/2)*1.5;d=dx*dx+dy*dy;m=d<best;sec=np.where(m,best,np.minimum(sec,d));ID[m]=i;best=np.where(m,d,best)
        return np.sqrt(sec)-np.sqrt(best),ID,q
    d1,i1,q=cells(int(60/scale),seed+1);ax,ay=q.uniform(-.16,.16,len(np.unique(i1))+99),q.uniform(-.12,.2,len(np.unique(i1))+99)
    n1=fbm(h,w,seed+3,2.5);n2=fbm(h,w,seed+4,1.2,lo=16);rd=1-np.abs(fbm(h,w,seed+5,2.9))
    d2,i2,_=cells(int(420/scale),seed+31);hm=smooth(0,8,d1)*7+smooth(0,3.5,d2)*2.2+ax[i1]*fbm(h,w,seed+6,3.4)*16+(rnd01(len(ax),seed+2)[i1]-.5)*4+rd*2.+n1*1.1+n2*.16;L=light(hm,.42);ao=np.clip(1+(hm-blur(hm,7*K))*.10,.4,1.25)
    t=np.clip(.5+n1*.2+(rnd01(len(ax),seed)[i1]-.5)*.6,0,1)[...,None];col=np.array(base[0],'f')*(1-t)+np.array(base[1],'f')*t
    if moss is not None: col=mixc(col,moss,smooth(.3,1.4,fbm(h,w,seed+8,2.4)+rd*.3)*.6)
    c=col*(L*ao*1.2*bright)[...,None]
    if speck is not None: c=mixc(c,speck,smooth(2.5,3.,fbm(h,w,seed+9,.8,lo=44))*.9)
    save(down(c),name)
def rnd01(n,seed): return np.random.RandomState(seed).rand(n).astype('f')
def woodface(name,base,seed,bright=1.,moss=None,knots=5,deep=1.,flat=False,W=512,H=512):
    """大きな木の幹・内がわ。たてに長い みぞ。flat=True なら よこ向き（太い枝の断面）"""
    h,w=H*K,W*K;q=dict(sx=.16,sy=2.6) if not flat else dict(sx=2.6,sy=.16);n1=fbm(h,w,seed,2.0,**q);n2=fbm(h,w,seed+1,1.4,sx=q['sx']*1.6,sy=q['sy']*.7,lo=6);n3=fbm(h,w,seed+2,2.6);g=1-np.abs(fbm(h,w,seed+3,1.9,sx=q['sx']*1.3,sy=q['sy']*.8))
    hm=n1*1.1*deep+n2*.35+smooth(.55,1,g)*-2.2*deep+n3*.6;L=light(hm,.45);ao=np.clip(1+(hm-blur(hm,5*K))*.14,.38,1.22);t=np.clip(.5+n1*.18+n3*.15,0,1)[...,None]
    col=np.array(base[0],'f')*(1-t)+np.array(base[1],'f')*t
    if moss is not None: col=mixc(col,moss,smooth(.4,1.5,fbm(h,w,seed+8,2.3))*.65)
    save(down(col*(L*ao*1.2*bright)[...,None]),name)
def planks(name,base,seed,bright=1.,moss=None,W=512,H=512):
    """古い船板。釘と すきま"""
    h,w=H*K,W*K;D,ID,n=masonry(W,H,rowset(seed,H,13,17),70,150,seed,wob=.25);g=fbm(h,w,seed+3,1.7,sx=2.6,sy=.2);n3=fbm(h,w,seed+4,2.5);hm=smooth(0,1.3,D)*2.2+g*.35+(E.rnd(ID,n,seed+5)-.5)*1.4+n3*.3
    L=light(hm,.55);ao=np.clip(1+(hm-blur(hm,4*K))*.14,.4,1.2);t=E.rnd(ID,n,seed+6)[...,None];col=(np.array(base[0],'f')*(1-t)+np.array(base[1],'f')*t)*(1+g*.09)[...,None]
    if moss is not None: col=mixc(col,moss,smooth(.6,1.7,fbm(h,w,seed+8,2.3))*.6)
    save(down(col*(L*ao*1.2*bright)[...,None]),name)
# ---- 遠景の部品
def fish(l,seed,n,y0,y1,col,k=.6):
    r=np.random.RandomState(seed);b=Big(l.W)
    for _ in range(n):
        cx,cy=r.uniform(0,l.W),r.uniform(y0,y1);d=r.choice([-1,1])
        for _ in range(r.randint(7,20)):
            x,y=cx+r.normal(0,16),cy+r.normal(0,6);s=r.uniform(1.3,2.4);b.poly([(x-s*2*d,y),(x,y-s*.7),(x+s*1.5*d,y),(x+s*2.6*d,y-s*.8),(x+s*2.6*d,y+s*.8),(x+s*1.5*d,y),(x,y+s*.7)])
    l.flat(col,b.out()*k,seed)
def kelp(b,xs,base,hh,r,w=1.6):
    for x in xs:
        y=base;h=r.uniform(*hh);ph=r.uniform(0,6);n=int(h/3)
        for i in range(n):
            t=i/n;x0=x+math.sin(ph+t*5)*7*t;x1=x+math.sin(ph+(i+1)/n*5)*7*(i+1)/n;ya=base-h*t;yb=base-h*(i+1)/n;q=w*(1-t*.6);b.poly([(x0-q*.4,ya),(x0+q*.4,ya),(x1+q*.4,yb),(x1-q*.4,yb)])
            if i%2: sd=1 if i%4==1 else -1;b.poly([(x0,ya),(x0+sd*w*4.2*(1-t*.5),ya-3.4),(x0+sd*w*1.5,ya+1.6)])
def corals(b,xs,base,hh,r,dep=3):
    for x in xs:
        h=r.uniform(*hh)
        for a in(-.45,0,.45): limb(b,x,base,a+r.uniform(-.15,.15),h*.6,h*.05+.8,r,dep,.12,.5)
def ruin(b,win,x,base,w,h,r,sc=1.):      # くずれた家
    pts=[(x,base)];n=6
    if r.rand()<.55: pts+=[(x,base-h),(x-2*sc,base-h),(x+w*.5,base-h-w*.55),(x+w+2*sc,base-h),(x+w,base-h),(x+w,base)]
    else: pts+=[(x+w*i/n,base-h*(1-(.35*r.rand() if i%2 else 0)*(i/n if r.rand()<.5 else 1))) for i in range(n+1)]+[(x+w,base)]
    b.poly(pts)
    for wx in np.arange(x+3*sc,x+w-4*sc,7*sc):
        for wy in np.arange(base-h*.8,base-6*sc,10*sc):
            if r.rand()<.7: win.append((wx,wy,3.*sc,5*sc))
def colon(b,x,base,h,w,broken=False,r=None):
    b.rect(x-w*.75,base-w*.4,x+w*.75,base+6);b.rect(x-w*.5,base-h,x+w*.5,base)
    if broken: b.poly([(x-w*.5,base-h),(x-w*.2,base-h-5),(x+w*.1,base-h+2),(x+w*.5,base-h-3),(x+w*.5,base-h+4)])
    else: b.rect(x-w*.8,base-h-w*.35,x+w*.8,base-h)
def windows(l,win,col,k=1.):
    b=Big(l.W)
    for x,y,w,h in win: b.rect(x,y,x+w,y+h);b.poly([(x,y),(x+w/2,y-w*.6),(x+w,y)])
    l.over(np.array(col,'f')*l.one,b.out()*k)
def sea(top,mid,bot,seed,ray,rk=.35,slope=.5,name=None):      # 水の中の空
    c=grad([(0,top),(.45,mid),(1,bot)]).repeat(VW*E.D,1);n=nz(VW,seed,2.6,sx=.5)[...,None];c*=1+n*.05;c=rays(c,ray,seed+1,slope,rk,250);c=rays(c,ray,seed+2,slope*.8,rk*.6,200)
    if name: bg_save(c,None,name)
    return c
def ground(l,base,amp,seed,col,rim=None):
    low=ridge(l.W,base,amp,seed,2.6);b=Big(l.W);b.poly([(x,low[x]) for x in range(l.W)]+[(l.W,VH),(0,VH)]);al=b.out();l.flat(col,al,seed)
    if rim: l.rim(al,rim,.6,0,2)
    return low
# ================= 第2ワールド =================
def beach_tiles():
    planks('tiles/real/beach_wall',((58,46,38),(92,74,58)),611,.82,moss=(52,70,58));soil('tiles/real/beach_rock',((122,100,74),(176,150,112)),621,stones=60,stone=((110,112,114),(150,148,140)),root=(120,104,80),roots=2,size=(3,10),speck=(226,214,190));cap('beach',631,(206,184,142));cap_grass('beach',631,(196,172,128),((186,162,118),(214,194,150)),(236,222,186),depth=7,blade=1.6)
def beach_bg():
    """あらしのあとの浜。雲のすき間から光がさし、海の上に しずんだ都の塔"""
    c=grad([(0,(70,96,122)),(.3,(118,146,162)),(.5,(190,202,196)),(.585,(232,226,204)),(.59,(92,140,150)),(.75,(58,112,130)),(1,(40,84,104))]).repeat(VW*E.D,1);yy,xx=grid(VW);hz=int(VH*.588)*E.D
    q=clouds(c,611,-.12,.5,(236,234,222),(74,92,112),(300,120),.5,1.8);q=clouds(q,617,.2,.62,(250,240,214),(120,140,152),(300,140),.1,4.);c[:hz]=q[:hz];s=c[:hz].copy();s=rays(np.concatenate([s,s]),(255,240,200),619,-.55,.42,170)[:hz];c[:hz]=s
    w=nz(VW,623,1.5,sx=3.,sy=.35);t=np.clip((yy-hz/E.D)/90,0,1);gl=np.exp(-((xx-300)/(34+110*t))**2);c[hz:]+=(w*(4+12*t)+gl*(26+w*34)*(1-t*.5))[hz:][...,None]*np.array((1.,.98,.86));bg_save(c,None,'beach_sky')
    l=Lay();b=Big(W2);r=np.random.RandomState(3)
    for x,h,w,rf in((180,40,9,16),(196,62,13,24),(216,48,10,18),(236,30,9,12),(640,52,12,20),(662,34,9,14)): spire(b,x,164,w,h,rf,False)
    for x,h in((160,14),(254,18),(610,16),(690,20)): b.rect(x,160-h,x+13,164)
    al=b.out()*(l.y<160);l.flat((138,160,166),al,624);b=Big(W2);rg=ridge(W2,166,30,626)
    b.poly([(x,rg[x]+60*(1-max(min(1,(x-385)/40,(545-x)/40),min(1,(x-770)/50,(950-x)/30),0))) for x in range(W2)]+[(W2,175),(0,175)]);b.poly([(430,164),(450,152),(486,151),(510,164)]);b.rect(462,96,474,156);b.rect(459,92,477,96);b.rect(463,82,473,92);b.poly([(460,82),(468,74),(476,82)]);al=b.out()*(l.y<163);l.flat((84,108,118),al,627);l.glow(468,87,26,(250,220,150),.6);l.dots([(466,85),(468,85),(470,85)],(255,246,200),2,4);l.save('beach_far')
    l=Lay();b=Big(W2)      # 難破船
    def ship(x,y,s,m=1):
        P=lambda a:[(x+u*s*m,y+v*s) for u,v in a];b.poly(P([(-78,-30),(-70,-34),(-40,-22),(30,-20),(70,-36),(92,-44),(84,-20),(66,6),(-58,8),(-74,-10)]));b.poly(P([(-80,-52),(-52,-48),(-46,-22),(-78,-28)]))
        for u,h,a in((-34,92,-.10),(16,104,-.16),(54,60,-.05)):
            tx=u+math.sin(a)*h*-1;b.poly(P([(u-2.2,-20),(u+2.2,-20),(tx+1,-20-h),(tx-1,-20-h)]))
            for f,wd in((.55,26),(.8,18)): cx=u+(tx-u)*f;cy=-20-h*f;b.poly(P([(cx-wd,cy+5),(cx+wd,cy-5),(cx+wd,cy-3.6),(cx-wd,cy+6.4)]));b.poly(P([(cx-wd+3,cy+5),(cx+wd*.4,cy),(cx+wd*.3,cy+16),(cx+2,cy+11),(cx-wd*.4,cy+22),(cx-wd+6,cy+14)]))
        for u in range(-60,60,11): b2.poly(P([(u,-14),(u+5,-14),(u+5,-9),(u,-9)]))
    b2=Big(W2);ship(300,246,1.15);ship(790,240,.8,-1);al=b.out();l.flat((44,46,54),al,631,5);l.rim(al,(170,170,150),.55,0,2);l.over(np.array((18,20,28),'f')*l.one,b2.out()*al)
    low=ground(l,254,14,633,(74,76,72),(150,146,124));b=Big(W2);r=np.random.RandomState(5)
    for x in(40,120,440,560,640,920):
        for q in range(4): u=x+r.uniform(-26,26);h=r.uniform(8,30);b.poly([(u-h*.9,260),(u-h*.4,256-h*.7),(u+h*.1,258-h),(u+h*.6,257-h*.5),(u+h,260)])
    al=b.out();l.flat((52,58,64),al,634,6);l.rim(al,(150,154,144),.6,0,2);l.rim(al,(110,116,112),.5);l.save('beach_near')
def coral_tiles():
    rockface('tiles/real/coral_wall',((34,58,78),(62,92,108)),641,.82,moss=(74,64,104));rockface('tiles/real/coral_rock',((64,84,104),(112,130,140)),651,1.,moss=(150,92,112),speck=(230,190,190));cap_grass('coral',661,(120,104,110),((58,112,104),(120,176,150)),(246,150,140),depth=7,blade=4)
def coral_bg():
    sea((16,72,104),(24,112,140),(10,48,78),641,(170,240,230),.5,.5,'coral_sky');l=Lay();r=np.random.RandomState(7)
    ground(l,196,60,643,(26,92,118));b=Big(W2);corals(b,range(10,960,46),214,(24,58),r,3);l.flat((30,96,122),b.out(),644);l.fog((30,110,136),220,40,.6,645);fish(l,646,12,60,190,(120,210,214),.55)
    ground(l,226,40,647,(20,66,92),(60,140,150))
    for k,col in enumerate(((150,74,104),(176,104,74),(98,74,142))):
        b=Big(W2);corals(b,range(20+k*36,960,108),240,(34,74),r,3);al=b.out();l.flat(tuple(int(v*.62+q*.38) for v,q in zip(col,(20,80,106))),al,648+k);l.rim(al,(190,190,190),.35,-1,1)
    l.fog((20,84,110),250,24,.6,652);l.save('coral_far')
    l=Lay();b=Big(W2);low=ridge(W2,250,40,655,2.4);top=ridge(W2,44,60,656,2.2);b.poly([(x,low[x]) for x in range(W2)]+[(W2,VH),(0,VH)]);b.poly([(x,top[x]-10) for x in range(W2)]+[(W2,-5),(0,-5)])
    for x in range(20,960,37): h=r.uniform(8,34);y=top[x]-11;b.poly([(x-5,y),(x+r.uniform(-1,1),y+h),(x+5,y)])
    al=b.out();l.flat((10,34,54),al,657);l.rim(al,(40,110,126),.6,0,2)
    for k,col in enumerate(((120,40,74),(140,72,44))):
        b=Big(W2);corals(b,(60+k*70,250+k*60,420+k*50,640+k*70,850+k*40),262,(60,110),r,4);al=b.out();l.flat(tuple(int(v*.6) for v in col),al,658+k);l.rim(al,(214,140,140),.4,-2,1)
    b=Big(W2);kelp(b,(20,34,190,206,360,540,556,740,756,940),266,(70,150),r,2.2);al=b.out();l.flat((10,52,50),al,661);l.rim(al,(60,150,120),.5);l.save('coral_near')
def town_tiles():
    c,_=stonewall('town',rowset(63,512,12,19),20,40,661,((44,66,72),(72,96,98)),.34,moss=(40,84,66),bright=.80,cracks=1.2);save(c,'tiles/real/town_wall');c,_=stonewall('town',rowset(65,512,16,28),24,58,671,((70,92,98),(108,130,130)),.32,moss=(58,110,84),bright=.98,cracks=1.2);save(c,'tiles/real/town_rock');cap_grass('town',681,(120,138,134),((44,96,74),(92,150,112)),(170,200,150),depth=7,blade=3)
def town_bg():
    """海の底の町。鐘の塔と、かたむいた家なみ"""
    sea((14,66,80),(26,108,116),(12,56,66),671,(180,244,220),.5,.45,'town_sky');l=Lay();r=np.random.RandomState(11)
    for base,sc,col,wc,hz in((214,1.1,(32,104,112),(24,80,90),(34,116,122)),(234,1.5,(22,80,88),(12,52,60),(26,98,104))):
        b=Big(W2);win=[];x=0
        while x<960: w=r.uniform(20,36)*sc;ruin(b,win,x,base+r.uniform(-2,4),w,r.uniform(22,62)*sc,r,sc);x+=w*r.uniform(.95,1.3)
        if sc<1.3: spire(b,214,base,20,96,34);spire(b,700,base,16,74,28)
        al=b.out();l.flat(col,al,673,4);l.rim(al,(110,190,180),.35,0,2);windows(l,win,wc,.9);r2=np.random.RandomState(5)
        for wx,wy,w,h in win:
            if r2.rand()<.07: windows(l,[(wx,wy,w,h)],(190,220,130));l.glow(wx+w/2,wy+h/2,9,(120,140,70),.5)
        l.fog(hz,base+14,26,.75,674)
    fish(l,676,14,40,170,(140,216,206),.6);ground(l,250,10,677,(16,60,66),(70,140,130));l.save('town_far')
    l=Lay();b=Big(W2);win=[]
    for x,w,h in((30,70,120),(250,60,90),(560,84,140),(800,64,96)): ruin(b,win,x,262,w,h,r,2.4)
    for x in(150,400,470,720,900):       # 街灯
        b.rect(x-1.4,150,x+1.4,262);b.rect(x-4,256,x+4,262);b.poly([(x,152),(x+14,146),(x+15,148),(x+1,156)]);b.poly([(x+10,148),(x+18,148),(x+16,160),(x+12,160)])
    al=b.out();l.flat((8,36,42),al,678,3);l.rim(al,(60,140,136),.5,0,2);l.rim(al,(40,100,100),.5);windows(l,win,(20,84,92),.55)
    for x in(150,470,900): l.glow(x+14,154,22,(170,190,100),.55);l.dots([(x+12,151)],(240,250,180),4,7)
    ground(l,262,10,679,(8,32,36),(50,110,100));b=Big(W2);kelp(b,(120,134,330,346,352,520,690,704,880),268,(60,130),r,2.);al=b.out();l.flat((8,46,40),al,680);l.rim(al,(70,150,110),.5);l.save('town_near')
def temple_tiles():
    c,_=stonewall('temple',rowset(73,512,26,36),44,92,711,((56,78,112),(88,114,144)),.18,moss=(60,108,112),bright=.80,cracks=.5);save(c,'tiles/real/temple_wall');c,_=stonewall('temple',rowset(75,512,24,40),44,100,721,((104,128,156),(152,174,190)),.2,moss=(96,146,140),bright=.96,cracks=.7);save(c,'tiles/real/temple_rock');cap('temple',731,(190,206,210))
def temple_bg():
    """海の神の大神殿。金の光と、大きな像"""
    c=sea((10,36,86),(24,82,140),(12,40,84),711,(200,236,255),.45,.4);yy,xx=grid(VW);d=np.hypot((xx-240)/150,(yy-150)/110);c+=np.array((190,170,110),'f')*np.exp(-d*d)[...,None]*.42;bg_save(c,None,'temple_sky');l=Lay();r=np.random.RandomState(13)
    def temple(b,x,base,s,n=7):
        b.rect(x-4*s,base-4*s,x+(n*13+4)*s,base+30);b.rect(x-8*s,base,x+(n*13+8)*s,base+30)
        for i in range(n+1): colon(b,x+(i*13)*s,base-4*s,52*s,5*s)
        b.rect(x-5*s,base-66*s,x+(n*13+5)*s,base-56*s);b.poly([(x-7*s,base-66*s),(x+n*6.5*s,base-90*s),(x+(n*13+7)*s,base-66*s)])
    b=Big(W2);temple(b,190,212,1.);temple(b,680,214,.8);al=b.out();l.flat((46,100,150),al,713);l.rim(al,(170,190,180),.4,0,2);l.fog((36,94,148),222,36,.6,714);fish(l,716,10,40,150,(150,200,230),.6)
    b=Big(W2);x,y,s=520,240,1.;b.poly([(x-22,y),(x-18,y-70),(x-26,y-104),(x-12,y-122),(x+12,y-122),(x+26,y-104),(x+18,y-70),(x+22,y)]);b.poly([(x-8,y-120),(x-10,y-136),(x-5,y-146),(x+5,y-146),(x+10,y-136),(x+8,y-120)]);b.poly([(x-9,y-138),(x-12,y-156),(x-5,y-149),(x,y-160),(x+5,y-149),(x+12,y-156),(x+9,y-138)])
    b.poly([(x+20,y-110),(x+34,y-96),(x+38,y-74),(x+33,y-72),(x+28,y-90),(x+14,y-98)]);b.rect(x+34,y-160,x+37,y);b.poly([(x+26,y-162),(x+28,y-178),(x+30,y-166),(x+34,y-166),(x+35.5,y-184),(x+37,y-166),(x+41,y-166),(x+43,y-178),(x+45,y-162)]);b.rect(x-34,y-10,x+44,y+30)
    for x,h,q in((40,70,0),(80,40,1),(120,86,0),(330,54,1),(420,92,0),(640,60,1),(820,90,0),(870,44,1),(920,76,0)): colon(b,x,242,h,10,q)
    al=b.out();l.flat((30,68,114),al,717,4);l.rim(al,(130,170,190),.45,0,2);l.rim(al,(110,140,150),.35);ground(l,246,12,718,(24,56,98),(90,140,170));l.save('temple_far')
    l=Lay();b=Big(W2)
    for x,q in((60,0),(300,1),(560,0),(800,0)): colon(b,x,262,150 if q else 230,26,q)
    for x in(180,440,690,900): h=r.uniform(14,28);b.poly([(x-40,264),(x-34,264-h),(x+20,262-h*1.3),(x+44,264)])
    al=b.out();fl=np.cos(l.x*2*math.pi/5.2)*5;l.over(np.array((14,34,68),'f')*l.one+(fl+nz(W2,719,1.8)*3)[...,None],al);l.rim(al,(90,140,180),.5,-2);l.rim(al,(100,150,180),.5,0,2);ground(l,262,8,720,(12,30,58),(70,120,150));b=Big(W2);kelp(b,(96,110,350,520,640,740,860),268,(50,110),r,2.);l.flat((10,44,62),b.out(),722);l.save('temple_near')
def abyss_tiles():
    rockface('tiles/real/abyss_wall',((22,28,48),(44,54,78)),741,.8,moss=(30,50,70));rockface('tiles/real/abyss_rock',((44,52,76),(80,92,116)),751,1.,moss=(40,84,104),speck=(90,230,230));cap_grass('abyss',761,(70,82,104),((40,60,84),(80,130,150)),(120,250,240),depth=6,blade=2.4)
def abyss_bg():
    """光のとどかない海の底。熱水の煙突、光るクラゲ、くじらの骨"""
    c=grad([(0,(4,10,26)),(.5,(6,22,44)),(1,(10,34,56))]).repeat(VW*E.D,1);r=np.random.RandomState(17)
    for _ in range(120): x,y=r.randint(VW),r.randint(VH);c[y*E.D,x*E.D]+=np.array((60,170,190))*r.uniform(.3,1.)
    bg_save(c,None,'abyss_sky');l=Lay();b=Big(W2);rg=ridge(W2,190,90,743,2.);b.poly([(x,rg[x]) for x in range(W2)]+[(W2,VH),(0,VH)]);al=b.out();l.flat((14,36,60),al,744);l.rim(al,(30,80,104),.5,0,2);l.fog((20,54,80),230,30,.6,745)
    b=Big(W2);ch=[(90,64),(130,40),(470,76),(505,46),(545,60),(820,70),(860,38)]
    for x,h in ch: b.poly([(x-14,246),(x-6,246-h*.6),(x-7,246-h),(x+6,246-h-3),(x+7,246-h*.5),(x+14,246)])
    al=b.out();l.flat((14,26,42),al,746,4)
    for x,h in ch:
        l.glow(x,244-h,20,(230,110,50),.75);k=np.clip((244-h-l.y)/110,0,1);q=np.exp(-((l.x-x-np.sin(l.y*.06+x)*7*k)/(5+22*k))**2)*(l.y<244-h)*(1-k)*.5*np.clip(1+.4*nz(W2,747,2.2),0,1.6);l.over(np.array((40,50,70),'f')*l.one+(1-k[...,None])*np.array((110,46,16)),q)
    for _ in range(16):       # クラゲ
        x,y,s=r.uniform(0,W2),r.uniform(30,190),r.uniform(4,10);col=((70,200,220),(170,90,220),(90,230,180))[r.randint(3)];b=Big(W2);b.poly([(x+math.cos(a)*s,y-math.sin(a)*s*.9) for a in np.linspace(0,math.pi,12)])
        for q in range(-2,3): b.poly([(x+q*s*.36-.4,y),(x+q*s*.36+math.sin(y+q)*2-.2,y+s*2.4),(x+q*s*.36+math.sin(y+q)*2+.2,y+s*2.4),(x+q*s*.36+.4,y)])
        l.over(np.array(col,'f')*l.one,b.out()*.62);l.glow(x,y,s*2.6,col,.4);l.A=np.maximum(l.A,np.exp(-(((l.x-x+W2/2)%W2-W2/2)**2+(l.y-y)**2)/(s*s*5))*.45)
    ground(l,248,14,748,(10,20,34),(30,70,90));l.save('abyss_far')
    l=Lay();b=Big(W2);low=ridge(W2,258,24,753,2.4);b.poly([(x,low[x]) for x in range(W2)]+[(W2,VH),(0,VH)])
    for x0 in(240,720):       # くじらの骨
        for i in range(8):
            h=(96-abs(i-3)*13);x=x0+i*20;pts=[(x+math.sin(t*2.6)*18,262-h*math.sin(t*1.75)*1.02) for t in np.linspace(0,1.45,14)]
            for (xa,ya),(xb,yb) in zip(pts,pts[1:]): b.poly([(xa-2,ya),(xa+2,ya),(xb+1.7,yb),(xb-1.7,yb)])
    al=b.out();l.flat((12,20,32),al,754,3);l.rim(al,(64,130,150),.6,0,2);l.rim(al,(40,90,110),.5)
    for _ in range(46):       # 光る管の生き物
        x=r.uniform(0,W2);y=low[int(x)]+2;h=r.uniform(8,30);b=Big(W2);b.poly([(x-1.2,y),(x-1+math.sin(x)*2,y-h),(x+1+math.sin(x)*2,y-h),(x+1.2,y)]);l.flat((40,70,84),b.out(),755);l.dots([(x+math.sin(x)*2-1,y-h-2)],(250,90,90) if r.rand()<.5 else (110,250,230),3,3);l.glow(x+math.sin(x)*2,y-h,6,(120,60,50),.5)
    l.save('abyss_near')
def seathrone_tiles():
    c,_=stonewall('seathrone',rowset(83,512,28,40),48,100,811,((50,62,112),(82,98,152)),.16,moss=(74,120,160),bright=.82,cracks=.3);save(c,'tiles/real/seathrone_wall');c,_=stonewall('seathrone',rowset(85,512,26,40),48,104,821,((96,112,160),(148,162,200)),.18,moss=(170,160,190),bright=.96,cracks=.4);save(c,'tiles/real/seathrone_rock');cap('seathrone',831,(214,204,170))
def seathrone_bg():
    """海の王の宮殿。貝の大屋根と、真珠の塔。上から月の光"""
    c=sea((22,30,92),(48,80,160),(24,38,96),811,(210,220,255),.55,.32);yy,xx=grid(VW);d=np.hypot((xx-240)/120,(yy+10)/120);c+=np.array((190,200,255),'f')*np.exp(-d*d)[...,None]*.6;bg_save(c,None,'seathrone_sky');l=Lay();r=np.random.RandomState(19)
    def palace(b,x,base,s,win):
        for i in range(9): a=math.pi*(i/8);q=math.pi/17;R0=74*s;b.poly([(x,base-50*s)]+[(x+math.cos(a+u)*R0*(1.05-abs(u/q)*.08),base-50*s-math.sin(a+u)*R0*(1.05-abs(u/q)*.08)) for u in np.linspace(-q,q,7)])
        b.rect(x-60*s,base-56*s,x+60*s,base+30)
        for dx,h,w in((-92,84,18),(-60,112,16),(46,112,16),(76,84,18)): b.rect(x+dx*s,base-h*s,x+(dx+w)*s,base+30);b.poly([(x+(dx+w/2+math.cos(t)*w*.72)*s,base-(h+math.sin(t)*w*.8)*s) for t in np.linspace(-.3,math.pi+.3,16)]);b.rect(x+(dx+w/2-.6)*s,base-(h+w*1.5)*s,x+(dx+w/2+.6)*s,base-h*s);win+=[(x+(dx+w/2-1.5)*s,base-(h-14-k*18)*s,3*s,7*s) for k in range(3)]
        win+=[(x+(k*13-3)*s,base-40*s,5*s,16*s) for k in range(-4,5)]
    b=Big(W2);win=[];palace(b,240,226,1.05,win);palace(b,720,228,.75,win);al=b.out();rad=np.arctan2(l.y-170,l.x-240);l.over(np.array((70,96,172),'f')*l.one+(np.cos(rad*16)*6*(l.y<175)+nz(W2,813,1.8)*3)[...,None],al);l.rim(al,(200,210,250),.5,0,2);windows(l,win,(255,226,160),.9)
    for x,y,w,h in win: l.glow(x+w/2,y+h/2,8,(150,120,70),.35)
    l.fog((60,84,164),236,24,.6,814);fish(l,816,10,30,150,(180,200,240),.55);b=Big(W2);corals(b,range(0,960,52),252,(20,46),r,3);al=b.out();l.flat((76,62,130),al,817);l.rim(al,(200,170,220),.4,0,1);ground(l,250,8,818,(40,50,108),(130,140,200));l.save('seathrone_far')
    l=Lay();b=Big(W2)
    for x in(40,280,520,760): colon(b,x,262,236,24);b.poly([(x+12,20),(x+60,-4),(x+108,-20),(x+12,-20)]);b.poly([(x-12,20),(x-60,-4),(x-108,-20),(x-12,-20)])
    al=b.out();tw=np.cos((l.x+l.y*.9)*2*math.pi/14)*7;l.over(np.array((26,32,78),'f')*l.one+(tw+nz(W2,819,1.8)*2)[...,None],al);l.rim(al,(140,150,220),.5,-2);b=Big(W2)
    for x in(40,280,520,760): b.rect(x-20,24,x+20,28);b.rect(x-18,252,x+18,255)
    l.over(np.array((190,160,96),'f')*l.one,b.out()*.8);ground(l,264,8,820,(20,26,64),(120,120,170));b=Big(W2);corals(b,(150,170,400,640,660,880),266,(30,64),r,3);al=b.out();l.flat((92,44,90),al,821);l.rim(al,(230,170,200),.5,0,1);l.save('seathrone_near')
# ================= 第3ワールド =================
def leaves(l,seed,spots,col,lit,dens=1.,size=(2.2,4.2),sun=(-.4,-.8)):
    """葉のかたまり。spots＝[(x,y,rx,ry)]。上と左が明るい"""
    r=np.random.RandomState(seed);k=3;im=Image.new('RGBA',(l.W*k,VH*k));d=ImageDraw.Draw(im);A=[]
    for x,y,rx,ry in spots:
        for _ in range(int(rx*ry*.16*dens)+4):
            a=r.uniform(0,2*math.pi);q=math.sqrt(r.rand());A.append((math.sin(a)*q,x+math.cos(a)*q*rx,y+math.sin(a)*q*ry,-(math.cos(a)*q*-sun[0]*-1+math.sin(a)*q*.9)))
    A.sort(key=lambda t:-t[0])
    for v,x,y,u in A:
        t=np.clip(.36+u*.42+r.uniform(-.16,.16),0,1);c=tuple(int(p*(1-t)+q*t) for p,q in zip(col,lit));s=r.uniform(*size);an=r.uniform(0,math.pi);dx,dy=math.cos(an)*s,math.sin(an)*s*.6
        for ox in(-l.W,0,l.W): d.polygon([((x+ox-dx)*k,(y-dy)*k),((x+ox+dy*.7)*k,(y-dx*.45)*k),((x+ox+dx)*k,(y+dy)*k),((x+ox-dy*.7)*k,(y+dx*.45)*k)],fill=c+(255,))
    a=np.asarray(im.resize((l.W*l.z,VH*l.z),Image.BOX),'f');al=a[...,3]/255;l.over(a[...,:3]/np.maximum(al,.02)[...,None]*1.,al)
def vines(b,seed,n,y0,hh,W=960,w=.7,leaf=True):
    r=np.random.RandomState(seed)
    for _ in range(n):
        x=r.uniform(0,W);h=r.uniform(*hh);y=y0;ph=r.uniform(0,6);m=int(h/3)
        for i in range(m):
            f=lambda t:x+math.sin(ph+t*3)*3*t
            b.poly([(f(i/m)-w,y+h*i/m),(f(i/m)+w,y+h*i/m),(f((i+1)/m)+w*.8,y+h*(i+1)/m),(f((i+1)/m)-w*.8,y+h*(i+1)/m)])
            if leaf and r.rand()<.55: q=f(i/m);sd=r.choice([-1,1]);yy=y+h*i/m;b.poly([(q,yy),(q+sd*3.6,yy+1),(q+sd*2,yy+4)])
def bigtrunk(b,x,w,r,y1=275):
    b.poly([(x-w*.5,-10),(x+w*.5,-10),(x+w*.52,150),(x+w*.7,225),(x+w*1.5,y1),(x-w*1.5,y1),(x-w*.7,225),(x-w*.52,150)])
def barkover(l,al,col,seed,k=1.,lit=None):
    n=l.n(seed,1.8,sx=.2,sy=2.4);g=1-np.abs(l.n(seed+1,1.8,sx=.3,sy=2.));l.over(np.array(col,'f')*(1+(n*.12-smooth(.7,1,g)*.3)*k)[...,None],al)
    if lit is not None: l.rim(al,lit,.6,-3);l.rim(al,lit,.35,-7)
def mushroom(l,x,y,h,w,cap_,stem,glow=None,seed=1,spots=True):
    """きのこ：ひだのある かさ、ほんのり光る すじ"""
    n=l.n(seed%997+7,1.9);cx=x+math.sin(seed)*w*.06;ch=w*(.40+.08*math.sin(seed*3));y1=y-h
    b=Big(l.W);b.poly([(x-w*.13,y+3),(x-w*.07,y-h*.45),(cx-w*.06,y1),(cx+w*.06,y1),(x+w*.06,y-h*.45),(x+w*.12,y+3)]);al=b.out();u=np.clip((l.x-x)/(w*.1),-1.2,1.2);l.over(np.array(stem,'f')*(.8-u*.3+np.sin(l.x*1.7)*.06+(n if l.z==1 else l.n(seed%997+8,1.7,sx=.3,sy=2.2))*.08-.35*np.exp(-np.maximum(l.y-y1,0)/(h*.12)))[...,None],al)
    b=Big(l.W);b.poly([(cx+math.cos(t)*w*.5,y1+math.sin(t)*w*.075) for t in np.linspace(0,6.3,30)]);al=b.out();g=.62+.38*np.cos(np.arctan2((l.y-y1)*6,l.x-cx)*34);l.over(np.array(glow if glow else stem,'f')*(.55*g+.12)[...,None],al)      # ひだ
    ed=[(cx+math.cos(t)*w*.5*(1+.02*math.sin(t*9+seed)),y1+w*.035*math.cos(t*2)-abs(math.sin(t))**.8*ch) for t in np.linspace(0,math.pi,36)]
    b=Big(l.W);b.poly(ed+[(cx-w*.25,y1-w*.02),(cx,y1-w*.035),(cx+w*.25,y1-w*.02)]);al=b.out();v=np.clip(.42+(y1-l.y)/ch*.55-(l.x-cx)/w*.55+n*.07,.05,1.15);l.over(np.array(cap_,'f')*(.30+.85*v)[...,None],al);l.rim(al,tuple(min(255,q*1.7) for q in cap_),.5,0,2)
    if spots:
        r=np.random.RandomState(seed);b=Big(l.W)
        for _ in range(int(6+w/5)): t=r.uniform(.2,math.pi-.2);q=r.uniform(.15,.93);sx_,sy_=cx+math.cos(t)*w*.5*q,y1-math.sin(t)*ch*q,;z=r.uniform(.008,.028)*w+.3;b.poly([(sx_+math.cos(a)*z,sy_+math.sin(a)*z*.6) for a in np.linspace(0,6.28,9)])
        l.over(np.array(glow if glow else (230,220,200),'f')*(.55+.4*v)[...,None],b.out()*al*.75)
    if glow: l.glow(cx,y1+w*.1,w*.55,tuple(q*.30 for q in glow),.8)
def swamp_tiles():
    rockface('tiles/real/swamp_wall',((38,48,36),(62,74,50)),911,.85,moss=(60,84,40));soil('tiles/real/swamp_rock',((44,42,28),(84,80,50)),921,stones=26,stone=((74,82,66),(112,118,92)),root=(66,60,36),roots=18,bright=.98,speck=(150,190,80));cap_grass('swamp',931,(56,58,34),((40,66,28),(104,136,48)),(176,196,80),depth=7,blade=6)
def swamp_bg():
    """緑の霧の沼。ねじれた木と、しずんだ祠"""
    c=grad([(0,(38,54,46)),(.4,(92,116,76)),(.62,(160,176,104)),(.78,(120,140,84)),(1,(52,70,48))]).repeat(VW*E.D,1);yy,xx=grid(VW);d=np.hypot((xx-150),(yy-96)*1.1);c+=np.array((190,200,110),'f')*(np.exp(-d/54)*.6)[...,None];m=smooth(17,15,d);c=c*(1-m[...,None])+np.array((232,236,176),'f')*m[...,None];c=clouds(c,911,-.1,.6,(168,182,112),(56,74,54),(150,100),.3,2.6);bg_save(c,None,'swamp_sky')
    l=Lay();trunks(l,913,range(0,960,30),236,((70,130),(1.6,3.2)),(112,134,86),dep=3);l.fog((150,170,102),220,36,.8,914);b=Big(W2);b.rect(500,190,560,250);b.poly([(494,190),(530,166),(566,190)]);b.rect(520,206,540,250);b.rect(470,214,480,250);b.rect(582,204,592,250);al=b.out();l.flat((74,94,62),al,915);trunks(l,917,range(20,960,74),246,((120,190),(4,7)),(70,92,56),(150,170,96),dep=4);l.fog((124,148,84),240,28,.75,918);l.save('swamp_far')
    l=Lay();b=Big(W2);r=np.random.RandomState(23)
    for x in(70,280,470,650,860):
        for q in(-1.3,-.6,.5,1.2): limb(b,x+q*24,272,-q*.5,70,5,r,0,.05)
        tree(b,x,218,r.uniform(190,230),r.uniform(8,12),r,4,.18,False) if E.D==1 else tree(b,x,252,r.uniform(220,262),r.uniform(8,12),r,4,.18)
    al=b.out();barkover(l,al,(28,38,26),919,1.,(98,124,62));b=Big(W2);vines(b,920,60,0,(20,110));l.flat((36,58,30),b.out(),921)
    w=smooth(244,248,l.y+np.sin(l.x*.05)*1.);l.over(np.array((58,74,38),'f')*(1+nz(W2,922,1.5,sx=3.,sy=.3)*.12)[...,None],w);b=Big(W2)
    for _ in range(260): x=r.uniform(0,W2);h=r.uniform(8,34);b.poly([(x-.8,262),(x+r.uniform(-5,5),256-h),(x+.8,262)])
    l.flat((44,62,30),b.out(),923);l.fog((132,160,80),246,14,.45,924);l.save('swamp_near')
def roots_tiles():
    woodface('tiles/real/roots_wall',((48,36,28),(84,64,46)),931,.84,moss=(58,72,40));soil('tiles/real/roots_rock',((56,40,28),(100,74,50)),941,stones=30,stone=((92,82,70),(126,114,96)),root=(122,92,60),roots=34,size=(4,11));cap_grass('roots',951,(70,52,36),((52,76,36),(108,140,62)),(160,220,130),depth=7,blade=4)
def roots_bg():
    """大樹の根の下の大空洞。根のあいだに、小さな人の村の明かり"""
    c=grad([(0,(62,50,34)),(.4,(94,74,46)),(.7,(64,48,34)),(1,(26,20,18))]).repeat(VW*E.D,1);c=rays(c,(230,200,130),941,.35,.75,230);c*=1+nz(VW,942,2.4)[...,None]*.08;bg_save(c,None,'roots_sky');l=Lay();r=np.random.RandomState(29)
    def rootset(n,w,col,lit,sd,dep=2,sp=.22):
        b=Big(W2)
        for i in range(n): limb(b,(i+.5)*960/n+r.uniform(-30,30),-12,math.pi+r.uniform(-.5,.5),r.uniform(240,340),w*r.uniform(.7,1.3),r,dep,.12,sp)
        al=b.out();barkover(l,al,col,sd,1.,lit);return al
    rootset(14,8,(88,70,46),(130,106,68),943);l.fog((110,88,54),200,60,.6,944);b=Big(W2);win=[];low=ridge(W2,226,30,945,2.4);b.poly([(x,low[x]) for x in range(W2)]+[(W2,VH),(0,VH)])
    for x in list(range(180,340,24))+list(range(640,800,24)):       # きのこの家
        y=low[x]+3;h=r.uniform(12,20);b.rect(x-6,y-h,x+6,y+6);b.poly([(x+math.cos(t)*12,y-h-math.sin(t)*11) for t in np.linspace(-.1,math.pi+.1,14)]);win+=[(x-2,y-h+4,3,4)]
    al=b.out();l.flat((52,40,30),al,946);l.rim(al,(140,116,70),.5,0,2);windows(l,win,(255,214,120))
    for x,y,w,h in win: l.glow(x+1,y+2,11,(150,104,44),.7)
    l.fog((84,64,40),246,22,.6,947);l.save('roots_far');l=Lay();rootset(5,20,(46,34,26),(104,80,52),948,1,.06);b=Big(W2);vines(b,949,70,0,(16,90),leaf=False,w=.5);l.flat((56,44,30),b.out(),950);ground(l,258,18,951,(24,18,15),(96,76,48))
    for _ in range(26): x=r.uniform(0,W2);mushroom(l,x,262,r.uniform(6,16),r.uniform(7,14),(96,150,110),(120,130,100),(150,240,170),int(x),False)
    l.A=np.maximum(l.A,0);l.save('roots_near')
def canopy_tiles():
    woodface('tiles/real/canopy_wall',((70,54,36),(112,88,58)),961,.86,moss=(74,104,46));woodface('tiles/real/canopy_rock',((86,64,42),(140,108,70)),971,1.,moss=(92,130,56),flat=True);cap_grass('canopy',981,(84,64,42),((56,108,40),(134,190,70)),(214,238,120),depth=8,blade=6)
def canopy_bg():
    """こずえの上の明るい昼。木から木へ、つり橋と木の上の家"""
    c=grad([(0,(96,164,206)),(.4,(158,206,212)),(.65,(214,232,196)),(1,(132,178,130))]).repeat(VW*E.D,1);c=clouds(c,961,.02,.6,(255,255,246),(150,190,204),(120,20),.1,2.4);c=rays(c,(255,250,200),963,-.6,.4,220);bg_save(c,None,'canopy_sky');l=Lay();r=np.random.RandomState(31)
    b=Big(W2);[bigtrunk(b,x,r.uniform(10,18),r) for x in range(20,960,56)];al=b.out();barkover(l,al,(136,172,150),964,.4);leaves(l,965,[(r.uniform(0,960),r.uniform(0,60),r.uniform(24,50),r.uniform(12,24)) for _ in range(46)]+[(x,r.uniform(236,268),46,22) for x in range(0,960,38)],(112,166,120),(178,216,150),.8);l.fog((186,216,180),170,80,.5,966)
    b=Big(W2);xs=(90,300,520,740,910);[bigtrunk(b,x,26,r) for x in xs];al=b.out();barkover(l,al,(92,100,72),967,1.,(170,176,120));b=Big(W2);win=[]
    for x,y in((300,150),(740,130)): b.rect(x-34,y,x+34,y+4);b.rect(x-22,y-24,x+22,y);b.poly([(x-30,y-22),(x,y-46),(x+30,y-22)]);b.poly([(x-30,y+4),(x-12,y+26),(x-8,y+26),(x-24,y+4)]);b.poly([(x+30,y+4),(x+12,y+26),(x+8,y+26),(x+24,y+4)]);win+=[(x-14,y-16,6,8),(x+8,y-16,6,8)]
    for xa,ya,xb,yb in((334,152,506,176),(534,176,706,134),(774,134,898,170),(104,176,266,154)):
        for i in range(24): t=i/24;u=(i+1)/24;f=lambda t:(xa+(xb-xa)*t,ya+(yb-ya)*t+18*math.sin(math.pi*t));(x0,y0),(x1,y1)=f(t),f(u);b.poly([(x0,y0),(x1,y1),(x1,y1+2.4),(x0,y0+2.4)]);b.poly([(x0,y0-10),(x1,y1-10),(x1,y1-9.3),(x0,y0-9.3)]);b.rect(x0,y0-10,x0+.7,y0)
    al=b.out();l.flat((82,66,46),al,968);l.rim(al,(210,190,130),.5,0,1);windows(l,win,(255,232,150));leaves(l,969,[(x+r.uniform(-50,50),r.uniform(-6,50),r.uniform(28,60),r.uniform(12,24)) for x in xs for _ in range(6)]+[(x,r.uniform(244,270),44,20) for x in range(0,960,34)],(58,112,58),(150,200,90),.9);l.save('canopy_far')
    l=Lay();b=Big(W2);[bigtrunk(b,x,44,r) for x in(170,640)];limb(b,170,120,1.2,170,9,r,2,.06,.3);limb(b,640,90,-1.2,180,9,r,2,.06,.3);al=b.out();barkover(l,al,(56,50,34),971,1.2,(150,148,84));leaves(l,972,[(x,r.uniform(-8,26),r.uniform(26,56),r.uniform(12,24)) for x in range(0,960,44)]+[(x,r.uniform(254,274),40,18) for x in range(0,960,30)]+[(300,120,34,16),(330,100,26,14),(500,80,34,16),(470,96,24,12)],(26,70,34),(116,172,60));b=Big(W2);vines(b,973,34,10,(30,120));l.flat((44,92,40),b.out(),974);l.save('canopy_near')
def hollow_tiles():
    woodface('tiles/real/hollow_wall',((78,50,28),(128,86,46)),981,.84,deep=1.2);woodface('tiles/real/hollow_rock',((96,66,38),(152,108,62)),991,1.,moss=(120,110,50));cap_grass('hollow',1001,(104,72,42),((92,84,36),(160,144,62)),(236,204,110),depth=6,blade=3)
def hollow_bg():
    """大樹のうろの中。はるか上のあなから光がさし、こはくがかがやく"""
    c=grad([(0,(196,140,66)),(.35,(136,88,42)),(.7,(80,50,28)),(1,(40,24,18))]).repeat(VW*E.D,1);n=nz(VW,981,1.8,sx=.2,sy=2.4);c*=(1+n*.13)[...,None];yy,xx=grid(VW);d=np.hypot((xx-240)/110,(yy+6)/90);c+=np.array((255,220,130),'f')*np.exp(-d*d)[...,None]*.8;c=rays(c,(255,220,140),983,.3,.5,250);bg_save(c,None,'hollow_sky');l=Lay();r=np.random.RandomState(37)
    b=Big(W2);b2=Big(W2)
    for x in range(0,960,120):      # アーチの年輪のかべ
        for k in range(20): t0,t1=math.pi*k/20,math.pi*(k+1)/20;f=lambda t,R:(x+60+math.cos(t)*R*.8,250-math.sin(t)*R*2.1);b.poly([f(t0,72),f(t1,72),f(t1,60),f(t0,60)])
        b.rect(x-4,240,x+14,VH)
    al=b.out();barkover(l,al,(104,68,36),984,1.,(214,160,80));l.fog((140,92,46),220,50,.5,985)
    for _ in range(18):       # こはく
        x,y,s=r.uniform(0,W2),r.uniform(40,230),r.uniform(3,9);b=Big(W2);b.poly([(x+math.cos(a)*s*.75,y+math.sin(a)*s*(1.2 if math.sin(a)>0 else 1)) for a in np.linspace(0,6.28,14)]);v=np.clip(1.1-np.hypot(l.x-x+s*.3,l.y-y+s*.3)/s*.6,.3,1.2);l.over(np.array((255,176,54),'f')*v[...,None],b.out());l.glow(x,y,s*3,(190,110,30),.6);l.A=np.maximum(l.A,np.exp(-((l.x-x)**2+(l.y-y)**2)/(s*s*6))*.4)
    b=Big(W2);win=[]
    for k in range(60): x=k*16;y=214-24*math.sin(k*.42);b.rect(x,y,x+17,y+3);b.rect(x,y-9,x+1,y);b.rect(x,y-9,x+17,y-8.2)
    al=b.out();l.flat((58,36,22),al,986);l.rim(al,(230,180,96),.6,0,1);l.save('hollow_far');l=Lay();b=Big(W2);[bigtrunk(b,x,34,r) for x in(120,420,700,900)]
    for x in(120,420,700,900): limb(b,x,60,1.1,110,9,r,1,.08,.3);limb(b,x,40,-1.1,120,9,r,1,.08,.3)
    al=b.out();barkover(l,al,(48,29,19),987,1.3,(190,130,62));b=Big(W2);vines(b,988,44,0,(20,110),leaf=False,w=.6);l.flat((66,42,24),b.out(),989);ground(l,262,12,990,(36,22,16),(170,120,60))
    for x,y in((60,118),(260,86),(560,130),(800,96)): b=Big(W2);b.rect(x-.4,0,x+.4,y-8);b.poly([(x-4,y-8),(x+4,y-8),(x+5,y+5),(x-5,y+5)]);l.flat((40,26,18),b.out(),991);l.dots([(x-3,y-5)],(255,220,120),6,8);l.glow(x,y,26,(180,120,44),.8);l.A=np.maximum(l.A,np.exp(-((l.x-x)**2+(l.y-y)**2)/700)*.35)
    l.save('hollow_near')
def mush_tiles():
    rockface('tiles/real/mush_wall',((44,34,66),(74,58,100)),1011,.85,moss=(40,84,96));soil('tiles/real/mush_rock',((50,36,68),(92,70,114)),1021,stones=34,stone=((84,78,116),(120,112,150)),root=(110,96,150),roots=16,speck=(110,240,220));cap_grass('mush',1031,(70,52,92),((36,96,104),(80,176,164)),(170,255,220),depth=7,blade=3)
def mush_bg():
    """夜の谷。山のように大きな、光るきのこ"""
    c=grad([(0,(14,10,38)),(.45,(40,28,82)),(.75,(76,60,130)),(1,(36,30,72))]).repeat(VW*E.D,1);r=np.random.RandomState(41)
    for _ in range(150): x,y=r.randint(VW),r.randint(170);c[y*E.D,x*E.D]+=r.uniform(40,150)
    yy,xx=grid(VW);n=nz(VW,1011,2.4,sx=.7);band=np.exp(-((yy-74+30*np.sin(xx*2*math.pi/480+.6))/34.)**2);c+=(band*np.clip(.5+n*.5,0,2))[...,None]*np.array((70,56,120));bg_save(c,None,'mush_sky');l=Lay()
    for x,h,w in((60,96,110),(210,140,150),(400,90,100),(560,130,140),(730,100,110),(890,126,130)): mushroom(l,x,250,h,w,(74,62,140),(66,58,120),(110,130,230),x)
    l.fog((74,62,136),216,44,.7,1014)
    for x,h,w in((130,80,80),(310,112,104),(480,70,74),(650,96,90),(820,74,76),(950,60,60)): mushroom(l,x,254,h,w,(60,96,150),(74,74,130),(110,230,230),x)
    l.fog((64,60,130),246,20,.6,1015);l.save('mush_far');l=Lay()
    for x,h,w in((20,190,150),(340,150,120),(620,204,170),(860,140,110)): mushroom(l,x,268,h,w,(84,34,96),(52,36,78),(240,120,220),x)
    ground(l,258,16,1016,(22,16,42),(90,80,150))
    for _ in range(44): x=r.uniform(0,W2);mushroom(l,x,262,r.uniform(6,24),r.uniform(8,20),((50,110,130),(120,50,110),(60,80,150))[r.randint(3)],(110,110,160),((120,250,230),(250,140,220),(140,170,255))[r.randint(3)],int(x*7)%9999,False)
    l.save('mush_near')
def crown_tiles():
    woodface('tiles/real/crown_wall',((112,96,78),(160,140,112)),1041,.88,moss=(110,130,70));woodface('tiles/real/crown_rock',((120,100,78),(176,152,118)),1051,1.,moss=(120,150,76),flat=True);cap_grass('crown',1061,(110,90,66),((90,140,56),(178,214,96)),(255,226,190),depth=8,blade=6)
def crown_bg():
    """雲の上の朝。世界樹の枝と花、雲の海にうかぶ島"""
    c=grad([(0,(84,122,196)),(.3,(150,170,218)),(.52,(244,198,190)),(.64,(255,226,186)),(.8,(240,190,190)),(1,(196,160,196))]).repeat(VW*E.D,1);yy,xx=grid(VW);d=np.hypot((xx-330),(yy-158)*1.1);c+=np.array((255,230,170),'f')*(np.exp(-d/60)*.5)[...,None];m=smooth(16,14.4,d);c=c*(1-m[...,None])+np.array((255,252,232),'f')*m[...,None];c=clouds(c,1041,.02,.5,(255,232,214),(160,160,206),(330,158),.05,2.6);bg_save(c,None,'crown_sky');l=Lay();r=np.random.RandomState(43)
    def cloudsea(y,col,lit,sd,amp):      # 雲の海：もくもくの山を、奥から手前へ重ねる
        for q in range(3):
            y0=y-amp*.5+q*amp*.55;xs=l.x[0];bx=fbm(4,l.x.shape[1],sd+q*7,2.6)[0];top=y0-bx*amp*.62;wx=l.n(sd+q*7+1,2.6)*5;hh=np.zeros_like(l.x)
            for o,(lam,a) in enumerate(((64.,1.),(30.,.62),(14.,.34),(6.5,.17),(3.2,.08))):      # まるい こぶ（大きい物から小さい物まで）
                nn=max(1,round(W2/lam));u=(l.x+wx)*nn/W2;v=(l.y+l.n(sd+q*7+20,2.6)*4)/lam*1.25;cx,cy=np.floor(u),np.floor(v);best=np.zeros_like(u)
                rr=np.random.RandomState(sd+q*31+o);T=rr.rand(3,nn,97).astype('f')
                for di in(-1,0,1):
                    for dj in(-1,0,1): ci=((cx+di)%nn).astype('i');cj=((cy+dj)%97).astype('i');best=np.maximum(best,1-np.hypot(u-cx-di-.25-.5*T[0,ci,cj],v-cy-dj-.25-.5*T[1,ci,cj])*(1.05+.3*T[2,ci,cj]))
                hh+=np.sqrt(np.clip(best,0,1))*a
            hh/=2.21;d=l.y-top[None];al=smooth(-.01,.03,hh-.52+d/amp*.45);b2=blur(hh.astype('f'),1.2*l.z);gy=np.roll(b2,-2,0)-np.roll(b2,2,0);gx=np.roll(b2,-2,1)-np.roll(b2,2,1)
            v=np.clip(.60+gy*6.5+gx*3.6+(hh-.55)*1.3-np.clip(d/amp,0,2.4)*.13+l.n(sd+q,2.2)*.025,0,1)[...,None];l.over(np.array(col,'f')*(1-v)+np.array(lit,'f')*v,al)
    for x,y,s in((210,150,1.),(720,132,.8)):        # うかぶ島と城
        b=Big(W2);b.poly([(x-50*s,y),(x+52*s,y-2),(x+30*s,y+18*s),(x+8*s,y+50*s),(x-14*s,y+30*s),(x-34*s,y+14*s)]);[(b.rect(x+a*s,y-h*s,x+(a+w)*s,y+1),b.rect(x+(a-1)*s,y-h*s,x+(a+w+1)*s,y-(h-2)*s),b.poly([(x+(a-2)*s,y-h*s),(x+(a+w/2)*s,y-(h+t)*s),(x+(a+w+2)*s,y-h*s)]),b.rect(x+(a+w/2-.3)*s,y-(h+t+5)*s,x+(a+w/2+.4)*s,y-(h+t)*s)) for a,w,h,t in((-32,7,16,9),(-20,10,26,14),(-8,8,18,0),(0,14,42,20),(14,8,18,0),(22,9,22,12),(34,6,13,8))];b.rect(x-38*s,y-8*s,x+42*s,y+1);[b.rect(x+q*s,y-10*s,x+(q+2)*s,y-8*s) for q in range(-38,42,4)];b.poly([(x-22*s,y+20*s),(x-16*s,y+48*s),(x-9*s,y+22*s)]);b.poly([(x+16*s,y+14*s),(x+23*s,y+34*s),(x+28*s,y+12*s)]);al=b.out();l.flat((150,140,184),al,1043);l.rim(al,(255,226,206),.6,-2);windows(l,[(x+a*s,y-h*s,2*s,4*s) for a,h in((-16,18),(6,34),(6,22),(25,15))],(255,236,190),.9)
    cloudsea(206,(188,166,206),(255,232,220),1044,20);cloudsea(236,(170,152,204),(255,240,228),1045,20);l.save('crown_far');l=Lay();b=Big(W2);limb(b,-40,300,.8,330,15,r,2,.06,.28);limb(b,560,-14,2.3,190,11,r,2,.07,.3);limb(b,985,-20,-2.2,250,12,r,2,.06,.28);al=b.out();barkover(l,al,(104,84,80),1047,1.,(236,196,166))
    ys,xs=np.where(al>.9);p=[(xs[i]/E.D,ys[i]/E.D) for i in r.randint(0,len(xs),70)];leaves(l,1048,[(x,y-6,r.uniform(12,26),r.uniform(8,15)) for x,y in p[:44]],(74,122,70),(196,220,120));leaves(l,1049,[(x,y-8,r.uniform(9,18),r.uniform(6,11)) for x,y in p[44:]],(206,120,150),(255,222,226),size=(1.6,3.));cloudsea(256,(206,184,214),(255,246,238),1050,12);l.save('crown_near')
HD=None      # None＝ぜんぶ      # 2倍の細かさで描くステージ（.ctex になる）
def hd(on):
    global K
    E.fine(2 if on else 1);K=E.K
if __name__=='__main__':
    for n in sys.argv[1:]: hd(HD is None or n.split('_')[0] in HD);globals()[n]()
