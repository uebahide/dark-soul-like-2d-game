"""森を長くしたときに足した飾り：木の橋・長い石の橋・城下町の建物・地下の坑道と洞くつ。作りの決まりは more3.py と同じ（数字は2倍の絵のドット）"""
from more3 import *
import more3 as M3, props3 as P3
def mats():
    rich('limew',(.10,.09,.08),(.30,.27,.235),(.50,.46,.40),7,bump=1.,dist=.05,crack=1.1,top=(.12,.16,.055),topk=.92)
    rich('cave',(.030,.028,.034),(.105,.095,.105),(.22,.20,.215),6,bump=1.,dist=.10,top=(.16,.15,.15),topk=.80)
    rich('ore',(.05,.03,.02),(.32,.17,.07),(.72,.44,.18),9,bump=.6,rough=.4);rich('canvas',(.10,.08,.06),(.24,.20,.15),(.38,.33,.25),7,bump=.5)
    rich('rust',(.05,.022,.012),(.17,.075,.035),(.30,.15,.08),9,bump=.6,dist=.03,rough=.7)
    rich('yew',(.008,.014,.008),(.022,.040,.018),(.055,.085,.032),9,bump=.1);rich('dryleaf',(.05,.022,.008),(.15,.065,.018),(.28,.13,.035),9,bump=.1)
    glow('shroom',(.20,.85,.80),1.5);glow('gem2',(.10,.30,.80),.35);rich('gem',(.03,.10,.30),(.10,.32,.70),(.35,.70,1.),5,bump=.5,rough=.15);glow('lamp4',(1,.50,.14),3.)
def leaves(R,blobs,n,s,m='yew'):
    """葉のかたまり。blobs＝[(中心, 半径xyz)…] の表がわに 葉を ばらまく"""
    g=np.random.RandomState(R.randrange(1<<30));vol=np.array([b[1][0]*b[1][2]+.01 for b in blobs]);k=g.choice(len(blobs),n,p=vol/vol.sum());C=np.array([list(b[0]) for b in blobs])[k];Q=np.array([b[1] for b in blobs])[k]
    d=g.normal(size=(n,3));d/=np.linalg.norm(d,axis=1)[:,None];P=C+d*Q*(g.uniform(.25,1,(n,1))**.5);u=g.normal(size=(n,3));u[:,2]-=.5;u/=np.linalg.norm(u,axis=1)[:,None];w=np.cross(u,g.normal(size=(n,3)));w/=np.linalg.norm(w,axis=1)[:,None]+1e-6;L=s*g.uniform(.6,1.4,(n,1))
    v=np.concatenate([P-u*L,P+w*L*.42,P+u*L,P-w*L*.42],1).reshape(-1,3);return K.obj('lv',[V(*q) for q in v],[(i*4,i*4+1,i*4+2,i*4+3) for i in range(n)],m,False)
def yewtree(R,k):
    """墓地の いちい・もみの 黒い木。葉が 地面ちかくまで しげる"""
    T=Tube();H=R.uniform(5.5,9.5);r=R.uniform(.22,.36);lean=R.uniform(-.08,.08);pts=[V(lean*H*u*u+.12*math.sin(u*6+k),.08*math.sin(u*4),-.2+H*u) for u in np.linspace(0,1,14)];T.limb(pts,[r*(1.3-1.15*u) for u in np.linspace(0,1,14)],14,.14,k);roots(T,R,r,6,2.8,.5);b=[]
    lo=R.uniform(.20,.36)
    for i in range(26):
        u=lo+(1-lo)*(i/25)**.9;c=pts[min(13,int(u*13))];a=R.uniform(0,6.28);q=(1-u)*H*.26+.25;e=c+V(math.cos(a)*q,math.sin(a)*q*.7,R.uniform(-.35,.15));T.limb([c,c+(e-c)*.55+V(0,0,.12),e],[r*.28*(1.2-u),r*.18*(1.2-u),.012],6);b.append((e-V(0,0,.1),(.28+q*.50,.25+q*.4,.20+q*.20)));b.append((c+(e-c)*.5,(.25+q*.35,.25+q*.3,.2+q*.18)))
    return [T.obj(),leaves(R,b,9000,.085)]
def b_wbridge(R):
    a,b=-288/PX,288/PX;os=planks(R,a-.25,b+.25,.36,(),-.66,.70)
    for y in(-.54,.52): os.append(log(V(a-.3,y,-.2),V(0,y,-.21),.115,.105,'wood',R));os.append(log(V(-.05,y,-.21),V(b+.3,y,-.2),.105,.115,'wood',R))
    for x in np.linspace(a+.35,b-.35,7): os+=[put(K.lathe('rp',[(.14,-.03),(.155,0),(.14,.03)],'rope',n=14),(x+d,-.54,-.19),K.Ry(90)) for d in(-.05,.05)]
    return os+moss_on(R,a,b,.02,10)
reg('wbridge',640,48,40)
def b_wbridge_rail(R):
    a,b=-288/PX,288/PX;os=[];Y=.62;xs=np.linspace(a+.1,b-.1,8)
    for i,x in enumerate(xs): h=1.35 if i in(0,7) else 1.12;os.append(log(V(x,Y,-.35),V(x+R.uniform(-.03,.03),Y,h),.095 if i in(0,7) else .07,.065,'wood',R))
    for z in(1.0,.5):
        for p,q in zip(xs,xs[1:]): os.append(log(V(p-.08,Y-.07,z+R.uniform(-.03,.03)),V(q+.08,Y-.07,z+R.uniform(-.03,.03)),.05,.045,'wood',R))
    for x in xs: os.append(put(K.lathe('rp',[(.09,-.05),(.105,0),(.09,.05)],'rope',n=12),(x,Y-.02,1.0)))
    return os
reg('wbridge_rail',640,96,4)
def b_wbridge_brace(R):                                                       # 橋げたの間の ななめの つっかえ
    os=[]
    for s in(-1,1): os+=[log(V(s*.15,-.3,-.25),V(s*2.0,-.3,-2.6),.085,.075,'wood',R),log(V(s*.15,.5,-.25),V(s*2.0,.5,-2.6),.08,.07,'wood',R)]
    return os+[log(V(-1.2,-.36,-1.35),V(1.2,-.36,-1.38),.065,.06,'wood',R)]
