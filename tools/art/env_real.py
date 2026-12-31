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
D=1     # 出す絵の細かさ。2なら1ドットを縦横2つに分けた絵（.ctex。ゲームの中の大きさは同じ）
def fine(d=2,*mods):
    """これから描く絵の細かさを決める。mods＝K を持っているほかの道具のファイル"""
    global D,K
    D=d;K=2*d
    for m in mods: m.K=K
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
    h,w=c.shape[:2];q=K//D;return c.reshape(h//q,q,w//q,q,-1).mean((1,3))
def store(a,name,quality=None):
    im=Image.fromarray(np.clip(a,0,255).astype('uint8'))
    if D==1: im.save('%s/%s.png'%(R,name),optimize=True)
    else:
        import hd;hd.save(im,name,D,quality)
def save(c,name,step=6):
    c=np.round(np.clip(c,0,255)/step)*step
    store(c,name,88 if D>1 and name.endswith(('_rock','_wall')) else None)      # 岩と石は、見分けのつかない程度に画質を落として半分の大きさに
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
    c=down(c);a=down(al)[...,0]
    c=np.round(np.clip(c,0,255)/6)*6
    store(np.dstack([c,a*255]),'tiles/real/%s_cap'%name)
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
def grid(W): return np.mgrid[0:VH*D,0:W*D].astype('f')/D          # y と x（1倍の目もり）
def nz(W,seed,beta,**k):
    if D>1 and not k: k=dict(sy=W/VH)      # 横に ながれない、同じ大きさのむら
    return fbm(VH*D,W*D,seed,beta,**k)
def up(a): W=len(a);return np.interp(np.arange(W*D)/D,np.arange(W+1),np.append(a,a[0]))[None].astype('f')      # 尾根の線を細かく
def dot(a,x,y,w,h,col): a[int(y)*D:int(y+h)*D,int(x)*D:int(x+w)*D]=col
def grad(stops,h=None):      # stops=[(0〜1, 色)…]
    h=h or VH*D;y=np.linspace(0,1,h);return np.stack([np.interp(y,[q[0] for q in stops],[q[1][k] for q in stops]) for k in range(3)],-1)[:,None].astype('f')
