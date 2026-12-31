"""つかむ手（hand）。墓の土からのびる、ひじが2つある巨人のような うで。手のひらに目がある"""
import os,sys;HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE)
from realistic import *
from realistic import _mix
W,H,G=150,124,112;CX=60
SKIN=(170,166,146);ROT=(84,90,74);VEIN=(70,58,84);MEAT=(140,40,42);NAIL=(58,44,40);BLK=(8,5,8);SOIL=(74,60,50);WHITE=(226,214,186)
P=lambda q,r:(q[0],q[1],r)
# e1,e2=ひじ2つ、w=手首（根もとからの位置。yは上が正）、a=手の向き(度)、sp=指のひらき、cu=指のまがり、vs=手のひらの幅、eye=目のひらき、sink=土の中へ
D=dict(e1=(-9,24),e2=(5,44),w=(-1,60),a=-88,sp=1,cu=.12,vs=1,eye=.3,sink=0,mound=0,wob=0,arm=1)
def Q(**k): d=dict(D);d.update(k);return d
def soil(A,up=0,wob=0):
    for i in range(9):
        x=CX-15+i*3.8+math.sin(wob+i*2)*wob*.12;h=3.2-abs(i-4)*.55+max(0,1-abs(i-4)/4.2)*up;A.put(SOIL,[[P((x,G+2.4),max(1.2,h*.7+1.2)),P((x+1.5,G+1.6-h*.75),max(1,h*.6+.8))]],rad=2,blot=.7,blotc=(38,30,28),grit=.3,drop=.5)
    k=up*.6;A.put((116,116,124),polys=[[(CX+12,G+3),(CX+14,G-4-k),(CX+19,G-2.6-k),(CX+20,G+3)]],rad=1.6,blot=.5,blotc=(70,74,70));A.put((104,104,112),polys=[[(CX-18,G+3),(CX-17,G-2-k),(CX-13,G-1-k),(CX-12,G+3)]],rad=1.4,blot=.4,blotc=(60,66,62))
    if up: 
        for i in range(5): x=CX-13+i*6.6;y=G-5-up*.9-((i*5+wob*3)%7);A.put(SOIL,[[P((x,y),1.0),P((x+.8,y+.4),.8)]],drop=0,rad=1)
