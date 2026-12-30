"""自然のステージの、リアルな地面と遠景（ステージ担当）。石のステージの道具 env_real.py を使う。
使い方：python3 tools/art/env_nature.py forest_tiles forest_bg"""
import sys,math,numpy as np
from PIL import Image,ImageDraw
import env_real as E
from env_real import fbm,blur,smooth,light,down,save,mixc,grad,bg_save,clouds,Big,ridge,town,tower,spire,peak,K,VW,VH,R,stonewall,rowset,cap
from env_real import masonry
W2=960
def soil(name,base,seed,stones=26,stone=((96,94,92),(132,128,120)),root=(70,50,36),roots=9,bright=1.,layer=.5,size=(5,15),speck=None,W=512,H=512):
    """土の断面：地層のうねり、うまった石、のびる根。base＝(暗い土, 明るい土)"""
    h,w=H*K,W*K;yy,xx=np.mgrid[0:h,0:w].astype('f')/K;r=np.random.RandomState(seed)
    n1=fbm(h,w,seed,2.1);n2=fbm(h,w,seed+1,1.2,lo=14);n3=fbm(h,w,seed+2,2.8,sx=.5,sy=1.6);clod=np.abs(fbm(h,w,seed+3,1.7,lo=6))
    hm=n1*.7+n2*.28+(1-smooth(0,.25,clod))*-1.1+n3*.6
    t=np.clip(.5+.28*np.sin((yy+n3*9)*2*math.pi*6/H)*layer+n1*.16+n3*.12,0,1)[...,None];col=np.array(base[0],'f')*(1-t)+np.array(base[1],'f')*t
    for i in range(stones):        # うまった石
        cx,cy=r.uniform(0,W),r.uniform(0,H);a,b=r.uniform(*size),r.uniform(*size)*.72;th=r.uniform(-.6,.6);dx=(xx-cx+W/2)%W-W/2;dy=(yy-cy+H/2)%H-H/2
        q=(np.abs(dx)<a*1.7)&(np.abs(dy)<a*1.7);dx,dy=dx[q],dy[q];u=(dx*math.cos(th)+dy*math.sin(th))/a;v=(-dx*math.sin(th)+dy*math.cos(th))/b;p=r.uniform(2.2,3.4)
        d=1-(np.abs(u)**p+np.abs(v)**p)**(1/p)+n1[q]*.05;m=smooth(0,.08,d);k=r.rand();sc=np.array(stone[0],'f')*(1-k)+np.array(stone[1],'f')*k
        hm[q]=hm[q]*(1-m)+m*(smooth(0,.5,d)*min(a,b)*.55+n2[q]*.18+n1[q]*.3+1);col[q]=col[q]*(1-m[:,None])+sc*m[:,None];g=smooth(-.16,0,d)*(1-m);col[q]*=(1-.5*g)[:,None]
    im=Image.new('L',(w,h));dr=ImageDraw.Draw(im)
    for i in range(roots):         # 根
        x,y=r.uniform(0,W),r.uniform(0,H);a=r.uniform(.6,2.5);ww=r.uniform(1.2,3.);L=int(r.uniform(60,190))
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
    a=np.asarray(im,'f');A=a[...,3:]/255;c=(a[...,:3]*A).reshape(H,k,W,k,3).mean((1,3));al=A[...,0].reshape(H,k,W,k).mean((1,3));c=c/np.maximum(al,.01)[...,None];al=np.where(al>.5,1,al*(np.arange(H)[:,None]>4))
    Image.fromarray(np.dstack([np.round(c.clip(0,255)/6)*6,al*255]).clip(0,255).astype('uint8')).save('%s/tiles/real/%s_cap.png'%(R,name),optimize=True)