reg('wbridge_brace',200,150,150)
# ---------- 長い石の橋：4つの アーチ、はしらの上に 小さな塔
def b_stone_bridge_long(R):
    GA,GB=480/PX,800/PX                                                         # いちばん右の アーチは 崩れて無い（木の橋 drop_bridge が下りる所）
    hole=lambda x,z=0: GA+.16*math.sin(z*2.3)-min(0,z+.3)*.0<x<GB-.20+.22*math.sin(z*1.9+1)-.10*min(0,z)
    W=1728;A,B=-W/2/PX-.45,W/2/PX+.45;n=4;pit=W/n/PX;r=168/PX;cs=[(-W/2+W/n*(i+.5))/PX for i in range(n)];zs=-1.0-r;bot=-440/PX/CP;y=-.78
    def k(x,z):
        if hole(x,z): return False
        for c in cs:
            if abs(x-c)<r and (z<zs or (x-c)**2+(z-zs)**2<(r+.02)**2): return False
        return True
    os=wall(R,A,B,bot,-.14,k,y,1.56,.38,(.5,1.05))
    for c in cs[:3]: os+=arch(R,c,zs,r,y-.05,1.64,.44,25)
    ps=[-W/2/PX]+[(-W/2+W/n*i)/PX for i in range(1,n)]+[W/2/PX]
    for p in ps:                                                               # 水切りの はしら（前へ とがる）
        for z,h in((zs+.02,.16),(-.34,.16)): os.append(box((pit-2*r+.34,1.95,h),'stone',(p,-.02,z),.025))
        q=(pit/2-r)*1.02;os+=wall(R,-q*1.5,q*1.5,bot,zs-.1,lambda x,z:True,0,.3,.38,(.45,.8),bend=cyl(p,q,y+.25))+[put(K.lathe('pc',[(q*1.02,-.55),(q*1.10,-.42),(q*1.10,-.28),(.02,.0)],'stone',n=22),(p,y+.25,zs+.02))]
    x=A
    while x<B-.05:                                                             # 石だたみ。ところどころ 欠けて しずむ
        w=min(R.uniform(.5,.85),B-x)
        if x<GA<x+w: w=GA-x
        if GA-.01<=x<GB: x=GB;continue
        for a,b in((-.90,-.52),(-.52,.08),(.08,.62),(.62,.98)): os.append(put(box((w-.02,b-a-.02,.17),'stone',(0,0,0),.022),(x+w/2,(a+b)/2,-.09+R.uniform(-.014,.006)),K.Rx(R.uniform(-.8,.8))))
        x+=w
    def pk(x,z):
        i=int((x-A)*1.9);h=.86 if R0[i%97]>.30 else(.18 if R0[i%97]<.14 else .5);return z<h and not GA-.1-.5*z<x<GB+.1+.5*z
    R0=[R.random() for _ in range(97)];os+=wall(R,A,B,-.02,.86,pk,.76,.30,.29,(.35,.62),brk=True)
    for j,p in enumerate(ps):                                                  # らんかんの柱と 玉・こわれた騎士の像
        h=1.15 if j in(0,2,4) else 1.0;os+=[box((.62,.5,h),'brick',(p,.90,h/2),.03),box((.78,.64,.13),'stone',(p,.90,h+.05),.025)]
        if j in(1,3): os+=statue(R,p,.90,h+.12,j==3)
        else: os.append(put(K.lathe('bl',[(.001,0),(.20,.02),(.10,.10),(.24,.28),(.26,.40),(.18,.56),(.001,.62)],'stone',n=20),(p,.90,h+.1)))
    for x,n_,l in((A+.7,9,3.2),(ps[1]+.1,8,2.3),(ps[2]-.5,8,2.8),(ps[3]-.9,9,2.6),(B-.9,10,3.),(cs[0]+.4,4,.8),(cs[2]-.7,5,.9)): os+=ivy(R,x,-.06,n_,l,y-.08)
    return os+rubs(R,ps[3]-1.9,ps[3]-1.0,4,(.35,.55),(.08,.17))+rubs(R,cs[0]-.4,cs[0]+.6,4,(.35,.55),(.07,.15))
def statue(R,x,y,z,brk):                                                       # マントの騎士。片方は 上半身が 欠けている
    o=[put(K.lathe('sk',[(.001,0),(.30,0),(.27,.12),(.22,.55),(.19,.85),(.24,1.05),(.25,1.2),(.12,1.34),(.001,1.36)] if not brk else [(.001,0),(.30,0),(.27,.12),(.22,.55),(.20,.78),(.10,.86),(.001,.84)],'stone',n=18),(x,y,z))]
    if not brk: o+=[put(K.lathe('hd',[(.001,0),(.10,.02),(.125,.12),(.11,.24),(.05,.33),(.001,.36)],'stone',n=14),(x,y,z+1.33)),box((.055,.045,1.15),'stone',(x,y-.24,z+.62),.01),box((.30,.05,.05),'stone',(x,y-.24,z+1.08),.01)]+[log(V(x+s*.24,y,z+1.16),V(x+s*.05,y-.24,z+1.0),.075,.055,'stone',R) for s in(-1,1)]
    return o
reg('stone_bridge_long',1776,584,440)
# ---------- 石の橋の おわりの しかけ：くさりで つった木の橋・つり台・弓でうつ的・矢立て
def b_drop_span(R):
    a,b=-170/PX,170/PX;os=planks(R,a,b,.40,(),-.80,.86)
    for y in(-.70,.72): os.append(log(V(a+.02,y,-.24),V(b-.02,y,-.24),.135,.13,'wood',R))
    for x in(a+.30,-1.15,1.15,b-.30): os+=[box((.16,1.74,.05),'iron',(x,.03,.03),.01),box((.16,.05,.44),'iron',(x,-.86,-.17),.01)]+[put(K.lathe('nl',[(.001,.05),(.03,.03),(.045,0)],'iron',n=8),(x,-.89,z),K.Rx(90)) for z in(-.05,-.28)]
    for x in(a+.30,b-.30): os.append(put(K.lathe('rg',[(.13,-.03),(.17,0),(.13,.03)],'iron',n=16),(x,-.62,.17),K.Rx(90)))
    return os
reg('drop_span',360,84,34)
def b_hoist_frame(R):                                                          # 木の つり台：柱2本と 太い はり、滑車、向こう岸の まきあげ機
    X=188/PX;H=6.15;Y=1.35;os=[]
    for s in(-1,1):
        os+=[log(V(s*(X+.10),Y,-.1),V(s*X,Y,H+.35),.21,.17,'wood',R),log(V(s*(X+.95),Y+.1,-.1),V(s*(X+.03),Y+.05,H*.66),.12,.10,'wood',R),log(V(s*(X-.02),Y-.03,H-1.35),V(s*(X-1.25),Y-.03,H-.05),.10,.09,'wood',R)]
        os+=[put(rock(R,q,'stone2'),(s*X+d,Y-.28+e,q*.3)) for q,d,e in((.27,-.30,0),(.22,.32,-.05),(.18,.02,-.2))]
        os+=[put(K.lathe('ib',[(.20,-.06),(.225,0),(.20,.06)],'iron',n=14),(s*(X+.05*(1-z/H)),Y,z)) for z in(.55,H-1.45)]
        os+=[put(K.lathe('rp',[(.22,-.10),(.25,-.03),(.22,0),(.25,.05),(.22,.12)],'rope',n=14),(s*X,Y,H-.05))]
    os+=[log(V(-X-.55,Y,H+.12),V(X+.55,Y,H+.06),.19,.175,'wood',R),log(V(-X-.2,Y+.28,H+.34),V(X+.25,Y+.28,H+.38),.10,.10,'wood',R)]
    for x in(-140/PX,140/PX):                                                  # 滑車
        os+=[box((.07,.05,.62),'iron',(x+d,Y-.30,H-.34),.01) for d in(-.13,.13)]+[put(K.lathe('pl',[(.001,-.07),(.27,-.07),(.27,-.045),(.21,0),(.27,.045),(.27,.07),(.001,.07)],'woodx',n=20),(x,Y-.32,H-.42),K.Rx(90)),put(K.lathe('ax',[(.001,-.13),(.05,-.13),(.05,.13),(.001,.13)],'iron',n=10),(x,Y-.32,H-.42),K.Rx(90))]
    x=X+.02;os+=[put(K.lathe('dr',[(.001,-.34),(.30,-.34),(.30,-.28),(.19,-.26),(.20,0),(.19,.26),(.30,.28),(.30,.34),(.001,.34)],'woodx',n=18),(x,Y-.55,1.55),K.Rx(90))]+[log(V(x,Y-.92,1.55)+V(math.cos(t)*.05,0,math.sin(t)*.05),V(x,Y-.92,1.55)+V(math.cos(t)*.52,0,math.sin(t)*.52),.035,.03,'wood',R) for t in(.4,1.97,3.54,5.11)]
    return os
