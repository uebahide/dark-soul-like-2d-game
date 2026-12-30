# よろい・盾・かぶと・くつ・マントを、主人公が着けたときの形で 1つずつ描く。hero_parts.py が読みこんで使う。【装備・錬成担当のファイル】
# R['armor'] などの色は、ゲームの中で装備の tint の色に変わる。下の BONE などの決まった色は そのまま出る。
# 描く場所は hero_rig.py の draw_real が教えてくれる（胴は at(上へ, 前へ)、肩は at(右へ, 下へ)、くつは ひざ K と 足首 F）。
import math
from rig import add, lerp, V
def rp(*c): return tuple(tuple(x) for x in c)
def one(*c): return (c,)*3
BONE=rp((122,100,72),(218,204,168),(252,246,224));LEA=rp((62,38,26),(126,82,50),(190,140,92));DARK=one(26,18,24);GOLD=rp((132,92,34),(222,170,66),(255,236,156));SILV=rp((88,98,122),(178,190,212),(246,250,255));WHT=rp((150,152,172),(224,226,238),(255,255,255));RED=rp((92,16,24),(180,40,44),(240,110,90))
HOT=one(255,112,28);HOTL=one(255,224,120);GRN=rp((36,84,34),(92,164,62),(196,240,140));WOOD=rp((68,42,30),(130,86,54),(188,140,94));VINE=rp((60,40,28),(122,84,54),(196,146,98));PEARL=rp((150,130,160),(232,222,236),(255,255,255));CYAN=one(130,232,255);DGR=rp((14,58,50),(44,132,104),(150,240,196));AMB=rp((128,60,12),(230,140,34),(255,224,130));PUR=rp((60,34,90),(130,86,170),(206,170,240));PALE=rp((110,100,62),(190,182,124),(236,230,180));MIST=rp((130,130,176),(204,204,238),(250,250,255));NAVY=rp((22,20,36),(52,46,72),(104,98,134))
def ln(c,p,q,w,r,**k): c.part([('limb',p,q,w,k.pop('w1',w))],r,**dict(dict(cut=.36),**k))
def path(c,ps,w,r,**k): [ln(c,a,b,w,r,**dict(k)) for a,b in zip(ps,ps[1:])]
def dot(c,p,r,col,**k): c.part([('ell',p,r,r)],col,**dict(dict(cut=.36),**k))
def poly(c,ps,r,**k): c.part([('poly',ps)],r,**dict(dict(cut=.4),**k))
def spike(c,a,b,w,r,**k): ln(c,a,b,w,r,w1=.3,**k)
def crack(c,*ls):
    for l in ls: path(c,l,1.25,HOT)
    for l in ls: c.px(*l[len(l)//2],HOTL[0])
# ================================================================ よろい（胴 chestfn・肩 pauldfn・腰 skirtfn）
def robe_skirt(hem=None,low=6.2,ramp='armor',wide=1.):
    """すその長い服。足の動きに合わせて広がる"""
    def f(c,hip,KF,KB,ground,s,b,R):
        xs=[KF[0],KB[0],hip[0]];x1=max(xs)+2.4*s*wide;x0=min(xs)-2.8*s*wide;y=min(max(KF[1],KB[1])+low*s,ground-2.6*s);y=max(y,hip[1]+9*s);y=min(y,ground-2.*s);r=R[ramp];m=lerp(x0,x1,.5)
        poly(c,[(hip[0]-2.7*b,hip[1]-2.4*s),(hip[0]+2.7*b,hip[1]-2.4*s),(x1-.4*s,lerp(hip[1],y,.62)),(x1+.6*s,y),(lerp(m,x1,.4),y+1.2*s),(m,y-.2*s),(lerp(m,x0,.5),y+1.3*s),(x0-.6*s,y+.1*s),(x0,lerp(hip[1],y,.6))],r,round=.8)
        for t,bi in ((.3,-.2),(.62,-.16)): ln(c,(hip[0]+(t-.5)*3*b,hip[1]+1.5*s),(lerp(x0,x1,t),y),1.1*s,r,bias=bi)
        if hem: hem(c,x0,x1,y,s,R)
    return f
def hem_line(col): return lambda c,x0,x1,y,s,R: path(c,[(x0-.4*s,y-.2*s),(lerp(x0,x1,.25),y+.8*s),(lerp(x0,x1,.5),y-.4*s),(lerp(x0,x1,.72),y+.7*s),(x1+.4*s,y-.3*s)],1.1*s,col)
def leather(c,at,s,b,R):
    path(c,[at(8.6,-2.6),at(5.6,.2),at(3.4,2.6)],1.5*s,LEA,bias=-.12);[c.px(*at(*q),(214,182,126)) for q in ((8,1.4),(6.4,2),(4.8,-1.8))];dot(c,at(2.4,-2.4),1.3*s,LEA)
def leather_p(c,at,s,b,R): ln(c,at(-1.8,.9),at(1.6,.9),.9*s,LEA)
def bonea(c,at,s,b,R):
    [path(c,[at(y,-2.6),at(y-.7,0),at(y,2.7)],.95*s,DARK) for y in (7.3,5.4,3.7)];ln(c,at(8.2,.8),at(3.4,.8),1*s,BONE)
def bone_p(c,at,s,b,R):
    c.part([('ell',at(-.3,-.8),2.7*s,2.3*s),('ell',at(.6,.7),1.7*s,1.3*s)],BONE);dot(c,at(.9,-.5),.62*s,DARK);dot(c,at(-1.1,-.5),.55*s,DARK);spike(c,at(-1.8,-2),at(-4,-4.6),1.5*s,BONE)
def irona(c,at,s,b,R): ln(c,at(8.2,.9),at(3.6,.9),.9*s,DARK);path(c,[at(4.8,-2.4),at(4.3,0),at(4.8,2.6)],.8*s,DARK);[c.px(*at(*q),(224,228,236)) for q in ((7.4,-1.4),(7.2,2.3))]
def iron_p(c,at,s,b,R): path(c,[at(-2.6,.9),at(0,1.6),at(2.4,.9)],.85*s,DARK);c.px(*at(0,-.6),(236,240,248))
def steela(c,at,s,b,R): path(c,[at(8,-1.6),at(6.4,1),at(7.8,2.6)],.95*s,GOLD);ln(c,at(6,1.2),at(3.6,1),.8*s,WHT)
def steel_p(c,at,s,b,R): path(c,[at(-3.1,.7),at(-.4,1.9),at(2.6,.8)],1*s,GOLD);poly(c,[at(-2.4,-2.2),at(-3,-4.4),at(.6,-3.4),at(1,-2)],R['armor'],bias=.1)
def tasset(c,hip,KF,KB,ground,s,b,R):
    for dx,bi in ((-2.4,-.2),(0,-.08),(2.3,.04)): poly(c,[(hip[0]+(dx-1.6)*b,hip[1]-1.6*s),(hip[0]+(dx+1.6)*b,hip[1]-1.6*s),(hip[0]+(dx*1.25+1.5)*b,hip[1]+3.4*s),(hip[0]+dx*1.25*b,hip[1]+4.8*s),(hip[0]+(dx*1.25-1.5)*b,hip[1]+3.4*s)],R['armor'],bias=bi)
def embera(c,at,s,b,R): crack(c,[at(8.6,.2),at(6.6,1.4),at(5.2,-.2),at(3.4,1.2)],[at(6.6,1.4),at(7.4,2.9)],[at(5.2,-.2),at(5.6,-2.4)])
def ember_p(c,at,s,b,R): [spike(c,at(x,-1.6),at(a,o),2*s,R['armor'],bias=.05) for x,a,o in ((-2.4,-5,-5.4),(-.2,-1,-7),(1.8,3.2,-5.4))];crack(c,[at(-2.6,.4),at(-.4,-.4),at(1.6,.8)])
def dragona(c,at,s,b,R):
    for i,y in enumerate((8,6.6,5.2,3.8)): [dot(c,at(y,f+(i%2)*.9),.52*s,one(176,250,214)) for f in (-2,-.2,1.6)]
    dot(c,at(6.6,1.4),1.1*s,AMB)
def dragon_p(c,at,s,b,R): path(c,[at(-3.4,.9),at(-.2,2.2),at(2.9,.9)],1*s,GOLD);path(c,[at(-1.4,-2.2),at(-4.2,-4.4),at(-4.6,-7)],1.7*s,BONE,w1=1.1*s);spike(c,at(1.4,-2.4),at(2.8,-6),1.7*s,BONE)
def craba(c,at,s,b,R): [path(c,[at(y,-2.8),at(y-.8,.4),at(y,2.9)],.9*s,one(92,20,26)) for y in (7,5.2,3.6)]
def crab_p(c,at,s,b,R):
    c.part([('ell',at(-.4,-1),4.3*s,3.4*s)],R['armor'],bias=.05);[spike(c,at(x,-3),at(x*1.5-.4,-6.2),1.5*s,BONE) for x in (-3,-.6,1.8)];path(c,[at(-3.8,.4),at(-.4,1.6),at(3,.4)],.8*s,one(92,20,26));dot(c,at(1,-1.8),.7*s,one(255,214,180))
def pirate(c,at,s,b,R): poly(c,[at(9.2,.4),at(9,2.8),at(3,2.8),at(3,1)],WHT);path(c,[at(9.2,.2),at(3,.8)],.95*s,GOLD);[c.px(*at(y,-1),(255,232,140)) for y in (7.6,5.8,4)]
def pirate_p(c,at,s,b,R): c.part([('ell',at(-.4,-1.4),2.6*s,1.2*s)],GOLD);[ln(c,at(x,-.8),at(x-.2,1.2),.7*s,GOLD) for x in (-2.4,-1,.4,1.6)]
def coat_tail(c,hip,KF,KB,ground,s,b,R):
    x=min(KB[0],KF[0],hip[0]-1*s);poly(c,[(hip[0]-2.9*b,hip[1]-2.4*s),(hip[0]+1.4*b,hip[1]-2.4*s),(hip[0]+.6*b,hip[1]+6*s),(x+1.4*s,hip[1]+13*s),(x-4*s,hip[1]+12*s),(hip[0]-4*b,hip[1]+5*s)],R['armor'],bias=-.06,round=.8);path(c,[(hip[0]+1*b,hip[1]-1.6*s),(hip[0]+.4*b,hip[1]+6*s),(x+1.2*s,hip[1]+12.4*s),(x-3.4*s,hip[1]+11.6*s)],.95*s,GOLD)
def mermail(c,at,s,b,R):
    for i,y in enumerate((8,6.7,5.4,4.1)): [dot(c,at(y,f+(i%2)*.9),.52*s,one(206,250,255)) for f in (-2,-.2,1.6)]
def shell_p(c,at,s,b,R): poly(c,[at(0,2.2),at(-3.8,-.4),at(-3.4,-3),at(-.4,-4.6),at(2.8,-3),at(3.2,-.4)],PEARL);[ln(c,at(0,1.6),at(x,y),.6*s,one(176,112,140)) for x,y in ((-2.6,-2),(-.4,-3.6),(2,-2.2))]
def fin_skirt(c,hip,KF,KB,ground,s,b,R):
    for dx,l,bi in ((-3,6.6,-.16),(-.6,7.4,-.04),(2,6.2,.05)): poly(c,[(hip[0]+(dx-1.6)*b,hip[1]-1.4*s),(hip[0]+(dx+1.8)*b,hip[1]-1.4*s),(hip[0]+(dx+1.6)*b,hip[1]+3.4*s),(hip[0]+(dx-.6)*b,hip[1]+l*s),(hip[0]+(dx-2)*b,hip[1]+3*s)],R['armor'],bias=bi);c.px(hip[0]+(dx-.2)*b,hip[1]+2*s,(206,250,255))
def toada(c,at,s,b,R): poly(c,[at(8.6,.2),at(8.2,3),at(3.4,3),at(3.2,.4)],PALE);[dot(c,at(*q),.75*s,one(206,216,110)) for q in ((7.4,-1.6),(5.2,-2.2),(4.2,-.6))]
def toad_p(c,at,s,b,R): [dot(c,at(*q),r*s,PALE) for q,r in (((-1.8,-1.4),.95),((.6,-2),1.05),((1.4,.2),.8))]
def beetlea(c,at,s,b,R): poly(c,[at(9.6,-2),at(8.6,-5),at(4,-5.6),at(.2,-4),at(-1.2,-2.4),at(3,-1.4)],R['armor'],bias=.05);ln(c,at(9,-2.2),at(.4,-3.4),.8*s,one(8,28,28));ln(c,at(7.4,-4),at(4,-4.4),.9*s,one(190,255,214))
def beetle_p(c,at,s,b,R): c.part([('ell',at(-.4,-1),3.9*s,3.1*s)],R['armor'],bias=.06);ln(c,at(-2.4,-2.4),at(-.4,-3),.9*s,one(200,255,220));path(c,[at(.4,-3.6),at(.9,-6.6),at(3,-8)],1.4*s,NAVY,w1=.8*s)
def thorna(c,at,s,b,R):
    path(c,[at(8.6,-2.4),at(6.6,.4),at(7.2,2.9)],1.15*s,VINE);path(c,[at(3.4,-2.6),at(5,.4),at(4,2.9)],1.15*s,VINE);[spike(c,at(*p),at(*q),1.2*s,VINE,bias=.1) for p,q in (((7.6,-2.6),(9,-5.2)),((4.6,-2.6),(5,-5.4)),((5.6,2.6),(6.6,4.8)))]
def thorn_p(c,at,s,b,R): [spike(c,at(x,-1.4),at(a,o),1.6*s,VINE,bias=.1) for x,a,o in ((-2.2,-5.6,-4),(-.8,-2.6,-7),(1.4,2.8,-6))];path(c,[at(-2.8,.4),at(-.4,-.6),at(2.2,.6)],1*s,VINE);dot(c,at(.4,-.6),1*s,RED)
def silka(c,at,s,b,R): ln(c,at(3,-2.6),at(3,2.7),1.7*s,PUR);path(c,[at(8.8,-.4),at(6.8,1.4),at(8.8,2.8)],.85*s,PUR);ln(c,at(3,-2),at(-2.6,-3.4),1.1*s,PUR)
def silk_p(c,at,s,b,R): poly(c,[at(-3.2,-1.4),at(0,-2.6),at(2.8,-.8),at(3,2),at(.6,1),at(-1.4,2.6),at(-3.2,1)],R['armor'],bias=.08)
def magica(c,at,s,b,R): path(c,[at(9,-.6),at(6.8,1.2),at(9,2.8)],1*s,GOLD);ln(c,at(3,-2.6),at(3,2.7),1.4*s,GOLD);dot(c,at(6.4,1.2),1.2*s,one(214,140,255));c.px(*at(6.8,1.4),(255,255,255))
def magic_p(c,at,s,b,R): poly(c,[at(-3.6,-1),at(-3,-3.6),at(.4,-2.8),at(3,-.6),at(2.6,1.6),at(-.6,1.2),at(-3.6,1.8)],R['armor'],bias=.06);path(c,[at(-3.6,1.4),at(-.6,1.1),at(2.6,1.4)],.9*s,GOLD)
def magic_hem(c,x0,x1,y,s,R): hem_line(GOLD)(c,x0,x1,y,s,R);[c.px(lerp(x0,x1,t),y-d*s,(240,206,255)) for t,d in ((.2,3.4),(.5,5),(.8,3))]
def merobe(c,at,s,b,R): poly(c,[at(8.8,.2),at(8.6,2.8),at(5.6,2.8),at(6,1)],PEARL);ln(c,at(3,-2.6),at(3,2.7),1.3*s,GOLD);dot(c,at(3,2),1.2*s,PEARL)
def mer_hem(c,x0,x1,y,s,R):
    hem_line(PEARL)(c,x0,x1,y,s,R)
    for i,d in enumerate((2,3.5,5)): [c.px(lerp(x0,x1,t+(i%2)*.1),y-d*s,(200,250,255)) for t in (.15,.4,.65,.88)]
def leafs(c,p,a,l,w,r=GRN,**k):
    d=V(a,1);n=(d[1],-d[0]);q=lambda t,u:(p[0]+d[0]*t+n[0]*u,p[1]+d[1]*t+n[1]*u);poly(c,[q(0,0),q(l*.35,w),q(l*.7,w*.7),q(l,0),q(l*.7,-w*.7),q(l*.35,-w)],r,**k)
def leafa(c,at,s,b,R): [leafs(c,at(8.6,f),4,3.6*s,1.3*s,bias=bi) for f,bi in ((-1.6,-.1),(.6,.02),(2.4,.08))];ln(c,at(3,-2.6),at(3,2.7),1.2*s,VINE);dot(c,at(3,1.6),1*s,AMB)
def leaf_p(c,at,s,b,R): [leafs(c,at(x,-1.4),a,5*s,1.7*s,bias=bi) for x,a,bi in ((-1,-60,-.1),(0,-10,0),(1,40,.1))]
def leaf_hem(c,x0,x1,y,s,R):
    for i in range(5): leafs(c,(lerp(x0,x1,i/4),y-3.4*s),(i-2)*8,4.6*s,1.5*s,bias=-.1+.05*i)
def mista(c,at,s,b,R): path(c,[at(9,-.4),at(7,1.2),at(9,2.8)],.95*s,MIST);ln(c,at(3,-2.6),at(3,2.7),1.2*s,MIST)
def mist_p(c,at,s,b,R): path(c,[at(1.6,-2.2),at(-2,-2.6),at(-4.6,-4.6),at(-7.4,-4)],2*s,MIST,w1=1.1*s);poly(c,[at(-3,-1.2),at(0,-2.8),at(2.8,-.8),at(2.6,1.8),at(-.4,1),at(-3,2)],R['armor'],bias=.1)
def mist_hem(c,x0,x1,y,s,R): [path(c,[(lerp(x0,x1,t),y),(lerp(x0,x1,t)-3*s,y+.4*s),(lerp(x0,x1,t)-5.6*s,y-1.2*s)],1.3*s,MIST,w1=.7*s) for t in (.1,.45,.85)]
# ================================================================ 盾（x,y＝まん中、w・h＝半分の幅と高さ）
def B(front,b=0): return b if front else b-.17
def rnd(c,x,y,w,h,r,front,k=1,**kw): c.part([('ell',(x+w*.1,y),w*1.22*k,h*.92*k)],r,bias=B(front,kw.get('bias',0)))
def kitep(x,y,w,h,k=1): return [(x+a*w*k,y+d*h*k) for a,d in ((-.8,-.86),(.15,-1.08),(1.2,-.84),(1.35,0),(.75,.72),(.05,1.14),(-.8,.5),(-1.05,-.2))]
def bone_s(c,x,y,w,h,f,s,R):
    rnd(c,x,y,w,h,R['shield'],f);rnd(c,x,y,w,h,LEA,f,.8,bias=-.1);[spike(c,(x+w*.1,y),(x+w*(.1+1.35*math.sin(a)),y+h*1.05*math.cos(a)),1.5*s,BONE,bias=B(f)) for a in (.6,1.9,2.8,4.1,5.4)]
    c.part([('ell',(x+w*.2,y-h*.1),w*.72,h*.42),('ell',(x+w*.2,y+h*.26),w*.42,h*.24)],BONE,bias=B(f,.05));[dot(c,(x+w*d,y-h*.04),.62*s,DARK) for d in (-.12,.56)]
def hide_s(c,x,y,w,h,f,s,R):
    rnd(c,x,y,w,h,LEA,f,1,bias=-.15);rnd(c,x,y,w,h,R['shield'],f,.82);dot(c,(x+w*.1,y),1.4*s,SILV,bias=B(f));[c.px(x+w*(.1+1.1*math.sin(a)),y+h*.84*math.cos(a),(224,196,140)) for a in (0,.8,1.57,2.3,3.14,3.9,4.7,5.5)]
def iron_s(c,x,y,w,h,f,s,R):
    rnd(c,x,y,w,h,R['shield'],f,1,bias=-.14);rnd(c,x,y,w,h,R['shield'],f,.8,bias=.02);[c.px(x+w*(.1+.95*a),y+h*.7*d,(236,240,248)) for a,d in ((0,1),(0,-1),(1,0),(-1,0))];dot(c,(x+w*.15,y),1.8*s,SILV,bias=B(f,.05))
def steel_s(c,x,y,w,h,f,s,R): poly(c,kitep(x,y,w,h),SILV,bias=B(f));poly(c,kitep(x,y,w,h,.8),R['shield'],bias=B(f));ln(c,(x+w*.15,y-h*.84),(x+w*.1,y+h*.86),1.2*s,GOLD,bias=B(f));ln(c,(x-w*.8,y-h*.22),(x+w*1.05,y-h*.22),1.2*s,GOLD,bias=B(f));dot(c,(x+w*.14,y-h*.22),1.2*s,SILV)
def spirit_s(c,x,y,w,h,f,s,R): rnd(c,x,y,w,h,WHT,f,1.02,bias=-.1);rnd(c,x,y,w,h,R['shield'],f,.82,bias=.04);[dot(c,(x+w*d,y-h*.18),.78*s,one(12,56,64)) for d in (-.22,.55)];dot(c,(x+w*.16,y+h*.3),.95*s,one(12,56,64));[path(c,[(x-w*.9,y+h*d),(x-w*1.6,y+h*(d-.12)),(x-w*2.1,y+h*(d-.34))],1.1*s,MIST,w1=.6*s) for d in (-.4,.4)]
def ember_s(c,x,y,w,h,f,s,R):
    poly(c,[(x+a*w,y+d*h) for a,d in ((-.9,-.7),(-.3,-1.1),(.2,-.8),(.9,-1.2),(1.3,-.4),(1.1,.1),(1.3,.5),(.5,.8),(.1,1.2),(-.5,.7),(-1.1,.3),(-.8,-.1))],R['shield'],bias=B(f));q=lambda a,d:(x+a*w,y+d*h);crack(c,[q(.2,-.8),q(-.1,-.3),q(.4,.1),q(.1,.9)],[q(-.1,-.3),q(-.8,-.5)],[q(.4,.1),q(1.1,-.2)])
def dragon_s(c,x,y,w,h,f,s,R):
    [spike(c,(x+a*w,y-h*.8),(x+e*w,y-h*1.6),1.7*s,BONE,bias=B(f)) for a,e in ((-.5,-1.1),(.9,1.6))];poly(c,kitep(x,y,w,h),GOLD,bias=B(f,-.1));poly(c,kitep(x,y,w,h,.84),R['shield'],bias=B(f));[c.px(x+a*w,y+d*h,(176,250,214)) for a,d in ((-.4,-.5),(.6,-.6),(-.5,.2),(.8,.3),(.1,.6))]
    c.part([('ell',(x+w*.15,y-h*.06),w*.7,h*.26)],AMB,bias=.05);ln(c,(x+w*.18,y-h*.22),(x+w*.18,y+h*.1),.9*s,DARK)
def shell_s(c,x,y,w,h,f,s,R):
    poly(c,[(x+a*w,y+d*h) for a,d in ((.1,1.05),(-.8,.45),(-1.2,-.2),(-.9,-.75),(-.3,-1),(.3,-1.05),(.95,-.85),(1.4,-.3),(1.1,.4))],R['shield'],bias=B(f,.04));[ln(c,(x+w*.1,y+h*.75),(x+w*a,y+h*d),.75*s,one(186,120,148)) for a,d in ((-.85,-.3),(-.3,-.75),(.4,-.8),(1,-.4))];dot(c,(x+w*.1,y+h*.8),1.3*s,GOLD);dot(c,(x+w*.1,y+h*.76),.8*s,PEARL)
def crab_s(c,x,y,w,h,f,s,R):
    for d in (-1,1): path(c,[(x+w*.3,y+h*.6*d),(x+w*1.6,y+h*.85*d),(x+w*2,y+h*.4*d)],1.7*s,R['shield'],bias=B(f),w1=1*s);path(c,[(x-w*.3,y+h*.6*d),(x-w*1.3,y+h*.9*d)],1.4*s,R['shield'],bias=B(f,-.1),w1=.6*s)
    rnd(c,x,y,w,h,R['shield'],f,.92);[path(c,[(x-w*.8,y+h*d),(x+w*.2,y+h*(d+.1)),(x+w*1.1,y+h*d)],.75*s,one(92,20,26)) for d in (-.3,.2)];[dot(c,(x+w*a,y+h*d),.65*s,one(255,204,160)) for a,d in ((-.3,-.55),(.6,-.55),(.15,-.05),(.15,.5))]
def deep_s(c,x,y,w,h,f,s,R): poly(c,kitep(x,y,w,h),R['shield'],bias=B(f,-.14));poly(c,kitep(x,y,w,h,.84),R['shield'],bias=B(f));c.part([('ell',(x+w*.15,y-h*.1),w*.95,h*.4)],WHT,bias=B(f));dot(c,(x+w*.3,y-h*.1),1.6*s,one(40,170,220));dot(c,(x+w*.36,y-h*.1),.75*s,DARK);[c.px(x+w*a,y+h*d,CYAN[0]) for a,d in ((.1,.75),(-.5,.5),(.7,.5))]
def beetle_s(c,x,y,w,h,f,s,R): path(c,[(x+w*.2,y-h*.8),(x+w*.3,y-h*1.35),(x+w*1.1,y-h*1.6)],1.4*s,NAVY,w1=.8*s);path(c,[(x+w*.2,y-h*1.2),(x-w*.7,y-h*1.6)],1.1*s,NAVY,w1=.6*s);rnd(c,x,y,w,h,R['shield'],f,1);ln(c,(x+w*.12,y-h*.8),(x+w*.1,y+h*.86),.85*s,one(8,28,28));ln(c,(x-w*.8,y-h*.46),(x+w*1,y-h*.46),.8*s,GOLD);ln(c,(x+w*.7,y-h*.2),(x+w*.8,y+h*.3),.9*s,one(200,255,220))
def amber_s(c,x,y,w,h,f,s,R):
    q=[(x+a*w,y+d*h) for a,d in ((.15,-1.1),(1.35,-.55),(1.35,.5),(.15,1.05),(-1.05,.5),(-1.05,-.55))];m=(x+w*.15,y);poly(c,q,WOOD,bias=B(f));g=[(lerp(m[0],a,.8),lerp(m[1],d,.82)) for a,d in q];poly(c,g,R['shield'],bias=B(f,.06));poly(c,[m,g[3],g[4],g[5]],R['shield'],bias=B(f,-.14),round=.4);dot(c,(x+w*.1,y),.9*s,one(70,28,10));c.px(x+w*.7,y-h*.5,(255,252,220))
def heart_s(c,x,y,w,h,f,s,R): leafs(c,(x-w*.6,y-h*.7),-150,3.6*s,1.4*s);leafs(c,(x+w*.9,y+h*.6),40,3.6*s,1.4*s);rnd(c,x,y,w,h,WOOD,f,1,bias=-.12);rnd(c,x,y,w,h,R['shield'],f,.82);[ln(c,(x+w*a,y-h*.7),(x+w*a,y+h*.7),.7*s,one(72,36,24)) for a in (-.5,.75)];dot(c,(x+w*.12,y),1.7*s,HOT);dot(c,(x+w*.12,y),.8*s,HOTL)
# ================================================================ かぶと（x,y＝頭のまん中。前は右）
def shell_(c,x,y,s,R): c.part([('ell',(x,y-.3*s),3.9*s,4.2*s),('poly',[(x-3*s,y),(x+3.6*s,y),(x+2.8*s,y+4*s),(x-2.4*s,y+4*s)])],R['helm'])
def skullh(c,h,s,p,R):
    x,y=h;path(c,[(x-2.4*s,y-2.4*s),(x-5.4*s,y-4.4*s),(x-5.8*s,y-8.4*s)],2.3*s,BONE,w1=1.1*s);shell_(c,x,y,s,R);path(c,[(x+1*s,y-3.4*s),(x+3.6*s,y-5.4*s),(x+3.8*s,y-9*s)],2.1*s,BONE,w1=1*s)
    c.part([('ell',(x+2*s,y+.1*s),1.35*s,1.5*s)],DARK,False);c.part([('limb',(x+.6*s,y+3.2*s),(x+3.2*s,y+3*s),.9*s,.9*s)],DARK,False);c.px(x+2.3*s,y+.1*s,(255,190,90))
def pearlc(c,h,s,p,R):
    x,y=h;c.part([('ell',(x,y-.3*s),3.9*s,4.2*s),('poly',[(x-3*s,y),(x+3.6*s,y),(x+2.8*s,y+4*s),(x-2.4*s,y+4*s)])],SILV);c.part([('limb',(x+.6*s,y),(x+3.6*s,y),1.1*s,1.1*s)],DARK,False);c.px(x+2.6*s,y,(255,214,140))
    for dx,l in ((-3.2,4.4),(-.2,6.6),(2.8,4.4)): ln(c,(x+dx*s,y-2.6*s),(x+dx*1.25*s,y-(2.6+l)*s),1.7*s,R['helm'],w1=.8*s)
    ln(c,(x-3.7*s,y-2.6*s),(x+3.6*s,y-2.6*s),1.7*s,R['helm']);[dot(c,(x+dx*1.25*s,y-(3+l)*s),1.15*s,PEARL,bias=.1) for dx,l in ((-3.2,4.4),(-.2,6.6),(2.8,4.4))]
def diver(c,h,s,p,R):
    x,y=h;c.part([('ell',(x-.2*s,y-.2*s),4.7*s,4.8*s)],R['helm']);ln(c,(x-3.4*s,y+4*s),(x+3.4*s,y+4*s),1.7*s,GOLD);c.part([('ell',(x+1.7*s,y),2.7*s,2.9*s)],GOLD);c.part([('ell',(x+2*s,y),1.7*s,1.9*s)],one(60,180,230),False);c.px(x+2.6*s,y-.8*s,(236,255,255))
    path(c,[(x-1.4*s,y-4.4*s),(x-.4*s,y-7.6*s),(x+3.6*s,y-8.6*s),(x+6.2*s,y-6.6*s)],1*s,R['helm']);dot(c,(x+6.4*s,y-5.8*s),1.5*s,one(255,226,120));c.px(x+6.4*s,y-6*s,(255,255,236))
def tricorn(c,h,s,p,R):
    x,y=h;c.part([('ell',(x+.2*s,y+.4*s),3.4*s,3.7*s),('poly',[(x-2.4*s,y),(x+3.4*s,y),(x+2.6*s,y+4*s),(x-2*s,y+4*s)])],SILV);c.part([('limb',(x+.8*s,y+.5*s),(x+3.6*s,y+.5*s),1*s,1*s)],DARK,False);c.px(x+2.6*s,y+.5*s,(255,214,140));path(c,[(x-2.8*s,y-1.2*s),(x-5.6*s,y+.6*s),(x-6.8*s,y+3.4*s)],1.5*s,RED,w1=.8*s);ln(c,(x-3.2*s,y-.6*s),(x+3.4*s,y-.6*s),1.3*s,RED)
    path(c,[(x-1.6*s,y-4*s),(x-4.6*s,y-7.6*s),(x-8.6*s,y-7*s)],2.2*s,WHT,w1=.9*s);poly(c,[(x-7.4*s,y-5.4*s),(x-4.4*s,y-1.6*s),(x+.6*s,y-1.2*s),(x+5*s,y-1.6*s),(x+8*s,y-4.6*s),(x+4*s,y-6.4*s),(x+1*s,y-8.6*s),(x-3*s,y-8*s)],R['helm']);path(c,[(x-7*s,y-5*s),(x-4.2*s,y-1.7*s),(x+.6*s,y-1.3*s),(x+4.8*s,y-1.7*s),(x+7.6*s,y-4.2*s)],.75*s,GOLD);dot(c,(x+1.4*s,y-4.4*s),1.25*s,BONE)
def mushroom(c,h,s,p,R):
    x,y=h;c.part([('ell',(x+.2*s,y+.6*s),3.2*s,3.8*s)],PALE);c.part([('ell',(x+1.6*s,y+.8*s),1.8*s,2.2*s)],DARK,False);c.px(x+1.4*s,y+.6*s,(255,214,140));c.px(x+2.7*s,y+.6*s,(255,214,140));poly(c,[(x-6.6*s,y-.6*s),(x-5.8*s,y-4*s),(x-2.6*s,y-6.8*s),(x+1.6*s,y-7*s),(x+5*s,y-4.6*s),(x+6.4*s,y-1*s),(x+3*s,y-.8*s),(x,y-1.6*s),(x-3.4*s,y-.4*s)],R['helm']);[dot(c,(x+a*s,y+d*s),r*s,WHT) for a,d,r in ((-3.4,-3.4,1),(.4,-5,1.15),(3.6,-3,.85))]
def wreath(c,h,s,p,R):
    x,y=h;c.part([('ell',(x,y-.3*s),3.9*s,4.2*s),('poly',[(x-3*s,y),(x+3.6*s,y),(x+2.8*s,y+4*s),(x-2.4*s,y+4*s)])],WOOD);c.part([('limb',(x+.6*s,y),(x+3.6*s,y),1.1*s,1.1*s)],DARK,False);c.px(x+2.6*s,y,(255,214,140))
    path(c,[(x-2.4*s,y-3*s),(x-4.6*s,y-6*s),(x-4*s,y-8.8*s)],1.6*s,VINE,w1=.8*s);path(c,[(x-4.4*s,y-5.8*s),(x-7*s,y-6.6*s)],1.1*s,VINE,w1=.6*s);path(c,[(x+1.6*s,y-3.4*s),(x+3.2*s,y-6*s),(x+2.6*s,y-9*s)],1.6*s,VINE,w1=.8*s);leafs(c,(x-3.4*s,y-3*s),-80,3.4*s,1.2*s);ln(c,(x-3.6*s,y-2.6*s),(x+3.6*s,y-2.6*s),1.7*s,R['helm']);[dot(c,(x+a*s,y+d*s),1.35*s,R['helm'],bias=.12) for a,d in ((.6,-4),(-4,-9),(2.6,-9.2))]
def hornb(c,h,s,p,R):
    x,y=h;shell_(c,x,y,s,R);path(c,[(x+.4*s,y-3.6*s),(x+1.6*s,y-7.6*s),(x+4.6*s,y-10*s)],2.5*s,R['helm'],w1=1.4*s,bias=.05);path(c,[(x+1.7*s,y-7.8*s),(x+.4*s,y-10.8*s)],1.5*s,R['helm'],w1=.7*s,bias=.05);c.part([('limb',(x+.6*s,y),(x+3.6*s,y),1.2*s,1.2*s)],DARK,False);c.px(x+2.7*s,y,(140,255,170));ln(c,(x-1.6*s,y-3*s),(x-2.8*s,y+.6*s),.9*s,one(200,255,220));path(c,[(x+2.6*s,y+3.4*s),(x+4.8*s,y+3.8*s),(x+4.6*s,y+5.6*s)],1.2*s,NAVY,w1=.6*s)
# ================================================================ くつ（K＝ひざ、F＝足首、n＝前の向き）
def on(K,F,n,s): return lambda t,f:(lerp(K[0],F[0],t)+n[0]*f*s,lerp(K[1],F[1],t)+n[1]*f*s)
def toe(F,s): return lambda a,d:(F[0]+a*s,F[1]+d*s)
def hide_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);ln(c,q(.42,-1.6),q(.42,1.7),1.9*s,LEA,bias=bi+.12);ln(c,q(.8,-1.2),q(.8,1.4),.9*s,LEA,bias=bi-.15)
def wolf_b(c,K,F,n,bi,s,b,R):
    q=on(K,F,n,s);t=toe(F,s);ln(c,q(.34,-1.7),q(.34,1.8),2.6*s,WHT,bias=bi-.1);[spike(c,q(.42,f),q(.72,f*1.15),1.3*s,WHT,bias=bi-.05) for f in (-1.7,0,1.7)];[spike(c,t(a,1),t(a+1.8,1.7),1*s,BONE,bias=bi) for a in (2.8,3.8)]
def silk_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);[ln(c,q(a,-1.5),q(a+.16,1.6),.85*s,PUR,bias=bi) for a in (.34,.62)];spike(c,q(.36,-1.4),q(.62,-4.2),1.1*s,PUR,bias=bi)
def iron_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);[ln(c,q(a,-1.4),q(a,1.7),.75*s,R['boot'],bias=bi+d) for a,d in ((.38,.25),(.5,-.3),(.74,.25))];spike(c,q(.02,1),q(-.06,4.2),2*s,SILV,bias=bi)
def wind_b(c,K,F,n,bi,s,b,R):
    q=on(K,F,n,s);[path(c,[q(.86,-1),q(.6-d*.1,-3.4-d*.3),q(.34-d*.24,-6+d*.7)],1.7*s,WHT,w1=.8*s,bias=bi+.02) for d in (0,1.2)];ln(c,q(.8,-1.3),q(.8,1.5),1*s,GOLD,bias=bi)
