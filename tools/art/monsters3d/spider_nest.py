"""墓蜘蛛の巣：巣のはった古い木（立体）と、糸の巣（木の巣・やぶれた巣・天井の巣）。ゲームでは scripts/enemies/spider_nest.gd が出す。
/root/b3d/v/bin/python tools/art/monsters3d/spider_nest.py [dry] [tree] [web]   （dry＝/tmp/b3 に出すだけ）
木の絵：まん中の列が幹の根もと、下から28ドットが地面。数字は2倍の絵のドット（ゲームの2倍）"""
import os,sys;sys.dont_write_bytecode=True
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[os.path.join(H_,'..','..','art3d'),os.path.join(H_,'..')]
from more3 import *
import props3 as P3,hd
from PIL import ImageDraw
DRY='dry' in sys.argv;W,H,GY=480,520,28
CX,CY,RX,RY=112,212,66,72       # 巣のまん中（幹から右へ・地面から上へ）と 大きさ
def b_bough_spider(R):
    R=random.Random(11);T=Tube();B=Tube();p=lambda x,y,d=0:pt(x,-y,d)
    limb(T,R,[p(-4,-6),p(0,40),p(5,100),p(2,170),p(-4,240),p(-2,300),p(8,362)],[1.05,.82,.72,.68,.64,.52,.20],0,n=30);roots(T,R,.72,10,2.3,.9)
    # 巣を ささえる太い枝：右へ弓なりに のびて、先は下へ たれる
    limb(B,R,[p(0,268),p(28,306),p(70,318),p(118,308),p(160,284),p(186,250),p(196,216)],[.30,.25,.20,.155,.11,.065,.014],9,.42,-.03,n=14)
    limb(B,R,[p(-2,250),p(-34,286),p(-74,300),p(-112,330),p(-136,372)],[.24,.18,.13,.08,.014],8,.45,.07,n=12)
    limb(B,R,[p(14,120),p(42,126),p(62,117)],[.17,.11,.05],0,n=10)                      # 折れた枝のつけ根
    for d,l,r in((V(-.7,.1,1),1.35,.27),(V(.75,.2,1),1.4,.25),(V(.05,.4,1),1.5,.24)): grow(T,R,p(3,326),norm(d),l,r,3,.28,.06,(1,2,2))
    o=[T.obj(),B.obj()]
    for _ in range(12): a=R.uniform(3.4,6.0);z=R.uniform(.05,1.3);q=.86-.1*z;o.append(put(rock(R,R.uniform(.05,.12),'moss',14,.7),(math.cos(a)*q,math.sin(a)*q,z)))
    
    for _ in range(26): a=R.uniform(3.3,6.1);q=R.uniform(.95,1.5);r=R.uniform(.05,.11);o.append(put(rock(R,r,R.choice(['moss','bark','moss']),12,.5),(math.cos(a)*q,math.sin(a)*q*.75,r*.1)))
    for _ in range(34): a=R.uniform(3.25,6.15);q=R.uniform(.85,1.45);o.append(put(tuft(R,R.randint(10,18),.09,.05,R.uniform(.16,.34),0,R.choice(['blade','blade','blade2'])),(math.cos(a)*q,math.sin(a)*q*.8,0)))
    return o
