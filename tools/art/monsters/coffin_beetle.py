"""棺を背おう虫（w3_beetle よろい虫）。背中のからが ひつぎになった、大きなかぶと虫。ひつぎの中には、まだ動く死人がいる。
正面からの剣は はじく。動きは scripts/enemies/coffin_beetle.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=250,150,136,116
SH=(74,62,72);SHD=(18,14,26);SHL=(150,120,130);WD=(134,92,58);WDD=(44,26,26);IR=(112,112,120);IRD=(40,38,50);SK=(178,166,136);SKD=(80,66,70);CL=(120,110,100);CLD=(44,38,46);BLK=(6,6,12);RED=(255,80,50);BEL=(140,100,70);BED=(50,30,34);TO=(226,214,184);GOL=(200,160,80)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=30,rot=0.,t=0.,lid=0.,cor=0.,hd=0.,lp=None,fl=0,arm=0.,dead=0.,j=.2)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];o=(CX+p['x'],G-p['h']);a=math.radians(p['rot']);R=lambda x,y:(o[0]+x*math.cos(a)-y*math.sin(a),o[1]+x*math.sin(a)+y*math.cos(a));w=math.sin(t)
    def leg(x,i,sh):
        s=R(x,6)
        if p['fl']: k=R(x+(i-1)*9+5*math.sin(t*2+i*2),26);f=R(x+(i-1)*15+9*math.sin(t*2+i*2+1),42+4*math.cos(t*2+i))
        else:
            ph=(p['lp'] if p['lp'] is not None else 0)+i*2.1+(1.6 if sh<.8 else 0);mv=p['lp'] is not None;f=(o[0]+x+(i-1)*17+(9*math.cos(ph) if mv else 0),G-2-(max(0,7*math.sin(ph)) if mv else 0));k=(s[0]+(i-1)*15+(4 if i==1 else 0),min(s[1]-6,f[1]-24))
        A.put(SH,[[P(s,4.6),P(k,3.8)],[P(k,3.6),P(mid(k,f,.6),2.6),P(f,1.2)]],rad=2.6,shade=sh,blot=.45,blotc=SHD,drop=.45)
        for z in range(3): q=mid(k,f,.3+z*.2);A.put(SHL,[[P(q,1.1),P(add(q,(-4,-2)),.4)]],rad=.7,shade=sh,drop=.2)
        for z in(-1,1): A.put(SHD,[[P(f,1.3),P(add(f,(4*z,1.4)),.5)]],rad=.6,shade=1.4*sh,drop=0)
    for i,x in enumerate((-30,-2,24)): leg(x+5,i,.62)
    # はら
    A.put(BEL,[[P(R(-52,2),9),P(R(-20,8),13),P(R(22,7),12)]],rad=9,blot=.55,blotc=BED,grit=.2,drop=.5)
    for z in range(6): q=R(-48+z*12,2);A.tint(BED,.8,[[P(q,1),P(R(-47+z*12,18),1.4)]],blur=.5)
    # ひつぎ：下の箱
    V=lambda u,v:R(u,v)
    A.put(WD,polys=[[V(-66,-26),V(26,-30),V(30,-6),V(24,2),V(-58,3),V(-68,-8)]],rad=5,blot=.6,blotc=WDD,grit=.3,lines=.7,ang=2,drop=.55)
    lid=p['lid'];hx,hy=24,-29;b=math.radians(lid);Ld=lambda u,v:V(hx+(u-hx)*math.cos(b)-(v-hy)*math.sin(b),hy+(u-hx)*math.sin(b)+(v-hy)*math.cos(b))
    if lid>4:
        A.put(BLK,polys=[[V(-64,-27),V(24,-31),V(24,-22),V(-62,-18)]],rad=1,drop=0)
        c=p['cor'];hp=V(-12,-26);an=-168+100*c;ch=X(hp,an+p['rot'],24);hd=X(ch,an+12+p['rot'],13)   # 死人
        A.put(CL,[[P(V(8,-26),5),P(hp,6)],[P(hp,6.4),P(mid(hp,ch,.5),5.6),P(ch,7.4)]],rad=5,blot=.6,blotc=CLD,grit=.2,lines=.4,drop=.5)
        ar=p['arm'];sg=-1
        for k,sh in((-2,.75),(3,1.)):
            s0=add(ch,(k*.6,k));e=X(s0,180-30*(1-ar)+k*3+p['rot'],15);q=X(e,180+24*(1-ar)-10*ar+k*4+p['rot'],14+6*ar);A.put(SK,[[P(s0,3.4),P(e,2.6),P(q,2)]],rad=2,shade=sh,blot=.5,blotc=SKD,drop=.45);[A.put(SK,[[P(q,1.4),P(X(q,150+z*24+p['rot'],6.4),.6)]],rad=.9,shade=sh,drop=.3) for z in range(4)]
        A.put(SK,[[P(ch,3),P(hd,3)]],rad=2,drop=.3);A.put(SK,[[P(hd,7),P(add(hd,(-3,4)),5)]],rad=5,blot=.55,blotc=SKD,grit=.16,drop=.5)
        for z in(-4.6,.4): A.put(BLK,[[P(add(hd,(z,-.6)),1.7)]*2],rad=.5,drop=0);A.put(RED,[[P(add(hd,(z,-.6)),.6)]*2],rad=.3,shade=1.3,drop=0)
        A.put(BLK,[[P(add(hd,(-3.6,5)),1.6),P(add(hd,(-3.8,7+2*ar)),1.7+ar)]],rad=.5,drop=0)
        for z in range(5): A.put(CLD,[[P(add(hd,(2+z*1.2,-5+z)),1.4),P(add(hd,(6+z,4+z*3+w)),.5)]],rad=.8,shade=1.2,drop=.2)
    # ふた（せなかの から）
    pl=[(-70,-27),(28,-31),(24,-41),(4,-50),(-28,-51),(-60,-41)];A.put(WD,polys=[[Ld(*q) for q in pl]],rad=8,shade=1.06,blot=.55,blotc=WDD,grit=.3,lines=.8,ang=2-lid,drop=.6)
    for u in(-50,-10): A.put(IR,[[P(Ld(u,-28),2.2),P(Ld(u+1,-40),2.2),P(Ld(u+3,-49),1.8)]],rad=1.4,blot=.5,blotc=IRD,drop=.4);[A.put(GOL,[[P(Ld(u+z*.5,-31-z*8),1.1)]*2],rad=.7,drop=.2) for z in range(3)]
    A.put(GOL,[[P(Ld(-30,-45),1.8),P(Ld(-30,-32),1.8)],[P(Ld(-36,-41),1.6),P(Ld(-24,-41),1.6)]],rad=1.2,blot=.4,blotc=WDD,drop=.4)
    # むねと 頭
    A.put(SH,[[P(R(22,-18),13),P(R(38,-10),12),P(R(36,2),9)]],rad=10,blot=.45,blotc=SHD,grit=.12,drop=.6);A.tint(SHL,.6,[[P(R(24,-27),2),P(R(38,-20),1.6)]],blur=1.4)
    hb=math.radians(p['hd']);c=R(48,-4);U=lambda x,y:(lambda q:(c[0]+q[0]*math.cos(a+hb)-q[1]*math.sin(a+hb),c[1]+q[0]*math.sin(a+hb)+q[1]*math.cos(a+hb)))((x,y))
    A.put(SH,[[P(U(-4,0),9),P(U(5,2),8)]],rad=7,blot=.45,blotc=SHD,drop=.6)
    A.put(SH,[[P(U(4,-5),5.4),P(U(20,-10),4.6),P(U(36,-22),3.6),P(U(46,-38),2)],[P(U(46,-38),2),P(U(52,-44),.6)],[P(U(45,-37),2),P(U(42,-47),.6)]],rad=3.6,blot=.4,blotc=SHD,grit=.1,drop=.6);A.tint(SHL,.7,[[P(U(8,-10),1),P(U(22,-14),1),P(U(35,-25),.8)]],blur=.8)
    A.put(SH,[[P(U(-4,-8),3),P(U(-2,-18),2),P(U(4,-25),.6)]],rad=2,blot=.4,blotc=SHD,drop=.4)
    # くぎで とめられた 人の顔
    A.put(SK,[[P(U(8,0),6.2),P(U(9,6),4.6)]],rad=4.4,blot=.55,blotc=SKD,grit=.16,drop=.5)
    for u,v in((6,-1),(11.6,-1)): A.put(BLK,[[P(U(u,v),1.7)]*2],rad=.5,drop=0);A.put(RED,[[P(U(u+.2,v),.75)]*2],rad=.4,shade=1.4 if p['dead']<.6 else .3,drop=0)
    A.put(BLK,[[P(U(9.4,5.6),1.8),P(U(9.6,7+5*p['j']),1.8+p['j'])]],rad=.5,drop=0)
    for u,v in((3.4,-4.4),(13.6,-4.4)): A.put(IR,[[P(U(u,v),1.3)]*2],rad=.8,shade=1.3,drop=.2)
    for z in(-1,1): A.put(SHL,[[P(U(7+z*2,11),1.6),P(U(13+z*3,15+2*w*z),1.2),P(U(17,12+z*3),.5)]],rad=1,shade=.8,drop=.3)
    for i,x in enumerate((-30,-2,24)): leg(x,i,1.)
    im=A.finish((1.,1.,1.02),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c=lambda i,n:i*math.tau/n;S=math.sin;C=math.cos
idle=[Q(t=c(i,4),h=30+.7*S(c(i,4)),hd=3*S(c(i,4)),lid=max(0,3*S(c(i,4)))) for i in range(4)];walk=[Q(t=c(i,6),lp=c(i,6),h=30+1.2*abs(S(c(i,6))),rot=1.6*S(c(i,6)),hd=2) for i in range(6)]
toss=[Q(hd=16,h=26,rot=4,x=-3),Q(hd=26,h=24,rot=7,x=-6,t=1,j=.6),Q(hd=28,h=24,rot=7,x=-7,t=1.4,j=.7),Q(hd=-26,h=33,rot=-10,x=12,t=2,j=1),Q(hd=-34,h=34,rot=-12,x=13,t=3,j=1),Q(hd=-8,h=31,rot=-4,x=5)]
scrape=[Q(hd=18,h=26+(i%2),rot=5,x=-4+(i%2)*2,lp=c(i,2)*1.3,t=i*1.6,j=.8) for i in range(4)];rush=[Q(hd=20,h=27+(i%2),rot=5,lp=c(i,4),t=i*1.6,j=1,x=4) for i in range(4)]
back=[Q(lid=26,cor=.2,t=0,arm=0),Q(lid=50,cor=.75,arm=0,t=1),Q(lid=53,cor=.85,arm=0,t=1.4),Q(lid=50,cor=.35,arm=1,t=2,rot=-3),Q(lid=50,cor=.32,arm=1,t=3,rot=-3),Q(lid=30,cor=.2,arm=.2,t=4)]
flip=[Q(fl=1,rot=180+4*S(c(i,4)),h=50,t=c(i,4),j=1,hd=8*S(c(i,4)),x=2) for i in range(4)]
hurt=[Q(rot=-10,h=32,lid=20,cor=.2,hd=-14,j=1),Q(rot=-4,lid=10,hd=-6,j=.6)]
death=[Q(rot=-12,h=34,lid=40,cor=.4,j=1.2,hd=-20),Q(rot=6,h=20,lid=54,cor=.8,arm=.6,j=1,t=1,dead=.7,hd=14),Q(rot=3,h=16,lid=56,cor=.45,arm=.8,t=2,dead=1,hd=18),Q(rot=3,h=14,lid=56,cor=.12,arm=.3,t=2,dead=1,hd=20),Q(rot=3,h=14,lid=56,cor=.1,arm=.3,t=2,dead=1,hd=20)]
ANIMS=dict(idle=(5,1,idle),walk=(9,1,walk),toss=(7,0,toss),scrape=(10,1,scrape),rush=(13,1,rush),back=(7,0,back),flip=(9,1,flip),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'coffin_beetle',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[1],toss[2],toss[3],rush[0],back[1],back[3],flip[0],death[3]]
        o=Image.new('RGB',(W*3*2,H*3*2),(48,52,66))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%3*W*2,i//3*H*2),m)
        o.save(sys.argv[1])
    else: save()