def ember_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);t=toe(F,s);[c.px(*v,col) for v,col in ((q(.3,.9),HOT[0]),(q(.46,.1),HOTL[0]),(q(.62,-.5),HOT[0]),(q(.8,.6),HOTL[0]),(t(1.4,.2),HOT[0]),(t(2.8,.9),HOTL[0]))] if bi>-.1 else c.px(*q(.5,.3),HOT[0])
def dragon_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);t=toe(F,s);[spike(c,t(a,.8),t(a+2.3,1.8),1.3*s,BONE,bias=bi) for a in (2.4,3.9)];spike(c,q(.7,-1),q(.5,-4.2),1.5*s,BONE,bias=bi);[c.px(*q(a,f),(176,250,214)) for a,f in ((.3,.9),(.48,-.6),(.62,.9))] if bi>-.1 else None;ln(c,q(.16,-1.5),q(.16,1.8),1*s,GOLD,bias=bi)
def weed_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);[path(c,[q(.78,f),q(.4,f*1.5),q(.06,f*1.9-.5)],1.4*s,GRN,w1=.6*s,bias=bi+j) for f,j in ((-1.4,-.12),(.2,0),(1.6,.08))]
def wave_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);t=toe(F,s);ln(c,q(.2,-1.6),q(.2,1.9),1.6*s,WHT,bias=bi);path(c,[q(.8,-1.4),q(.62,-.2),q(.8,.9),q(.62,2)],1*s,WHT,bias=bi);ln(c,t(.4,.2),t(3.2,.9),.9*s,WHT,bias=bi)
def deep_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);t=toe(F,s);ln(c,t(-1.6,1.4),t(3.8,1.4),1.5*s,GOLD,bias=bi);[ln(c,q(a,-1.5),q(a,1.7),1*s,GOLD,bias=bi) for a in (.3,.68)];c.px(*t(1.6,0),CYAN[0]) if bi>-.1 else None
def toad_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);t=toe(F,s);[ln(c,t(1.4,.6),t(a,d),1.3*s,R['boot'],bias=bi+.05) for a,d in ((5.4,1.7),(4.8,.4))];[dot(c,q(a,f),.75*s,PALE,bias=bi) for a,f in ((.34,.9),(.56,-.8),(.76,.8))]
def leaf_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);[leafs(c,q(.74,0),a,4.6*s,1.4*s,bias=bi+j) for a,j in ((-140,-.1),(180,0),(142,.1))];dot(c,q(.76,.6),.9*s,AMB,bias=bi)
def mist_b(c,K,F,n,bi,s,b,R): q=on(K,F,n,s);t=toe(F,s);ln(c,q(.34,-1.5),q(.34,1.7),1.4*s,MIST,bias=bi);path(c,[t(-.8,.4),t(-3.4,.6),t(-5.4,-.8)],1.8*s,MIST,w1=.8*s,bias=bi)
# ================================================================ マント
def ash_k(c,mid,back,front,ground,s,b,R):
    for i,(m,a) in enumerate(((3,.3),(4,.75),(5,.2),(5,.6),(6,.4),(6,.85))): q=(lerp(back[m][0],front[m][0],a),min(back[m][1],ground-1));c.px(*q,(255,150,50) if i%2 else (255,220,120))
