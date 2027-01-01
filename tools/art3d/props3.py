"""森の飾りを立体で作り、いまの飾りと同じ大きさ・同じ名前の絵に写す。  python props3.py big_tree road_lantern …（all で全部）
各 b_◯◯(R) は、足もとの まん中を原点に 部品のならびを返す。ground3.py も、影を落とすために同じ形を使う。"""
from b3 import *
def box(sz,m,off=(0,0,0),bev=.02): return K.bevel_box('bx',sz,m,bev,off=off)
def jit(o,R,a=.02):
    for v in o.data.vertices: v.co.x+=R.uniform(-a,a);v.co.y+=R.uniform(-a,a);v.co.z+=R.uniform(-a,a)
    return o
def rock(R,r,m='stone',n=16,fl=.72):
    import bmesh
    b=bmesh.new();s=V(R.uniform(.9,1.25),R.uniform(.8,1.15),R.uniform(.8,1.05)*fl)
    for _ in range(n): b.verts.new(norm(V(R.gauss(0,1),R.gauss(0,1),R.gauss(0,1)))*r*s*R.uniform(.9,1.08))
    h=bmesh.ops.convex_hull(b,input=b.verts);bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS');bmesh.ops.recalc_face_normals(b,faces=b.faces)
    me=bpy.data.meshes.new('rk');b.to_mesh(me);b.free();me.materials.append(K.MAT[m]);o=bpy.data.objects.new('rk',me);bpy.context.scene.collection.objects.link(o);q=o.modifiers.new('b','BEVEL');q.width=r*.16;q.segments=3;q.limit_method='ANGLE';q.angle_limit=.3
    for f in me.polygons: f.use_smooth=True
    return o
class Tube:
    """枝や根の、つながった管"""
    def __init__(s): s.v=[];s.f=[]
    def limb(s,pts,rs,n=9,rough=.13,seed=0):
        prev=None;k0=len(s.v)
        for i,(p,r) in enumerate(zip(pts,rs)):
            d=norm(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]);F=K.frame(d,V(.9,.3,.11));k=len(s.v)
            for j in range(n):
                a=6.2832*j/n;q=r*(1+rough*math.sin(a*3+seed+i*.35)+rough*.6*math.sin(a*5-seed*2+i*.6));s.v.append(p+F@V(math.cos(a)*q,math.sin(a)*q,0))
            if prev is not None: s.f+=[(prev+j,prev+(j+1)%n,k+(j+1)%n,k+j) for j in range(n)]
            prev=k
        s.f.append(tuple(range(prev,prev+n)));s.f.append(tuple(range(k0,k0+n))[::-1])
    def obj(s,m='bark'): return K.obj('tube',s.v,s.f,m)
def grow(T,R,p,d,L,r,dep,wild=.25,up=.05,kids=(2,3),mn=.012,flat=.55):
    seg=max(3,int(L/.14));pts=[p];rs=[r];q=p
    for i in range(seg):
        d=norm(d+V(R.gauss(0,wild)*.55,R.gauss(0,wild)*.55*flat,R.gauss(0,wild)*.45+up*.4));q=q+d*L/seg;pts.append(q);rs.append(r*(1-.45*(i+1)/seg))
        if dep>0 and i>seg*.25 and R.random()<.32 and r>.03: grow(T,R,q,norm(d*.5+V(R.uniform(-1,1),R.uniform(-1,1)*flat,R.uniform(-.1,.8))),L*R.uniform(.35,.6),rs[-1]*.45,dep-2,wild*1.2,up,kids,mn,flat)
    T.limb(pts,rs,n=12 if r>.12 else(8 if r>.04 else 5),rough=.12 if r>.05 else .05,seed=R.uniform(0,6))
    if dep>0 and rs[-1]>mn:
        for k in range(R.choice(kids)):
            a=norm(d*.9+V(R.uniform(-1,1),R.uniform(-1,1)*flat,R.uniform(-.25,.75)));grow(T,R,q,a,L*R.uniform(.58,.82),rs[-1]*R.uniform(.62,.85),dep-1,wild*1.1,up,kids,mn,flat)