def fig(p):
    A=Parts(W,H)
    if not p['arm']: soil(A,p['mound'],p['wob']);im=A.finish((.98,1.0,.98),.6);im[(G+1)*HD:]=0;return Image.fromarray(im,'RGBA')
    T=lambda q:(CX+q[0],G-q[1]+p['sink']);b=T((0,-6));e1,e2,w=T(p['e1']),T(p['e2']),T(p['w'])
    S_=lambda t,sh=1,**k:A.put(SKIN,t,shade=sh,**dict(dict(rad=2.6,blot=.65,blotc=ROT,grit=.12),**k))
    mid=lambda a,c,t,o=0:(a[0]+(c[0]-a[0])*t+o,a[1]+(c[1]-a[1])*t)
    a=math.radians(p['a']);ux,uy=math.cos(a),math.sin(a);v=p['vs']
    R=lambda x,y:(w[0]+x*ux-y*v*uy,w[1]+x*uy+y*v*ux)
    # うで：ひじが2つ。骨と すじが ういている
    S_([[P(b,7.4),P(mid(b,e1,.5,-1),6.8),P(e1,4.9)]],rad=5,lines=.06);S_([[P(e1,5.0),P(mid(e1,e2,.45,1),5.4),P(e2,3.9)]],rad=4,lines=.06);S_([[P(e2,4.1),P(mid(e2,w,.4,-.6),4.4),P(w,3.0)]],rad=3.4,lines=.06)
    for q,r in((e1,2.6),(e2,2.2)): A.tint((224,214,186),.55,[[P((q[0]-1,q[1]-.6),r*.7)]*2],blur=.6);A.tint((60,44,48),.5,[[P((q[0]-r,q[1]+r*1.3),.5),P((q[0]+r,q[1]+r*1.4),.5)]],blur=.3)
    for s,o in((-1,0),(1,.3)):
        A.tint(VEIN,.75,[[P(mid(b,e1,.1,3*s),.5),P(mid(b,e1,.5,1.4*s+2),.55),P(mid(b,e1,.95,1.2*s),.4)],[P(mid(e1,e2,.1,s),.4),P(mid(e1,e2,.5,-1.6*s),.5),P(mid(e1,e2,.95,s*.6),.35)]],blur=.25)
    if HD>1:      # 細かい絵の描きこみ：ひじと手首のしわ、うでの すじ、しみ
        for q0,q1,r in((b,e1,5.6),(e1,e2,4.4),(e2,w,3.6)):
            for t in(.84,.9,.96): m=mid(q0,q1,t);A.tint((58,48,50),.6,[[P((m[0]-r*.6,m[1]+.3),.2),P((m[0],m[1]+1.0),.24),P((m[0]+r*.6,m[1]+.2),.18)]],blur=.1)
            for o_ in(-.45,.15,.5): A.tint((216,208,182),.35,[[P(mid(q0,q1,.2,o_*r),.3),P(mid(q0,q1,.55,o_*r*.9),.4),P(mid(q0,q1,.8,o_*r*.7),.2)]],blur=.25)
            for i in range(5): A.tint((66,70,52),.7,[[P(mid(q0,q1,.15+i*.17,(i*7%5-2)*r*.26),.45+i%2*.35)]*2],blur=.2)
    # 破れた傷（中の骨が見える）と、手首の くさり
    c=mid(b,e1,.62);A.tint(MEAT,.95,polys=[[(c[0]-1,c[1]-5),(c[0]+3.6,c[1]-1),(c[0]+2.4,c[1]+6),(c[0]-1.4,c[1]+4)]],blur=.5);A.put(WHITE,[[P((c[0]+.8,c[1]-3),.7),P((c[0]+1.2,c[1]+3.6),.8)]],drop=.6)
    for k in range(5): q=mid(e2,w,.72,(k-2)*1.5);A.put((104,92,88),[[P((q[0]-.7,q[1]+abs(k-2)*-.4+1.4),.62),P((q[0]+.7,q[1]+abs(k-2)*-.4+1.8),.62)]],drop=.7,rad=.8)
    for k in range(3): q=mid(e2,w,.72,3.6);A.put((104,92,88),[[P((q[0]+k*.4,q[1]+3+k*2.6),.62),P((q[0]+k*.4+.4,q[1]+4.4+k*2.6),.62)]],drop=.4,rad=.8)
    # 手
    def finger(x,y,ang,L,r,sh=1):
        q=R(x,y);t=math.radians(ang);pts=[P(q,r)];xx,yy=x,y
        for i,l in enumerate((.42,.33,.25)):
            xx+=math.cos(t)*L*l;yy+=math.sin(t)*L*l;pts.append(P(R(xx,yy),r*(.86-.16*i)));t+=p['cu']*1.25
        S_([[pts[0],pts[1]],[pts[1],pts[2]],[pts[2],pts[3]]],sh,rad=1.7,drop=.35)
        for k in(1,2): A.tint((226,214,186),.5,[[P(pts[k],pts[k][2]*.5)]*2],blur=.4);A.tint((52,40,44),.55,[[P(mid(pts[k],pts[k+1],.16),pts[k][2]*.35)]*2],blur=.25)
        e=pts[3];d=(math.cos(t-p['cu']*.6),math.sin(t-p['cu']*.6));n=R(xx+d[0]*4.6,yy+d[1]*4.6);A.put(NAIL,[[P(e,1.1),P(mid(e,n,.5),.8),P(n,.15)]],rad=1,shade=1.3,drop=.2)
    s=p['sp'];finger(6,-6.4,-62*s-6,17,2.2,.8)       # 親指
    S_([[P(R(0,0),3.4),P(R(5,-2.6),5.0),P(R(11,-3.4),4.6)],[P(R(0,0),3.4),P(R(5,2.6),5.0),P(R(11,3.4),4.6)]],rad=4,drop=.5)
    for i,(y,L,r) in enumerate(((-6.0,20,2.2),(-2.1,23.5,2.3),(1.9,22,2.2),(5.8,17.5,1.9))): finger(13.4-abs(i-1.3)*.7,y,(i-1.5)*15*s,L,r,(.94,1.04,1,.9)[i])
    for k in range(4): A.tint((70,54,56),.5,[[P(R(3+k*2.6,-6+k*.8),.3),P(R(5+k*2.3,-1+k*1.3),.25)]],blur=.2)
    # 手のひらの目
    o=p['eye']
    if v>.3:
        A.tint(MEAT,.9,[[P(R(8,-5.4),.8),P(R(8,0),1.5+o*3.2),P(R(8,5.4),.8)]],blur=.5);c=R(8,0)
        if o>.05:
            A.put((232,222,196),[[P(R(8,-3.6),.5),P(R(8,0),.7+o*2.7),P(R(8,3.6),.5)]],rad=2.4,drop=.4,blot=.25,blotc=(190,70,60))
            A.put((206,128,26),[[P(c,min(1.9,.4+o*1.9))]*2],drop=0,rad=1.4,shade=1.25);A.put(BLK,[[P(R(8,-1.1*o),.55),P(R(8,1.1*o),.55)]],drop=0)
        else: A.tint(BLK,.9,[[P(R(8,-4),.4),P(R(8,4),.4)]],blur=.15)
    # 根もとの土と、割れた墓石のかけら
    soil(A,p['mound'],p['wob'])
    im=A.finish((.98,1.0,.98),.6);im[(G+1)*HD:]=0
    if o>.6 and v>.3: px(im,(c[0]-1,c[1]-1),(255,250,226))
    return Image.fromarray(im,'RGBA')
