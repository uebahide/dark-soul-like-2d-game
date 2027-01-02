"""とびらと火：かがり火・たいまつ・鍛冶屋の戸・お城の大門・鍵の扉・霧の門のわく・くさりの門。炎は props_real.flame を 立体の まきの上に重ねる"""
from more3 import *
import more3 as M3
def frame(R,cx,by,r,h,t,y=-.25,d=.7,n=11,key=True):                     # アーチの わく（すべて絵のドット。cx,by＝口の下のまん中）
    k=lambda v:v/PX;zs=k(h)/CP;os=arch(R,0,zs,k(r),y,d,k(t),n,rz=1.12)
    for s in(-1,1): a,b=sorted((s*k(r),s*k(r+t)));os+=wall(R,a,b,-.06,zs,lambda x,z:True,y-.04,d,.33,(.6,.9),rough=.07)
    if key: os.append(put(K.bevel_box('ks',(k(t)*.95,d+.16,k(t)*1.35),'stone',.03,taper=lambda v:V(v[0]*(1+.35*(v[2]>0)),v[1],v[2])),(0,y+d/2-.04,zs+k(r)*1.12+k(t)*.5)))
    return os
def leafs(R,x0,x1,h,top,y,bands=(.18,.5,.82),n=None,ang=0,stud=3):        # 板をならべた とびら。top(x)＝板の上のはし
    os=[];w=abs(x1-x0);n=n or max(3,int(w/.2));lo=min(x0,x1);q=w/n
    for i in range(n):
        a=lo+i*q;t=min(top(a+q*.1),top(a+q*.9));os.append(put(K.bevel_box('dp',(q-.012,.09,t),'wood',.014),(a+q/2,y+R.uniform(-.008,.008),t/2)))
    for b in bands:
        z=h*b;os.append(box((w-.03,.05,.10),'iron',((x0+x1)/2,y-.06,z),.012));os+=[put(K.lathe('st',[(.001,.035),(.022,.022),(.03,0)],'iron',n=8),(lo+w*(j+.5)/stud,y-.085,z),K.Rx(90)) for j in range(stud)]
    if ang: c=V(x0,y,0);[place([o],c,K.Rz(ang)) for o in [place([o],-c)[0] for o in os]]
    return os
def ringh(x,y,z,r=.07): 
    T=Tube();T.limb([V(x+math.cos(a)*r,y-.03,z+math.sin(a)*r) for a in np.linspace(0,6.283,16)],[.016]*16,6);return [T.obj('iron'),put(rock(random.Random(1),.03,'iron'),(x,y,z+r))]
def arc(r,zs,rz=1.12): return lambda x: zs+math.sqrt(max(0,1-min(1,(abs(x)/r))**2))*r*rz
def hole3(r,h,y): return [K.obj('hl',[V(-r*1.03,y,-.05),V(r*1.03,y,-.05)]+[V(math.cos(a)*r*1.03,y,h+math.sin(a)*r*1.17) for a in np.linspace(0,3.1416,21)],[tuple(range(23))],'void',False)]
def gate_exit(R,op):
    r,h=58/PX,132/PX/CP;os=frame(R,104,240,58,132,24);t=arc(r,h)
    if op: os+=leafs(R,-r,0,h,t,.3,ang=78)+leafs(R,r,0,h,t,.3,ang=-78)+hole3(r,h,.55)
    else: os+=leafs(R,-r,-.01,h,t,.18,ang=0)+leafs(R,r,.01,h,t,.18)+hole3(r,h,.35)+ringh(-.2,.08,h*.5,.09)+ringh(.2,.08,h*.5,.09)
    for s in(-1,1):
        x=s*90/PX;os+=wall(R,x-.23,x+.23,-.06,152/PX,lambda a,z:True,-.32,.6,.36,(.6,.9))+[box((.62,.72,.12),'stone',(x,-.02,160/PX),.025),put(K.lathe('sp',[(.33,0),(.30,.05),(.04,1.0),(.001,1.02)],'stone',n=4,a0=45,a1=405),(x,-.02,166/PX)),put(K.lathe('kb',[(.001,-.02),(.07,.03),(.08,.08),(.05,.14),(.001,.16)],'stone',n=12),(x,-.02,166/PX+.98))]
    os+=place(skull(R,2.0),(0,-.42,(240-34)/PX),K.Rx(-4))
    for s in(-1,1): T=Tube();T.limb([V(s*(.16+.30*math.sin(u*1.4)),-.40,(240-28)/PX+.08+.34*u*u) for u in np.linspace(0,1,9)],[.06*(1-.85*u) for u in np.linspace(0,1,9)],9);os.append(T.obj('bone'))
    return os+[box((4.6,1.3,.16),'stone2',(0,-.05,-.03),.03)]