def roots(T,R,r,n=6,ln=3.2,h=.55):
    for i in range(n):
        a=6.283*i/n+R.uniform(-.3,.3);c,s=math.cos(a),math.sin(a);l=r*ln*R.uniform(.8,1.25);w=R.uniform(-.5,.5);pts=[];rs=[]
        for k in range(8):
            t=k/7;pts.append(V(c*(r*.45+l*t)-s*w*t*t*l,(s*(r*.45+l*t)+c*w*t*t*l),h*(1-t)**2.4*(r/.25)-.05*t-.02));rs.append(r*(.52-.40*t))
        T.limb(pts,rs,8,.14,seed=i)
def tuft(R,n,rx,ry,h=.22,y0=0,m='blade'):
    vs=[];fs=[]
    for i in range(n):
        x=R.uniform(-rx,rx);y=y0+R.uniform(-ry,ry);a=R.uniform(0,6.28);d=V(math.cos(a),math.sin(a),0);t=V(-d[1],d[0],0)*.011;hh=h*R.uniform(.5,1.1);l=R.uniform(.02,.5)*hh;k=len(vs);b=V(x,y,-.03)
        vs+=[b-t,b+t,b+d*l*.35+V(0,0,hh*.6)+t*.6,b+d*l*.35+V(0,0,hh*.6)-t*.6,b+d*l+V(0,0,hh)];fs+=[(k,k+1,k+2,k+3),(k+3,k+2,k+4)]
    return K.obj('tf',vs,fs,m,False)
# ---------- 木
def tree(R,H,r,lean,first,dep,spread=.8,trunk=None):
    """幹を1本立て、上の方から太い枝を左右に分ける。うすく広がる枯れ木"""
    T=Tube();n=18;pts=[];rs=[];tl=trunk or H*.5
    for i in range(n+1):
        t=i/n;pts.append(V(lean*t*t*tl+math.sin(t*5+first)*r*.5*t,math.sin(t*3.3+first)*r*.3*t,-.1+t*tl));rs.append(r*(1.28-.34*min(1,t*4)-.38*t))
    T.limb(pts,rs,18,.1,first);roots(T,R,r)
    for i,t in enumerate([.62,.74,.86,1,1,1]):
        k=int(t*n);s=(-1)**i;d=norm(V(s*spread*R.uniform(.6,1.25),R.uniform(-.35,.45),R.uniform(.45,1.)) if i<4 else V(R.uniform(-.35,.35)+lean,R.uniform(-.3,.3),1));grow(T,R,pts[k],d,(H-tl)*R.uniform(.52,.66),rs[k]*(.5 if i<3 else .66),dep,.3,.06)
    return [T.obj()]
def b_big_tree(R): return tree(R,7.4,.27,-.1,1.,5,1.05)
def b_big_tree2(R): return tree(R,7.6,.25,.12,4.,5,.85,3.0)
def b_dead_tree(R): return tree(R,2.55,.085,.1,2.,4,.9,1.15)
# ---------- 道ばた
def b_gravestone(R):
    h,w,t=1.0,.66,.19;n=12;out=[(-w/2,-.1),(-w/2,h-w*.5)]+[(-math.cos(a*math.pi/n)*w/2,h-w*.5+math.sin(a*math.pi/n)*w*.46) for a in range(1,n)]+[(w/2,h-w*.5),(w/2,-.1)]
    def slab(s,y,t,m,inner=False):
        q=[(x*s,(z-h*.5)*s+h*.5) for x,z in out];k=len(q);vs=[V(x,y+sy*t/2,z) for sy in(-1,1) for x,z in q];fs=[tuple(range(k)),tuple(range(k,2*k))[::-1]]+[(i,k+i,k+(i+1)%k,(i+1)%k) for i in range(k)];o=K.obj('tb',vs,fs,m,False);b=o.modifiers.new('b','BEVEL');b.width=.022;b.segments=2;return o
    os=[slab(1,0,t,'stone2'),slab(.80,-.012,t,'stone')]+[box(s,'dark',o,.006) for s,o in(((.07,.03,.38),(0,-t/2-.02,.58)),((.27,.03,.07),(0,-t/2-.02,.66)))];os+=[box((.9,.42,.16),'stone2',(0,0,.0),.03)]
    place(os,(0,0,0),K.Rz(-14)@K.Ry(-3)@K.Rx(4));return os+[tuft(R,40,.42,.08,.24,-.24)]
