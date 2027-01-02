"""第2ステージの 石づくりの所を立体で作って写す（橋と城壁の前＝絵0〜3、秘密の地下道と城の中＝絵17〜27）。
先に FLAT=1 で作る → test dump3d stage2_castle。  python castle3.py stage2_castle <何番目の絵> [dry]
石の並びは 世界の場所から決まるので、となりの絵と ぴったり つながる。形は ground3.py と同じ b（奥）・g（床から下）・f（手前）"""
from more4 import *
import ground3 as g3
from ground3 import *
from nature3 import *
import more4 as MO4,b3
GATE_OUT,GATE_IN=84*16,885*16;G0=30*16                                          # 門の まん中（build_project.gd の great_gate と同じ）
WIN=[(x*16,70*16-58,2.1,6.6) for x in(764.5,773.5,782.5,791.5,800.5,809.5)]     # 大広間の窓（まん中, 窓の下, はば m, 高さ m）
SLIT=[(821.5*16,y*16,.55,1.7) for y in(64,55,47)]+[(x*16,82*16-56,.9,2.0) for x in(694,710,726)]
TORCH=[];IN=dict(key=.0,fill=.5,amb=.55,side=0)                                        # IN＝中の 明るさ（dev3.py が変える）
class S3:
    """いま写している絵の 場所の変換。px,py＝世界のドット"""
    def __init__(s,x0,top): s.x0=x0-MG;s.w=CW+2*MG;s.top=top;s.lo=s.x0;s.hi=s.x0+s.w
    def X(s,px): return (px-s.x0)/S
    def Z(s,py): return -(py-s.top)/S/CP
