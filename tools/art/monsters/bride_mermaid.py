"""裂け顔の花嫁人魚（w2_mermaid）。結婚式の日に町ごと沈んだ花嫁。ベールの下のきれいな顔は、たてに裂けて口になる。
動きは scripts/enemies/bride_mermaid.gd"""
import os,sys;sys.dont_write_bytecode=True
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
W,H,G,CX=232,150,138,108
SK=(188,196,188);SKD=(84,98,116);TL=(62,116,112);TLD=(18,40,62);TLL=(150,196,160);FIN=(110,70,112);FIND=(48,22,58);DR=(206,200,188);DRD=(96,92,112);VL=(214,218,220);VLD=(120,130,150);HR=(40,54,52);HRD=(12,16,24);BLK=(6,6,12);GUM=(150,40,58);TOOTH=(234,226,204);EYE=(240,220,120);FLW=(168,60,74);NOTE=(180,240,230)
P=lambda q,r:(q[0],q[1],r);X=lambda o,an,l:(o[0]+math.cos(math.radians(an))*l,o[1]+math.sin(math.radians(an))*l);mid=lambda a,b,t,o=0:(a[0]+(b[0]-a[0])*t+o,a[1]+(b[1]-a[1])*t)
D=dict(x=0,h=34,lean=0,t=0.,split=0.,sing=0.,na=70,ne=-50,fa=50,fe=-40,hd=0,tail=0.,veil=0.,low=0.,flow=0.)
def Q(**k): d=dict(D);d.update(k);return d
def fig(p):
    A=Parts(W,H);t=p['t'];w=math.sin(t);hip=(CX+p['x'],G-p['h']);a=math.radians(p['lean']);T=lambda u,v:(hip[0]+v*math.sin(a)+u*math.cos(a),hip[1]-v*math.cos(a)+u*math.sin(a));fl=p['flow']
    S=lambda tt=(),polys=(),sh=1,**k:A.put(SK,tt,polys,shade=sh,**dict(dict(rad=3,blot=.45,blotc=SKD,grit=.08,drop=.5),**k));Dr=lambda polys=(),tt=(),sh=1,**k:A.put(DR,tt,polys,shade=sh,**dict(dict(rad=3,blot=.5,blotc=DRD,grit=.12,lines=.3,ang=82,drop=.5),**k))
    # 尾：腰 → うしろへ → 床でとぐろ
    k=p['tail'];lo=p['low']
    if k<=0: ctl=[hip,add(hip,(-6,12)),(hip[0]-20,G-12),(hip[0]-10,G-6),(hip[0]+14,G-6.6),(hip[0]+27,G-12),(hip[0]+4,G-20),(hip[0]-28,G-13),(hip[0]-48,G-8),(hip[0]-60,G-13-3*w)]
    else: ctl=[hip,add(hip,(-8,12)),(hip[0]-18,G-10),(hip[0]-2,G-6),(hip[0]+18,G-8),(hip[0]+18+14*k,G-12-18*k*(1-k)*2),(hip[0]+20+34*k,G-14-26*(1-k)),(hip[0]+22+52*k,G-10-44*(1-k))]
    Z=spline(ctl,9);n=len(Z)
    def tail(i0,i1,sh=1):
        Tb=[P(q,max(2.2,9.6*(1-.74*(i/(n-1))))) for i,q in enumerate(Z)][i0:i1];A.put(TL,[Tb],rad=7,shade=sh,blot=.5,blotc=TLD,grit=.16,drop=.6);A.tint(TLL,.4,[[(x,y+r*.4,r*.3) for x,y,r in Tb]],blur=1.4)
        for j in range(0,len(Tb)-1,2):
            x,y,r=Tb[j]
            for z in(-.5,0,.5): A.tint(TLD,.55,[[(x+z*r*.9-1,y+z*r*.6,.5),(x+z*r*.9+1,y+z*r*.6+1.2,.5)]],blur=.3)
    e=Z[-1];e0=Z[-4];an=math.degrees(math.atan2(e[1]-e0[1],e[0]-e0[0]))
    for s in(-1,1):
        q=X(e,an+s*34,19);A.put(FIN,polys=[[e,X(e,an+s*12,9),X(e,an+s*16,17),X(q,an+s*20,3),X(e,an+s*52,14),X(e,an+s*66,6)]],rad=1.6,shade=.95,blot=.5,blotc=FIND,lines=.5,ang=-an-s*30,drop=.5)
    if k<=0: tail(5*9,n,.8);tail(0,5*9+3,1)
    else: tail(0,n,1)
    for i in(14,24): q=Z[i];A.put(FIN,polys=[[add(q,(-4,-5)),add(q,(-10,-13+w)),add(q,(1,-9)),add(q,(4,-6))]],rad=1,blot=.5,blotc=FIND,lines=.4,ang=60,drop=.3)
    # うしろの髪とベール
    o=T(3,37);hd=math.radians(p['hd']+p['lean']*.4);R=lambda x,y:(o[0]+x*math.cos(hd)-y*math.sin(hd),o[1]+x*math.sin(hd)+y*math.cos(hd))
    for i in range(6): r0=R(-4-i*.6,-5+i*1.6);A.put(HR,[[P(r0,2.4),P(add(T(-10-i*1.5,26-i*2),(-fl*.5,0)),2.4),P(add(T(-13-i*2,8-i*3),(-fl+math.sin(t+i)*2.4,0)),1.8),P(add(T(-15-i*2,-6-i*2),(-fl*1.6+math.sin(t+i*.8)*4,0)),.6)]],rad=1.6,shade=.8+.05*i,blot=.5,blotc=HRD,drop=.35)
    # 奥のうで
    def armf(s,an,el,far):
        sh=.68 if far else 1;e=X(s,an,13);h=X(e,an+el,13);S([[P(s,3.4),P(e,2.5)]],sh=sh);S([[P(e,2.5),P(h,1.8)]],sh=sh);Dr([[add(s,(-4,-2)),add(s,(4,-2)),add(mid(s,e,.6),(4.6,1)),add(mid(s,e,.75),(0,5)),add(mid(s,e,.6),(-4.6,2))]],sh=sh)
        an2=an+el
        for z in range(4): v=X(X(h,an2,2),an2+90,(z-1.5)*1.3);a3=an2+(z-1.5)*12+w*3;S([[P(v,1),P(X(v,a3,5.4),.8),P(X(X(v,a3,5.4),a3+16,5),.5)]],sh=sh,rad=.8,drop=.25);A.put(BLK,[[P(X(X(v,a3,5.4),a3+16,5),.6),P(X(X(v,a3,5.4),a3+20,7.4),.3)]],rad=.3,drop=0)
        S([[P(h,2.2)]*2],sh=sh,rad=1.6)
    armf(T(5,24),p['fa'],p['fe'],True)
    # 胴とドレス
    Dr([[T(-7,28),T(6,28),T(7,16),T(6,6),add(T(10,-6),(-fl*.2,0)),add(T(6,-15+w),(-fl*.4,0)),add(T(1,-9),(-fl*.4,0)),add(T(-4,-18-w),(-fl*.8,0)),add(T(-9,-10),(-fl*.8,0)),add(T(-14,-16),(-fl,0)),T(-9,4),T(-7,16)]],rad=6);A.tint((92,60,70),.55,[[P(T(1,14),3),P(T(2,4),2.4)],[P(T(-6,-6),2)]*2],blur=1.6)
    for v in(10,14,18,22): A.tint(DRD,.7,[[P(T(-6,v),.5),P(T(0,v-1.4),.6),P(T(6.4,v),.5)]],blur=.3)
    A.put(HR,[[P(T(-7,7),1.8),P(T(0,5),2),P(T(6.4,7),1.6)]],rad=1.2,shade=1.2,blot=.4,blotc=(60,90,70),drop=.4)
    S([[P(T(1,26),4.4),P(T(3,31),2.8)]],rad=2.4);S([[P(T(-6,26.4),3),P(T(6,26.4),2.8)]],rad=2.2)
    for z in range(6): A.put(VL,[[P(T(-4+z*1.8,24.6-math.sin(z/5*3.14)*2.2),.9)]*2],rad=.6,shade=1.2,drop=.2)
    # 頭
    sp=p['split'];sg=p['sing'];HS=lambda c,m:None
    def veil():
        v0=p['veil'];im0=None
        A.put(VL,polys=[[R(3,-11),R(-4,-11),R(-9,-5),add(T(-14,20),(-fl*.6-v0*4,0)),add(T(-20,2),(-fl*1.2-v0*8+w*1.4,0)),add(T(-25,-12),(-fl*1.8-v0*10+w*2,0)),add(T(-18,-9),(-fl*1.5-v0*8,0)),add(T(-14,-15),(-fl*1.4-v0*7,0)),add(T(-10,2),(-fl*.8-v0*4,0)),T(-7,22),R(-3,-4)]],rad=2,shade=.95,blot=.6,blotc=VLD,lines=.4,ang=78,drop=.4)
        if sp<=0: A.tint(VL,.3,polys=[[R(-1,-10),R(8,-8),R(9.6,2),R(8,8),R(2,9),R(-2,2)]],blur=1)
        for i in range(6): q=R(-5+i*2.4,-9.6-math.sin(i/5*3.14)*2.4);A.put(FLW if i%2 else (190,184,170),[[P(q,1.9)]*2],rad=1.2,shade=1.05,blot=.4,blotc=FIND,drop=.4);A.put(BLK,[[P(q,.5)]*2],rad=.3,drop=0)
    if sp>0:
        veil();g=sp*5.6;m=1+.42*min(1.2,sp);R0=R;R=lambda x,y:R0(1+(x-1)*m,y*m-2*sp)
        A.put(BLK,polys=[[R(1-g,-7),R(1,-10),R(2+g,-7),R(3+g,2),R(1.6,11+sp*2),R(-g,2)]],rad=1,drop=0);A.put(GUM,[[P(R(1.4,-5),2*m),P(R(1.6,6),2.4*m)]],rad=2,shade=.75,drop=0)
        for s in(-1,1):
            S([[P(R(1+s*(3+g),-4),4.6*m),P(R(1+s*(2.8+g),3),4*m),P(R(1+s*(1.4+g*.6),9),2.2*m)]],rad=4,sh=1.05);A.put(GUM,[[P(R(1+s*(g+.3),-7),1),P(R(1+s*(g+.7),1),1.2),P(R(1+s*(g*.7),8),.9)]],rad=.8,shade=1.05,drop=.2)
            for z in range(7): A.put(TOOTH,[[P(R(1+s*(g+.6),-7+z*2.5),1.05*m),P(R(1+s*(g-4.*sp),-6.2+z*2.4),.35)]],rad=.8,shade=1.12,drop=.3)
            q=R(1+s*(4.4+g),-2);A.put(BLK,[[P(q,1.7*m)]*2],rad=.5,drop=0);A.put(EYE,[[P(q,.8*m)]*2],rad=.4,shade=1.3,drop=0);A.put(BLK,[[P(R(1+s*(2.4+g),7),.7),P(R(1+s*(3.4+g*.9),6.4),.6)]],rad=.3,drop=0)
        if sp>.8: b=R(1.5,4);A.put(GUM,[[P(b,2.4),P(add(b,(8,2+w)),2),P(add(b,(15,-1+2*w)),1.4),P(add(b,(20,2)),.6)]],rad=1.6,shade=1.1,drop=.5)
        R=R0
    else:
        S([[P(R(1,-3),6.6),P(R(2,3),5),P(R(3,7.4+sg*2),2.6)]],rad=5,sh=1.05);S([[P(R(6.6,.6),1.1),P(R(7.6,2),1)]],rad=.9,sh=1.08,drop=.2)
        A.put(BLK,[[P(R(3,-1),1.3),P(R(5.4,-.8),1.)]],rad=.5,drop=0)
        if sg: A.put(EYE,[[P(R(4.6,-.9),.7)]*2],rad=.3,shade=1.3,drop=0)
        A.put((130,50,66),[[P(R(4.4,5),1),P(R(6.2,5),.8)]],rad=.5,drop=0)
        if sg: A.put(BLK,[[P(R(5,5.6),1),P(R(5,5.6+2.6*sg),1.1)]],rad=.4,drop=0)
        A.tint(GUM,.8,[[P(R(2.6,-9),.45),P(R(3.4,-3),.4),P(R(3,3),.45),P(R(3.6,9),.4)]],blur=.25)     # 裂けめ
        A.tint(BLK,.4,[[P(R(4,1),.5),P(R(4.2,4),.4)]],blur=.4)
    for i in range(4): A.put(HR,[[P(R(-3+i*1.4,-8.6+i*.3),2.2),P(R(-6-i*.3,-2+i),2),P(add(T(-4-i,20),(-fl*.2,0)),1.4),P(add(T(-3-i*1.4,10),(-fl*.4+w,0)),.5)]],rad=1.4,shade=1.02,blot=.5,blotc=HRD,drop=.35)
    if sp<=0:
        for x0,l in((3.4,13),(-.4,17)): A.put(HR,[[P(R(x0-2,-9),1.4),P(R(x0+1.6,-4),1.1),P(R(x0+.6,2),.9),P(R(x0+w*.6,l-6),.4)]],rad=.9,shade=.9,drop=.3)
    # ベール（すける）と花かんむり
    if sp<=0: veil()
    armf(T(-4,24),p['na'],p['ne'],False)
    # 花たば（かれている）
    im=A.finish((.9,.95,1.),lift=.42).copy();im[(int(G)+3)*HD:]=0;return Image.fromarray(im,'RGBA')
