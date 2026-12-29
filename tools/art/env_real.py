"""リアルな景色を描く道具（ステージ担当）。python3 tools/art/env_real.py [お城なら castle]
作る物：
  assets/tiles/real/◯◯_wall.png  … 奥の壁（512×512、つなぎ目なし）
  assets/tiles/real/◯◯_rock.png  … 地面と壁の中身（512×512、つなぎ目なし）
  assets/tiles/real/◯◯_cap.png   … 床の上の面（512×16）
  assets/background/◯◯_sky.png・_far.png・_near.png … 遠景
石の絵は1マスずつではなく、大きな1枚を世界の位置に合わせて貼る（assets/shaders/terrain.gdshader）ので、同じ模様がならばない。"""
import os,sys,math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets')
os.makedirs(R+'/tiles/real',exist_ok=True)
def fbm(h,w,seed,beta=1.8,sx=1.,sy=1.,lo=0.):
    """つなぎ目のない雑音（平均0・ばらつき1）。sx・sy を大きくすると、その向きにのびる。lo＝大きな波を消す"""
    r=np.random.RandomState(seed);f=np.fft.rfft2(r.randn(h,w));ky=np.fft.fftfreq(h)[:,None]*h*sy;kx=np.fft.rfftfreq(w)[None]*w*sx
    k=np.sqrt(kx**2+ky**2);k[0,0]=1;a=k**(-beta/2);a[k<lo]=0;a[0,0]=0
    n=np.fft.irfft2(f*a,(h,w));return ((n-n.mean())/n.std()).astype('f')
def blur(a,s):      # つなぎ目のないぼかし
    h,w=a.shape;ky=np.fft.fftfreq(h)[:,None];kx=np.fft.rfftfreq(w)[None]
    return np.fft.irfft2(np.fft.rfft2(a)*np.exp(-2*(math.pi*s)**2*(kx**2+ky**2)),(h,w)).astype('f')
