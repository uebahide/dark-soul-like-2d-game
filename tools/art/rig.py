import math,random
from PIL import Image,ImageDraw,ImageChops
import numpy as np
SS=4
OUT=(14,11,20)
def V(a,l): r=math.radians(a); return (math.sin(r)*l,math.cos(r)*l)
def add(p,q): return (p[0]+q[0],p[1]+q[1])
def lerp(a,b,t): return a+(b-a)*t
class Canvas:
    def __init__(s,w,h):
        s.w,s.h=w,h; s.a=np.zeros((h,w,4),np.uint8); s.top=[]
    def part(s,shapes,ramp,shade=True,cut=0.45):
        m=Image.new('L',(s.w*SS,s.h*SS),0); d=ImageDraw.Draw(m)
        for sh in shapes:
            k=sh[0]
            if k=='limb':
                _,p,q,w0,w1=sh
                p=(p[0]*SS,p[1]*SS);q=(q[0]*SS,q[1]*SS);w0*=SS/2;w1*=SS/2
                dx,dy=q[0]-p[0],q[1]-p[1];L=math.hypot(dx,dy) or 1;nx,ny=-dy/L,dx/L
                d.polygon([(p[0]+nx*w0,p[1]+ny*w0),(q[0]+nx*w1,q[1]+ny*w1),(q[0]-nx*w1,q[1]-ny*w1),(p[0]-nx*w0,p[1]-ny*w0)],fill=255)
                d.ellipse([p[0]-w0,p[1]-w0,p[0]+w0,p[1]+w0],fill=255);d.ellipse([q[0]-w1,q[1]-w1,q[0]+w1,q[1]+w1],fill=255)
            elif k=='poly': d.polygon([(x*SS,y*SS) for x,y in sh[1]],fill=255)
            elif k=='ell':
                _,c,rx,ry=sh; d.ellipse([(c[0]-rx)*SS,(c[1]-ry)*SS,(c[0]+rx)*SS,(c[1]+ry)*SS],fill=255)
        M=np.asarray(m.resize((s.w,s.h),Image.BOX))>cut*255
        if not M.any(): return
        dk,md,lt=ramp
        s.a[M]=(*md,255)
        if shade:
            P=np.pad(M,2)
            up=P[1:-3,2:-2]; lf=P[2:-2,1:-3]; dn=P[3:-1,2:-2]; rt=P[2:-2,3:-1]
            lo=M&(~dn|~lf); hi=M&(~up|~rt)   # 前（右上）から光
            s.a[lo]=(*dk,255); s.a[hi&~(~dn&~up)]=(*lt,255)
    def px(s,x,y,c):
        x,y=int(round(x)),int(round(y))
        if 0<=x<s.w and 0<=y<s.h: s.a[y,x]=(*c,255)
    # 細かい描きこみ（主人公の hero_rig.py の HDCanvas だけが描く。ふつうの絵では何もしない）
    def etch(s,*a,**k): pass
    def line(s,*a,**k): pass
    def ring(s,*a,**k): pass
    def stud(s,*a,**k): pass
    def outline(s,c=OUT):
        M=s.a[...,3]>0;P=np.pad(M,1)
        o=(P[:-2,1:-1]|P[2:,1:-1]|P[1:-1,:-2]|P[1:-1,2:])&~M
        s.a[o]=(*c,255)
    def slash(s,c,a0,a1,r0,r1,col):
        n=14; big=Image.new('L',(s.w*SS,s.h*SS),0);d=ImageDraw.Draw(big);core=Image.new('L',big.size,0);d2=ImageDraw.Draw(core)
        o=[];i=[];k=[]
        for j in range(n+1):
            t=j/n;a=lerp(a0,a1,t);R=r1;inn=lerp(r1-1,r0,t)
            o.append(tuple(v*SS for v in add(c,V(a,R))));i.append(tuple(v*SS for v in add(c,V(a,inn))));k.append(tuple(v*SS for v in add(c,V(a,lerp(r1-.5,r1-(r1-r0)*.35,t)))))
        d.polygon(o+i[::-1],fill=255);d2.polygon(o+k[::-1],fill=255)
        A=np.asarray(big.resize((s.w,s.h),Image.BOX))>110;B=np.asarray(core.resize((s.w,s.h),Image.BOX))>110
        e=s.a[...,3]==0
        s.a[A&e]=(*col[0],150); s.a[B]=(*col[1],235)
    def img(s): return Image.fromarray(s.a,'RGBA')