def b_gate_exit(R): return gate_exit(R,0)
def b_gate_exit_open(R): return gate_exit(R,1)
reg('gate_exit',208,248,10);reg('gate_exit_open',208,248,10)
def b_fog_frame(R):
    os=frame(R,92,208,54,104,22,-.35,.8,9)
    for s in(-1,1): x=s*68/PX;os.append(box((.78,1.0,.3),'stone2',(x,.05,.06),.03));os+=place(skull(R,.95),(x,-.48,98/PX),None)
    return os+place(skull(R,1.35),(0,-.52,(208-36)/PX))
reg('fog_frame',184,208,3)
def b_keydoor_frame(R):
    k=32/PX;zs=130/PX;os=[]
    for s in(-1,1): a,b=sorted((s*k,s*(k+19/PX)));os+=wall(R,a,b,-.05,zs,lambda x,z:True,-.25,.7,.34,(.5,.7),rough=.09)
    w=104/PX/5
    for i in range(5): x=(i-2)*w;key=i==2;os.append(put(K.bevel_box('ln',(w-.02,.82 if not key else .95,(28 if not key else 34)/PX),'brick',.03,taper=lambda v,i=i:V(v[0]+(i-2)*.05*(1 if v[2]>0 else -1)*.6,v[1],v[2])),(x,.08-.02*key,zs+15/PX)))
    T=Tube();c=V(0,-.44,zs+.47);T.limb([c+V(math.cos(a)*.075,0,math.sin(a)*.075) for a in np.linspace(0,6.283,16)],[.024]*16,6);T.limb([c-V(0,0,.07),c-V(0,0,.34)],[.024,.024],6);T.limb([c-V(0,0,.32),c-V(-.1,0,.32)],[.022,.022],6);T.limb([c-V(0,0,.24),c-V(-.085,0,.24)],[.022,.022],6);return os+[T.obj('goldy')]
reg('keydoor_frame',112,160,2)
def b_keydoor_leaf(R): return leafs(R,-32/PX,32/PX,128/PX,lambda x:128/PX,0,(.14,.5,.86),6,0,4)
reg('keydoor_leaf',72,136,4)
def b_gate(R): return leafs(R,-.34,.34,96/PX,lambda x:94/PX,0,(.16,.5,.84),4,0,2)
reg('gate',40,96,0)
def b_gate_smith(R):
    r,h=28/PX,68/PX;os=frame(R,52,144,28,68,14,-.22,.6,9,False);os+=leafs(R,-r,r,h,arc(r,h),.1,(.2,.52),6,0,4)+hole3(r,h,.3)+ringh(.17,.0,h*.52,.06)
    os+=[box((.30,.10,.30),'lit',(0,.03,h*.98),.02),box((.38,.13,.05),'iron',(0,.0,h*.98-.17),.01),box((.38,.13,.05),'iron',(0,.0,h*.98+.17),.01)]+[box((.025,.14,.34),'iron',(x,-.01,h*.98),.005) for x in(-.15,-.05,.05,.15)]+[box((2.1,1.0,.13),'stone2',(0,0,-.02),.03)]
    z=(144-26)/PX;os+=[box((1.0,.09,.56),'woodx',(0,-.34,z),.02),log(V(-.52,-.3,z+.42),V(.52,-.3,z+.42),.03,.03,'iron')]+[log(V(x,-.33,z+.25),V(x,-.31,z+.42),.014,.014,'iron') for x in(-.34,.34)]
    os+=[box((.5,.06,.09),'steely',(-.02,-.42,z+.12),.012),put(K.lathe('hn',[(.045,0),(.03,.1),(.001,.2)],'steely',n=10),(-.26,-.42,z+.12),K.Ry(-90)),box((.17,.06,.13),'steely',(.02,-.42,z+.02),.012),box((.36,.07,.07),'steely',(.02,-.42,z-.08),.012)];return os