P3.__dict__['b_bough_spider']=b_bough_spider;reg('bough_spider',W,H,GY)
# ---------- 糸（ドットの線。明るさを変えて、1本ずつ引く）
def web(kind,S=4):
    r=random.Random(5);w,h=W,H;im=Image.new('L',(w*S,h*S));d=ImageDraw.Draw(im);X=lambda x:(x+W/2)*S;Y=lambda y:(H-GY-y)*S
    def line(a,b,v,sag=0.,wd=1.0):
        q=[];L=math.hypot(b[0]-a[0],b[1]-a[1])
        for i in range(13): t=i/12;q.append((X(a[0]+(b[0]-a[0])*t),Y(a[1]+(b[1]-a[1])*t-sag*L*4*t*(1-t))))
        d.line(q,fill=int(v*255),width=max(1,int(wd*S)))
    n=17;A=[2*math.pi*(i+r.uniform(-.25,.25))/n for i in range(n)];torn=kind=='torn'
    # わくの糸：幹と枝に つなぐ
    an=[(34,120),(30,170),(28,226),(30,272),(50,306),(84,312),(122,302),(158,280),(184,246),(192,214)];edge=[]
    for a in A:
        ex,ey=CX+math.cos(a)*RX,CY+math.sin(a)*RY;c=min(an,key=lambda q:math.hypot(q[0]-(CX+math.cos(a)*RX*1.5),q[1]-(CY+math.sin(a)*RY*1.5)));edge.append((ex,ey,c))
    gone=lambda a,u:torn and(u<.42+.20*math.sin(a*3+1) or (math.sin(a)<-.05 and math.sin(a*5)>-2))
    for i,(a,(ex,ey,c)) in enumerate(zip(A,edge)):
        if math.hypot(c[0]-ex,c[1]-ey)<96 and(not torn or math.sin(a)>-.35): line((ex,ey),c,.62,.02,1.)
        if not torn: line((CX,CY),(ex,ey),.66,.0,.9)
        elif math.sin(a)>-.1: u=r.uniform(.45,.7);line((CX+(ex-CX)*u,CY+(ey-CY)*u),(ex,ey),.62,.03,.9)
    N=11
    for k in range(1,N+1):
        u=(k/N)**.85
        for i in range(n):
            if r.random()<(.05 if not torn else .22): continue
            a,b=A[i],A[(i+1)%n]+(2*math.pi if i==n-1 else 0);m=(a+b)/2
            if gone(m,u): continue
            j=.985+r.uniform(-.02,.02);line((CX+math.cos(a)*RX*u*j,CY+math.sin(a)*RY*u*j),(CX+math.cos(b)*RX*u*j,CY+math.sin(b)*RY*u*j),.34+.20*u,.07+.03*(math.sin(m)>0),.8)
    if torn:                                                                            # たれ下がった糸
        for i in range(13):
            a=r.uniform(.05,3.1);u=r.uniform(.5,1);x,y=CX+math.cos(a)*RX*u,CY+math.sin(a)*RY*u;l=r.uniform(26,96);q=[(X(x+math.sin(t*.55+i)*t*.5),Y(y-l*t/12)) for t in range(13)];d.line(q,fill=150,width=S)
            if i%3==0: d.ellipse([q[-1][0]-2*S,q[-1][1]-2*S,q[-1][0]+2*S,q[-1][1]+3*S],fill=130)
    # 幹の根もとから枝へ はった、うすい膜のような巣
    for i in range(9 if not torn else 6): y=r.uniform(226,262);line((26,y),(r.uniform(44,74),r.uniform(292,308)),.40,.05,.8)
    # 糸で ぐるぐる巻きにされた 小さな えもの
    for x,y,a_,b_ in((150,262,7,11),(58,268,5,8)) if not torn else((150,262,7,11),):
        line((x,y+b_),(x+2,y+b_+28),.6,0,.8);d.ellipse([X(x-a_),Y(y+b_),X(x+a_),Y(y-b_)],fill=150)
        for t in range(-3,4): line((x-a_*math.sqrt(1-(t/4)**2),y+t*b_/4),(x+a_*math.sqrt(1-(t/4)**2),y+t*b_/4+3),.80,0,.7)
    return fin(im,w,h,S)
def fin(im,w,h,S):
    a=np.asarray(im.resize((w,h),Image.LANCZOS)).astype(float)/255;a=np.clip(a*1.25,0,1);a=np.round(a*10)/10;a[a<.15]=0;o=np.zeros((h,w,4));o[...,:3]=(.86,.85,.90);o[...,3]=a*.85;return Image.fromarray((o*255).astype('uint8'),'RGBA')
def roof(S=4):
    """天井の巣：上のはしが天井。まん中が ろうとの形に たれて、そこから くもが ぶら下がる"""
    w,h=200,84;r=random.Random(9);im=Image.new('L',(w*S,h*S));d=ImageDraw.Draw(im);c=w/2
    for k in range(20):
        a=(k+.5)/20*2-1;x0=c+a*c*.96+r.uniform(-3,3);x1=c+a*9;y1=54+r.uniform(-4,6);q=[]
        for i in range(17): t=i/16;q.append(((x0+(x1-x0)*t**.62)*S,(y1*t**1.5)*S))
        d.line(q,fill=150,width=S)
    for j in range(8):
        v=(j+1)/8.5;q=[]
        for i in range(41):
            a=i/20-1;t=v;x0=c+a*c*.96;q.append(((x0+(c+a*9-x0)*t**.62)*S,(56*t**1.5+3.2*abs(math.sin(a*10*math.pi)))*S))
        d.line(q,fill=95+j*7,width=S)
    for k in range(11): x=c+r.uniform(-.85,.85)*c;l=r.uniform(8,30)*(1-.4*abs(x-c)/c);d.line([((x+math.sin(t*.8+k))*S,l*t/8*S) for t in range(9)],fill=130,width=S)
    for x,y in((52,26),(146,20)): d.ellipse([(x-5)*S,(y-2)*S,(x+5)*S,(y+14)*S],fill=150);[d.line([((x-5)*S,(y+t*3)*S),((x+5)*S,(y+t*3+2)*S)],fill=205,width=S) for t in range(4)];d.line([(x*S,0),(x*S,y*S)],fill=140,width=S)
    return fin(im,w,h,S)
if __name__=='__main__':
    a=[x for x in sys.argv[1:] if x!='dry'] or ['tree','web'];out={}
    if 'web' in a: out.update(spider_web=web('full'),spider_web_torn=web('torn'),spider_web_roof=roof())
    if 'tree' in a: out['spider_tree']=make('bough_spider',40)
    for n,im in out.items():
        im.save(f'{OUT}/{n}.png')
        if not DRY: hd.save(im,'props/'+n)
        print(n,im.size)
