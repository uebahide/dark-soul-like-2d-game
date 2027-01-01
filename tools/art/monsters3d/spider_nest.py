"""墓蜘蛛の巣（糸の線の絵）：枝の下の巣・やぶれた巣・天井の巣。木は、森に生えている物を使う（scripts/enemies/spider_nest.gd）。
/root/b3d/v/bin/python tools/art/monsters3d/spider_nest.py [dry]   （dry＝/tmp/b3 に出すだけ）
枝の巣の絵：(OX,OY) が「幹のまん中の線」と「枝の上の面」の交わる所。数字は2倍の絵のドット（ゲームの2倍）"""
import os,sys;sys.dont_write_bytecode=True
H_=os.path.dirname(os.path.abspath(__file__));sys.path[:0]=[os.path.join(H_,'..','..','art3d'),os.path.join(H_,'..')]
from b3 import *
import hd
from PIL import ImageDraw
DRY='dry' in sys.argv;W,H,OX,OY=240,200,10,12
CX,CY,RX,RY=112,-88,60,68       # 巣のまん中（幹から右へ・枝から上へ）と 大きさ
# ---------- 糸（ドットの線。明るさを変えて、1本ずつ引く）
def web(kind,S=4):
    r=random.Random(5);w,h=W,H;im=Image.new('L',(w*S,h*S));d=ImageDraw.Draw(im);X=lambda x:(x+OX)*S;Y=lambda y:(OY-y)*S
    def line(a,b,v,sag=0.,wd=1.0):
        q=[];L=math.hypot(b[0]-a[0],b[1]-a[1])
        for i in range(13): t=i/12;q.append((X(a[0]+(b[0]-a[0])*t),Y(a[1]+(b[1]-a[1])*t-sag*L*4*t*(1-t))))
        d.line(q,fill=int(v*255),width=max(1,int(wd*S)))
    n=17;A=[2*math.pi*(i+r.uniform(-.25,.25))/n for i in range(n)];torn=kind=='torn'
    # わくの糸：幹と、上の枝に つなぐ
    an=[(17,-178),(17,-140),(17,-104),(20,-66),(40,-34),(66,-12),(98,-8),(130,-8),(162,-8),(194,-7),(206,-6)];edge=[]
    for a in A:
        ex,ey=CX+math.cos(a)*RX,CY+math.sin(a)*RY;c=min(an,key=lambda q:math.hypot(q[0]-(CX+math.cos(a)*RX*1.5),q[1]-(CY+math.sin(a)*RY*1.5)));edge.append((ex,ey,c))
    gone=lambda a,u:torn and(u<.42+.20*math.sin(a*3+1) or (math.sin(a)<-.05 and math.sin(a*5)>-2))
    for i,(a,(ex,ey,c)) in enumerate(zip(A,edge)):
        if math.hypot(c[0]-ex,c[1]-ey)<(96 if c[1]>-60 else 60) and(not torn or math.sin(a)>-.35): line((ex,ey),c,.62,.02,1.)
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
    for i in range(9 if not torn else 6): y=r.uniform(-96,-58);line((16,y),(r.uniform(44,76),r.uniform(-26,-12)),.40,.05,.8)
    # 糸で ぐるぐる巻きにされた 小さな えもの
    for x,y,a_,b_ in((168,-44,7,11),(62,-42,5,8)) if not torn else((168,-44,7,11),):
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
    out=dict(spider_web=web('full'),spider_web_torn=web('torn'),spider_web_roof=roof())
    for n,im in out.items():
        im.save(f'{OUT}/{n}.png')
        if not DRY: hd.save(im,'props/'+n)
        print(n,im.size)
