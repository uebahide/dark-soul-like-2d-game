"""鎖の火竜（dragon）。鍛冶場の炉に火を入れるために、くさりでつながれた やせた竜。つばさは破れ、のどと腹の中で火が燃える。
動きは scripts/enemies/dragon.gd。口の場所は MOUTH（絵の中の場所。右向き）"""
import os,sys;sys.dont_write_bytecode=True
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=360,200,184,170
HIDE=(112,54,44);HIDED=(38,18,24);BEL=(168,126,92);HORN=(196,176,140);IRON=(100,100,110);RUST=(130,70,44);MEM=(128,44,34);MEMD=(48,14,20);FIRE=(255,120,30);YEL=(255,230,140);BLK=(8,3,5);TOOTH=(236,224,196);RED=(190,36,20)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=52,pit=-4,nk=(-52,-24,8),hd=16,jaw=2,gl=.3,w=.25,legs=((34,0),(20,0),(-40,0),(-56,0)),tail=0,wf=0)
def Q(**k): d=dict(D);d.update(k);return d
def ik(o,q,l1,l2,s):
    dx,dy=q[0]-o[0],q[1]-o[1];L=max(.1,math.hypot(dx,dy));L_=min(L,l1+l2-.05);c=(l1*l1+L_*L_-l2*l2)/(2*l1*L_);an=math.atan2(dy,dx)+s*math.acos(max(-1,min(1,c)));return (o[0]+math.cos(an)*l1,o[1]+math.sin(an)*l1)
def skel(p):
    c=(CX+p['x']-8,G-p['h']);a=math.radians(p['pit']);B=lambda u,v:(c[0]+u*math.cos(a)-v*math.sin(a),c[1]+u*math.sin(a)+v*math.cos(a));n=[B(36,-6)]
    for k,l in zip(p['nk'],(22,22,20)): n.append(X(n[-1],k,l))
    return c,B,n
