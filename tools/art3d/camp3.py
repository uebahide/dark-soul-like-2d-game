"""かがり火（石を積んだ道ばたの火）と、そのそばの野営の道具（丸太のこしかけ・金床・荷物・雨よけ・魔導士の杖）。
   python camp3.py bonfire camp_seat camp_anvil camp_pack camp_tent camp_staff [dry]
   人の絵（旅の鍛冶屋・魔導士）は npc.py。置く場所は scripts/world/camp.gd"""
from doors3 import *
import doors3 as D3
_extra=P3.EXTRA
def more():
    _extra();rich('canvas',(.10,.085,.07),(.26,.22,.17),(.40,.35,.27),7,(1,1,1),bump=.8,dist=.03);rich('hide',(.06,.03,.015),(.19,.10,.05),(.33,.19,.10),9,bump=.6);rich('blanket',(.10,.02,.02),(.26,.06,.045),(.40,.12,.08),10,(1,6,1),bump=.5)
    rich('anvil',(.02,.02,.025),(.075,.075,.09),(.20,.20,.24),9,bump=.4,rough=.42);glow('crystal',(.22,.5,1.),1.5)
P3.EXTRA=more
def cutlog(a,b,r,R,m='bark'):
    """切り口の見える丸太"""
    d=norm(b-a);return [log(a,b,r,r*.96,m,R)]+[put(K.lathe('ct',[(.001,0),(r*.86,0),(r*.9,.012)],'cut',n=14),p,K.frame(s*d,V(.2,1,.1))) for p,s in((a-d*.004,-1),(b+d*.004,1))]
# ---------- かがり火：石を馬のひづめの形に積んだ風よけ、古い道しるべの石、まき
def hearth(R):
    bk=[];fr=[]
    for i in range(13):                                                       # 下の石の輪
        a=6.283*i/13+R.uniform(-.1,.1);x,y=math.cos(a)*.95,math.sin(a)*.5;(fr if y<-.12 else bk).append(put(rock(R,R.uniform(.15,.21),'stone'),(x,y,.06),K.Rz(R.uniform(0,360))))
    for lv,(n,z,r0) in enumerate(((11,.26,.21),(9,.47,.19),(6,.66,.16))):      # 奥の風よけ（平たい石を3段）
        for i in range(n):
            a=math.radians(18+144*(i+.5*(lv%2))/(n-.5)+R.uniform(-4,4))
            if lv==2 and not .9<a<2.6: continue
            bk.append(put(rock(R,r0*R.uniform(.9,1.15),'stone2' if R.random()<.6 else 'stone',16,.55),(math.cos(a)*1.02,.12+math.sin(a)*.52,z+R.uniform(-.02,.02)),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-8,8))))
    bk+=[put(rock(R,R.uniform(.05,.09),'moss',14,.5),(R.uniform(-.8,.8),.55+R.uniform(-.1,.1),.70+R.uniform(-.1,.02))) for _ in range(6)]
    st=put(K.bevel_box('ms',(.42,.30,1.5),'stone2',.07,taper=lambda v:V(v[0]*(1-.32*(v[2]>0)),v[1]*(1-.2*(v[2]>0)),v[2])),(-.98,.62,.62),K.Ry(-6)@K.Rz(14));bk.append(st)     # 道しるべの石
    bk+=[put(box((.16,.03,.22),'dark',(0,0,0),.02),(-.95,.455,.98),K.Ry(-6)@K.Rz(14)),put(rock(R,.12,'moss',14,.5),(-1.0,.6,1.38))]
    bk.append(put(K.solid(K.lathe('ash',[(.001,.05),(.6,.03),(.85,-.03)],'char',n=24,sy=.5),.02),(0,0,0)))
    for a,l in((8,.85),(172,.85),(60,.8),(122,.8),(-38,.75),(-140,.75)): c,s=math.cos(math.radians(a)),math.sin(math.radians(a))*.55;(fr if s<-.2 else bk).append(log(V(c*l,s*l,.1),V(-c*.05,-s*.05,.62),.085,.06,'char' if a in(60,122) else 'bark',R))
    for a in range(0,360,30): bk.append(put(rock(R,.05,'ember'),(math.cos(a)*R.uniform(.1,.45),math.sin(a)*.2,.09)))
    fr+=[put(tuft(R,30,.5,.05,.2,0),(x,-.62,0)) for x in(-.95,.95)]
    return bk,fr