reg('hoist_frame',512,344,16)
def _bow_mark(R,on):                                                           # 弓でうつ的：石の柱に 鉄わくの丸い的。まん中の玉が 赤く光り、当たると 緑になって 下がる
    os=[box((.95,.8,.30),'stone',(0,.1,.13),.03),box((.62,.56,.34),'brick',(0,.1,.42),.03),log(V(0,.1,.5),V(0,.1,.8),.085,.075,'iron')];z=1.06;t=[]
    for r,y,m in((.60,0,'iron'),(.52,-.05,'woodx'),(.36,-.085,'iron'),(.29,-.11,'limew')): t.append(put(K.lathe('tg',[(.001,-.05),(r,-.05),(r+.01,0),(r,.05),(.001,.05)],m,n=28),(0,-.10+y,z),K.Rx(90)))
    t.append(put(K.lathe('ey',[(.001,.14),(.10,.11),(.155,.05),(.165,0),(.001,0)],'bowon' if on else 'bowoff',n=20),(0,-.25,z),K.Rx(90)))
    for a in range(8): q=a*.785;t.append(put(K.lathe('rv',[(.001,.05),(.03,.03),(.04,0)],'iron',n=8),(math.cos(q)*.555,-.17,z+math.sin(q)*.555),K.Rx(90)))
    lv=log(V(.55,.05,.80),V(1.0,.05,1.57 if not on else .14),.05,.04,'iron');kn=put(K.lathe('kb',[(.001,-.09),(.09,0),(.001,.09)],'rust',n=12),(1.0,.05,1.59 if not on else .14))
    return os+t+[lv,kn,log(V(-.05,.07,.80),V(.62,.07,.80),.06,.06,'iron')]
def b_bow_mark(R): glow('bowoff',(1.,.10,.04),3.2);return _bow_mark(R,False)
def b_bow_mark_on(R): glow('bowon',(.15,.95,.45),2.4);return _bow_mark(R,True)
reg('bow_mark',112,92,10);reg('bow_mark_on',112,92,10)
def b_arrow_stand(R):                                                          # 矢立て：たるに さした矢の束
    os=[put(K.lathe('br',[(.001,0),(.30,0),(.36,.22),(.37,.42),(.33,.72),(.29,.72),(.30,.60),(.001,.60)],'woodx',n=22),(0,0,0))]+[put(K.lathe('hp',[(r,-.03),(r+.022,0),(r,.03)],'iron',n=22),(0,0,z)) for r,z in((.325,.10),(.372,.42),(.345,.64))]
    for i in range(13):
        a=i*2.4;q=.05+.18*(i/13);h=R.uniform(1.25,1.5);p=V(math.cos(a)*q,math.sin(a)*q,.45);e=V(math.cos(a)*q*1.9+R.uniform(-.05,.05),math.sin(a)*q*1.6,h);os.append(log(p,e,.013,.013,'wood'));d=norm(e-p)
        for w in(0,120,240): os.append(put(box((.085,.006,.19),'limew' if i%3 else 'canvas',(.05,0,-.10),.002),e,K.frame(d,V(math.cos(math.radians(w)),math.sin(math.radians(w)),.1))))
    return os+rubs(R,-.55,-.35,2,(-.1,.1),(.07,.12))
reg('arrow_stand',64,84,8)
# ---------- 城下町
def timber(R,x0,x1,z0,z1,y,n,keep=None):                                       # 木組みの壁（しっくいが はげている）
    os=[];keep=keep or (lambda x,z:True);h=z1-z0;w=(x1-x0)/n
    for i in range(n+1):
        x=x0+i*w
        if keep(x,z0+h*.5): os.append(beam(V(x,y-.06,z0),V(x+R.uniform(-.04,.04),y-.06,z1 if keep(x,z1-.1) else z0+h*.6),.085,R=R))
    for z in(z0,z0+h*.5,z1):
        for i in range(n):
            if keep(x0+(i+.5)*w,z-.05): os.append(beam(V(x0+i*w,y-.05,z),V(x0+(i+1)*w,y-.05,z+R.uniform(-.03,.03)),.075,R=R))
    for i in range(n):
        for j in(0,1):
            a,b=x0+i*w+.05,x0+(i+1)*w-.05;c,d=z0+j*h/2+.05,z0+(j+1)*h/2-.05;m=(a+b)/2
            if keep(m,(c+d)/2) and R.random()<.84:
                N=9;vs=[];fs=[];g=[[R.random()<.08 for _ in range(N)] for _ in range(N)]
                for v in range(N+1):
                    for u in range(N+1): vs.append(V(a+(b-a)*u/N,y+.03+R.uniform(-.008,.008),c+(d-c)*v/N))
                for v in range(N):
                    for u in range(N):
                        if not g[v][u] and keep(a+(b-a)*(u+.5)/N,c+(d-c)*(v+.5)/N): fs.append((v*(N+1)+u,v*(N+1)+u+1,(v+1)*(N+1)+u+1,(v+1)*(N+1)+u))
                if fs: os.append(K.obj('pl',vs,fs,'limew',False))
            if (i+j)%2 and keep(m,(c+d)/2): os.append(beam(V(a,y-.05,c),V(b,y-.05,d),.055,R=R))
    return os
def roof(R,x0,x1,z0,z1,y0,y1,keep):                                            # 板ぶきの屋根（前に ななめ）。穴から たる木が見える
    os=[];n=9;dx=.30
    for i in range(n):
        u=i/n;y=y0+(y1-y0)*u;z=z0+(z1-z0)*u;x=x0+(i%2)*dx*.5
        while x<x1:
            if keep(x+dx/2,u): os.append(put(box((dx-.02,(y1-y0)/n*1.35,.05),'roof',(0,0,0),.01),(x+dx/2,y,z+R.uniform(-.015,.02)),K.Rx(math.degrees(math.atan2(z1-z0,y1-y0))*.93)@K.Rz(R.uniform(-3,3))))
            x+=dx
    for x in np.linspace(x0+.1,x1-.1,int((x1-x0)/.75)+1): q=1. if keep(x,.8) else .42;os.append(beam(V(x,y0+.02,z0-.10),V(x,y0+(y1-y0)*q,z0+(z1-z0)*q-.09),.05,R=R))
    return os