F6=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
def bricks(C,py0,py1,keep,y,t,hp,wp,m,salt,px0=None,px1=None,rough=.08,rows=None,bev=.04):
    """世界の場所で決まる石積み。hp＝1段の高さ（ドット）、wp＝石の長さの平均（ドット）。keep(px,py)"""
    px0=max(C.lo,px0 if px0 is not None else C.lo);px1=min(C.hi,px1 if px1 is not None else C.hi);vs=[];fs=[];mv=[];mf=[]
    def blk(V_,F_,a,b,c,d,g,y0,y1,j,R):
        k=len(V_);e=g/S
        for yy in(y0,y1):
            for zz in(C.Z(d)+e,C.Z(c)-e):
                for xx in(C.X(a)+e,C.X(b)-e): V_.append(V(xx+R.uniform(-j,j),yy,zz+R.uniform(-j,j)))
        F_.extend(tuple(k+q for q in f) for f in F6)
    for k in range(int(py0//hp),int(py1//hp)+1):
        c,d=max(py0,k*hp),min(py1,(k+1)*hp)
        if d-c<2: continue
        B=random.Random(k*7919+salt);x=B.uniform(-wp,0)+int(px0//4096)*0;cy=(c+d)/2
        cell=int(px0//256)-1;                                                    # 256ドットごとに 乱数を決める（はしの石は またぐ）
        edges=[]
        for q in range(cell,int(px1//256)+2):
            R=random.Random(q*104729+k*7919+salt);o=R.uniform(0,wp*.5);e=q*256+o
            while e<(q+1)*256-wp*.35: edges.append(e);e+=wp*R.uniform(.65,1.4)
        for a,b in zip(edges,edges[1:]):
            if b<px0 or a>px1: continue
            a1,b1=max(a,px0),min(b,px1);ok=[u for u in np.arange(a1,b1+.1,2) if keep(u,cy)]
            if not ok: continue
            a1,b1=ok[0],min(b1,ok[-1]+2)
            if b1-a1<3: continue
            R=random.Random(int(a*13)+k*977+salt);f=R.uniform(0,rough);blk(vs,fs,a1,b1,c,d,.35,y-f,y+t,.008,R);blk(mv,mf,a1,b1,c,d,-.2,y+.05,y+t-.03,0,R)
    if not vs: return []
    o=K.obj('wl',vs,fs,m,False);b=o.modifiers.new('b','BEVEL');b.width=bev;b.segments=2;b.limit_method='ANGLE';return [o,K.obj('mo',mv,mf,'mortar',False)]
def slabs(C,surf,y0,y1,R0,m='paving'):
    """床の石だたみ。surf(px)→床の高さ（ドット）のリスト。かたむいた所は 石段にする"""
    os=[];vs=[];fs=[];n=4
    for j in range(n):
        ya=y0+(y1-y0)*j/n;yb=y0+(y1-y0)*(j+1)/n;q=int(C.lo//256)-1
        for cell in range(q,int(C.hi//256)+2):
            R=random.Random(cell*3571+j*57);e=cell*256;wid=[]
            while e<(cell+1)*256-1:
                w=min(R.choice([8,16,24]) ,(cell+1)*256-e);wid.append((e,e+w));e+=w
            for a,b in wid:
                if b<C.lo or a>C.hi: continue
                A,B,M=surf(a+.5),surf(b-.5),surf((a+b)/2)
                for h in M:
                    la=min(A,key=lambda v:abs(v-h),default=h);lb=min(B,key=lambda v:abs(v-h),default=h);parts=[(a,b)]
                    if max(abs(la-h),abs(lb-h))>.6 and max(abs(la-h),abs(lb-h))<16: parts=[(u,min(b,u+8)) for u in np.arange(a,b,8)]
                    for u,v in parts:
                        H=min(surf((u+v)/2),key=lambda z:abs(z-h),default=None)
                        if H is None: continue
                        z=C.Z(H)+R.uniform(-.012,.01);k=len(vs);g=.010
                        for yy in(ya+g,yb-g):
                            for zz in(z-.42,z):
                                for xx in(C.X(u)+g,C.X(v)-g): vs.append(V(xx,yy,zz+R.uniform(-.006,.006)))
                        fs.extend(tuple(k+w for w in f) for f in F6)
    if vs: o=K.obj('fl',vs,fs,m,False);b=o.modifiers.new('b','BEVEL');b.width=.03;b.segments=2;b.limit_method='ANGLE';os.append(o)
    return os
def mats():
    MO4.mats();MO4.M3.extra()
    rich('paving',(.085,.08,.08),(.25,.24,.235),(.46,.44,.41),6,bump=1.,dist=.05,crack=.7,island=True)
    rich('castle',(.07,.066,.068),(.23,.215,.21),(.45,.42,.39),5,bump=1.,dist=.06,island=True)
    rich('castle2',(.05,.047,.05),(.16,.15,.15),(.32,.30,.285),5,bump=1.,dist=.06,island=True)
    rich('damp',(.035,.04,.035),(.12,.125,.11),(.26,.26,.23),5,bump=1.,dist=.07,island=True,top=(.07,.10,.04),topk=.82)
    rich('soil3',(.03,.028,.016),(.07,.066,.036),(.13,.12,.06),9,bump=1.,dist=.05)
    glow('lampg',(1,.60,.22),3.5);glow('ab',(1,.45,.12),3.)
def lit(C,px,py,y,e,c=(1,.47,.15),r=.15): light_pt((C.X(px),y,C.Z(py)),e,c,r)
# ---------------------------------------------------------------- 外：橋と 城壁の前
def outside(C,d,R0):
    os=[];fr=[];X,Z=C.X,C.Z;P=256;last=1024;vis=lambda a,b: b>C.lo and a<C.hi
    os+=slabs(C,lambda px:[G0],-1.55,1.95,R0)
    pier=lambda px:abs((px+P/2)%P-P/2)                                            # 橋脚は 256ドットごと（0,256,…）
    def under(px,py):
        if px>last-40: return True
        q=abs(px%P-P/2);return not(q<103 and (py>G0+96 or (px%P-P/2)**2+(py-G0-96)**2<103**2))   # れんがの角が アーチの輪の内へ 出ないように
    os+=bricks(C,G0+5,G0+200,under,-1.5,2.6,8,20,'castle',11)
    for k in range(-1,5):
        c=k*P+P/2
        if vis(c-100,c+100) and c<last-60: os+=arch(random.Random(k),X(c),Z(G0+96),92/S,-1.60,2.7,.42,21)
    for k in range(0,5):                                                          # 橋脚のひかえ壁・欄干の台・騎士の像
        c=k*P
        if not vis(c-40,c+40): continue
        R=random.Random(300+k);os+=bricks(C,G0+4,G0+200,lambda px,py,c=c:abs(px-c)<17-(py-G0<22)*4,-1.95,.6,8,16,'castle2',77)
        os+=[box((2.0,1.0,.22),'stone',(X(c),-1.60,Z(G0+5)),.03)]
        if k in(0,4) or k%2==1 or True:
            b_=[box((1.5,1.2,1.35),'castle',(0,0,.67),.04),box((1.75,1.4,.2),'stone',(0,0,1.42),.03),box((1.7,1.35,.16),'stone',(0,0,.06),.03)]+statue(R,0,0,1.52,k==2)
            os+=place(b_,(X(c if k else c+26),1.95,Z(G0)),None,1.25)
    def rail(px,py):                                                              # 欄干：ところどころ くずれている
        if px>last or px<0 and 0: return False
        k=.5+.5*math.sin(px*.013)*math.sin(px*.0311+1);return py>G0-24+(13 if k>.78 else 0)+(3*math.sin(px*.3) if k>.78 else 0)
    os+=bricks(C,G0-24,G0,rail,1.70,.42,8,15,'castle',23)
    for a,b in((0,last),):
        for px in range(int(max(a,C.lo)//32*32),int(min(b,C.hi)),32):
            if .5+.5*math.sin((px+16)*.013)*math.sin((px+16)*.0311+1)<=.74: os.append(box((32/S-.02,.62,.13),'stone',(X(px+16),1.9,Z(G0-26)),.03))
    # 城壁（y=4.4）と 門。上は 画面の外まで つづく
    yw=4.6;cx=GATE_OUT;r=GR*S;zs=GZ_*S*CP
    def wall_(px,py):
        if px<1060 or px>1800: return False
        return not(abs(px-cx)<r and (py>G0-zs or (px-cx)**2+((py-(G0-zs))/CP)**2<r*r))
    G1=G0+8                                                                        # 奥の壁の根もと（床の奥のふちで かくれる）
    if vis(1000,9999):
        os+=bricks(C,G0-460,G1,wall_,yw,1.2,11,27,'castle',41,px0=1060)
        os+=slabs(C,lambda px:[G0] if px>1060 else [],1.9,yw+.3,R0)
    if vis(cx-260,cx+260):
        R=random.Random(5);os+=arch(R,X(cx),Z(G0)+GZ_,GR,yw-.45,1.3,.55,23)+arch(R,X(cx),Z(G0)+GZ_,GR+.58,yw-.22,1.0,.34,27,m='stone2')
        for s in(-1,1): os+=bricks(C,G0-zs,G0+4,lambda px,py,s=s:0<(px-cx)*s-r<13,yw-.45,1.3,11,13,'castle2',55+s)
        for s in(-1,1):                                                           # 門の左右の 丸い大きな塔
            T_=round_tower(random.Random(60+s),0,2.55,0,26,0,False);os+=place(T_,(X(cx+s*(r+70)),yw+.4,Z(G0)),None,1)
            for q,k in((7.2,0),(12.6,1)): os+=place(window(random.Random(k),0,0,.5,1.5,0,k==0),(X(cx+s*(r+70)),yw-2.52,Z(G0)+q),None,1)
            os+=place([put(K.lathe('bs',[(2.9,0),(2.85,.5),(2.62,.9)],'stone2',n=34),(0,0,0))],(X(cx+s*(r+70)),yw+.4,Z(G0)),None,1)
        os+=banner(R,X(cx),Z(G0)+GZ_+GR+6.3,2.0,4.6,yw-.5)+place(MO4.skull(R,3.4) if hasattr(MO4,'skull') else [],(X(cx),yw-.75,Z(G0)+GZ_+GR+.35),None,1)
        
    for c in(1058,1620,1786):                                                     # 塔と ひかえ壁
        if not vis(c-110,c+110): continue
        big=c!=1620;R=random.Random(c)
        if big:
            T_=round_tower(R,0,3.3,0,27,0,False);os+=place(T_,(X(c),yw+1.,Z(G0)),None,1)
            for q,k in((6.5,0),(12.,1)): os+=place(window(R,0,0,.55,1.7,0,k==1),(X(c),yw-2.68,Z(G0)+q),None,1)
            os+=place([put(K.lathe('bs',[(3.7,0),(3.65,.6),(3.36,1.1)],'stone2',n=34),(0,0,0))],(X(c),yw+1.,Z(G0)),None,1)
        else: os+=bricks(C,G0-460,G0+6,lambda px,py:abs(px-c)<22+max(0,(py-G0+150)*.05),yw-.9,1.0,11,18,'castle2',91)
    for c,z,l in((1190,300,6.),(1560,330,7.5),(1700,290,5.5),(1760,330,7)):
        if vis(c-50,c+50): os+=ivy(random.Random(c),X(c),Z(G0-z+120),16,l,yw-.12,.5)
    for c,w in((1690,1.3),):
        if vis(c-60,c+60): os+=banner(random.Random(c),X(c),Z(G0)+9.6,w,4.4,yw-.3)
    for c in(1500,1660):
        if vis(c-40,c+40): os+=place(window(random.Random(c),0,0,.55,1.6,0,c==1760),(X(c),yw-.34,Z(G0)+6.4),None,1)
    # 右はし：くずれた岩と やぶの間を ぬける 横の小道（117.5列）
    sx=117.5*16
    if vis(sx-200,sx+300):
        R=random.Random(9);rich('mossd',(.02,.026,.01),(.06,.075,.026),(.12,.14,.05),12,bump=1,dist=.04)
        os+=place(waygate(R),(X(sx),1.95,Z(G0)),None,1.14);lit(C,sx+10,G0-38,1.5,26,(1,.55,.22),.1)
        for px,y,rr in((sx-62,2.4,.8),(sx-46,2.8,.6),(sx+44,2.3,.75),(sx+66,2.0,1.05),(sx+92,1.6,1.25),(sx+118,1.2,1.5),(sx+150,1.,1.8),(sx+104,2.6,1.9),(sx+140,2.6,2.4)):
            for _ in range(3): os.append(put(rock(R,rr*R.uniform(.7,1.05),'mossd' if R.random()<.35 and rr<.8 else 'stone2',20),(X(px+R.uniform(-12,12)),y+R.uniform(-.2,.5),Z(G0)+rr*R.uniform(.1,.7)),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-25,25))))
        for k,(dx,y,kind) in enumerate(((-8,7.5,0),(30,5.2,1),(58,3.6,0),(84,6.4,1),(112,4.4,1),(140,7.,0),(165,5.,1))): os+=place(bigtree(random.Random(44+k),k) if not kind else MO4.yewtree(random.Random(45+k),k),(X(sx+dx),y,Z(G0)-.1),None,1.05)
        for _ in range(60): y=R.uniform(3,8);os.append(put(rock(R,R.uniform(.5,.9),'soil3',10),(X(sx+R.uniform(-10,170)),y,Z(G0)-.35+y*.03)))
        for _ in range(90): px=sx+R.gauss(10,70);y=R.uniform(1.2,3.2);os.append(put(tuft(R,R.randint(7,15),.11,.08,R.uniform(.3,.7),0,R.choice(['blade','blade2'])),(X(px),y,Z(G0))))
    for q in range(int(C.lo//64),int(C.hi//64)+1):                                # 小石・おれた矢・割れ目の草
        R=random.Random(q*31+5)
        for _ in range(3): r=R.uniform(.05,.15);os.append(put(rock(R,r,'stone2'),(X(q*64+R.uniform(0,64)),R.choice([R.uniform(1.0,1.6),R.uniform(-1.4,-1.)]),Z(G0)+r*.3),K.Rz(R.uniform(0,360))))
        for _ in range(4): os.append(put(tuft(R,R.randint(5,10),.06,.05,R.uniform(.12,.30),0,'blade'),(X(q*64+R.uniform(0,64)),1.62,Z(G0))))
        if R.random()<.5: px=q*64+R.uniform(0,64);y=R.uniform(.5,1.4);os.append(log(V(X(px),y,Z(G0)-.05),V(X(px)-.25,y,Z(G0)+.75),.015,.015,'wood'))
    for c in(128,384,640,896):
        if vis(c-20,c+20): os+=[log(V(X(c),1.9,Z(G0-24)),V(X(c),1.9,Z(G0-36)),.05,.05,'iron'),put(K.lathe('cp',[(.05,0),(.15,.12),(.17,.2),(.12,.2)],'iron',n=12),(X(c),1.9,Z(G0-35)))]
    return os,fr
# ---------------------------------------------------------------- 中：地下道と 城
def inside(C,G,d,R0):
    os=[];X,Z=C.X,C.Z;m=G.mask;bk=nd.binary_dilation(G.back>0,iterations=12);vis=lambda a,b: b>C.lo and a<C.hi;iy=lambda py:int(min(G.h-1,max(0,py-G.top)));ix=lambda px:int(min(G.w-1,max(0,px-G.x0)))
    sol=lambda px,py: 0<=py-G.top<G.h and m[iy(py),ix(px)] and G.sdf[iy(py),ix(px)]<3.4
    def surf(px):
        c=m[:,ix(px)];t=np.flatnonzero(~c[:-1]&c[1:]);return [G.top+int(q)+1 for q in t if G.back[max(0,int(q)-2),ix(px)] or G.back[max(0,int(q)-12),ix(px)]]
    old=lambda px:px<608*16
    os+=bricks(C,G.top,G.top+G.h,lambda px,py:sol(px,py) and not old(px),-1.52,4.2,8,19,'castle',101)+bricks(C,G.top,G.top+G.h,lambda px,py:sol(px,py) and old(px),-1.52,4.2,8,17,'damp',101)
    os+=slabs(C,surf,-1.56,3.0,R0)
    def hole(px,py):
        for c,b,w,h in WIN+SLIT:
            r=w/2*S
            if abs(px-c)<r and py<b and (py>b-(h-w/2)*S*CP or ((px-c)**2+((py-(b-(h-w/2)*S*CP))/CP)**2<r*r)): return True
        r=GR*S;zs=GZ_*S*CP;return abs(px-GATE_IN)<r and (py>G0-zs or (px-GATE_IN)**2+((py-(G0-zs))/CP)**2<r*r)
    Y=3.0;room=lambda px,py: 0<=py-G.top<G.h and bk[iy(py),ix(px)]
    os+=bricks(C,G.top,G.top+G.h,lambda px,py:room(px,py) and not hole(px,py) and not old(px),Y,.6,12,26,'castle2',202)+bricks(C,G.top,G.top+G.h,lambda px,py:room(px,py) and old(px),Y,.6,10,21,'damp',202)
    for c,b,w,h in WIN+SLIT:                                                       # 窓のわく・さん
        if not vis(c-50,c+50): continue
        R=random.Random(int(c));zs=Z(b)+h-w/2;os+=arch(R,X(c),zs,w/2,Y-.12,.5,.24 if w>1 else .14,13)+[box((w+.5,.6,.2),'stone',(X(c),Y,Z(b)-.1),.03)]
        for s in(-1,1): os.append(box((.18,.5,h-w/2),'stone',(X(c)+s*(w/2+.08),Y+.1,(Z(b)+zs)/2),.02))
        for q in((-.25,.25) if w>1 else ()): os.append(box((.06,.08,h),'dark',(X(c)+q*w,Y+.4,Z(b)+h/2),.01))
        for q in np.arange(.9,h-.3,1.1) if w>1 else (): os.append(box((w,.08,.05),'dark',(X(c),Y+.4,Z(b)+q),.01))
        if w>1: lit(C,c,b-70,Y+.9,60,(.45,.6,1),.5)
    def arcade(a,b,fl,h,per,mt,y=1.9):                                            # 柱と アーチの列。a,b＝列、fl＝床の行、h＝天井まで（行）
        r=(per*16/2-11)/S;top=(fl-h)*16;zs=(h*16/S/CP)-r-.45;F=fl*16
        for k in range(int((b-a)//per)):
            c=(a+per*k+per/2)*16
            if not vis(c-per*9,c+per*9): continue
            R=random.Random(int(c));os.extend(arch(R,X(c),Z(F)+zs,r,y,.8,.34,17,m=mt))
        end=(a+per*int((b-a)//per))*16
        def kp(px,py):
            if not a*16<=px<end: return False
            q=(px-a*16)%(per*16)-per*8;hgt=(F-py)/S/CP;return hgt>=zs and (q/S)**2+(hgt-zs)**2>(r+.3)**2 or abs(q)>per*8-11
        os.extend(bricks(C,top-14,F-2,kp,y,.8,8,15,mt,303,px0=a*16,px1=end))
        for k in range(int((b-a)//per)+1):
            c=(a+per*k)*16
            if vis(c-20,c+20): os.extend([box((1.25,1.1,.3),'stone',(X(c),y+.35,Z(F)+.15),.03),box((1.2,1.05,.2),'stone',(X(c),y+.35,Z(F)+zs-.05),.03)])
    arcade(546,606,100,8,10,'damp');arcade(624,670,91,9,11.5,'castle');arcade(688,734,82,9,11.5,'castle')
    def barrel(c,F,y,lie,R):
        o=put(K.lathe('br',[(.001,0),(.40,0),(.50,.35),(.51,.62),(.44,1.1),(.001,1.1)],'woodx' if lie else 'wood',n=22),(0,0,0));h=[put(K.lathe('hp',[(r_,z),(r_+.02,z+.03),(r_,z+.07)],'iron',n=22)) for r_,z in((.445,.15),(.505,.45),(.465,.9))];L=[o]+h
        if lie: place(L,(0,-.55,.52),K.Rx(-90))
        return place(L,(X(c),y,Z(F)),K.Rz(R.uniform(-8,8)),R.uniform(.9,1.05))
    R=random.Random(12)
    for k,c in enumerate((628.5,630.3,632.4,640.,641.8,651.,652.9,654.6,664.,672.)):           # 酒蔵の たる
        if c<671:
            o=barrel(c*16,91*16,2.35 if k%3 else 1.5,k%2==0,random.Random(k))
            if vis(c*16-30,c*16+30): os+=o
            else: [bpy.data.objects.remove(q) for q in o]
    for c,F in((553,100),(571,100),(589,100),(601,100)):                            # 地下道：牢の さく と くさり
        cc=(c)*16
    for c in(551,581,601):
        cc=c*16
        if vis(cc-90,cc+90):
            F=100*16
            for q in np.arange(-2.3,2.31,.42): os.append(log(V(X(cc)+q,2.75,Z(F)),V(X(cc)+q,2.75,Z(F)+5.0),.045,.045,'rust'))
            os+=[box((4.9,.09,.12),'rust',(X(cc),2.75,Z(F)+z),.01) for z in(1.1,3.4)]
    for c,top,l in((560,92,3.0),(576,92,2.2),(595,92,3.4),(645,82,2.6),(703,73,2.)):
        cc=c*16
        if vis(cc-10,cc+10):
            q=Z(top*16)-.1
            for i in range(int(l/.2)): os.append(put(K.lathe('cn',[(.075,-.025),(.10,0),(.075,.025),(.055,0),(.075,-.025)],'rust',n=10),(X(cc),1.6,q),K.Rx(90) if i%2 else K.Ry(90)));q-=.2
    for c,F in((566,100),(592,100),(648,91)):
        if vis(c*16-30,c*16+30): os+=place(b_miner_bones(random.Random(c)),(X(c*16),1.3,Z(F*16)),None,1.)
    # 大広間：太い柱・赤い旗・長い食卓・シャンデリア
    for c in(760,769,778,787,796,805,814):
        cc=c*16
        if vis(cc-40,cc+40):
            R=random.Random(c);F=Z(70*16);h=17*16/S/CP-1.6;o=b_column_base(R)+[K.lathe('cm',[(.40,1.2),(.385,h*.5),(.37,h)],'stone',n=32)]+[put(q,(0,0,h)) for q in b_column_top(R)];os+=place(o,(X(cc),2.15,F),None,1.18)
    for c in(769,787,805):
        if vis(c*16-40,c*16+40): os+=banner(random.Random(c),X(c*16),Z(70*16)+8.6,1.35,4.4,1.55)
    for c in(691,715,867,893,838):
        F={691:82,715:82}.get(c,30 if c>860 else 42)*16
        if vis(c*16-40,c*16+40): os+=banner(random.Random(c),X(c*16),Z(F)+6.2,1.2,3.4,1.75 if c<800 else 2.85)
    for c in(773.5,800.5):
        cc=c*16
        if vis(cc-50,cc+50):
            z=Z(70*16)+8.9;x=X(cc);os+=[put(K.lathe('ch',[(1.45,-.06),(1.55,0),(1.45,.06),(1.38,0),(1.45,-.06)],'iron',n=36),(x,1.5,z))]+[log(V(x+math.cos(a)*1.45,1.5+math.sin(a)*1.45,z),V(x,1.5,z+2.),.02,.02,'iron') for a in np.arange(0,5.5,1.571)]+[log(V(x,1.5,z+2),V(x,1.5,z+7),.03,.03,'iron')]
            glow('ab',(1,.45,.12),3.)
            for a in np.arange(0,6.,.628): p=(x+math.cos(a)*1.45,1.5+math.sin(a)*1.45,z+.05);os+=[put(K.lathe('cw',[(.06,0),(.055,.24),(.001,.24)],'bone',n=10),p),put(K.lathe('fl',[(.001,0),(.05,.08),(.02,.2),(.001,.3)],'ab',n=8),(p[0],p[1],p[2]+.25))]
            light_pt((x,1.1,z+.2),300,(1,.50,.18),.8)
    cc=783*16
    if vis(cc-90,cc+90): F=Z(70*16);os+=[box((6.2,.9,.14),'woodx',(X(cc),1.55,F+1.05),.03)]+[log(V(X(cc)+x,1.55,F),V(X(cc)+x,1.55,F+1.),.11,.09,'wood') for x in(-2.7,2.7)]+[q for x in(-2.,.3,2.2) for q in place(b_candle(random.Random(3)),(X(cc)+x,1.55,F+1.12),None,.8)];[light_pt((X(cc)+x,1.2,F+1.9),30,(1,.5,.18),.1) for x in(-2.,2.2)]
    # 内がわの 城門の わく
    if vis(GATE_IN-200,GATE_IN+200):
        R=random.Random(6);r=GR*S;zs=GZ_*S*CP;os+=arch(R,X(GATE_IN),Z(G0)+GZ_,GR,Y-.35,1.,.5,23)
        for s in(-1,1): os+=bricks(C,G0-zs,G0+4,lambda px,py,s=s:0<(px-GATE_IN)*s-r<12,Y-.35,1.,11,12,'stone2',65+s)
    for q in range(int(C.lo//48),int(C.hi//48)+1):                                # 小石・くずれた石
        R=random.Random(q*37+9);px=q*48+R.uniform(0,48)
        for h in surf(px):
            for _ in range(R.randint(1,3)): r=R.uniform(.04,.14);os.append(put(rock(R,r,'stone2'),(X(px+R.uniform(-14,14)),R.uniform(1.0,1.7),Z(h)+r*.3),K.Rz(R.uniform(0,360))))
    if vis(540*16,552*16):                                                         # 洞窟との さかい：くずれた石かべ
        R=random.Random(3)
        for _ in range(46): u=R.random();px=544*16+R.gauss(0,16);py=100*16-u*128;y=R.uniform(.9,2.6);os.append(put(rock(R,R.uniform(.14,.42),R.choice(['damp','stone2'])),(X(px),y,Z(py)),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-30,30))))
    return os
def run(f,i,dry=False,spp=24):
    d=json.load(open(f'/tmp/shots/d3_{f}.json'));x0=i*CW;ADDS.clear();g3.STAGE=f;P3.fresh();mats();R0=random.Random(i);out=i<4 and f=='stage2_castle'
    if out: top=G0-400;h=570;C=S3(x0,top);back,front=outside(C,d,R0);G=None
    else: g3.KIND='castle';G=Ground(d,x0);top=G.top;h=G.h;C=S3(x0,top);back=inside(C,G,d,R0);front=[]
    for p in d['props']:
        if p['t']=='torch': TORCH.append((p['x'],p['y']-8))
        if p['t']=='bonfire' and C.lo<p['x']<C.hi: lit(C,p['x'],p['y']-20,-.3,150,(1,.42,.12),.3)
    for px,py in TORCH:
        if C.lo-40<px<C.hi+40: lit(C,px,py-6,1.1 if not out else(3.6 if 1100<px else 1.2),190 if not out else 95)
    L=dict(key=1.25,fill=.95,amb=.50,side=.12) if out else IN;setup(spp,**L);bpy.context.scene.cycles.max_bounces=3
    bpy.context.scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.20,.23,.42,1) if out else (.20,.21,.34,1)
    for l in bpy.data.lights:
        if l.type=='SUN': l.color=(.50,.62,1.)
    U=40;Hh=h*2+U*2;b=grade(shoot(f'cb{i}',CW*2,Hh,-MG*2,U*2),1.15,.03,outline=False);a=np.asarray(b).astype(float)
    if out:
        yy=np.arange(Hh)/2-U+top;k=np.clip((yy-(G0+30))/120,0,1)[:,None,None]                # 谷の底へ 青い もやに とける
        a[...,:3]=a[...,:3]*(1-k*.75)+np.array([52,58,92])*k*.75;a[...,3]*=(1-np.clip((yy-(G0+90))/70,0,1))[:,None]
        sol=np.repeat((yy>=G0)[:,None],CW*2,1);g=a.copy();g[...,3]*=sol;a[...,3]*=~sol
    else:
        yy=np.clip(np.arange(Hh)//2-U,0,G.h-1);col=slice(MG,MG+CW);dep=nd.gaussian_filter(np.maximum(G.sdf,0),4)[yy][:,col].repeat(2,1);k=np.interp(dep,[0,.7,1.8,3.0,3.3],[1,.85,.42,.08,0])[...,None];a[...,:3]=a[...,:3]*k+np.array([9,7,10])*(1-k)
        sol=G.mask[yy][:,col].repeat(2,1);sol[:U*2]=0;g=a.copy();g[...,3]*=sol;g[sol&(a[...,3]<250)]=[9,7,10,255];a[...,3]*=~sol;a[:U*2,:,3]=0
    res={}
    for n,q in(('b',a),('g',g)):
        m=q[...,3]>20
        if not m.any(): continue
        r=np.where(m.any(1))[0];c=np.where(m.any(0))[0];y0,y1,X0,X1=r[0]//2*2,min(Hh,r[-1]//2*2+2),c[0]//2*2,c[-1]//2*2+2;im=Image.fromarray(q[y0:y1,X0:X1].clip(0,255).astype('uint8'),'RGBA');im.save(f'{OUT}/c3{n}{i}.png');res[n]=[int(x0+X0//2),int(top-U+y0//2)];nm=f'ground3d/{f}_{n}{i}'
        if not dry: hd.save(im,nm,quality=88)
    res['end']=int(top+h)+(2000 if out else 0);print(i,res,flush=True)
    if not dry: json.dump(res,open(os.path.join(hd.R,f'assets/ground3d/{f}_{i}.json'),'w'))
GR,GZ_=MO4.GR,MO4.GZ
if __name__=='__main__': run(sys.argv[1],int(sys.argv[2]),'dry' in sys.argv,int(os.environ.get('SPP','24')))