def smooth(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
K=2     # 何倍で描いてから縮めるか
def masonry(W,H,rows,wmin,wmax,seed,bev=2.4,gap=.7,wob=.8,broken=.0):
    """石積み。rows＝段の高さのならび（合計がH）。返すのは 高さ・石の番号・目地"""
    r=np.random.RandomState(seed);h,w=H*K,W*K
    yy,xx=np.mgrid[0:h,0:w].astype('f')/K
    yy=yy+fbm(h,w,seed+1,2.4)*wob;xx=xx+fbm(h,w,seed+2,2.4)*wob
    yy%=H;xx%=W;D=np.zeros((h,w),'f');ID=np.zeros((h,w),'i');n=1;y=0
    for rh in rows:
        m=(yy>=y)&(yy<y+rh);xs=[r.uniform(0,wmax)];
        while xs[-1]<xs[0]+W-wmin*1.3: xs.append(xs[-1]+r.uniform(wmin,wmax))
        k=(W)/(xs[-1]-xs[0]) if xs[-1]-xs[0]>W-wmin*.6 else 1
        xs=[xs[0]+(x-xs[0])*k for x in xs]
        if xs[-1]<xs[0]+W-1: xs.append(xs[0]+W)
        for a,b in zip(xs,xs[1:]):
            u=(xx-a)%W;q=m&(u<b-a);d=np.minimum(np.minimum(u,b-a-u),np.minimum(yy-y,y+rh-yy))
            D[q]=d[q];ID[q]=n;n+=1
        y+=rh
    return D,ID,n
def rnd(ID,n,seed): return np.random.RandomState(seed).rand(n+1).astype('f')[ID]
def light(hm,k=1.,lx=-.45,ly=-.75,lz=.62):
    gx=(np.roll(hm,-1,1)-np.roll(hm,1,1))*.5*K*k;gy=(np.roll(hm,-1,0)-np.roll(hm,1,0))*.5*K*k
    nz=1/np.sqrt(gx*gx+gy*gy+1);return np.clip((-gx*lx-gy*ly+lz)*nz,0,1.4)
def down(c):
    h,w=c.shape[:2];return c.reshape(h//K,K,w//K,K,-1).mean((1,3))
def save(c,name,step=6):
    c=np.round(np.clip(c,0,255)/step)*step
    Image.fromarray(np.clip(c,0,255).astype('uint8')).save('%s/%s.png'%(R,name),optimize=True)
def mixc(c,col,m): return c*(1-m[...,None])+np.array(col,'f')*m[...,None]
def stonewall(name,rows,wmin,wmax,seed,base,vary,moss=None,bright=1.,big=0.,cracks=.5,W=512,H=512):
    D,ID,n=masonry(W,H,rows,wmin,wmax,seed);h,w=D.shape
    f1=fbm(h,w,seed+5,1.6);f2=fbm(h,w,seed+6,1.0,lo=20);f3=fbm(h,w,seed+7,2.6)
    chip=f1*.55+f3*.4
    d=D-.25-np.clip(chip,0,2)*.6                                   # ふちが欠ける
    dome=smooth(0,3.2,d)*2.6+np.clip(d,0,12)*.05
    out=(rnd(ID,n,seed+8)-.5)*1.3                                  # 石ごとに、出っぱり方がちがう
    tilt=(rnd(ID,n,seed+9)-.5)*.10
    hm=dome+out*smooth(0,1.,d)+f1*.24+f2*.06+f3*.5+tilt*D
    cr=np.abs(fbm(h,w,seed+11,2.2));cr=(1-smooth(0,.035,cr))*(rnd(ID,n,seed+12)<cracks*.35)*smooth(1,2,d)   # ひび
    pit=smooth(1.7,2.4,fbm(h,w,seed+13,.9,lo=30))*smooth(1,2,d)
    hm-=cr*1.6+pit*.9
    L=light(hm,.55);ao=np.clip(1+(hm-blur(hm,5*K))*.13,.45,1.2)
    t=rnd(ID,n,seed+14)[...,None];col=np.array(base[0],'f')*(1-t)+np.array(base[1],'f')*t
    col=col*(1+(rnd(ID,n,seed+15)-.5)*vary)[...,None]*(1+f3*.07+f1*.05)[...,None]
    mortar=1-smooth(0,.8,d);col=mixc(col,np.array(base[0])*.62,mortar*.7)
    c=col*(L*ao*1.18*bright)[...,None]
    st=smooth(.5,2.2,fbm(h,w,seed+16,2.2,sx=.6,sy=5.));c=c*(1-.38*st)[...,None]      # 水のたれた しみ
    pale=smooth(.9,2.3,fbm(h,w,seed+17,2.0));c=mixc(c,np.array(base[1])*1.15*bright,pale*.22*smooth(1,2,d))
    if moss is not None:
        mk=smooth(.55,1.6,fbm(h,w,seed+18,2.3)+mortar*.5+f2*.25);c=mixc(c,np.array(moss,'f')[None,None]*1.*(L*ao)[...,None].repeat(1,2) if 0 else moss,mk*.55*np.clip(L,.3,1))
    return down(c),hm
def cap(name,seed,base,W=512,H=16):
    """床の上の面：平たい敷石。上4ドットが明るい面、その下が石の前がわ"""
    h,w=H*K,W*K;r=np.random.RandomState(seed);yy,xx=np.mgrid[0:h,0:w].astype('f')/K
    xs=[0];
    while xs[-1]<W-34: xs.append(xs[-1]+r.uniform(15,32))
    xs.append(W);c=np.zeros((h,w,3),'f');al=np.ones((h,w),'f');n1=fbm(h,w,seed+1,1.5);n2=fbm(h,w,seed+2,1.,lo=16);e=blur(fbm(h,w,seed+3,1.7),1)
    for a,b in zip(xs,xs[1:]):
        u=(xx>=a)&(xx<b);d=np.minimum(xx-a,b-xx);lum=r.uniform(.86,1.12);top=r.choice([0,0,0,.5,1])
        bot=8.5+r.uniform(-1,1.2)
        y=yy-top+e*.35;face=np.where(y<2.6,1.42+n2*.09-smooth(1.6,2.6,y)*.18,.80-smooth(2.6,bot,y)*.28+n1*.08)
        face=face*(.55+.45*smooth(0,1.3,d))*np.where(xx-a<2.2,1.08,1)
        face=np.where(y<.0,.55,face)
        q=u&(y<bot);c[q]=(np.array(base,'f')[None,None]*(face*lum)[...,None])[q]
        s=u&(y>=bot);c[s]=0;al[s]=(.62*(1-smooth(0,5,y-bot)))[s]              # 敷石の下の影
    c=c.reshape(H,K,W,K,3).mean((1,3));a=al.reshape(H,K,W,K).mean((1,3))
    c=np.round(np.clip(c,0,255)/6)*6
    im=np.dstack([np.clip(c,0,255),np.clip(a*255,0,255)]).astype('uint8');Image.fromarray(im).save('%s/tiles/real/%s_cap.png'%(R,name),optimize=True)
def rowset(seed,H,lo,hi):
    r=np.random.RandomState(seed);v=[]
    while sum(v)<H: v.append(r.uniform(lo,hi))
    k=H/sum(v);return [x*k for x in v]
def castle_tiles():
    c,_=stonewall('castle',rowset(3,512,13,25),20,52,11,((74,72,88),(104,97,104)),.34,moss=(44,54,48),bright=.80,cracks=.6);save(c,'tiles/real/castle_wall')
    c,_=stonewall('castle',rowset(5,512,18,31),26,66,41,((92,90,106),(126,118,122)),.30,moss=(56,66,54),bright=.98,cracks=.8);save(c,'tiles/real/castle_rock')
    cap('castle',71,(142,136,142))

# ================= 遠景 =================
VW,VH=480,270
def grad(stops,h=VH):      # stops=[(0〜1, 色)…]
    y=np.linspace(0,1,h);return np.stack([np.interp(y,[q[0] for q in stops],[q[1][k] for q in stops]) for k in range(3)],-1)[:,None].astype('f')
def bg_save(c,al,name,step=5):
    c=np.clip(c,0,255);d=(np.indices(c.shape[:2]).sum(0)%2-.5)[...,None]*step*.5     # 色の段が見えないように、点を交互にまぜる
    c=np.clip(np.round((c+d)/step)*step,0,255)
    if al is not None: c=np.dstack([c,np.clip(al*255,0,255)])
    Image.fromarray(c.astype('uint8')).save('%s/background/%s.png'%(R,name),optimize=True)
def clouds(c,seed,y0,y1,lit,dark,sun,amount=.2,sx=.35):
    h,w=c.shape[:2];n=fbm(h*2,w,seed,3.0,sx=sx,sy=1.)[:h]+.22*fbm(h*2,w,seed+1,2.0,sx=sx*.6)[:h]
    yy=np.linspace(0,1,h)[:,None];band=smooth(y0,y0+.15,yy)*(1-smooth(y1-.2,y1,yy))
    m=smooth(-amount+.1,1.3-amount,n)*band
    gy=np.roll(n,-5,0)-n;L=np.clip(.45-gy*1.5,0,1)             # 夕日は下から当たる
    xx=np.arange(w)[None];near=np.exp(-(((xx-sun[0])/190.)**2+((yy*h-sun[1])/90.)**2))
    k=np.clip(L*(.35+near*.95),0,1)[...,None];cc=np.array(dark,'f')*(1-k)+np.array(lit,'f')*k
    return c*(1-m[...,None])+cc*m[...,None]
class Big:      # 3倍で描いて縮める、ふちのなめらかな影絵
    def __init__(s,w,h=VH,k=3): s.k=k;s.w,s.h=w,h;s.im=Image.new('L',(w*k,h*k));s.d=ImageDraw.Draw(s.im)
    def poly(s,p,v=255):
        for o in(-s.w,0,s.w): s.d.polygon([((x+o)*s.k,y*s.k) for x,y in p],fill=v)
    def rect(s,x0,y0,x1,y1,v=255): s.poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],v)
    def out(s): return np.asarray(s.im.resize((s.w,s.h),Image.BOX),'f')/255
