"""開発者の部屋の 格闘場（combat_arena.gd）の飾り：わらの人形・つるした人形・剣かけ。  python arena3.py dummy dummy_hang sword_rack"""
from more3 import *
import more3 as M3, props3 as P3
def mats():
    extra()
    rich('straw',(.16,.10,.03),(.46,.32,.11),(.74,.57,.26),16,(1,1,.10),1.2,.05)
    rich('sack',(.14,.095,.05),(.36,.27,.16),(.56,.45,.29),12,bump=.8,dist=.02)
    rich('steel',(.10,.10,.115),(.30,.31,.34),(.62,.63,.66),7,bump=.35,rough=.35)
P3.EXTRA=mats
def straw(R,c,rx,rz,n,down=True):
    """はみ出した わらの束"""
    T=Tube()
    for i in range(n):
        a=R.uniform(0,6.283);p=V(c[0]+math.cos(a)*rx*.8,c[1]+math.sin(a)*rx*.7,c[2]);e=p+V(math.cos(a)*R.uniform(.05,.16),math.sin(a)*.10,(-1 if down else 1)*R.uniform(.10,rz));T.limb([p,(p+e)/2+V(R.uniform(-.02,.02),0,0),e],[.014,.011,.004],4,0)
    return T.obj('straw')
def ring(x,y,z,r,tilt=0): return put(K.solid(K.lathe('rp',[(r,-.035),(r+.025,0),(r,.035)],'rope',n=22),.012),(x,y,z),K.Ry(tilt))
def sleeve(s,z0):
    T=Tube();T.limb([V(s*.28,0,z0+.985),V(s*.46,0,z0+.98),V(s*.62,0,z0+.985)],[.115,.125,.085],12,.06);return T.obj('straw')
def body(R,z0):
    os=[K.lathe('bd',[(.02,z0),(.20,z0+.02),(.27,z0+.18),(.30,z0+.42),(.245,z0+.62),(.30,z0+.84),(.33,z0+1.02),(.24,z0+1.18),(.10,z0+1.25)],'straw',n=26)]
    os+=[ring(0,0,z0+.20,.275,3),ring(0,0,z0+.62,.25,-4),ring(0,0,z0+.66,.255,3),ring(0,0,z0+1.02,.33,2)]
    os+=[straw(R,(0,0,z0+.06),.25,.26,46),straw(R,(0,0,z0+1.18),.22,.12,20,False)]
    os+=[log(V(-.72,.0,z0+.98),V(.72,.0,z0+1.0),.052,.048,'woody',R)]
    for s in(-1,1): os+=[sleeve(s,z0),put(straw(R,(0,0,0),.07,.16,16),(s*.62,0,z0+.98),K.Ry(s*-70))]
    os+=[put(K.solid(K.lathe('tg',[(.001,-.03),(.19,-.03),(.20,0),(.001,.012)],'cloth',n=24),.006),(0,-.315,z0+.84),K.Rx(90)),put(K.lathe('tg2',[(.001,-.045),(.07,-.045),(.07,-.02)],'goldy',n=18),(0,-.315,z0+.84),K.Rx(90))]
    h=z0+1.43
    os+=[K.lathe('hd',[(.05,h-.24),(.15,h-.17),(.19,h-.02),(.175,h+.12),(.08,h+.20),(.001,h+.215)],'sack',n=22),ring(0,0,h-.20,.10)]
    os+=[put(K.solid(K.lathe('hm',[(.235,-.02),(.205,.0),(.20,.08),(.16,.18),(.07,.245),(.001,.26)],'steel',n=26),.014),(0,0,h+.02),K.Ry(-7)),box((.05,.05,.24),'steel',(0,-.215,h-.02),.012)]
    for x in(-.075,.075): os.append(box((.05,.02,.018),'dark',(x,-.185,h-.04),.004))
    return os
def b_dummy(R):
    os=[log(V(0,0,-.12),V(0,0,.62),.07,.062,'woody',R)]
    for a in(20,140,260): c,s=math.cos(math.radians(a)),math.sin(math.radians(a));os.append(log(V(c*.46,s*.34,.03),V(c*.05,s*.04,.36),.045,.04,'woody',R))
    return os+body(R,.42)+[tuft(R,20,.34,.08,.14,-.22)]
def b_dummy_hang(R): return body(R,.06)+[put(K.solid(K.lathe('hk',[(.06,-.02),(.085,0),(.06,.02)],'iron',n=18),.01),(0,0,1.80),K.Rx(90))]
def b_sword_rack(R):
    os=[]
    for s in(-1,1): os+=[log(V(s*.95,.05,-.1),V(s*.93,.05,1.30),.065,.055,'woody',R),log(V(s*.95,-.30,.02),V(s*.94,.03,.55),.04,.035,'woody',R)]
    for z in(.42,1.08): os.append(log(V(-1.08,-.02,z),V(1.08,-.02,z+.01),.05,.05,'woody',R))
    for i,x in enumerate((-.66,-.25,.18,.62)):
        L=(1.15,1.38,1.0,1.25)[i];q=[box((.085 if i!=1 else .12,.022,L),'steel',(0,0,-L/2),.02),box((.30,.045,.05),'goldy' if i%2 else 'iron',(0,0,.02),.012),log(V(0,0,.04),V(0,0,.26),.026,.022,'woody',R),put(rock(R,.042,'iron'),(0,0,.29))]
        os+=place(q,(x,-.12,1.17),K.Ry(R.uniform(-3,3)))
    return os+[tuft(R,16,.9,.06,.14,-.25)]
for n,W,H,g in(('dummy',104,128,6),('dummy_hang',104,112,4),('sword_rack',144,112,5)): P3.SIZE[n]=(W,H,g)
P3.__dict__.update({k:v for k,v in globals().items() if k.startswith('b_')})
if __name__=='__main__': P3.main()
