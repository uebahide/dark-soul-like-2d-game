"""墓蜘蛛の絵。背中に死人の頭がい骨をくくりつけた、大きな蜘蛛。動かすと assets/sprites/grave_spider.png と sprite_meta.json を書きかえる。
動きは scripts/enemies/spider.gd。描く道具は realistic.py"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G=130,92,82;CX=62
SHELL=(118,96,92);HAIR=(92,74,74);BONE=(250,236,208);BLK=(8,5,8);SILK=(214,216,226)
P=lambda q,r:(q[0],q[1],r)
# x,h=体の位置と高さ、pitch=体のかたむき、f=足先の位置（手前4本・奥4本、体の中心から）、fl=空中（足が地面につかない）、fang=きばの開き、thr=糸でぶら下がる
F0=((30,0),(17,0),(-9,0),(-27,0));B0=((25,0),(11,0),(-15,0),(-32,0))
D=dict(x=0,h=15,pitch=0,f=F0,b=B0,fang=.2,thr=0,flip=0,eye=1,curl=0,ab=0,line=1)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);a=math.radians(p['pitch']);O=(CX+p['x'],G-1-p['h']);sy=-1 if p['flip'] else 1
    T=lambda x,y:(O[0]+x*math.cos(a)-y*sy*math.sin(a),O[1]+x*math.sin(a)+y*sy*math.cos(a))
    if p['thr'] and p['line']: s=T(-24,-2);A.put(SILK,[[P(s,.3),P((s[0]+(CX-s[0])*.3,0),.3)]],drop=0,rad=.6)
    att=((9,1),(6,1.5),(2.5,1.5),(-.5,1))
    def leg(i,far):
        fx,fy=(p['b'] if far else p['f'])[i];o=T(*att[i]);f=(O[0]+fx,(G-1.2-fy) if not p['flip'] else O[1]-fy)
        d=1 if fx>=0 else -1;up=-1
        dx,dy=f[0]-o[0],f[1]-o[1];L=max(1,math.hypot(dx,dy));bend=(13 if not far else 15)*(1-min(.7,max(0,L-26)/40))
        if p['curl']: bend*=.8
        if p['thr'] or p['flip']: k=(o[0]+dx*.62+(4 if dx>0 else -4)*(1 if not far else .6),o[1]+dy*.42)
        else: k=(o[0]+dx*.42,min(o[1],f[1])+(-bend if not p['flip'] else -bend*.2)+abs(dx)*.06)
        m=(f[0]-(f[0]-k[0])*.36,f[1]-(f[1]-k[1])*.42-1.5)
        sh=.5 if far else 1
        A.put(SHELL,[[P(o,1.9),P((o[0]*.45+k[0]*.55,o[1]*.45+k[1]*.55-1),2.1),P(k,1.35)]],shade=sh,blot=.4,blotc=(60,40,46),grit=.12,rad=1.8)
        A.put(SHELL,[[P(k,1.45),P(m,1.05)],[P(m,1.0),P(f,.28)]],shade=sh*.92,blot=.35,blotc=(50,34,40),grit=.12,rad=1.3)
        # 関節の明るいしまと、毛
        for q,r in((k,1.3),(m,.9)): A.tint((236,196,158),.85 if not far else .3,[[P(q,r*.6)]*2],blur=.2)
        for j in range(6):
            t=.12+j*.15;q=(k[0]+(m[0]-k[0])*t,k[1]+(m[1]-k[1])*t) if j%2 else (o[0]+(k[0]-o[0])*t*1.05,o[1]+(k[1]-o[1])*t*1.05)
            A.put(HAIR,[[P(q,.35),P((q[0]+d*1.8*(1 if j%3 else -1),q[1]-2.0),.12)]],shade=sh*.8,drop=0,rad=.6)
    for i in(3,2,1,0): leg(i,True)
    leg(3,False)      # 腹のうしろへ回す（背中の頭がかくれないように）
    # 腹：ふくらんで、しみと毛。うしろに糸いぼ
    ab=p['ab'];C=lambda x,y:T(x,y+ab)
    A.put(SHELL,[[P(C(-24,1),1.3),P(C(-22,0),3.6),P(C(-17,-3.4),8.6),P(C(-12.5,-3.6),9.0),P(C(-7,-1.4),5.4),P(T(-3,0),2.2)]],rad=6,blot=.75,blotc=(56,36,46),grit=.16,lines=.1,ang=20)
    for i in range(26):    # 腹の毛
        t=(i*37%100)/100;an=math.radians(170+t*200);q=C(-14.5+math.cos(an)*9.4,-3+math.sin(an)*8.4);A.put(HAIR,[[P(q,.4),P((q[0]+math.cos(an)*2.4-1,q[1]+math.sin(an)*2.4*sy),.1)]],drop=0,rad=.6,shade=.7+t*.6)
    # 背中にくくりつけた、死人の頭（顔は手前を向く）
    c=C(-14.8,-5.8);S_=lambda x,y:(c[0]+x,c[1]+y*sy)
    A.put(BONE,[[P(S_(-1.6,-1.2),4.7),P(S_(1.2,-1.4),4.7)],[P(S_(-1.3,3.4),2.6),P(S_(1.3,3.4),2.6)]],rad=4,blot=.45,blotc=(110,80,56),drop=.8)
    A.tint(BLK,1,[[P(S_(-2.4,-.1),1.45),P(S_(-2.2,.5),1.25)],[P(S_(2.2,-.1),1.45),P(S_(2.0,.5),1.25)]],blur=.1);A.tint(BLK,.95,polys=[[S_(-.8,3.1),S_(-.1,1.6),S_(.6,3.1)]],blur=.08)
    for i in range(4): A.tint((40,22,20),.9,[[P(S_(-2.1+i*1.35,4.3),.2),P(S_(-2.1+i*1.35,5.8),.18)]],blur=.06)
    A.tint((50,30,28),.8,[[P(S_(1,-5.4),.2),P(S_(.2,-4),.2),P(S_(1.6,-2.8),.16)]],blur=.08)
    for q in(((-9,-4),(0,-6.2),(8,-3)),((-8,3),(0,.6),(8,4)),((-6,-8),(-4.6,0),(-7,7)),((6,-8),(4.6,0),(5,7))): A.put(SILK,[[P(S_(*z),.27) for z in q]],drop=.35,rad=.6,shade=.95)
    # 頭と胸
    A.put(SHELL,[[P(T(-3,0),2.6),P(T(2,-1),4.6),P(T(7,-.4),4.4),P(T(11,.6),3.4)]],rad=3.6,blot=.5,blotc=(56,36,42),grit=.12)
    for i in range(9): q=T(-2+i*1.5,-4.6+abs(i-4)*.3);A.put(HAIR,[[P(q,.4),P((q[0]-1.4,q[1]-2.2*sy),.1)]],drop=0,rad=.6)
    # きば：太い根もとと、黒くて長いつめ
    fa=p['fang']
    for k,far in((1.6,1),(0,0)):
        b=T(12.2-k*.4,2.0);m=T(14.6+fa*2.4-k,3.6-fa*1.4);e=T(13.2+fa*4.4-k,8.6-fa*1.2)
        A.put((134,92,82),[[P(b,1.9),P(m,1.6)]],shade=.6 if far else 1);A.put((70,40,40),[[P(m,1.1),P(((m[0]+e[0])/2+1,(m[1]+e[1])/2),.8),P(e,.2)]],shade=.7 if far else 1.3)
    if fa>.6: e=T(17.4,8.4);A.put((130,190,70),[[P(e,.45),P((e[0],e[1]+2.4),.6)]],drop=0,shade=1.2)
    for i in(2,1,0): leg(i,False)
    im=A.finish((1.0,.98,1.02),.52)
    if p['eye']:   # 目：大きさのちがう赤い目が6つ
        for (x,y),col in(((12.4,-1.6),(255,70,40)),((13.4,-1.2),(255,190,120)),((10.4,-2.8),(220,40,30)),((12.6,-3.4),(200,36,30)),((8.6,-1.4),(170,24,26)),((14.4,.2),(200,36,30))): px(im,T(x,y),col)
    return Image.fromarray(im,'RGBA')
sh=lambda f,o:tuple((x+a,y+b) for (x,y),(a,b) in zip(f,o))
walk=[Q(f=sh(F0,((5,0),(-5,5),(5,0),(-4,5))),b=sh(B0,((-5,5),(5,0),(-5,5),(5,0))),h=15),Q(f=sh(F0,((0,0),(0,7),(0,0),(0,6))),b=sh(B0,((0,7),(0,0),(0,6),(0,0))),h=16),Q(f=sh(F0,((-5,5),(5,0),(-5,5),(5,0))),b=sh(B0,((5,0),(-5,5),(5,0),(-5,5))),h=15),Q(f=sh(F0,((0,7),(0,0),(0,6),(0,0))),b=sh(B0,((0,0),(0,7),(0,0),(0,6))),h=16)]
hang=[Q(thr=1,line=0,h=34,pitch=62,f=((24,22),(27,40),(-22,46),(-20,24)),b=((17,14),(24,52),(-14,56),(-25,34)),fang=.5),Q(thr=1,line=0,h=33,pitch=60,f=((27,20),(29,38),(-24,44),(-22,21)),b=((20,12),(26,50),(-16,55),(-27,32)),fang=.9)]
rear=[Q(pitch=-24,h=19,f=((30,34),(26,24),(-6,0),(-26,0)),b=((26,40),(20,30),(-12,0),(-32,0)),fang=1),Q(pitch=-28,h=20,f=((28,38),(25,28),(-6,0),(-26,0)),b=((24,44),(18,33),(-12,0),(-32,0)),fang=1)]
stab=[Q(pitch=8,h=14,x=6,f=((40,0),(30,0),(-14,0),(-34,0)),b=((36,2),(24,0),(-20,0),(-38,0)),fang=1)]
spit=[Q(pitch=-10,h=17,ab=-2,fang=1),Q(pitch=6,h=13,fang=.9)]
flip=[Q(flip=1,h=10,f=((26,16),(13,25),(-6,25),(-19,18)),b=((21,22),(8,28),(-11,26),(-23,14)),fang=.8),Q(flip=1,h=10,f=((22,21),(16,22),(-9,22),(-15,22)),b=((24,17),(5,25),(-7,28),(-25,18)),fang=.5)]

idle=[Q(),Q(h=14.4,fang=.35),Q(h=14,fang=.6),Q(h=14.4,fang=.35)]
R_=lambda **k:dict(rear[0],**k)
attack=[Q(pitch=-10,h=17,fang=.6),rear[0],rear[1],rear[0],rear[1],rear[1],stab[0],stab[0],Q(pitch=4,h=14,x=3,fang=.4),Q()]
land=[Q(h=8,pitch=6,fang=.8,f=sh(F0,((5,0),(4,0),(-4,0),(-6,0))),b=sh(B0,((6,0),(4,0),(-4,0),(-5,0)))),Q(h=11,fang=.4)]
hurt=[Q(pitch=-14,h=16,x=-3,fang=.9,f=sh(F0,((-4,10),(-2,6),(0,0),(0,0))),b=sh(B0,((-3,12),(0,4),(0,0),(0,0)))),Q(h=13,x=-1,fang=.4)]
c1=dict(flip=1,h=10,fang=.3)
death=[flip[0],flip[1],Q(**c1,f=((16,16),(9,20),(-3,20),(-11,15)),b=((12,18),(6,20),(-5,20),(-12,13))),Q(**dict(c1,h=9.4),f=((9,13),(6,15),(1,15),(-4,12)),b=((8,14),(4,16),(0,15),(-5,11)),eye=0)]
ANIMS=dict(idle=(4,1,idle),walk=(22,1,tween(walk)),hang=(5,1,hang),land=(9,0,land),attack=(10,0,attack),spit=(8,0,[Q(pitch=-6,h=16,fang=.7),spit[0],spit[0],spit[0],spit[1],spit[1],Q()]),flip=(9,1,tween(flip)),hurt=(9,0,hurt),death=(8,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'grave_spider',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__': save()