idle=[Q(),Q(e1=(-10,24),e2=(6,43),w=(1,59),cu=.2,a=-84),Q(e1=(-8,24),e2=(4,45),w=(-3,61),cu=.05,a=-92)]
hide=[Q(sink=84,sp=.9,cu=.25,eye=0),Q(sink=83,sp=1.1,cu=.12,eye=0)]
rise=[Q(sink=52,sp=.4,cu=.5,eye=0),Q(sink=22,sp=1.2,cu=0,eye=.6)]
up=[Q(e1=(-13,25),e2=(-9,50),w=(-14,69),a=-104,sp=1.35,cu=-.12,eye=1),Q(e1=(-14,25),e2=(-11,50),w=(-17,68),a=-110,sp=1.45,cu=-.16,eye=1)]
slam=[Q(e1=(6,28),e2=(24,30),w=(36,14),a=18,sp=1.1,cu=.1,vs=.5,eye=1),Q(e1=(4,26),e2=(22,24),w=(36,6),a=3,sp=1.3,cu=.02,vs=.42,eye=1)]
reach=[Q(e1=(-13,20),e2=(-14,40),w=(-3,47),a=-24,sp=1.3,cu=.2,eye=1),Q(e1=(-14,20),e2=(-16,40),w=(-6,48),a=-20,sp=1.4,cu=.12,eye=1)]
grab=[Q(e1=(0,24),e2=(16,35),w=(28,27),a=-6,sp=.9,cu=.5,eye=1),Q(e1=(-6,26),e2=(4,50),w=(14,56),a=-14,sp=.6,cu=.7,eye=.8)]
throw=[Q(e1=(-13,25),e2=(-12,49),w=(-22,58),a=-160,sp=.7,cu=.6,eye=.8),Q(e1=(4,28),e2=(18,42),w=(32,40),a=-10,sp=1.4,cu=0,eye=.8)]
pain=[Q(e1=(-13,22),e2=(-2,42),w=(-13,54),a=-130,sp=1.5,cu=-.35,eye=.12),Q(e1=(-12,22),e2=(2,40),w=(-7,54),a=-112,sp=1.2,cu=.5,eye=0)]
M_=lambda a,b,t=.5:{k:_mix(a[k],b[k],t) for k in a}
s0,s1=slam;R0,R1=reach;U0,U1=up;P0,P1=pain
limp=Q(e1=(10,20),e2=(24,9),w=(37,4),a=6,sp=.7,cu=.35,vs=.4,eye=0)
ANIMS=dict(
 idle=(7,1,tween(idle)),hide=(3,1,hide),
 rise=(14,0,[hide[1],rise[0],rise[1],M_(rise[1],U0),U0,M_(U0,idle[0])]),
 slam=(12,0,[M_(idle[0],U0),U0,U0,U1,U0,U1,s0,s1,s1]),
 flat=(6,1,[s1,dict(s1,sp=1.15,cu=.1),s1,dict(s1,sp=1.4,cu=-.04)]),
 lift_up=(10,0,[M_(s1,s0),M_(s0,idle[0]),idle[0]]),
 grab=(12,0,[M_(idle[0],R0),R0,R1,R0,R1,R0,R1,grab[0],grab[0],dict(grab[0],cu=.7,sp=.6),M_(grab[0],idle[0]),idle[0]]),
 hold=(12,0,[grab[0],M_(grab[0],grab[1]),grab[1],grab[1],dict(grab[1],eye=1),grab[1],M_(grab[1],throw[0]),throw[0],M_(throw[0],throw[1]),throw[1],throw[1],throw[1]]),
 pain=(10,1,[P0,P1,P0,dict(P1,a=-124)]),hurt=(10,0,[P0,P1]),
 burrow=(16,0,[P1,dict(P1,sink=20),dict(P1,sink=44),dict(P1,sink=66),dict(P1,sink=88),Q(arm=0,mound=2)]),
 mound=(12,1,[Q(arm=0,mound=5,wob=w) for w in(0,1.2,2.4,3.6)]),burst=(14,1,[Q(arm=0,mound=10,wob=w) for w in(0,2,4,6)]),
 death=(9,0,[P0,P1,M_(P1,s0),M_(s0,limp),limp,dict(limp,cu=.7,sp=.4)]))
def save(): sheet(os.path.join(HERE,'..','..','..'),'grave_hand',{n:(f,l,[fig(p) for p in ps]) for n,(f,l,ps) in ANIMS.items()})
if __name__=='__main__': save()