reg('gate_smith',104,148,4)
import more4 as MO4
from more4 import *
def more():
    MO4.mats()
    extra();glow('void',(.004,.004,.006),1);rich('steely',(.25,.26,.29),(.5,.52,.57),(.75,.77,.82),9,bump=.3,rough=.4)
P3.EXTRA=more
# ---------- 火
def fire_parts(R):
    bk=[];fr=[]
    for i in range(13):
        a=6.283*i/13+R.uniform(-.1,.1);x,y=math.cos(a)*.98,math.sin(a)*.5;(fr if y<-.12 else bk).append(put(rock(R,R.uniform(.15,.21),'stone'),(x,y,.06),K.Rz(R.uniform(0,360))))
    bk.append(put(K.solid(K.lathe('ash',[(.001,.05),(.6,.03),(.85,-.03)],'char',n=24,sy=.5),.02),(0,0,0)))
    for a,l in((8,.85),(172,.85),(60,.8),(122,.8),(-38,.75),(-140,.75)): c,s=math.cos(math.radians(a)),math.sin(math.radians(a))*.55;(fr if s<-.2 else bk).append(log(V(c*l,s*l,.1),V(-c*.05,-s*.05,.62),.085,.06,'char' if a in(60,122) else 'bark',R))
    for a in range(0,360,30): bk.append(put(rock(R,.05,'ember'),(math.cos(a)*R.uniform(.1,.45),math.sin(a)*.2,.09)))
    tp=V(0,0,2.52)
    for s in(-1,1): fr.append(log(V(s*.95,-.32,-.02),tp+V(-s*.05,0,.08),.032,.026,'iron'))
    bk.append(log(V(0,.55,-.02),tp+V(0,0,.05),.03,.024,'iron'));fr.append(put(K.lathe('br',[(.001,-.06),(.08,-.05),(.09,0),(.06,.05),(.03,.1),(.001,.2)],'goldy',n=12),tp))
    z=1.98;fr+=[log(tp-V(0,0,.05),V(0,0,z+.22),.014,.014,'iron'),put(K.lathe('lc',[(.06,.20),(.17,.14),(.18,.10)],'iron',n=12),(0,0,z)),put(K.lathe('lb',[(.17,-.12),(.15,-.18),(.001,-.22)],'iron',n=12),(0,0,z))]+[log(V(math.cos(a)*.15,math.sin(a)*.15,z-.13),V(math.cos(a)*.16,math.sin(a)*.16,z+.12),.014,.014,'iron') for a in np.linspace(.3,6.58,7)[:-1]]
    return bk,fr,z
def bonfire():
    import props_real as PR,hd
    R=random.Random(3);fresh();bk,fr,z=fire_parts(R);setup(64);
    for o in bk: 
        if o.name.startswith('rk') and o.data.materials[0].name=='ember': o.hide_render=True
    W=H=128;G=8;cold=grade(shoot('bf0',W,H,64,H-G))
    for o in bk: o.hide_render=False
    fl=put(K.lathe('lf',[(.001,-.13),(.11,-.1),(.10,.06),(.001,.11)],'fire',n=12),(0,0,z));fr.append(fl)
    light_pt((0,-.05,.75),85,(1,.42,.12),.25);light_pt((0,-.5,.5),22,(1,.45,.14),.2);light_pt((0,-.3,z),4,(1,.55,.2),.1);hot=grade(shoot('bf1',W,H,64,H-G))
    for o in bk: o.visible_camera=False
    front=grade(shoot('bf2',W,H,64,H-G));fs=[cold]
    for f in range(8):
        im=hot.copy()
        for x,h,w,sd in((-6.4,15,4.6,2),(6.6,17,4.4,5),(-2.6,25,6.4,1),(3,28,6.2,4),(0,34,7.6,0)): im=PR.flame(im,(32+x)*2/PR.Z,57.6*2/PR.Z,h*2/PR.Z,w*2/PR.Z,f,8,sd,.74)
        im=im.convert('RGBA');im.alpha_composite(front);fs.append(im)
    return fs,'bonfire'