def mouth(p): c,B,n=skel(p);return X(n[-1],p['hd'],26)
def fig(p):
    A=Parts(W,H);c,B,n=skel(p);gl=p['gl']
    S=lambda t=(),polys=(),sh=1,**k:A.put(HIDE,t,polys,shade=sh,**dict(dict(rad=5,blot=.6,blotc=HIDED,grit=.22,drop=.55),**k))
    def leg(o,fx,fy,front,far):
        sh=.5 if far else 1;ft=(CX+p['x']+fx,min(G-3,G-3-fy));k=ik(o,ft,24,24,1 if front else -1);S([[P(o,9 if not front else 7.4),P(mid(o,k,.55),6.6),P(k,4)]],sh=sh);an=mid(k,ft,.62,-3 if front else -5);S([[P(k,4.2),P(an,3),P(ft,3.6)]],sh=sh,rad=3)
        for j in range(4): z=add(ft,(3+j*3.2-2,.6));S([[P(add(ft,(-1,-1)),2.4),P(z,1.9)]],sh=sh,rad=1.6);A.put(HORN,polys=[[add(z,(0,-1.6)),add(z,(5,2)),add(z,(-.6,1.6))]],rad=.8,shade=sh)
        return ft
    def wing(o,sh,w):         # 破れたつばさ。w:0=たたむ 1=ひろげる
        e=X(o,-118+w*-10,36+w*8);hd=X(e,-176+w*52 if w>.5 else -200+w*30,34+w*18);tips=[X(hd,150-w*30-i*(20+w*12)+ (0 if w>.5 else 20),(50+w*24)-i*6) for i in range(4)]
        A.put(MEM,polys=[[o,e,hd,tips[0],mid(tips[0],tips[1],.5,2) if 0 else add(mid(tips[0],tips[1],.5),(4,-9)),tips[1],add(mid(tips[1],tips[2],.45),(5,-12)),add(mid(tips[1],tips[2],.6),(3,-3)),tips[2],add(mid(tips[2],tips[3],.5),(4,-10)),tips[3],add(o,(-14,10))]],rad=2.6,shade=sh*.95,lines=.2,ang=110,blot=.6,blotc=MEMD,drop=.4)
        for i,z in enumerate(((.5,.5),(.35,.7),(.62,.3))): q=mid(mid(hd,tips[i],z[0]),mid(o,tips[i+1 if i<3 else 3],z[1]),.5);A.put(BLK,polys=[[add(q,(-3,-5)),add(q,(2,-3)),add(q,(3,5)),add(q,(-2,4))]],rad=.6,drop=0)
        for t in tips: S([[P(hd,1.9),P(mid(hd,t,.5),1.4),P(t,.7)]],sh=sh,rad=1.2,drop=.3)
        S([[P(o,5.4),P(mid(o,e,.5),3.8),P(e,3.2),P(hd,2.6)]],sh=sh,rad=2.6);A.put(HORN,[[P(hd,1.6),P(X(hd,-60,8),.4)]],rad=1,shade=sh)
    ls=p['legs'];wing(B(14,-17),.55,p['w']*.9);leg(B(28,2),*ls[1],True,True);leg(B(-32,2),*ls[3],False,True)
    # しっぽ
    t0=B(-40,-4);q=[P(t0,9)]+[P((t0[0]-14-i*15,min(G-4,t0[1]+4+i*8+math.sin(p['tail']+i*.9)*6)),7.4-i*1.25) for i in range(6)];S([q],rad=6);z=q[-1];A.put(HORN,polys=[[(z[0]+3,z[1]-3),(z[0]-14,z[1]-7),(z[0]-8,z[1]),(z[0]-13,z[1]+3 if z[1]<G-5 else z[1]-1),(z[0]+2,z[1]+2)]],rad=1.4,blot=.4,blotc=HIDED)
    # 胴：あばらが うき出る
    S([[P(B(-38,-4),12),P(B(-16,-5),13),P(B(10,-4),17),P(B(30,-5),13)]],rad=11);A.put(BEL,[[P(B(-30,6),5),P(B(-6,8),6),P(B(16,11),7),P(B(34,4),5)]],rad=5,blot=.5,blotc=HIDE,drop=0,shade=.85)
    A.tint(FIRE,min(1,gl*.9),[[P(B(4,4),6),P(B(20,4),7)]],blur=4)
    for k in range(7): u=-14+k*6.4;S([[P(B(u,-14),1.4),P(B(u+3.4,-2),2),P(B(u+1,9),1.2)]],rad=1.6,sh=1.12,drop=.6)
    for k in range(6): u=-11+k*6.4;A.tint(FIRE,min(1,gl),[[P(B(u+2,-4),.8),P(B(u+1.4,6),.9)]],blur=.7)
    for k in range(9): u=-40+k*9;b=B(u,-17 if -20<u<30 else -14);A.put(HORN,polys=[[add(b,(-3.4,2)),add(b,(-5,-7-(k%2)*3)),add(b,(3,2))]],rad=1.2,blot=.4,blotc=HIDED)
    # 首
    nn=[P(n[0],12),P(n[1],8.6),P(n[2],7),P(n[3],6.4)];S([nn],rad=6);A.put(BEL,[[P(add(n[0],(5,7)),4.4),P(add(n[1],(5,5)),3.8),P(add(n[2],(2,5)),3.2),P(add(n[3],(-1,5)),2.6)]],rad=3,blot=.5,blotc=HIDE,drop=0,shade=.95)
    A.tint(FIRE,min(1,gl*1.1),[[P(add(n[0],(4,5)),4),P(add(n[1],(4,4)),3.6),P(add(n[2],(1,4)),3),P(add(n[3],(0,4)),2.6)]],blur=1.8);A.tint(YEL,min(1,max(0,gl-.4)*1.5),[[P(add(n[0],(4,5)),1.6),P(add(n[1],(4,4)),1.6),P(add(n[2],(1,4)),1.4),P(add(n[3],(0,4)),1.2)]],blur=1)
    sp=spline([(a_[0],a_[1],0) for a_ in n],4)
    for i in range(1,len(sp)-1,2): z=sp[i];d=sp[i+1]-sp[i-1];l=math.hypot(d[0],d[1])+.01;nx,ny=d[1]/l,-d[0]/l;r=11-6*i/len(sp);b=(z[0]+nx*r,z[1]+ny*r);A.put(HORN,polys=[[(b[0]-d[0]/l*3-nx*2,b[1]-d[1]/l*3-ny*2),(b[0]+nx*7-d[0]/l*5,b[1]+ny*7-d[1]/l*5),(b[0]+d[0]/l*3-nx*2,b[1]+d[1]/l*3-ny*2)]],rad=1,blot=.4,blotc=HIDED)
    # 首輪とくさり
    z=mid(n[0],n[1],.8);d=math.atan2(n[1][1]-n[0][1],n[1][0]-n[0][0])+math.pi/2;A.put(IRON,[[P((z[0]+math.cos(d)*10,z[1]+math.sin(d)*10),2.8),P(z,3.2),P((z[0]-math.cos(d)*10,z[1]-math.sin(d)*10),2.8)]],rad=2.2,blot=.6,blotc=RUST,grit=.25);z=(z[0]+math.cos(d)*11,z[1]+math.sin(d)*11)
    for i in range(7): A.put(IRON,[[P((z[0]-i*.8+math.sin(p['tail'])*i*.5,z[1]+i*4),1.8 if i%2 else 1.1),P((z[0]-i*.8+math.sin(p['tail'])*i*.5,z[1]+i*4+3),1.8 if i%2 else 1.1)]],rad=1,shade=1.1 if i%2 else .7,blot=.6,blotc=RUST)
    # 頭
    q=math.radians(p['hd']);o=n[3];R=lambda x,y:(o[0]+x*math.cos(q)-y*math.sin(q),o[1]+x*math.sin(q)+y*math.cos(q));jw=p['jaw'];j=math.radians(jw*4);J=lambda x,y:R(-1+x*math.cos(j)-y*math.sin(j),4+x*math.sin(j)+y*math.cos(j))
    for s,sh in((3,.6),): A.put(HORN,[[P(R(-3,-6),2.4),P(R(-13,-11+s),2),P(R(-23,-9+s),1.2),P(R(-30,-14+s),.4)]],rad=1.8,shade=sh,blot=.4,blotc=HIDED)
    S([[P(J(0,1),4.4),P(J(12,2),3),P(J(24,1),2)]],rad=2.6,sh=.9)
    if jw>1: A.put(BLK,polys=[[R(2,2),R(26,1),J(24,0),J(2,0)]],rad=1,drop=0);A.tint(FIRE,min(1,gl*1.2),[[P(R(5,4+jw*.4),2+jw*.3),P(R(16,3+jw*.7),1.4+jw*.25)]],blur=1.4);A.tint(YEL,min(1,max(0,gl-.3)*1.5),[[P(R(4,4+jw*.4),1.4+jw*.15)]*2],blur=.8)
    for k in range(6): A.put(TOOTH,polys=[[J(6+k*3.3,0),J(8.4+k*3.3,0),J(7.6+k*3.3,-3.6-(k%3==1)*2)]],rad=.5,drop=0)
    S([[P(R(-3,-1),7),P(R(6,-2),6),P(R(17,-.6),3.8),P(R(26,.4),3)]],rad=4.6);S([[P(R(1,-6),2.4),P(R(9,-6.4),2),P(R(14,-4),1)]],rad=1.8,sh=1.15);S([[P(R(25,-1.6),2)]*2],rad=1.4,sh=1.1);A.put(BLK,[[P(R(26.4,-1.6),.7)]*2],rad=.4,drop=0)
    for k in range(6): A.put(TOOTH,polys=[[R(6+k*3.6,2.2),R(8.8+k*3.6,2),R(7.8+k*3.6,6.2+(k%3==1)*2.4)]],rad=.5,drop=0)
    A.put(BLK,[[P(R(6,-3.2),1.9)]*2],rad=.6,drop=0);A.tint(YEL,1,[[P(R(6.4,-3.2),1.1)]*2],blur=.3)
    A.put(HORN,[[P(R(-3,-5),2.8),P(R(-13,-12),2.3),P(R(-24,-12),1.5),P(R(-33,-19),.4)]],rad=2,blot=.4,blotc=HIDED);[A.put(HORN,polys=[[R(-4-k*2,1+k*3),R(-13-k*2,-1+k*4),R(-5-k*2,4+k*3)]],rad=1,blot=.4,blotc=HIDED) for k in range(3)]
    leg(B(26,4),*ls[0],True,False);leg(B(-34,2),*ls[2],False,False);wing(B(8,-16),1,p['w'])
    # 足かせ
    im=A.finish((1.03,.98,.97),lift=.42);r=np.random.RandomState(int(p['h']*9+gl*7)%99);m=R(20,6)
    if gl>.6:
        for i in range(10): px(im,(m[0]+r.randint(-14,14),m[1]+r.randint(-12,12)),[(255,160,50),(255,230,130),(220,60,20)][i%3])
    return Image.fromarray(im,'RGBA')
