"""錬成所の魔導士。深いフードの老いた魔法使い。胸に古い魔法の本をくさりで下げ、氷と火の宿った水晶の杖をつく。【装備・錬成担当のファイル】
使い方：python3 tools/art/npc/mage.py  →  assets/sprites/mage.png（68×75、8列。idle 8コマ・grow 8コマ）。見るだけ：mage.py /tmp/x.png
描き方の道具は tools/art/monsters/realistic.py。右向きに描く。動かすのは scripts/world/mage.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,os.path.join(HERE,'..','monsters'))
import os;os.environ.setdefault("HD","1")      # まだ1倍の絵のまま
from realistic import *
W,H,G,CX=96,106,101,42       # 絵を描くときの紙の大きさ
K=.71                        # できあがりの大きさ（主人公とならぶ背たけ。2026-12-30「デカすぎ」と言われて小さくした）
w,h=round(W*K),round(H*K)    # 1コマの大きさ。scripts/world/mage.gd の SIZE と同じ
ROBE=(62,52,98);ROBED=(30,24,54);INNER=(34,28,44);TRIM=(176,138,70);TRIMD=(92,62,30);SKIN=(150,128,118);HAIR=(196,192,200);HAIRD=(110,106,124);WOOD=(96,68,48);WOODD=(46,30,24);BLK=(6,5,12);CRY=(110,170,255);CRYL=(225,240,255);VIO=(170,110,255);BOOK=(120,52,40);BOOKD=(56,22,20);PAGE=(214,198,160);IRON=(120,118,130)
P=lambda q,r:(q[0],q[1],r)
_sc=lambda t:[[tuple(v*K for v in q) for q in u] for u in t]
class Small(Parts):          # 書いた数を ぜんぶ K 倍して描く
    def put(A,base,tubes=(),polys=(),rad=3,**k): super().put(base,[[(a*K,b*K,max(r*K,.42)) for a,b,r in t] for t in tubes],_sc(polys),rad=max(rad*K,.5),**k)
    def tint(A,c,k,tubes=(),blur=.6,**o): super().tint(c,k,_sc(tubes),blur=blur*K,**o)
def fig(b,sw,glow,up,ph):
    """b＝呼吸で下がる量、sw＝すその ゆれ、glow＝水晶の光、up＝杖を上げる量（0〜1）、ph＝浮かぶ光の位置"""
    A=Small(w,h);y=lambda v:G-v+b*(v/60.);x=CX
    R=lambda t=(),p=(),sh=1,**k:A.put(ROBE,t,p,shade=sh,**dict(dict(rad=3.4,blot=.6,blotc=ROBED,lines=.1,ang=88,drop=.45),**k))
    # おくの そで（左手は本をささえる）
    R([[P((x+5,y(43)),5),P((x+12,y(35)),5.4),P((x+14,y(28)),5)]],sh=.62)
    # すその長いローブ
    hem=[(x-19+sw,G-1),(x-15+sw*.7,G-.5),(x-9+sw*.5,G-2),(x-3+sw*.4,G-.5),(x+3+sw*.3,G-2),(x+9+sw*.4,G-.5),(x+15+sw*.5,G-1.5)]
    R(p=[[(x-8,y(48)),(x+7,y(48)),(x+11,y(36)),(x+11,y(22)),(x+14+sw*.3,y(8))]+hem[::-1]+[(x-16+sw*.6,y(10)),(x-12,y(24)),(x-12,y(38))]],rad=5)
    for k,(u,v) in enumerate(((-9,-13),(-4,-6),(3,2),(8,9))):   # 布の おりめ
        A.tint(ROBED,.85,[[P((x+u*.7,y(30)),.5),P((x+u,y(16)),1),P((x+v+sw*.5,G-2),1.5)]],blur=.7)
        A.tint((112,98,160),.45,[[P((x+u*.7+2,y(28)),.4),P((x+u+2.4,y(15)),.6),P((x+v+3+sw*.5,G-3),.8)]],blur=.5)
    # 前の あわせめと、金のふち
    A.put(INNER,polys=[[(x+1,y(40)),(x+6,y(40)),(x+10+sw*.3,G-1.5),(x+2+sw*.3,G-1)]],rad=1.6,shade=.8,drop=.3)
    for q in ([(x+1,y(40)),(x+1.6,y(20)),(x+1.6+sw*.3,G-1.4)],[(x+6,y(40)),(x+8.4,y(20)),(x+10.4+sw*.3,G-1.6)]): A.put(TRIM,[[P(k,.8) for k in q]],rad=.7,blot=.5,blotc=TRIMD,drop=.3)
    A.put(TRIM,[[P((q[0],q[1]-1.6),.75) for q in hem]],rad=.7,blot=.6,blotc=TRIMD,drop=.2)
    # 帯と、下げた びん・かぎ
    A.put(WOODD,[[P((x-11.4,y(27)),1.5),P((x,y(25)),1.7),P((x+10.6,y(27)),1.5)]],rad=1.2);A.put(TRIM,[[P((x+4,y(25.4)),1.9)]*2],rad=1.2,drop=.4)
    for u,c in ((-8,(90,200,150)),(-4,(230,110,70))): A.put(IRON,[[P((x+u,y(24)),.5),P((x+u+sw*.1,y(21)),.5)]],rad=.5);A.put(c,[[P((x+u+sw*.1,y(19.4)),1.5)]*2],rad=1.2);A.tint((255,255,255),.6,[[P((x+u-.5,y(20)),.4)]*2],blur=.1)
    # 本（くさりで首から下げ、左手でささえる）
    bx,by=x+13,y(27);A.put(IRON,[[P((x+3,y(44)),.5),P((x+8,y(37)),.5),P((bx-2,by-4.6),.5)]],rad=.5)
    Bk=lambda u,v:(bx+u*.97+v*.2,by-u*.2+v*.97)
    A.put(PAGE,polys=[[Bk(-5,-5.4),Bk(6.4,-5.4),Bk(6.4,5.6),Bk(-5,5.6)]],rad=.8);A.put(BOOK,polys=[[Bk(-6,-6),Bk(5,-6),Bk(5,5.2),Bk(-6,5.2)]],rad=1.2,blot=.6,blotc=BOOKD)
    for q in ((-5.2,-5.2),(4.2,-5.2),(4.2,4.4),(-5.2,4.4)): A.put(TRIM,[[P(Bk(*q),1)]*2],rad=.8,drop=.2)
    A.tint(CRY,.9*glow,[[P(Bk(-.5+2.6*math.cos(t),-.4+2.6*math.sin(t)),.5) for t in np.linspace(0,6.28,10)]],blur=.25);A.tint(CRYL,.9*glow,[[P(Bk(-.5,-.4),.6)]*2],blur=.3)
    A.put(SKIN,[[P(Bk(1,6),1.6),P(Bk(4,5),1.5)]],rad=1.2,shade=.9)
    for u in (0,1.8,3.6): A.put(SKIN,[[P(Bk(u,5.6),.7),P(Bk(u+.3,3.4),.6)]],rad=.6,drop=.3)
    # 肩かけ
    R(p=[[(x-6,y(51)),(x+6,y(51)),(x+12,y(43)),(x+10,y(36)),(x+2,y(33.5)),(x-9,y(34)),(x-14,y(37)),(x-12,y(45))]],rad=4,sh=1.08);A.put(TRIM,[[P((x-13.6,y(37)),.8),P((x-8,y(34.2)),.8),P((x+2,y(33.6)),.8),P((x+10,y(36)),.8)]],rad=.7,blot=.5,blotc=TRIMD)
    # 頭：フードの中は まっ暗。目だけ光り、長いひげ
    hx,hy=x+3,y(53)
    A.put(BLK,polys=[[(hx-4,hy-8),(hx+5,hy-7),(hx+7,hy),(hx+5,hy+7),(hx-3,hy+7)]],rad=1,drop=0)
    A.put(SKIN,polys=[[(hx+2,hy-3),(hx+5.4,hy-2.6),(hx+7.4,hy+1.6),(hx+5.4,hy+3.2),(hx+1,hy+4)]],rad=1.6,shade=.6,blot=.6,blotc=(70,50,60))
    A.tint(BLK,.75,[[P((hx+1,hy-2.6),1.6),P((hx+6,hy-2.2),1.4)]],blur=.7)
    for u in (2.4,5.4): A.tint(CRY,.95,[[P((hx+u,hy-1.4),1)]*2],blur=.45);A.tint(CRYL,1,[[P((hx+u,hy-1.4),.5)]*2],blur=.12)
    s=sw*.35
    for k,(u,v,l,r) in enumerate(((-.4,3,15,1.3),(5.4,3,14,1.2),(1,4,19,1.6),(4,4,18,1.5),(2.6,4,22,1.7))): A.put(HAIR,[[P((hx+u,hy+v),r),P((hx+u*.8+1+s*.5,hy+v+l*.5),r*1.1),P((hx+u*.3+2.4+s,hy+v+l),.35)]],rad=1,blot=.6,blotc=HAIRD,lines=.2,ang=88,drop=.35,shade=.86+.04*k)
    A.put(HAIR,[[P((hx+2.4,hy+2.6),.6),P((hx+5.2,hy+2),1),P((hx+7.6,hy+3.4),.4)]],rad=.8)
    R([[P((hx-3,hy+7),3.4),P((hx-6.4,hy),4),P((hx-4.6,hy-7),4),P((hx+1,hy-10),3),P((hx+5.6,hy-7.6),1.7)]],rad=3.2,sh=1.05)
    R([[P((hx-5,hy-8),3.4),P((hx-10,hy-9),2.2),P((hx-15-s,hy-6),.9)]],rad=2,sh=.95)
    A.put(TRIM,[[P((hx+6.4,hy-7),.8),P((hx+2.4,hy-8.6),.8),P((hx-1.4,hy-5),.8),P((hx-1.8,hy+2),.8),P((hx,hy+7),.8)]],rad=.7,blot=.5,blotc=TRIMD)
    # 杖と手前の うで（うしろがわの手＝手前）
    hd=(x-17-2*up,y(34+16*up));top=(hd[0]-1-2*up,hd[1]-31+4*up);bot=(hd[0]+1.4+3*up,min(G-1,hd[1]+34))
    A.put(WOOD,[[P(bot,1.1),P(hd,1.4),P((hd[0]-.4,hd[1]-14),1.3),P(top,1.7)]],rad=1.2,blot=.6,blotc=WOODD,lines=.2)
    c=(top[0]+1.4,top[1]-6)
    for q in ([(0,0),(-4,-3),(-4.6,-8),(-1.6,-11.6)],[(0,0),(4.6,-2.6),(6.6,-7),(5.2,-11)]): A.put(WOOD,[[P((top[0]+a,top[1]+d),max(.5,1.6-i*.34)) for i,(a,d) in enumerate(q)]],rad=1,blot=.6,blotc=WOODD)
    A.put(CRY,polys=[[(c[0],c[1]-6),(c[0]+3.2,c[1]-1),(c[0]+.4,c[1]+4.4),(c[0]-2.8,c[1]-.6)]],rad=1.2,drop=0,shade=1.1);A.tint(CRYL,.95*glow,[[P((c[0]-.6,c[1]-3.6),.6),P((c[0]-.4,c[1]+1),.8)]],blur=.3);A.tint(VIO,.6,[[P((c[0]+1.6,c[1]-1),.7),P((c[0]+.6,c[1]+3),.5)]],blur=.4)
    R([[P((x-9,y(44)),5.4),P((x-14-up,y(36+9*up)),5.4),P((hd[0]+1,hd[1]+1),4.4)]],sh=1.12,rad=3.6);R(p=[[(hd[0]+4,hd[1]-3),(hd[0]-1,hd[1]-1),(hd[0]-2+sw*.3,hd[1]+10),(hd[0]+3+sw*.3,hd[1]+13),(hd[0]+8,hd[1]+5)]],rad=2.4,sh=1.0)
    A.put(TRIM,[[P((hd[0]-1.2,hd[1]-1),.7),P((hd[0]-2+sw*.3,hd[1]+10),.7),P((hd[0]+3+sw*.3,hd[1]+13),.7)]],rad=.6,blot=.5,blotc=TRIMD)
    A.put(SKIN,[[P((hd[0]+1.6,hd[1]),1.9),P((hd[0]-.6,hd[1]-.4),1.8)]],rad=1.2)
    for k in range(3): A.put(SKIN,[[P((hd[0]-1.8,hd[1]-1.8+k*1.5),.75),P((hd[0]+1.4,hd[1]-1.6+k*1.5),.75)]],rad=.6,drop=.35)
    im=A.finish((.98,.98,1.08),lift=.56)
    # 水晶の光と、まわりに浮かぶ光のつぶ
    al=im[...,3]>0;yy,xx=np.mgrid[0:h,0:w]/K;d=np.hypot(xx-c[0],yy-c[1]);g=np.clip(1-d/16,0,1)**1.6*(.55+.5*up)*glow
    rgb=im[...,:3].astype(float)+g[...,None]*np.array([70,105,190])*al[...,None];im[...,:3]=np.clip(rgb,0,255).astype('uint8')
    for k in range(5+int(up*9)):
        t=(ph+k*.618)%1;a=k*2.4+ph*6.28;q=(c[0]+math.cos(a)*(7+k%3*3)*(1+up*.7),c[1]+6-t*20);px(im,(q[0]*K,q[1]*K),CRYL if k%3==0 else CRY if k%3==1 else VIO)
    return Image.fromarray(im,'RGBA')
def anims():
    s=lambda i,n:math.sin(i/n*2*math.pi)
    idle=[fig(.5+.5*s(i,8),1.2*s(i+2,8),.8+.2*s(i,4),0,i/8) for i in range(8)]
    U=[.15,.5,.85,1,1,.95,.6,.2];grow=[fig(.3-u,2.4*s(i,8),1.+.3*u,u,i/8) for i,u in enumerate(U)]
    return dict(idle=(7,True,idle),grow=(9,False,grow))
if __name__=='__main__':
    if len(sys.argv)>1:
        fr=[fig(.5,0,.9,0,.1),fig(0,1.2,1,0,.5),fig(-.7,1,1.3,1,.3)];o=Image.new('RGBA',(w*7*3,h*7),(44,40,52,255))
        for i,f in enumerate(fr): f=f.resize((w*7,h*7),0);o.paste(f,(i*w*7,0),f)
        o.save(sys.argv[1])
    else: sheet(os.path.join(HERE,'..','..','..'),'mage',anims())
