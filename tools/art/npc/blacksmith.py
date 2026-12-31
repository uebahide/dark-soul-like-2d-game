"""錬成所の鍛冶屋。はげ頭に あみこんだ長いひげの、がっしりした老職人。革の前かけで、まっ赤な剣を金床の上で打つ。【ステージ担当のファイル】
使い方：python3 tools/art/npc/blacksmith.py  →  assets/sprites/blacksmith.png（idle 12コマ、右向き。金床もいっしょの絵）。見るだけ：blacksmith.py /tmp/x.png"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(HERE,'..','monsters'))
import os;os.environ.setdefault("HD","1")      # まだ1倍の絵のまま
from realistic import *
W,H,G,CX=100,84,80,32
SKIN=(178,120,92);SOOT=(74,46,42);SHIRT=(104,92,84);SHIRTD=(56,46,46);LEA=(118,72,44);LEAD=(56,32,24);PANT=(62,56,64);BOOT=(62,42,34);IRON=(112,112,124);IROND=(62,62,74);RUST=(96,58,40);BEARD=(186,176,166);BEARDD=(104,88,84);WOOD=(112,78,50);WOODD=(56,36,26);BRASS=(190,146,74);BLK=(18,12,16);HOT=(255,120,34);YEL=(255,226,130)
P=lambda q,r:(q[0],q[1],r)
mid=lambda a,b,t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def fig(u,br=0,spark=-1,heat=1.):
    """u＝槌を上げた量（0＝打った所、1＝頭の上）、br＝息、spark＝火花のたってからのコマ"""
    A=Parts(W,H);x=CX;ln=(1-u)*3.2-1;y=lambda v:G-v+br*(v/50.)
    T=lambda a,v:(x+a+ln*(v-18)/20.,y(v)+(1-u)*1.4*(v-18)/30.)      # 腰から上は、打つとき前へかたむく
    K=lambda c,t=(),p=(),sh=1,**k:A.put(c,t,p,shade=sh,**dict(dict(rad=2.6,blot=.45,drop=.45),**k))
    ax,at=67,G-19                                                     # 金床の まん中と、上の面
    # 金床と 丸太の台
    K(WOOD,p=[[(ax-9,G-10),(ax+9,G-10),(ax+10,G-.5),(ax-10,G-.5)]],rad=4,lines=.3,ang=88,blotc=WOODD)
    K(IROND,[[P((ax-9.4,G-7.6),.9),P((ax,G-6.8),1),P((ax+9.4,G-7.6),.9)]],rad=.8,blotc=RUST)
    K(IROND,p=[[(ax-8,G-9.6),(ax-5.4,G-12),(ax-4,G-15),(ax+4,G-15),(ax+5.4,G-12),(ax+8,G-9.6)]],rad=2,blotc=BLK)
    K(IRON,p=[[(ax-9,at),(ax+8,at),(ax+17,at+1),(ax+9,at+4.6),(ax+6,at+5.4),(ax-9,at+5)]],rad=2,blot=.3,blotc=IROND);A.tint((226,224,232),.7,[[P((ax-8.6,at+.5),.5),P((ax+8,at+.5),.5)]],blur=.2)
    # おくの足と手前の足
    for (hx,kx,ky,fx,s) in ((4,9,10,8,.6),(-4,-5,11,-8,1)):
        K(PANT,[[P(T(hx,20),5.4),P((x+kx,y(ky)),4.6),P((x+fx,G-5),3.6)]],sh=s*.95,blotc=BLK);K(BOOT,[[P((x+fx,G-7),3.8),P((x+fx,G-3.4),3.2),P((x+fx+5,G-2.2),2.2)]],sh=s,blotc=BLK);K(LEAD,[[P((x+fx-3.4,G-8),1),P((x+fx+3.6,G-8),1)]],sh=s,rad=.8)
    # おくの うで：火ばさみで 剣をおさえる
    s2=T(7,37);h2=(x+22,at-1.6);e2=ik(s2,h2,11.5,11,1);K(SKIN,[[P(s2,4.6),P(e2,3.8)],[P(e2,3.8),P(mid(e2,h2,.35),4),P(h2,2.5)]],sh=.66,blotc=SOOT)
    for d in(-.8,.8): K(IROND,[[P((h2[0]-3,h2[1]-d*1.6),.7),P((h2[0]+4,h2[1]+d*.6),.7),P((ax-9,at-1.6+d*.5),.7)]],rad=.6,sh=.9)
    # まっ赤な剣
    K((150,60,36),p=[[(ax-10,at-3),(ax+10,at-2.8),(ax+16,at-1.4),(ax+10,at-.2),(ax-10,at-.2)]],rad=1,blot=0)
    A.tint(HOT,.95*heat,[[P((ax-6,at-1.6),1.8),P((ax+12,at-1.5),1.5)]],blur=.6);A.tint(YEL,.95*heat,[[P((ax-3,at-1.8),.9),P((ax+8,at-1.7),.9)]],blur=.5)
    # 胴（シャツ・たる のような胸と腹）
    K(SHIRT,[[P(T(1,20),8.4),P(T(1.6,27),9.6),P(T(0,35),9),P(T(-1,40),6)]],rad=7,blotc=SHIRTD)
    for a in(-6,-3): A.tint(SHIRTD,.7,[[P(T(a,38),.4),P(T(a-1.6,30),.8),P(T(a-1,22),.5)]],blur=.5)
    # 革の前かけ
    K(LEA,p=[[T(1,37),T(8.4,36.4),T(11.4,28),T(10.6,20),(x+12,y(9)),(x+4,y(6.4)),(x-4,y(8)),T(-6.6,20),T(-4,28)]],rad=3.2,lines=.12,ang=86,blotc=LEAD)
    K(LEAD,[[P(T(1.4,37),1),P(T(-1,42),1)]],rad=.8);K(LEAD,[[P(T(-9,20.6),1.4),P(T(1,19),1.5),P(T(10.8,20.6),1.4)]],rad=1);K(BRASS,p=[[T(5,21.4),T(8.6,21.6),T(8.6,17.8),T(5,17.6)]],rad=.9)
    K(LEAD,p=[[T(-3,16),T(2.6,15.6),(x+3,y(10)),(x-3,y(10.4))]],rad=1,sh=.9)
    for a,l in((-2,5),(.6,4)): K(IRON,[[P(T(a,15.4),.6),P(T(a-.4,15.4+l),.7)]],rad=.6)
    for q in((4,31),(9,24),(1,24),(6,12)): A.tint(BLK,.55,[[P(T(*q),1.4)]*2],blur=.6)
    sw=(1-u)*1.4;o=T(6.4,45.4);t=u*u*(3-2*u)
    def head():
        # 頭
        o=T(6.4,45.4);K(SKIN,[[P(T(1,41),4.6),P((o[0]-1,o[1]+2),4.4)]],sh=.85,blotc=SOOT)
        K(SKIN,[[P((o[0]-.8,o[1]-1.6),6),P((o[0]+1,o[1]+1.4),5)]],rad=5,blotc=SOOT,blot=.25);A.tint((250,214,180),.55,[[P((o[0]-1.4,o[1]-5.6),1.4),P((o[0]+1.4,o[1]-5.4),1)]],blur=.6)
        K(SKIN,[[P((o[0]+4.4,o[1]-.8),1.2),P((o[0]+6.6,o[1]+1),1.5)]],rad=1.2,blot=.2,blotc=(150,60,50));K(SKIN,[[P((o[0]-3,o[1]-.6),1.5),P((o[0]-3,o[1]+.8),1.2)]],rad=1,blotc=SOOT)
        A.tint(SOOT,.8,[[P((o[0]+2,o[1]-1),1),P((o[0]+5,o[1]-.9),.8)]],blur=.3);A.put(BLK,[[P((o[0]+3.4,o[1]-.7),.55)]*2],rad=.5,drop=0)
        K(BEARD,[[P((o[0]+1.2,o[1]-2.6),.6),P((o[0]+3.4,o[1]-3),.95),P((o[0]+5.4,o[1]-2),.5)]],rad=.8,blot=.2,blotc=BEARDD)
        sw=(1-u)*1.4
        for a,b,l,r in((-2.6,1.6,7,1.7),(-.4,3,10,2.2),(4.6,3,9,1.7),(2,3.4,13,2.6)): K(BEARD,[[P((o[0]+a,o[1]+b),r),P((o[0]+a+.8+sw*.4,o[1]+b+l*.5),r*1.15),P((o[0]+a*.5+1.6+sw,o[1]+b+l),.6)]],rad=1.6,blotc=BEARDD,lines=.24,ang=84,drop=.35)
        K(BEARD,[[P((o[0]+1.2,o[1]+3.4),1),P((o[0]+4.6,o[1]+2.4),1.3),P((o[0]+7.4,o[1]+4.2),.5)]],rad=1,blot=.2,blotc=BEARDD);K(BRASS,[[P((o[0]+1.2+sw*.8,o[1]+13.4),1.2),P((o[0]+4+sw*.8,o[1]+13.2),1.2)]],rad=.8);K(BEARD,[[P((o[0]+2.8+sw,o[1]+14.6),1.3),P((o[0]+3.2+sw*1.3,o[1]+18),.6)]],rad=1,blotc=BEARDD)
        K(LEAD,[[P((o[0]-6.4,o[1]-2.4),.8),P((o[0]-1,o[1]-3.6),.8),P((o[0]+5,o[1]-3.8),.7)]],rad=.6)        # ひたいの革ひも
    def arm():
        # 手前の うでと槌
        s1=T(-3,37.6);t=u*u*(3-2*u);an=math.radians(24-t*142);h1=(s1[0]+12+math.cos(an)*13.4-t*21,s1[1]-1+math.sin(an)*17+(1-t)*3.4)
        e1=ik(s1,h1,11.6,11.4,1);K(SHIRT,[[P(s1,6),P(mid(s1,e1,.45),5.4)]],rad=4,blotc=SHIRTD);K(SKIN,[[P(mid(s1,e1,.42),4.7),P(e1,4.2)]],rad=3.4,blotc=SOOT,blot=.3);K(SKIN,[[P(e1,4.1),P(mid(e1,h1,.35),4.5),P(h1,2.7)]],rad=3.4,blotc=SOOT,blot=.3)
        q=mid(s1,e1,.44);nx,ny=-(e1[1]-s1[1])/11.6,(e1[0]-s1[0])/11.6;K((134,120,108),[[P((q[0]-nx*4.4,q[1]-ny*4.4),1.1),P((q[0]+nx*4.4,q[1]+ny*4.4),1.1)]],rad=1,blot=.3,blotc=SHIRTD);K(LEA,[[P(mid(e1,h1,.6),4),P(mid(e1,h1,.9),3.3)]],rad=2,blotc=LEAD)
        d=math.radians(8-t*112);X=lambda a,b:(h1[0]+a*math.cos(d)-b*math.sin(d),h1[1]+a*math.sin(d)+b*math.cos(d))
        K(WOOD,[[P(X(-5,0),1.1),P(X(17,0),1.1)]],rad=1,blotc=WOODD);K(IRON,p=[[X(14,-5.4),X(20.4,-5.4),X(21,-3),X(21,4),X(20.4,6.6),X(14,6.6),X(13.4,3),X(13.4,-3)]],rad=2.2,blotc=IROND,blot=.4);A.tint((230,228,236),.6,[[P(X(14.6,-5),.5),P(X(20,-5),.5)]],blur=.2)
        K(SKIN,[[P(X(-1.6,.4),2.5),P(X(1.6,.4),2.4)]],rad=1.8,blotc=SOOT)
    for f in ((arm,head) if t>.3 else (head,arm)): f()       # 槌を上げたときは、顔がかくれないように うでを先に描く
    # 火の明かり（剣から）
    A.tint(HOT,.22,[[P(T(9,36),2),P(T(12,26),2),P((x+11,y(12)),2)]],blur=2.4)
    im=A.finish((1.03,.99,.97),lift=.78);r=np.random.RandomState(int(spark*7)+11)
    if spark>=0:
        for i in range(int(20-spark*4)):
            a=r.uniform(math.pi*1.02,math.pi*1.98);l=(4+spark*5)*r.uniform(.5,1.6);px(im,(ax+3+math.cos(a)*l*1.3,at-2+math.sin(a)*l+spark*spark*.7),[YEL,HOT,(255,250,220)][i%3])
    return Image.fromarray(im,'RGBA')
def anims():
    U=[(.0,0,.8,0),(.1,1,.95,.1),(.16,2,1,.3),(.2,-1,.95,.5),(.24,-1,.9,.7),(.4,-1,.9,.4),(.62,-1,.88,.0),(.82,-1,.86,-.3),(.95,-1,.85,-.5),(1,-1,.85,-.5),(.98,-1,.85,-.4),(.55,-1,.85,-.1)]
    return dict(idle=(10,True,[fig(u,b,s,h) for u,s,h,b in U]))
if __name__=='__main__':
    if len(sys.argv)>1:
        fr=[fig(0,0,0),fig(.24,.6),fig(.62),fig(1,-.5)];o=Image.new('RGBA',(W*5*2,H*5*2),(58,44,44,255))
        for i,f in enumerate(fr): f=preview(f,5);o.paste(f,(i%2*W*5,i//2*H*5),f)
        o.save(sys.argv[1])
    else: sheet(os.path.join(HERE,'..','..','..'),'blacksmith',anims())