def torch():
    import props_real as PR
    R=random.Random(4);fresh();os=[log(V(0,-.12,0),V(0,-.16,.52),.045,.06,'wood',R),put(K.lathe('cup',[(.07,0),(.10,.04),(.15,.17),(.17,.19),(.14,.20),(.001,.17)],'iron',n=14),(0,-.16,.48)),box((.14,.05,.52),'iron',(-.2,.05,.12),.012),log(V(-.2,.02,.0),V(0,-.12,.06),.022,.022,'iron'),log(V(-.2,.02,.26),V(0,-.14,.30),.022,.022,'iron'),put(K.lathe('bd',[(.065,-.03),(.075,0),(.065,.03)],'iron',n=12),(0,-.14,.30))]
    setup(64);light_pt((0,-.2,1.0),9,(1,.45,.13),.15);b=grade(shoot('tc',48,80,24,76));return [PR.flame(b,24/PR.Z,44/PR.Z,32/PR.Z,8.8/PR.Z,f,8) for f in range(8)],'torch'
def wall_lamp():
    """壁の照明：壁から出た 鉄のうでと、油の火皿（9こま。0＝消えている）。fire_stand.gd の look = "wall" """
    import props_real as PR
    R=random.Random(6);fresh();rich('ruststone',(.05,.045,.045),(.15,.14,.14),(.30,.28,.28),6,bump=1)
    os=[put(K.bevel_box('pl',(.34,.10,.62),'iron',.03),(0,.34,-.10)),log(V(0,.34,-.30),V(0,-.12,.10),.045,.04,'iron'),log(V(0,.34,.10),V(0,-.05,.16),.035,.03,'iron')]
    os+=[put(K.lathe('cup',[(.001,-.16),(.10,-.13),(.22,.02),(.27,.14),(.29,.17),(.25,.17),(.19,.06),(.001,.02)],'iron',n=20),(0,-.16,.20))]+[log(V(math.cos(a)*.27,-.16+math.sin(a)*.27,.35),V(math.cos(a)*.31,-.16+math.sin(a)*.31,.55),.018,.012,'iron') for a in np.linspace(.4,6.68,7)[:-1]]
    os+=[put(rock(R,.07,'char'),(R.uniform(-.14,.14),-.16+R.uniform(-.1,.1),.27)) for _ in range(9)]
    setup(64,1.6,1.2,.8,.5);W,H,GY=64,104,76;cold=grade(shoot('wl0',W,H,32,GY));light_pt((0,-.3,.75),11,(1,.45,.13),.15);hot=grade(shoot('wl1',W,H,32,GY));fs=[cold]
    for f in range(8):
        im=hot
        for x,h,w,sd in((-4,13,4.,2),(4,15,4.,5),(0,25,6.4,1)): im=PR.flame(im,(32+x)/PR.Z,(GY-13)/PR.Z,h*1.35/PR.Z,w*1.35/PR.Z,f,8,sd)
        fs.append(im.convert('RGBA'))
    return fs,'wall_lamp'
def strip(fs,name,dry):
    import hd
    w,h=fs[0].size;s=Image.new('RGBA',(w*len(fs),h));[s.paste(f,(i*w,0)) for i,f in enumerate(fs)];s.save(f'{OUT}/{name}_g.png')
    if not dry: hd.save(s,'props/'+name)
P3.__dict__.update({k:v for k,v in globals().items() if k.startswith('b_')})
if __name__=='__main__':
    for n in('bonfire','torch','wall_lamp'):
        if n in sys.argv: sys.argv.remove(n);strip(*globals()[n](),'dry' in sys.argv)
    if len(set(sys.argv[1:])-{'dry'}): P3.main()