BASE=dict(lean=4,head=0,armF=20,elF=35,armB=10,elB=60,legF=12,knF=-10,legB=-14,knB=-12,wep=65,cape=10,dy=0,dx=0,slash=None,rot=0,shield=0,glow=0,air=0,trail=0)
def P(**k): d=dict(BASE);d.update(k);return d
def mix(a,b,t):
    r={}
    for k in a: r[k]=lerp(a[k],b[k],t) if isinstance(a[k],(int,float)) and isinstance(b[k],(int,float)) else a[k]
    return r

def draw(ch,p,W,H,ground):
    if ch.get('real'):                      # リアルな描き方（主人公）。中身は hero_rig.py
        from hero_rig import draw_real; return draw_real(ch,p,W,H,ground)
    s=ch['s'];c=Canvas(W,H);R=ch['ramps'];lg=ch.get('leg',7)*s;to=ch.get('torso',11)*s;ar=ch.get('arm',6)*s;b=ch.get('bulk',1)*s
    def leg(a,k): kn=V(a,lg);ft=add(kn,V(a+k,lg));return kn,ft
    kF,fF=leg(p['legF'],p['knF']);kB,fB=leg(p['legB'],p['knB'])
    low=max(fF[1],fB[1])
    hip=(W/2+p['dx']*s,ground-1.2*s-low+p['dy']*s)
    up=lambda l:(math.sin(math.radians(p['lean']))*l,-math.cos(math.radians(p['lean']))*l)
    neck=add(hip,up(to));sh=add(hip,up(to*.88));hd=add(neck,add(up(3.6*s),(p['head']*s,0)))
    elF=add(sh,V(p['armF'],ar));haF=add(elF,V(p['armF']+p['elF'],ar))
    elB=add(sh,V(p['armB'],ar));haB=add(elB,V(p['armB']+p['elB'],ar))
    # マント
    if 'cape' in R:
        n=5;pts=[add(sh,(1.5*s,-1*s))];L=ch.get('capeL',17)*s;cw=ch.get('capeW',6)*s
        back=[];q=add(sh,(-2*s,-1*s));front=[]
        for i in range(n+1):
            t=i/n;ang=-p['cape']*(0.5+t)-p['lean']*.3
            q2=add(add(sh,(-2*s,0)),V(ang,L*t));wd=lerp(2.5*s,cw,t)
            back.append((q2[0]-wd*.55,q2[1]));front.append((q2[0]+wd*.55,q2[1]+(1.5*s if i==n else 0)))
        tail=[]
        for i in range(1,5): # ぼろぼろの裾
            t=i/5;x=lerp(front[-1][0],back[-1][0],t);y=lerp(front[-1][1],back[-1][1],t)+(2.2*s if i%2 else -1.2*s);tail.append((x,min(y,ground)))
        c.part([('poly',front+tail+back[::-1])],R['cape'])
    armor=R['armor'];cloth=R['cloth']
    def dleg(kn,ft,r):
        K=add(hip,kn);F=add(hip,ft)
        c.part([('limb',hip,K,4.6*b,3.8*b)],R['cloth'] if ch.get('clothleg',1) else r)
        c.part([('limb',K,F,3.8*b,3*b)],r)
        c.part([('poly',[add(F,(-1.6*s,-1.4*s)),add(F,(1.4*s,-1.6*s)),add(F,(3.4*s,.2*s)),add(F,(3.4*s,1.4*s)),add(F,(-1.8*s,1.4*s))])],r)
    dark=lambda r:tuple(tuple(int(v*.68) for v in x) for x in r)
    def shield(at,front):
        if not ch.get('shield'): return
        k=ch['shield'];x,y=at
        w=(2.2 if not front else 3)*s*k;h=6*s*k
        c.part([('poly',[(x-w*.6,y-h),(x+w,y-h*.9),(x+w*1.35,y),(x+w*.7,y+h*.75),(x-w*.2,y+h*1.05),(x-w*.9,y+h*.3),(x-w,y-h*.5)])],R['shield'])
        c.part([('limb',(x+w*.15,y-h*.6),(x+w*.1,y+h*.5),1*s,1*s)],R['trim'],False);c.part([('limb',(x-w*.5,y-h*.15),(x+w*.8,y-h*.15),1*s,1*s)],R['trim'],False)
    # 奥の腕
    c.part([('limb',sh,elB,3.4*b,3*b),('limb',elB,haB,3*b,2.6*b)],dark(armor))
    if p['shield']<.5: shield(haB,False)
    if ch.get('bow'):
        B=haB;a=p['wep'];tipa=add(B,V(a+90+0,8*s));tipb=add(B,V(a-90,8*s));mid=add(B,V(a,3*s))
        c.part([('limb',tipa,mid,1.2*s,1.6*s),('limb',mid,tipb,1.6*s,1.2*s)],R['wood'])
        str_=haF if p.get('glow') else B
        c.part([('limb',tipa,str_,.7,.7),('limb',str_,tipb,.7,.7)],((150,145,140),)*3,False,.3)
        if p.get('glow'): c.part([('limb',haF,add(B,V(a,5*s)),.9,.9)],((215,205,180),)*3,False,.3)
    dleg(kB,fB,dark(R['boot']));dleg(kF,fF,R['boot'])
    # 腰布
    if ch.get('skirt',1):
        k=ch.get('skirt',1);c.part([('poly',[add(hip,(-2.8*b,-2*s)),add(hip,(2.8*b,-2*s)),add(hip,(3.6*b,3.5*s*k)),add(hip,(1.2*b,5*s*k)),add(hip,(-.6*b,3.6*s*k)),add(hip,(-3.6*b,4.6*s*k))])],cloth)
    # 胴
    ch1=add(hip,up(to*.62))
    c.part([('limb',add(hip,up(1.5*s)),ch1,5*b,6.8*b),('limb',ch1,add(hip,up(to*.85)),6.8*b,5.4*b)],armor)
    c.part([('limb',add(hip,add(up(1.4*s),(-2.3*b,0))),add(hip,add(up(1.4*s),(2.3*b,0))),1.3*s,1.3*s)],R['trim'],False)
    # 頭
    ch['head'](c,hd,s,p,R)
    # 武器と手前の腕
    def weapon():
        w=ch.get('weapon');a=p['wep'];
        if not w: return
        L=w['len']*s;d=V(a,1);tip=add(haF,V(a,L));wd=w['w']*s
        if w['kind']=='sword':
            c.part([('limb',add(haF,V(a,-2.4*s)),haF,1.3*s,1.3*s)],R['wood'],False)
            sd=(math.cos(math.radians(a)),-math.sin(math.radians(a)))
            g=add(haF,V(a,1.6*s));e=add(haF,V(a,L*.82))
            h=wd/2
            blade=[add(g,(sd[0]*h,sd[1]*h)),add(e,(sd[0]*h*.8,sd[1]*h*.8)),tip,add(e,(-sd[0]*h*.8,-sd[1]*h*.8)),add(g,(-sd[0]*h,-sd[1]*h))]
            c.part([('poly',blade)],R['blade'],True,.36)
            gg=w.get('guard',2.6)*s
            c.part([('limb',add(g,(sd[0]*gg,sd[1]*gg)),add(g,(-sd[0]*gg,-sd[1]*gg)),1.3*s,1.3*s)],R['trim'],False)
            if ch.get('fuller'): c.part([('limb',add(haF,V(a,4*s)),add(haF,V(a,L*.7)),.5*s,.4*s)],(ch.get('fullercol',(255,120,40)),)*3,False,.4)
        elif w['kind']=='spear':
            c.part([('limb',add(haF,V(a,-L*.4)),add(haF,V(a,L*.8)),1.1*s,1.1*s)],R['wood'],False)
            sd=(math.cos(math.radians(a)),-math.sin(math.radians(a)));e=add(haF,V(a,L*.78));h=wd/2
            c.part([('poly',[add(e,(sd[0]*h,sd[1]*h)),tip,add(e,(-sd[0]*h,-sd[1]*h)),add(haF,V(a,L*.7))])],R['blade'],True,.36)
        elif w['kind']=='hammer':
            c.part([('limb',add(haF,V(a,-3*s)),add(haF,V(a,L*.9)),1.3*s,1.3*s)],R['wood'],False)
            sd=(math.cos(math.radians(a)),-math.sin(math.radians(a)));e0=add(haF,V(a,L*.72));e1=tip;h=wd
            c.part([('poly',[add(e0,(sd[0]*h,sd[1]*h)),add(e1,(sd[0]*h,sd[1]*h)),add(e1,(-sd[0]*h,-sd[1]*h)),add(e0,(-sd[0]*h,-sd[1]*h))])],R['blade'],True,.36)
            if ch.get('fuller'): c.part([('limb',add(e0,V(a,L*.06)),add(e1,V(a,-L*.06)),h*.5,h*.5)],(ch.get('fullercol',(255,120,40)),)*3,False,.4)
        elif w['kind']=='custom': w['fn'](c,haF,a,s,R)   # 1本ずつ描く武器（hero_weapons.py）
        elif w['kind']=='staff':
            c.part([('limb',add(haF,V(a,-L*.45)),add(haF,V(a,L*.85)),1.1*s,1.1*s)],R['wood'],False)
            c.part([('ell',tip,wd,wd)],R['blade']);c.px(tip[0],tip[1],(255,255,255))
    if ch.get('behindweapon') or True: weapon()
    c.part([('limb',sh,elF,3.8*b,3.2*b)],armor)
    c.part([('limb',elF,haF,3.2*b,2.8*b)],armor);c.part([('ell',haF,1.5*b,1.5*b)],R['boot'])
    pr=ch.get('pauldron',2.8)
    c.part([('ell',add(sh,(-.3*s,-.4*s)),pr*b,pr*.85*b)],R.get('pauld',armor))
    if p['shield']>=.5: shield(add(haB,(1.5*s,0)),True)
    if p.get('flask'):
        f=add(haF,(1*s,-2*s));c.part([('ell',f,2,2.4)],((150,70,20),(235,140,40),(255,215,120)))
    img=c
    if p['rot']:
        im=c.img().rotate(-p['rot'],Image.NEAREST,center=(W/2,ground-9*s));c.a=np.array(im)
    c.outline()
    if p['slash'] and ch.get('weapon'):
        L=ch['weapon']['len']*s;a0,a1=p['slash'];cen=add(sh,V(p['wep'],2*s))
        c.slash(cen,a0,a1,(L+ar)*.55,L+ar*1.5,ch['slashcol'])
    if p['trail']:
        y=int(haF[1]);x=int(haF[0]+ch['weapon']['len']*s)
        for k in range(int(p['trail']*s)):
            for dy,al in((-2,70),(-1,140),(0,200),(1,120)):
                yy,xx=y+dy,x-k
                if 0<=xx<W and 0<=yy<H and c.a[yy,xx,3]==0:c.a[yy,xx]=(*ch['slashcol'][1 if dy==0 else 0],al)
    if p.get('squash'): # 倒れた体を地面へ
        pass
    return c.img()