def b_town_house3(R):                                                          # 石の1階に、木組みの2階が せり出す家。屋根は 右が 落ちている
    W=[(-1.75,1.0,.62,.95),(1.55,.95,.66,1.0)];h=holes(W);door=(.0,1.5,.55)
    k=lambda x,z:h(x,z) and not arched(door[0],-1,door[1],door[2],x,z)
    os=wall(R,-2.9,2.9,-.1,2.75,k,0,.5)+arch(R,door[0],door[1],door[2],-.04,.5,.24,9)
    for w in W: os+=[q for q in window(R,*w,-.02)]
    os+=leafs4(R,-.52,-.02,1.9,.12)
    k2=lambda x,z: z<5.2-(max(0,x-1.2)*1.15 if x>1.2 else 0) and not(abs(x+1.3)<.34 and 3.55<z<4.45) and not(abs(x-.55)<.34 and 3.5<z<4.4)
    os+=[beam(V(x,-.55,2.78),V(x,.3,2.78),.08,R=R) for x in np.linspace(-2.9,2.9,8)]+timber(R,-3.05,3.05,2.95,5.1,-.38,6,k2)+[box((6.1,.06,.9),'dark',(0,.25,3.6),.01)]
    os+=roof(R,-3.35,3.3,5.0,7.0,-.75,1.0,lambda x,u:x<.9-.9*u+.5*math.sin(x*5+u*9) or (x>2.1 and u<.16))
    os+=wall(R,1.9,2.75,4.8,7.9,lambda x,z:z<7.6 or x<2.3,.9,.6)+[box((1.0,.75,.12),'stone',(2.3,1.15,7.45),.02)]
    os+=[log(V(-.9,-.42,2.95),V(-.9,-1.0,2.95),.025,.02,'iron'),box((.03,.5,.42),'woodx',(-.9,-.78,2.62),.01)]
    return os+ivy(R,-2.6,4.9,11,3.6,-.5)+ivy(R,2.5,3.3,7,1.7,-.12)+rubs(R,1.1,3.0,10,(-.8,-.2))+[log(V(1.4,-.75,.1),V(3.1,-.45,.35),.07,.06,'wood',R)]+grassline(R,-3.1,-.7)+grassline(R,.7,3.1)
def leafs4(R,x0,x1,h,y): w=(x1-x0)/3;return [put(K.bevel_box('dp',(w-.012,.07,h-.1*abs(i-1)),'woodx',.012),(x0+w*(i+.5),y,h/2)) for i in range(3)]+[box((x1-x0,.04,.07),'rust',((x0+x1)/2,y-.05,h*q),.01) for q in(.25,.72)]
reg('town_house3',340,420,8)
def b_town_house4(R):                                                          # 長屋：屋根はほとんど無く、えんとつと 切妻の壁だけ のこる
    W=[(-3.3,1.0,.6,.9),(-.9,1.0,.6,.9),(3.5,1.0,.6,.9)];h=holes(W)
    def k(x,z):
        if not h(x,z) or arched(-2.1,-1,1.45,.5,x,z) or arched(1.3,-1,1.45,.5,x,z): return False
        t=2.9+.5*math.sin(x*1.7)+.25*math.sin(x*4.1)
        if x<-3.9: t=5.2-abs(x+4.5)*.9
        if 2.0<x<2.9: t=2.0
        return z<t
    os=wall(R,-5.1,5.1,-.1,5.3,k,0,.5)+arch(R,-2.1,1.45,.5,-.04,.5,.22,9)+arch(R,1.3,1.45,.5,-.04,.5,.22,9)
    for w in W: o=window(R,*w,-.02);os+=[q for q in o if q.name[:2]!='wd']
    os+=wall(R,-.3,.75,-.1,6.1,lambda x,z:z<5.7 or x<.3,.75,.7)+[box((1.25,.9,.13),'stone',(.22,1.1,5.45),.02)]+wall(R,-5.1,5.1,-.1,2.6,lambda x,z:z<1.7+.7*math.sin(x*1.3+1),2.3,.4)
    os+=[beam(V(-4.8,-.3,3.2),V(-.2,.5,3.6),.09,R=R),beam(V(-3.2,-.35,2.9),V(-3.9,1.2,4.2),.07,R=R),beam(V(3.,-.45,2.6),V(4.6,-.5,.15),.085,R=R),beam(V(1.9,-.35,.12),V(3.6,-.6,.3),.08,R=R)]+leafs4(R,.95,1.35,1.55,.35)
    return os+ivy(R,-4.5,4.6,12,3.2,-.1)+ivy(R,.1,5.2,7,2.0,.66)+ivy(R,4.7,2.6,10,2.1)+rubs(R,1.9,4.9,16,(-.9,-.2))+grassline(R,-5.2,-2.7)+grassline(R,-1.5,.8)+grassline(R,1.9,5.2)
reg('town_house4',500,320,8)
def b_town_chapel(R):                                                          # 礼拝堂：割れた バラ窓、片方だけ のこる 鐘の塔
    rose=(.25,5.2,1.0);W=[(-1.55,2.0,.62,2.2),(2.05,2.0,.62,2.2)];h=holes(W)
    def k(x,z):
        if not h(x,z) or arched(.25,-1,2.15,.85,x,z) or (x-rose[0])**2+(z-rose[1])**2<rose[2]**2: return False
        g=8.6-abs(x-.25)*1.35;return z<(g if x<1.6 else min(g,5.9+.4*math.sin(x*7)))
    os=wall(R,-2.9,3.4,-.1,8.7,k,0,.6)+arch(R,.25,2.15,.85,-.06,.62,.30,13)+arch(R,.25,2.15,1.2,-.12,.3,.16,17)+arch(R,rose[0],rose[1],rose[2],-.05,.4,.22,22,0,360)
    for w in W: os+=window(R,*w,-.02)
    for i in range(8):
        a=i*math.pi/4+.2
        if i not in(1,2,6): os.append(log(V(rose[0]+math.cos(a)*.22,.15,rose[1]+math.sin(a)*.22),V(rose[0]+math.cos(a)*1.0,.15,rose[1]+math.sin(a)*1.0),.05,.045,'stone'))
    os+=arch(R,rose[0],rose[1],.17,.08,.14,.07,10,0,360)
    for x,z1 in((-3.05,5.4),(3.5,3.9)): os+=wall(R,x-.33,x+.33,-.1,z1,lambda x,z:True,-.45,1.)+[put(box((.8,1.2,.14),'stone',(0,0,0),.02),(x,0,z1+.1),K.Rx(28))]
    os+=wall(R,-5.0,-3.0,-.1,10.2,lambda x,z: not arched(-4.0,7.6,8.9,.52,x,z) and z<10.0-max(0,(-4.2-x))*.9 and h(x,z),.25,.9)+arch(R,-4.0,8.9,.52,.2,.9,.2,9)+[box((2.3,1.2,.16),'stone',(-4.,.6,7.3),.03),box((2.3,1.2,.16),'stone',(-4.,.6,4.0),.03)]
    os+=[put(K.lathe('bell',[(.001,.62),(.10,.60),(.16,.48),(.19,.25),(.25,.08),(.33,0),(.29,0),(.001,.3)],'goldy',n=22),(-4.0,.65,8.05)),beam(V(-4.6,.65,8.78),V(-3.4,.65,8.78),.07,R=R)]+[box((1.1,.05,1.9),'dark',(-4.,1.1,8.4),.01)]
    os+=[box((2.4-.3*i,.9-.22*i,.14),'stone2',(.25,-.35+.1*i,.07+.13*i),.02) for i in range(3)]+leafs4(R,.3,1.02,2.3,.3)
    return os+ivy(R,-4.7,8.9,14,5.5,.12)+ivy(R,2.9,5.2,11,3.4,-.1)+ivy(R,-.6,7.7,7,1.5,-.1)+rubs(R,1.9,4.4,15,(-.9,-.3))+grassline(R,-5.2,-1)+grassline(R,1.5,4.2)