def b_cross(R):
    os=[box((.17,.15,1.34),'stone2',(0,0,.62),.025),box((.66,.15,.16),'stone2',(0,0,.90),.025),box((.44,.36,.2),'stone2',(0,0,.04),.03)]
    for x,z in((0,1.28),(-.33,.9),(.33,.9)): os.append(box((.21,.18,.10) if x==0 else(.09,.18,.21),'stone2',(x,0,z),.02))
    place(os,(0,0,0),K.Rz(-12)@K.Ry(4)@K.Rx(3));return os+[tuft(R,36,.34,.07,.24,-.22)]
def log(a,b,r0,r1,m='wood',R=None,cap=True):
    L=np.linalg.norm(b-a);d=(b-a)/L;n=7;o=K.lathe('lg',[(.001,0),(r0*.93,0),(r0,.02)]+[(r0+(r1-r0)*t+(R.uniform(-.006,.006) if R else 0),L*t) for t in(.25,.5,.75)]+[(r1,L-.02),(r1*.9,L),(.001,L)],m,n=12);put(o,a,K.frame(d,V(.2,1,.1)));return o
def b_road_fence(R):
    os=[];W=3.5;xs=[-1.55,-.55,.5,1.5]
    for i,x in enumerate(xs):
        t=R.uniform(-.07,.07);h=.98+R.uniform(-.08,.1);a=V(x,0,-.1);b=V(x+t,.02,h);os.append(log(a,b,.075,.062,'wood',R));
        for z in(.70,.36): os.append(put(K.lathe('rp',[(.085,-.035),(.095,0),(.085,.035)],'rope',n=12),a+(b-a)*((z+.1)/(h+.1))))
    for i in range(3):
        for z in(.70,.36):
            if (i,z)==(1,.70): os.append(log(V(xs[1]-.15,-.09,.72),V(xs[2]-.12,-.10,.16),.046,.038,'wood',R));continue
            os.append(log(V(xs[i]-.16,-.085,z+R.uniform(-.05,.05)),V(xs[i+1]+.17,-.085,z+R.uniform(-.05,.05)),.05,.042,'wood',R))
    return os+[tuft(R,16,.16,.06,.26).__class__ and place([tuft(R,18,.18,.06,.28)],(x,-.1,0))[0] for x in xs]
def b_road_lantern(R):
    P=[];s=1.28;A=lambda o:P.append(o)
    A(box((.70,.70,.18),'stone2',(0,0,.05),.035));A(box((.50,.50,.13),'stone2',(0,0,.2),.03));A(K.lathe('lp',[(.17,.26),(.13,.38),(.115,.62),(.125,.66),(.115,.70),(.12,1.0),(.16,1.12),(.24,1.17)],'stone2',n=10));A(box((.60,.60,.11),'stone2',(0,0,1.22),.03))
    for x in(-1,1):
        for y in(-1,1): A(box((.085,.085,.42),'stone2',(x*.2,y*.2,1.48),.015))
    for z in(1.31,1.66): A(box((.48,.48,.05),'stone2',(0,0,z),.012))
    A(box((.27,.27,.30),'fire',(0,0,1.48),.04));A(K.lathe('lr',[(.001,1.68),(.60,1.68),(.62,1.72),(.52,1.80),(.24,2.0),(.12,2.08),(.08,2.12),(.13,2.18),(.13,2.24),(.05,2.33),(.001,2.37)],'stone2',n=8))
    place(P,(0,0,0),K.Rz(27));return P+[tuft(R,40,.48,.06,.22,-.44)]
def plank(w,h,R,x,z,y=-.1,tilt=0):
    o=K.bevel_box('pl',(w,.06,h),'woodx',.014);bpy.context.view_layer.objects.active=o;o.data.subdivide if 0 else None
    for v in o.data.vertices: v.co.x+=R.uniform(-.04,.04);v.co.z+=R.uniform(-.015,.015)
    return put(o,(x,y,z),K.Ry(tilt))