def cyc(keys,n):
    out=[]
    for i in range(n):
        t=i/n*len(keys);k=int(t);out.append(mix(keys[k],keys[(k+1)%len(keys)],t-k))
    return out
def seq(keys,n):
    # ループしない動き：かぎのポーズの間を うめて n コマにする（最初と最後は そのまま）
    out=[]
    for i in range(n):
        t=i/max(n-1,1)*(len(keys)-1);k=min(int(t),len(keys)-2);out.append(mix(keys[k],keys[k+1],t-k))
    return out
def sheet(ch,anims,W,H,ground,path,cols=8):
    fr=[];idx={}
    for n,(fps,loop,ps) in anims.items():
        idx[n]=dict(start=len(fr),n=len(ps),fps=fps,loop=loop);fr+=[draw(ch,p,W,H,ground) for p in ps]
    cw,chh=fr[0].size          # 主人公は 2倍の細かさで出てくる（hero_rig.py の D）。w・h は ゲームでの大きさのまま
    rows=(len(fr)+cols-1)//cols;im=Image.new('RGBA',(cw*cols,chh*rows))
    for i,f in enumerate(fr): im.paste(f,(i%cols*cw,i//cols*chh))
    im.save(path);return dict(w=W,h=H,cols=cols,anims=idx)
