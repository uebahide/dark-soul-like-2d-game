"""這いずる屍（crawler）。腰から下がちぎれ、背骨とはらわたを引きずって、長いうでで這う死体"""
import os,sys;HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G=140,80,70;CX=62
SKIN=(178,176,150);ROT=(92,96,76);BONE=(224,208,176);MEAT=(138,40,42);GUT=(168,84,84);RAG=(84,74,72);HAIR=(48,40,46);BLK=(8,5,8)
P=lambda q,r:(q[0],q[1],r)
# x,h=むねの位置と高さ、pitch=体のかたむき、n/f=手前・奥の手の位置（むねから）、nk/hd=首と頭の角度、jaw=口、drag=引きずる物のうねり
D=dict(x=0,h=9,pitch=-10,n=(24,0),f=(12,0),nk=-40,hd=8,jaw=.4,drag=0,eye=1,open=.3,face=0)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);a=math.radians(p['pitch']);O=(CX+p['x'],G-1-p['h'])
    T=lambda x,y:(O[0]+x*math.cos(a)-y*math.sin(a),O[1]+x*math.sin(a)+y*math.cos(a));gy=lambda y:min(y,G-1.3)
    B=lambda t,**k:A.put(BONE,t,**dict(dict(rad=1.3,blot=.3,blotc=(120,60,48)),**k))
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=2.4,blot=.6,blotc=ROT,grit=.1),**k))
    def arm(o,h,far):
        sh=.52 if far else 1;q=(O[0]+h[0],gy(G-1.4-h[1]));dx,dy=q[0]-o[0],q[1]-o[1];L=max(1,math.hypot(dx,dy));R_=15.5
        k=math.sqrt(max(0,R_*R_-L*L/4)) if L<2*R_ else 0;e=((o[0]+q[0])/2+dy/L*k,(o[1]+q[1])/2-abs(dx)/L*k-(.6 if L>30 else 0))
        w=(q[0]-(q[0]-e[0])/L*3,q[1]-1.5)
        S_([[P(o,3.3),P(((o[0]+e[0])/2,(o[1]+e[1])/2-.4),2.3),P(e,1.7)]],sh);S_([[P(e,1.8),P(((e[0]+w[0])/2,(e[1]+w[1])/2-.5),1.9),P(w,1.1)]],sh)
        A.tint(MEAT,.8,[[P(((e[0]*.4+w[0]*.6),(e[1]*.4+w[1]*.6)-.6),1.0),P((e[0]*.7+w[0]*.3,e[1]*.7+w[1]*.3-.6),.6)]],blur=.3)
        B([[P(((e[0]*.5+w[0]*.5),(e[1]*.5+w[1]*.5)-.7),.5),P((e[0]*.72+w[0]*.28,e[1]*.72+w[1]*.28-.5),.35)]],drop=.2,shade=sh)
        d=1 if dx>=0 else -1;S_([[P(w,1.5),P((q[0]+d*1.4,q[1]-.6),1.7)]],sh)
        for i,(l,u) in enumerate(((5.2,-1.6),(6.2,-.4),(5.6,.6))):    # 長い指と、はがれたつめ
            m=(q[0]+d*(1+l*.5),q[1]-1.4+u*.5-p['open']*2.2);t=(q[0]+d*(1+l),gy(q[1]+u+.4-(p['open']*3 if i==0 else 0)))
            S_([[P((q[0]+d,q[1]-.4),.8),P(m,.75),P(t,.5)]],sh*.94,rad=1,drop=.3);A.put((60,44,38),[[P(t,.5),P((t[0]+d*1.5,gy(t[1]+.7)),.15)]],shade=sh*1.2,drop=0,rad=.8)
    arm(T(9,-1),p['f'],True)
    # 引きずる背骨と はらわた（地面にそって うねる）
    g=G-2.2;dr=p['drag'];z=lambda x,y=0:(O[0]+x,gy(g-y+math.sin(x*.35+dr)*.9));t=T(-11,2)
    A.put(GUT,[[P(T(-9,3),1.7),P(z(-17,1),1.9),P(z(-24,-.4),1.5),P(z(-31,.6),1.6),P(z(-38),.9)]],rad=1.6,blot=.6,blotc=(96,30,40),grit=.05)
    A.put(GUT,[[P(T(-8,4),1.4),P(z(-14,-.5),1.5),P(z(-19,1.8),1.3),P(z(-26,1.6),1.2),P(z(-33,2.2),.7)]],rad=1.4,blot=.5,blotc=(96,30,40),shade=.8)
    for i in range(8):
        x=-12-i*2.7;q=(t[0]+(z(x,2)[0]-t[0])*min(1,(i+1)/3),t[1]+(z(x,2.6-i*.25)[1]-t[1])*min(1,(i+1)/3))
        B([[P((q[0]-.6,q[1]-2.0+i*.12),.35),P(q,1.15-i*.06)]],drop=.6);B([[P((q[0]+.6,q[1]+.3),.7)]*2],drop=0,shade=.75)
    # 胴：やせた背中、やぶれた服、むき出しのあばら
    S_([[P(T(-10,1.4),3.4),P(T(-4,.2),4.6),P(T(3,-1),5.8),P(T(9,-1),5.0),P(T(12,-1.4),3.2)]],rad=4,lines=.05)
    A.tint(MEAT,.95,[[P(T(-11.5,2),2.6),P(T(-8.6,2.6),1.8)]],blur=.6);A.tint((60,12,18),.8,[[P(T(-12.4,2),1.3)]*2],blur=.4)
    A.tint((34,14,18),.92,polys=[[T(-6.4,-1.6),T(2.6,-2.8),T(4.4,3.0),T(-4.6,4.0)]],blur=.35)
    for i in range(5): x=-5.6+i*2.2;B([[P(T(x+.6,-2.8),.5),P(T(x+1.0,.4),.62),P(T(x,3.6),.45)]],drop=.4,blot=.2)
    for i in range(7): B([[P(T(-9+i*2.8,-3.4-min(i,3)*.75+max(0,i-4)*.3),.75)]*2],drop=.35,shade=.95)      # 背骨のこぶ
    for i,(x,l) in enumerate(((6.4,8),(9,6.5),(-8,5))):
        b=T(x,-4.4 if i<2 else -2);A.put(RAG,polys=[[T(x-2.6,-5.2 if i<2 else -3),T(x+2.4,-5.4 if i<2 else -3),T(x+2.0,-5+l*.6),T(x+.7,-5+l),T(x-.4,-5+l*.65),T(x-1.6,-5+l*1.1)]],lines=.2,ang=80,rad=1.6,blot=.4,blotc=(50,26,28))
    arm(T(8,.4),p['n'],False)
    # 首と頭（手前のうでより前に描く。顔がかくれないように）
    na=math.radians(p['nk']);n0=T(11,-2);n1=(n0[0]+math.cos(na)*8,n0[1]+math.sin(na)*8)
    S_([[P(n0,2.7),P(n1,2.2)]],.85);A.tint((60,50,44),.6,[[P(n0,.3),P(n1,.3)]],blur=.15)
    h=math.radians(p['hd']);R=lambda x,y:(n1[0]+(x*math.cos(h)-y*math.sin(h))*1.18,n1[1]+(x*math.sin(h)+y*math.cos(h))*1.18)
    j=math.radians(8+p['jaw']*46);J=lambda x,y:R(.2+x*math.cos(j)-y*math.sin(j),1.4+x*math.sin(j)+y*math.cos(j))
    def lock(l,sh):
        for i,(x,y,q) in enumerate(l): b=R(x,y);A.put(HAIR,[[P(b,1.0),P((b[0]-2.4,b[1]+q*.4),1.1),P((b[0]-3+i%2*1.6,gy(b[1]+q*.75)),.7),P((b[0]-4+i%3,gy(b[1]+q)),.2)]],lines=.3,ang=80,rad=1,drop=.3,shade=sh+(i%2)*.4)
    lock(((-1.6,-3,13),(0,-4,15)),.7)
    A.put(BLK,polys=[[R(.6,1.4),R(6.2,2.8),J(6.4,1.4),J(.6,1.2)]],drop=0)
    if p['jaw']>.4: A.put((150,58,66),[[P(J(1.4,.4),.9),P(J(4.4,.1),.9),P(J(6.6+p['jaw'],1.2),.5)]],rad=.9,drop=0)
    S_([[P(J(-.4,.4),1.2),P(J(2.6,1.9),1.1),P(J(6.3,1.6),.95)]],.85,rad=1.2)
    S_([[P(R(.2,-1.4),4.2),P(R(2.2,-2.2),4.2)]],1.12,polys=[[R(2,-5),R(5.4,-3.6),R(5.8,-1.4),R(7.0,.8),R(6.6,2.6),R(1.6,2.4),R(-1,1.6)]],rad=3)
    A.tint(MEAT,.9,[[P(R(1.6,1.4),1.1),P(R(3.8,2.0),.7)]],blur=.3);A.tint((66,56,46),.6,[[P(R(1.4,.2),.7),P(R(3.4,.9),.6)]],blur=.3)   # さけたほお
    A.tint(BLK,1,[[P(R(4.0,-1.3),1.35),P(R(4.8,-.9),1.1)]],blur=.1);A.tint(BLK,.9,polys=[[R(6.0,-.2),R(7.0,1.0),R(5.7,1.2)]],blur=.1)
    lock(((1.4,-5.4,11),(-.6,-5.2,14),(3.2,-5.2,6)),.9)
    im=A.finish((.98,1.0,.97),.6)
    n=6
    for i in range(n):
        u=R(1.9+i*.95,2.9);v=J(1.9+i*.95,.6);px(im,u,(226,208,164) if i%2==0 else BLK)
        if p['jaw']>.25: px(im,v,(206,186,142) if i%2 else BLK)
    if p['eye']: e=R(4.4,-1.0);px(im,e,(236,240,214));px(im,(e[0]+1,e[1]),(150,170,150))
    return Image.fromarray(im,'RGBA')