reg('town_chapel',480,560,8)
def b_town_well(R):
    os=wall(R,-.95*math.pi*.5,.95*math.pi*.5,-.05,.95,lambda x,z:True,0,.25,.28,(.3,.5),bend=cyl(0,.82,.1))+[put(K.lathe('rm',[(.60,.0),(.92,.0),(.94,.12),(.60,.12),(.60,0)],'stone',n=26),(0,.1,.92)),put(K.lathe('wt',[(.001,0),(.62,0)],'dark',n=20),(0,.1,.9))]
    for s in(-1,1): os.append(log(V(s*.72,.1,.9),V(s*.72,.1,2.35),.07,.06,'wood',R));os+=[put(box((1.05,.13,.035),'roof',(0,0,0),.008),(s*.47,-.42+.15*j,2.50+R.uniform(-.01,.01)),K.Ry(s*38)) for j in range(8) if not(s>0 and j in(0,1,4))]
    os+=[log(V(-.95,.1,1.85),V(.95,.1,1.85),.055,.055,'wood',R),log(V(0,-.55,2.86),V(0,.75,2.86),.05,.05,'wood',R)];T=Tube();T.limb([V(.1,.06,1.8),V(.1,.06,1.25)],[.018,.018],6);os+=[T.obj('rope'),put(K.lathe('bk',[(.001,0),(.13,0),(.17,.28),(.15,.28),(.12,.04)],'woodx',n=14),(.1,.06,.98))]
    return os+ivy(R,-.55,.9,6,.8,-.72)+rubs(R,-1.1,1.1,6,(-.95,-.7),(.07,.16))+grassline(R,-1.2,1.2,-.85)
reg('town_well',140,160,10)
def wheel(R,c,r,rx=0,rz=0,brk=()):
    os=[];T=Tube();T.limb([V(math.cos(a)*r,0,math.sin(a)*r) for a in np.linspace(0,6.283,26)],[.05]*26,7);os.append(T.obj('wood'));T=Tube();T.limb([V(math.cos(a)*(r+.04),0,math.sin(a)*(r+.04)) for a in np.linspace(0,6.283,26)],[.022]*26,6);os.append(T.obj('rust'))
    os+=[log(V(0,0,0),V(math.cos(a)*r,0,math.sin(a)*r),.035,.03,'wood',R) for i,a in enumerate(np.arange(8)*math.pi/4) if i not in brk]+[put(K.lathe('hb',[(.001,-.12),(.09,-.11),(.10,.11),(.001,.12)],'wood',n=12),(0,0,0),K.Rx(90))];return place(os,c,K.Rx(rx)@K.Rz(rz))
def b_town_cart(R):                                                            # かたむいた荷車と たる・木箱
    os=[];body=[put(K.bevel_box('pk',(2.1,.16,.05),'woodx',.01),(0,-.42+.17*j,0)) for j in range(6)]+[put(K.bevel_box('pk',(2.1,.05,.16),'woodx',.01),(0,y,.12+.19*j)) for y in(-.48,.48) for j in range(2)]+[log(V(1.,y,-.05),V(2.1,y*.7,-.12),.045,.035,'wood',R) for y in(-.3,.3)]
    os+=place(body,(0,0,.78),K.Ry(13));os+=wheel(R,V(-.25,-.62,.50),.50,-4)+wheel(R,V(1.55,-.55,.10),.46,80,10,(2,3))
    for x,y,s,m in((-1.65,-.2,1.,0),(-2.15,.25,.95,8)): os+=[put(K.lathe('br',[(.001,0),(.24,0),(.31,.38),(.24,.76),(.20,.74),(.001,.70)],'woodx',n=18),(x,y,0),K.Ry(m),s)]+[put(K.lathe('hp',[(.262,z),(.285,z),(.285,z+.05),(.262,z+.05)] if z<.5 else [(.262,z),(.285,z),(.28,z+.05),(.262,z+.05)],'rust',n=18),(x,y,0),K.Ry(m),s) for z in(.1,.6)]
    o=[box((.55,.5,.5),'woodx',(0,0,.25),.015)]+[box((.58,.03,.06),'wood',(0,-.26,z),.008) for z in(.04,.46)]+[box((.06,.03,.5),'wood',(x,-.26,.25),.008) for x in(-.26,.26)];os+=place(o,(-1.9,-.72,0),K.Rz(14))
    return os+grassline(R,-2.3,2.2,-.75)
reg('town_cart',230,110,8)
# ---------- 地下：古い坑道と洞くつ
def b_mine_frame(R):                                                           # 坑道の わく（木の柱と はり）。つるした ランプ
    os=[];H=4.55
    for s in(-1,1): os+=[log(V(s*1.55,.2,-.15),V(s*1.38,.2,H),.15,.13,'wood',R),log(V(s*1.50,.9,-.1),V(s*1.36,.9,H),.12,.11,'wood',R),log(V(s*1.42,.16,H-1.1),V(s*.62,.16,H+.02),.075,.07,'wood',R),put(rock(R,.24,'cave'),(s*1.62,-.1,.06))]
    os+=[log(V(-1.95,.18,H+.10),V(1.95,.18,H+.05),.165,.155,'wood',R),log(V(-1.8,.9,H+.1),V(1.8,.9,H+.06),.13,.12,'wood',R)]+[put(K.bevel_box('pk',(.34,1.5,.06),'woodx',.01),(x,.6,H+.26+R.uniform(-.02,.03)),K.Rz(R.uniform(-6,6))) for x in np.arange(-1.7,1.8,.42)]
    for x in(-1.45,1.42): os+=[put(K.lathe('rp',[(.16,-.06),(.18,0),(.16,.06)],'rope',n=12),(x,.2,H-.14))]
    return os