def b_sign_wood(R):
    os=[log(V(0,.02,-.1),V(.02,.02,1.62),.075,.066,'wood',R)]
    for i,(z,w,t) in enumerate(((1.32,1.62,-2.5),(.98,1.68,1.8))):
        os.append(plank(w,.29,R,0,z,-.09,t))
        for x in(-.62,.62,0): os.append(put(K.lathe('nl',[(.001,.02),(.018,.014),(.022,0)],'iron',n=8),(x*.95,-.125,z-.06*math.copysign(1,t)*x),K.Rx(90)))
        for k in range(2 if i else 3): a=-.6+.42*k+R.uniform(-.03,.03);os.append(put(box((R.uniform(.2,.34),.012,.035),'dark',(0,0,0),.004),(a+.12,-.122,z+R.uniform(-.03,.05)),K.Ry(t)))
    os.append(put(K.solid(K.lathe('rp',[(.088,-.05),(.098,0),(.088,.05)],'rope',n=12),.01),(0,.02,1.15)));return os+[tuft(R,26,.26,.08,.26,-.08)]
def b_road_sign(R):
    os=[log(V(0,.02,-.1),V(.03,.02,2.12),.08,.068,'wood',R)]
    vs=[(-.82,-.2),(.52,-.2),(.86,0),(.52,.2),(-.82,.2)];k=5;o=K.obj('ar',[V(x+R.uniform(-.02,.02),s*.035,z) for s in(-1,1) for x,z in vs],[tuple(range(k)),tuple(range(k,2*k))[::-1]]+[(i,k+i,k+(i+1)%k,(i+1)%k) for i in range(k)],'woodx',False);b=o.modifiers.new('b','BEVEL');b.width=.014;b.segments=2;os.append(put(o,(0,-.1,1.62),K.Ry(-2)))
    for x0,w,h,z in((-.3,.34,.13,-.04),(-.42,.09,.12,.06),(-.3,.07,.09,.05),(-.18,.09,.12,.06),(.28,.26,.045,0),(.42,.045,.14,0)): os.append(put(box((w,.012,h),'dark',(0,0,0),.005),(x0,-.14,1.62+z)))
    os+=[box((.19,.19,.07),'wood',(.03,.02,2.14),.03)];return os+[tuft(R,26,.28,.08,.26,-.08)]
def b_rubble(R):
    os=[]
    for i in range(16): x=R.gauss(0,.42);r=R.uniform(.09,.24)*(1.15-.5*abs(x));os.append(put(rock(R,r,'stone2'),(x,R.uniform(-.14,.2),max(.0,.34*(1-abs(x))*R.random())+r*.3),K.Rz(R.uniform(0,360))@K.Ry(R.uniform(-30,30))))
    os.append(put(box((.46,.26,.24),'stone2',(0,0,0),.03),(.2,-.05,.42),K.Ry(19)@K.Rz(20)));return os+[tuft(R,40,.95,.05,.2,-.26)]
def skull(R,s=1):
    import bmesh
    os=[];b=bmesh.new();bmesh.ops.create_icosphere(b,subdivisions=3,radius=.13)
    for v in b.verts:
        p=v.co
        if p.z<-.02: p.x*=.72;p.y*=.85
        if p.y<-.05 and p.z<.02: p.y*=.86
    me=bpy.data.meshes.new('sk');b.to_mesh(me);b.free();me.materials.append(K.MAT['bone']);[setattr(f,'use_smooth',True) for f in me.polygons];o=bpy.data.objects.new('sk',me);bpy.context.scene.collection.objects.link(o);os.append(o);os.append(box((.13,.12,.09),'bone',(0,-.05,-.12),.025))
    for x in(-.047,.047): e=K.lathe('ey',[(.001,-.033),(.026,-.02),(.034,0),(.026,.02),(.001,.033)],'dark',n=10);os.append(put(e,(x,-.108,-.012)))
    os.append(box((.022,.03,.035),'dark',(0,-.125,-.06),.005));os+=[box((.006,.01,.04),'dark',(x,-.113,-.15),.001) for x in(-.03,0,.03)]
    place(os,(0,0,0),None,s);return os
