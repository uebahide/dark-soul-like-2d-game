"""カラス（crow）＝人面鴉（じんめんがらす）。人の顔の皮をかぶった、大きなカラス。足は、やせた人の手"""
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H=120,110;CX,CY=60,56
FE=(66,64,84);FE2=(40,36,50);SKIN=(206,188,160);ROT=(120,104,84);BEAK=(74,64,62);MEAT=(146,40,42);BLK=(8,5,8);HAND=(158,142,120);NAIL=(50,38,38)
P=lambda q,r:(q[0],q[1],r)
# pitch=体のかたむき（＋で前のめり）、wing=つばさの角度(＋で上)、sp=羽のひらき(1で全開、0でたたむ)、hd=頭、jaw=くちばし、leg=足(0たたむ〜1のばす)
D=dict(x=0,y=0,pitch=-18,wing=30,sp=1,hd=4,jaw=.1,leg=.3,ty=0,eye=1,grab=.4)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);a=math.radians(p['pitch']);O=(CX+p['x'],CY+p['y'])
    T=lambda x,y:(O[0]+x*math.cos(a)-y*math.sin(a),O[1]+x*math.sin(a)+y*math.cos(a))
    mid=lambda a,b,t:(a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
    F=lambda t,sh=1,**k:A.put(FE,t,shade=sh,**dict(dict(rad=1.6,lines=.16,ang=-p['pitch'],blot=.4,blotc=(34,44,60),grit=.12),**k))
    def feather(b,ang,L,r,sh): e=(b[0]+math.cos(ang)*L,b[1]+math.sin(ang)*L);m=mid(b,e,.55);A.put(FE if sh>.7 else FE2,[[P(b,r*.7),P(m,r),P(e,.25)]],shade=sh*1.05,rad=1.1,lines=.1,ang=-math.degrees(ang),drop=.55,blot=.35,blotc=(36,48,66))
    def wing(far):
        sh=.55 if far else 1;s=T(2,-3.6 if not far else -4.4);w=math.radians(p['wing']+(8 if far else 0));sp=p['sp']
        if sp<.3:     # たたんだ つばさ
            if far: return
            for i in range(6): b=T(4-i*2.2,-3+i*.35);feather(b,a+math.pi-.10-.09*i+.1,16-i*.6,1.9,.8+.08*i)
            F([[P(T(5,-2.6),2.6),P(T(0,-2.6),3.0),P(T(-5,-1),2)]],1.05);return
        e=(s[0]-math.cos(w)*9*sp-(3 if far else 0),s[1]-math.sin(w)*10);h=(e[0]-math.cos(w*.8+.15)*8*sp,e[1]-math.sin(w*.8+.25)*11)
        d=math.radians(180-p['wing']*.72)
        for i in range(8):     # 風切り羽
            t=i/7;b=mid(h,e,t*1.0) if t<1 else e;an=d*-1+math.pi*2+(.0)-(.62-t*1.35)*sp
            feather(b,an,21-t*6,1.9,sh*(.82+.05*(i%3)))
        for i in range(5): b=mid(e,s,i/4.6);feather(b,math.pi*2-d+.8*sp+i*.06,13-i*.6,1.9,sh*(.9+.05*(i%2)))
        for i in range(6): b=mid(h,s,i/5.5);feather(b,math.pi*2-d+.35,7.5,1.5,sh*1.1)
        F([[P(s,2.6),P(e,2.0),P(h,1.3)]],sh*1.05,rad=1.8)
    wing(True)
    # 尾羽（ぼろぼろ）
    for i in range(5): feather(T(-8,1-i*.4),a+math.pi+(i-2)*.13+p['ty'],[15,19,17,20,14][i],1.7,.75+.06*i)
    # 足：やせた人の手
    for far in(1,0):
        l=p['leg'];s=T(-1-far*3,6);k=(s[0]-2+l*1.0,s[1]+3+l*3);f=(k[0]+3.4-(1-l)*5,k[1]+2+l*4.4);sh=.6 if far else 1
        A.put(HAND,[[P(s,1.5),P(k,1.1)],[P(k,1.2),P(f,1.0)]],shade=sh,blot=.5,blotc=(90,80,66),rad=1.2)
        A.put(HAND,[[P(f,1.4),P((f[0]+1.6,f[1]+.4),1.3)]],shade=sh)
        g=p['grab']
        for j,(dx,l) in enumerate(((-2.6,4.2),(1.6,6.2),(4.0,6.4),(6.0,5.2))):
            m=(f[0]+dx*.62,f[1]+l*.45);e=(f[0]+dx*(1.15-g*.5),f[1]+l*(1-g*.12));A.put(HAND,[[P(f,.75),P(m,.7),P(e,.42)]],shade=sh*(1.05-.05*j),drop=.7,rad=.8);A.put(NAIL,[[P(e,.45),P((e[0]-g*.6,e[1]+1.5),.15)]],drop=0,rad=.6)
    # 体
    F([[P(T(-9,.4),3.0),P(T(-3,.2),6.0),P(T(4,-.6),6.4),P(T(8,-2.8),4.4)]],rad=5)
    for i in range(14): x=-8+i*1.25;feather(T(x,2.4+(i%3)*1.2),a+math.pi-.5-(i%2)*.25,4.6,1.2,.9+.1*(i%3))
    # 首と頭：人の顔の皮
    h=math.radians(p['hd']+p['pitch']*.35);n=T(9,-4);c=(n[0]+3.4,n[1]-3.6);R=lambda x,y:(c[0]+x*math.cos(h)-y*math.sin(h),c[1]+x*math.sin(h)+y*math.cos(h))
    F([[P(T(6,-2.4),5.0),P(n,4.4),P(R(-1.6,0),4.4)]],rad=3)
    for i in range(7): feather(R(-2.6+i*.2,-4.4+i*1.5),h+math.pi+.5-i*.12,5.4+(i%2)*1.6,1.1,.9+.1*(i%2))
    j=math.radians(p['jaw']*34);J=lambda x,y:R(3.4+x*math.cos(j)-y*math.sin(j),1.8+x*math.sin(j)+y*math.cos(j))
    if p['jaw']>.25: A.put(MEAT,polys=[[R(3,1),R(9,2),J(7,.4),J(0,1)]],drop=0)
    A.put(BEAK,polys=[[J(-1,-.2),J(5,.2),J(9.0,1.0),J(4,2.0),J(-.6,1.8)]],rad=1.2,shade=.85)
    A.put(SKIN,[[P(R(.4,-1.8),4.5),P(R(1.6,1.2),4.0),P(R(.6,4.0),2.4)]],rad=3,blot=.5,blotc=ROT,grit=.08)
    A.put(BEAK,polys=[[R(3.0,-1.6),R(6.4,-1.4),R(11,.6),R(14.2,3.8),R(10,2.7),R(3.6,2.4)]],rad=1.6,blot=.3,blotc=(40,32,34),drop=.5,shade=1.15)
    A.tint(BLK,.95,[[P(R(2.4,-2.2),1.25),P(R(3.2,-1.9),1.05)]],blur=.1);A.tint(BLK,.7,[[P(R(-.6,-2.6),.9)]*2],blur=.3)
    A.tint((90,40,38),.75,[[P(R(1.2,-.4),.3),P(R(.4,3.2),.4)],[P(R(2.8,.0),.3),P(R(2.2,3.6),.3)]],blur=.3)       # 血のなみだ
    A.tint((80,58,48),.7,[[P(R(-.8,-4.2),.25),P(R(2.8,-4.0),.25)],[P(R(-1.4,.8),.25),P(R(.4,1.6),.25)]],blur=.15)  # しわ
    for i,(x,y,l) in enumerate(((-2.4,-4.4,13),(-3.4,-2.6,16),(-1.0,-5.4,9),(1.2,-5.8,5))): b=R(x,y);A.put((40,32,36),[[P(b,.9),P((b[0]-2.6,b[1]+l*.35),1.0),P((b[0]-3.6+i%2,b[1]+l*.7),.6),P((b[0]-4.4,b[1]+l),.2)]],lines=.25,ang=80,rad=1,drop=.4,shade=1.2)
    for i in range(5): q=R(-3.0+i*.12,-3.6+i*1.7);A.put((60,44,40),[[P(q,.22),P((q[0]+1.5,q[1]+.3),.22)]],drop=0,rad=.5)     # 皮をぬいつけた糸
    wing(False)
    im=A.finish((.98,.98,1.03),.5)
    if p['eye']: e=R(2.9,-2.1);px(im,e,(255,206,80));px(im,(e[0]+1,e[1]),(200,90,30))
    return Image.fromarray(im,'RGBA')
fly=[Q(wing=52,y=1),Q(wing=22,y=0),Q(wing=-18,y=-2),Q(wing=-42,y=-3),Q(wing=-8,y=-2),Q(wing=30,y=0)]
perch=[Q(sp=0,pitch=-34,leg=1,hd=16,y=2),Q(sp=0,pitch=-30,leg=1,hd=30,y=2),Q(sp=0,pitch=18,leg=1,hd=58,y=4,x=-2),Q(sp=0,pitch=22,leg=1,hd=66,y=5,x=-2,jaw=.5)]
caw=[Q(wing=58,pitch=-38,hd=-10,jaw=1,leg=.8),Q(wing=66,pitch=-44,hd=-14,jaw=1.1,leg=.9)]
dive=[Q(wing=24,sp=.62,pitch=42,hd=8,jaw=.2,leg=.1,grab=1),Q(wing=18,sp=.55,pitch=46,hd=6,jaw=.2,leg=.1,grab=1)]
stuck=[Q(wing=40,sp=.8,pitch=66,hd=12,leg=.9,y=3),Q(wing=-10,sp=.8,pitch=70,hd=8,leg=.7,y=3),Q(wing=62,sp=.8,pitch=62,hd=14,leg=1,y=3)]
fan=[Q(wing=70,pitch=-30,hd=0,jaw=.4,leg=.6),Q(wing=-30,pitch=-8,hd=6,jaw=.8,leg=.4)]
hurt=[Q(wing=50,sp=.7,pitch=-60,hd=-30,jaw=.9,leg=.9,x=-3)]
death=[hurt[0],Q(wing=60,sp=.6,pitch=110,hd=30,jaw=.8,leg=.8,eye=0),Q(wing=14,sp=.5,pitch=176,hd=20,jaw=.5,leg=.7,y=6,eye=0)]
from realistic import _mix as _m
M_=lambda a,b,t=.5:{k:_m(a[k],b[k],t) for k in a}
ANIMS=dict(idle=(11,1,fly),perch=(3,1,[perch[0],perch[1],perch[0],perch[2],perch[3],perch[2],perch[3]]),caw=(12,1,[caw[0],caw[1]]),dive=(12,1,dive),stuck=(12,1,[stuck[0],stuck[1],stuck[0],stuck[2]]),
 fan=(10,0,[M_(fly[0],fan[0]),fan[0],fan[0],fan[0],fan[0],fan[1],fan[1]]),attack=(12,1,dive),hurt=(8,0,hurt),death=(8,0,death))
def save():
    R=os.path.join(HERE,'..','..','..');sheet(R,'face_crow',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
    A=Parts(20,9);A.put(FE,[[P((2,4.4),.8),P((9,4.2),2.0),P((17,4.4),.3)]],rad=1.2,lines=.2,ang=0,shade=1.5);A.put((190,180,160),[[P((1,4.4),.4),P((15,4.4),.3)]],drop=0,rad=.6);Image.fromarray(A.finish((1,1,1.03),.5),'RGBA').save(os.path.join(R,'assets','sprites','crow_feather.png'))
if __name__=='__main__': save()