class Lay:       # 遠景の重ね紙
    def __init__(s,W=W2): s.W=W;s.C=np.zeros((VH,W,3),'f');s.A=np.zeros((VH,W),'f');s.y,s.x=np.mgrid[0:VH,0:W].astype('f');s.one=np.ones((VH,W,1),'f')
    def over(s,col,al): al=np.clip(al,0,1);s.C=s.C*(1-al[...,None])+np.array(col,'f')*al[...,None];s.A=s.A+(1-s.A)*al
    def flat(s,col,al,seed=1,rough=3.): s.over(np.array(col,'f')*s.one+(fbm(VH,s.W,seed,1.8)*rough)[...,None],al)
    def fog(s,col,y,h,k,seed=1,only=True): s.over(np.array(col,'f')*s.one,np.clip(np.exp(-((s.y-y)/h)**2)*k*np.clip(1+.5*fbm(VH,s.W,seed,2.6,sx=.4,sy=2.),0,1.6),0,.95)*(s.A if only else 1))
    def rim(s,al,col,k=1.,dx=-2,dy=0): e=np.clip(al-np.roll(np.roll(al,dx,1),dy,0),0,1);s.over(np.array(col,'f')*s.one,e*k*al)
    def dots(s,pts,col,w=1,h=2):
        for x,y in pts:
            x,y=int(x)%s.W,int(y)
            if 0<=y<VH-h: s.C[y:y+h,x:x+w]=col
    def glow(s,x,y,rad,col,k=1.,add=True):
        dx=(s.x-x+s.W/2)%s.W-s.W/2;q=np.exp(-(dx*dx+(s.y-y)**2)/(rad*rad))*k;s.C=s.C+np.array(col,'f')*q[...,None]
    def save(s,name): bg_save(s.C,s.A,name)
def limb(b,x,y,a,L,w,r,dep,curl=.22,split=.30,up=.0):
    """枝：くねりながら細くなり、わかれる"""
    n=max(3,int(L/3));px,py=x,y
    for i in range(n):
        t=i/n;q=w*(1-t*.72);a+=r.normal(0,curl)-up*math.sin(a-0)*.1;nx,ny=px+math.sin(a)*L/n,py-math.cos(a)*L/n;q2=w*(1-(i+1)/n*.72);c,s=math.cos(a),math.sin(a)
        b.poly([(px-c*q,py-s*q),(px+c*q,py+s*q),(nx+c*q2,ny+s*q2),(nx-c*q2,ny-s*q2)]);px,py=nx,ny
        if dep>0 and t>.25 and r.rand()<split: sd=r.choice([-1,1]);limb(b,px,py,a+sd*r.uniform(.45,1.1),L*r.uniform(.35,.62)*(1-t*.4),q2*.62,r,dep-1,curl*1.15,split)
    if dep>0:
        for sd in(-1,1): limb(b,px,py,a+sd*r.uniform(.2,.6),L*r.uniform(.4,.6),w*.27,r,dep-1,curl*1.15,split)
def tree(b,x,base,h,w,r,dep=3,lean=.12,roots=True):
    if roots:
        for sd in(-1,1): b.poly([(x-w*.6*sd,base-h*.16),(x+w*sd,base-h*.10),(x+w*2.5*sd,base+4),(x-w*sd,base+4)])
    limb(b,x,base,r.uniform(-lean,lean),h*.62,w,r,dep,.07,.42)
def trunks(l,seed,xs,base,hw,col,rim=None,dep=3,rough=3.):
    r=np.random.RandomState(seed);b=Big(l.W)
    for x in xs: tree(b,x+r.uniform(-9,9),base+r.uniform(-3,5),r.uniform(*hw[0]),r.uniform(*hw[1]),r,dep)
    al=b.out();l.over(np.array(col,'f')*l.one+(fbm(VH,l.W,seed+40,1.6,sx=1.6,sy=.35)*rough)[...,None],al)
    if rim is not None: l.rim(al,rim,.5)
    return al
def rays(c,col,seed,slope=.45,k=.25,y1=230,width=1.):      # 木もれ日・海の中の光のすじ
    yy,xx=np.mgrid[0:c.shape[0],0:c.shape[1]].astype('f');n=fbm(4,c.shape[1],seed,1.5)[0];u=((xx+yy*slope)*1.)%c.shape[1];v=np.interp(u.ravel(),np.arange(c.shape[1]),n).reshape(u.shape);m=smooth(.2,1.7,v)*np.clip(1-yy/y1,0,1)*k
    return c+np.array(col,'f')*m[...,None]
# ================= 1 枯れ森と墓地 =================
def forest_tiles():
    c,_=stonewall('forest',rowset(53,512,12,22),18,44,511,((62,60,60),(92,86,80)),.4,moss=(54,70,46),bright=.76,cracks=.9);save(c,'tiles/real/forest_wall')
    soil('tiles/real/forest_rock',((62,46,36),(108,82,60)),541,stones=46,roots=13,bright=.98,size=(5,14))
    cap_grass('forest',571,(74,58,42),((52,60,34),(118,118,60)),(182,160,84))
