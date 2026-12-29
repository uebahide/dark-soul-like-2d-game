"""またたかぬ目（gazer）。地下牢で死んだ者たちの目が集まって、ひとつの大きな目玉になった。まわりに小さな目と歯、下に神経のしっぽ。
見られている間は動かない。背を向けると、口を開けて近づく。動きは scripts/enemies/gazer.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=120,132,58,46
MEAT=(132,48,50);DARK=(58,18,28);WET=(178,84,78);WHITE=(214,204,186);YEL=(196,170,120);VEIN=(168,40,40);IRIS=(150,150,60);BLK=(5,3,7);TOOTH=(216,200,160)
P=lambda q,r:(q[0],q[1],r)
D=dict(x=0,y=0,lid=0,look=4,lv=0,pup=1,mouth=0,blood=0,tail=0,sq=1,pop=0,small=1)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);c=(CX+p['x'],CY+p['y']);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);R=19;sy=p['sq']
    M=lambda t=(),polys=(),sh=1,**k:A.put(MEAT,t,polys,shade=sh,**dict(dict(rad=2.6,blot=.6,blotc=DARK,grit=.15,drop=.45),**k))
    # 神経のしっぽ
    for i,(u,l) in enumerate(((-12,30),(-7,42),(-1,50),(5,38),(11,28))):
        w=math.sin(p['tail']+i*1.3)*5;w2=math.sin(p['tail']+i*1.3+1.4)*7;M([[P(add(c,(u,12*sy)),2.6),P(add(c,(u+w*.5-2,16+l*.4)),1.8),P(add(c,(u+w-4,16+l*.75)),1.1),P(add(c,(u+w2-6,16+l)),.4)]],sh=.6+.12*(i%3),rad=1.6,lines=.3,ang=88)
    # 肉のまぶた・小さな目の茎
    st=[(-150,15,3.2),(-120,14,2.6),(-95,16,3.4),(-65,13,2.6),(165,13,2.8)]
    for i,(an,l,r) in enumerate(st): e=X(c,an+math.sin(p['tail']+i)*5,R-1+l*.7);M([[P(X(c,an,R-4),3),P(e,1.6)]],sh=.7,rad=1.5)
    M([[P(add(c,(-2,0)),R+2.6),P(add(c,(1,1)),R+2)]],rad=12,sh=.95)
    for i in range(9): an=i*40+12;M([[P(X(c,an,R-1),3.4),P(X(c,an+18,R),3)]],sh=.75+.2*(i%2),rad=2.4)
    # 大きな目
    e=add(c,(3,-1));A.put(WHITE,[[P(e,15.4)]*2],rad=12,blot=.35,blotc=YEL,drop=.6)
    b=p['blood']
    for i in range(11):
        an=i*33+8;q=X(e,an,15);A.tint(VEIN,.5+.4*b,[[P(q,.6),P(X(e,an+10,11.5),.45),P(X(e,an-4,8.4-2*b),.25)]],blur=.15)
    if b: A.tint((200,30,30),.4*b,[[P(e,14)]*2],blur=2)
    i_=add(e,(p['look'],p['lv']));A.put(IRIS,[[P(i_,7.4),P(add(i_,(.6,0)),7.2)]],rad=5,blot=.5,blotc=(90,60,30),drop=.4,lines=.4,ang=20)
    r=2.6*p['pup'];A.put(BLK,[[P(add(i_,(.6,-3.6)),r*.5),P(add(i_,(.8,0)),r),P(add(i_,(.6,3.6)),r*.5)]],rad=.5,drop=0)
    A.tint((255,255,250),.9,[[P(add(i_,(-2.6,-3.6)),1.2),P(add(i_,(-1.6,-4)),.8)]],blur=.15)
    # まぶた
    l=p['lid']
    if l>0:
        h=15.6*l
        for s in(-1,1): M(polys=[[X(e,a_,17.4) if s*math.sin(math.radians(a_))>0 else X(e,a_,17.4) for a_ in (range(180,361,20) if s<0 else range(0,181,20))]+([add(e,(12,s*(16-h)*.8)),add(e,(0,s*(16-h))),add(e,(-12,s*(16-h)*.8))] if s<0 else [add(e,(-12,s*(16-h)*.8)),add(e,(0,s*(16-h))),add(e,(12,s*(16-h)*.8))])],rad=3,sh=1.15)
        for k in range(-2,3): A.put(BLK,[[P(add(e,(k*5,-(16-h)*.95)),.7),P(add(e,(k*5.8+1.4,-(16-h)*.95+4.5)),.3)]],rad=.5,drop=0)
    # 口：目の下がさけて、歯がならぶ
    m=p['mouth']
    if m>0:
        y=9-m*3;A.put(DARK,polys=[[add(c,(-10,y+4)),add(c,(4,y)),add(c,(20,y-1)),add(c,(23,y+4+m*4)),add(c,(12,y+8+m*11)),add(c,(-4,y+7+m*9))]],rad=2,shade=.6)
        for k in range(7): o=add(c,(-6+k*4.3,y+2.6-k*.5));A.put(TOOTH,polys=[[add(o,(-1.4,0)),add(o,(1.4,-.2)),add(o,(.4,4+m*2.4))]],rad=.8,blot=.3,blotc=YEL,drop=.2)
        for k in range(6): o=add(c,(-3+k*4.2,y+7+m*(9.6-abs(k-2.6)*1.2)));A.put(TOOTH,polys=[[add(o,(-1.4,.6)),add(o,(1.4,.6)),add(o,(.2,-3.6-m*2))]],rad=.8,blot=.3,blotc=YEL,drop=.2)
    for i,(an,l_,r) in enumerate(st):
        o=X(c,an+math.sin(p['tail']+i)*5,R-1+l_*.7);M([[P(o,r+.7)]*2],rad=2,sh=.9);A.put(WHITE,[[P(o,r)]*2],rad=2,blot=.2,blotc=YEL,drop=.2)
        if p['small'] and i%4!=3: A.put(BLK,[[P(add(o,(.9+p['look']*.1,.2)),1.1)]*2],rad=.4,drop=0)
        else: A.tint(MEAT,.9,[[P(add(o,(-r,0)),.8),P(add(o,(r,0)),.8)]],blur=.3)
    im=A.finish(lift=.46)
    if p['blood']>1: [px(im,add(i_,z),cc) for z,cc in(((0,0),(255,240,200)),((1,0),(255,200,120)),((0,1),(255,200,120)),((0,-1),(255,200,120)),((-1,0),(255,200,120)),((2,0),(255,90,60)),((-2,0),(255,90,60)),((0,3),(255,90,60)),((0,-3),(255,90,60)))]
    if p['pop']:
        rs=np.random.RandomState(3)
        for i in range(26): an=rs.rand()*360;q=X(c,an,12+rs.rand()*26*p['pop']);px(im,q,((190,40,40),(120,20,26),(220,200,170))[i%3]);px(im,add(q,(1,0)),(120,20,26))
    return Image.fromarray(im,'RGBA')
idle=[Q(y=[0,1,2,1][i],tail=i*1.57,look=[4,4.6,4,3.4][i]) for i in range(4)]
creep=[Q(y=[0,1,2,1][i],tail=i*1.57+2,lid=.3,mouth=[.5,.8,1,.8][i],look=6,pup=.6,x=2) for i in range(4)]
bite=[Q(x=-6,mouth=1.2,lid=.2,look=6,tail=1),Q(x=-8,mouth=1.6,look=6,tail=1.4,pup=.5),Q(x=8,mouth=1.3,look=7,tail=4,pup=.5),Q(x=11,mouth=.25,lid=.5,look=7,tail=4.6),Q(x=5,mouth=.4,lid=.2,tail=5.4)]
charge=[Q(x=(i%2)-1,pup=1-.22*i,blood=.4+.3*i,look=6,tail=i*2.) for i in range(4)];charge[3]['blood']=1.4
beam=[Q(x=-3+i,pup=1.5,blood=2,look=7,tail=i*3) for i in range(2)]
daze=[Q(y=3+i,lid=.72+.12*(i%2),blood=1,look=-1,lv=3,tail=i*1.2,small=0) for i in range(3)]
hurt=[Q(x=-4,lid=.55,look=-4,lv=-3,tail=3,blood=.6)]
death=[Q(x=-2,lid=0,look=-5,lv=-6,blood=1,tail=2,pop=.5,pup=.5),Q(y=8,lid=.4,look=-3,lv=5,blood=1,tail=4,pop=1,small=0),Q(y=18,lid=.75,look=0,lv=6,blood=1,tail=5,pop=1.4,small=0),Q(y=28,lid=1,look=0,lv=6,blood=1,tail=5.4,small=0)]
ANIMS=dict(idle=(5,1,idle),walk=(8,1,creep),bite=(11,0,[bite[0],bite[0],bite[1],bite[1],bite[2],bite[3],bite[3],bite[4]]),charge=(6,0,charge),beam=(14,1,beam),daze=(4,1,daze),hurt=(8,0,[hurt[0],hurt[0]]),death=(7,0,death))
def save(): sheet(os.path.join(HERE,'..','..','..'),'staring_eye',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[2],creep[0],creep[2],bite[1],bite[2],bite[3],charge[1],charge[3],beam[0],daze[0],hurt[0],death[0],death[1],death[2],death[3]]
        o=Image.new('RGB',(W*4*3,H*4*3),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),3);o.paste(m,(i%4*W*3,i//4*H*3),m)
        o.save(sys.argv[1])
    else: save()