def wl(t,s=1): o=[];[o.append((x+math.cos(t+f)*11*s,max(0,math.sin(t+f))*8)) for x,f in((34,0),(20,math.pi),(-40,math.pi*1.1),(-56,.1))];return tuple(o)
idle=[Q(h=52+[0,.8,1.4,.8][i],nk=(-52+i%3,-24,8),jaw=[1,2,3,2][i],gl=[.25,.32,.4,.32][i],tail=i*1.57,w=.2+.03*(i%3)) for i in range(4)];walk=[Q(legs=wl(i/8*6.283),h=51+abs(math.sin(i/8*6.283))*2,tail=i/8*6.283,nk=(-46+math.sin(i/8*6.283)*3,-20,8),jaw=2) for i in range(8)]
b0=Q(nk=(-100,-70,-20),hd=20,jaw=7,x=-8,h=48,pit=-10,gl=.5,w=.5);b1=Q(nk=(-14,8,10),hd=8,jaw=9,x=14,h=46,pit=6,legs=((48,0),(30,0),(-52,0),(-66,0)),gl=.5,w=.35);bite=[Q(nk=(-76,-50,0),jaw=4),b0,b0,b0,b0,b1,dict(b1,jaw=1),dict(b1,jaw=1),Q(nk=(-34,-10,8))]
f0=Q(nk=(-96,-60,-10),hd=26,jaw=1,h=54,pit=-12,gl=.9,w=.6,x=-6);br=[dict(f0,gl=.5),dict(f0,gl=.8),dict(f0,gl=1.1),dict(f0,gl=1.3)]+[Q(nk=(-40,-6,18),hd=24+i%2*2,jaw=9,gl=1.3,h=50,pit=2,w=.45,x=6) for i in range(4)]
bf0=Q(w=1,nk=(-70,-40,0),hd=6,jaw=6,h=62,pit=-22,legs=((38,20),(24,26),(-34,0),(-52,0)),x=-4,gl=.5);bf=[Q(w=.6,h=48),bf0,bf0,dict(bf0,h=64),Q(w=.05,nk=(-30,-6,6),h=44,pit=4,jaw=7,gl=.5),Q(w=.05,nk=(-30,-6,6),h=44,pit=4,jaw=7,gl=.5),Q()]
tired=[Q(nk=(10,30,28),hd=30,jaw=6+i*2,h=36,pit=6,gl=.12,w=.05,legs=((44,0),(28,0),(-46,0),(-62,0)),tail=i) for i in(0,1)]
hurt=[Q(nk=(-84,-50,-30),hd=-20,jaw=8,x=-6,gl=.5,w=.5)]*2;death=[hurt[0],dict(tired[0],h=30),Q(nk=(16,20,14),hd=10,jaw=5,h=22,pit=2,gl=.2,w=0,legs=((52,0),(38,0),(-52,0),(-70,0))),Q(nk=(26,10,2),hd=4,jaw=6,h=17,pit=2,gl=0,w=0,legs=((58,0),(44,0),(-56,0),(-74,0)))]
ANIMS=dict(idle=(4,1,idle),walk=(8,1,walk),bite=(10,0,bite),breath=(7,0,br),buffet=(9,0,bf),tired=(3,1,tired),hurt=(8,0,hurt),death=(5,0,death))
def save():
    with Pool() as q: sheet(os.path.join(HERE,'..','..','..'),'chained_dragon',{n:(f,l,q.map(fig,ps)) for n,(f,l,ps) in ANIMS.items()},8)
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],b0,b1,f0,br[5],bf0,bf[4],tired[1],hurt[0],death[3]];print('mouth',[tuple(round(v) for v in (mouth(p)[0]-CX,mouth(p)[1]-G)) for p in (br[5],b1)])
        with Pool() as q: I=q.map(fig,T)
        o=Image.new('RGB',(int(W*4*1.5),int(H*3*1.5)),(38,40,52))
        for i,m in enumerate(I): m=preview(m,2).resize((int(W*1.5),int(H*1.5)),Image.LANCZOS);o.paste(m,(int(i%4*W*1.5),int(i//4*H*1.5)),m)
        o.save(sys.argv[1])
    else: save()