def ridge(w,base,amp,seed,beta=2.4):
    r=np.random.RandomState(seed);f=np.fft.rfft(r.randn(w));k=np.arange(len(f)).astype('f');k[0]=1;a=k**(-beta/2);a[:2]*=.5;a[0]=0;n=np.fft.irfft(f*a,w);return base-amp*(n-n.min())/(n.max()-n.min())
def town(b,win,x0,x1,ground,seed,sc=1.):
    r=np.random.RandomState(seed);x=x0
    while x<x1:
        w=r.uniform(7,14)*sc;h=r.uniform(6,14)*sc;g=ground(x+w/2)+1
        b.rect(x,g-h,x+w,g+14);b.poly([(x-1,g-h),(x+w*r.uniform(.35,.65),g-h-r.uniform(5,9)*sc),(x+w+1,g-h)])
        if r.rand()<.5: b.rect(x+w*.7,g-h-7*sc,x+w*.7+1.6*sc,g-h)
        for wx in np.arange(x+1.5,x+w-2,3.2*sc):
            for wy in np.arange(g-h+2,g-1,4*sc):
                if r.rand()<.42: win.append((wx,wy))
        x+=w*r.uniform(.72,1.05)
def tower(b,x,base,w,h,roof,merlon=False):
    b.rect(x,base-h,x+w,base+60)
    if merlon:
        b.rect(x-2,base-h-3,x+w+2,base-h+3)
        for m in np.arange(x-2,x+w+1,4): b.rect(m,base-h-6,m+2,base-h-3)
    else:
        b.rect(x-1.5,base-h,x+w+1.5,base-h+2.5);b.poly([(x-3,base-h),(x+w/2,base-h-roof),(x+w+3,base-h)]);b.rect(x+w/2-.3,base-h-roof-6,x+w/2+.4,base-h-roof)