def bonfire():
    import props_real as PR
    R=random.Random(7);fresh();bk,fr=hearth(R);setup(64)
    em=[o for o in bk if o.name.startswith('rk') and o.data.materials[0].name=='ember']
    for o in em: o.hide_render=True
    W=H=128;G=8;cold=grade(shoot('bf0',W,H,64,H-G))
    for o in em: o.hide_render=False
    light_pt((0,-.05,.75),85,(1,.42,.12),.25);light_pt((0,-.5,.5),22,(1,.45,.14),.2);hot=grade(shoot('bf1',W,H,64,H-G))
    for o in bk: o.visible_camera=False
    front=grade(shoot('bf2',W,H,64,H-G));fs=[cold]
    for f in range(8):
        im=hot.copy()
        for x,h,w,sd in((-6.4,15,4.6,2),(6.6,17,4.4,5),(-2.6,25,6.4,1),(3,28,6.2,4),(0,34,7.6,0)): im=PR.flame(im,(32+x)*2/PR.Z,57.6*2/PR.Z,h*2/PR.Z,w*2/PR.Z,f,8,sd,.74)
        im=im.convert('RGBA');im.alpha_composite(front);fs.append(im)
    return fs,'bonfire'
D3.bonfire=bonfire
# ---------- 野営の道具（火の明かりは左から）
def b_camp_seat(R): return cutlog(V(0,-.5,.2),V(.04,.5,.2),.215,R)+[put(tuft(R,24,.3,.05,.2,0),(0,-.56,0))]
reg('camp_seat',48,44,4)
def b_camp_anvil(R):
    os=cutlog(V(0,0,-.05),V(0,0,.44),.27,R)+[K.lathe('rt',[(.36,-.02),(.30,.04),(.27,.12)],'bark',n=14)]
    z=.45;os+=[box((.30,.20,.07),'anvil',(0,0,z+.035),.012),box((.16,.12,.13),'anvil',(0,0,z+.13),.02),box((.42,.19,.10),'anvil',(.02,0,z+.24),.014),put(K.lathe('hn',[(.075,0),(.05,.12),(.001,.26)],'anvil',n=12,sy=.8),(-.19,0,z+.245),K.Ry(-90)),box((.10,.19,.07),'anvil',(.25,0,z+.255),.01)]
    os+=[log(V(-.06,-.02,z+.31),V(.30,-.10,z+.33),.018,.016,'wood'),put(box((.09,.15,.075),'steely',(0,0,0),.012),(-.06,-.02,z+.325),K.Rz(-12))]      # ハンマー
    os+=[log(V(.38,-.22,-.02),V(.27,-.12,.62),.012,.012,'iron'),log(V(.44,-.20,-.02),V(.30,-.12,.62),.012,.012,'iron')]                              # 立てかけた やっとこ
    os+=[put(box((.045,.012,.62),'steely',(0,0,.31),.004),(-.36+i*.07,-.16,-.02),K.Ry(-8-4*i)@K.Rx(-9)) for i in range(2)]                           # 打ちかけの刃
    return os+[put(tuft(R,30,.42,.05,.2,0),(0,-.34,0))]
reg('camp_anvil',64,64,4)
def b_camp_pack(R):
    os=[log(V(x,.05,-.03),V(x*.9,.16,1.28),.03,.026,'wood',R) for x in(-.27,.27)]+[log(V(-.30,.08+z*.09,z),V(.30,.08+z*.09,z),.022,.022,'wood') for z in(.18,.62,1.08)]
    os+=[put(K.bevel_box('bag',(.56,.36,.62),'hide',.12),(0,-.08,.52),K.Rx(5)),put(K.bevel_box('bg2',(.44,.30,.30),'canvas',.10),(0,-.06,.98),K.Rx(5))]
    os+=cutlog(V(-.34,-.06,1.27),V(.34,-.06,1.27),.13,None,'blanket')[:1]+[put(K.lathe('rp',[(.135,-.02),(.14,0),(.135,.02)],'rope',n=12),(x,-.06,1.27),K.Ry(90)) for x in(-.2,.2)]
    os+=[put(K.lathe('pot',[(.001,0),(.09,.01),(.12,.08),(.11,.16),(.12,.18)],'iron',n=14),(.36,-.12,.58)),log(V(.30,.02,.84),V(.36,-.12,.76),.008,.008,'iron')]
    os+=[put(box((.05,.014,.9),'steely',(0,0,.45),.005),(-.42-.06*i,-.05,0),K.Ry(-10-5*i)) for i in range(3)]+[put(K.bevel_box('wr',(.22,.06,.24),'hide',.03),(-.47,-.06,.28),K.Ry(-12))]
    os+=[put(K.bevel_box('bx',(.42,.34,.30),'woodx',.02),(.62,-.18,.15),K.Rz(-14)),put(K.lathe('cl',[(.001,0),(.05,.02),(.06,.07),(.04,.11),(.001,.13)],'char',n=8),(.60,-.2,.31)),put(rock(R,.06,'char'),(.72,-.16,.33))]
    return os+[put(tuft(R,40,.7,.05,.2,0),(0,-.4,0))]