crawl=[Q(n=(27,0),f=(2,0),drag=0),Q(n=(19,0),f=(9,5),x=2,h=10,drag=.8,pitch=-13,jaw=.6),Q(n=(10,0),f=(20,2),x=4,h=11,drag=1.6,pitch=-14),Q(n=(2,0),f=(27,0),x=3,h=9,drag=2.4),Q(n=(9,5),f=(19,0),x=2,h=10,drag=3.2,pitch=-13,jaw=.6),Q(n=(20,2),f=(10,0),x=1,h=11,drag=4,pitch=-14)]
dead=[Q(h=6,pitch=3,nk=8,hd=24,jaw=.1,n=(30,0),f=(24,0),eye=0,open=0)]
look=[Q(h=6.5,pitch=-2,nk=-28,hd=4,jaw=.3,n=(29,0),f=(23,0),open=0)]
wind=[Q(h=11,pitch=-26,nk=-44,hd=-14,jaw=.9,n=(6,0),f=(-1,0),x=-5),Q(h=11.5,pitch=-28,nk=-46,hd=-18,jaw=1.1,n=(6,0),f=(-1,0),x=-6)]
grab=[Q(h=9,pitch=2,nk=-34,hd=0,jaw=1,n=(39,3),f=(37,7),x=9,open=1),Q(h=7,pitch=5,nk=-34,hd=2,jaw=.8,n=(38,0),f=(36,0),x=10,open=.4)]
bite=[Q(h=11,pitch=-18,nk=-34,hd=-20,jaw=1.1,n=(29,2),f=(27,6),x=8,open=.2),Q(h=10,pitch=-6,nk=-10,hd=10,jaw=.2,n=(29,2),f=(27,6),x=11,open=.2)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) for k in a}
idle=[Q(),Q(h=9.5,hd=12,jaw=.55,drag=.5),Q(h=10,hd=16,jaw=.7,drag=.9),Q(h=9.5,hd=11,jaw=.5,drag=.5)]
twitch=[dead[0],dict(dead[0],n=(31,1.6),open=.5),dead[0],dict(dead[0],f=(26,1.4),hd=21)]     # 死んだふり：ときどき指が動く
wake=[M_(dead[0],look[0]),look[0],dict(look[0],hd=-4,jaw=.6),dict(look[0],hd=6,jaw=.8,n=(28,2)),dict(look[0],hd=-6,jaw=.9)]
attack=[M_(Q(),wind[0]),wind[0],wind[1],wind[0],wind[1],grab[0],grab[1],grab[1],grab[1]]
stuck=[grab[1],dict(grab[1],pitch=1,h=8.6,x=7,hd=-12,jaw=1),dict(grab[1],pitch=3,h=7.6,x=8,hd=10,jaw=.5),dict(grab[1],pitch=0,h=9,x=6,hd=-16,jaw=1.1)]   # つめがささって、ぬけない
hurt=[Q(pitch=-20,h=11,x=-6,nk=-70,hd=-34,jaw=1.1,n=(20,8),f=(8,4),open=1),Q(pitch=-12,h=9,x=-3,nk=-50,hd=-8,jaw=.7)]
death=[hurt[0],M_(hurt[0],dead[0],.55),dict(dead[0],h=7,hd=32,eye=0),dead[0]]
ANIMS=dict(idle=(5,1,idle),walk=(14,1,tween(crawl)),dead=(1.4,1,[dead[0]]),twitch=(9,0,twitch),wake=(10,0,wake),attack=(10,0,attack),hold=(7,1,tween(bite)),stuck=(9,1,tween(stuck)),hurt=(9,0,hurt),death=(9,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'torn_corpse',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__': save()