reg('mine_frame',190,236,8)
def b_mine_lamp(R):
    os=[log(V(0,0,1.0),V(0,0,.55),.012,.012,'iron'),put(K.lathe('lc',[(.05,.24),(.15,.15),(.16,.11)],'rust',n=12),(0,0,.32)),put(K.lathe('lb',[(.15,-.10),(.13,-.16),(.001,-.18)],'rust',n=12),(0,0,.32)),put(K.lathe('lf',[(.001,-.09),(.07,-.06),(.06,.05),(.001,.09)],'lamp4',n=12),(0,0,.33))]
    return os+[log(V(math.cos(a)*.14,math.sin(a)*.14,.22),V(math.cos(a)*.14,math.sin(a)*.14,.45),.01,.01,'rust') for a in np.arange(6)*1.047+.3]
reg('mine_lamp',32,56,8)
def b_mine_rail(R):
    os=[];L=224/2/PX
    for x in np.arange(-L+.1,L,.48): os.append(put(K.bevel_box('sl',(.17,1.25,.09),'woodx',.012),(x,-.1,.02),K.Rz(R.uniform(-5,5))))
    for y in(-.45,.28): os.append(box((2*L,.05,.07),'rust',(0,y,.10),.008));os.append(box((2*L,.09,.02),'rust',(0,y,.14),.004))
    return os