reg('camp_pack',96,80,4)
def b_camp_tent(R):
    """三角の雨よけ：入口を こちらに向けた小さなテント"""
    w,hz,y0,y1=1.12,1.46,.25,2.1;os=[];tri=lambda *p: K.solid(K.obj('cv',[V(*q) for q in p],[tuple(range(len(p)))],'canvas',False),.014)
    for s in(-1,1):
        n,m=7,6;vs=[]
        for j in range(m):
            t=j/(m-1)
            for i in range(n): u=i/(n-1);sag=.07*math.sin(math.pi*u)*math.sin(math.pi*t*.9+.2);vs.append(V(s*(w*u+.02),y0+(y1-y0)*t,hz*(1-u)-sag+.02))
        os.append(K.solid(K.obj('cv',vs,[(j*n+i,j*n+i+1,(j+1)*n+i+1,(j+1)*n+i) for j in range(m-1) for i in range(n-1)],'canvas'),.014))
        os.append(tri((s*w,y0-.01,.0),(s*.03,y0-.01,hz-.03),(s*.42,y0-.03,.0)))                                   # 入口の たれ布
        os.append(log(V(s*(w+.12),y0-.06,-.05),V(-s*.10,y0-.02,hz+.16),.032,.028,'wood',R))                       # 入口で交わる2本の柱
        os+=[log(V(s*(w+.16),y,-.03),V(s*(w+.10),y,.14),.02,.016,'wood') for y in(y0+.2,(y0+y1)/2,y1-.2)]        # くい
    os+=[log(V(0,y0-.16,hz+.03),V(0,y1+.1,hz),.03,.026,'wood',R),K.obj('in',[V(-w,y0+.3,0),V(w,y0+.3,0),V(0,y0+.3,hz)],[(0,1,2)],'void',False)]
    os+=[put(K.bevel_box('bed',(.5,.9,.10),'blanket',.04),(.05,y0+.1,.05),K.Rz(6)),put(K.bevel_box('pil',(.34,.2,.13),'hide',.05),(.05,y0+.42,.14))]
    return os+[put(tuft(R,40,1.3,.08,.22,0),(0,y0-.2,0))]
reg('camp_tent',128,92,6)
def b_camp_staff(R):
    T=Tube();pts=[V(.0,0,-.05),V(.02,0,.6),V(.05,0,1.2),V(.07,0,1.55),V(.13,0,1.72),V(.22,0,1.74),V(.27,0,1.64),V(.24,0,1.55)];T.limb(pts,[.034,.03,.027,.026,.024,.021,.017,.012],8,.1)
    return [T.obj('wood'),put(rock(R,.075,'crystal',12,1.0),(.16,0,1.60)),put(K.lathe('bd',[(.034,-.03),(.04,0),(.034,.03)],'goldy',n=10),(.045,0,1.1)),put(tuft(R,10,.1,.04,.18,0),(0,-.06,0))]
reg('camp_staff',32,88,4)
def b_camp_warp(R):
    """転移の石：古い丸い石の台に、青く光る輪と文字。まわりに かたむいた立ち石と結晶"""
    os=[put(K.lathe('dais',[(.001,.0),(.78,.0),(.80,.05),(.74,.11),(.001,.12)],'stone2',n=28,sy=.55),(0,0,0))]
    os+=[put(K.lathe('ring',[(r-.025,.118),(r-.025,.128),(r+.025,.128),(r+.025,.118)],'crystal',n=36,sy=.55),(0,0,0)) for r in(.60,.30)]
    for i in range(8): a=6.283*i/8+.2;os.append(put(box((.03,.10,.012),'crystal',(0,0,0),.004),(math.cos(a)*.45,math.sin(a)*.45*.55,.124),K.Rz(math.degrees(a)+90)))
    tp=lambda v:V(v[0]*(1-.35*(v[2]>0)),v[1]*(1-.25*(v[2]>0)),v[2])
    for x,y,h,ry,rz in((-.86,.30,1.25,-7,12),(.88,.32,1.0,6,-18),(-.98,-.22,.5,-14,30),(.96,-.26,.62,10,-8)):
        os.append(put(K.bevel_box('ms',(.26,.2,h),'stone2' if h>.9 else 'stone',.06,taper=tp),(x,y,h/2-.04),K.Ry(ry)@K.Rz(rz)))
        os.append(put(box((.07,.02,.16),'crystal',(0,0,0),.01),(x*.93,y-.105,h*.62),K.Ry(ry)@K.Rz(rz)))
    os+=[put(rock(R,R.uniform(.05,.08),'crystal',10,1.5),(x,y,.08),K.Ry(R.uniform(-20,20))) for x,y in((-.66,-.34),(.7,-.36),(.2,.44))]
    os+=[put(rock(R,R.uniform(.06,.1),'moss',14,.5),(R.uniform(-.9,.9),.4,R.uniform(.0,.1))) for _ in range(5)]
    return os+[put(tuft(R,36,.9,.05,.2,0),(x,-.42,0)) for x in(-.5,.5)]
reg('camp_warp',124,76,6)
P3.__dict__.update({k:v for k,v in globals().items() if k.startswith('b_')})
if __name__=='__main__':
    if 'bonfire' in sys.argv: sys.argv.remove('bonfire');strip(*bonfire(),'dry' in sys.argv)
    if len(set(sys.argv[1:])-{'dry'}): P3.main()