def silk_k(c,mid,back,front,ground,s,b,R):
    L=lambda i,a:(lerp(back[i][0],front[i][0],a),back[i][1]);W=one(255,255,255)
    [path(c,[L(1,a),L(3,a),L(6,a)],.7*s,W) for a in (.2,.75)];[path(c,[L(i,.02),L(i,.5),L(i,.98)],.7*s,W) for i in (3,5)]
def petal_k(c,mid,back,front,ground,s,b,R):
    for i in (6,4,2):
        for a in (.12,.5,.88): x,y=lerp(back[i][0],front[i][0],a),min(back[i][1],ground-1.5*s);d=mid[i];e=mid[i-1];an=math.degrees(math.atan2(d[0]-e[0],d[1]-e[1]));leafs(c,(x-math.sin(math.radians(an))*3*s,y-math.cos(math.radians(an))*3*s),an,5*s,1.9*s,R['cape'],bias=(a-.5)*.3+.05)
A=lambda ch_,pr_,**k: dict(dict(chestfn=ch_,pauldfn=pr_),**k)
# 形の名前（items.gd の form）: PL に足す設定
GEAR={
 'leather_armor':A(leather,leather_p,pauldron=2.1,bulk=.92,skirt=1.35,matte=('armor',)),
 'bone_armor':A(bonea,bone_p,pauldron=1.9,bulk=.94,skirt=1.2,matte=('armor',)),
 'iron_armor':A(irona,iron_p,pauldron=3.1,bulk=1.02),
 'steel_armor':A(steela,steel_p,pauldron=3.5,bulk=1.06,skirtfn=tasset),
 'ember_armor':A(embera,ember_p,pauldron=3.5,bulk=1.1,skirtfn=tasset,matte=('armor',)),
 'dragon_armor':A(dragona,dragon_p,pauldron=3.9,bulk=1.12,skirtfn=tasset),
 'crab_armor':A(craba,crab_p,pauldron=3.6,bulk=1.1,skirtfn=tasset),
 'pirate_coat':A(pirate,pirate_p,pauldron=2.1,bulk=.98,skirtfn=coat_tail,matte=('armor',)),
 'mermaid_mail':A(mermail,shell_p,pauldron=2.4,bulk=1.02,skirtfn=fin_skirt),
 'toad_armor':A(toada,toad_p,pauldron=3.2,bulk=1.06,skirt=1.2,matte=('armor',)),
 'beetle_armor':A(beetlea,beetle_p,pauldron=3.4,bulk=1.1,skirtfn=tasset),
 'thorn_armor':A(thorna,thorn_p,pauldron=2.6,bulk=1.0,skirt=1.1,matte=('armor',)),
 'silk_robe':A(silka,silk_p,pauldron=1.7,bulk=.92,skirtfn=robe_skirt(hem_line(WHT)),matte=('armor',)),
 'magic_robe':A(magica,magic_p,pauldron=1.8,bulk=.94,skirtfn=robe_skirt(magic_hem),matte=('armor',)),
 'mermaid_robe':A(merobe,silk_p,pauldron=1.7,bulk=.92,skirtfn=robe_skirt(mer_hem),matte=('armor',)),
 'leaf_robe':A(leafa,leaf_p,pauldron=1.7,bulk=.92,skirtfn=robe_skirt(leaf_hem,5.4),matte=('armor',)),
 'mist_robe':A(mista,mist_p,pauldron=1.7,bulk=.92,skirtfn=robe_skirt(mist_hem),matte=('armor',)),
 'ash_cape':dict(capeL=23,capeW=9,capefn=ash_k),'silk_cape':dict(capeL=21,capeW=10,capefn=silk_k),'petal_cape':dict(capeL=20,capeW=9,capefn=petal_k),
}
for k,f,z in (('bone',bone_s,1.15),('hide',hide_s,1.1),('iron',iron_s,1.3),('steel',steel_s,1.5),('spirit',spirit_s,1.3),('ember',ember_s,1.35),('dragon',dragon_s,1.45),('shell',shell_s,1.4),('crab',crab_s,1.25),('deep',deep_s,1.45),('beetle',beetle_s,1.35),('amber',amber_s,1.35),('heartwood',heart_s,1.45)): GEAR[k+'_shield']=dict(shield=z,shieldfn=f,**({'matte':('shield',)} if k in ('hide','ember','heartwood','amber') else {}))
for k,f in (('bone_helm',skullh),('pearl_crown',pearlc),('deep_helm',diver),('pirate_hat',tricorn),('spore_hood',mushroom),('amber_crown',wreath),('beetle_helm',hornb)): GEAR[k]=dict(head=f,**({'matte':('helm',)} if k in ('bone_helm','pirate_hat','spore_hood') else {}))
for k,f in dict(hide_shoes=hide_b,wolf_shoes=wolf_b,silk_shoes=silk_b,iron_boots=iron_b,wind_shoes=wind_b,ember_boots=ember_b,dragon_boots=dragon_b,seaweed_shoes=weed_b,wave_boots=wave_b,deep_boots=deep_b,toad_boots=toad_b,leaf_shoes=leaf_b,mist_shoes=mist_b).items(): GEAR[k]=dict(bootfn=f,**({'matte':('boot',)} if k not in ('iron_boots','dragon_boots','deep_boots') else {}))
