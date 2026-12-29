"""水死火のランタン（w2_wisp 海の鬼火）。沈んだ船の灯に、おぼれた船乗りの魂がとじこめられて燃えている。ガラスの中で、炎が人の顔になって さけぶ。
くさりの先には、まだ灯をにぎっている骨の手。火だけになって突きぬける（dash）。動きは scripts/enemies/drowned_lamp.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,CX,CY=132,140,66,78
IR=(96,78,66);IRD=(34,26,34);IRL=(196,140,92);F0=(16,52,120);F1=(40,130,200);F2=(110,220,235);F3=(230,255,245);BLK=(5,8,20);BO=(206,198,176);BOD=(96,84,92);WEED=(48,88,70);GL=(150,220,225)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l)
D=dict(t=0.,y=0.,rot=0.,k=1.,j=.3,hot=0.,dash=0.,brk=0.,al=1.,red=0.,lit=1.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX,CY+p['y']);a=math.radians(p['rot']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));k=p['k'];red=p['red']
    mx=lambda c,d:tuple(int(u+(v-u)*red) for u,v in zip(c,d));f1=mx(F1,(214,60,40));f2=mx(F2,(255,170,80));f3=mx(F3,(255,244,200));f0=mx(F0,(120,20,40));iron=p['dash']<.5
    def face(c,s,j,an=0):
        q=math.radians(an);V=lambda x,y:(c[0]+(x*math.cos(q)-y*math.sin(q))*s,c[1]+(x*math.sin(q)+y*math.cos(q))*s)
        A.put(f2,[[P(V(0,-4),8.4*s),P(V(0,4),6.6*s),P(V(0,9+3*j),4*s)]],rad=6,shade=1.12,blot=.4,blotc=f3,drop=0)
        for z in(-1,1): A.put(BLK,[[P(V(z*4.6,-4),2.3*s),P(V(z*3.4,-3+1.2*j),2*s)]],rad=.6,drop=0);A.put(f3,[[P(V(z*3.9,-3.4),.8*s)]*2],rad=.4,shade=1.4,drop=0);A.tint(f0,.7,[[P(V(z*6.4,-9),.7*s),P(V(z*2.4,-7.2),.9*s)]],blur=.4)
        A.put(BLK,[[P(V(0,4.6),2.1*s),P(V(0,6+4.6*j),(2+1.7*j)*s)]],rad=.6,drop=0);A.tint(f0,.6,[[P(V(-6.4,2),.8*s),P(V(-4.6,8),.6*s)],[P(V(6.4,2),.8*s),P(V(4.6,8),.6*s)]],blur=.5)
    if not iron:
        # 火だけになって飛ぶ
        d=p['dash'];L=26*d
        for z in range(7): y=-11+z*3.7;q=[(CX+8,CY+y*.8),(CX-10-L*.4,CY+y+math.sin(t+z)*3),(CX-26-L*.8-z%3*6,CY+y*1.3+math.sin(t*1.3+z*2)*5)];A.put(f1 if z%2 else f0,[[P(q[0],8),P(q[1],5),P(q[2],.6)]],rad=4,shade=1.05,drop=0)
        for z in range(4): y=-6+z*4;A.put(f2,[[P((CX+6,CY+y),5),P((CX-14-L*.4,CY+y*1.2+math.sin(t+z*2)*3),1)]],rad=3,shade=1.1,drop=0)
        face((CX+10,CY),1.4,p['j'],-14)
        for s in(-1,1):   # 前にのばした火の手
            h=(CX+34,CY+s*13+2);A.put(f2,[[P((CX+8,CY+s*8),3),P((CX+24,CY+s*14),2.2),P(h,2.4)]],rad=1.6,shade=1.1,drop=0);[A.put(f3,[[P(h,1.3),P(X(h,-40+w*26,9),.4)]],rad=.8,drop=0) for w in range(4)]
        im=A.finish((1.,1.,1.02),lift=.42);return Image.fromarray(im,'RGBA')
    b=p['brk'];lit=p['lit']
    # 上のくさりと骨の手
    top=R(0,-27)
    for z in range(4): q=(top[0]+math.sin(t+z*.9)*z*1.2-p['rot']*.12*z,top[1]-6-z*6.4+b*z*7);A.put(IR,[[P(add(q,(-1.8 if z%2 else 0,-2.4)),1.5),P(add(q,(1.8 if z%2 else 0,2.4)),1.5)]],rad=1,blot=.4,blotc=IRD,drop=.4)
    h=(top[0]+math.sin(t+3.2)*4.4-p['rot']*.4,top[1]-32+b*34);A.put(BO,[[P(add(h,(0,4)),3.4),P(add(h,(2,-4)),2.4),P(add(h,(5,-13)),2.8)]],rad=2,blot=.5,blotc=BOD,drop=.5)
    for z in range(4): A.put(BO,[[P(add(h,(-4+z*2.6,3)),1.3),P(add(h,(-5+z*3,8)),1.2),P(add(h,(-3+z*2.2,11)),.9)]],rad=.9,blot=.5,blotc=BOD,drop=.4)
    # もれる火
    if lit>.2:
        for z in range(9): an=-90+(z-4)*(13+10*p['hot']);l=(16+z%3*6+5*math.sin(t*1.4+z*1.9))*(1+.7*p['hot'])*k;s=R((z-4)*2.6,-15);A.put(f1 if z%2 else f0,[[P(s,3.4),P(X(s,an+8*math.sin(t+z),l*.5),2.4),P(X(s,an+16*math.sin(t+z),l),.5)]],rad=2,shade=1.08,drop=0)
    # ガラスの中
    A.put((14,30,58),[[P(R(0,-8),13),P(R(0,8),15)]],rad=10,shade=.8,drop=.3)
    if lit>.2:
        for z in range(6): s=R(-9+z*3.6,14);A.put(f1,[[P(s,4),P(X(s,-90+9*math.sin(t+z),20*k+z%2*6),.8)]],rad=3,shade=1.1,drop=0)
        face(R(0,0),1.06*k,p['j'],p['rot']);A.tint(f2,.3*lit,[[P(R(0,0),17)]*2],blur=7)
    # 中から ガラスをおす手
    if lit>.2:
        for s in(-1,1): h=R(s*11,6-4*p['j']);A.put(f3,[[P(h,2)]*2],rad=1.2,drop=0);[A.put(f3,[[P(h,.9),P(X(h,-90+s*8+(w-1.5)*22,5),.4)]],rad=.6,drop=0) for w in range(4)]
    # 鉄のわく
    I=lambda tt=(),polys=(),sh=1,**kk:A.put(IR,tt,polys,shade=sh,**dict(dict(rad=2.2,blot=.55,blotc=IRL,grit=.3,drop=.5),**kk))
    for s in(-1,1): I([[P(R(s*11,-15),1.7),P(R(s*(17+b*6),0),1.7),P(R(s*13,19),1.7)]])
    I([[P(R(0,-15),1.1),P(R(0,-9),1.1)],[P(R(0,15),1.1),P(R(0,19),1.1)]],rad=1)
    I(polys=[[R(-14,-13),R(-10,-21),R(-4,-25),R(4,-25),R(10,-21),R(14,-13)]],rad=4);I([[P(R(-15,-13),2.2),P(R(15,-13),2.2)]]);I([[P(R(-3.4,-26),1.5),P(R(0,-31),1.5),P(R(3.4,-26),1.5)]],rad=1)
    I(polys=[[R(-15,17),R(15,17),R(12,26),R(-12,26)]],rad=3);I([[P(R(-16,18),2.4),P(R(16,18),2.4)]]);I([[P(R(-9,27),1.8),P(R(-10,31),1.2)],[P(R(9,27),1.8),P(R(10,31),1.2)]],rad=1)
    A.tint((240,255,255),.75,[[P(R(-9,-8),1.3),P(R(-11,3),1.5),P(R(-9,8),.8)]],blur=.5)
    A.tint((225,250,255),.8,[[P(R(8,-10),.5),P(R(4,-4),.5),P(R(9,2),.5),P(R(5,9),.5)],[P(R(4,-4),.4),P(R(-1,-7),.4)]],blur=.15)
    # 海そう・ふじつぼ
    for z,(x,l) in enumerate(((-12,20),(-6,13),(9,24),(13,12))): q=R(x,25);A.put(WEED,[[P(q,2),P((q[0]+3*math.sin(t+z),q[1]+l*.55),1.8),P((q[0]+5*math.sin(t+z+1),q[1]+l),.5)]],rad=1.2,blot=.5,blotc=IRD,drop=.4)
    for x,y in((-12,22),(-8,20),(11,-17),(6,-22)): A.put(BO,[[P(R(x,y),2)]*2],rad=1.3,blot=.4,blotc=BOD,drop=.3);A.put(BLK,[[P(R(x,y),.8)]*2],rad=.3,drop=0)
    im=A.finish((1.,1.,1.02),lift=.42).copy()
    if p['al']<1: im[...,3]=(im[...,3]*p['al']).astype(im.dtype)
    return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n
idle=[Q(t=c(i,6),y=2*math.sin(c(i,6)),rot=5*math.sin(c(i,6)),j=.3+.2*math.sin(c(i,6))) for i in range(6)]
spit=[Q(rot=-14,j=.4,hot=.4),Q(rot=-22,j=.2,hot=.9,red=.5,t=1),Q(rot=-24,j=.2,hot=1.1,red=.9,t=2),Q(rot=16,j=1.3,hot=.6,red=.4,t=3),Q(rot=10,j=1.,hot=.3,t=4)]
gather=[Q(k=.8,j=.5,hot=.6,red=.5,rot=[-4,4,-6,6][i],t=i*1.7) for i in range(4)]
dash=[Q(dash=1.,j=1.2,t=i*1.6) for i in range(4)]
dim=[Q(lit=0,k=.4,rot=10*math.sin(c(i,4)),y=2,t=c(i,4)) for i in range(4)]
hurt=[Q(rot=24,j=1.4,hot=.8,k=.8),Q(rot=-10,j=.9,hot=.3)]
death=[Q(rot=-20,j=1.6,hot=1.4,k=1.1),Q(rot=30,j=1.6,hot=1.6,k=.9,brk=.3,t=1,y=6),Q(rot=60,lit=0,brk=.8,y=0,t=2),Q(rot=82,lit=0,brk=1,y=5,t=2),Q(rot=84,lit=0,brk=1,y=6,t=2,al=.7)]
ANIMS=dict(idle=(7,1,idle),walk=(7,1,idle),spit=(7,0,spit),gather=(12,1,gather),dash=(14,1,dash),dim=(6,1,dim),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'drowned_lamp',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],idle[2],spit[2],spit[3],gather[1],dash[0],dash[2],dim[1],hurt[0],death[1],death[2],death[3]]
        o=Image.new('RGB',(W*6*2,H*2*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%6*W*2,i//6*H*2),m)
        o.save(sys.argv[1])
    else: save()