c4=lambda i:i*math.tau/4
idle=[Q(t=c4(i),h=34+[0,.7,1.2,.7][i],na=72+2*i%4,ne=-96,fa=62,fe=-90) for i in range(4)];walk=[Q(t=i*math.tau/6,h=33+math.sin(i*math.tau/6)*2,lean=8,flow=6+math.sin(i*math.tau/6)*2,na=60,ne=-50,fa=40,fe=-40,x=math.sin(i*math.tau/6)*2) for i in range(6)]
call=[Q(t=0,lean=-4,na=40,ne=-40,fa=20,fe=-20,sing=.3),Q(t=1,lean=-8,na=20,ne=-40,fa=0,fe=-30,sing=.6,hd=-8)];sing=[Q(t=c4(i),lean=-10,h=36+[0,1,2,1][i],hd=-14,na=-10+[0,4,8,4][i],ne=-24,fa=-24-[0,4,8,4][i],fe=-20,sing=[.7,1,.8,1.1][i],flow=-2,veil=.3) for i in range(4)]
bite=[Q(split=.35,lean=-6,na=-20,ne=-60,fa=-30,fe=-50),Q(split=.7,lean=-14,na=-40,ne=-60,fa=-50,fe=-50,x=-3,veil=.6),Q(split=.9,lean=-16,na=-44,ne=-60,fa=-54,fe=-50,x=-4,veil=.6),Q(split=1.3,lean=32,na=10,ne=-10,fa=-4,fe=0,x=14,h=32,flow=12,veil=1),Q(split=.5,lean=36,na=20,ne=-10,fa=10,fe=0,x=16,h=31,flow=10,veil=.6),Q(split=.2,lean=16,x=8,flow=4)]
slap=[Q(tail=.05,lean=-6,na=100,ne=-40,fa=80,fe=-30,h=32),Q(tail=.12,lean=-14,na=120,ne=-30,fa=100,fe=-30,h=31,x=-3),Q(tail=.15,lean=-16,na=124,ne=-30,fa=104,fe=-30,h=31,x=-4),Q(tail=.8,lean=-20,na=130,ne=-20,fa=110,fe=-20,h=30),Q(tail=1.1,lean=-20,na=130,ne=-20,fa=110,fe=-20,h=30),Q(tail=.6,lean=-10,na=100,ne=-40,fa=80,fe=-40,h=32)]
choke=[Q(split=.5+[0,.15,0,.1][i],lean=24+[0,4,0,-3][i],h=30,na=-20,ne=-120,fa=-20,fe=-110,t=c4(i),hd=10,flow=2) for i in range(4)];hurt=[Q(lean=-16,x=-4,split=.4,na=20,fa=0,flow=-6),Q(lean=-8,x=-2)]
death=[Q(split=1.,lean=-20,na=-40,fa=-60,hd=-10,x=-4),Q(split=.8,lean=16,h=28,na=60,ne=-10,fa=50,fe=0),Q(split=.6,lean=50,h=20,na=70,ne=-20,fa=60,fe=-10,flow=4),Q(split=.4,lean=76,h=13,na=40,ne=-20,fa=30,fe=-10,hd=6),Q(split=.4,lean=82,h=10,na=20,ne=0,fa=14,fe=0,hd=6)]
ANIMS=dict(idle=(5,1,idle),walk=(8,1,walk),call=(5,0,call),sing=(6,1,sing),bite=(8,0,bite),slap=(8,0,slap),choke=(8,1,choke),hurt=(8,0,hurt),death=(7,0,death))
def save(): R=os.path.join(HERE,'..','..','..');sheet(R,'bride_mermaid',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__':
    if len(sys.argv)>1:
        T=[idle[0],walk[2],call[1],sing[1],bite[2],bite[3],slap[2],slap[4],choke[0],hurt[0],death[2],death[4]]
        o=Image.new('RGB',(W*4*2,H*3*2),(38,40,52))
        for i,p in enumerate(T): m=preview(fig(p),2);o.paste(m,(i%4*W*2,i//4*H*2),m)
        o.save(sys.argv[1])
    else: save()