def bg_save(c,al,name,step=5):
    c=np.clip(c,0,255);d=(np.indices(c.shape[:2]).sum(0)%2-.5)[...,None]*step*.5     # 色の段が見えないように、点を交互にまぜる
    if D>1: B=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]],'f');h,w=c.shape[:2];d=((np.tile(B,(h//4+1,w//4+1))[:h,:w]+.5)/16-.5)[...,None]*step
    c=np.clip(np.round((c+d)/step)*step,0,255)
    if al is not None: c=np.dstack([c,np.clip(al*255,0,255)])
    store(c,'background/'+name)
def clouds(c,seed,y0,y1,lit,dark,sun,amount=.2,sx=.35):
    h,w=c.shape[:2];n=fbm(h*2,w,seed,3.0,sx=sx,sy=1.)[:h]+.22*fbm(h*2,w,seed+1,2.0,sx=sx*.6)[:h]
    yy=np.linspace(0,1,h)[:,None];band=smooth(y0,y0+.15,yy)*(1-smooth(y1-.2,y1,yy))
    m=smooth(-amount+.1,1.3-amount,n)*band
    gy=np.roll(n,-5*D,0)-n;L=np.clip(.45-gy*1.5,0,1)             # 夕日は下から当たる
    xx=np.arange(w)[None]/D;q=w/D;near=np.exp(-((((xx-sun[0]+q/2)%q-q/2)/190.)**2+((yy*h/D-sun[1])/90.)**2))
    k=np.clip(L*(.35+near*.95),0,1)[...,None];cc=np.array(dark,'f')*(1-k)+np.array(lit,'f')*k
    return c*(1-m[...,None])+cc*m[...,None]
_BRK=[]
def brk(al):
    """影絵 al（Big.out の返り）の、石の所の 段と目地のもよう（-1〜0.5）。四角（rect）で描いた所だけが石"""
    for a,b in _BRK:
        if a is al: return b
    return 0.
def bricks(m):
    if m.max()<=0: return m
    h,w=m.shape;y,x=np.mgrid[0:h,0:w].astype('f')/D;row=np.floor(y/4.2).astype('i');u=(x+(row*37%11)*.8)/(6.5+(row*53%7)*.5);c=np.floor(u).astype('i');k=((row*7919+c*104729)%97)/97.
    ln=((y%4.2)<.5)|((u-c)*(6.5+(row*53%7)*.5)<.5);return m*np.where(ln,-1.,(k-.45)*.9).astype('f')
class Big:      # 3倍で描いて縮める、ふちのなめらかな影絵。rect で描いた所は「石」としておぼえる
    def __init__(s,w,h=None,k=3):
        h=h or VH;k=k if D==1 else max(k,4);s.k=k;s.w,s.h=w,h;s.im=Image.new('L',(w*k,h*k));s.d=ImageDraw.Draw(s.im);s.st=Image.new('L',(w*D,h*D)) if D>1 else None;s.e=ImageDraw.Draw(s.st) if D>1 else None
    def poly(s,p,v=255,stone=0):
        for o in(-s.w,0,s.w):
            s.d.polygon([((x+o)*s.k,y*s.k) for x,y in p],fill=v)
            if s.e: s.e.polygon([((x+o)*D,y*D) for x,y in p],fill=stone if v else 0)
    def rect(s,x0,y0,x1,y1,v=255): s.poly([(x0,y0),(x1,y0),(x1,y1),(x0,y1)],v,255 if x1-x0<s.w*.9 else 0)
    def out(s):
        a=np.asarray(s.im.resize((s.w*D,s.h*D),Image.BOX),'f')/255
        if s.st is not None: _BRK.append((a,bricks(np.asarray(s.st,'f')/255)));del _BRK[:-6]
        return a
def pine(b,x,by,h,r,wd=.24):      # もみの木：枝が少しずつ ちがう
    n=max(6,int(h/3.4))
    for k in range(n):
        q=k/n;ww=(1-q)**.9*h*wd+.8;a,c=ww*r.uniform(.75,1.15),ww*r.uniform(.75,1.15);y=by-h*q;t=h/n;b.poly([(x-a,y+a*.18),(x-a*.55,y-t*.25),(x-a*.2,y-t*.9),(x,y-t*1.5),(x+c*.2,y-t*.9),(x+c*.55,y-t*.25),(x+c,y+c*.18),(x+c*.45,y-.2),(x,y+t*.2),(x-a*.45,y-.2)])
    b.poly([(x-.9,by+3),(x-.25,by-h*1.06),(x+.25,by-h*1.06),(x+.9,by+3)])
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
    c=grad([(0,(34,30,66)),(.22,(74,48,92)),(.40,(156,74,92)),(.52,(226,118,78)),(.60,(252,176,96)),(.68,(250,196,120)),(1,(120,70,80))]).repeat(VW*D,1)
    yy,xx=grid(VW);d=np.hypot((xx-SUN[0]+240)%480-240,(yy-SUN[1])*1.15)
    c+=np.array((255,190,110),'f')*(np.exp(-d/46)*.75)[...,None]+np.array((255,120,60),'f')*(np.exp(-d/130)*.25)[...,None]
    r=np.random.RandomState(4)
    for _ in range(46):
        x,y=r.randint(VW),r.randint(70);c[y*D,x*D]+=r.uniform(40,130)*(1-y/80)
    c=clouds(c,21,-.05,.50,(255,176,120),(74,46,84),SUN,.55,2.6);c=clouds(c,37,.26,.62,(255,214,140),(150,74,84),SUN,.35,5.)
    m=smooth(17.5,16,d)[...,None];c=c*(1-m)+np.array((255,244,206),'f')*m                 # 太陽
    bg_save(c,None,'castle_sky')
    # 遠く：山なみ3枚と、谷の町
    W=960;yy=grid(1)[0][:,:1];C=np.zeros((VH*D,W*D,3),'f');A=np.zeros((VH*D,W*D),'f')
    def over(col,al):
        nonlocal C,A
        C=C*(1-al[...,None])+col*al[...,None];A=A+(1-A)*al
    for base,amp,seed,top,bot in [(172,46,2,(168,96,112),(236,158,116)),(184,34,6,(112,66,96),(206,122,104)),(204,34,9,(70,46,78),(150,86,92))]:
        rg=up(ridge(W,base,amp,seed));al=np.clip(yy-rg+.5,0,1);t=np.clip((yy-rg)/60,0,1)[...,None];tex=(nz(W,seed+50,2.2,sx=1.4,sy=.8)*5)[...,None]
        rim=np.exp(-np.maximum(yy-rg,-9)/2.2)[...,None]*26*(np.exp(-((np.arange(W*D)/D%480-318)/150.)**2))[None,:,None]
        over(np.array(top,'f')*(1-t)+np.array(bot,'f')*t+tex+rim,al)
    hill=ridge(W,226,20,13,3.);g=lambda x:float(hill[int(x)%W])
    b=Big(W);win=[]
    b.poly([(x,hill[x]) for x in range(W)]+[(W,VH),(0,VH)])
    town(b,win,70,330,g,5,.95);town(b,win,560,860,g,8,.95)
    for x,h,w in [(150,34,9),(262,24,8),(640,40,10),(790,26,8)]: tower(b,x,g(x)+2,w,h,18)
    al=b.out();t=np.clip((yy-200)/70,0,1)[...,None];over(np.array((66,40,66),'f')*(1-t)+np.array((122,66,78),'f')*t+(nz(W,77,1.8)*3+brk(al)*8)[...,None],al)
    mist=np.exp(-((yy-232)/14.)**2)*.5*np.clip(1+.5*nz(W,31,2.6,sx=3.),0,1.6);over(np.array((236,150,116),'f')*np.ones((VH*D,W*D,1),'f'),np.clip(mist,0,.7)*A)
    for x,y in win:
        x,y=int(x)%W,int(y)
        if y<VH-1: dot(C,x,y,1,2,(255,214,130))
    bg_save(C,A,'castle_far')
    # 手前：同じ城の塔と城壁、木
    C=np.zeros((VH*D,W*D,3),'f');A=np.zeros((VH*D,W*D),'f');b=Big(W)
    tower(b,64,250,26,118,44);tower(b,96,250,16,84,30);b.rect(40,206,190,VH);tower(b,166,250,20,70,0,True)
    for x in range(40,190,7): b.rect(x,201,x+4,206)
    b.poly([(90,190),(110,150),(112,150),(96,206)])
    tower(b,590,250,22,132,46);tower(b,624,250,34,88,0,True);b.rect(560,214,780,VH);tower(b,742,250,18,96,34)
    for x in range(560,780,7): b.rect(x,209,x+4,214)
    r=np.random.RandomState(9)
    for x in list(range(196,560,9))+list(range(786,1000,9)):    # もみの木
        x+=r.uniform(-3,3);h=r.uniform(20,46);by=262
        pine(b,x,by,h*1.25,r)
    b.rect(0,258,W,VH);al=b.out();t=np.clip((yy-110)/150,0,1)[...,None]
    col=np.array((46,30,54),'f')*(1-t)+np.array((74,42,60),'f')*t+(nz(W,88,1.6)*4)[...,None]
    edge=np.clip(al-np.roll(al,-2*D,1),0,1);col=col+np.array((220,120,70),'f')*(edge*.55)[...,None]             # 夕日のふち
    over(col,al)
    for x,y0,y1 in [(76,150,238),(103,184,236),(600,132,236),(640,176,232),(750,170,236)]:
        for y in range(y0,y1,22):
            if r.rand()<.7: dot(C,x,y,2,5,(255,196,104))
    bg_save(C,A,'castle_near')
# ================= 地下牢と水路 =================
def dungeon_tiles():
    c,_=stonewall('dungeon',rowset(13,512,10,19),14,38,111,((50,64,68),(78,92,90)),.36,moss=(38,66,48),bright=.80,cracks=.7);save(c,'tiles/real/dungeon_wall')
    c,_=stonewall('dungeon',rowset(15,512,16,30),22,58,141,((66,82,86),(100,114,108)),.32,moss=(48,82,54),bright=.95,cracks=.9);save(c,'tiles/real/dungeon_rock')
    cap('dungeon',171,(108,130,122))
def fall(over,x,y0,y1,w,seed,W,k=1.):      # 遠くの滝
    yy,xx=grid(W);t=np.clip((yy-y0)/(y1-y0),0,1);n=nz(W,seed,1.6,sx=.12,sy=2.)
    m=np.clip(1.2-np.abs(xx-x)/(w*(.5+.35*t)),0,1)*(yy>=y0)*(yy<=y1)*(.62+.22*n)
    over(np.array((150,206,210),'f')*np.ones((VH*D,W*D,1),'f'),np.clip(m*k,0,.9))
    over(np.array((130,190,196),'f')*np.ones((VH*D,W*D,1),'f'),.5*k*np.exp(-((xx-x)/(w*2.6))**2-((yy-y1)/7.)**2))
def dungeon_bg():
    """地上のわれ目から月の光がさす大空洞と、沈んだ地下の町"""
    yy,xx=grid(VW)
    c=grad([(0,(20,38,48)),(.35,(30,62,72)),(.62,(48,96,100)),(.75,(38,78,84)),(1,(14,30,38))]).repeat(VW*D,1)
    rock=nz(VW,3,2.6,sx=1.,sy=.55);c*=(1+rock*.13)[...,None]
    d=np.hypot((xx-210)/150.,(yy+10)/170.);c+=np.array((96,150,150),'f')*np.exp(-d*d*1.6)[...,None]*.7
    for x,w,k in((176,13,.32),(206,24,.5),(246,10,.25)):            # 月の光のすじ
        u=(xx-x-(yy)*.16)/(w*(.6+yy/VH*1.1));c+=np.array((150,214,206),'f')*(np.exp(-u**4)*k*np.clip(1-yy/245,0,1)*(1+.12*rock))[...,None]
    hole=np.hypot((xx-205)/46.,(yy-2)/11.)+rock*.10;m=smooth(1.05,.8,hole)[...,None];c=c*(1-m)+np.array((206,236,226),'f')*m
    bg_save(c,None,'dungeon_sky')
    W=960
    def canvas():
        S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')]
        def over(col,al): S[0]=S[0]*(1-al[...,None])+col*al[...,None];S[1]=S[1]+(1-S[1])*al
        return S,over
    y1=grid(1)[0][:,:1];S,over=canvas()
    def hang(b,seed,n,lo,hi,wd):      # つらら石
        r=np.random.RandomState(seed)
        for _ in range(n):
            x=r.uniform(0,W);h=r.uniform(lo,hi);w=r.uniform(*wd);j=r.uniform(-.3,.3)*w
            b.poly([(x-w,-2),(x-w*.55,h*.3),(x-w*.2+j*.5,h*.7),(x+j,h),(x+w*.25+j*.5,h*.62),(x+w*.6,h*.25),(x+w,-2)])
    b=Big(W);top=ridge(W,46,34,5,2.2);b.poly([(x,top[x]) for x in range(W)]+[(W,-9),(0,-9)]);hang(b,7,34,40,92,(6,15))
    a1=b.out();over(np.array((30,58,68),'f')+(nz(W,61,1.8)*4)[...,None]+np.clip(y1/80,0,1)[...,None]*14,a1*(1-.0))
    # 遠くの水道橋（アーチ）と滝
    b=Big(W);b.rect(0,132,W,141)
    for x in range(0,W,48): b.rect(x,132,x+9,226);b.poly([(x-3,132),(x+12,132),(x+9,150),(x,150)])
    al=b.out()
    b2=Big(W)
    for x in range(0,W,48): b2.poly([(x+9+19.5+19.5*math.cos(q/16*math.pi),160-18*math.sin(q/16*math.pi)) for q in range(17)])
    b3=Big(W);b3.rect(0,138,W,160);fil=np.clip(b3.out()-b2.out(),0,1);al=np.maximum(al,fil)
    tex=nz(W,62,1.5)*4+brk(al)*9;edge=np.clip(al-np.roll(al,2*D,0),0,1)
    over(np.array((44,84,90),'f')*np.ones((VH*D,W*D,1),'f')+tex[...,None]+edge[...,None]*np.array((60,86,80))-np.clip((y1-150)/90,0,1)[...,None]*8,al)
    for x,w in((108,9),(396,14),(684,8),(876,12)): fall(over,x,139,226,w,70+x,W,.9)
    # 沈んだ町と湖
    hill=ridge(W,222,16,23,3.);g=lambda x:float(hill[int(x)%W]);b=Big(W);win=[]
    town(b,win,190,360,g,25,1.05);town(b,win,480,650,g,28,1.);town(b,win,740,850,g,29,1.)
    for x,h,w in((240,42,9),(560,54,10),(800,36,8)): tower(b,x,g(x)+2,w,h,17)
    b.poly([(x,hill[x]+3) for x in range(W)]+[(W,VH),(0,VH)]);al=b.out();edge=np.clip(al-np.roll(al,2*D,0),0,1)
    over(np.array((26,52,60),'f')*np.ones((VH*D,W*D,1),'f')+(nz(W,63,1.7)*3+brk(al)*8)[...,None]+edge[...,None]*np.array((60,100,96)),al)
    lake=np.clip(y1-238,0,1)*np.ones((1,W*D),'f');n=nz(W,64,1.6,sx=3.,sy=.15)
    over(np.array((34,84,92),'f')+np.clip(n,0,3)[...,None]*np.array((22,34,32)),lake)
    mist=np.exp(-((y1-230)/13.)**2)*.42*np.clip(1+.5*nz(W,65,2.6,sx=.4),0,1.6);over(np.array((110,170,168),'f')*np.ones((VH*D,W*D,1),'f'),np.clip(mist,0,.6))
    for x,y in win:
        x,y=int(x)%W,int(y)
        if y<VH-1: dot(S[0],x,y,1,2,(160,236,196));dot(S[1],x,y,1,2,1)
    bg_save(S[0],S[1],'dungeon_far')
    # 手前：つらら石、くずれた柱、光るきのこ
    S,over=canvas();b=Big(W);top=ridge(W,24,20,15,2.2);b.poly([(x,top[x]) for x in range(W)]+[(W,-9),(0,-9)]);hang(b,17,20,36,104,(9,22))
    low=ridge(W,262,26,33,2.6);b.poly([(x,low[x]) for x in range(W)]+[(W,VH),(0,VH)]);r=np.random.RandomState(8)
    for x in(70,122,430,482,534,790): 
        h=r.uniform(60,120);b.rect(x,262-h,x+15,VH);b.rect(x-3,262-h-5,x+18,262-h+2);b.poly([(x-3,262-h-5),(x+3,262-h-12),(x+9,262-h-6),(x+18,262-h-5)])
    for _ in range(20):
        x=r.uniform(0,W);h=r.uniform(16,46);w=r.uniform(5,12);b.poly([(x-w,264),(x-w*.3,264-h*.6),(x,264-h),(x+w*.35,264-h*.55),(x+w,264)])
    al=b.out();edge=np.clip(al-np.roll(al,2*D,1),0,1);n=nz(W,66,1.6)
    over(np.array((13,28,36),'f')*np.ones((VH*D,W*D,1),'f')+(n*2.5+brk(al)*7)[...,None]+edge[...,None]*np.array((26,54,54)),al)
    yg,xg=grid(W)
    for _ in range(26):
        x=int(r.uniform(4,W-4));y=int(low[x]-r.uniform(0,4));q=np.exp(-((xg-x)**2+(yg-y)**2)/60.)*.5;over(np.array((70,220,190),'f')*np.ones((VH*D,W*D,1),'f'),q)
        k=r.randint(2,4);[(dot(S[0],x-q,y-2+j,2*q+1,1,(150,250,214)),dot(S[1],x-q,y-2+j,2*q+1,1,1)) for j,q in((0,k-1),(1,k))];dot(S[0],x,y,1,4,(90,150,140));dot(S[1],x,y,1,4,1)
    bg_save(S[0],S[1],'dungeon_near')
# ================= 灰の大聖堂 =================
def cathedral_tiles():
    c,_=stonewall('cathedral',rowset(23,512,17,27),30,62,211,((70,68,84),(98,96,112)),.22,bright=.84,cracks=.5);save(c,'tiles/real/cathedral_wall')
    c,_=stonewall('cathedral',rowset(25,512,20,34),34,76,241,((88,86,104),(126,124,138)),.24,bright=1.,cracks=.7);save(c,'tiles/real/cathedral_rock')
    cap('cathedral',271,(150,148,166))
def spire(b,x,base,w,h,roof,pins=True):      # とがった塔。小さな尖塔つき
    b.rect(x,base-h,x+w,base+80);b.poly([(x-1,base-h),(x+w/2,base-h-roof),(x+w+1,base-h)]);b.rect(x+w/2-.4,base-h-roof-8,x+w/2+.5,base-h-roof);b.rect(x+w/2-2,base-h-roof-5,x+w/2+2.2,base-h-roof-4)
    if pins:
        for q in(x-2.5,x+w-1): b.rect(q,base-h-3,q+3.5,base);b.poly([(q-.5,base-h-3),(q+1.75,base-h-roof*.36),(q+4,base-h-3)])
def cathedral_bg():
    """雷雨の夜。遠くに稲光の雲と町、手前に大聖堂の尖塔"""
    c=grad([(0,(18,18,38)),(.3,(38,40,70)),(.55,(74,78,112)),(.68,(112,114,142)),(.78,(76,78,104)),(1,(30,30,48))]).repeat(VW*D,1);yy,xx=grid(VW)
    d=np.hypot(((xx-330+240)%480-240)/120.,(yy-96)/70.);c+=np.array((120,130,190),'f')*np.exp(-d*d)[...,None]*.55
    c=clouds(c,121,-.1,.42,(116,122,166),(22,22,42),(330,90),.55,2.2);c=clouds(c,137,.16,.62,(112,118,158),(30,30,52),(330,120),.35,3.2);c=clouds(c,143,-.12,.30,(80,84,124),(14,14,30),(120,60),.7,2.)
    r=np.random.RandomState(12)
    def bolt(x,y,y1,w,k):      # 稲妻
        nonlocal c
        while y<y1:
            nx=x+r.uniform(-7,7);ny=y+r.uniform(5,12);t=np.clip((yy-y)/(ny-y),0,1);dd=np.hypot(xx-(x+(nx-x)*t),yy-(y+(ny-y)*t));m=np.maximum(np.clip(1.2-dd/w,0,1),np.exp(-dd/7)*.22)*k
            c=c*(1-m[...,None])+np.array((226,230,255),'f')*m[...,None]
            if w>.8 and r.rand()<.28: bolt(nx,ny,ny+r.uniform(18,40),.6,k*.6)
            x,y=nx,ny
    keep=c;c=np.zeros((VH*D,VW*D,3),'f');bolt(338,40,186,1.,.95);bolt(120,20,120,.8,.6);g=np.clip(c.max(-1),0,255);c=keep       # 稲妻は別の絵（weather.gd が光ったときだけ出す）
    store(np.dstack([np.full_like(g,226),np.full_like(g,232),np.full_like(g,255),g]),'background/bolt')
    rn=nz(VW,151,1.4,sx=.12,sy=2.6);rr=np.clip((yy-90)/90,0,1)*np.clip(1-np.abs(xx-130)/150,0,1);c+=(rn*rr*7)[...,None]+(rr*10)[...,None]
    bg_save(c,None,'cathedral_sky')
    W=960;y1=grid(1)[0][:,:1];S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')]
    def over(col,al): S[0]=S[0]*(1-al[...,None])+col*al[...,None];S[1]=S[1]+(1-S[1])*al
    one=np.ones((VH*D,W*D,1),'f')
    for base,amp,seed,top,bot in[(186,40,102,(62,66,98),(104,108,136)),(204,28,106,(42,44,72),(74,78,106))]:
        rg=up(ridge(W,base,amp,seed));t=np.clip((y1-rg)/50,0,1)[...,None];over(np.array(top,'f')*(1-t)+np.array(bot,'f')*t+(nz(W,seed+50,2.2)*3)[...,None],np.clip(y1-rg+.5,0,1)*np.ones((1,W*D),'f'))
    hill=ridge(W,228,18,113,3.);g=lambda x:float(hill[int(x)%W]);b=Big(W);win=[]
    b.poly([(x,hill[x]) for x in range(W)]+[(W,VH),(0,VH)]);town(b,win,20,420,g,105,1.05);town(b,win,500,900,g,108,1.05)
    for x,h,w in((120,44,8),(300,58,10),(610,50,9),(780,40,8)): spire(b,x,g(x)+2,w,h,22,False)
    al=b.out();edge=np.clip(al-np.roll(al,2*D,0),0,1);over(np.array((28,28,48),'f')*one+(nz(W,177,1.8)*2.5+brk(al)*8)[...,None]+edge[...,None]*np.array((56,60,92)),al)
    mist=np.exp(-((y1-238)/14.)**2)*.4*np.clip(1+.5*nz(W,131,2.6,sx=3.),0,1.6);over(np.array((112,116,146),'f')*one,np.clip(mist,0,.6)*S[1])
    for x,y in win:
        x,y=int(x)%W,int(y)
        if y<VH-1: dot(S[0],x,y,1,2,(255,206,128))
    bg_save(S[0],S[1],'cathedral_far')
    S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')];b=Big(W)
    for x,h,w,rf in((40,96,20,58),(74,60,14,34),(196,44,12,30),(520,110,22,64),(556,66,14,38),(700,52,13,32),(840,84,18,50)): spire(b,x,262,w,h,rf)
    b.rect(60,212,206,VH);b.rect(540,206,712,VH)
    for x0,x1,y0 in((60,206,212),(540,712,206)):
        for x in np.arange(x0,x1,12): b.poly([(x,y0),(x+6,y0-8),(x+12,y0)]);
    b2=Big(W)
    for x0,x1,y0 in((92,190,212),(572,696,206)):      # とぶ支えかべ（アーチのすき間）
        for x in np.arange(x0,x1,22): b2.poly([(x+3,VH-22),(x+3,y0+24),(x+9,y0+13),(x+15,y0+24),(x+15,VH-22)])
    low=ridge(W,262,14,133,2.6);b.poly([(x,low[x]) for x in range(W)]+[(W,VH),(0,VH)])
    al=b.out();gl=b2.out()*al;edge=np.clip(al-np.roll(al,-2*D,1),0,1);over(np.array((15,15,28),'f')*one+(nz(W,188,1.6)*2+brk(al)*8)[...,None]+edge[...,None]*np.array((66,70,110)),al)
    fl=.55+.45*np.sin(np.arange(W*D)[None,:]/D*.29)*np.sin(y1*.33);over(np.array((150,96,60),'f')*one*fl[...,None]+30,gl*.5)      # 窓の明かり
    bg_save(S[0],S[1],'cathedral_near')
# ================= 溶鉱の鍛冶場 =================
def forge_tiles():
    c,_=stonewall('forge',rowset(33,512,14,26),22,54,311,((66,52,50),(98,74,64)),.34,bright=.78,cracks=1.2);save(c,'tiles/real/forge_wall')
    c,_=stonewall('forge',rowset(35,512,18,32),26,64,341,((80,64,62),(118,92,80)),.34,bright=.96,cracks=1.4);save(c,'tiles/real/forge_rock')
    cap('forge',371,(140,116,106))
def forge_bg():
    """火をふく火山と、煙突の町"""
    c=grad([(0,(22,12,18)),(.3,(58,22,24)),(.5,(118,42,28)),(.64,(190,78,36)),(.74,(140,56,34)),(1,(40,18,20))]).repeat(VW*D,1);yy,xx=grid(VW)
    dx=(xx-250+240)%480-240;d=np.hypot(dx/110.,(yy-92)/80.);c+=np.array((255,120,40),'f')*np.exp(-d*d)[...,None]*.6
    c=clouds(c,221,-.1,.46,(255,132,64),(34,18,22),(250,110),.5,2.);c=clouds(c,237,.1,.60,(230,104,52),(48,24,26),(250,130),.2,3.2)
    bg_save(c,None,'forge_sky')
    W=960;y1=grid(1)[0][:,:1];one=np.ones((VH*D,W*D,1),'f');yg,xg=grid(W);S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')]
    def over(col,al): S[0]=S[0]*(1-al[...,None])+col*al[...,None];S[1]=S[1]+(1-S[1])*al
    r=np.random.RandomState(6)
    def volcano(cx,top,base,hw,cw,seed):
        t=np.clip((yg-top)/(base-top),0,1);w=cw+(hw-cw)*t**1.55+nz(W,seed,2.8)*4*t;u=xg-cx;al=np.clip(w-np.abs(u)+.5,0,1)*(yg>=top+np.abs(np.sin(xg*.5))*2)
        n=nz(W,seed+1,2.,sx=.5,sy=2.);L=.75-.35*np.clip(u/np.maximum(w,1),-1,1)+n*.16;over(np.array((70,36,38),'f')*L[...,None]*(1+.5*t)[...,None],al)
        g1=Big(W);g2=Big(W)
        for k in range(9):        # 流れる溶岩
            x=cx+r.uniform(-cw*.7,cw*.7);v=r.uniform(-1,1)*.75+(x-cx)/cw*.4;y=top+1;q=r.uniform(.5,1.7);end=top+(base-top)*r.uniform(.4,1.)
            while y<end:
                nx=x+v*(.5+(y-top)/60.)+r.uniform(-1.1,1.1);t=(y-top)/(end-top);z=q*(1.15-t*.8);g1.poly([(x-z,y),(x+z,y),(nx+z,y+1.3),(nx-z,y+1.3)]);g2.poly([(x-z*.45,y),(x+z*.45,y),(nx+z*.45,y+1.3),(nx-z*.45,y+1.3)])
                x=nx;y+=1
        m=g1.out()*al;gl=np.clip(blur(m,4*D)*2.2,0,1)*al;S[0]=S[0]+np.array((120,38,10),'f')*gl[...,None];over(np.array((250,120,40),'f')*one,m);over(np.array((255,222,136),'f')*one,g2.out()*al)
        k=np.clip((top+2-yg)/48.,0,1);q=np.exp(-((xg-cx-np.sin(yg*.3)*3*k-nz(W,seed+5,2.)*4*k)/(cw*(.35+.9*k)))**2)*(1-k)**1.2*.95*(yg<top+2)*(yg>top-46);over(np.stack([0*k+255,210-110*k,120-80*k],-1),q)      # 火口の火柱
        for _ in range(60):
            a=r.uniform(-1.1,1.1);h=r.uniform(14,64);x=(cx+math.sin(a)*h*.9)%W;y=top-math.cos(a)*h
            if y>1: S[0][int(y*D),int(x*D)]=(255,200,110);S[1][int(y*D),int(x*D)]=1
    for base,amp,seed,top,bot in[(196,30,202,(96,42,36),(170,72,44))]:
        rg=up(ridge(W,base,amp,seed));t=np.clip((y1-rg)/50,0,1)[...,None];over(np.array(top,'f')*(1-t)+np.array(bot,'f')*t,np.clip(y1-rg+.5,0,1)*np.ones((1,W*D),'f'))
    volcano(250,84,236,170,15,241);volcano(742,120,236,120,10,251)
    hill=ridge(W,228,14,213,3.);g=lambda x:float(hill[int(x)%W]);b=Big(W);win=[];b.poly([(x,hill[x]) for x in range(W)]+[(W,VH),(0,VH)])
    town(b,win,30,200,g,205,1.);town(b,win,330,620,g,208,1.05);town(b,win,820,940,g,209,1.)
    ch=[]
    for x in(66,130,372,430,520,590,850,900):
        h=r.uniform(24,48);b.poly([(x-1,g(x)+4),(x+1,g(x)-h),(x+6,g(x)-h),(x+8,g(x)+4)]);b.rect(x,g(x)-h-2,x+7,g(x)-h);ch.append((x+3.5,g(x)-h-3))
    al=b.out();edge=np.clip(al-np.roll(al,2*D,0),0,1);over(np.array((40,20,24),'f')*one+(nz(W,277,1.8)*2.5+brk(al)*8)[...,None]+edge[...,None]*np.array((150,60,30)),al)
    sm=nz(W,281,2.2)
    for x,y in ch:
        k=np.clip((y-yg)/90,0,1);q=np.exp(-((xg-x-k*46-sm*6*k)/(3+26*k))**2)*(yg<y)*(1-k)*.62*np.clip(1+sm*.4,0,1.6);over(np.array((58,34,36),'f')*one+(1-k[...,None])*np.array((90,36,14)),np.clip(q,0,.8))
    for x,y in win:
        x,y=int(x)%W,int(y)
        if y<VH-1: dot(S[0],x,y,1,2,(255,190,90))
    riv=np.exp(-((yg-246-np.sin(xg*2*math.pi/480)*4)/2.6)**2);over(np.array((255,150,52),'f')*one,riv*.95);over(np.array((255,90,30),'f')*one,np.exp(-((yg-246)/12.)**2)*.35)
    bg_save(S[0],S[1],'forge_far')
    S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')];b=Big(W);low=ridge(W,258,34,233,2.2);b.poly([(x,low[x]) for x in range(W)]+[(W,VH),(0,VH)])
    for x,h,w in((60,120,20),(100,86,16),(420,96,18),(560,130,22),(604,80,16),(820,104,20)):
        b.poly([(x-3,VH),(x,258-h),(x+w,258-h),(x+w+3,VH)]);b.rect(x-2,258-h-4,x+w+2,258-h+2)
        for q in range(20,int(h),26): b.rect(x-2,258-h+q,x+w+2,258-h+q+2)
    b.rect(60,200,190,VH);b.rect(560,192,700,VH)
    for x0,x1,y0 in((120,190,200),(626,700,192)):
        for x in range(x0,x1,18): b.poly([(x,y0),(x,y0-11),(x+18,y0)])
    al=b.out();edge=np.clip(al-np.roll(al,-2*D,1),0,1)+np.clip(al-np.roll(al,2*D,0),0,1);over(np.array((22,12,16),'f')*one+(nz(W,288,1.6)*2+brk(al)*8)[...,None]+np.clip(edge,0,1)[...,None]*np.array((120,44,18)),al)
    for x0,x1,y0 in((70,186,214),(570,694,208)):
        for x in range(x0,x1,16):
            if r.rand()<.8: dot(S[0],x,y0,6,9,(255,150,56));dot(S[0],x+3,y0,1,9,(60,24,18));dot(S[0],x,y0+4,6,.5,(60,24,18));q=np.exp(-((xg-x-3)**2+(yg-y0-4)**2)/110.)*.35;over(np.array((255,110,40),'f')*one,q*S[1])
    bg_save(S[0],S[1],'forge_near')
# ================= 凍った王墓 =================
def tomb_tiles():
    c,_=stonewall('tomb',rowset(43,512,18,32),30,70,411,((54,70,98),(82,104,134)),.26,moss=(150,180,208),bright=.80,cracks=.9);save(c,'tiles/real/tomb_wall')
    c,_=stonewall('tomb',rowset(45,512,20,38),32,78,441,((76,96,126),(118,144,172)),.26,moss=(196,216,234),bright=.98,cracks=1.);save(c,'tiles/real/tomb_rock')
    cap('tomb',471,(196,216,236))
def alps(over,peaks,base,seed,lit,shade,rock,W,sun=(.62,.55,-.45),depth=150,rough=1.):
    """雪山なみ：高さの地図を作って、横から ながめた絵にする（奥から手前へ重ねる）。peaks＝[(x,山頂y,すその幅,奥ゆき0〜1)]"""
    w=W*D;n=depth*D;zz,xx=np.mgrid[0:n,0:w].astype('f')/D;ar=w/n;wx=fbm(n,w,seed,3.2,sy=ar,lo=5)*7;wz=fbm(n,w,seed+1,3.2,sy=ar,lo=5)*7;h=np.zeros((n,w),'f')
    for cx,top,hw,dz in peaks:
        u=(xx+wx-cx+W/2)%W-W/2;v=(zz+wz-dz*depth)*1.5;d=np.hypot(u,v)/hw;an=np.arctan2(v,u);d=d*(1+.16*np.cos(an*5+cx)+.09*np.cos(an*9+cx*2));h=np.maximum(h,(base-top)*np.exp(-d**1.3*1.7)*np.clip(1.25-d*.6,0,1))
    r=np.zeros_like(h);wt=1.
    for o,(lo,a) in enumerate(((7,1.),(16,.42),(34,.2),(75,.05),(160,.015))):
        q=fbm(n,w,seed+5+o,5.,sy=ar,lo=lo);q=q/(np.abs(q).std()*2.6+1e-6);rg=np.clip(1-np.abs(q),0,1)**2;r+=rg*a*wt;wt=np.clip(rg*1.5+.15,0,1)
    m=np.clip(h/40,0,1);h=h*(.86+.14*r)+r*8*rough*m
    gx=np.gradient(h,axis=1)*D;gz=np.gradient(h,axis=0)*D;L=1/np.sqrt(gx*gx+gz*gz+1);s_=np.array(sun)/np.linalg.norm(sun);lum=(-gx*s_[0]+s_[1]*1.+gz*-s_[2]*-1.)*L
    k=smooth(-.15,.75,lum)[...,None];C=np.array(shade,'f')*(1-k)+np.array(lit,'f')*k;st=smooth(2.1,3.6,np.hypot(gx,gz)+fbm(n,w,seed+20,2.,sy=ar)*.16)[...,None];C=C*(1-st)+np.array(rock,'f')*(.35+.95*k)*st
    yb=base+(zz[:,:1]-depth)*.10;sy=((yb-h)*D);H=VH*D;out=np.zeros((H,w,3),'f');cov=np.full(w,H,'i');al=np.zeros((H,w),'f');cols=np.arange(w);fog=np.linspace(.22,0,n)
    for q in range(n-1,-1,-1):      # 手前から奥へ：まだ見えていない所だけ ぬる
        y=np.clip(np.round(sy[q]).astype('i'),0,H);d=cov-y;t=int(d.max())
        for e in range(max(t,0)):
            g=d>e;c_=cols[g];out[y[g]+e,c_]=C[q,g]*(1-fog[q])+np.array(lit,'f')*.8*fog[q];al[y[g]+e,c_]=1
        cov=np.minimum(cov,y)
    over(out,al)
def tomb_bg():
    """月と オーロラの雪山。こおった墓の都"""
    c=grad([(0,(8,16,42)),(.35,(22,48,86)),(.6,(74,118,154)),(.72,(150,186,206)),(1,(60,88,120))]).repeat(VW*D,1);yy,xx=grid(VW)
    r=np.random.RandomState(31)
    for _ in range(90):
        x,y=r.randint(VW),r.randint(110);c[y*D,x*D]+=r.uniform(40,150)*(1-y/130)
    for k,(y0,a,col) in enumerate([(66,.85,(70,230,180)),(48,.5,(90,190,230)),(92,.4,(120,150,240))]):      # オーロラ：下のふちが明るい、ゆれる幕
        x=np.arange(VW*D)/D;yc=y0+12*np.sin(x*2*math.pi/480+k*2)+7*np.sin(x*4*math.pi/480+k)+3*np.sin(x*10*math.pi/480+k*3)
        ray=.62+.38*fbm(4,VW*D,331+k,1.3)[0];d=yc[None]-yy;v=np.where(d>0,np.exp(-d/34.),np.exp(d/3.))*np.clip(ray,.1,1.5)[None]*a*(.45+.55*np.sin(x*2*math.pi/480+1.1+k))[None].clip(0,1)
        c+=np.array(col,'f')*v[...,None]*.62
    d=np.hypot((xx-352),(yy-60));c+=np.array((160,190,220),'f')*(np.exp(-d/40)*.55)[...,None];m=smooth(19.5,18,d);cr=nz(VW,341,2.2);c=c*(1-m[...,None])+(np.array((236,242,250),'f')*(1-.10*smooth(.2,1.4,cr))[...,None])*m[...,None]
    c=clouds(c,351,.30,.66,(190,214,230),(60,92,126),(352,60),.1,4.)
    bg_save(c,None,'tomb_sky')
    W=960;yg,xg=grid(W);one=np.ones((VH*D,W*D,1),'f');S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')]
    def over(col,al): S[0]=S[0]*(1-al[...,None])+col*al[...,None];S[1]=S[1]+(1-S[1])*al
    alps(over,[(60,112,95,.2),(300,70,130,.35),(430,140,70,.7),(560,116,100,.3),(770,54,140,.35),(930,118,95,.2),(660,146,70,.7)],254,361,(214,232,246),(62,94,138),(58,74,104),W)
    over(np.array((150,184,206),'f')*one,np.clip((yg-168)/90,0,.66)*S[1])
    alps(over,[(170,158,90,.5),(390,166,80,.4),(500,176,70,.6),(690,162,90,.5),(880,160,90,.4),(20,180,60,.5)],262,381,(176,204,228),(38,66,106),(36,54,84),W,depth=90)
    hill=ridge(W,238,18,313,3.);g=lambda x:float(hill[int(x)%W]);b=Big(W);win=[]
    b.poly([(x,hill[x]) for x in range(W)]+[(W,VH),(0,VH)])
    for x,h,w,rf in((205,52,11,26),(222,72,14,34),(244,44,10,22),(262,30,9,16),(588,40,10,20),(604,60,13,30),(626,36,10,18)): spire(b,x,g(x)+3,w,h,rf,False)
    town(b,win,150,204,g,305,1.);town(b,win,276,330,g,307,1.);town(b,win,640,700,g,309,1.)
    al=b.out();edge=np.clip(al-np.roll(al,1*D,0),0,1)+np.clip(al-np.roll(al,2*D,0),0,1);over(np.array((34,56,88),'f')*one+(nz(W,377,1.8)*3+brk(al)*8)[...,None]+np.clip(edge,0,1)[...,None]*np.array((130,146,150)),al)
    sn=np.clip(yg-up(hill)+.5,0,1);L=.72+nz(W,379,2.4,sx=.8,sy=2.)*.09;over(np.array((128,162,192),'f')*L[...,None],sn*.9)
    for x,y in win+[(228,190),(228,204),(609,196)]:
        x,y=int(x)%W,int(y)
        if y<VH-1: dot(S[0],x,y,1,2,(255,214,140))
    mist=np.exp(-((yg-244)/12.)**2)*.55*np.clip(1+.5*nz(W,331,2.6,sx=.4,sy=2.),0,1.6);over(np.array((186,210,226),'f')*one,np.clip(mist,0,.8)*S[1])
    bg_save(S[0],S[1],'tomb_far')
    S=[np.zeros((VH*D,W*D,3),'f'),np.zeros((VH*D,W*D),'f')];b=Big(W);low=ridge(W,252,40,333,2.5)
    r=np.random.RandomState(8);b.poly([(x,low[x]) for x in range(W)]+[(W,VH),(0,VH)])
    for x in list(range(10,150,15))+list(range(330,520,14))+list(range(720,950,15)):      # 雪をかぶった もみの木
        x+=r.uniform(-4,4);h=r.uniform(26,58);by=low[int(x)%W]+4
        pine(b,x,by,h*1.2,r)
    for x,h in((196,64),(232,86),(268,58),(590,78),(628,60)):      # 折れた墓の柱
        y=low[x]+6;b.rect(x,y-h,x+12,y);b.rect(x-3,y-h-5,x+15,y-h);b.rect(x-3,y-6,x+15,y)
    b.rect(229,low[232]+6-86-14,283,low[232]+6-86-5) if 0 else None
    al=b.out();tp=np.clip(al-np.roll(al,3*D,0),0,1);over(np.array((16,30,54),'f')*one+(nz(W,388,1.6)*2+brk(al)*8)[...,None],al);over(np.array((166,194,216),'f')*one,tp*al*.9)
    sn=np.clip(yg-up(low)+.5,0,1);over(np.array((92,126,160),'f')*(.8-np.clip((yg-up(low))/70,0,.5)+nz(W,389,2.4,sx=.7,sy=2.2)*.07)[...,None],sn)
    bg_save(S[0],S[1],'tomb_near')
if __name__=='__main__':
    fine(2)
    for n in sys.argv[1:] or ['castle_tiles','castle_bg']: globals()[n]()
