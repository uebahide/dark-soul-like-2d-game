"""リアルな敵を描く道具。8倍の大きさで形を置き、光・毛並み・色をつけてから、ドットの大きさに縮める。
使い方の見本は wolf.py。これからの敵は全部この描き方で作る（ユーザーの希望）。
ゲームでは flash.gdshader が「色×色」で出すので、描いた色より暗く見える。preview() で実際の見え方を確かめる。
2倍細かい絵（2026-12-31 ユーザーの希望）：HD=2 で、同じ形のまま縦横2倍の細かさで出す。まだ古い絵の敵は、その敵のファイルを動かすと細かくなる。
  動かす前に見る所：finish のあとで im を直に触る所（im[G+1:]＝… は im[(G+1)*HD:]）、Image.new の大きさ（blank(W,H) を使う）、
  いっしょに出す小さな絵（武器・飛ぶ物。ゲームのスクリプトで 0.5倍にする）、sprite_frames を自分で描くスクリプト（/ look を / (look * dens) に）。
  そのあと builder の assets と enemies。確かめるのは テスト foe_row（ならべて見る）"""
import math,os,sys
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
S=8     # 何倍で描いてから縮めるか
HD=int(os.environ.get('HD','2'))     # 絵の細かさ。2＝1ドットを縦横2つに分けた細かい絵（ゲームでは半分の大きさで置く。build_enemies.gd の dens）
def V(a,l): a=math.radians(a);return (math.sin(a)*l,math.cos(a)*l)      # 0=真下、＋=前
def add(p,q): return (p[0]+q[0],p[1]+q[1])
def spline(pts,n=10):
    P=[pts[0]]+list(pts)+[pts[-1]];o=[]
    for i in range(1,len(P)-2):
        a,b,c,d=(np.array(P[k],float) for k in(i-1,i,i+1,i+2))
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    o.append(np.array(P[-2],float));return o
class Art:
    def __init__(s,W,H): s.W,s.H=W,H;s.n=np.random.RandomState(7).rand(H*S,W*S).astype('f');s.rgb=np.zeros((H*S,W*S,3),'f');s.a=np.zeros((H*S,W*S),'f')
    def mask(s,f):
        m=Image.new('L',(s.W*S,s.H*S));f(ImageDraw.Draw(m));return np.asarray(m,'f')/255
    def tube(s,pts):    # 太さの変わる管。点は(x,y,半径)
        q=spline(pts)
        def f(d):
            for i in range(len(q)-1):
                a,b=q[i],q[i+1];n=max(2,int(np.hypot(*(b-a)[:2])*S/3))
                for t in np.linspace(0,1,n):
                    x,y,r=a+(b-a)*t;r=max(r,.3);d.ellipse([(x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S],fill=255)
        return s.mask(f)
    def put(s,m,base,rad=3,fur=.32,ang=0,rough=0,belly=None,shade=1.):
        im=Image.fromarray((m*255).astype('uint8'))
        if rough:   # 毛先でふちをぎざぎざに
            n=Image.fromarray((s.n*255).astype('uint8')).filter(ImageFilter.GaussianBlur(S*.35));n=np.asarray(n,'f');n=(n-n.mean())/n.std()
            b=np.asarray(im.filter(ImageFilter.GaussianBlur(S*rough)),'f')/255;m=((b+n*.13)>.5).astype('f');im=Image.fromarray((m*255).astype('uint8'))
        h=np.sqrt(np.clip(np.asarray(im.filter(ImageFilter.GaussianBlur(rad*S*.5)),'f')/255*2-1,0,1))*rad*S*1.1
        gy,gx=np.gradient(h);nz=1/np.sqrt(gx*gx+gy*gy+1);L=(-gx*-.42+-gy*-.78+.5)*nz
        L=np.clip(.36+L*.62,.08,1.15)
        # 毛並み：のばした雑音
        k=int(S*2.6);acc=np.zeros_like(m);c,d=math.cos(math.radians(ang)),math.sin(math.radians(ang))
        for i in range(k): acc+=np.roll(s.n,(int(round(i*d)),int(round(i*c))),(0,1))
        acc=(acc-acc.mean())/acc.std();L=L*(1+acc*fur*.5)*shade
        col=np.array(base,'f')[None,None]*L[...,None]
        s.rgb=s.rgb*(1-m[...,None])+col*m[...,None];s.a=np.maximum(s.a,m);return m
    def tint(s,m,c,k,blur=.6):
        m=np.asarray(Image.fromarray((np.clip(m,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(S*blur)),'f')/255*k*s.a
        s.rgb=s.rgb*(1-m[...,None])+np.array(c,'f')*m[...,None]
    def poly(s,p): return s.mask(lambda d:d.polygon([(x*S,y*S) for x,y in p],fill=255))
    def finish(s,tone=(.97,.99,1.06),lift=.68):
        """ドットの大きさに縮めて、色をしぼって、ふちどりする。lift が小さいほど明るい。返すのは numpy の絵"""
        W,H=s.W*HD,s.H*HD
        # 縮めて、色をしぼって、ふちどり
        a=np.asarray(Image.fromarray((s.a*255).astype('uint8')).resize((W,H),Image.BOX),'f')/255
        pm=np.stack([np.asarray(Image.fromarray(s.rgb[...,c]*s.a).resize((W,H),Image.BOX)) for c in range(3)],-1)
        c=pm/np.maximum(a,.01)[...,None];on=a>.45
        if HD>1: o_=np.pad(on,1);nb=sum(np.roll(o_,(i,j),(0,1)).astype(int) for i in(-1,0,1) for j in(-1,0,1))[1:-1,1:-1];on=on&(nb>3)      # はなれた小さな点は消す
        if HD>1:    # 細かい所を くっきりさせる（まわりとの差を強める）
            o_=on.astype('f');bl=lambda v:sum(w1*w2*np.roll(v,(i,j),(0,1)) for i,w1 in zip((-2,-1,0,1,2),(.12,.23,.3,.23,.12)) for j,w2 in zip((-2,-1,0,1,2),(.12,.23,.3,.23,.12)));wt=np.maximum(bl(o_),.05)
            c=c+(c-np.stack([bl(c[...,i]*o_)/wt for i in range(3)],-1))*.55
        c=255*(np.clip((c-96)*1.25+100,0,255)/255)**lift*np.array(tone);lum=c.mean(-1,keepdims=True)
        st=15 if HD<2 else 9;q=np.round(lum/st)*st;c=np.clip(c+(q-lum),0,255);k=8 if HD<2 else 6;c=np.round(c/k)*k
        im=np.zeros((H,W,4),'uint8');im[on,:3]=np.clip(c[on],0,255);im[on,3]=255
        pad=np.pad(on,1);ed=(pad[:-2,1:-1]|pad[2:,1:-1]|pad[1:-1,:-2]|pad[1:-1,2:])&~on;im[ed]=(16,12,18,255)
        return im
def px(im,q,col):
    """もとの1ドットの大きさで 点を打つ（目の光など）。細かい絵では 角を少し暗くして、丸く見せる"""
    x,y=int(q[0])*HD,int(q[1])*HD
    if not(0<=x<im.shape[1] and 0<=y<im.shape[0]): return
    im[y:y+HD,x:x+HD]=(*col,255)
    if HD>1: im[y+HD-1,x+HD-1]=(*(int(v*.72) for v in col),255)
def blank(W,H): return Image.new('RGBA',(W*HD,H*HD))
def _mix(a,b,t): return tuple(_mix(u,v,t) for u,v in zip(a,b)) if isinstance(a,tuple) else a+(b-a)*t
def tween(ps,k=2,loop=True):
    """ポーズの間をうめて、なめらかにする（k倍のコマ数）"""
    o=[];n=len(ps)
    for i in range(n if loop else n-1):
        a,b=ps[i],ps[(i+1)%n]
        for j in range(k):
            t=j/k;o.append({q:_mix(a[q],b[q],t) for q in a})
    return o if loop else o+[ps[-1]]
def preview(im,k=5):
    a=np.array(im).astype(float);a[...,:3]=a[...,:3]**2/255;im=Image.fromarray(a.astype('uint8'),'RGBA');return im.resize((im.width*k,im.height*k),0)
def slim(im,k=250):
    """色の数を しぼって、データを小さくする（見た目は ほぼ同じ）"""
    a=np.array(im.convert('RGBA'));al=a[...,3];u=np.unique(al)
    if len(u)>12: return im
    px=a[al>0][:,:3];uq,inv,ct=np.unique(px,axis=0,return_inverse=True,return_counts=True)
    if len(uq)<=k: b=a.copy();b[al==0]=0;return Image.fromarray(b,'RGBA')
    f=uq.astype(float);o=Image.fromarray(uq[None].repeat(1,0),'RGB').quantize(k,method=Image.Quantize.MEDIANCUT,kmeans=0,dither=0);c=np.array(o.getpalette()[:k*3],float).reshape(-1,3)
    w=np.sqrt(ct)
    for _ in range(12):
        d=((f[:,None]-c[None])**2).sum(-1);l=d.argmin(1)
        for j in range(len(c)):
            m=l==j
            if m.any(): c[j]=(f[m]*w[m,None]).sum(0)/w[m].sum()
    l=((f[:,None]-c[None])**2).sum(-1).argmin(1);n=np.round(c[l]).astype('uint8');b=np.zeros_like(a);b[...,3]=al;b[al>0,:3]=n[inv.ravel()]
    return Image.fromarray(b,'RGBA')

def save_small(im,path):
    """色が256までなら、色の表つきの PNG で保存する（ずっと小さい）"""
    a=np.array(im.convert('RGBA'));a[a[...,3]==0]=0;v=a.reshape(-1,4).copy().view('uint32').ravel();u,inv=np.unique(v,return_inverse=True)
    if len(u)>256: im.save(path,optimize=True);return
    c=u.view('uint8').reshape(-1,4);q=Image.fromarray(inv.reshape(a.shape[:2]).astype('uint8'),'P');q.putpalette(c[:,:3].tobytes());q.save(path,optimize=True,transparency=bytes(c[:,3].tolist()))

def shrink(im,k,sharp=.55):
    """できた絵を k 倍に小さくする。まわりの線は描きなおす（tools/enemy_look.json の大きさ。画面の圧迫感をへらすため）"""
    a=np.array(im.convert('RGBA')).astype('f');al=(a[...,3]>127).astype('f');h,w=al.shape;W=int(round(w*k/2))*2;H=int(round(h*k/2))*2
    ink=al*(a[...,:3].max(-1)<=20);pad=np.pad(al,1);edge=(pad[:-2,1:-1]*pad[2:,1:-1]*pad[1:-1,:-2]*pad[1:-1,2:]<.5)*ink;b=al*(1-edge)   # いちばん外の線をはずす
    box=(w/2-W/2/k,h/2-H/2/k,w/2+W/2/k,h/2+H/2/k);x0,y0=max(0,-box[0]),max(0,-box[1]);p=int(math.ceil(max(x0,y0)))+2
    f=lambda c,r=Image.BOX: np.asarray(Image.fromarray(np.pad(c,p)).resize((W,H),r,box=tuple(v+p for v in box)),'f')
    A=f(b);on=A>.42;c=np.stack([f(a[...,i]*b) for i in range(3)],-1)/np.maximum(A,.02)[...,None]
    def bx(q): q=np.pad(q,1);return sum(np.roll(q,(i,j),(0,1)) for i in(-1,0,1) for j in(-1,0,1))[1:-1,1:-1]
    bl=np.stack([bx(c[...,i]*on) for i in range(3)],-1)/np.maximum(bx(on.astype('f')),1)[...,None]
    c=np.clip(c+(c-bl)*sharp,0,255);o=np.zeros((H,W,4),'uint8');o[on,:3]=c[on];o[on,3]=255
    q=np.pad(on,1);ed=(q[:-2,1:-1]|q[2:,1:-1]|q[1:-1,:-2]|q[1:-1,2:])&~on;o[ed]=(16,12,18,255);return Image.fromarray(o,'RGBA')
def look_of(root,name):
    import json,os
    p=os.path.join(root,'tools','enemy_look.json');return json.load(open(p)).get(name,1.) if os.path.exists(p) else 1.

def sheet(root,name,anims,cols=8):
    """anims={名前:(fps,くり返し,[絵…])} を1枚にまとめ、tools/sprite_meta.json に書く"""
    import json,os
    k=look_of(root,name)
    if k!=1: anims={n:(f,l,[shrink(i,k) for i in fs]) for n,(f,l,fs) in anims.items()}
    al=[];an={}
    for n,(fps,loop,fs) in anims.items(): an[n]=dict(start=len(al),n=len(fs),fps=fps,loop=loop);al+=fs
    if HD>1: return _pack(root,name,al,an)
    W,H=al[0].size;im=Image.new('RGBA',(W*cols,H*((len(al)+cols-1)//cols)))
    for i,f in enumerate(al): im.paste(f,(i%cols*W,i//cols*H))
    save_small(slim(im),os.path.join(root,'assets','sprites',name+'.png'))
    _meta(root,name,dict(w=W,h=H,cols=cols,anims=an))
    print(name,len(al),'frames',im.size)

def _meta(root,name,row):
    """sprite_meta.json に1行書く。いくつかの絵を同時に作っても、書きこみが ぶつからないようにする"""
    import json,fcntl
    mp=os.path.join(root,'tools','sprite_meta.json')
    with open(mp,'r+') as f: fcntl.flock(f,fcntl.LOCK_EX);m=json.load(f);m[name]=row;f.seek(0);json.dump(m,f);f.truncate()

def _pack(root,name,al,an):
    """コマの まわりの空きを切りつめ、同じコマは1つにして、1枚につめこむ（一辺4096まで。携帯のため）"""
    W,H=al[0].size;uq={};key=[]
    for f in al:
        b=f.getchannel('A').getbbox() or (0,0,1,1);c=f.crop(b);k=(b,c.tobytes());key.append(k);uq.setdefault(k,c)
    ks=sorted(uq,key=lambda k:-uq[k].height);best=None
    for lim in range(512,4097,128):
        if max(c.width for c in uq.values())+1>lim: continue
        x=y=h=0;at={}
        for k in ks:
            c=uq[k]
            if x+c.width+1>lim: x=0;y+=h;h=0
            at[k]=(x,y);x+=c.width+1;h=max(h,c.height+1)
        t=y+h
        if t<=4096 and (best is None or lim*t<best[0]): best=(lim*t,lim,t,at)
    assert best,name+'：1枚に入りきらない'
    _,w,h,at=best;im=Image.new('RGBA',(w,h))
    for k in ks: im.paste(uq[k],at[k])
    save_small(slim(im),os.path.join(root,'assets','sprites',name+'.png'))
    _meta(root,name,dict(w=W,h=H,cols=1,dens=HD,rects=[[*at[k],k[0][2]-k[0][0],k[0][3]-k[0][1],k[0][0],k[0][1]] for k in key],anims=an))
    print(name,len(al),'frames',len(uq),'unique',im.size,'%.1f MB'%(w*h*4/1e6))

# ---------- 小さい部品をたくさん重ねる敵（骸骨など）用。部品のまわりだけ計算するので速い ----------
class Parts:
    """tube＝[(x,y,太さ)…] の管、poly＝[(x,y)…] の面。重ねた部品の下に影が落ちる"""
    def __init__(s,W,H):
        s.W,s.H=W,H;s.rgb=np.zeros((H*S,W*S,3),'f');s.a=np.zeros((H*S,W*S),'f')
        r=np.random.RandomState(3);s.n=r.rand(H*S,W*S).astype('f')
        def soft(k,seed):
            t=np.random.RandomState(seed).rand(H*S//k+2,W*S//k+2)*255
            t=np.asarray(Image.fromarray(t.astype('uint8')).resize((W*S+k,H*S+k),Image.BICUBIC),'f')[:H*S,:W*S];return (t-t.mean())/t.std()
        s.blot=soft(S*2,5);s.grit=soft(max(2,S//3),6)
        # 細かい絵の描きこみ：ひび・しわ・血管のような細い線（雑音の 0 に近い所）と、小さなあな
        s.vein=np.exp(-(soft(int(S*1.7),11)/.085)**2)+.7*np.exp(-(soft(int(S*.9),12)/.1)**2) if HD>1 else None
        s.pore=np.clip(soft(max(2,S//2),13)-1.35,0,1) if HD>1 else None
    def _mask(s,tubes,polys,pad):
        xs=[];ys=[]
        for t in tubes: xs+=[p[0]-p[2] for p in t]+[p[0]+p[2] for p in t];ys+=[p[1]-p[2] for p in t]+[p[1]+p[2] for p in t]
        for q in polys: xs+=[p[0] for p in q];ys+=[p[1] for p in q]
        x0=max(0,int((min(xs)-pad)*S));y0=max(0,int((min(ys)-pad)*S));x1=min(s.W*S,int((max(xs)+pad)*S)+1);y1=min(s.H*S,int((max(ys)+pad)*S)+1)
        if x1-x0<4 or y1-y0<4: return None,None
        im=Image.new('L',(x1-x0,y1-y0));d=ImageDraw.Draw(im)
        for q in polys: d.polygon([(p[0]*S-x0,p[1]*S-y0) for p in q],fill=255)
        for t in tubes:
            q=spline(t,6) if len(t)>2 else [np.array(p,float) for p in t]
            for i in range(len(q)-1):
                a,b=q[i],q[i+1]
                for k in np.linspace(0,1,max(2,int(np.hypot(*(b-a)[:2])*S/2.5))):
                    x,y,r=a+(b-a)*k;x=x*S-x0;y=y*S-y0;r=max(r,.15)*S;d.ellipse([x-r,y-r,x+r,y+r],fill=255)
        return im,(slice(y0,y1),slice(x0,x1))
    def put(s,base,tubes=(),polys=(),rad=1.6,shade=1.,grit=.06,blot=.0,blotc=(90,60,40),lines=0,ang=90,drop=.5):
        im,z=s._mask(tubes,polys,2)
        if im is None: return
        m=np.asarray(im,'f')/255
        if drop:    # 下の部品に落ちる影
            sh=np.asarray(im.filter(ImageFilter.GaussianBlur(S*.7)),'f')/255;s.rgb[z]*=(1-np.clip(np.roll(sh,(int(S*.5),int(S*.2)),(0,1)),0,1)*drop)[...,None]
        h=np.sqrt(np.clip(np.asarray(im.filter(ImageFilter.GaussianBlur(rad*S*.45)),'f')/255*2-1,0,1))*rad*S*1.05
        gy,gx=np.gradient(h);nz=1/np.sqrt(gx*gx+gy*gy+1);L=np.clip(.4+(gx*.42+gy*.78+.5)*nz*.6,.12,1.15)
        L=L*(1+s.grit[z]*grit)
        if HD>1:
            if blot or grit>.1: L=L*(1-np.clip(s.vein[z],0,1)*min(.34,.12+blot*.3)-s.pore[z]*.3)      # しわ・ひび・あな
            e=np.asarray(im.filter(ImageFilter.GaussianBlur(S*.22)),'f')/255
            up_=np.clip(np.roll(e,(int(S*.3),int(S*.16)),(0,1)),0,1);L=L+np.clip(m-up_,0,1)*.42*np.clip(shade,.2,1)     # 左上のふちに 細い光
            L=L*(1-np.clip(m-np.roll(e,(-int(S*.3),-int(S*.12)),(0,1)),0,1)*.35)      # 右下のふちは 暗く
        if lines:
            c,d=math.cos(math.radians(ang)),math.sin(math.radians(ang));n=s.n[z];acc=np.zeros_like(n)
            for i in range(S*2): acc=acc+np.roll(n,(int(round(i*d)),int(round(i*c))),(0,1))
            L=L*(1+(acc-acc.mean())/(acc.std()+1e-6)*lines)
        col=np.array(base,'f')[None,None]*np.ones(m.shape+(1,),'f')
        if blot:
            k=np.clip(s.blot[z]*.5+.35,0,1)[...,None]*blot;col=col*(1-k)+np.array(blotc,'f')*k
        s.rgb[z]=s.rgb[z]*(1-m[...,None])+col*(L*shade)[...,None]*m[...,None];s.a[z]=np.maximum(s.a[z],m)
    def tint(s,c,k,tubes=(),polys=(),blur=.3):
        im,z=s._mask(tubes,polys,2)
        if im is None: return
        m=(np.asarray(im.filter(ImageFilter.GaussianBlur(S*blur)),'f')/255*k*s.a[z])[...,None];s.rgb[z]=s.rgb[z]*(1-m)+np.array(c,'f')*m
    finish=Art.finish