def forest_bg():
    """夜明けの霧の森。木のあいだに、遠くの暗いお城が見える"""
    c=grad([(0,(46,52,82)),(.28,(104,96,124)),(.5,(190,146,134)),(.66,(240,196,146)),(.76,(214,176,150)),(1,(120,112,120))]).repeat(VW,1);yy,xx=np.mgrid[0:VH,0:VW].astype('f')
    d=np.hypot((xx-300+240)%480-240,(yy-150)*1.1);c+=np.array((255,206,140),'f')*(np.exp(-d/60)*.55)[...,None];m=smooth(13,11.5,d);c=c*(1-m[...,None])+np.array((255,240,206),'f')*m[...,None]
    c=clouds(c,521,-.1,.44,(236,176,150),(70,68,98),(300,150),.25,2.);c=clouds(c,527,.3,.62,(255,214,166),(150,122,134),(300,150),-.05,4.);bg_save(c,None,'forest_sky')
    l=Lay();rg=ridge(W2,186,44,502)[None];l.flat((150,128,138),l.y-rg+.5,503);b=Big(W2);g=lambda x:float(rg[0][int(x)%W2])
    for x,h,w,rf in((214,44,8,20),(226,64,10,26),(240,50,16,0),(262,36,8,18)):
        tower(b,x,g(238)+6,w,h,rf,rf==0)
    b.rect(214,g(238)-22,270,g(238)+20);al=b.out();l.flat((128,108,124),al,504);l.dots([(231,g(238)-40),(246,g(238)-30),(218,g(238)-24)],(255,226,160))
    l.fog((232,190,160),214,30,.8,505)
    trunks(l,511,range(0,960,24),238,((60,110),(1.4,2.6)),(142,120,128),dep=3);l.fog((226,188,162),222,34,.75,506)
    trunks(l,517,range(12,960,42),246,((100,170),(2.6,4.4)),(104,90,104),(210,160,136),dep=4);l.fog((206,172,156),240,26,.7,507)
    r=np.random.RandomState(4);b=Big(W2);low=ridge(W2,248,14,508,3.);b.poly([(x,low[x]) for x in range(W2)]+[(W2,VH),(0,VH)])
    for x in list(range(330,470,17))+list(range(800,930,19)):       # 遠くの墓地
        y=low[x%W2]+2;h=r.uniform(8,15);w=r.uniform(3,5)
        if r.rand()<.45: b.rect(x-.8,y-h-4,x+.8,y);b.rect(x-3.4,y-h,x+3.4,y-h+1.8)
        else: b.rect(x-w,y-h,x+w,y);b.poly([(x-w,y-h),(x-w*.6,y-h-3),(x+w*.6,y-h-3),(x+w,y-h)])
    al=b.out();l.flat((78,70,84),al,509);l.rim(al,(200,150,124),.5,0,2);l.save('forest_far')
    l=Lay();trunks(l,531,(50,170,380,520,700,870),268,((190,250),(6,10)),(44,40,54),(160,116,104),dep=4,rough=4.);b=Big(W2);low=ridge(W2,262,16,533,2.4);b.poly([(x,low[x]) for x in range(W2)]+[(W2,VH),(0,VH)])
    r=np.random.RandomState(9)
    for i in range(420):
        x=r.uniform(0,W2);y=low[int(x)]+1;h=r.uniform(4,12);dx=r.uniform(-4,4);b.poly([(x-.6,y),(x+dx,y-h),(x+.6,y)])
    for x0 in(300,680):         # こわれた鉄のさく
        for x in range(x0,x0+90,7):
            if r.rand()<.85: y=low[x%W2]+3;h=r.uniform(20,25);b.rect(x-.6,y-h,x+.6,y);b.poly([(x-1.6,y-h),(x,y-h-4),(x+1.6,y-h)])
        b.poly([(x0-3,low[x0]-13),(x0+90,low[(x0+90)%W2]-13),(x0+90,low[(x0+90)%W2]-11.6),(x0-3,low[x0]-11.6)])
    al=b.out();l.flat((34,31,42),al,534);l.rim(al,(130,96,90),.5,0,2);l.fog((150,130,136),262,16,.35,535);l.save('forest_near')
if __name__=='__main__':
    for n in sys.argv[1:]: globals()[n]()
