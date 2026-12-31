"""リアルな骸骨の体。墓場の骸骨（skeleton.py）と 血ぬれの怨骨（fiend.py）が使う。
かっこうの数字（Q(...)）の意味は skeleton.py の上の説明を見る。ちがいは STYLE（下の DIGGER と FIEND）で決める。"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
from realistic import *
from rig import Canvas
lerp=lambda a,b,t:a+(b-a)*t
BLK=(10,6,10)
DIGGER=dict(W=200,H=110,G=100,leg=9.6,torso=16,arm=(11,12),bone=(222,208,178),stain=(120,86,56),dark=.46,blot=.3,rag=(104,78,66),wood=(104,74,50),iron=(140,112,94),
  eye=((60,150,200),(130,235,255),(225,255,255)),link=(110,220,255),slash=((90,170,200),(225,250,255)),skull=1.0,hair=None,claw=0,tone=(1.01,1.0,.95),lift=.62)
FIEND=dict(W=200,H=128,G=118,leg=11.5,torso=19,arm=(13,14),bone=(216,198,182),stain=(128,40,36),dark=.6,blot=.32,rag=(112,96,108),wood=(80,54,42),iron=(158,130,122),
  eye=((150,20,24),(255,60,40),(255,190,120)),link=(200,24,30),slash=((120,34,40),(240,214,200)),skull=1.28,hair=(54,44,60),claw=1,tone=(1.01,.99,1.0),lift=.62)
# 第2ワールド：珊瑚食いの怨骨（骨に さんごと ふじつぼ、三つまたの もり）／第3ワールド：根まといの鬼骨（根と角、むねに緑の火、骨のかま）
CORAL=dict(FIEND,H=140,G=130,leg=12.2,torso=20,bone=(172,198,190),stain=(46,92,96),rag=(52,92,96),wood=(96,74,60),iron=(150,170,166),eye=((20,120,170),(90,225,255),(230,255,255)),link=(80,210,220),slash=((40,130,150),(210,250,255)),skull=1.32,hair=(58,104,72),tone=(.97,1.0,1.02),kind='coral')
ROOT=dict(FIEND,H=158,G=148,leg=13.4,torso=22,arm=(14,15),bone=(196,176,132),stain=(74,52,34),dark=.55,rag=(66,58,50),wood=(74,54,40),iron=(206,190,150),eye=((60,130,20),(150,255,70),(240,255,190)),link=(130,230,80),slash=((60,110,40),(226,250,190)),skull=1.42,hair=(60,66,42),tone=(1.0,1.0,.95),kind='root')
def P(q,r): return (q[0],q[1],r)
def mid(a,b,t=.5): return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
class Body:
    def __init__(s,st,W=None,H=None): s.st=st;s.W,s.H,s.G=W or st['W'],H or st['H'],st['G'];s.A=Parts(s.W,s.H);s.eyes=[];s.dots=[]
    def b(s,tubes=(),polys=(),far=False,sh=1.,**k):
        st=s.st;o=dict(rad=1.5,blot=st['blot'],blotc=st['stain'],grit=.07);o.update(k);s.A.put(st['bone'],tubes,polys,shade=sh*(st['dark'] if far else 1),**o)
    def long(s,a,b,w=1.1,far=False,knob=1.65):       # 長い骨：両はしが太い
        L=max(.1,math.dist(a,b));u=((b[0]-a[0])/L,(b[1]-a[1])/L);n=(-u[1],u[0]);k=min(.18,2/L)
        s.b([[P(a,w*knob),P(mid(a,b,k),w*1.05),P(mid(a,b,.5),w*.68),P(mid(a,b,1-k),w*1.0),P(b,w*knob*.95)]],far=far)
        s.b([[P(add(b,(n[0]*w*.7,n[1]*w*.7)),w*.75)]*2,[P(add(b,(-n[0]*w*.7,-n[1]*w*.7)),w*.75)]*2],far=far,drop=0)
    def pair(s,a,b,w=.8,far=False):                 # 2本ならんだ骨（うで・すね）
        L=max(.1,math.dist(a,b));n=(-(b[1]-a[1])/L,(b[0]-a[0])/L);f=lambda q,k:add(q,(n[0]*k,n[1]*k))
        s.b([[P(f(a,.6),w),P(f(mid(a,b),1.25),w*.62),P(f(b,.7),w*.85)]],far=True)
        s.b([[P(f(a,-.4),w*1.35),P(f(mid(a,b),-.7),w*.85),P(f(b,-.3),w*1.2)]],far=far)
    def hand(s,h,a,far=False,grip=False):
        s.b([[P(h,1.5),P(add(h,V(a,1.6)),1.45)]],far=far)
        if grip: s.b([[P(add(h,V(a+k,1.4)),.55),P(add(h,V(a+k+70,2.3)),.5)] for k in(-50,0,50)],far=far);return
        c=s.st['claw']
        for k in((-46,-8,30) if c else (-40,-14,12,38)):
            m=add(h,V(a+k,3.4 if c else 2.8));e=add(m,V(a+k*.5+22,3.0 if c else 2.2));s.b([[P(h,.7),P(m,.6),P(e,.42)]],far=far,drop=.2)
            if c: s.A.put((206,176,150),[[P(e,.75),P(add(e,V(a+k*.3+40,4.4)),.3)]],shade=.95 if far else 1.1,drop=0)
    def foot(s,f,far=False):
        s.b([[P(add(f,(-1.6,.2)),1.2),P(add(f,(.6,-.5)),1.25),P(add(f,(3.0,.2)),.85)]],far=far)
        s.b([[P(add(f,(2.4,.1)),.55),P(add(f,(5.2,.7+k*.2)),.4)] for k in(-1,1)],far=far,drop=0)
    def shovel(s,h,a):
        t=add(h,V(a,17));st=s.st;d=V(a,1);n=V(a+90,1);R=lambda u,v:(t[0]+d[0]*u+n[0]*v,t[1]+d[1]*u+n[1]*v)
        if st.get('kind')=='coral':      # 三つまたの もり
            s.A.put(st['wood'],[[P(add(h,V(a,-14)),.95),P(h,1.0),P(t,1.1)]],lines=.16,ang=90-a,grit=.1)
            for v,l in((-4.6,11),(4.6,11),(0,15)): s.A.put(st['iron'],[[P(R(0,0),1),P(R(2.4,v),1.05),P(R(l-3,v),.85),P(R(l,v),.25)],[P(R(l-3,v),.8),P(R(l-5.4,v+(1.8 if v>=0 else -1.8)),.25)]],blot=.6,blotc=(60,110,100),rad=1)
            for u,v in((-3,1.2),(-9,-1.2),(1.6,-2.6)): s.A.put((222,104,84),[[P(R(u,v),1.3),P(R(u+1,v*2.2),.6)]],rad=1,blot=.4,blotc=(140,40,50))
            return
        if st.get('kind')=='root':       # 骨と根の かま
            s.A.put(st['wood'],[[P(add(h,V(a,-16)),.9),P(mid(add(h,V(a,-16)),h),1.4),P(h,1.1),P(mid(h,t),1.5),P(t,1.3)]],lines=.3,ang=90-a,grit=.12)
            s.A.put(st['iron'],polys=[[R(-2,-1.6),R(3.4,-2),R(7,2.6),R(8,9),R(5,17),R(1,22),R(3.4,14),R(3,8),R(1,3.4),R(-2,2)]],rad=2.2,blot=.6,blotc=(110,84,50),grit=.12)
            for v in(6,10.5,15): s.A.put(st['iron'],[[P(R(7.4-abs(v-8)*.12,v),.9),P(R(11-abs(v-8)*.2,v+1.8),.2)]],rad=.8,shade=1.1)
            s.A.tint((90,190,50),.7,[[P(R(4,6),.6),P(R(4.6,11),.6),P(R(3.4,16),.4)]],blur=.4)
            return
        s.A.put(st['wood'],[[P(add(h,V(a,-10)),.95),P(h,1.0),P(t,1.0)]],lines=.16,ang=90-a,grit=.1)
        s.A.put(st['wood'],[[P(add(h,V(a,-10)),1.0),P(add(add(h,V(a,-10)),(n[0]*2,n[1]*2)),.9)],[P(add(h,V(a,-10)),1.0),P(add(add(h,V(a,-10)),(-n[0]*2,-n[1]*2)),.9)]],shade=.85)
        blade=[R(-1,-4.2),R(2,-4.6),R(7,-4.1),R(12.4,-.4),R(9.6,1.6),R(8.6,3.2),R(5,4.4),R(-1,4.1)] if st['claw'] else [R(-1,-4),R(6,-4.4),R(9.6,-2.8),R(11.6,0),R(9.6,2.8),R(6,4.4),R(-1,4)]
        s.A.put(st['iron'],polys=[blade],rad=2.6,blot=.75,blotc=(116,58,34),grit=.13)
        s.A.tint((40,26,24),.7,[[P(R(-1,0),.6),P(R(5,0),.35)]]);s.A.put(st['iron'],[[P(R(-3,0),1.25),P(R(1.6,0),.9)]],blot=.6,blotc=(110,60,40),shade=.8)
        s.A.tint((236,222,206),.75,[[P(R(9.4,-2.6),.35),P(R(12,-.2),.35),P(R(9.6,2.4),.3)]],blur=.15)
        if st['claw']: s.A.tint((140,16,22),.7,[[P(R(11,-.6),.9),P(R(8,-1.6),.7)],[P(R(7,1.6),.5),P(R(3,1.0),.25)]],blur=.3)
    def skull(s,x,y,r=0,jaw=0,glow=1,hair=1):
        st=s.st;k=st['skull'];a=math.radians(r);fi=st['claw'];R=lambda dx,dy:(x+(dx*math.cos(a)-dy*math.sin(a))*k,y+(dx*math.sin(a)+dy*math.cos(a))*k);T=lambda dx,dy,w:P(R(dx,dy),w*k)
        j=math.radians(jaw*(8 if fi else 7)+(17 if fi else 2));J=lambda dx,dy:R(-.4+dx*math.cos(j)-dy*math.sin(j),2+dx*math.sin(j)+dy*math.cos(j));K=lambda dx,dy,w:P(J(dx,dy),w*k)
        def lock(l):
            for i,(dx,dy,q) in enumerate(l):
                b=R(dx,dy);s.A.put(st['hair'],[[P(b,.8),P((b[0]-2.4,b[1]+q*.35),.95),P((b[0]-3.4+i%2,b[1]+q*.7),.6),P((b[0]-3.4-i%3,b[1]+q),.2)]],lines=.3,ang=80,rad=1,drop=.3,shade=.8+(i%2)*.5)
        if st['hair'] and hair: lock(((-4.8,-2.6,15),(-3.8,-.6,20)))
        # 口のおくの闇 → 下あご → 頭
        if jaw>0 or fi: s.A.put(BLK,polys=[[R(.4,2),R(6.2,3.4),J(6.4,2.6),J(1,3)]],drop=0)
        s.b([[K(0,-.4,1.0),K(.5,2.6,1.15),K(3.4,3.5,.95),K(6.6,2.9,.95)]],sh=.84)
        for i in range(5): s.b([[K(2.6+i*1.0,2.6,.36),K(2.7+i*1.0,1.5-fi*(.3+(i in(2,4))*.9),.22 if fi else .32)]],sh=1.2,blot=.15,drop=.15)
        s.b([[T(-2.7,-2.4,3.0),T(-.6,-3.2,3.5),T(2.2,-2.9,3.0)]],[[R(.6,-3.6),R(4.9,-3.4),R(5.7,-1.4),R(5.4,.2),R(6.6,1.8),R(6.9,3.4),R(6.2,4.0),R(2.2,3.9),R(.6,2.2),R(-1.6,1.8)]],rad=3.4)
        A=s.A
        A.tint((40,24,22),.85,[[T(-1.0,.5,.9),T(.9,1.0,.7)]],blur=.35)                     # こめかみのくぼみ
        s.b([[T(-1.2,1.2,.5),T(1.6,1.4,.6),T(4.4,1.5,.65)]],sh=1.12,drop=.55)          # ほお骨
        A.tint(BLK,1,[[T(3.2,-.6,1.75),T(4.1,-.2,1.6)]] if not fi else [[T(2.8,-1.2,1.35),T(3.7,-.2,1.85),T(4.1,1.1,.95)]],blur=.08)
        s.b([[T(1.8,-2.5,.6),T(4,-2.5,.75),T(5.4,-1.9,.5)]],sh=1.08,drop=.6)           # まゆの骨
        A.tint(BLK,.95,polys=[[R(5.6,.1),R(7.0,2.2),R(5.0,2.2)]],blur=.06)              # 鼻のあな
        A.tint((60,36,30),.8,[[T(2.4,3.0,.3),T(6.4,3.1,.3)]],blur=.15)
        for i in range(5):
            f=fi and i in(1,3);s.b([[T(2.4+i*.98,3.7,.42),T(2.45+i*.98,4.7+(1.9 if f else .5 if fi else 0),.2 if fi else .36)]],sh=1.25,blot=.12,drop=.2)
        A.tint((44,26,24),.85,[[T(-3,-5.6,.22),T(-1.9,-4,.22),T(-2.4,-2.6,.18),T(-1.2,-1.4,.14)],[T(-1.9,-4,.18),T(-.6,-3.6,.12)]],blur=.08)   # ひび
        A.tint(st['stain'],.5,[[T(-3.6,.4,1.4),T(-1.6,1.2,.9)]],blur=.7)
        if fi:
            A.tint(BLK,.95,polys=[[R(-4.8,-5),R(-2.8,-6),R(-3,-3.4),R(-4.2,-3.2)]],blur=.1)
            A.tint((150,14,20),.75,[[T(3.4,1.6,.3),T(3.2,3.6,.25)]],blur=.12)
        if st['hair'] and hair: lock(((-3.6,-4.8,13),))
        if st.get('kind')=='coral':
            for (dx,dy),br in(((-2.4,-5.6),((-3.4,-9.4),(-6,-12),(-1.6,-13))),((.8,-6.2),((1.6,-9.6),(-.2,-13.4),(4,-12.4))),((-4.6,-3.6),((-8,-5.4),(-11.4,-4.6),(-9.6,-8.8)))):
                m=br[0];A.put((226,92,76),[[T(dx,dy,1.3),T(*m,1.05),T(*br[1],.5)],[T(*m,.9),T(*br[2],.45)]],rad=1.1,blot=.45,blotc=(140,34,52),grit=.2)
            for dx,dy,w in((-3.8,-1,1.2),(-1.8,-.6,.9),(-4.4,1.6,.9)): A.put((206,204,188),[[T(dx,dy,w)]*2],rad=1);A.tint((30,40,46),.9,[[T(dx,dy,w*.4)]*2],blur=.1)
        if st.get('kind')=='root':
            for sx,sh in((1,.7),(-1,1.05)):
                m=(-2.4-sx*1.6,-10);e=(-3-sx*4.4,-16.4)
                A.put((120,92,62),[[T(-.8-sx,-5.4,1.35),T(*m,1.1),T(*e,.35)],[T(*m,.9),T(m[0]+4.6,m[1]-3.4,.3)],[T((m[0]+e[0])/2,(m[1]+e[1])/2,.8),T(e[0]-3.6,e[1]+3,.3)]],rad=1.1,shade=sh,lines=.25,ang=80,blot=.4,blotc=(60,40,28))
            A.tint((120,235,60),.7,[[T(-2,-4.4,.35),T(-.6,-2.6,.3),T(.6,-3.4,.25)]],blur=.25)
        # 歯：縮めたあとに、1ドットずつはっきり描く
        n=6 if fi else 5;w=5.0/(n-1)
        for i in range(n):
            x_=1.9+i*w;s.dots.append((R(x_,4.4),BLK if i%2 else (238,222,188)))
            if fi: s.dots.append((R(x_,5.3),(222,200,164) if i%2==0 else BLK));s.dots.append((J(x_,2.0),BLK if i%2==0 else (214,192,158)))
        if glow: s.eyes.append(R(3.9,-.4 if not fi else .1))
    def rag(s,o,xs,sw=0,w=2.2):
        for i,(dx,l) in enumerate(xs):
            b=add(o,(dx,-1.6));s.A.put(s.st['rag'],polys=[[add(b,(-w,0)),add(b,(w,0)),add(b,(w*.8+sw*.5,l*.45)),add(b,(w*.55+sw,l*.8)),add(b,(.3+sw,l*.72)),add(b,(-.4+sw*1.2,l+1.4)),add(b,(-w*.6+sw,l*.7)),add(b,(-w+sw*.5,l*.4))]],lines=.2,ang=88,rad=1.6,shade=.78+(i%2)*.3,blot=.35,blotc=(44,30,30))
        for i,(dx,l) in enumerate(xs): s.A.tint((24,16,20),.55,[[P(add(o,(dx-.8,0)),.3),P(add(o,(dx-.6+sw,l*.7)),.3)]],blur=.2)
    def done(s,bury=0,slash=None):
        s.A.rgb=np.nan_to_num(s.A.rgb)
        if bury: s.A.a[int((s.G+1)*S):]=0
        im=s.A.finish(s.st['tone'],s.st['lift'])
        if bury: im[(s.G+1)*HD:]=0
        for q,c in s.dots:
            if (q[1]<s.G or not bury) and 0<=int(q[0])<s.W and 0<=int(q[1])<s.H and im[int(q[1])*HD,int(q[0])*HD,3]: px(im,q,c)
        e0,e1,e2=s.st['eye']
        for e in s.eyes:
            if e[1]<s.G or not bury:
                px(im,add(e,(-1,0)),tuple(v//2 for v in e0));px(im,e,e1)
                if s.st['claw']: px(im,add(e,(1,0)),e2);px(im,add(e,(0,1)),e0)
        o=Image.fromarray(im,'RGBA')
        if slash: o_,a0,a1,r0,r1=slash;c=Canvas(s.W*HD,s.H*HD);c.slash((o_[0]*HD,o_[1]*HD),a0,a1,r0*HD,r1*HD,s.st['slash']);o.alpha_composite(c.img())
        return o
def fig(st,p):
    B=Body(st);A=B.A;g=B.G;fi=st['claw'];le=p['lean'];L=st['leg'];TL=st['torso'];a1,a2=st['arm']
    def leg(a,k): kn=V(a,L);return kn,add(kn,V(a+k,L))
    kF,fF=leg(p['lF'],p['kF']);kB,fB=leg(p['lB'],p['kB'])
    hip=(p['x'],g-2-max(fF[1],fB[1])-p['lift']+p['bury'])
    c,z=math.cos(math.radians(le)),math.sin(math.radians(le))
    T=lambda u,n:(hip[0]+z*u+c*n,hip[1]-c*u+z*n)     # u＝背骨にそって上、n＝前
    k=TL/16;sh=T(TL*.93,.4);nk=add(T(TL*1.12,.2),(2 if fi else .6,1 if fi else 0))
    # 奥の腕と足
    eB=add(sh,V(p['aB'],a1));hB=add(eB,V(p['aB']+p['eB'],a2));B.long(sh,eB,1.05,True);B.pair(eB,hB,.75,True);B.hand(hB,p['aB']+p['eB'],True)
    for kn,ft,far in((kB,fB,True),(kF,fF,False)):
        K_,F=add(hip,kn),add(hip,ft);B.long(add(hip,(0,.6)),K_,1.3,far);B.pair(K_,F,.95,far);B.b([[P(add(K_,(.7,0)),1.35)]*2],far=far,drop=.2);B.foot(F,far)
    # 奥のあばら
    nr=5 if fi else 4;wd=((5.2,7.4,8.6,8.0,5.8) if fi else (5.0,6.6,6.8,5.2));top=T(TL*.98,1.5)
    ribs=[(TL*.36+i*(TL*.6/(nr-1)),wd[i]) for i in range(nr)]
    A.put((34,20,22) if fi else (32,24,24),polys=[[T(TL*.3,-2),T(TL*.95,-2.4),T(TL*1.0,2.5),T(TL*.8,wd[2]-.4),T(TL*.5,wd[1]-.6),T(TL*.32,2.6)]],rad=3,drop=0)
    for u,w in ribs[1:]: B.b([[P(T(u-1.3,-1.0),.4),P(T(u-1.2,w*.5),.42),P(T(u-2.2,w),.36)]],far=True,drop=0)
    # 骨ばん・背骨（S字）・胸の骨
    B.b([[P(T(3.0,-3.2),.9),P(T(3.4,-.4),1.1),P(T(2.2,2.4),.9),P(T(-.6,2.6),.8),P(T(-1.4,.4),.9)]],[[T(3.4,-3.2),T(3.6,.4),T(1.8,2.8),T(-1.4,1.0),T(.4,-1.8)]],rad=2);A.tint(BLK,.9,[[P(T(.2,1.2),.7)]*2],blur=.15)
    n=11
    for i in range(n):
        t=i/(n-1);u=1.5+t*(TL*1.1-1.5);bn=-1.7+math.sin(t*math.pi*1.05)*-1.0+t*1.2
        B.b([[P(T(u,bn-(3.4 if fi and i%2 else 1.9)),.28 if fi else .4),P(T(u+.3,bn),.6)]],sh=.8,drop=0);B.b([[P(T(u,bn-.2),.95),P(T(u,bn+.5),1.0)]],drop=.35)
    B.b([[P(T(TL*.52,wd[1]),.5),P(T(TL*.75,wd[2]+.2),.75),P(T(TL*.97,wd[-1]*.75),.75)]])
    # 手前のあばら：背から前へ、下がりながら回る
    for i,(u,w) in enumerate(ribs):
        q=[P(T(u+.8,-2.4),.62),P(T(u+1.1,w*.25),.8),P(T(u+.1,w*.72),.78),P(T(u-1.0,w+.2),.55)]
        if i==1: q=q[:2]+[P(T(u+.5,w*.5),.35)]      # 折れたあばら
        B.b([q],drop=.3,blot=.12,sh=1.1)
    kd=st.get('kind')
    if kd=='coral':
        for u,l in((TL*.35,6),(TL*.62,9),(TL*.9,7)):
            a0=T(u,-2.4);m0=T(u+l*.35,-2.4-l*.6);A.put((222,88,76),[[P(a0,1.4),P(m0,1.1),P(T(u+l*.9,-3-l*.8),.4)],[P(m0,.9),P(T(u+l*.1,-3-l*1.05),.4)]],rad=1.1,blot=.45,blotc=(136,34,54),grit=.2)
        for u,q,w in((TL*.5,3,1.2),(TL*.8,1,1.4),(TL*.2,-1,1.1)): A.put((204,204,190),[[P(T(u,q),w)]*2],rad=1);A.tint((28,40,46),.9,[[P(T(u,q),w*.4)]*2],blur=.1)
        A.put(st['hair'],[[P(T(TL*.9,2),.7),P(T(TL*.6,5.6),.6),P(T(TL*.3,6),.3)],[P(T(TL*.7,-1),.7),P(T(TL*.3,1),.5),P(T(TL*.05,-1),.3)]],rad=.8,shade=1.1)
    elif kd=='root':
        A.tint((110,235,50),1,[[P(T(TL*.62,2.6),2.6)]*2],blur=1.4);A.tint((235,255,190),1,[[P(T(TL*.62,2.8),1.2)]*2],blur=.6)
        RC=(92,68,48)
        for q0,q1,q2,q3 in(((TL*1.0,-3),(TL*.8,3),(TL*.45,6),(TL*.2,2)),((TL*.9,4),(TL*.6,-1),(TL*.3,-3),(0,1)),((TL*.5,-3),(TL*.36,3),(TL*.12,3),(-3,-1))): A.put(RC,[[P(T(*q0),.7),P(T(*q1),1.0),P(T(*q2),.95),P(T(*q3),.5)]],rad=1,lines=.25,ang=70,blot=.4,blotc=(44,30,24))
        for u,l in((TL*.4,7),(TL*.66,10),(TL*.95,9)): A.put(RC,[[P(T(u,-2.6),1.3),P(T(u+l*.4,-2.6-l*.6),.9),P(T(u+l*.5,-3-l),.25)]],rad=1,lines=.2)
    if fi and not kd: A.tint((130,14,20),.5,[[P(T(TL*.55,2),1.1),P(T(TL*.42,2.4),.7)]],blur=.5)
    # かわいた肉のすじ
    A.put((96,50,44) if fi else (100,72,56),[[P(T(3,1.4),.5),P(T(TL*.3,-.2),.35),P(T(TL*.45,2.4),.3)]],shade=.8,drop=.2)
    sw=-le*.05
    B.rag(hip,((-4,13),(-1.4,9),(1.4,15),(4,8)) if fi else ((-3,6.5),(0,4.5),(2.6,7.5)),sw,2.1)
    B.b([[P(nk,.95),P(mid(T(TL*1.05,.2),nk),1.0)]])
    if p['head']:
        s=p['sk'] or add(nk,(4.6,-3.2)) ;B.skull(s[0],s[1],p['skr'],p['jaw'],p['glow'])
    elif p['sk']: B.skull(p['sk'][0],p['sk'][1],p['skr'],p['jaw'],p['glow'])
    # 手前の腕：肩甲骨、さこつ
    B.b(polys=[[T(TL*1.0,-2.8),T(TL*.98,.8),T(TL*.74,-2.2)]],rad=1.4,drop=.6);B.b([[P(T(TL*.97,-1),.6),P(T(TL*1.0,3.6*k),.55)]])
    eF=add(sh,V(p['aF'],a1));a=p['aF']+p['eF'];hF=add(eF,V(a,a2+p['ext']))
    B.shovel(hF,p['wep']);B.long(sh,eF,1.2)
    if p['ext']>2:      # 腕の骨がはずれて のびる：すじ（光・血）でつながる
        m=int((a2+p['ext'])/6)
        A.put(st['link'],[[P(eF,.35),P(add(add(eF,V(a,(a2+p['ext'])/2)),(0,1.2)),.3),P(hF,.35)]],shade=1.25,drop=0)
        for i in range(m): B.long(add(eF,V(a,i*6+1.2)),add(eF,V(a,i*6+4.4)),.95)
    else: B.pair(eF,hF,.85)
    B.hand(hF,a,grip=True)
    if fi: B.rag(T(TL*1.0,-2.4),((0,9),),sw*1.5,1.5)
    sl=None
    if p['slash']: R=math.dist(sh,hF)+26;sl=(sh,*p['slash'],R*.62,R)
    return B.done(p['bury'],sl)
def pile(st,t,glow=1,shake=0,head=1,spread=0):
    B=Body(st);g=B.G
    for i,(x,a,l) in enumerate([(58,-2,9),(64,60,11),(74,95,10),(80,20,8),(86,80,11),(68,110,9),(78,-40,9),(71,84,12)]):
        y=lerp(g-10-(i*5)%24,g-2.2-(i%3)*2,t);aa=a+(1-t)*i*50+shake*(3 if i%2 else -3);x+=(i-3)*spread
        d=V(aa if t<1 else 90+(a%26-13)+shake*4,l/2);p,q=(x-d[0],y-d[1]),(x+d[0],y+d[1])
        (B.pair if i%3==1 else B.long)(p,q,1.1,i%2==1)
    for i in range(4):  # あばらのかけら
        x=63+i*4.6+(i-1.5)*spread;y=lerp(g-18-i*3,g-4,t);B.b([[P((x-2.4,y+2.4),.45),P((x,y-1.8),.6),P((x+2.8,y+1.6),.4)]],far=i%2==1)
    B.rag((74,g-5),((-4,4),(0,4),(4,3)),0,2.6);B.shovel((92,lerp(g-20,g-3.4,t)),90)
    if head: B.skull(72+shake,lerp(g-32,g-9.5,t),lerp(-60,-12,t)+shake*6,1 if shake else 0,glow)
    return B.done(1)
def mound(st,h):
    B=Body(st);g=B.G;r=np.random.RandomState(int(h*10))
    B.A.put((84,66,56),polys=[[(45,g+2),(50,g-h*.25),(56,g-h*.7),(62,g-h*.92),(68,g-h),(75,g-h*.94),(82,g-h*.72),(89,g-h*.42),(97,g+2)]],rad=4,grit=.2,blot=.6,blotc=(44,32,30))
    for i in range(int(8+h)):
        x=52+r.rand()*38;w=1-abs(x-70)/26;y=g-h*w*r.rand();B.A.put((104,84,70) if i%3 else (70,54,48),[[P((x,y),.6+r.rand()*.8),P((x+.8,y+.2),.5)]],drop=.5)
    return B.done(1)
def dirt(st,im,h): o=im.copy();o.alpha_composite(mound(st,h));return o
def shards(st,k):
    im=pile(st,1,head=0,spread=k*2.2);B=Body(st);G=B.G
    for i in range(8):
        a=150+i*10+i*37%50;r=6+k*7+i%3*3;q=add((72,G-12+k*k*1.2),V(a if i%2 else -a,r))
        if q[1]<G: B.b(polys=[[add(q,V(i*50+k*40+j,2.8)) for j in(0,130,220)]],rad=1)
    o=B.done()
    if k<3:
        for i in range(6): x,y=add((72,G-12),V(i*60+k*20,5+k*5));o.paste((*st['link'],255),(int(x)*HD,int(y)*HD,int(x)*HD+HD,int(y)*HD+HD))
    im.alpha_composite(o);return im
def head(st,size,x,y,jaw):
    B=Body(st,size,size);B.skull(x,y,0,jaw,1,0);return B.done()