reg('mine_rail',224,24,16)
def b_mine_cart(R):
    vs=[];a,b=.62,.86;c,d=.40,.50;z0,z1=.34,1.06
    pts=[V(-a,-c,z0),V(a,-c,z0),V(a,c,z0),V(-a,c,z0),V(-b,-d,z1),V(b,-d,z1),V(b,d,z1),V(-b,d,z1)];o=K.obj('tb',pts,[(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(0,3,2,1)],'rust',False);e=o.modifiers.new('s','SOLIDIFY');e.thickness=.04
    os=[o]+[log(pts[4+i],pts[4+(i+1)%4],.035,.035,'rust') for i in range(4)]+[box((.05,.03,.74),'rust',(x,-.47,.70),.006) for x in(-.35,.35)]+[put(K.lathe('st',[(.001,.03),(.025,.02),(.03,0)],'iron',n=8),(x,-.475+.0,z),K.Rx(90)) for x in(-.55,-.2,.0,.2,.55) for z in(.46,.95)]
    for x in(-.42,.42): os+=[put(K.lathe('wh',[(.001,-.05),(.19,-.05),(.19,.02),(.22,.03),(.22,.06),(.001,.06)],'iron',n=20),(x,y,.24),K.Rx(90)) for y in(-.45,.35)]
    for _ in range(34): os.append(put(rock(R,R.uniform(.09,.20),R.choice(['cave','cave','stone2','ore'])),(R.uniform(-.66,.66),R.uniform(-.34,.34),1.02+R.uniform(0,.18)),K.Rz(R.uniform(0,360))))
    return os
reg('mine_cart',96,80,8)
def b_ore_pile(R):
    os=[]
    for i in range(46): u=R.random()**.7;x=R.gauss(0,.52);h=max(.05,.75*(1-abs(x)/1.25));os.append(put(rock(R,R.uniform(.10,.24),R.choice(['cave','cave','stone2','ore'])),(x,R.uniform(-.35,.5)*(1-h*.5),h*u*.9),K.Rz(R.uniform(0,360))))
    os+=[log(V(.75,-.5,.05),V(1.05,-.1,1.05),.028,.025,'wood',R)];T=Tube();T.limb([V(.72,-.12,.86),V(1.02,-.1,1.07),V(1.36,-.08,.98)],[.015,.04,.012],8);return os+[T.obj('rust')]
reg('ore_pile',130,70,8)
def icicle4(R,x,y,z,l,r,up):
    n=11;q=[(r*(1-i/n)**1.25*(1+.12*math.sin(i*2.3+x*9))+.006,(l*i/n)*(1 if up else -1)) for i in range(n+1)];return put(K.lathe('sc',q,'cave',n=13),(x,y,z),K.Rz(R.uniform(0,360)))
def b_stalactite(R,k=0):
    L=[1.9,3.4][k];W=[1.1,1.9][k];os=[put(rock(R,.30,'cave'),(R.uniform(-W,W)*.9,R.uniform(-.1,.5),.12),None) for _ in range(9)]
    for i in range(int(13+k*8)): x=R.uniform(-W,W);l=L*R.uniform(.3,1)*(1.15-abs(x)/W*.7);os.append(icicle4(R,x,R.uniform(-.3,.6),.1,l,l*.11+.05,False))
    return os
P3.__dict__['b_stalactite2']=b_stalactite2=lambda R:b_stalactite(R,1)
reg('stalactite',120,116,102);reg('stalactite2',200,190,176)
def b_stalagmite(R,k=0):
    W=[.9,1.5][k];os=[put(rock(R,R.uniform(.14,.3),'cave'),(R.uniform(-W,W),R.uniform(-.3,.5),.03)) for _ in range(12)]
    for i in range(int(9+k*6)): x=R.uniform(-W,W)*.9;l=(.9+k*.7)*R.uniform(.25,1)*(1.1-abs(x)/W*.7);os.append(icicle4(R,x,R.uniform(-.25,.6),-.05,l,l*.20+.05,True))
    return os
b_stalagmite2=lambda R:b_stalagmite(R,1)
reg('stalagmite',100,70,10);reg('stalagmite2',160,110,10)
def b_glowshroom(R):
    os=[put(rock(R,R.uniform(.10,.2),'mossd4' if 0 else 'moss'),(R.uniform(-.6,.6),R.uniform(-.2,.2),.0),None,(1,1,.5)[0]) for _ in range(7)]
    for i in range(15): x=R.gauss(0,.33);h=R.uniform(.12,.52);r=h*R.uniform(.28,.46);y=R.uniform(-.25,.25);os+=[log(V(x,y,0),V(x+R.uniform(-.05,.05),y,h),.022,.018,'bone'),put(K.lathe('cp',[(.001,r*.62),(r*.6,r*.5),(r,0),(r*.7,-.01),(.001,.03)],'shroom',n=14),(x,y,h-.01))]
    return os
reg('glowshroom',70,48,6)
def b_cave_crystal(R):
    os=[put(rock(R,R.uniform(.14,.26),'cave'),(R.uniform(-.7,.7),R.uniform(-.1,.3),.03)) for _ in range(9)]
    for i in range(13): a=R.uniform(-.75,.75);l=R.uniform(.35,1.15)*(1-.45*abs(a));r=l*.13;os.append(put(K.lathe('cr',[(r*.8,0),(r,l*.72),(.001,l)],R.choice(['gem','gem','gem2']),n=6),(a*.55,R.uniform(-.15,.25),0),K.Ry(a*48)@K.Rz(R.uniform(0,60))))
    return os
reg('cave_crystal',90,64,8)
def b_root_hang(R):
    T=Tube()
    for i in range(15): x=R.uniform(-.9,.9);l=R.uniform(.6,2.3);p=[V(x,R.uniform(-.2,.5),.15)];[p.append(p[-1]+V(R.gauss(0,.07),R.gauss(0,.03),-l/9)) for _ in range(9)];r=R.uniform(.015,.05);T.limb(p,[r*(1-.85*j/9) for j in range(10)],7);[grow(T,R,p[j],norm(V(R.uniform(-1,1),0,-1)),.25,.009,1,.4,-.1,(1,2),.004) for j in(3,5,7)]
    return [T.obj('bark')]
reg('root_hang',110,120,112)
def b_miner_bones(R):                                                                # 力つきた坑夫の骨と つるはし・ヘルメット
    os=place(skull(R,.95),(-.28,-.05,.42),K.Ry(-18)@K.Rz(25));B=lambda a,b,r=.035: log(a,b,r,r*.85,'bone');os+=[B(V(-.25,0,.36),V(-.12,.1,.10),.045)]
    for i in range(5): T=Tube();z=.34-.045*i;T.limb([V(-.20+.03*i+math.cos(a)*.15,.02+math.sin(a)*.14,z) for a in np.linspace(2.2,6.6,9)],[.014]*9,6);os.append(T.obj('bone'))
    os+=[B(V(-.05,0,.08),V(.38,-.15,.22)),B(V(.38,-.15,.22),V(.74,-.2,.03)),B(V(-.05,.1,.08),V(.42,.1,.10)),B(V(.42,.1,.10),V(.82,.15,.03)),B(V(-.3,-.15,.28),V(-.1,-.35,.06),.026),put(K.lathe('hm',[(.001,.15),(.10,.13),(.15,.03),(.21,0),(.15,.0)],'rust',n=16),(-.72,-.25,.03),K.Ry(12))]
    os+=[log(V(.25,-.55,.03),V(1.1,-.45,.05),.026,.024,'wood',R)];T=Tube();T.limb([V(1.0,-.82,.04),V(1.1,-.46,.10),V(1.15,-.1,.04)],[.012,.036,.012],8);return os+[T.obj('rust')]
reg('miner_bones',120,44,10)
def chest3(R,op):                                                              # 宝箱：古い板に さびた鉄の帯、金の錠前。ふたは かまぼこ形
    W,D,H=.66,.42,.44;os=[];n=4;q=H/n
    for i in range(n): os.append(put(K.bevel_box('pk',(2*W,2*D,q-.008),'woodx',.012),(0,0,q*(i+.5))))
    lid=[];m=9
    for i in range(m):
        a,b=[math.pi*(i+k)/m for k in(0,1)];c=(a+b)/2;lid.append(put(K.bevel_box('ld',(2*W,.30*D*2*.56,.045),'woodx',.01),(0,-math.cos(c)*D*.97,math.sin(c)*.30),K.Rx(-math.degrees(c)+90)))
    for x in(-W+.07,-.24,.24,W-.07):
        os+=[box((.085,2*D+.05,H),'rust',(x,0,H/2),.01)];T=Tube();T.limb([V(x,-math.cos(a)*(D+.015),math.sin(a)*.325) for a in np.linspace(0,math.pi,15)],[.03]*15,6);lid.append(T.obj('rust'))
        os+=[put(K.lathe('st',[(.001,.03),(.022,.018),(.026,0)],'goldy',n=8),(x,-D-.03,z),K.Rx(90)) for z in(.09,.35)]
    os+=[box((2*W+.03,2*D+.06,.06),'goldy',(0,0,z),.01) for z in(.03,H-.03)];lid.append(box((2*W+.03,2*D+.06,.05),'goldy',(0,0,.0),.01))
    for s in(-1,1): lid.append(put(K.lathe('ed',[(.001,0),(.30,0),(.30,.03),(.001,.03)],'woodx',n=24,sy=1.3),(s*(W-.01),0,.0),K.Ry(s*90)))
    lk=[] if op else [box((.20,.05,.22),'goldy',(0,-D-.045,-.03),.02),box((.035,.03,.08),'dark',(0,-D-.075,-.05),.004)]
    if op:
        os+=place(lid,(0,D,H+.02),K.Rx(-82)@K.Rz(0));os=[o for o in os if o];os+=[box((2*W-.08,2*D-.08,.02),'dark',(0,0,H+.001),.004)]
    else: os+=place(lid+lk,(0,0,H+.03))
    return os+[put(rock(R,R.uniform(.04,.08),'stone2'),(x,-D-.02+R.uniform(-.06,.04),.01)) for x in(-W-.05,-.3,W+.04)]
def b_chest(R): return chest3(R,0)
def b_chest_open(R): return chest3(R,1)
reg('chest',80,64,8);reg('chest_open',80,80,8)
def b_canopy(R,k=0):                                                           # 画面の上から 手前に たれる 黒い葉の枝
    T=Tube();b=[];W=256/PX
    for i in range(15):
        x=R.uniform(-W,W);d=V(R.choice([-1,1])*R.uniform(.3,1),0,-R.uniform(.25,1));d=d/d.length if hasattr(d,'length') else norm(d);p=[V(x,0,1.9)];n=R.randint(5,11)
        for _ in range(n): d=norm(d+V(R.gauss(0,.22),0,-.10));p.append(p[-1]+d*.21)
        T.limb(p,[.045*(1-.85*j/n)+.005 for j in range(n+1)],7)
        for j,q in enumerate(p[1:]):
            for _ in range(3): c=q+V(R.gauss(0,.16),R.gauss(0,.1),R.gauss(-.05,.10));r=R.uniform(.07,.2)*(1.25-.6*j/n);b.append((c,(r*1.3,r,r*.7)))
    b+=[(V(R.uniform(-W,W),0,R.uniform(1.35,1.9)),(R.uniform(.15,.5),.3,R.uniform(.08,.28))) for _ in range(46)];return [T.obj(),leaves(R,b,13000,.075)]
b_canopy2=lambda R:b_canopy(random.Random(99),1)
reg('canopy',560,130,48);reg('canopy2',560,130,48)
# ---------- 第2ステージ：巨大な城門の格子・通路・巻き上げ機・壁の照明
GR,GZ=3.25,4.5                                                                 # 門の口の 半分の幅と、アーチの始まる高さ（m）。castle3.py の門の穴と同じ
def b_great_portcullis(R):
    os=[];top=lambda x: GZ+math.sqrt(max(0,(GR+.2)**2-x*x));n=11
    for i in range(n):
        x=(i-(n-1)/2)*(2*GR/(n-1));h=top(x);os.append(put(K.bevel_box('pb',(.17,.15,h-.25),'iron',.02),(x,0,.25+(h-.25)/2)));os.append(put(K.lathe('sp',[(.001,-.34),(.05,-.16),(.12,.02),(.09,.10)],'iron',n=4,a0=45,a1=405),(x,0,.28)))
    for z in np.arange(.75,GZ+GR,.82):
        w=min(GR+.1,math.sqrt(max(0,(GR+.2)**2-max(0,z-GZ)**2)));os.append(box((2*w,.13,.15),'iron',(0,-.10,z),.015))
        for i in range(n):
            x=(i-(n-1)/2)*(2*GR/(n-1))
            if abs(x)<w: os.append(put(K.lathe('st',[(.001,.05),(.045,.03),(.055,0)],'rust' if R.random()<.5 else 'iron',n=8),(x,-.17,z),K.Rx(90)))
    return os
reg('great_portcullis',320,400,20)
def b_gate_passage(R):
    """門のおくの 丸天井の通路。つきあたりは 内がわの扉"""
    os=[box((8.4,.3,8.6),'void',(0,8.2,4.2),0)]+[box((7.4,8,.2),'stone2',(0,4.2,-.12),.02)]
    for y in(1.2,3.6,6.0): os+=arch(R,0,GZ-.2,GR-.25-.05*y,y,.8,.45,19)
    for s in(-1,1): os+=wall(R,s*GR-.35,s*GR+.35,-.1,GZ,lambda x,z:True,1.,6.5,.42)
    for k in range(7): os.append(box((.62,.16,5.4),'woodx',((k-3)*.66,7.9,2.7),.02))
    for z in(1.1,3.,4.7): os.append(box((4.7,.12,.24),'iron',(0,7.75,z),.02))
    light_pt((-1.8,5.2,3.0),50,(1,.45,.14),.2);return os
reg('gate_passage',390,460,20)
def b_gate_winch(R):
    os=[box((2.5,1.3,.18),'woodx',(0,.3,.07),.03)]
    for s in(-1,1): os+=[put(K.bevel_box('wp',(.24,.34,2.0),'wood',.03),(s*1.02,.45,1.1)),log(V(s*1.0,.45,1.3),V(s*1.0,-.35,.1),.09,.08,'wood',R)]
    os+=[put(K.lathe('dr',[(.30,-.9),(.34,-.86),(.34,.86),(.30,.9)],'wood',n=20),(0,.45,1.5),K.Ry(90))]+[put(K.lathe('cn',[(.345,-.05),(.40,0),(.345,.05)],'rust',n=18),(x,.45,1.5),K.Ry(90)) for x in np.arange(-.7,.71,.14)]
    return os+[put(rock(R,.1,'stone2'),(x,-.2,.02)) for x in(-1.3,1.25)]
reg('gate_winch',150,130,8)
def b_winch_wheel(R):
    os=[put(K.lathe('hb',[(.001,-.12),(.16,-.1),(.16,.1),(.001,.12)],'iron',n=14),(0,0,0),K.Rx(90))]
    for k in range(6): a=k*math.pi/3;os.append(log(V(0,0,0),V(math.cos(a)*.95,0,math.sin(a)*.95),.05,.04,'wood',R));os.append(put(K.lathe('kn',[(.001,-.07),(.07,0),(.001,.07)],'wood',n=10),(math.cos(a)*.95,0,math.sin(a)*.95)))
    T=Tube();T.limb([V(math.cos(a)*.66,0,math.sin(a)*.66) for a in np.linspace(0,6.2832,33)],[.05]*33,9);return os+[T.obj('iron')]
reg('winch_wheel',100,100,50)
def b_bridge_head(R):
    """森の終わり：城へ続く 最後の橋の たもと。騎士の像が2つと、右へのびる石の欄干、かかげた火"""
    a,b=-4.3,4.9;os=[]
    for x in np.arange(a+1.6,b,.62):
        for y0,y1 in((-1.5,-.7),(-.7,.1),(.1,.9),(.9,1.7)): os.append(put(box((.60,y1-y0-.02,.2),'stone',(0,0,0),.025),(x+.31+R.uniform(-.02,.02),(y0+y1)/2,-.085+R.uniform(-.012,.008)),K.Rx(R.uniform(-.6,.6))))
    os+=wall(R,a+2.2,b,-.05,1.02,lambda x,z:True,1.65,.42,.33)
    for x in np.arange(a+2.3,b,1.25): os.append(box((1.22,.62,.13),'stone',(x+.6,1.86,1.08),.03))
    for x,k in((a+1.25,1.28),(b-1.5,1.28)):
        os+=place([box((1.5,1.2,1.35),'brick',(0,0,.67),.04),box((1.75,1.4,.2),'stone',(0,0,1.42),.03),box((1.7,1.35,.16),'stone',(0,0,.06),.03)]+statue(R,0,0,1.52,False),(x,1.85,0),None,k)
    x=.35;os+=[log(V(x,1.8,1.1),V(x,1.8,1.65),.05,.05,'iron'),put(K.lathe('cp',[(.05,0),(.15,.12),(.17,.2),(.12,.2)],'iron',n=12),(x,1.8,1.6))];light_pt((x,1.2,2.1),60,(1,.47,.15),.15)
    for _ in range(16): r=R.uniform(.06,.22);os.append(put(rock(R,r,'mossd' if 'mossd' in K.MAT else 'stone2'),(R.uniform(a,a+2.),R.uniform(.9,2.2),r*.3),K.Rz(R.uniform(0,360))))
    for _ in range(46): os.append(put(tuft(R,R.randint(7,14),.09,.06,R.uniform(.18,.42),0,'blade'),(a+abs(R.gauss(0,1.3)),R.uniform(.9,2.3),0)))
    return os
reg('bridge_head',450,300,40)
def b_lamp_door(R):
    """三つの照明の扉：厚い一枚岩に、火のくぼみが三つと、すりへった ほのおの彫り"""
    S=22.45;w,h=2.3,80/S+.1;os=[]
    zs=[0,h*.34,h*.66,h]
    for i in range(3): os.append(put(box((w-R.uniform(0,.12),.55,zs[i+1]-zs[i]-.03),'stone',(0,0,0),.07),(R.uniform(-.03,.03),R.uniform(-.03,.03),(zs[i]+zs[i+1])/2)))
    for x in(-w/2+.13,w/2-.13): os.append(box((.22,.16,h-.1),'stone2',(x,-.31,h/2),.05))
    os.append(box((w-.1,.18,.22),'stone2',(0,-.31,h*.52),.05));os.append(box((w-.1,.18,.2),'stone2',(0,-.31,.16),.05))
    for k in(-1,0,1): x=k*13/S;os+=[put(K.lathe('hl',[(.13,0),(.21,.02),(.23,.10),(.16,.13)],'stone2',n=16),(x,-.30,58/S-.22)),box((.30,.05,.42),'dark',(x,-.285,58/S+.1),.04)]
    for k in range(5): a=-60+k*30;r=.62 if k%2==0 else .42;os.append(put(box((.07,.07,r),'stone2',(0,0,r/2),.03),(0,-.30,.55),K.Ry(a)))
    os.append(put(rock(R,.16,'stone2'),(0,-.32,.55)))
    return os
reg('lamp_door',110,186,8)
P3.__dict__.update({k:v for k,v in globals().items() if k.startswith('b_')})
NAMES=[k[2:] for k in list(globals()) if k.startswith('b_') and not hasattr(M3,k)]