def b_skulls(R):
    os=[]
    for x,y,z,a,t in((-.34,-.05,.13,-25,8),(.02,-.1,.14,12,-5),(.37,0,.12,40,20),(-.16,.12,.30,-8,-14),(.2,.1,.29,20,10)): os+=place(skull(R),(x,y,z),K.Rz(a)@K.Ry(t),1.08)
    for i in range(7): a=R.uniform(0,3.1);p=V(R.uniform(-.5,.5),R.uniform(-.2,.05),.03);d=V(math.cos(a),math.sin(a)*.5,R.uniform(-.1,.2))*.17;os.append(log(p-d,p+d,.02,.02,'bone'));os+=[put(rock(R,.032,'bone'),p+s*d) for s in(-1,1)]
    return os
def b_candle(R):
    os=[];rich('wax',(.28,.20,.12),(.46,.36,.24),(.62,.52,.36),9,bump=.3)
    for x,y,h,r in((-.2,.02,.28,.06),(0,-.05,.46,.07),(.19,.03,.2,.065)):
        os.append(put(K.lathe('cd',[(r*1.7,-.02),(r*1.3,.03),(r,.07),(r*.98,h*.9),(r*.9,h),(r*.5,h-.01),(.001,h-.015)],'wax',n=14),(x,y,0)));os.append(put(K.lathe('fl',[(.001,0),(.022,.03),(.026,.06),(.012,.12),(.001,.17)],'fire',n=10),(x,y,h+.02)))
    return os
# ---------- 道の丸太
def b_road_log(R): return [log(V(-.02,-.45,.1),V(.03,.5,.1),.1,.095,'wood',R)]
# 名前 → (よこ, たて, 地面の線が下から何ドット上か)
SIZE=dict(big_tree=(352,384,8),big_tree2=(352,384,8),dead_tree=(144,128,4),gravestone=(36,52,4),cross=(36,60,4),road_fence=(160,60,3),road_lantern=(60,132,8),sign_wood=(84,84,4),road_sign=(88,104,4),rubble=(96,40,5),skulls=(64,36,5),candle=(40,48,4))
EXTRA=None
def fresh():
    K.reset();mats()
    if EXTRA: EXTRA()
FIX=('bough','root','bridge','ruin','castle','stone_b','column','climb','perch','boulder')       # 場所が決まっているので、縮めない
def make(n,spp=48):
    fresh();R=random.Random(sum(map(ord,n)));os=globals()['b_'+n](R);setup(spp);W,H,g=SIZE[n][:3];cx=SIZE[n][3] if len(SIZE[n])>3 else W/2
    bpy.context.view_layer.update();lo=[1e9]*2;hi=[-1e9]*2
    for o in os:
        a=np.empty(len(o.data.vertices)*3,'f4');o.data.vertices.foreach_get('co',a);M=np.array(o.matrix_world);q=a.reshape(-1,3)@M[:3,:3].T+M[:3,3];s_=q[:,2]*CP+q[:,1]*SP;lo=[min(lo[0],q[:,0].min()),min(lo[1],s_.min())];hi=[max(hi[0],q[:,0].max()),max(hi[1],s_.max())]
    k=1. if n.startswith(FIX) else min(1.,(W-2)/PX/(2*max(-lo[0],hi[0])),(H-g-2)/PX/hi[1]);print(n,'scale %.2f'%k,'x %.0f..%.0f / %d'%(lo[0]*PX+cx,hi[0]*PX+cx,W),'y %.0f..%.0f / %d'%(H-g-hi[1]*PX,H-g-lo[1]*PX,H),flush=True)
    if n=='road_lantern': light_pt((0,0,1.48*k),12,r=.2)
    place(os,(0,0,0),None,k);return grade(shoot(n,W,H,cx,H-g))
def main():
    import hd
    a=sys.argv[1:];dry='dry' in a;a=[x for x in a if x!='dry'];a=list(SIZE) if a==['all'] else a
    for n in a:
        im=make(n);im.save(f'{OUT}/{n}_g.png')
        if not dry: hd.save(im,'props/'+n)
if __name__=='__main__': main()
