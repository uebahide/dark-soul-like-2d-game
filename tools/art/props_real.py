"""リアルな飾りと仕かけの絵（ステージ担当）。python3 tools/art/props_real.py [名前…]
敵の絵と同じ道具（monsters/realistic.py の Parts：8倍で描いて光と影をつけ、縮める）を使う。"""
import os,sys,math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
H0=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[H0,H0+'/monsters']
from realistic import Parts
import realistic as RL
import env_real as E
P=E.R+'/props/'
IRON=(92,94,108);DARKIRON=(58,60,72);WOOD=(112,76,48);DWOOD=(78,52,36);STONE=(126,122,132);GOLD=(196,150,70);BONE=(190,180,156);BRASS=(176,132,64)
Z=1     # 出す絵の細かさ。HD にある物は2（assets/props/◯◯.ctex。ゲームの中の大きさは同じ）
HD=None      # None＝ぜんぶ
def hi(on):
    global Z
    Z=RL.HD=2 if on else 1;E.fine(Z)
def store(im,name):
    if not isinstance(im,Image.Image): im=Image.fromarray(np.clip(im,0,255).astype('uint8'))
    if Z==1: im.save(P+name+'.png',optimize=True)
    else:
        import hd;hd.save(im,'props/'+name,Z)
def box(x0,y0,x1,y1): return [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
def ring(cx,cy,rx,ry,r,n=28,a0=0,a1=360): return [(cx+math.cos(math.radians(a0+(a1-a0)*i/n))*rx,cy+math.sin(math.radians(a0+(a1-a0)*i/n))*ry,r) for i in range(n+1)]
def out(p,name,lift=.86,tone=(1,.99,1.02)):
    im=Image.fromarray(p.finish(tone,lift));
    if name: store(im,name)
    return im
def flame(im,cx,by,h,w,f,n,seed=0,hot=1.):
    """ゆらぐ炎を im にかく。f/n で1周する"""
    a=np.array(im).astype('f');H,W=a.shape[:2];yy,xx=np.mgrid[0:H,0:W].astype('f')/Z;t=(by-yy)/h;ph=f/n*2*math.pi
    sway=(np.sin(ph+t*5+seed)*.9+np.sin(ph*2-t*9+seed*2)*.5)*np.clip(t,0,1)*w*.38
    lick=1+.16*np.sin(ph*2+xx*1.7+seed)+.12*np.sin(ph+xx*2.9)
    hw=w*np.clip(1-t/lick,0,1)**.62*np.clip(t*5+.55,0,1);d=np.abs(xx-cx-sway)/np.maximum(hw,.01);v=np.where((t>-.06)&(t<lick)&(hw>.3),np.clip(1.15-d,0,1),0)
    heat=v*(1.25-t*.75)*hot;cols=np.array([(120,26,14),(214,72,22),(250,140,38),(255,206,92),(255,246,206)],'f');k=np.clip(heat*4.6-.35,0,4)
    c=np.stack([np.interp(k,range(5),cols[:,i]) for i in range(3)],-1);al=np.clip(v*3.2,0,1)[...,None];m=al*(k[...,None]>.05)
    a[...,:3]=a[...,:3]*(1-m)+np.round(c/8)*8*m;a[...,3]=np.maximum(a[...,3],m[...,0]*255*(np.clip(1.5-t*.8,.45,1)));return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def strip(fs,name):
    w,h=fs[0].size;s=Image.new('RGBA',(w*len(fs),h))
    for i,f in enumerate(fs): s.paste(f,(i*w,0))
    store(s,name)
def torch():
    p=Parts(24,40);p.put(DWOOD,[[(12,38,1.1),(12,20,1.7)]],lines=.2);p.put(IRON,[[(6,34,.7),(9,36,.8),(12,32,.9)]]);p.put(IRON,polys=[box(4,27,7,39)]);p.put(DARKIRON,[[(9,25,.8),(15,25,.8)],[(9,20,.8),(15,20,.8)]])
    p.put(IRON,polys=[[(7.5,16),(16.5,16),(15,22),(9,22)]]);b=out(p,None);strip([flame(b,12,17,15,4.4,f,8) for f in range(8)],'torch')
def candle():
    p=Parts(20,24);WAX=(214,200,166)
    for x,t,r in((5,13,1.5),(10,9,1.8),(15,15,1.4)): p.put(WAX,[[(x,22,r+.3),(x,t,r)]],shade=1.05)
    p.put(WAX,[[(2,22.6,1.2),(10,22,1.6),(18,22.6,1.1)]]);b=out(p,None)
    for x,t in((5,12),(10,8),(15,14)): b=flame(b,x,t,5.5,1.7,x,16,x)
    store(b,'candle')
def chain():
    p=Parts(8,64)
    for y in range(-4,68,8): p.put(IRON,[ring(4,y+4,1.9,3.2,.55,14)],blot=.5,blotc=(96,52,34));p.put(DARKIRON,[[(4,y+7,.6),(4,y+9.5,.6)]])
    out(p,'chain')
def banner():
    W,H=28,72;q=4*Z;yy,xx=np.mgrid[0:H*q,0:W*q].astype('f')/q;fold=np.sin((xx+np.sin(yy*.07)*1.6)*.95)+.4*np.sin(xx*2.1+yy*.03);L=.78+.24*fold-.004*yy
    c=np.array((138,30,38),'f')*L[...,None];n=E.fbm(H*q,W*q,5,1.6);c*=(1+n*.05)[...,None]
    if Z>1: wv=np.sin(yy*2*math.pi/1.1)*np.sin(xx*2*math.pi/1.1);c*=(1+wv*.05)[...,None];st=E.smooth(.9,2.,E.fbm(H*q,W*q,15,2.2));c*=(1-st*.3)[...,None]      # 布目と しみ
    d=np.abs(xx-14)/7+np.abs(yy-27)/11;g=((d<1)&(d>.72))|(np.abs(xx-14)<.9)&(yy>14)&(yy<52)|(np.abs(yy-27)<.9)&(np.abs(xx-14)<8)|((np.abs(xx-14)>9.6)&(np.abs(xx-14)<10.6))
    c=np.where(g[...,None],np.array(GOLD,'f')*L[...,None]*1.05,c)
    edge=62+np.where(np.abs(xx-14)<11,-np.abs(((xx-3)%7.4)-3.7)*1.8,0)+n*1.2;m=(np.abs(xx-14)<11.4)&(yy>3)&(yy<edge);hole=(E.fbm(H*q,W*q,9,2.6)>1.9)&(yy>40);m&=~hole
    a=m.astype('f');c=(c*a[...,None]).reshape(H*Z,4,W*Z,4,3).mean((1,3));al=a.reshape(H*Z,4,W*Z,4).mean((1,3));c=c/np.maximum(al,.01)[...,None]
    im=np.dstack([np.round(np.clip(c,0,255)/7)*7,(al>.45)*255]).clip(0,255).astype('uint8');im=Image.fromarray(im)
    p=Parts(28,72);p.put(BRASS,[[(1.5,2.5,1.1),(26.5,2.5,1.1)]]);im.alpha_composite(out(p,None));store(im,'banner')
def statue():
    p=Parts(48,88);S=STONE;k=dict(grit=.10,blot=.35,blotc=(70,84,70))
    p.put(S,polys=[box(5,78,43,87)],**k);p.put(S,polys=[box(9,71,39,78)],**k)
    p.put(S,polys=[[(15,71),(16,40),(32,40),(34,71)]],lines=.28,ang=90,**k)            # 長い衣
    p.put(S,[[(15,34,4.6),(24,30,6),(33,34,4.6)],[(24,30,7),(24,46,6)]],**k)
    p.put(S,[[(14,35,3.4),(13,46,2.6),(21,51,2.2)],[(34,35,3.4),(35,46,2.6),(27,51,2.2)]],**k)
    p.put(S,[[(24,18,5.2),(24,23,4.4)]],**k);p.put(S,polys=[[(17.5,21),(18.5,12),(24,7),(29.5,12),(30.5,21),(27.5,27),(27.5,17),(20.5,17),(20.5,27)]],**k)
    p.put((40,38,46),polys=[box(20.8,18,27.2,20)]);p.put((168,166,176),polys=[[(22.6,50),(25.4,50),(25,76),(24,79),(23,76)]]);p.put(S,[[(18,50,1.2),(30,50,1.2)],[(24,43,1.1),(24,50,1.1)]]);out(p,'statue')
def throne():
    p=Parts(64,96);K=(92,78,92)
    p.put(K,polys=[[(12,94),(13,24),(22,9),(32,3),(42,9),(51,24),(52,94)]],grit=.1);p.put((112,28,38),polys=[[(19,62),(19,28),(26,17),(32,13),(38,17),(45,28),(45,62)]],lines=.12)
    p.put(K,polys=[box(6,62,58,72)]);p.put((122,30,40),polys=[box(16,58,48,64)]);p.put(K,polys=[box(10,72,54,95)],lines=.1,ang=0);p.put(K,[[(8,44,3.4),(8,64,3)],[(56,44,3.4),(56,64,3)]])
    p.put(GOLD,[[(13,24,1),(22,9,1.1),(32,3,1.3),(42,9,1.1),(51,24,1)],[(6,62,1),(58,62,1)],[(10,74,.8),(54,74,.8)]])
    for x,y in((13,23),(22,8),(32,4),(42,8),(51,23),(8,42),(56,42)): p.put(GOLD,[[(x,y,2),(x,y+.1,2)]])
    out(p,'throne')
def skulls():
    p=Parts(32,18)
    for a,b in(((3,16),(14,14)),((12,17),(27,15)),((20,13),(30,16.5))): p.put(BONE,[[(*a,1.1),(*b,.9)]],blot=.4)
    for x,y in((8,11),(18,12),(25,13.5),(14,6.5)):
        p.put(BONE,[[(x,y,3.6),(x+.6,y-.2,3.5)],[(x+.8,y+2.6,2.2),(x+1.2,y+3.2,1.9)]],blot=.35);p.put((24,18,20),[[(x-.6,y+.6,.95),(x-.6,y+.7,.95)],[(x+2.2,y+.6,.95),(x+2.2,y+.7,.95)]],drop=0)
    out(p,'skulls')
def portcullis():
    p=Parts(48,80)
    for x in range(4,48,10): p.put(IRON,[[(x,-2,1.5),(x,72,1.5),(x,79,.4)]],blot=.6,blotc=(98,54,36))
    for y in(8,28,48,66): p.put(DARKIRON,[[(-2,y,1.5),(50,y,1.5)]],blot=.6,blotc=(98,54,36));[p.put(IRON,[[(x,y,1.1),(x,y+.1,1.1)]]) for x in range(4,48,10)]
    out(p,'portcullis')
def gate():      # 近道・水晶のとびら
    p=Parts(20,48);p.put(DWOOD,polys=[box(3,0,17,48)],lines=.25,ang=90)
    for x in(7.6,12.4): p.put((40,28,22),[[(x,0,.35),(x,48,.35)]],drop=0)
    for y in(7,24,41): p.put(IRON,polys=[box(2,y-2,18,y+2)],blot=.5,blotc=(98,54,36));[p.put(IRON,[[(x,y,.9),(x,y+.1,.9)]]) for x in(5,10,15)]
    out(p,'gate')
def platforms():
    p=Parts(48,12);p.put(DARKIRON,polys=[box(0,4,48,9)]);p.put(WOOD,polys=[box(0,0,48,5)],lines=.25,ang=0)
    for x in(12,24,36): p.put((40,28,22),[[(x,0,.4),(x,5,.4)]],drop=0)
    for x in(3,24,45): p.put(IRON,[[(x,6.5,1.2),(x,6.6,1.2)]])
    out(p,'platform')
    p=Parts(32,14)
    for a,b,q in((0,11,11),(11.4,21,12),(21.4,32,10)): p.put((146,136,136),polys=[[(a,0),(b,0),(b-.6,q-1),((a+b)/2,q+1),(a+.8,q-1.5)]],grit=.12,rad=1.2)
    p.put((40,34,40),[[(14,2,.3),(16,5,.3),(15,9,.3)],[(26,1,.3),(24,5,.3)]],drop=0);out(p,'falling_floor')
def chandelier():
    p=Parts(88,48)
    p.put(DARKIRON,[[(44,0,1),(44,12,1)],[(44,10,.7),(10,32,.7)],[(44,10,.7),(78,32,.7)],[(44,10,.7),(30,36,.7)],[(44,10,.7),(58,36,.7)]])
    p.put(BRASS,[ring(44,34,37,6,1.7)],blot=.3,blotc=(70,50,30));p.put(BRASS,[[(44,10,3),(44,15,2)],[(44,38,3),(44,43,1)]])
    pts=[(7,33),(18,38),(31,40),(44,41),(57,40),(70,38),(81,33)]
    for x,y in pts: p.put((214,200,166),[[(x,y-2,1.3),(x,y-9,1.2)]]);p.put(BRASS,[[(x-2,y-1,1),(x+2,y-1,1)]])
    b=out(p,None);fs=[]
    for f in range(4):
        q=b
        for i,(x,y) in enumerate(pts): q=flame(q,x,y-10,6,1.8,f,4,i*1.3)
        fs.append(q)
    strip(fs+[b],'chandelier')
def cleat():     # くさりの止め具（たたくとシャンデリアが落ちる）
    p=Parts(28,40);p.put(DWOOD,polys=[box(5,4,23,38)],lines=.2);p.put(IRON,[[(8,8,.9),(8,9,.9)],[(20,8,.9),(20,9,.9)],[(8,34,.9),(8,35,.9)],[(20,34,.9),(20,35,.9)]])
    p.put(BRASS,[ring(14,21,7,7,1.5)]);p.put(IRON,[[(14,21,1.4),(22,13,1.1)]]);p.put((190,50,40),[[(22,13,1.9),(23,12,1.9)]]);p.put(IRON,[[(14,21,2),(14,21.1,2)]])
    out(p,'cleat')
def gear():
    for n,R,T in(('gear_big',62,18),('gear_small',34,12)):
        W=R*2+4;c=W/2;p=Parts(W,W);teeth=[]
        for i in range(T):
            a=2*math.pi*i/T;q=[];
            for da,r in((-.10,R-9),(-.065,R),(.065,R),(.10,R-9)): q.append((c+math.cos(a+da*18/T)*r,c+math.sin(a+da*18/T)*r))
            teeth.append(q)
        k=dict(grit=.09,blot=.55,blotc=(98,60,36));p.put(BRASS,polys=teeth,**k);p.put(BRASS,[ring(c,c,R-12,R-12,4.2,48)],**k)
        for i in range(6): a=math.pi/3*i;p.put(DARKIRON,[[(c,c,3.2),(c+math.cos(a)*(R-14),c+math.sin(a)*(R-14),2)]],**k)
        p.put(BRASS,[[(c,c,8 if R>50 else 5),(c,c+.1,8 if R>50 else 5)]],**k);p.put(DARKIRON,[[(c,c,3),(c,c+.1,3)]]);out(p,n)
def trapdoor():
    p=Parts(64,16);p.put(DWOOD,polys=[box(0,0,64,13)],lines=.28,ang=0)
    for x in(16,32,48): p.put((40,28,22),[[(x,0,.4),(x,13,.4)]],drop=0)
    for x in(5,59): p.put(IRON,polys=[box(x-3,-1,x+3,14)],blot=.5,blotc=(98,54,36))
    p.put(IRON,[ring(32,6,3,3,.8)]);out(p,'trapdoor')
def merlon():     # 城壁の、のこぎり形の低いかべ
    p=Parts(28,24);r=np.random.RandomState(2);S=(118,110,120)
    for y,xs in((16,(0,13,28)),(8,(0,8,20,28)),(0,(1,15,27))):
        for a,b in zip(xs,xs[1:]): p.put(tuple(int(v*r.uniform(.86,1.1)) for v in S),polys=[box(a+.3,y+.3,b-.3,y+8)],grit=.12,blot=.3,blotc=(70,76,64),rad=1.3)
    p.put((156,146,150),polys=[box(0,-.5,28,2)],grit=.1);out(p,'merlon')
def barrel():
    p=Parts(30,34);p.put(WOOD,polys=[[(6,2),(24,2),(28,17),(24,33),(6,33),(2,17)]],lines=.28,ang=90,rad=5)
    for x in(9,15,21): p.put((44,30,22),[[(x,3,.35),(15+(x-15)*1.25,17,.35),(x,32,.35)]],drop=0)
    for y,w in((6,10.4),(14,12.6),(21,12.6),(29,10.4)): p.put(IRON,[[(15-w,y,.9),(15,y+1,1),(15+w,y,.9)]],blot=.5,blotc=(98,54,36))
    out(p,'barrel')
def crate():
    p=Parts(28,26);p.put(WOOD,polys=[box(1,1,27,25)],lines=.25,ang=0);p.put(DWOOD,[[(4,22,1.4),(24,4,1.4)]],lines=.2)
    for q in(box(1,1,27,4.5),box(1,21.5,27,25),box(1,1,4.5,25),box(23.5,1,27,25)): p.put(WOOD,polys=[q],lines=.2)
    out(p,'crate')
def bookshelf():      # 横48・たて64。たてにくり返せる
    p=Parts(48,64);r=np.random.RandomState(4);p.put((46,32,26),polys=[box(0,0,48,64)],lines=.15)
    cols=[(122,40,38),(46,72,58),(56,58,96),(132,98,52),(82,46,70),(96,84,70),(60,40,34)]
    for s in range(4):
        y=s*16+13;x=4
        while x<43:
            w=r.uniform(2,4.2);h=r.uniform(8,11.5)
            if r.rand()<.13: x+=r.uniform(3,7);continue
            t=r.uniform(-1,1)*(r.rand()<.25)*2;c=cols[r.randint(7)];p.put(c,polys=[[(x,y),(x+w,y),(x+w+t,y-h),(x+t,y-h)]],rad=1)
            if r.rand()<.6: p.put(GOLD,[[(x+.6+t*.7,y-h*.75,.3),(x+w-.6+t*.7,y-h*.75,.3)]],drop=0)
            x+=w+.25
        p.put(DWOOD,polys=[box(0,y,48,y+3)],lines=.2,ang=0)
    for x in(0,45): p.put(DWOOD,polys=[box(x,-2,x+3,66)],lines=.2)
    out(p,'bookshelf')
def armor():
    p=Parts(30,50);S=(140,144,158);p.put(DWOOD,polys=[box(6,45,24,50)]);p.put(DARKIRON,[[(11,44,2),(12,30,2.6)],[(19,44,2),(18,30,2.6)]]);p.put(S,[[(15,18,6),(15,28,4.6)]],blot=.3);p.put(S,[[(8,16,3.6),(7,26,2)],[(22,16,3.6),(23,26,2)]],blot=.3)
    p.put(S,[[(15,7,4),(15,10,3.6)]]);p.put((20,18,24),polys=[box(12,7.4,18.4,9)]);p.put((130,30,38),[[(15,3,1.6),(10,1.5,1.2),(6,4,.6)]]);p.put(S,[[(24,4,.5),(24,44,.6)]]);out(p,'armor')
def rubble():
    p=Parts(48,20);r=np.random.RandomState(8)
    for i in range(20):
        x=24+r.normal()*8.5;s=r.uniform(2,4.4);y=17.5-max(0,(1-abs(x-24)/20))*(19-i)*.62
        p.put((120+r.randint(20),112+r.randint(16),116),polys=[[(x+math.cos(a)*s*r.uniform(.7,1.15),min(19.5,y+math.sin(a)*s*.75)) for a in np.linspace(0,6.28,7)[:-1]]],grit=.12,rad=1.2)
    out(p,'rubble')
def column():
    W=36;K=4*Z
    for n,H,f in(('column_top',28,0),('column_mid',64,1),('column_base',24,2)):
        yy,xx=np.mgrid[0:H*K,0:W*K].astype('f')/K;c0=W/2;hw=np.full_like(xx,10.)
        if f==0: hw=np.where(yy<6,17,np.where(yy<9,14.5,np.where(yy<18,10+(18-yy)*.42,np.where(yy<21,11.6,10))))
        if f==2: hw=np.where(yy>15,16.5,np.where(yy>10,13.6,np.where(yy>7,11.6,10)))
        u=(xx-c0)/hw;m=np.abs(u)<1;nx=np.clip(u,-1,1);L=.30+.85*np.clip(-nx*.62+np.sqrt(1-nx*nx)*.62,0,1)
        shaft=(hw<10.5);L=np.where(shaft,L*(1+.16*np.cos(np.arcsin(nx)*14)),L);gy=np.gradient(hw,axis=0)*K;L*=np.where(gy>.3,.68,np.where(gy<-.3,1.3,1))
        j=np.minimum((yy+0)%32,32-(yy%32)) if f==1 else 9+0*yy;L*=.6+.4*np.clip(j/.9,0,1)
        if f==0: L*=np.clip(.62+yy*.03,0,1)
        n1=E.fbm(H*K,W*K,7+f,1.6);n2=E.fbm(H*K,W*K,17+f,2.4,sx=.5,sy=3.);
        if Z>1: cr=np.abs(E.fbm(H*K,W*K,27+f,2.1));ck=(1-E.smooth(0,.045,cr))*(n2>-.2);pt=E.smooth(1.6,2.4,E.fbm(H*K,W*K,37+f,1.2,lo=12));L*=1-ck*.45-pt*.22      # ひびと 欠け
        c=np.array((128,122,134),'f')*(L*(1+n1*.06)*(1-.2*np.clip(n2,0,1)))[...,None]
        a=m.astype('f');cc=(c*a[...,None]).reshape(H*Z,4,W*Z,4,3).mean((1,3));al=a.reshape(H*Z,4,W*Z,4).mean((1,3));cc/=np.maximum(al,.01)[...,None]
        store(np.dstack([np.round(cc/6)*6,(al>.5)*255]),n)
def frame(name,W,H,sd,bars,seed,ring_w=7,ragged=0.):
    """窓わく。sd(x,y)＝あなの内がわが負。ピンク＝奥の壁（シェーダーが石の絵にかえる）、すき通る所＝外の景色"""
    k=3;z=k*Z;yy,xx=np.mgrid[0:H*z,0:W*z].astype('f')/z;n=E.fbm(H*z,W*z,seed,3. if ragged and Z>1 else 2.0);d=sd(xx,yy)+n*ragged;n1=E.fbm(H*z,W*z,seed+1,1.5)
    gy,gx=np.gradient(d,1/z);c=np.zeros((H*z,W*z,3),'f');c[:]=(255,0,255);al=np.ones((H*z,W*z),'f')
    inr=(d>0)&(d<ring_w+(n1*1.6 if ragged else 0));ang=np.arctan2(yy-H*.42,xx-W/2);j=np.abs(((ang*W*.5/11)%1)-.5) if not ragged else .3+0*ang
    L=(.62+.42*(-gx*.4-gy*.75))*np.clip(1.15-np.abs(d/ring_w-.45)*.55,0,2)*np.where(j>.46,.5,1)*(1+n1*.09)
    if Z>1: ck=1-E.smooth(0,.05,np.abs(E.fbm(H*z,W*z,seed+7,2.1)));pt=E.smooth(1.5,2.4,E.fbm(H*z,W*z,seed+8,1.2,lo=14));L=L*(1-ck*.4-pt*.25)      # ひびと欠け
    c[inr]=(np.array((132,122,128),'f')*L[...,None])[inr]
    rev=(d<=0)&(d>-4.5);Lr=np.clip(.35+gx*-.55+gy*.1+.12,.2,1.25)          # 石の厚み：夕日が当たる内がわ
    c[rev]=(np.array((206,128,92),'f')*Lr[...,None]*(1+n1[...,None]*.06))[rev];hole=d<=-4.5;al[hole]=0
    if bars is not None:
        b=bars(xx,yy)&hole;c[b]=(np.array((44,34,44),'f')*(1+n1*.1)[...,None])[b];al[b]=1
    pink=(d>=ring_w+(n1*1.6 if ragged else 0));sh=(d>=ring_w)&(d<ring_w+1.2)
    c[sh&~inr]=(26,22,30);pink&=~sh
    a4=al.reshape(H*Z,k,W*Z,k).mean((1,3));pk=pink.reshape(H*Z,k,W*Z,k).mean((1,3))>.5;w=(al*(~pink))[...,None];cc=(c*w).reshape(H*Z,k,W*Z,k,3).sum((1,3))/np.maximum(w.reshape(H*Z,k,W*Z,k,1).sum((1,3)),.01)
    cc=np.round(cc/6)*6;cc[pk]=(255,0,255);store(np.dstack([cc,(a4>.5)*255]),name)
def windows():
    def arch(W,H,m,point=1.25):       # とがりアーチ
        cx=W/2;hw=cx-m;R=hw*point*1.0;oy=m+math.sqrt(max(1,(R)**2-(R-hw)**2))
        def sd(x,y):
            u=np.abs(x-cx);top=np.hypot(u+R-hw,y-oy)-R;return np.where(y<oy,top,np.maximum(u-hw,y-(H-m)))
        return sd
    def bars(W,cols,rows): return lambda x,y:(np.abs(((x-W/2)/cols+.5)%1-.5)*cols<.9)|(np.abs((y%rows)-rows/2)<.8)
    frame('window_big',112,176,arch(112,176,12),lambda x,y:((np.abs(np.abs(x-56)-15)<1.3)|(np.abs((y%34)-17)<.8)),3)
    frame('window_tall',48,112,arch(48,112,9),bars(48,30,26),5,6)
    def hole(x,y):      # 石が1つずつ ぬけたような、ぎざぎざの穴
        r=np.random.RandomState(6);row=np.floor(y/11).astype(int);L=r.uniform(-9,9,40)[row];Rr=r.uniform(-9,9,40)[row];q=np.sqrt(np.clip(1-((np.floor(y/11)*11+5-62)/54)**2,0,1))*62
        d=np.maximum(np.maximum((88-q+L)-x,x-(88+q+Rr)),np.maximum(11-y,y-110));return E.blur(np.where(q<5,20,d).astype('f'),3.2*Z)
    frame('wall_hole',176,128,hole,None,8,6,ragged=.7)
    a30=math.radians(30)
    def hands(x,y):
        u,v=x-80,y-80;d=np.hypot(u,v);an=np.arctan2(v,u);tick=(np.abs(((an/a30+.5)%1)-.5)*a30*d<1.5)&(d>48)
        def hand(deg,l,w): c,s_=math.cos(math.radians(deg)),math.sin(math.radians(deg));t=u*c+v*s_;return (t>-10)&(t<l)&(np.abs(-u*s_+v*c)<w*(1.2-t/l))
        return tick|(np.abs(d-46)<.9)|(d<5)|hand(-62,52,3)|hand(38,34,3.6)
    frame('window_clock',160,160,lambda x,y:np.hypot(x-80,y-80)-68,hands,9,8)
    # 窓からさす光（足して明るくする絵）
    yy,xx=np.mgrid[0:150*Z,0:150*Z].astype('f')/Z;t=yy/150;l=60-t*58;m=np.clip((xx-l)/9,0,1)*np.clip((l+72-xx)/9,0,1)*(1-t)**1.1*np.clip(t*7,0,1)*(.8+.2*np.sin((xx+yy*.39)*.42));a=np.clip(m*105,0,255)
    store(np.dstack([np.full_like(a,255),np.full_like(a,176),np.full_like(a,110),a]),'sunbeam')
    Image.fromarray(np.dstack([np.full((9,1),255)]*3+[np.linspace(40,220,9)[:,None]]).astype('uint8')).save(P+'rain.png')
def cage():      # つるした おり。中に がいこつ
    p=Parts(26,48);R=(98,54,36)
    p.put(IRON,[[(13,0,.8),(13,9,.8)]],blot=.6,blotc=R);p.put(IRON,[ring(13,20,8.4,1.6,.7)],blot=.6,blotc=R)
    p.put(BONE,[[(13,27,2.9),(13.4,27,2.8)],[(13.6,29.5,1.7),(13.8,30.2,1.5)],[(12,32,1.3),(11,40,1.6)],[(11,40,.9),(17,43,.9)],[(12,34,.7),(8,40,.6)]],blot=.4)
    p.put((22,18,18),[[(12,27.4,.8),(12,27.5,.8)],[(14.4,27.4,.8),(14.4,27.5,.8)]],drop=0)
    for x in(4.6,9.2,13.2,17.2,21.4): p.put(IRON,[[(13+(x-13)*.3,9,.75),(x,15,.75),(x,44,.75)]],blot=.6,blotc=R)
    p.put(DARKIRON,polys=[box(3,43,23,46)],blot=.6,blotc=R);p.put(IRON,[ring(13,15,8.4,1.2,.65)],blot=.6,blotc=R);out(p,'cage')
def cellbars():   # 牢の鉄ごうし（64×80、1マス＝16）。横にならべられる
    p=Parts(64,80);R=(98,54,36)
    for x in range(4,64,8): p.put(IRON,[[(x,-2,1.15),(x,82,1.15)]],blot=.7,blotc=R)
    for y in(6,40,74): p.put(DARKIRON,polys=[box(-2,y-2,66,y+2)],blot=.7,blotc=R)
    out(p,'cellbars')
def cave():       # 岩のつらら（天井に）と、水にたれるコケ
    for n,W,H,sd in(('stalactite',48,64,3),('stalactite_s',32,36,6)):
        r=np.random.RandomState(sd);p=Parts(W,H)
        for _ in range(4 if W>40 else 3):
            x=r.uniform(8,W-8);h=r.uniform(.5,.98)*H;w=r.uniform(4,7);p.put((72,92,96),polys=[[(x-w,-3),(x-w*.6,h*.35),(x-w*.2,h*.75),(x+.5,h),(x+w*.4,h*.6),(x+w,-3)]],grit=.12,rad=1.6)
        out(p,n)
    r=np.random.RandomState(5);p=Parts(48,30)
    for x in np.arange(1,48,1.9): h=r.uniform(6,28)*(.5+.5*math.sin(x*.35)**2);p.put((52+r.randint(16),92+r.randint(24),56),[[(x,-1,1.1),(x+r.uniform(-1,1),h*.6,.8),(x+r.uniform(-1.6,1.6),h,.35)]],drop=0)
    out(p,'moss')
def waterfall():  # たてに くり返せる滝（64×128）。動きは assets/shaders/waterfall.gdshader
    W,H=64*Z,128*Z;n=E.fbm(H,W,4,1.5,sx=.16,sy=2.4)+.5*E.fbm(H,W,5,1.2,sx=.1,sy=1.2)+(.35*E.fbm(H,W,6,1.,sx=.2,sy=1.6,lo=10) if Z>1 else 0);v=np.clip(.5+n*.24,0,1)[...,None]
    c=np.array((58,120,136),'f')*(1-v)+np.array((206,240,238),'f')*v;store(np.round(np.clip(c,0,255)/6)*6,'waterfall')
def glass(name,seed,panes,lead):      # ステンドグラス：わくの あなに、色ガラスを入れる（半分すける）
    import hd
    im=np.array(hd.load('props/'+name).convert('RGBA')).astype('f');H,W=im.shape[:2];yy,xx=np.mgrid[0:H,0:W].astype('f')/Z;m=im[...,3]<10
    col=panes(xx,yy);n=E.fbm(H,W,seed,1.2);l=lead(xx,yy);c=col*(1+n*.14)[...,None]
    if Z>1: e=np.minimum(E.blur(l.astype('f'),1.6*Z)*2,1);c=c*(1.16-.5*e+.10*np.clip(E.fbm(H,W,seed+9,2.2),-2,2))[...,None]      # ガラスのむらと、わくぎわの かげ
    c[l]=(26,24,34)
    im[...,:3][m]=np.clip(c,0,255)[m];im[...,3][m]=np.where(l,255,190)[m];store(im,name)
def stained():
    PAL=np.array([(170,34,48),(38,70,176),(216,156,52),(36,132,104),(120,56,160),(60,132,206)],'f')
    def arch(W,H,m,pt=1.3):
        cx=W/2;hw=cx-m;R0=hw*pt;oy=m+math.sqrt(R0**2-(R0-hw)**2)
        def sd(x,y): u=np.abs(x-cx);return np.where(y<oy,np.hypot(u+R0-hw,y-oy)-R0,np.maximum(u-hw,y-(H-m)))
        return sd
    frame('stained_tall',64,176,arch(64,176,10),None,31,7)
    def cell(x,y): return np.floor(x/8).astype(int),np.floor((y+np.where(np.floor(x/8)%2>0,6,0))/12).astype(int)
    def panes(x,y):
        a,b=cell(x,y);k=(a*7+b*5+(a*b)%3)%6;c=PAL[k];d=np.hypot((x-32)/11,(y-84)/26);f=np.hypot(x-32,y-50)
        c=np.where((d<1)[...,None],np.array((224,212,190),'f'),c);c=np.where((f<8)[...,None],np.array((244,206,110),'f'),c);return c
    def lead(x,y):
        a,b=cell(x,y);u=(x%8)<1;v=((y+np.where(a%2>0,6,0))%12)<1;d=np.hypot((x-32)/11,(y-84)/26);f=np.hypot(x-32,y-50);e=(np.abs(d-1)<.07)|(np.abs(f-8)<.7);return np.where((d<.95)|(f<7.4),e|((np.abs(x-32)<.6)&(y>58)),u|v|e)
    glass('stained_tall',4,panes,lead)
    frame('rose',192,192,lambda x,y:np.hypot(x-96,y-96)-82,None,33,9)
    def pol(x,y): return np.hypot(x-96,y-96),(np.arctan2(y-96,x-96)/(2*math.pi)*12)%12
    def rp(x,y):
        r,a=pol(x,y);ring_=np.digitize(r,[16,40,60]);k=(np.floor(a*np.where(ring_>=2,2,1)).astype(int)*np.where(ring_%2>0,1,5)+ring_*2)%6;c=PAL[k];pet=np.hypot(r-50,((a%1)-.5)*r*.52)<8;c=np.where(pet[...,None],np.array((238,196,96),'f'),c);return np.where((r<16)[...,None],np.array((240,226,200),'f'),c)
    def rl(x,y):
        r,a=pol(x,y);w=(np.minimum(a%1,1-a%1)*r*.52<.9)&(r>16);w2=(np.abs((a%1)-.5)*r*.52<.6)&(r>60);pet=np.abs(np.hypot(r-50,((a%1)-.5)*r*.52)-8)<.7
        return w|w2|pet|(np.abs(r-16)<1)|(np.abs(r-40)<.8)|(np.abs(r-60)<.9)
    glass('rose',5,rp,rl)
def church():
    S=(118,116,134)
    p=Parts(48,48);p.put(S,polys=[box(6,42,42,48)],grit=.1);p.put(S,[[(18,38,5),(24,28,6.5),(27,20,5)],[(19,40,2.6),(12,41,2)],[(30,38,2.4),(34,41,2)]],grit=.1);p.put(S,polys=[[(24,24),(8,6),(4,22),(9,20),(12,29),(17,26),(20,33)],[(29,22),(40,8),(45,20),(40,20),(39,28),(34,26)]],grit=.1)
    p.put(S,[[(29,15,4.4),(34,17,3)],[(27,11,1.2),(24,5,.6)],[(31,11,1.2),(32,4,.6)]],grit=.1);p.put((30,26,36),[[(32,15,.9),(32.6,15.2,.9)],[(33,18.6,.6),(37,18.4,.5)]],drop=0);out(p,'gargoyle')
    p=Parts(56,28)
    for x in(4,49): p.put(DWOOD,polys=[box(x,4,x+4,28)],lines=.25,ang=90)
    p.put(WOOD,polys=[box(4,8,53,15)],lines=.25,ang=0);p.put(DWOOD,polys=[box(3,17,54,21)],lines=.25,ang=0);out(p,'pew')
    p=Parts(160,144);p.put(DWOOD,polys=[box(4,96,156,144)],lines=.2,ang=0);p.put(WOOD,polys=[box(40,108,120,116),box(36,130,124,136)],lines=.2,ang=0)
    hs=[70,56,44,34,26,20,16,20,26,34,44,56,70]
    for i,h in enumerate(hs): x=14+i*11;q=100-(96-h)*1.;p.put((168,160,150),[[(x,98,3.6),(x,h-8,3.6)]],rad=1.);p.put((46,40,48),[[(x,88,1.6),(x,84,1.)]],drop=0)
    p.put(GOLD,polys=[box(6,92,154,96)]);p.put((226,220,204),polys=[box(46,116,114,120)],drop=0)
    for x in range(48,114,5): p.put((24,20,28),polys=[box(x,116,x+2,118.6)],drop=0)
    out(p,'organ')
def bell():
    W,H=34,44;k=W/28.;q=H/28.
    p=Parts(W,H);f=lambda a:[(x*k,y*q) for x,y in a]
    p.put(IRON,[[(14*k,0,.9),(14*k,5*q,.9)]]);p.put(BRASS,polys=[f([(11,4),(17,4),(20,8),(21,17),(25,23),(3,23),(7,17),(8,8)])],blot=.5,blotc=(70,120,104),rad=2.2)
    p.put((120,86,42),polys=[f([(2.4,22),(25.6,22),(26,24.6),(2,24.6)])]);p.put(DARKIRON,[[(14*k,24.6*q,1.6),(14*k,26*q,1.5)]]);out(p,'bell')
def forge():      # 炉・るつぼ・金床・炎の吹き出し
    p=Parts(26,18);p.put(DARKIRON,polys=[[(5,18),(7,13),(10,10),(10,7),(18,7),(18,10),(20,13),(22,18)]],blot=.3);p.put(IRON,polys=[[(0,3),(6,2),(25,2),(25,7),(8,7),(4,6)]],blot=.3);out(p,'anvil')
    p=Parts(96,112);p.put((92,66,58),polys=[[(4,112),(6,40),(20,18),(76,18),(90,40),(92,112)]],grit=.12,rad=3);p.put((78,56,52),polys=[box(30,-2,66,22)],grit=.12)
    rr=np.random.RandomState(3)
    for j,y in enumerate(range(38,112,9)):      # れんが
        x=5-(j%2)*7
        while x<91:
            w=rr.uniform(11,16);kk=rr.uniform(.78,1.14);a,b_=max(5,x),min(91,x+w)
            if b_-a>2: p.put(tuple(int(v*kk) for v in(104,70,58)),polys=[box(a+.4,y+.4,b_-.4,y+8.6)],grit=.13,rad=1.4,blot=.35,blotc=(50,34,34),drop=.2)
            x+=w
    for y in(34,96): p.put(DARKIRON,polys=[box(3,y,93,y+4)],blot=.5,blotc=(98,54,36))
    p.put(DARKIRON,[ring(48,72,25,25,2.4,36)],blot=.5,blotc=(98,54,36));im=np.array(out(p,None)).astype('f');yy,xx=np.mgrid[0:112*Z,0:96*Z].astype('f')/Z;d=np.hypot(xx-48,yy-72);m=d<23;n=E.fbm(112*Z,96*Z,8,1.8);k=np.clip(1.15-d/26+n*.16+(yy-72)/60,0,1)[...,None]
    im[...,:3]=np.where(m[...,None],np.array((70,14,8))*(1-k)+np.array((255,206,104))*k,im[...,:3])
    for x in range(30,70,7): c=(np.abs(xx-x)<1.2)&m;im[c]=(34,24,26,255)
    im[...,:3]=np.round(im[...,:3]/6)*6;store(im,'furnace')
    p=Parts(88,48);p.put(DARKIRON,[[(44,0,1.2),(44,8,1.2)],[(44,8,1),(20,18,1)],[(44,8,1),(68,18,1)]]);p.put((74,68,74),polys=[[(16,16),(72,16),(66,38),(54,46),(34,46),(22,38)]],blot=.6,blotc=(110,52,30),rad=3);p.put(IRON,polys=[box(13,14,75,19)],blot=.4,blotc=(98,54,36));b=out(p,None);fs=[]
    for f in range(4):
        q=b
        for i,x in enumerate((24,36,48,60,68)): q=flame(q,x,15,7+2*math.sin(i*2),4,f,4,i*1.3)
        fs.append(q)
    strip(fs+[b],'crucible')
    e=Image.new('RGBA',(16*Z,48*Z));strip([flame(e,8,47,44,5.4,f,4,3) for f in range(4)],'flame')
def smithy():      # 鍛冶屋の部屋の道具
    LEA=(116,72,46);LEAD=(60,36,28);ST=(168,172,184);RU=(98,58,38);R=np.random.RandomState(5)
    # 石の炉：アーチの口に火。上は けむりを集める おおい。左に ふいご
    W,H=128,132;p=Parts(W,H);S=(104,92,92)
    p.put((84,74,76),polys=[[(46,-2),(92,-2),(92,20),(116,52),(22,52),(46,20)]],grit=.12,rad=4)
    for y in range(4,52,8):
        a,b=(46,92) if y<20 else (46-(y-20)*.75,92+(y-20)*.75);xs=np.linspace(a,b,max(3,int((b-a)/11)))+(y//8%2)*4
        p.put((40,34,38),[[(a,y,.35),(b,y,.35)]],drop=0)
        for x in xs[:-1]: p.put((40,34,38),[[(x,y,.3),(x,y+8,.3)]],drop=0)
    p.put(DWOOD,polys=[box(16,50,122,58)],lines=.25,ang=0);p.put(DARKIRON,polys=[box(22,49,27,59),box(111,49,116,59)],blot=.4,blotc=RU)
    p.put((58,50,54),polys=[box(22,58,116,132)],rad=2)
    for j,y in enumerate(range(58,132,9)):
        x=22-(j%2)*7
        while x<116:
            w=R.uniform(10,16);a,b=max(22,x),min(116,x+w)
            if b-a>2: k=R.uniform(.8,1.16);p.put(tuple(int(v*k) for v in S),polys=[box(a+.4,y+.4,b-.4,y+8.6)],grit=.14,rad=1.5,blot=.35,blotc=(52,44,50),drop=.2)
            x+=w
    for t in np.linspace(180,360,12)[:-1]:       # アーチの石
        c=lambda r,a:(69+math.cos(math.radians(a))*r,92+math.sin(math.radians(a))*r*.96)
        p.put((132,116,110),polys=[[c(26,t+.8),c(35,t+.8),c(35,t+15.4),c(26,t+15.4)]],grit=.12,rad=1.6,blot=.4,blotc=(70,52,52))
    p.put((18,10,12),polys=[[(69+math.cos(a)*26,92+math.sin(a)*25) for a in np.linspace(math.pi,2*math.pi,20)]+[(95,112),(43,112)]],rad=1,drop=0)
    p.put((122,108,104),polys=[box(36,111,102,117)],grit=.12,rad=2)
    for i in range(46): x=R.uniform(45,93);p.put((44,34,38),[[(x,109-R.uniform(0,4),R.uniform(1.4,2.6))]*2],rad=1.2,drop=.2)
    p.tint((255,110,30),.95,[[(47,110,3),(69,107,4.4),(91,110,3)]],blur=1.2);p.tint((255,220,120),.9,[[(56,109,1.6),(69,107,2.6),(82,109,1.6)]],blur=.9)
    p.tint((210,90,40),.35,[[(41,96,2),(45,76,2),(69,63,2),(93,76,2),(97,96,2)]],blur=1.6)
    for x,l in((30,16),(35,12)): p.put(IRON,[[(x,60,.7),(x,60+l,.8)]],blot=.4,blotc=RU);p.put(IRON,[ring(x,62+l,2,2,.7,10)])
    p.put(LEA,polys=[[(0,100),(2,92),(20,96),(28,102),(20,109),(2,113)]],rad=3,blot=.4,blotc=LEAD);[p.put(LEAD,[[(x,94+abs(x-11)*.05,.5),(x,111,.5)]],drop=0) for x in(5,9,13,17)]
    p.put(DWOOD,polys=[[(-1,89),(22,94),(22,97),(-1,92.6)]],lines=.2,ang=10);p.put(DWOOD,polys=[[(-1,112),(22,108),(22,111),(-1,115.6)]],lines=.2);p.put(DWOOD,[[(8,114,1.8),(8,132,1.8)],[(18,111,1.6),(18,132,1.6)]],lines=.2);p.put(IRON,[[(26,102,1.6),(42,103,1.2)]])
    b=out(p,None);fs=[]
    for f in range(4):
        q=b
        for i,x in enumerate((52,61,69,78,87)): q=flame(q,x,110,(13,21,27,20,13)[i]+2*math.sin(i*2),5.4,f,4,i*1.3)
        fs.append(q)
    strip(fs,'forge_fire')
    # 武器の たて棚：剣・おの・槍・盾
    p=Parts(76,68);p.put(DWOOD,polys=[box(2,20,74,24),box(2,54,74,59)],lines=.25,ang=0);p.put(DWOOD,polys=[box(3,14,8,68),box(68,14,73,68)],lines=.25)
    def sword(x,l,w,g):
        p.put(ST,polys=[[(x-w,58),(x-w*.9,58-l),(x,55-l),(x+w*.9,58-l),(x+w,58)]],rad=1,blot=.2,blotc=IRON);p.put((110,114,128),[[(x,57,.3),(x,60-l,.3)]],drop=0)
    for x,l,w,g in((15,34,1.7,GOLD),(24,40,2.3,IRON),(33,30,1.5,BRASS)):
        p.put(ST,polys=[[(x-w,24),(x+w,24),(x+w*.8,24+l*.8),(x,28+l*.8),(x-w*.8,24+l*.8)]],rad=1,blot=.2,blotc=IRON);p.put(IRON,[[(x,25,.3),(x,22+l*.7,.3)]],drop=0);p.put(g,[[(x-4.4,22.6,1),(x+4.4,22.6,1)]]);p.put(LEAD,[[(x,21,1),(x,14.6,1)]]);p.put(g,[[(x,13,1.5)]*2])
    p.put(WOOD,[[(43,6,.9),(43,62,.9)]],lines=.2);p.put(ST,polys=[[(43.6,10),(51,6),(53,14),(51,22),(43.6,18)]],rad=1.4,blot=.25,blotc=IRON);p.put(ST,polys=[[(42.4,12),(37,10.6),(37,17),(42.4,16)]],rad=1)
    p.put(WOOD,[[(62,14,.8),(62,64,.8)]],lines=.2);p.put(ST,polys=[[(62,0),(65,8),(63,14),(61,14),(59,8)]],rad=1)
    p.put((120,40,36),polys=[[(48,34),(66,34),(66,46),(57,58),(48,46)]],rad=2.4,blot=.35,blotc=(60,22,26));p.put(IRON,[[(48,34,1.2),(66,34,1.2),(66,46,1.2),(57,58,1.2),(48,46,1.2),(48,34,1.2)]],blot=.3,blotc=RU);p.put(GOLD,[[(57,43,2.4)]*2])
    out(p,'weapon_rack')
    # かべの道具：つるした板に 槌・やっとこ・のこぎり・馬のくつ
    p=Parts(68,40);p.put(DWOOD,polys=[box(0,3,68,8)],lines=.28,ang=0)
    for x in(8,20,31,44,58): p.put(IRON,[[(x,6,.8),(x,9.4,.8)]])
    p.put(WOOD,[[(8,10,1),(8,30,1)]]);p.put(IRON,polys=[box(3,28,13,34)],blot=.4,blotc=RU)
    for d in(-1,1): p.put(IRON,[[(20+d*.6,9,.8),(20+d*2.6,20,.8),(20-d*1.4,27,.8),(20-d*2.6,34,.8)]],blot=.4,blotc=RU)
    p.put(WOOD,[[(31,10,.9),(31,26,.9)]]);p.put(IRON,polys=[[(28,25),(35,25),(34,31),(28,31)]],blot=.4,blotc=RU)
    p.put(IRON,[ring(44,17,5,7,1.3,14,-220,40)],blot=.4,blotc=RU);p.put(ST,polys=[[(55,10),(61,10),(59.6,34),(56.4,34)]],rad=1,blot=.3,blotc=IRON);p.put(WOOD,[[(58,9,1.8),(58,12,1.8)]])
    out(p,'tool_wall')
    # 作業台：かぶと・設計図・つぼ・ろうそく・インゴット
    p=Parts(84,46);p.put(DWOOD,polys=[box(5,26,11,46),box(73,26,79,46)],lines=.25);p.put(DWOOD,polys=[box(8,36,76,39)],lines=.2,ang=0);p.put(WOOD,polys=[box(0,21,84,27)],lines=.28,ang=0,rad=2)
    p.put(ST,polys=[[(8,21),(7,13),(10,7),(16,5),(22,8),(24,14),(24,21)]],rad=3.4,blot=.3,blotc=IRON);p.put((16,12,18),polys=[[(14,13),(24,12.4),(24,14.4),(14,15)]],drop=0);p.put(GOLD,[[(15.4,6,.7),(15.4,20,.7)]])
    p.put((206,190,150),polys=[[(30,20.6),(46,20.6),(50,18.4),(34,18.4)]],rad=.8,blot=.3,blotc=(150,120,84));p.put((110,70,50),[[(35,19.6,.25),(45,19.6,.25)]],drop=0)
    for i,(x,y) in enumerate(((58,20.6),(66,20.6),(62,17.4))): p.put((BRASS,ST,ST)[i],polys=[[(x-3.6,y),(x+3.6,y),(x+2.6,y-3),(x-2.6,y-3)]],rad=1)
    p.put((92,66,54),polys=[[(74,21),(73,15),(75,12),(79,12),(81,15),(80,21)]],rad=2);p.put(LEA,polys=[box(18,30,34,36)],rad=1.4,blot=.4,blotc=LEAD);p.put(DARKIRON,[[(44,35,1.6),(66,35,1.6)],[(46,32.6,1.4),(64,32.6,1.4)]],blot=.4,blotc=RU);out(p,'workbench')
    # 冷やす水おけと、石炭の山
    p=Parts(40,28);p.put(WOOD,polys=[[(2,8),(38,8),(35,28),(5,28)]],lines=.28,rad=4);p.put((40,60,80),polys=[[(20+math.cos(a)*17,8+math.sin(a)*3) for a in np.linspace(0,6.28,20)]],rad=1,drop=0);p.tint((150,190,214),.7,[[(8,7.6,.5),(18,7,.6),(26,8,.5)]],blur=.3)
    for y in(13,23): p.put(IRON,[[(3+(y-8)*.14,y,.9),(20,y+1.2,1),(37-(y-8)*.14,y,.9)]],blot=.5,blotc=RU)
    p.put(LEAD,[[(29,9,1),(32,0,1)]]);p.put(GOLD,[[(28,1.4,.9),(36,3,.9)]]);out(p,'quench')
    p=Parts(52,22)
    for i in range(70):
        x=26+R.normal()*10;y=20.5-max(0,1-abs(x-26)/24)*R.uniform(0,16);s=R.uniform(1.6,3.2);c=R.randint(34,58);p.put((c,c-3,c+5),polys=[[(x+math.cos(a)*s*R.uniform(.7,1.2),min(21.6,y+math.sin(a)*s*.9)) for a in np.linspace(0,6.28,7)[:-1]]],rad=1)
    out(p,'coal')
    # 魔導士の机：本・水晶玉・びん・ろうそく
    p=Parts(72,50);p.put((74,50,58),polys=[box(6,28,11,50),box(61,28,66,50)],lines=.2);p.put((92,62,66),polys=[box(1,23,71,28)],lines=.24,ang=0,rad=2);p.put((66,40,92),polys=[[(14,22),(44,22),(46,38),(38,34),(30,40),(22,34),(12,38)]],rad=2,blot=.4,blotc=(36,22,56));p.put(GOLD,[[(12,37.6,.6),(22,33.8,.6),(30,39.6,.6),(38,33.8,.6),(46,37.6,.6)]],drop=0)
    p.put(BRASS,polys=[[(22,23),(36,23),(33,19),(25,19)]],rad=1.4);p.put((90,130,214),[[(29,12.6,7)]*2],rad=6,blot=.3,blotc=(120,70,190));p.tint((236,246,255),.9,[[(26.4,9.4,1.2)]*2],blur=.4);p.tint((180,120,255),.6,[[(31,15,2.4)]*2],blur=1)
    for i,c in enumerate(((122,40,48),(48,72,96),(96,74,44))): p.put(c,polys=[box(48+i,19.6-i*3.6,64-i*.6,23-i*3.6)],rad=1);p.put((206,194,166),[[(63.4-i*.6,21.4-i*3.6,.8)]*2],drop=0)
    for x,c in((8,(80,190,140)),(16,(206,84,70))): p.put(c,[[(x,19.4,2.9)]*2],rad=2);p.put((190,200,206),[[(x,16,.9),(x,13,.9)]]);p.put(WOOD,[[(x,12.4,1)]*2]);p.tint((255,255,255),.7,[[(x-1,18,.6)]*2],blur=.2)
    out(p,'mage_desk')
ICE=(150,192,226)
def ice():      # 氷：つらら・結晶・氷の壁・凍った石棺
    def shard(im,pts,seed,dark=(48,92,146),lit=(222,240,252)):      # 面で光る氷。pts＝(先x,先y,根x,根y,太さ)
        a=np.array(im).astype('f');H,W=a.shape[:2];K=4;yy,xx=np.mgrid[0:H*K,0:W*K].astype('f')/K/Z;C=np.zeros((H*K,W*K,3),'f');A=np.zeros((H*K,W*K),'f')
        for i,(tx,ty,bx,by,w) in enumerate(pts):
            L=math.hypot(bx-tx,by-ty);dx,dy=(bx-tx)/L,(by-ty)/L;t=((xx-tx)*dx+(yy-ty)*dy)/L;u=(xx-tx)*-dy+(yy-ty)*dx;hw=w*np.clip(t*2.2,0,1)**.8*(1-.12*t);m=(t>0)&(t<1)&(np.abs(u)<hw)
            f=u/np.maximum(hw,.1);k=np.where(f<-.25,.86,np.where(f<.35,.52,.22))+.16*(1-t)+.10*np.sin(t*9+i*2+seed);k=np.where(np.abs(np.abs(f)-.98)<.07,.95,k);k=k if Z==1 else k+.09*np.clip(E.fbm(H*K,W*K,seed*9+i,2.2),-2,2)-.22*(1-E.smooth(0,.05,np.abs(E.fbm(H*K,W*K,seed*9+i+50,2.))));k=np.clip(k,0,1)[...,None]
            C=np.where(m[...,None],np.array(dark,'f')*(1-k)+np.array(lit,'f')*k,C);A=np.where(m,1,A)
        c=(C*A[...,None]).reshape(H,K,W,K,3).mean((1,3));al=A.reshape(H,K,W,K).mean((1,3));c=c/np.maximum(al,.01)[...,None];q=al>.4
        a[q]=np.dstack([np.round(c/7)*7,np.full(al.shape,238.)])[q];return Image.fromarray(a.clip(0,255).astype('uint8'))
    e=lambda w,h:Image.new('RGBA',(w*Z,h*Z))
    store(shard(e(18,28),[(3,10,7,28,2.6),(15,8,11,28,2.8),(9,0,9,28,4),(6,16,8,28,2)],1),'crystal')
    store(shard(e(56,48),[(x,y,x+(x-28)*.05,-2,w) for x,y,w in((5,18,3),(12,34,4),(20,22,3.4),(29,46,5),(37,26,3.6),(45,38,4.2),(52,15,3))],3),'icicle');import hd;store(hd.load('props/icicle').crop((22*Z,0,37*Z,48*Z)),'icicle_one')
    store(shard(e(30,20),[(x,y,x,-2,w) for x,y,w in((4,9,2.2),(10,19,2.8),(17,11,2.4),(23,16,2.6),(28,7,1.8))],5),'icicle_s')
    store(shard(e(40,56),[(6,30,14,57,4),(34,24,26,57,5),(20,0,20,57,8),(12,18,17,57,5),(28,38,24,57,4)],7),'ice_spire')
    W,H=16*Z,48*Z;n=E.fbm(H*4,W*4,71,2.2);yy,xx=np.mgrid[0:H*4,0:W*4].astype('f')/4/Z;cr=np.abs(E.fbm(H*4,W*4,73,2.));L=.62+n*.12+.3*np.exp(-((xx-3.5)/1.6)**2)+.45*(cr<.05)-.25*(xx>13)
    c=(np.array((60,110,166),'f')*(1-L.clip(0,1))[...,None]+np.array((224,242,252),'f')*L.clip(0,1)[...,None]).reshape(H,4,W,4,3).mean((1,3))
    store(np.dstack([np.round(c/7)*7,np.full((H,W),240.)]),'ice_wall')
    p=Parts(44,22);k=dict(grit=.08,blot=.4,blotc=(196,216,234));p.put((104,126,154),polys=[box(3,9,41,22)],**k);p.put((126,150,178),polys=[[(1,9),(5,4),(39,4),(43,9)]],**k);p.put((146,168,194),[[(9,4,2.2),(33,4,1.8)]],**k);p.put((84,104,132),polys=[box(7,12,17,19)]);p.put((84,104,132),polys=[box(20,12,30,19)]);p.put((84,104,132),polys=[box(33,12,38,19)]);im=out(p,None)
    store(shard(im,[(x,15+(x%5),x,8,1.6) for x in(4,11,19,28,36,40)],9),'sarcophagus')
    p=Parts(26,36);p.put((96,116,146),polys=[[(3,36),(5,8),(13,1),(21,8),(23,36)]],**k);im=np.array(out(p,None))
    for a,b in(((13,8),(13,28)),((13,14),(8,10)),((13,14),(18,10)),((13,21),(8,17)),((13,21),(18,17)),((9,28),(17,28))):
        for i in range(24*Z): t=i/(24*Z-1);im[int(round((a[1]+(b[1]-a[1])*t)*Z)),int(round((a[0]+(b[0]-a[0])*t)*Z))]=(150,240,255,255)
    store(im,'skill_stone')
def bark(name,w,h,seed,tw,dep,col=(84,70,64),lit=(196,170,148),lean=.12,th=.93,leaf=None):      # 立ち木（枝は env_nature.py の tree）
    import env_nature as N;K=4*Z;r=np.random.RandomState(seed);b=E.Big(w*3,h,K);N.tree(b,w*1.5,h-1,h*th,tw,r,dep,lean);a=np.asarray(b.im,'f')[:,w*K:w*2*K]/255
    H,W=a.shape;q=2*Z;d=E.blur(a,3.*Z);gx=np.roll(d,-q,1)-np.roll(d,q,1);gy=np.roll(d,-q,0)-np.roll(d,q,0);n=E.fbm(H,W,seed+1,1.5,sx=2.2,sy=.4) if Z==1 else E.fbm(H,W,seed+1,1.5,sx=.45,sy=1.8);L=np.clip(.55+gx*2.2+gy*1.2+n*.13,.12,1.25)
    if Z>1: g=E.fbm(H,W,seed+3,1.3,sx=.35,sy=2.4);L=np.clip(L-E.smooth(.4,1.5,g)*.28+E.smooth(1.,2.2,-g)*.2,.1,1.3)      # 皮の たてのみぞ
    c=np.array(col,'f')*(1-np.clip(L-.55,0,1))[...,None]*np.clip(L*1.5,0,1.2)[...,None]+np.array(lit,'f')*np.clip(L-.55,0,1)[...,None]
    c=(c*a[...,None]).reshape(h*Z,4,w*Z,4,3).mean((1,3));al=a.reshape(h*Z,4,w*Z,4).mean((1,3));c=c/np.maximum(al,.01)[...,None];al=al>.38
    store(np.dstack([np.round(c/6)*6,al*255]),name)
def graves():
    bark('dead_tree',72,64,5,3.2,3);bark('big_tree',176,192,8,9,4);bark('big_tree2',176,192,21,8,4,lean=.2)
    S=(132,132,130);k=dict(grit=.11,blot=.5,blotc=(78,92,62))
    p=Parts(18,26);p.put(S,polys=[box(1,22,17,26)],**k);p.put(S,polys=[ [(3,23),(3,9),(5,5),(9,3),(13,5),(15,9),(15,23)]],**k);p.put((70,70,72),[[(9,8,.7),(9,15,.7)],[(6.4,10.4,.7),(11.6,10.4,.7)]]);p.put((82,82,84),[[(6,18,.5),(12,18,.5)]]);out(p,'gravestone')
    p=Parts(18,30);p.put(S,polys=[box(3,26,15,30)],**k);p.put(S,polys=[[(7,27),(7.4,3),(10.6,3),(11,27)]],**k);p.put(S,polys=[[(2,9),(16,8.4),(16,12),(2,12.6)]],**k);out(p,'cross')
def paint(size,layers,name=None,seed=1):      # 影絵に、光と むらを つけて1枚の飾りにする。layers＝[(描く関数, 色, 明るい色)]
    import env_nature as N
    w,h=size;K=4*Z;A=np.zeros((h*Z,w*Z),'f');C=np.zeros((h*Z,w*Z,3),'f')
    for i,(fn,col,lit) in enumerate(layers):
        b=E.Big(w*3,h,K);r=np.random.RandomState(seed+i);fn(b,w*1.0,r,N);a=np.asarray(b.im,'f')[:,w*K:w*2*K]/255;q=2*Z;d=E.blur(a,3.*Z);gx=np.roll(d,-q,1)-np.roll(d,q,1);gy=np.roll(d,-q,0)-np.roll(d,q,0)
        n=E.fbm(h*K,w*K,seed+40+i,1.6);L=np.clip(.45+gx*1.9+gy*1.5+n*.10+(.10*np.clip(E.fbm(h*K,w*K,seed+60+i,1.2,lo=8),-2,2) if Z>1 else 0),.05,1.1);c=np.array(col,'f')*(1-np.clip(L,0,1))[...,None]*1.1+np.array(lit,'f')*np.clip(L,0,1)[...,None]
        c=(c*a[...,None]).reshape(h*Z,4,w*Z,4,3).mean((1,3));al=a.reshape(h*Z,4,w*Z,4).mean((1,3));c=c/np.maximum(al,.01)[...,None];m=(al>.4)[...,None];C=np.where(m,c,C);A=np.maximum(A,m[...,0])
    im=Image.fromarray(np.dstack([np.round(C/6)*6,A*255]).clip(0,255).astype('uint8'))
    if name: store(im,name)
    return im
def nature():      # 第2・第3ワールドの飾り
    m=math
    def fan(b,x0,r,N): [N.limb(b,x0+32,63,a,32,1.9,r,3,.10,.55) for a in(-.75,-.35,.05,.42,.8)]
    paint((64,64),[(fan,(96,20,52),(255,124,136))],'coral_red',3);paint((64,64),[(fan,(110,48,16),(255,186,104))],'coral_gold',9);paint((64,64),[(fan,(58,34,104),(196,150,244))],'coral_violet',15)
    def tubes(b,x0,r,N):
        for x,h,q in((9,20,3.4),(17,34,4),(26,26,3.4),(33,40,4.2),(41,22,3.2)): b.poly([(x0+x-q*.8,48),(x0+x-q,48-h),(x0+x+q,48-h),(x0+x+q*.8,48)])
    def holes(b,x0,r,N):
        for x,h,q in((9,20,3.4),(17,34,4),(26,26,3.4),(33,40,4.2),(41,22,3.2)): b.poly([(x0+x+m.cos(a)*q*.72,48-h+m.sin(a)*1.5) for a in np.linspace(0,6.28,10)])
    paint((48,48),[(tubes,(60,56,110),(188,196,236)),(holes,(20,16,44),(40,30,70))],'coral_tube',5);paint((48,48),[(tubes,(30,40,60),(110,130,150)),(holes,(120,255,240),(220,255,250))],'tube_worm',6)
    for n,(c,l),hh in(('seaweed',((14,54,38),(110,190,104)),88),('reed',((44,56,24),(168,180,92)),60)):
        if n=='seaweed': f=lambda b,x0,r,N:N.kelp(b,[x0+12,x0+20,x0+29],95,(58,90),r,2.3)
        else: f=lambda b,x0,r,N:[b.poly([(x0+x-1,96),(x0+x+dx,96-h),(x0+x+1,96)]) for x,dx,h in[(r.uniform(6,34),r.uniform(-7,7),r.uniform(18,58)) for _ in range(26)]]
        paint((40,96),[(f,c,l)],n,7)
    def anc(b,x0,r,N):
        b.poly([(x0+23,8),(x0+27,8),(x0+28,50),(x0+22,50)]);b.poly([(x0+13,14),(x0+37,14),(x0+37,18),(x0+13,18)]);[b.poly([(x0+25+m.cos(t)*q,32+m.sin(t)*q) for t in np.linspace(.35,2.8,16)]+[(x0+25+m.cos(t)*(q-4),32+m.sin(t)*(q-4)) for t in np.linspace(2.8,.35,16)]) for q in(21,)]
        b.poly([(x0+42,32),(x0+48,42),(x0+38,43)]);b.poly([(x0+8,32),(x0+2,42),(x0+12,43)]);[b.poly([(x0+25+m.cos(t)*5,6+m.sin(t)*5) for t in np.linspace(a,a+.7,4)]+[(x0+25+m.cos(t)*2.6,6+m.sin(t)*2.6) for t in np.linspace(a+.7,a,4)]) for a in np.arange(0,6.28,.6)]
    paint((50,56),[(anc,(52,40,36),(158,140,122))],'anchor',8)
    def shell(b,x0,r,N): b.poly([(x0+16,21)]+[(x0+16+m.cos(t)*15*(1+.06*m.cos(t*14)),20-m.sin(t)*15*(1+.06*m.cos(t*14))) for t in np.linspace(.05,m.pi-.05,40)]);
    def lip(b,x0,r,N): b.poly([(x0+2,20),(x0+30,20),(x0+27,24),(x0+5,24)])
    def pearl(b,x0,r,N): b.poly([(x0+16+m.cos(a)*4,17+m.sin(a)*4) for a in np.linspace(0,6.28,16)])
    paint((32,24),[(shell,(120,70,110),(255,206,214)),(lip,(150,110,130),(250,226,224)),(pearl,(190,200,230),(255,255,255))],'pearl',4)
    def rib(b,x0,r,N):
        for i in range(6): h=52-abs(i-2)*7;x=8+i*12;pts=[(x0+x+m.sin(t*2.6)*9,64-h*m.sin(t*1.75)) for t in np.linspace(0,1.45,14)];[b.poly([(xa-1.7,ya),(xa+1.7,ya),(xb+1.4,yb),(xb-1.4,yb)]) for (xa,ya),(xb,yb) in zip(pts,pts[1:])]
        b.poly([(x0+2,60),(x0+84,58),(x0+90,62),(x0+84,64),(x0+2,64)])
    paint((92,64),[(rib,(66,70,74),(206,204,184))],'ribs',2)
    def vin(b,x0,r,N): N.vines(b,int(r.randint(99)),1,0,(80,94),1);[N.vines(_Shift(b,x0+x),k,1,0,(h*.8,h),1,.9) for k,(x,h) in enumerate(((6,60),(13,92),(20,74),(27,50)))]
    class _Shift:
        def __init__(s,b,x): s.b,s.x=b,x
        def poly(s,p,v=255): s.b.poly([(q+s.x,y) for q,y in p],v)
    paint((36,96),[(vin,(20,50,20),(134,180,80))],'vine',11);paint((36,96),[(vin,(50,34,20),(150,112,70))],'root_hang',12)
    def fern(b,x0,r,N):
        for a in(-1.15,-.75,-.35,.05,.45,.85,1.2):
            L=34*(1-.12*abs(a));px,py=x0+26,40
            for i in range(14):
                t=i/14;an=a*(1+t*.75);nx,ny=px+m.sin(an)*L/14,py-m.cos(an)*L/14;b.poly([(px-.5,py),(px+.5,py),(nx+.4,ny),(nx-.4,ny)]);q=6.5*m.sin(min(1,t*1.5+.2)*m.pi*.9)
                for sd in(-1,1): b.poly([(px,py),(px+m.cos(an)*q*sd+m.sin(an)*2,py+m.sin(an)*q*sd-m.cos(an)*2),(px+m.sin(an)*2.2,py-m.cos(an)*2.2)])
                px,py=nx,ny
    paint((52,42),[(fern,(18,48,22),(142,196,84))],'fern',13);paint((52,42),[(fern,(24,70,80),(120,230,210))],'fern_blue',14)
    def stem(xs): return lambda b,x0,r,N:[b.poly([(x0+x-q*.16,h0),(x0+x-q*.11,h0-h),(x0+x+q*.11,h0-h),(x0+x+q*.18,h0)]) for x,h,q,h0 in xs]
    def capm(xs): return lambda b,x0,r,N:[b.poly([(x0+x+m.cos(t)*q*.5,h0-h+q*.05-m.sin(t)*q*.42) for t in np.linspace(0,m.pi,24)]+[(x0+x-q*.22,h0-h-q*.03),(x0+x+q*.22,h0-h-q*.03)]) for x,h,q,h0 in xs]
    def gill(xs): return lambda b,x0,r,N:[b.poly([(x0+x+m.cos(t)*q*.47,h0-h+m.sin(t)*q*.085) for t in np.linspace(0,6.28,24)]) for x,h,q,h0 in xs]
    def ribs_(xs): return lambda b,x0,r,N:[b.poly([(x0+x+u*q*.10,h0-h),(x0+x+u*q*.10+.5,h0-h),(x0+x+u*q*.46+.5,h0-h+q*.075*m.sqrt(max(0,1-u*u*.9))),(x0+x+u*q*.46,h0-h+q*.075*m.sqrt(max(0,1-u*u*.9)))]) for x,h,q,h0 in xs for u in np.linspace(-.97,.97,max(5,int(q*.3)))]
    def fib(xs): return lambda b,x0,r,N:[b.poly([(x0+x+u*q*.11,h0-h),(x0+x+u*q*.11+.45,h0-h),(x0+x+u*q*.16+.45,h0),(x0+x+u*q*.16,h0)]) for x,h,q,h0 in xs for u in(-.6,-.15,.3,.7)]
    def dotm(xs): return lambda b,x0,r,N:[b.poly([(x0+x+u*q+m.cos(a)*q*.045,h0-h-v*q+m.sin(a)*q*.03) for a in np.linspace(0,6.28,8)]) for x,h,q,h0 in xs for u,v in((-.3,.12),(-.12,.27),(.1,.18),(.26,.1),(.02,.35),(-.2,.05))]
    for n,xs,sz,st,cp,gl in(('mush_blue',[(14,14,18,44),(30,26,26,44),(44,10,13,44)],(54,46),((70,70,110),(170,180,220)),((20,60,96),(96,190,220)),((90,220,220),(190,255,250))),('mush_pink',[(13,18,20,44),(32,11,16,44),(43,22,18,44)],(54,46),((90,60,100),(200,160,210)),((84,20,70),(226,110,180)),((230,120,210),(255,210,245))),
        ('mush_brown',[(14,14,18,44),(30,24,24,44),(43,9,13,44)],(54,46),((120,100,76),(220,204,170)),((70,34,20),(196,116,66)),((130,104,76),(214,190,150))),('mush_giant',[(52,88,96,130)],(104,132),((66,58,110),(176,170,226)),((36,40,110),(132,150,240)),((100,220,230),(200,255,250)))):
        paint(sz,[(stem(xs),*st),(gill(xs),*gl),(ribs_(xs),tuple(int(v*.5) for v in gl[0]),tuple(int(v*.7) for v in gl[0])),(fib(xs),tuple(int(v*.7) for v in st[0]),tuple(int(v*.7) for v in st[1])),(capm(xs),*cp),(dotm(xs),*gl)],n,16)
    def petal(b,x0,r,N): [b.poly([(x0+x,y),(x0+x+m.cos(a-.35)*5,y+m.sin(a-.35)*5),(x0+x+m.cos(a)*7,y+m.sin(a)*7),(x0+x+m.cos(a+.35)*5,y+m.sin(a+.35)*5)]) for x,y in((10,16),(22,9),(33,18)) for a in np.arange(0,6.28,1.05)]
    def stalk(b,x0,r,N):
        for x,y in((10,16),(22,9),(33,18)): b.poly([(x0+21,38),(x0+x,y),(x0+x+1,y),(x0+23,38)]);b.poly([(x0+21,34),(x0+x*.6+6,26),(x0+22,30)])
    paint((44,38),[(stalk,(24,60,26),(130,180,80)),(petal,(170,60,110),(255,200,220))],'flower_pink',17)
    def amber(b,x0,r,N): [b.poly([(x0+x,34-h),(x0+x+q,34-h*.55),(x0+x+q*.7,34),(x0+x-q*.7,34),(x0+x-q,34-h*.6)]) for x,h,q in((9,18,5),(18,32,6),(27,22,5))]
    paint((36,34),[(amber,(120,54,10),(255,206,96))],'amber',18)
def signs():      # 立て看板（読む物）と、読んだときに画面に出る大きな板
    R=np.random.RandomState(4);PALE=(150,112,74);k=dict(lines=.34,ang=0,grit=.1,blot=.35,blotc=(74,66,48));RU=(98,58,38);MO=(78,98,56)
    def nail(p,x,y): p.put(DARKIRON,[[(x,y,.8)]*2],drop=.3);p.put((150,152,164),[[(x-.3,y-.3,.25)]*2],drop=0)
    def words(p,x0,x1,ys,c):      # 彫った文字の列（遠目に読める字にはしない）
        for y in ys:
            x=x0
            while x<x1-2:
                w=R.uniform(1.4,3.2);p.put(c,[[(x,y+R.uniform(-.5,.5),.42),(min(x+w,x1),y+R.uniform(-.5,.5),.42)]],drop=0)
                if R.rand()<.6: p.put(c,[[(x+w/2,y-1,.35),(x+w/2+R.uniform(-.4,.4),y+1.1,.35)]],drop=0)
                x+=w+R.uniform(1,2)
    # 木：かたむいた柱に、古い板を2枚
    p=Parts(42,42);p.put(DWOOD,polys=[[(18.6,3),(22.4,2),(23.6,42),(18.4,42)]],lines=.35,blot=.4,blotc=(40,30,26))
    p.put(PALE,polys=[[(2,8),(4,6.4),(38,4.6),(40.4,7),(39.6,14.6),(37,16),(4,17.4),(1.6,15)]],**k);p.put(PALE,polys=[[(3.4,18.6),(37,17),(40,18.4),(38.4,21),(39.6,25.4),(5,27),(2,25.4),(3.6,22)]],**k)
    p.put((62,42,28),[[(30,5.4,.3),(33,9,.35),(31.4,12,.25)]],drop=0);p.put((62,42,28),[[(6,26,.3),(9,22.4,.3)]],drop=0)
    words(p,7,34,(9.4,13),(52,34,24));words(p,8,34,(21,24),(52,34,24));[nail(p,x,y) for x,y in((20,7.6),(22,13.6),(20,20),(22,24))]
    p.put(MO,[[(3,16.6,.9),(9,16.8,.7)],[(17,41,1.4),(25,41.4,1.6)]],rad=1);out(p,'sign_wood')
    # 石：角のかけた石碑
    p=Parts(36,42);q=dict(grit=.12,blot=.5,blotc=(80,84,78));p.put((104,100,106),polys=[[(3,36),(33,36),(35,42),(1,42)]],**q)
    p.put((136,132,136),polys=[[(6,37),(5.4,9),(8,4.6),(13,2.4),(22,2),(24,5),(28,5.4),(30.4,9.4),(30,37)]],**q)
    p.put((92,88,96),polys=[box(8.6,9.4,27.4,32)],grit=.1,rad=1);p.put((122,118,124),polys=[box(9.6,10.4,27.4,32)],grit=.12,rad=1);words(p,11,26,(14,18,22,26.4,29.6),(54,50,60))
    p.put((58,54,62),[[(24,5,.35),(21.4,9,.35),(23,12.6,.3),(20.6,16,.2)]],drop=0);p.put(MO,[[(5,36.4,1.1),(12,37,.8)],[(29,35.6,.9),(31,37,1)]],rad=1);out(p,'sign_stone')
    # 鉄：さびた鉄板を鎖で柱に
    p=Parts(42,42);p.put(DARKIRON,[[(20,3,1.7),(20.6,42,1.8)],[(5,4.6,1.1),(36,4,1.1)]],blot=.5,blotc=RU);[p.put(IRON,[ring(x,y,1.2,1.5,.5,8)]) for x in(8,33) for y in(6.6,9)]
    p.put((84,80,86),polys=[[(4,11),(37,10),(38,27),(33,28),(5,28.4),(3.4,25)]],grit=.14,rad=1.4,blot=.7,blotc=RU);p.put((58,52,56),polys=[[(6,13),(35.4,12.2),(36,25.6),(6,26.4)]],grit=.1,rad=1,blot=.6,blotc=(84,48,32));words(p,8,34,(16,19.6,23),(196,170,136));[nail(p,x,y) for x,y in((5.4,12.4),(36,11.8),(36.4,26.4),(5.6,27))];out(p,'sign_iron')
    # 読むときの大きな板
    W,H=304,104
    p=Parts(W,H)
    for j in range(4):
        y=3+j*24.6;a=R.uniform(1,5);b=W-R.uniform(1,5);kk=R.uniform(.86,1.05);p.put(tuple(int(v*kk) for v in(94,64,42)),polys=[[(a,y+2),(a+3,y),(b-2,y+R.uniform(-.6,.6)),(b,y+4),(b-R.uniform(0,3),y+14),(b-1,y+22),(b-4,y+24),(a+2,y+24),(a+R.uniform(0,3),y+12)]],lines=.3,ang=0,grit=.09,blot=.3,blotc=(52,40,32),rad=2.4)
    for x in(16,W-16): p.put(DARKIRON,polys=[box(x-5,1,x+5,H-2)],grit=.12,rad=1.4,blot=.6,blotc=RU);[nail(p,x,y) for y in(8,22,34,47,58,71,83,96)]
    out(p,'board_wood')
    p=Parts(W,H);p.put((92,90,98),polys=[[(3,6),(9,2),(120,3),(126,5),(W-14,2),(W-4,8),(W-2,60),(W-5,H-10),(W-12,H-2),(60,H-3),(52,H-5),(6,H-3),(2,H-12)]],grit=.12,rad=4,blot=.5,blotc=(66,70,68))
    p.put((56,54,62),polys=[box(9,9,W-9,H-9)],grit=.08,rad=1.6);p.put((74,72,80),polys=[box(11,11,W-9,H-9)],grit=.1,rad=1.6,blot=.4,blotc=(58,60,62));p.put((40,38,46),[[(262,11,.5),(250,26,.6),(258,38,.5),(246,52,.3)]],drop=0);p.put(MO,[[(4,H-5,1.6),(22,H-3,1)],[(W-7,H-14,1),(W-6,H-6,1.6)]],rad=1);out(p,'board_stone')
    p=Parts(W,H);p.put((66,60,66),polys=[[(4,4),(W-4,3),(W-3,H-4),(5,H-3)]],grit=.12,rad=3,blot=.7,blotc=(88,50,34));p.put((44,38,44),polys=[box(11,11,W-11,H-11)],grit=.08,rad=1.4,blot=.6,blotc=(66,40,30));[nail(p,x,y) for x in(8,56,104,152,200,248,W-8) for y in(7,H-7)];[nail(p,x,y) for x in(7,W-7) for y in(28,52,76)];out(p,'board_iron')
def gates():      # 門と扉：戻る門・錬成所の扉・ボスの先の大門・霧の門のわく
    R=np.random.RandomState(12);OAK=(98,64,40);RU=(98,58,38);S1=(128,124,132);MO=(74,92,54)
    def arch(p,cx,by,r,h,t,col=S1,pt=1.18,course=8):      # 石を1つずつ積んだ、とがりアーチ。r＝口の半分の幅、h＝まっすぐな部分の高さ、t＝石の厚み
        sy=by-h
        for sd in(-1,1):
            y=by;j=0
            while y>sy+1:
                q=min(course*R.uniform(.85,1.15),y-sy);w=t+(1.6 if j%2 else -.4)+R.uniform(-.4,.4);kk=R.uniform(.82,1.12);x0,x1=sorted((cx+sd*r,cx+sd*(r+w)))
                p.put(tuple(int(v*kk) for v in col),polys=[box(x0+.2,y-q+.3,x1-.2,y-.2)],grit=.13,rad=1.7,blot=.45,blotc=(74,74,70),drop=.25);y-=q;j+=1
        n=max(7,int(r*.36)|1);A=np.linspace(math.pi,2*math.pi,n+1)
        f=lambda q,a:(cx+math.cos(a)*q,sy+math.sin(a)*q*pt)
        for k in range(n):
            a,b=A[k]+.012,A[k+1]-.012;kk=R.uniform(.84,1.14);key=k==n//2;o=r+t+(2.4 if key else R.uniform(-.3,.9))
            p.put(tuple(int(v*kk) for v in col),polys=[[f(r-(1 if key else 0),a),f(o,a),f(o,(a+b)/2),f(o,b),f(r-(1 if key else 0),b),f(r-(1 if key else 0),(a+b)/2)]],grit=.13,rad=1.7,blot=.45,blotc=(74,74,70),drop=.25)
    def hole(cx,by,r,h,pt=1.18): return [(cx-r,by),(cx-r,by-h)]+[(cx+math.cos(a)*r,by-h+math.sin(a)*r*pt) for a in np.linspace(math.pi,2*math.pi,26)]+[(cx+r,by-h),(cx+r,by)]
    def top(x,cx,by,r,h,pt=1.18): return by-h-math.sqrt(max(0,1-((x-cx)/r)**2))*r*pt
    def leaf(p,cx,by,r,h,x0,x1,skew=0,ring_x=None):      # とびら1枚（x0〜x1）。skew＝開いているときの奥ゆき
        lo,hi=min(x0,x1),max(x0,x1);sd=1 if x1>x0 else -1
        ty=lambda x:(top(x,cx,by,r,h) if not skew else top(x0+(x-x0)*(r/abs(x1-x0)),cx,by,r,h)+abs(x-x0)*skew);bt=lambda x:by-(abs(x-x0)*skew*.7 if skew else 0)
        xs=np.linspace(lo,hi,12);p.put(OAK,polys=[[(x,ty(x)) for x in xs]+[(x,bt(x)) for x in xs[::-1]]],lines=.36,ang=90,grit=.1,blot=.4,blotc=(58,42,32),rad=1.2)
        w=3.6 if not skew else 2.2
        for x in np.arange(lo+w,hi-.8,w): p.put((36,24,18),[[(x,ty(x),.32),(x,bt(x),.32)]],drop=0)
        for y in(.2,.5,.8):
            ya=by-h*y*1.12
            p.put(DARKIRON,polys=[[(x0,ya-1.5),(x1-sd*1.2,ya-1.2-(skew*3)),(x1-sd*.2,ya-(skew*3)),(x1-sd*1.2,ya+1.2-(skew*3)),(x0,ya+1.5)]],blot=.6,blotc=RU,drop=.4)
            for x in np.linspace(x0+sd*1.6,x1-sd*2.6,3 if skew else 4): p.put((132,134,148),[[(x,ya-.2,.42)]*2],drop=0)
        if ring_x is not None: p.put(IRON,[ring(ring_x,by-h*.44,2,2.3,.55,12)],drop=.5);p.put(IRON,[[(ring_x,by-h*.44-2.4,.9)]*2])
    def tint(p,poly,blur,al,col=(255,255,255)):      # 光だけの絵
        W,H=p.W,p.H;b=Image.new('L',(W*4,H*4));ImageDraw.Draw(b).polygon([(x*4,y*4) for x,y in poly],fill=255);a=np.asarray(b.resize((W*Z,H*Z),Image.BOX),'f')/255
        a=E.blur(a,blur*Z);return np.clip(a*al,0,1)
    def light_png(a,name): h,w=a.shape;store(np.dstack([np.full((h,w,3),255.),np.round(a*14*Z)/14/Z*255]),name)
    # 戻る門：石のアーチに、奥へ少し開いた 鉄おびの とびら
    W,H=60,74;cx,by,r,h=30,72,18,42;p=Parts(W,H);p.put((12,12,18),polys=[hole(cx,by,r+1,h)],rad=.6,drop=0)
    for k in range(6): p.put(tuple(int(v*(.5-.055*k)) for v in S1),polys=[box(cx-7+k*.5,by-3-k*3.6,cx+7-k*.5,by-k*3.6)],rad=.8,grit=.1,drop=0)      # 奥の石段
    leaf(p,cx,by,r,h,cx-r,cx-7,.42);leaf(p,cx,by,r,h,cx+r,cx+7,.42);arch(p,cx,by,r,h,7.5);p.put(S1,polys=[box(2,71,58,74)],grit=.12,rad=1);p.put(MO,[[(5,71,1),(10,70.6,.8)],[(49,50,.8),(52,49,.9)]],rad=1);out(p,'gate_back')
    light_png(np.maximum(tint(p,hole(cx,by-1,6.4,h-2,1.6),1.4,.62),tint(p,hole(cx,by-4,3,h-12,1.6),1.6,.9)),'gate_back_glow')
    # 錬成所の扉：小窓に炉の火。上に金床の看板
    W,H=52,74;cx,by,r,h=26,72,13,34;p=Parts(W,H);leaf(p,cx,by,r+1,h,cx-r-1,cx+r+1,0,cx+8);p.put((20,12,10),polys=[box(cx-5.4,by-h-4,cx+5.4,by-h+6)],rad=.6);p.tint((255,128,40),1.,[[(cx,by-h+3,4.6),(cx,by-h-1,3.4)]],blur=.8);p.tint((255,224,130),.9,[[(cx,by-h+4,2.4)]*2],blur=.8)
    [p.put(IRON,[[(cx+x,by-h-4.4,.6),(cx+x,by-h+6.4,.6)]]) for x in(-2.8,.0,2.8)];p.put(DARKIRON,polys=[box(cx-6.6,by-h+5.4,cx+6.6,by-h+7.4)]);arch(p,cx,by,r,h,6.6,(122,108,104));p.put((122,108,104),polys=[box(3,71,49,74)],grit=.12,rad=1)
    p.put(DARKIRON,[[(cx-11,3,.9),(cx+11,3,.9)]]);[p.put(IRON,[[(cx+x,3,.5),(cx+x,7,.5)]]) for x in(-7,7)]
    p.put(DWOOD,polys=[[(cx-11,6.4),(cx+11,6),(cx+11.4,18.6),(cx-10.6,19)]],lines=.3,ang=0,blot=.3,blotc=(50,34,26),rad=1.2,drop=.7);p.put((190,192,204),polys=[[(cx-8,9),(cx+6,9),(cx+6,11),(cx+2.6,12.4),(cx+2.4,14.6),(cx+5,16.8),(cx-4.4,16.8),(cx-1.8,14.6),(cx-2.4,12.4),(cx-6,11.4)]],rad=.8);out(p,'gate_smith')
    # ボスの先の大門（とじた絵・開いた絵）
    W,H=104,124;cx,by,r,h=52,120,29,66;G=(134,130,140)
    for op in(0,1):
        R=np.random.RandomState(31);p=Parts(W,H);p.put((10,10,16),polys=[hole(cx,by,r+1,h)],rad=.6,drop=0)
        if op: leaf(p,cx,by,r,h,cx-r,cx-r+9,.5);leaf(p,cx,by,r,h,cx+r,cx+r-9,.5)
        else: leaf(p,cx,by,r,h,cx-r,cx-.3,0,cx-5);leaf(p,cx,by,r,h,cx+r,cx+.3,0,cx+5)
        arch(p,cx,by,r,h,11,G,1.18,10)
        for sd in(-1,1):      # 両わきの柱と とがった屋根
            x=cx+sd*45;p.put(G,polys=[box(x-5,44,x+5,120)],grit=.13,rad=2.4,blot=.45,blotc=(74,74,70));[p.put((44,42,50),[[(x-4.6,y,.35),(x+4.6,y,.35)]],drop=0) for y in range(54,120,11)]
            p.put(G,polys=[box(x-6.6,40,x+6.6,45)],rad=1.4,grit=.1);p.put(G,polys=[[(x-5.4,40),(x,16),(x+5.4,40)]],rad=2.2,grit=.12);p.put(G,[[(x,15,1.5)]*2])
        sk=(188,180,160);p.put(sk,polys=[[(cx-6,13),(cx-5,7),(cx,4),(cx+5,7),(cx+6,13),(cx+3.4,15.4),(cx+3,20),(cx-3,20),(cx-3.4,15.4)]],rad=2,grit=.1,drop=.8)      # かなめ石の どくろ
        for sd in(-1,1): p.put((24,20,26),[[(cx+sd*2.6,12.2,1.3)]*2],drop=0);p.put(sk,[[(cx+sd*4.6,7,1.2),(cx+sd*10,3.6,1.1),(cx+sd*11.6,-1,.5)]],rad=1)
        p.put((24,20,26),[[(cx,15,.6),(cx,16,.5)]],drop=0);[p.put((60,52,52),[[(cx+x,17.4,.3),(cx+x,20,.3)]],drop=0) for x in(-1.5,0,1.5)]
        p.put(G,polys=[box(0,119,104,124)],grit=.12,rad=1);out(p,'gate_exit_open' if op else 'gate_exit')
    light_png(np.maximum(tint(p,hole(cx,by-1,r-8,h-2,1.5),3.,.75),tint(p,hole(cx,by-2,r-15,h-10,1.6),3.,1.)),'gate_exit_glow')
    # 霧の門：黒い石のアーチと、うずまく霧（4コマ）
    W,H=92,104;cx,by,r,h=46,104,27,52;R=np.random.RandomState(44);p=Parts(W,H);D=(92,90,102);arch(p,cx,by,r,h,11,D,1.18,9)
    for sd in(-1,1): p.put(D,polys=[box(*sorted((cx+sd*26,cx+sd*42))[:1],97,sorted((cx+sd*26,cx+sd*42))[1],104)],grit=.12,rad=1.6);p.put((168,162,150),[[(cx+sd*33,54,2.4),(cx+sd*33,57,1.9)]],rad=1.6);[p.put((20,18,24),[[(cx+sd*33+q,54,.6)]*2],drop=0) for q in(-1,1)]
    p.put((168,162,150),[[(cx,16,3.2),(cx,20,2.4)]],rad=2,drop=.8);[p.put((20,18,24),[[(cx+q,16.4,.9)]*2],drop=0) for q in(-1.4,1.4)];out(p,'fog_frame')
    b=Image.new('L',(W*4,H*4));ImageDraw.Draw(b).polygon([(x*4,y*4) for x,y in hole(cx,by,r+1,h)],fill=255);H0,W0=H*Z,W*Z;m=np.asarray(b.resize((W0,H0),Image.BOX),'f')/255;edge=np.clip(E.blur(m,3.*Z)*1.5-.35,0,1)*m
    yy,xx=np.mgrid[0:H0,0:W0].astype('f')/Z;T1=E.fbm(H0*2,W0,7,2.,sx=1.,sy=.45);T2=E.fbm(H0*2,W0,8,2.4,sx=.8,sy=.6);H=H0;fs=[]
    for f in range(4):
        q=f*H//4;L=np.roll(T1,-q*2,0)[:H]*.6+np.roll(T2,q*2,0)[:H]*.5+.25*np.sin(xx*.22+yy*.09+f*math.pi/2);L=(L-L.min())/(L.max()-L.min());a=edge*np.clip(.42+L*.62+np.clip((yy-70)/90,0,1),0,.96)
        c=np.array((104,116,146),'f')+(np.array((236,240,250),'f')-np.array((104,116,146),'f'))*np.clip(L*1.25-.1,0,1)[...,None];fs.append(Image.fromarray(np.dstack([np.round(c/8)*8,np.round(a*10)/10*255]).clip(0,255).astype('uint8')))
    strip(fs,'fog_gate')
def keydoor():      # 鍵のかかった扉：石のわく・鉄おびの一枚とびら・大きな錠前とくさり。口は 32×64（とびらの下は y=78）
    R=np.random.RandomState(77);OAK=(92,58,38);RU=(98,58,38);S1=(124,120,128)
    # 口の中：横へ通りぬける門なので、まん中は すけていて 向こうの景色が見える。上と両わきに、門の厚みの影だけ
    H,W=80*Z,56*Z;yy,xx=(np.mgrid[0:H,0:W].astype('f')+.5)/Z
    side=np.clip(1-np.minimum(xx-11,45-xx)/7,0,1);top=np.clip(1-(yy-10)/16,0,1);a=np.clip(.16+.55*top**1.4+.5*side**1.6,0,.8)*((xx>11)&(xx<45)&(yy>10)&(yy<79))
    store(np.dstack([np.full((H,W),14.),np.full((H,W),12.),np.full((H,W),20.),a*255]),'keydoor_hole')
    p=Parts(56,80)
    for sd in(-1,1):
        y=79;j=0
        while y>13:
            q=min(8*R.uniform(.85,1.15),y-12);w=8+(1.8 if j%2 else -.4);kk=R.uniform(.82,1.12);x0,x1=sorted((28+sd*16,28+sd*(16+w)))
            p.put(tuple(int(v*kk) for v in S1),polys=[box(x0,y-q+.3,x1,y-.2)],grit=.13,rad=1.7,blot=.45,blotc=(74,74,70),drop=.4);y-=q;j+=1
    for k in range(5):
        a,b=2+k*10.4,2+(k+1)*10.4;key=k==2;kk=R.uniform(.86,1.12)
        p.put(tuple(int(v*kk) for v in S1),polys=[[(a+.3+(k-2)*.5,2-key*2),(b-.3+(k-2)*.5,2-key*2),(b-.3-(k-2)*.6,13+key*2.4),(a+.3-(k-2)*.6,13+key*2.4)]],grit=.13,rad=1.8,blot=.45,blotc=(74,74,70),drop=.6)
    p.put((222,176,84),[ring(28,6,2.,2.,.8,14),[(28,8,.9),(28,13.4,.8)],[(28,11.2,.7),(30.2,11.2,.7)],[(28,13.2,.7),(30.4,13.2,.7)]],rad=.8,drop=.5)      # かなめ石の 鍵のしるし
    out(p,'keydoor_frame')
    p=Parts(36,68)
    p.put(OAK,polys=[box(2,2,34,67)],lines=.36,ang=90,grit=.1,blot=.4,blotc=(54,38,30),rad=1.4)
    for x in np.arange(7.2,33,5.3): p.put((32,21,16),[[(x,2.6,.36),(x,66.4,.36)]],drop=0)
    for y in(9,33,57):
        p.put(DARKIRON,polys=[box(2,y-2.6,34,y+2.6)],blot=.6,blotc=RU,drop=.6)
        for x in(5,12,24,31): p.put((140,142,156),[[(x,y-.2,.8)]*2],drop=.3)
    out(p,'keydoor_leaf');p=Parts(36,68)      # くさりは別の絵（開けると、錠前といっしょに落ちる）
    for sd in(-1,1):      # ななめの くさり
        for i in range(15):
            t=i/14;x=18+sd*(-15+30*t);y=17+32*t
            p.put((150,150,164),[ring(x,y,1.5 if i%2 else .7,1.3,.45,10)],drop=.5)
    out(p,'keydoor_chain')
    p=Parts(20,24)      # 錠前
    p.put((168,170,184),[[(5,11,1.5),(5,6,1.5),(7,2.8,1.5),(10,1.9,1.5),(13,2.8,1.5),(15,6,1.5),(15,11,1.5)]],rad=1.3)
    p.put((196,148,66),polys=[[(2,10),(18,10),(18.4,19),(15.6,23),(4.4,23),(1.6,19)]],rad=2.4,blot=.35,blotc=(104,70,34),grit=.08)
    p.put((112,76,34),[[(3,12,.4),(17,12,.4)],[(3.4,21,.4),(16.6,21,.4)]],drop=0)
    p.put((22,14,10),[[(10,15,1.9)]*2,[(10,15.6,.9),(10,20,1.2)]],drop=0)
    out(p,'keydoor_lock')
def foundry():      # 鍛冶場の仕かけ：動く床・つぶす機械・つり台・とけた鉄の口・固まった溶岩・火山弾
    R=np.random.RandomState(5);RU=(104,58,36);ST=(112,114,126);k=dict(blot=.45,blotc=RU)
    p=Parts(32,16)
    p.put((40,36,38),polys=[box(-2,1.6,34,5.4)],rad=1,grit=.1)
    for i in range(-1,5): p.put(ST,polys=[box(i*8+.5,.2,i*8+7.3,3)],rad=.8,drop=.2,blot=.3,blotc=RU);p.put((58,54,58),[[(i*8+4,1.4,.7)]*2],drop=0)
    p.put(DARKIRON,polys=[box(-2,13.4,34,16)],**k);out(p,'belt')
    p=Parts(14,14);p.put(IRON,[[(7,7,5.2)]*2],rad=3,**k);p.put((30,28,32),[[(7,7,1.6)]*2],drop=0)
    for a in range(0,360,60): p.put((58,56,64),[[(7+math.cos(math.radians(a))*3.5,7+math.sin(math.radians(a))*3.5,.8)]*2],drop=0)
    out(p,'belt_roll')
    p=Parts(52,42)
    p.put(DARKIRON,polys=[box(17,0,35,8)],rad=2,**k);p.put(IRON,polys=[[(6,7),(46,7),(50,12),(50,34),(2,34),(2,12)]],rad=3.4,grit=.12,**k)
    for i in range(7): p.put((206,150,44),polys=[[(4+i*7,16),(7.4+i*7,16),(4.4+i*7,22),(1+i*7,22)]] if i else [[(3.4,16),(6.4,16),(3.8,21)]],drop=0,blot=.4,blotc=(80,50,30))
    p.put((34,32,36),[[(2.6,15.6,.4),(49.4,15.6,.4)],[(2.6,22.4,.4),(49.4,22.4,.4)]],drop=0)
    for x in(7,20,32,45):
        for y in(11.4,29): p.put(ST,[[(x,y,1.3)]*2],drop=.4)
    for i in range(6): p.put(DARKIRON,polys=[[(3+i*7.8,33.4),(10+i*7.8,33.4),(8.6+i*7.8,40.6),(4.4+i*7.8,40.6)]],rad=1.4,**k)
    p.tint((255,96,30),.85,[[(3+i*7.8+1.6,40,.9),(3+i*7.8+5.4,40,.9)] for i in range(6)],blur=1.2);out(p,'press_head')
    p=Parts(14,16);p.put(ST,polys=[box(3,-2,11,18)],rad=2.6,blot=.3,blotc=RU);p.put((58,56,62),[[(2.4,1,.9),(11.6,1,.9)],[(2.4,9,.9),(11.6,9,.9)]],drop=.2);out(p,'press_rod')
    p=Parts(96,18);p.put(IRON,polys=[box(2,1,94,8)],rad=1.8,grit=.1,**k);p.put(ST,polys=[box(1,0,95,2.8)],rad=.8,blot=.3,blotc=RU)
    p.put(DARKIRON,polys=[[(10,8),(86,8),(74,15),(22,15)]],rad=2.4,**k)
    for x in(6,20,34,48,62,76,90): p.put(ST,[[(x,5,1)]*2],drop=.3)
    for x in(10,86): p.put(BRASS,[ring(x,2,2.6,2.6,.9,14)],drop=.4)
    out(p,'ride_plate')
    p=Parts(96,16);p.put(IRON,polys=[box(4,6,92,11)],rad=1.6,**k)
    for x in(12,84): p.put(ST,[[(x,5,4)]*2],rad=2.4);p.put((40,38,44),[[(x,5,1.3)]*2],drop=0)
    out(p,'ride_trolley')
    p=Parts(32,12);p.put(DARKIRON,polys=[box(-2,2,34,4.4),box(-2,8,34,10.4)],**k);p.put(IRON,polys=[box(-2,4.4,34,8)],rad=1,**k);p.put(ST,[[(8,6.2,.8)]*2,[(24,6.2,.8)]*2],drop=.2);out(p,'ride_rail')
    p=Parts(44,20);p.put(DARKIRON,polys=[[(2,0),(42,0),(36,11),(32,19),(12,19),(8,11)]],rad=3,grit=.12,**k);p.put(IRON,[[(3,2,1.4),(41,2,1.4)]],**k);p.put((26,16,14),polys=[box(13,15,31,20)],drop=0);p.tint((255,120,36),1.,[[(14,18.6,1.6),(30,18.6,1.6)]],blur=1.4);out(p,'pour_mouth')
    W,H=64,64;yy,xx=np.mgrid[0:H*Z,0:W*Z].astype('f')/Z      # 固まった溶岩：黒い岩の板に、赤いひび。横につながる
    pts=[(r1,r2) for r1,r2 in zip(R.uniform(0,W,22),R.uniform(4,H,22))];d=np.full((3,)+xx.shape,1e9,'f')
    for px,py in pts:
        for o in(-W,0,W):
            q=np.hypot(xx-px-o,(yy-py)*1.25);d=np.sort(np.concatenate([d,q[None]]),0)[:3]
    edge=d[1]-d[0];n=E.fbm(H*Z,W*Z,9,2.2);n=(n-n.min())/(n.max()-n.min());b=np.minimum(1,.45+edge*.12)*(.7+.5*n);c=np.stack([58*b,54*b,58*b],-1)
    lip=np.clip(1-(yy-3)/3,0,1);c+=lip[...,None]*np.array((60,54,56));hot=np.clip(1-edge/1.5,0,1)*np.clip((yy-7)/14,0,1)*np.clip(1.15-yy/90,0,1)*np.clip(n*1.8-.25,0,1);c=c*(1-hot[...,None])+np.array((255,118,34))*hot[...,None]
    top=3+1.6*np.sin(xx/W*2*math.pi*2)+1.*np.sin(xx/W*2*math.pi*5+1);store(np.dstack([c.clip(0,255),(yy>top)*255.]),'basalt')
    p=Parts(20,20);q=[(10+math.cos(a)*8*R.uniform(.82,1.08),10+math.sin(a)*8*R.uniform(.82,1.08)) for a in np.linspace(0,6.28,12)[:-1]];p.put((74,56,54),polys=[q],rad=4,grit=.2);p.tint((255,120,30),1.,[[(6,6,.7),(10,10,.9),(9,15,.6)],[(10,10,.8),(15,8,.6)],[(5,12,.6),(10,10,.6)]],blur=.6);p.tint((255,190,90),.8,[[(10,16,3),(13,15,2)]],blur=1.6);out(p,'meteor')
def snow():         # 雪山の仕かけ：ころがる雪玉
    R=np.random.RandomState(9);p=Parts(34,34);p.put((206,220,238),[[(17,17,15.4)]*2],rad=9,grit=.06)
    for _ in range(16):
        a,r=R.uniform(0,6.28),R.uniform(2,12);p.tint((132,160,204),.5,[[(17+math.cos(a)*r,17+math.sin(a)*r,R.uniform(.8,2.2)),(17+math.cos(a+.3)*r,17+math.sin(a+.3)*r,.8)]],blur=1.)
    for x,y in((10,9),(24,22),(12,25)): p.put((92,96,110),[[(x,y,1.3)]*2],drop=.3)
    out(p,'snowball')
    p=Parts(34,14);q=[(1,3),(9,1.6),(20,2.4),(33,1.8),(32,7),(26,9.6),(21,8.6),(15,12),(9,9),(4,9.8)];p.put((150,196,226),polys=[q],rad=3,grit=.05);p.tint((236,248,255),.95,polys=[[(1,3),(9,1.6),(20,2.4),(33,1.8),(32.4,4),(20,4.6),(9,3.8),(1.4,5)]],blur=.6)
    p.tint((70,120,170),.8,[[(12,3,.4),(14,6,.5),(12,9,.4)],[(14,6,.4),(20,7,.4)],[(24,2.6,.4),(23,6,.5),(26,9,.4)]]);out(p,'ice_floe')
def waterworks():   # 水路の仕かけ：いかだ・水門の鉄ごうし
    p=Parts(148,24);k=dict(blot=.4,blotc=(52,66,44))
    for i,c in enumerate((WOOD,DWOOD,WOOD,DWOOD,WOOD,DWOOD,WOOD,WOOD,DWOOD)):
        x=2+i*16;p.put(c,polys=[box(x,3,x+16.4,15)],rad=5,grit=.12,**k);p.tint((235,208,160),.35,[[(x+2,4.6,.8),(x+14,4.6,.8)]],blur=.7)
    p.put(DWOOD,polys=[box(6,13,142,18)],rad=2,**k)
    for x in(12,72,134): p.put((150,132,96),[[(x,2.6,1.5),(x+1,18,1.5)],[(x+4,2.6,1.5),(x+3,18,1.5)]],drop=.4)
    out(p,'raft')
    p=Parts(26,68);k=dict(blot=.45,blotc=(96,58,38))
    for x in(4,10,16,22): p.put(IRON,[[(x,2,1.7),(x,62,1.7)]],rad=1.4,**k);p.put(IRON,polys=[[(x-1.8,61),(x+1.8,61),(x,67)]],**k)
    for y in(8,28,48): p.put(DARKIRON,polys=[box(1,y,25,y+4.6)],rad=1.4,**k);[p.put((112,114,126),[[(x,y+2.3,.9)]*2],drop=.3) for x in(4,10,16,22)]
    out(p,'water_gate')
def belfry():       # 大聖堂の仕かけ：ゆれる刃・大きな鐘・祭壇の台
    k=dict(blot=.35,blotc=(96,58,38));p=Parts(58,40)
    p.put(DARKIRON,polys=[box(25,0,33,14)],rad=2,**k)
    q=[(29+math.cos(a)*27,6+math.sin(a)*29) for a in np.linspace(.18,math.pi-.18,26)];p.put((150,154,170),polys=[q+[(12,14),(29,10),(46,14)]],rad=5,grit=.1,blot=.2,blotc=(120,60,48))
    p.tint((240,246,255),.85,[[(x,y,.8) for x,y in q]],blur=.5);p.put(IRON,polys=[[(14,13),(29,9),(44,13),(40,19),(29,22),(18,19)]],rad=3,**k)
    for x in(20,29,38): p.put(BRASS,[[(x,15,1.5)]*2],drop=.4)
    out(p,'pendulum')
    p=Parts(66,72);k=dict(blot=.4,blotc=(70,104,84));p.put(DARKIRON,polys=[box(29,0,37,10)],rad=2);p.put(BRASS,[ring(33,8,5,5,1.8,18)])
    L=[(33,10),(22,13),(16,20),(14,32),(12,44),(7,54),(3,60),(63,60),(59,54),(54,44),(52,32),(50,20),(44,13)];p.put((178,130,58),polys=[L],rad=13,grit=.1,**k)
    for y,a,b in((22,16,50),(46,12,54),(56,6,60)): p.put((212,168,84),[[(a,y,1.1),(33,y+1.6,1.1),(b,y,1.1)]],rad=1.2,**k)
    for i in range(5): p.put((214,170,88),[ring(20+i*6.6,34,2.6,4.4,.8,14)],drop=.4)
    p.put(DARKIRON,[[(33,58,2.2),(33,65,3.6)]],rad=3);p.tint((255,232,160),.5,[[(21,20,1.6),(18,40,1.8)]],blur=2);out(p,'great_bell')
    p=Parts(98,26);S=(150,146,156);k=dict(blot=.25,blotc=(96,92,108));p.put(S,polys=[box(1,1,97,8)],rad=2,grit=.12,**k);p.put((126,122,134),polys=[[(6,8),(92,8),(84,18),(14,18)]],rad=3,grit=.14,**k);p.put((104,100,112),polys=[box(20,17,78,25)],rad=2,grit=.14,**k)
    for x in(32,66): p.put(BRASS,[ring(x,13,4,3.6,.9,18)],drop=.4)
    p.put(BRASS,[[(3,4.6,.6),(95,4.6,.6)]],drop=.2);out(p,'altar_slab')
def siege():        # お城攻めの仕かけ：攻城やぐら・車輪・大弓・太い矢・ころがる樽
    k=dict(blot=.35,blotc=(52,40,34));p=Parts(120,250)      # 床は 上から 20・68・116・164・212（地面は 244）
    for y in(20,68,116,164):                                # 奥の板かべ
        for i in range(8): p.put((66,48,38),polys=[box(8+i*13,y+8,20.4+i*13,y+48)],rad=2,grit=.16,**k)
    p.tint((8,6,10),.45,polys=[box(8,20,112,212)])
    for q,y in enumerate((28,76,124,172)): p.put(DWOOD,[[(14,y+(38 if q%2 else 2),2.4),(106,y+(2 if q%2 else 38),2.4)]],rad=2,**k)
    for x in(8,60,112): p.put(WOOD,polys=[box(x-4,2 if x!=60 else 20,x+4,226)],rad=4,grit=.14,**k)
    for y in(20,68,116,164,212):
        p.put(WOOD,polys=[box(2,y,118,y+8)],rad=3,grit=.14,**k);p.tint((235,208,160),.4,[[(3,y+1,.8),(117,y+1,.8)]],blur=.6)
        for x in(8,60,112): p.put(IRON,[[(x,y+4,1.7)]*2],drop=.4)
    for i in range(4): p.put((122,84,58) if i%2 else (96,66,50),polys=[[(104,30+i*46),(118,28+i*46),(119,74+i*46),(112,80+i*46),(104,72+i*46)]],rad=6,grit=.2,**k)
    for x in(3,16,90,104): p.put(DWOOD,polys=[[(x,4),(x+6,0),(x+12,4),(x+12,20),(x,20)]],rad=2,grit=.14,**k)
    p.put((128,30,32),polys=[[(28,30),(52,30),(52,62),(46,56),(40,66),(34,56),(28,62)]],rad=3,**k)
    p.put(DWOOD,polys=[box(6,222,114,232)],rad=3,**k);out(p,'siege_tower')
    p=Parts(92,54)                                          # 矢をふせぐ 皮ばりの屋根（板の上の面は y=6）
    for x in(10,82): p.put(WOOD,[[(x,10,2.6),(x,54,2.8)]],rad=3,grit=.14,**k)
    for a,b in((12,30),(80,62)): p.put(DWOOD,[[(a,30,1.8),(b,12,1.6)]],rad=2,**k)
    p.put((112,76,54),polys=[[(4,8),(88,8),(90,18),(78,24),(66,18),(52,25),(38,18),(24,24),(12,19),(2,20)]],rad=5,grit=.2,**k);out(p,'shelter')
    p=Parts(34,34);c=17
    p.put(WOOD,polys=[ring(c,c,15.5,15.5,0,30)] if 0 else [[(c+math.cos(a)*15.5,c+math.sin(a)*15.5) for a in np.linspace(0,math.tau,30)]],rad=5,grit=.14,**k)
    for a in(0,math.pi/3,2*math.pi/3): p.put(DWOOD,[[(c-math.cos(a)*12,c-math.sin(a)*12,1.6),(c+math.cos(a)*12,c+math.sin(a)*12,1.6)]],rad=2)
    p.put(IRON,[ring(c,c,14.6,14.6,1.5,30)],rad=1.5,**k);p.put(IRON,[[(c,c,3.4)]*2],rad=2);out(p,'siege_wheel')
    p=Parts(62,46)
    p.put(DWOOD,[[(18,44,3),(31,22,3)],[(46,44,3),(33,22,3)]],rad=3,**k);p.put(WOOD,polys=[box(8,40,54,46)],rad=2,**k)
    p.put(WOOD,polys=[[(8,18),(58,20),(58,28),(8,24)]],rad=4,grit=.14,**k);p.put(IRON,[[(20,21,2.6)]*2,[(46,24,2.6)]*2],drop=.5)
    p.put((150,120,84),[[(16,2,1.6),(12,10,2.6),(15,21,3),(12,32,2.6),(16,40,1.6)]],rad=3,**k);p.put((214,204,180),[[(16,2,.5),(40,21,.5),(16,40,.5)]],drop=.3)
    p.put(IRON,[[(40,21,1.2),(6,21,1.4)]],rad=1);p.put((190,194,206),polys=[[(0,21),(8,17),(8,25)]],rad=2)
    p.put(DARKIRON,[ring(52,26,5,5,1.3,18)],**k);out(p,'ballista')
    p=Parts(46,12);p.put(WOOD,[[(4,6,1.5),(36,6,1.5)]],rad=1.4);p.put((196,200,212),polys=[[(45,6),(34,1),(36,6),(34,11)]],rad=2)
    p.put((128,30,32),polys=[[(1,1),(9,4),(9,8),(1,11),(4,6)]],rad=1);out(p,'ballista_bolt')
    p=Parts(32,32);c=16
    p.put((120,78,48),polys=[[(c+math.cos(a)*15,c+math.sin(a)*15) for a in np.linspace(0,math.tau,30)]],rad=8,grit=.16,blot=.4,blotc=(40,28,24))
    for y in(8,13,19,24): p.put((74,48,34),[[(c-math.sqrt(max(0,196-(y-c)**2)),y,.6),(c+math.sqrt(max(0,196-(y-c)**2)),y,.6)]],drop=.3)
    p.put(IRON,[ring(c,c,13.6,13.6,1.6,30)],rad=1.5,**k);p.put(DARKIRON,polys=[box(14,2,18,30)],rad=1);p.tint((255,170,70),.7,[[(8,9,1.6),(12,6,1.8)],[(22,23,1.8),(25,19,1.5)]],blur=1.6);out(p,'barrel_roll')
def bridge():       # 森の こわれた木の橋：板の道（左・中・右）・手すり・割れた板・橋げた・たれた板
    R=np.random.RandomState(21);k=dict(blot=.45,blotc=(58,70,46));G=(118,98,80);D=(80,64,54);RO=(150,128,92)
    def jag(x,y0,y1,d): return [(x+d*R.uniform(1,7),y0+(y1-y0)*t) for t in(.12,.34,.5,.7,.9)]
    def planks(p,x0,x1,y,skip=()):
        x=x0;i=0
        while x<x1-3:
            w=min(R.uniform(7,10.5),x1-x)
            if i not in skip:
                t,b=y+R.uniform(-.5,.7),y+6.2+R.uniform(-.6,1.4);sl=R.uniform(-.6,.6);c=tuple(int(v*R.uniform(.82,1.12)) for v in G)
                p.put(c,polys=[[(x+.5,t),(x+w-.7,t+sl),(x+w-.7,b+sl),(x+w*.6,b+R.uniform(0,1.6)),(x+.5,b)]],rad=2.4,grit=.2,**k)
                p.tint((226,206,170),.35,[[(x+1.4,t+.9,.6),(x+w-1.6,t+sl+.9,.6)]],blur=.5);p.put((46,42,44),[[(x+w/2,t+2.4,.7)]*2],drop=.2)
            x+=w;i+=1
    for name,W,l,r,skip in(('bridge_l',80,0,1,(6,)),('bridge_m',64,1,1,(3,)),('bridge_r',80,1,0,(2,))):
        p=Parts(W+20,24);a,b=10,10+W
        L=[(a,9)]+([(x,y) for x,y in jag(a,9,17,-1)] if l else [])+[(a,17),(b,17)]+([(x,y) for x,y in reversed(jag(b,9,17,1))] if r else [])+[(b,9)]
        p.put(D,polys=[L],rad=4,grit=.2,**k);p.put(tuple(int(v*.7) for v in D),polys=[box(a+1,14.5,b-1,17.5)],rad=1,**k)
        planks(p,a,b,4,skip)
        for e,d in((a,-1),(b,1)):                 # 折れた はしの とがった木ぎれ
            if (d<0 and l) or (d>0 and r):
                for q in range(3): y=5+q*2.4;n=R.uniform(3,8);p.put(G,polys=[[(e-d*2,y-1),(e+d*n,y+R.uniform(-.8,1.6)),(e-d*2,y+1.6)]],rad=1,**k)
        for x in(a+7,b-7): p.put(RO,[[(x-2,3.4,1.1),(x-1.4,17.6,1.1)],[(x+1,3.4,1.1),(x+1.4,17.6,1.1)]],drop=.4)
        p.put((92,112,58),[[(a+W*.3,4.2,1.),(a+W*.44,3.8,1.2)],[(a+W*.7,4.4,.9),(a+W*.78,4.,1.)]],rad=1,drop=.2);out(p,name)
        p=Parts(W+20,48);posts=[a+6,b-6] if W<70 else [a+6,a+W/2,b-6]      # 手すり（床の上の面は y=46）
        for i,x in enumerate(posts): h=R.uniform(12,18);t=R.uniform(-2,2);p.put(D,polys=[[(x-2.6,47),(x-2.2+t,h+2),(x+t,h-1.5),(x+2.2+t,h+2),(x+2.6,47)]],rad=3,grit=.2,**k);posts[i]=(x,t)
        for yy in(21,33):
            for (x,t),(X,T2) in zip(posts,posts[1:]): p.put(RO,[[(x+t*.6+(X+T2*.6-x-t*.6)*u,yy+math.sin(u*math.pi)*7,1.) for u in np.linspace(0,1,12)]],rad=1,drop=.4)
        for (x,t),d,on in((posts[0],-1,l),(posts[-1],1,r)):
            if on:
                p.put(RO,[[(x+t*.6,21,1.),(x+d*4,27,1.),(x+d*7,38,.9),(x+d*6.4,45,.6)]],rad=1,drop=.4)
        for x,t in posts: p.put(RO,[[(x-2.8+t*.6,21,1.2),(x+2.8+t*.6,21.8,1.2)],[(x-2.8+t*.4,33,1.2),(x+2.8+t*.4,33.8,1.2)]],drop=.4)
        out(p,name.replace('bridge','bridge_rail'))
    p=Parts(36,18);planks(p,2,34,3)                                       # 割れた板（乗ると落ちる）
    p.put(RO,[[(4,2.6,1.),(5,10.4,1.)],[(31,2.6,1.),(30.4,10.4,1.)]],drop=.4);p.tint((14,10,12),.95,[[(10,3,.5),(13,5.6,.8),(11.6,8,.5),(14,10,.4)],[(22,3.4,.5),(20,6,.8),(23,8.6,.5)]],blur=.3)
    p.put(D,polys=[[(9,10),(16,9.6),(14,14.6),(12,11.6)],[(22,10),(27,10),(25.6,13.4)]],rad=1.4,**k);out(p,'bridge_plank')
    p=Parts(52,150)                                                       # 橋げた
    for x,t in((12,-5),(40,5)): p.put(D,[[(x,0,4.),(x+t*.5,70,4.3),(x+t,150,4.8)]],rad=5,grit=.22,**k);p.tint((210,190,156),.25,[[(x-1.6,4,.8),(x+t-1.8,146,.9)]],blur=1)
    for y in(14,49,97): p.put(tuple(int(v*.85) for v in D),[[(9,y+(28 if y<49 else 36),2.),(43,y,2.)]] if y!=49 else [[(9,y,2.),(26,y+18,2.)],[(35,y+28,1.8),(44,y+37,2.)]],rad=2,grit=.2,**k)
    for y in(9,43,91): p.put(G,polys=[box(2,y,50,y+5)],rad=2,grit=.2,**k);[p.put(RO,[[(x-4,y-1,1.),(x+4,y+6,1.)],[(x+4,y-1,1.),(x-4,y+6,1.)]],drop=.4) for x in(11,41)]
    for x in(6,45): p.put((92,112,58),[[(x-3,148,2.),(x+3,140,1.4),(x+1,132,.8)]],rad=2,drop=.2)
    out(p,'bridge_trestle')
    p=Parts(100,18)                                                       # 穴の上に のこった つり綱
    for y,sag in((3,5),(9,7)): p.put(RO,[[(100*u,y+math.sin(u*math.pi)*sag,1.) for u in np.linspace(0,1,20)]],rad=1,drop=.4)
    out(p,'bridge_rope')
    p=Parts(20,52);p.put(RO,[[(10,0,1.),(9,16,1.),(11,30,1.)]],rad=1);p.put(G,polys=[[(3,26),(15,30),(13.6,37),(9,35.4),(7,38),(1.6,33)]],rad=2.4,grit=.2,**k);p.put(RO,[[(10,30,.9),(12,42,.8),(11,50,.5)]],drop=.3);out(p,'bridge_dangle')
def road():         # 森の道：踏みかためた道の帯（256でくり返す）・石の灯ろう・木のさく・段の丸太・道しるべ・ころがる岩・落石の山
    R=np.random.RandomState(77);W=256;p=Parts(W,16);E1=(150,124,96);k=dict(blot=.4,blotc=(84,70,56))
    p.put(E1,polys=[[(-6,4)]+[(x,3.2+math.sin(x*2*math.pi/W*3)*.5+math.sin(x*2*math.pi/W*8)*.4) for x in range(-6,W+7,3)]+[(W+6,4)]+[(x,10.4+math.sin(x*2*math.pi/W*5)*1.2+math.sin(x*2*math.pi/W*13)*.7) for x in range(W+6,-7,-3)]],rad=3,grit=.2,**k)
    st=[(R.uniform(0,W),R.uniform(4.2,8.6),R.uniform(1.2,3.8)) for _ in range(74)]
    for x,y,q in sorted(st,key=lambda t:t[1]):
        kk=R.uniform(.82,1.2);c=tuple(int(v*kk) for v in ((158,148,136) if R.rand()<.7 else (132,112,92)));a=R.uniform(-.2,.2)
        P=[(math.cos(t)*q*R.uniform(.9,1.1),math.sin(t)*q*.52*R.uniform(.9,1.1)) for t in np.linspace(0,math.tau,10)[:-1]]
        for o in(-W,0,W):
            if -8<x+o<W+8: p.put(c,polys=[[(x+o+u,y+v) for u,v in P]],rad=1.6,grit=.12,drop=.5)
    out(p,'road',.95)
    p=Parts(30,66);S=(132,126,126);m=dict(grit=.13,blot=.5,blotc=(78,92,62))      # 石の灯ろう（道の目印。中に火）
    p.put(S,polys=[box(5,60,25,66)],rad=1.6,**m);p.put(S,polys=[box(8,55,22,60)],rad=1.4,**m);p.put(S,polys=[[(11,55),(11.6,34),(18.4,34),(19,55)]],rad=2.4,**m);p.put(S,polys=[[(7,34),(6,30),(24,30),(23,34)]],rad=1.4,**m)
    p.put((30,20,18),polys=[box(9,17,21,30)],rad=.6);p.tint((255,140,46),1.,[[(15,27,4.6),(15,22,3.4)]],blur=1.);p.tint((255,232,150),1.,[[(15,26.4,2.4),(15,23,1.3)]],blur=.8)
    for x in(8.6,21.4): p.put(S,polys=[box(x-1.6,17,x+1.6,30)],rad=1.,**m)
    p.put(S,polys=[[(3,17.4),(8,11),(15,7),(22,11),(27,17.4)]],rad=2.6,**m);p.put(S,[[(15,6,1.8)]*2],rad=1.4);p.put((86,104,56),[[(5,16,1.1),(10,11.4,1.2)]],rad=1,drop=.3);out(p,'road_lantern')
    p=Parts(80,30);G=(120,98,78)                                                  # 木のさく
    for x,h in((6,4),(28,7),(51,5),(74,8)): t=R.uniform(-1.4,1.4);p.put(G,polys=[[(x-2.4,30),(x-2+t,h+2),(x+t,h-1),(x+2+t,h+2),(x+2.4,30)]],rad=2.4,grit=.2,**k)
    for a,b in(((1,12),(52,11)),((27,14),(79,13)),((2,21),(30,23)),((49,20),(78,22))): p.put(tuple(int(v*R.uniform(.85,1.05)) for v in G),[[(a[0],a[1],1.7),(b[0],b[1],1.5)]],rad=1.4,grit=.2,**k)
    for x in(6,28,51,74): p.put((150,128,92),[[(x-2.6,11.6,.7),(x+2.8,13,.7)],[(x-2.6,13.4,.7),(x+2.8,11.4,.7)]],drop=.4)
    out(p,'road_fence')
    p=Parts(18,10);p.put((104,82,62),[[(3,5,2.8),(15,5,2.8)]],rad=2.6,grit=.2,**k);p.put((168,138,104),[[(14.4,5,2.5)]*2],rad=1.4);p.put((112,84,60),[[(14.4,5,1.1)]*2],drop=0);out(p,'road_log')
    p=Parts(44,52);p.put(G,polys=[[(19,52),(19.6,3),(22,0),(24.4,3),(25,52)]],rad=2.6,grit=.2,**k)      # 道しるべ：お城の形をほった、右むきの矢
    p.put((136,108,82),polys=[[(4,9),(34,8),(42,15),(34,22),(4,21)]],lines=.3,ang=0,rad=2,**k);p.put((58,42,34),polys=[[(11,19),(11,12.6),(12.6,12.6),(12.6,14),(14.4,14),(14.4,11),(17.6,11),(17.6,14),(19.4,14),(19.4,12.6),(21,12.6),(21,19)]],rad=.6,drop=0);p.put((58,42,34),[[(25,15,.8),(34,15,.8)],[(31,12.4,.8),(34.4,15,.8),(31,17.6,.8)]],drop=0)
    for x in(20,24): p.put((60,58,66),[[(x,10.4,.6)]*2],drop=.2);p.put((60,58,66),[[(x,19.6,.6)]*2],drop=.2)
    p.put((92,112,58),[[(15,51,2.),(29,51,2.2)]],rad=1.4);out(p,'road_sign')
    RC=(124,112,104)
    p=Parts(34,34);p.put(RC,polys=[[(17+math.cos(a)*q,17+math.sin(a)*q) for a,q in zip(np.linspace(0,math.tau,13)[:-1],(15,14,15.4,13.6,15,14.6,13.4,15,14,15.2,13.8,14.6))]],rad=8,grit=.2,**k)
    for a in(((8,10,.5),(14,15,.6),(12,23,.4)),((24,8,.4),(21,14,.6),(26,20,.5)),((17,20,.5),(23,27,.4))): p.put((56,48,46),[list(a)],drop=0)
    p.put((88,100,60),[[(9,22,1.6),(13,26,1.3)]],rad=1,drop=.2);out(p,'boulder')
    p=Parts(150,62)                                                               # 落石の山（折れた木がはさまる）
    p.put((96,76,58),[[(20,52,4.),(70,26,3.6),(112,6,2.6)],[(84,20,1.8),(82,6,1.)]],rad=3,grit=.22,**k)
    L=[(R.uniform(8,142),R.uniform(6,15)) for _ in range(34)]
    for i,(x,q) in enumerate(sorted(L,key=lambda t:-t[1])):
        h=44*math.exp(-((x-78)/38)**2);y=60-h*R.uniform(.1,1)-q*.2;q=min(q,(62-y)+7);kk=R.uniform(.78,1.2);c=tuple(int(v*kk) for v in RC)
        p.put(c,polys=[[(x+math.cos(a)*q*R.uniform(.82,1.15),y+math.sin(a)*q*.7*R.uniform(.85,1.1)) for a in np.linspace(0,math.tau,9)[:-1]]],rad=4,grit=.2,**k)
    out(p,'rockslide')
BARKC=(92,78,70)
def _limb(p,q,rad=4,col=BARKC):
    p.put(col,[q],rad=rad,grit=.26,blot=.4,blotc=(62,72,48));p.tint((208,178,150),.28,[[(x-r*.35,y-r*.45,max(.3,r*.16)) for x,y,r in q]],blur=.8)
def _twig(p,R,x,y,a,L,r,d,gn=0.):
    n=5;q=[(x,y,r)]
    for i in range(n): a+=R.uniform(-.22,.22)+gn;x+=math.cos(a)*L/n;y+=math.sin(a)*L/n;q.append((x,y,r*(1-.55*(i+1)/n)))
    _limb(p,q,max(.8,r))
    if d>0:
        for s in(-1,1):
            if R.rand()<.9: _twig(p,R,x,y,a+s*R.uniform(.25,.75),L*R.uniform(.55,.8),r*.45,d-1,gn)
        m=q[3];_twig(p,R,m[0],m[1],a+R.choice([-1,1])*R.uniform(.5,.9),L*.5,r*.35,d-1,gn)
def boughs():       # 乗れる枝。bough_長さ_すきま×2：左の幹から右へ。絵の左はし＝幹の中心、上の面は y=22、右に16のあき
    for n,g in((5,3),(6,3),(7,2),(9,4),(9,3),(7,1),(6,4),(9,1),(7,4),(8,3),(7,3)):
        R=np.random.RandomState(n*17+g);G=g*8;L=n*16;W=G+L+18;p=Parts(W,66);r0=5.4+L*.018;m=9;q=[]
        def rr(t): return r0*(1-.62*t)
        for i in range(m*2+1):
            t=i/(m*2);x=t*(G+L+2);r=rr(t);c=max(0.,1-x/(G+10))**1.6*17        # 幹のつけねは 下から はえる
            q.append((x,22+r+c+R.uniform(-.5,.5)*(x>G),r))
        for i in range(max(2,n-3)):                                          # 下がる小枝
            x=G+L*(.12+.8*(i+R.uniform(.1,.7))/max(2,n-3));t=x/(G+L);_twig(p,R,x,22+rr(t)*1.3,R.uniform(.7,2.1),R.uniform(12,20),1.5,1)
        for x in(G+L*.45,G+L*.86): _twig(p,R,x,24,-R.uniform(.5,1.1),R.uniform(9,14),1.1,1)
        e=q[-1];_twig(p,R,e[0]-2,e[1],-.25,15,e[2]*.7,1);_twig(p,R,e[0]-3,e[1]+1,.5,13,e[2]*.6,1)
        _limb(p,q,5)
        for i in range(n): x=G+R.uniform(4,L-4);p.put((80,86,58),[[(x-5,22.4,.9),(x,21.8,1.3),(x+R.uniform(3,7),22.5,.8)]],rad=1,drop=.2)
        for i in range(2): x=G+R.uniform(8,L-8);p.put((52,42,40),[[(x,27,1.5),(x+2,27.6,1.2)]],drop=.2)
        out(p,'bough_%d_%d'%(n,g))
def climb_trees():  # 登れる枝の はえる大木（根もとは 絵の下から4）。高さ 220・290・370
    for k,(H,w) in enumerate(((220,9),(290,11),(370,12.5))):
        R=np.random.RandomState(50+k);W=230;p=Parts(W,H);cx=W/2;b=H-4;top=78+k*10
        for a in(-2.35,-1.95,-1.55,-1.15,-.8): _twig(p,R,cx+R.uniform(-3,3),top+R.uniform(-6,12),a,R.uniform(38,48),w*.42,3)
        for s,y in((-1,top+34),(1,top+58)): _twig(p,R,cx,y,-1.57+s*1.05,36,w*.3,2)
        n=14;_limb(p,[(cx+math.sin(i*.55+k)*3.4*(i/n),b-(b-top)*i/n,w*(1.25-.35*min(1,i/3)-.45*i/n)) for i in range(n+1)],8)
        for s,l,r in((-1,3.4,.62),(1,3.,.58),(-1,1.9,.5),(1,1.7,.5)): _limb(p,[(cx+s*w*.5,b-w*1.6,w*r),(cx+s*w*l*.6,b-w*.45,w*r*.7),(cx+s*w*l,b+3,w*r*.35)],4)
        for i in range(4): y=R.uniform(top+30,b-30);x=cx+R.uniform(-w*.4,w*.4);p.tint((28,22,26),.75,[[(x,y-9,.4),(x+1,y,.7),(x-.5,y+10,.4)]],blur=.5)
        y=top+(b-top)*.55;p.put((34,28,30),[[(cx+1,y-7,1.8),(cx+2,y,3.2),(cx+1,y+7,1.6)]],drop=.2);p.put((80,86,58),[[(cx-w*.9,b-10,2.4),(cx-w*.7,b-34,1.4)],[(cx+w*.8,b-6,2.2),(cx+w*.6,b-24,1.2)]],rad=1.5,drop=.2)
        out(p,'climb_tree%d'%(k+1))
def root_steps():   # 土の かべから はえた根の足場（左の かべから右へ。左に10は かべの中。上の面は y=6）。lid は 両がわの かべに わたる
    C=(104,80,60)
    for n in(2,3,4,5):
        for lid in((0,) if n<4 else (1,)):
            R=np.random.RandomState(n*7);L=n*16;W=L+20;p=Parts(W,34)
            for j,(yy,r) in enumerate(((12,3.),(9.6,3.6))):
                e=W if lid else 10+L-j*2;_limb(p,[(e*t,yy+math.sin(t*5+j*2)*1.4+(0 if lid else t*0),r*(1-(0 if lid else .5)*t)) for t in np.linspace(0,1,12)],3,C)
            for i in range(n+1): x=R.uniform(12,8+L);_twig(p,R,x,13,1.57+R.uniform(-.5,.5),R.uniform(7,15),1.1,1)
            for i in range(n): x=R.uniform(12,6+L);p.put((80,86,58),[[(x-4,6.6,.8),(x+3,6.4,1.1)]],rad=1,drop=.2)
            out(p,'root_%s%d'%('lid' if lid else 'step',n))
def perch_tree():   # カラスの止まり木：左へ のびた太い枝（枝の上の面は y=60、x=24〜64）
    R=np.random.RandomState(33);p=Parts(160,156);C=(92,78,70)
    k=dict(blot=.4,blotc=(62,72,48))
    def limb(q,rad=4): p.put(C,[q],rad=rad,grit=.26,**k);p.tint((208,178,150),.28,[[(x-r*.45,y-r*.3,max(.3,r*.16)) for x,y,r in q]],blur=.8)
    def twig(x,y,a,L,r,d):
        n=5;q=[(x,y,r)]
        for i in range(n): a+=R.uniform(-.22,.22);x+=math.cos(a)*L/n;y+=math.sin(a)*L/n;q.append((x,y,r*(1-.55*(i+1)/n)))
        limb(q,max(.8,r))
        if d>0:
            for s in(-1,1):
                if R.rand()<.9: twig(x,y,a+s*R.uniform(.25,.75),L*R.uniform(.55,.8),r*.45,d-1)
            m=q[3];twig(m[0],m[1],a+R.choice([-1,1])*R.uniform(.5,.9),L*.5,r*.35,d-1)
    twig(92,50,-2.0,34,3.6,3);twig(102,58,-1.0,38,4.2,3);twig(98,62,-1.5,40,3.4,3)
    limb([(98,82,6.2),(84,72,5),(66,65,4.2),(46,63.6,3.6),(28,63,3),(14,58,1.8),(5,50,.7)],5)
    twig(16,58,2.5,14,1.2,1);twig(70,66,1.9,16,1.4,1);twig(40,65,1.4,11,1.,0)
    limb([(108,156,12),(105,138,9),(102,116,8),(99,94,7.8),(99,74,7),(98,56,5)],7)
    for q in([(104,146,6),(90,152,4.4),(78,156,2)],[(110,146,6),(124,151,4.2),(138,156,2)],[(108,150,5),(108,157,4)]): limb(q,4)
    p.put((34,28,30),[[(103,112,1.6),(102,118,2.8),(103,124,1.4)]],drop=.2)
    p.tint((30,24,28),.7,[[(100,138,.6),(98,120,.5),(96,100,.5)],[(108,140,.6),(106,122,.5),(103,98,.5)]],blur=.5);out(p,'perch_tree')
def bonfire():      # かがり火：石の輪・組んだまき・鉄の三脚と 残り火のかご。64×64 が9コマ（火なし1＋火あり8）。地面は y=62
    W=H=64;CX=32;G=62;N=8;ST=(124,120,126);BARK=(104,70,46);CHAR=(38,28,28)
    def stone(p,x,y,rx,ry,sd,warm):
        r=np.random.RandomState(sd);q=[(x+math.cos(a)*rx*r.uniform(.86,1.1),y+math.sin(a)*ry*r.uniform(.86,1.08)) for a in np.linspace(0,6.28,9)[:-1]];k=r.uniform(.84,1.12)
        p.put(tuple(int(v*k) for v in ST),polys=[q],grit=.13,rad=2.2,blot=.4,blotc=(74,72,74))
        if warm: p.tint((255,140,60),.5*warm,[[(x-rx*.5,y-ry*.75,1.),(x+rx*.5,y-ry*.75,1.)]],blur=.7)
    def log(p,x0,y0,x1,y1,w,lit):
        mx,my=x0+(x1-x0)*.5,y0+(y1-y0)*.5;p.put(BARK,[[(x0,y0,w),(mx,my,w*.95)]],lines=.34,ang=math.degrees(math.atan2(y1-y0,x1-x0)),blot=.3,blotc=(60,40,30));p.put(CHAR,[[(mx,my,w*.98),(x1,y1,w*.7)]],lines=.4,ang=math.degrees(math.atan2(y1-y0,x1-x0)))
        p.put((168,124,80),[[(x0,y0,w*.98)]*2],rad=.8);p.put((112,74,46),[ring(x0,y0,w*.55,w*.55,.22,14)],drop=0);p.put((112,74,46),[[(x0,y0,.3)]*2],drop=0)
        if lit:
            r=np.random.RandomState(int(x0*7+y0))
            for _ in range(7): t=r.uniform(.5,.95);x=x0+(x1-x0)*t+r.uniform(-1,1);y=y0+(y1-y0)*t+r.uniform(-1,1);p.tint((255,120,36),.95,[[(x,y,.4),(x+(x1-x0)*.06,y+(y1-y0)*.06,.3)]],blur=.12)
    def leg(p,x0,y0,x1,y1,w=.95): p.put(IRON,[[(x0,y0,w*1.1),(x1,y1,w*.85)]],blot=.45,blotc=(98,54,36),drop=.3)
    def front(p,lit,f):
        for sx in(-1,1): leg(p,CX+sx*21,G-.6,CX+sx*.6,6);p.put(DARKIRON,[[(CX+sx*21-1.6,G-.4,.8),(CX+sx*21+1.6,G-.4,.8)]])
        p.put(IRON,[[(CX,7,.6),(CX,2.4,.35)]]);p.put(BRASS,[[(CX-2,6.2,1),(CX+2,6.2,1)],[(CX-1.7,7.8,.8),(CX+1.7,7.8,.8)]],blot=.4,blotc=(70,50,30))
        for y in(9.6,12.2): p.put(IRON,[ring(CX,y,.9,1.3,.38,12)],drop=.2)
        y=20
        if lit: p.put((255,186,84),polys=[[(CX-3.6,y-3.6),(CX+3.6,y-3.6),(CX+3.6,y+3),(CX+1.6,y+5),(CX-1.6,y+5),(CX-3.6,y+3)]],drop=0,shade=1.2);p.tint((255,250,214),.95,[[(CX,y+1.4,1.7),(CX+.4*math.sin(f*.8),y-1.4,1.)]],blur=.7);p.tint((230,90,24),.7,[[(CX-3.4,y-3,.7),(CX-3.4,y+3,.7)],[(CX+3.4,y-3,.7),(CX+3.4,y+3,.7)]],blur=.6)
        else: p.put((34,26,28),polys=[[(CX-3.6,y-3.6),(CX+3.6,y-3.6),(CX+3.6,y+3),(CX+1.6,y+5),(CX-1.6,y+5),(CX-3.6,y+3)]],drop=0)
        for x in(-4,-1.4,1.4,4): p.put(IRON,[[(CX+x*.45,y-6,.4),(CX+x,y-3.6,.45),(CX+x,y+2.6,.45),(CX+x*.4,y+5.6,.4)]],blot=.4,blotc=(98,54,36),drop=.2)
        p.put(IRON,[ring(CX,y-3.4,4.1,.7,.5,18),ring(CX,y+2.2,4.2,.8,.5,18)],drop=.2);p.put(IRON,[[(CX-1.8,y-6.2,.7),(CX+1.8,y-6.2,.7)],[(CX,y+5.6,.9),(CX,y+7.8,.35)]])
    def ground(lit):
        p=Parts(W,H);p.put((66,62,66),polys=[[(CX+math.cos(a)*18,G-3.4+math.sin(a)*4) for a in np.linspace(0,6.28,30)]],grit=.16,rad=1.4);r=np.random.RandomState(3)
        for _ in range(60): a=r.uniform(0,6.28);q=math.sqrt(r.rand());x,y=CX+math.cos(a)*q*13,G-5+math.sin(a)*q*3;p.put((150,144,140) if r.rand()<.4 else(96,90,90),[[(x,y,r.uniform(.3,.8))]*2],drop=.2)
        leg(p,CX+4,G-6,CX+.8,7,.8)
        for i,(dx,rx,ry) in enumerate([(-14,4.4,3),(-5,4.6,3),(4,5,3),(13,4.6,3)]): stone(p,CX+dx,G-9.6,rx,ry,20+i,.7*lit)
        for x0,y0,x1,y1 in((-16,-8.6,6,-19.6),(16,-8.6,-6,-20.6),(-7.4,-7.6,2.4,-23),(8.4,-7.6,-1.6,-22.4)): log(p,CX+x0,G+y0,CX+x1,G+y1,2.2,lit)
        return p
    def over(lit,f):
        p=Parts(W,H)
        if lit:
            for sx in(-1,1): log(p,CX+sx*16,G-8.6,CX+sx*8.6,G-12.2,2.2,True)
        for i,(dx,dy,rx,ry) in enumerate([(-20,0,3.2,2.4),(-12.6,-1,4.4,3.2),(-2.6,-.2,5.4,3.4),(7.6,-1,4.6,3.2),(15.6,-.2,3.8,3),(21.6,.6,2.4,2)]): stone(p,CX+dx,G-3+dy,rx,ry,40+i,(1. if abs(dx)<13 else .6)*lit)
        p.put((82,96,58),[[(CX-23,G,.7),(CX-17,G+.2,.6)],[(CX+13,G,.6),(CX+19,G+.2,.7)]],rad=.8);front(p,lit,f);return out(p,None)
    fs=[];g=out(ground(0),None);g.alpha_composite(over(0,0));fs.append(g);gl=out(ground(1),None);r=np.random.RandomState(7);SP=[(r.uniform(-9,9),r.uniform(3.4,4.8),r.randint(N),r.uniform(-.7,.7),r.uniform(.35,.8)) for _ in range(16)]
    for f in range(N):
        im=gl
        for x,h,w,sd in((-6.4,15,4.6,2),(6.6,17,4.4,5),(-2.6,25,6.4,1),(3,28,6.2,4),(0,34,7.6,0)): im=flame(im,CX+x,G-7.6,h,w,f,N,sd,.74)
        a=np.array(im).astype('f');yy,xx=np.mgrid[0:H*Z,0:W*Z]/Z
        for i,(x0,v,st,dr,s) in enumerate(SP):
            age=(f-st)%N;y=G-24-age*v;x=CX+x0+dr*age+math.sin(age*1.3+i)*1.2;d=np.hypot(xx-x,(yy-y)*.8);m=d<s*(1.1-age/N*.5);c=((255,240,170),(255,200,90),(250,140,40),(214,72,22))[min(3,age//2)]
            if y>2: a[m]=(*c,255)
        im=Image.fromarray(a.clip(0,255).astype('uint8'));im.alpha_composite(over(1,f));fs.append(im)
    strip(fs,'bonfire')
def soul():      # ソウル（落とし物）：ゆらぐ青緑の火の玉。16×16 が4コマ
    fs=[]
    for f in range(4):
        ph=f/4*2*math.pi;yy,xx=(np.mgrid[0:16*Z,0:16*Z].astype('f')+.5)/Z;u,v=xx-8,yy-9.2;an=np.arctan2(v,u);d=np.hypot(u,v)
        t=np.clip(-v/7,0,1);sw=np.sin(ph+t*4)*t*1.5;w=3.7*np.where(v<0,np.clip(1+v/(7.4+.8*math.sin(ph)),0,1)**.8,np.sqrt(np.clip(1-(v/3.7)**2,0,1)));b=np.clip(1-np.abs(u-sw)/np.maximum(w,.05),0,1)*(w>.25)
        halo=np.clip(1-d/(6.6+.7*math.sin(ph)),0,1)**1.3*.55;k=np.clip(b*1.5-np.clip(d-1.4,0,9)*.05,0,1);st=np.sin(an*3+d*1.4-ph)*.12*b
        P5=np.array([(24,96,92),(58,170,150),(128,232,204),(206,255,238),(250,255,252)],'f');q=np.clip(k*3.6+st*4+.2,0,4);c=np.stack([np.interp(q,range(5),P5[:,i]) for i in range(3)],-1);a=np.maximum(halo,np.clip(b*4,0,1))
        for i in range(3): g=(ph/6.283+i/3)%1;x,y=8+math.sin(i*2.1+g*5)*(3.6-g),10-g*9;m=np.hypot(xx-x,yy-y)<.62*(1-g*.6);c[m]=(214,255,240);a[m]=1-g*.5
        fs.append(Image.fromarray(np.dstack([np.round(c/6)*6,np.round(a*16)/16*255]).clip(0,255).astype('uint8')))
    strip(fs,'soul')
def spikes():     # 森のタイルの絵の中の、とげと木の足場（128×128 → 2倍）
    import hd
    global WOOD,DWOOD
    w0=(WOOD,DWOOD)
    for th in sorted({os.path.basename(f).split('_tiles')[0] for f in __import__('glob').glob(E.R+'/tiles/*_tiles.*')}):      # 海は しめった木、大樹は 明るい木
        k=(.80,.95,1.02) if th in SEA else (1.12,1.1,1.) if th in('canopy','hollow','crown') else (.9,.9,1.) if th in('dungeon','cathedral','tomb','abyss') else (1,1,1)
        WOOD,DWOOD=[tuple(int(a*b) for a,b in zip(c,k)) for c in w0];sheet(th)
    WOOD,DWOOD=w0
def small():     # 小さな物：矢・火の玉・氷のとげ・手の松明・火台 など
    p=Parts(18,5);p.put((150,104,62),[[(3,2.5,.65),(14,2.5,.65)]]);p.put((186,48,40),polys=[[(0,.3),(4,1.6),(4,3.4),(0,4.7),(1.4,2.5)]]);p.put((198,202,214),polys=[[(13.4,.2),(18,2.5),(13.4,4.8),(14.4,2.5)]]);out(p,'arrow')
    def ball(name,cols,n=14):
        K=4*Z;yy,xx=np.mgrid[0:n*K,0:n*K].astype('f')/K;u,v=xx-n/2,yy-n/2;q=np.hypot(u,v)/(n/2);w=q+E.fbm(n*K,n*K,5,2.1)*.05+.05*np.sin(np.arctan2(v,u)*3+q*7);k=np.clip((1-w)*4.4,0,4);c=np.stack([np.interp(k,range(5),[a[i] for a in cols]) for i in range(3)],-1);a=np.clip((1-w)*4.5,0,1)*(q<1)
        f=lambda z:z.reshape(n*Z,4,n*Z,4,-1).mean((1,3));al=f(a[...,None]);store(np.dstack([f(c*a[...,None])/np.maximum(al,.01),np.round(al*8)/8*255]),name)
    ball('fireball',[(120,30,16),(214,76,26),(250,150,44),(255,214,110),(255,250,220)]);ball('orb',[(62,28,120),(124,64,214),(186,120,255),(226,190,255),(255,250,255)])
    p=Parts(18,7);p.put((120,184,230),polys=[[(0,3.5),(4,1.4),(9,.3),(18,3.5),(9,6.7),(4,5.6)]],rad=2);p.put((214,240,252),polys=[[(3,3),(9,1.2),(16,3.4),(9,3.4)]],rad=.6,drop=0);out(p,'ice_shard')
    W,H=22,26;K=4*Z;yy,xx=np.mgrid[0:H*K,0:W*K].astype('f')/K;d=np.hypot((xx-6),(yy-13)*.96);e=np.hypot(xx-1.6,(yy-13)*.86);a=np.clip((12.6-d)*2,0,1)*np.clip((e-11.6)*1.2,0,1)*(xx>5);k=np.clip((12.6-d)/2.4,0,1)[...,None];c=np.array((86,160,214),'f')*(1-k)+np.array((250,255,255),'f')*k;f=lambda z:z.reshape(H*Z,4,W*Z,4,-1).mean((1,3));al=f(a[...,None]);store(np.dstack([f(c*a[...,None])/np.maximum(al,.01),np.round(al*8)/8*255]),'light_blade')
    p=Parts(16,8);p.put(DARKIRON,polys=[[(.6,8),(.6,2.6),(3,.6),(13,.6),(15.4,2.6),(15.4,8)]],blot=.6,blotc=(98,54,36),rad=1.4);p.put((16,12,16),polys=[box(4,-.5,12,2.6)],drop=0);p.put(IRON,[[(3,5.4,.7)]*2,[(13,5.4,.7)]*2,[(8,5.4,.7)]*2]);out(p,'nozzle')
    p=Parts(48,16);R=np.random.RandomState(4);p.put((112,106,114),polys=[box(0,0,48,16)],grit=.13,blot=.4,blotc=(74,72,76),rad=1.6);p.put((146,140,146),polys=[box(0,0,48,2)],grit=.1,rad=.8,drop=0)
    for x0 in(8,24,40):
        x,y=x0,0;pts=[(x,y,.5)]
        while y<16: x+=R.uniform(-3.4,3.4);y+=R.uniform(1.6,3.4);pts.append((x,y,R.uniform(.25,.5)))
        p.put((30,26,34),[pts,[(pts[2][0],pts[2][1],.4),(pts[2][0]+R.uniform(3,6),pts[2][1]+2,.3),(pts[2][0]+R.uniform(6,9),pts[2][1]+1,.15)],[(pts[4][0],pts[4][1],.4),(pts[4][0]-R.uniform(3,6),pts[4][1]+1.6,.2)]],drop=0)
    out(p,'cracked_floor')
    p=Parts(16,20);p.put((196,214,226),polys=[[(6.4,5),(9.6,5),(9.6,8.4),(13,11),(14,14.6),(12.4,18),(9,19.4),(7,19.4),(3.6,18),(2,14.6),(3,11),(6.4,8.4)]],rad=3);p.put((240,140,44),polys=[[(3.2,12.4),(12.8,12.4),(13,14.8),(11.6,17.4),(8.8,18.6),(7.2,18.6),(4.4,17.4),(3,14.8)]],rad=3,drop=0);p.tint((255,226,130),.95,[[(6,15,1.4),(8,16,1.6)]],blur=.8);p.tint((255,255,255),.9,[[(4.4,11.4,.5),(4,14,.5)]],blur=.2)
    p.put(WOOD,polys=[box(6.2,1,9.8,4.6)],rad=.8);p.put(BRASS,[[(5.8,5,.6),(10.2,5,.6)]]);out(p,'flask_item')
    def sparks(im,f,n,cx,by,w,h,sd):
        r=np.random.RandomState(sd);a=np.array(im)
        for s in range(5):
            t=((f+s*n/5)%n)/n;x=int((cx+r.uniform(-w,w)*.7+math.sin(t*6+s)*1.4)*Z);y=int((by-h*(.6+.55*t))*Z)
            if 0<=y<a.shape[0] and 0<=x<a.shape[1]: a[y,x]=(255,int(210-110*t),int(110-70*t),255)
        return Image.fromarray(a)
    p=Parts(16,36);p.put(WOOD,[[(8,35,1.1),(8,18,1.5)]],lines=.3,ang=90);p.put((84,58,42),[[(5,16.4,1.4),(11,15.8,1.4)],[(5.2,18.2,1.3),(10.8,17.6,1.3)]],lines=.3,blot=.4,blotc=(40,28,24));p.put(IRON,[[(5.4,19.8,.8),(10.6,19.8,.8)],[(4.6,14.4,.7),(11.4,14.4,.7)]],blot=.4,blotc=(98,54,36));b=out(p,None)
    strip([sparks(flame(flame(b,8,16.4,15,4.8,f,8,1),8,16.4,9,3,f,8,3,1.25),f,8,8,16,4,15,2) for f in range(8)],'hand_torch')
    def stand(lit):
        p=Parts(32,48);k=dict(blot=.45,blotc=(98,54,36))
        for sd in(-1,1): p.put(IRON,[[(16+sd*2,30,1.1),(16+sd*3,38,1),(16+sd*9.5,46.6,1.2)]],**k)
        p.put(IRON,[[(16,30,1.2),(16,47,1.2)]],**k);p.put(DARKIRON,[[(11,39,.7),(21,39,.7)]],**k);p.put(DARKIRON,polys=[[(4.6,23),(27.4,23),(25,28),(20.6,31.6),(11.4,31.6),(7,28)]],rad=3,grit=.1,**k);p.put(IRON,[[(4,22.8,1),(28,22.8,1)]],**k)
        r=np.random.RandomState(4)
        for _ in range(26): x=16+r.uniform(-10,10);p.put((46,40,44),[[(x,21.4-r.uniform(0,3)*(1-abs(x-16)/12),r.uniform(1,1.8))]*2],rad=.8,drop=.2)
        if lit:
            for x in(8,12,16,20,24): p.tint((255,130,40),.95,[[(x,26.6,.5),(x,28,.4)]],blur=.3)
            p.tint((255,170,70),.7,[[(6,22,.8),(26,22,.8)]],blur=.6)
        return out(p,None)
    a,b=stand(False),stand(True);fs=[a]
    for f in range(8):
        q=b
        for x,h,w,sd in((10.5,15,4,2),(21.5,16,4,5),(16,24,7.4,1),(16,14,4.6,4)): q=flame(q,x,22.6,h,w,f,8,sd,1.25 if sd==4 else 1.)
        fs.append(sparks(q,f,8,16,22,9,22,6))
    strip(fs,'fire_stand')
    fs=[]
    for f in range(3):
        q=Image.new('RGBA',(24*Z,32*Z))
        for i,(x,h,w) in enumerate(((4.5,19,4.4),(19.5,20,4.4),(12,29,6),(12,17,8))): q=flame(q,x,31.6,h*(1+.12*math.sin(f*2.1+i*2)),w,f,3,i*1.7,1.3 if i==3 else 1.1)
        fs.append(q)
    strip(fs,'shockwave')
SEA=('beach','coral','town','temple','seathrone')
def sheet(th):
    import hd
    t=E.R+'/tiles/%s_tiles'%th;im=Image.open(t+'.png').convert('RGBA').resize((256,256),0) if os.path.exists(t+'.png') else hd.load('tiles/%s_tiles'%th).convert('RGBA');s=Parts(16,16)
    s.put((70,58,50),polys=[box(-1,14.6,17,17)],grit=.14,rad=.8)
    for k in range(4): x=k*4;t=3+k%2*1.6;s.put((150,152,166),polys=[[(x+.3,16),(x+1.7,t),(x+2.2,t-.8),(x+2.6,t),(x+3.7,16)]],blot=.6,blotc=(110,40,34),rad=.9);s.put((214,218,230),[[(x+1.7,t+1.4,.2),(x+1.2,12,.25)]],drop=0)
    b=Parts(48,16);b.put(WOOD,polys=[box(-2,0,50,5)],lines=.3,ang=0,blot=.3,blotc=(70,60,44))
    for x in(13,27,38): b.put((40,28,22),[[(x,0,.35),(x+.4,5,.35)]],drop=0)
    for x in(3,11,15.5,25,29.5,36,40.5,46): b.put((44,42,50),[[(x,1.6,.4)]*2],drop=0);b.put((150,152,166),[[(x-.2,1.4,.15)]*2],drop=0)
    b.put(DWOOD,[[(2,14,1.3),(9,6,1.3)],[(46,14,1.3),(39,6,1.3)],[(1.6,5,1.3),(1.6,15,1.2)],[(46.4,5,1.3),(46.4,15,1.2)]],lines=.24);im.paste(out(b,None),(128,0))
    q=Image.new('RGBA',(32,32));q.alpha_composite(out(s,None));im.paste(q,(224,0));hd.save(im,'tiles/%s_tiles'%th)
ALL=['small','bonfire','soul','spikes','signs','gates','keydoor','foundry','snow','waterworks','belfry','siege','bridge','road','perch_tree','boughs','climb_trees','root_steps','smithy','nature','graves','ice','forge','bell','stained','church','cage','cellbars','cave','waterfall','torch','candle','chain','banner','statue','throne','skulls','portcullis','gate','platforms','chandelier','cleat','gear','trapdoor','merlon','barrel','crate','bookshelf','armor','rubble','column','windows']
if __name__=='__main__':
    for n in sys.argv[1:] or ALL: hi(HD is None or n in HD);globals()[n]()