def castle_bg():
    SUN=(318,158)
    # 空：夕焼け
    c=grad([(0,(34,30,66)),(.22,(74,48,92)),(.40,(156,74,92)),(.52,(226,118,78)),(.60,(252,176,96)),(.68,(250,196,120)),(1,(120,70,80))]).repeat(VW,1)
    yy,xx=np.mgrid[0:VH,0:VW].astype('f');d=np.hypot(xx-SUN[0],(yy-SUN[1])*1.15)
    c+=np.array((255,190,110),'f')*(np.exp(-d/46)*.75)[...,None]+np.array((255,120,60),'f')*(np.exp(-d/130)*.25)[...,None]
    r=np.random.RandomState(4)
    for _ in range(46):
        x,y=r.randint(VW),r.randint(70);c[y,x]+=r.uniform(40,130)*(1-y/80)
    c=clouds(c,21,.02,.50,(255,176,120),(74,46,84),SUN,.25,2.6);c=clouds(c,37,.34,.62,(255,214,140),(150,74,84),SUN,0.,5.)
    m=smooth(17.5,16,d)[...,None];c=c*(1-m)+np.array((255,244,206),'f')*m                 # 太陽
    bg_save(c,None,'castle_sky')
    # 遠く：山なみ3枚と、谷の町
    W=960;yy=np.arange(VH)[:,None].astype('f');C=np.zeros((VH,W,3),'f');A=np.zeros((VH,W),'f')
    def over(col,al):
        nonlocal C,A
        C=C*(1-al[...,None])+col*al[...,None];A=A+(1-A)*al
    for base,amp,seed,top,bot in [(172,46,2,(168,96,112),(236,158,116)),(184,34,6,(112,66,96),(206,122,104)),(204,34,9,(70,46,78),(150,86,92))]:
        rg=ridge(W,base,amp,seed)[None];al=np.clip(yy-rg+.5,0,1);t=np.clip((yy-rg)/60,0,1)[...,None];tex=(fbm(VH,W,seed+50,2.2,sx=1.4,sy=.8)*5)[...,None]
        rim=np.exp(-(yy-rg)/2.2)[...,None]*26*(np.exp(-((np.arange(W)%480-318)/150.)**2))[None,:,None]
        over(np.array(top,'f')*(1-t)+np.array(bot,'f')*t+tex+rim,al)
    hill=ridge(W,226,20,13,3.);g=lambda x:float(hill[int(x)%W])
    b=Big(W);win=[]
    b.poly([(x,hill[x]) for x in range(W)]+[(W,VH),(0,VH)])
    town(b,win,70,330,g,5,.95);town(b,win,560,860,g,8,.95)
    for x,h,w in [(150,34,9),(262,24,8),(640,40,10),(790,26,8)]: tower(b,x,g(x)+2,w,h,18)
    al=b.out();t=np.clip((yy-200)/70,0,1)[...,None];over(np.array((66,40,66),'f')*(1-t)+np.array((122,66,78),'f')*t+(fbm(VH,W,77,1.8)*3)[...,None],al)
    mist=np.exp(-((yy-232)/14.)**2)*.5*np.clip(1+.5*fbm(VH,W,31,2.6,sx=3.),0,1.6);over(np.array((236,150,116),'f')*np.ones((VH,W,1),'f'),np.clip(mist,0,.7)*A)
    for x,y in win:
        x,y=int(x)%W,int(y)
        if y<VH-1: C[y:y+2,x]=(255,214,130)
    bg_save(C,A,'castle_far')
    # 手前：同じ城の塔と城壁、木
    C=np.zeros((VH,W,3),'f');A=np.zeros((VH,W),'f');b=Big(W)
    tower(b,64,250,26,118,44);tower(b,96,250,16,84,30);b.rect(40,206,190,VH);tower(b,166,250,20,70,0,True)
    for x in range(40,190,7): b.rect(x,201,x+4,206)
    b.poly([(90,190),(110,150),(112,150),(96,206)])
    tower(b,590,250,22,132,46);tower(b,624,250,34,88,0,True);b.rect(560,214,780,VH);tower(b,742,250,18,96,34)
    for x in range(560,780,7): b.rect(x,209,x+4,214)
    r=np.random.RandomState(9)
    for x in list(range(196,560,9))+list(range(786,1000,9)):    # もみの木
        x+=r.uniform(-3,3);h=r.uniform(20,46);by=262
        for k in range(5): q=k/5;b.poly([(x-(1-q)*h*.24-1,by-h*q),(x,by-h*(q+.34)),(x+(1-q)*h*.24+1,by-h*q)])
    b.rect(0,258,W,VH);al=b.out();t=np.clip((yy-110)/150,0,1)[...,None]
    col=np.array((46,30,54),'f')*(1-t)+np.array((74,42,60),'f')*t+(fbm(VH,W,88,1.6)*4)[...,None]
    edge=np.clip(al-np.roll(al,-2,1),0,1);col=col+np.array((220,120,70),'f')*(edge*.55)[...,None]             # 夕日のふち
    over(col,al)
    for x,y0,y1 in [(76,150,238),(103,184,236),(600,132,236),(640,176,232),(750,170,236)]:
        for y in range(y0,y1,22):
            if r.rand()<.7: C[y:y+5,x:x+2]=(255,196,104)
    bg_save(C,A,'castle_near')
if __name__=='__main__':
    for n in sys.argv[1:] or ['castle_tiles','castle_bg']: globals()[n]()
