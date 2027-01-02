# 立体の騎士（Blender）。関節の位置は自分で計算し、よろいの部品（硬い板）をその場所に置く。
import bpy, math, sys, os
import numpy as np
from mathutils import Matrix
V=lambda *a: np.array(a,float)
def norm(v): return v/ (np.linalg.norm(v)+1e-9)
def Rz(d): a=math.radians(d); c,s=math.cos(a),math.sin(a); return np.array([[c,-s,0],[s,c,0],[0,0,1.]])
def Ry(d): a=math.radians(d); c,s=math.cos(a),math.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c.real]])
def Rx(d): a=math.radians(d); c,s=math.cos(a),math.sin(a); return np.array([[1,0,0],[0,c,-s],[0,s,c]])
THIGH,SHIN,UARM,FARM=.43,.42,.29,.27
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    import addon_utils; addon_utils.enable("cycles",default_set=True)
MAT={}
def mat(name,col,metal=0,rough=.5,bump=0,emit=0,scale=18):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value=(*col,1); b.inputs["Metallic"].default_value=metal; b.inputs["Roughness"].default_value=rough
    if bump:
        n=nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value=scale; n.inputs["Detail"].default_value=6
        tc=nt.nodes.new("ShaderNodeTexCoord"); nt.links.new(tc.outputs["Object"],n.inputs["Vector"])
        bp=nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value=bump; bp.inputs["Distance"].default_value=.02
        nt.links.new(n.outputs["Fac"],bp.inputs["Height"]); nt.links.new(bp.outputs["Normal"],b.inputs["Normal"])
        r=nt.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position=.35; r.color_ramp.elements[1].position=.62
        r.color_ramp.elements[0].color=(*[c*.45 for c in col],1); r.color_ramp.elements[1].color=(*col,1)
        nt.links.new(n.outputs["Fac"],r.inputs["Fac"]); nt.links.new(r.outputs["Color"],b.inputs["Base Color"])
    MAT[name]=m; return m
def mats():
    mat("steel",(.62,.67,.76),1,.33,.25); mat("steel2",(.36,.40,.48),1,.42,.3); mat("gold",(.95,.62,.20),1,.3,.1)
    mat("red",(.42,.018,.022),0,.75,.3,scale=30); mat("dark",(.012,.012,.016),0,.8); mat("leather",(.10,.045,.02),0,.6,.2)
    mat("blade",(.86,.90,.97),1,.16); mat("plume",(.62,.03,.025),0,.6,.5,scale=45); mat("blue",(.05,.08,.17),.4,.45,.1)
    # ---- 装備の形（FORMS）で使う材質
    mat("hide",(.23,.11,.045),0,.62,.35,scale=26); mat("hide2",(.085,.04,.02),0,.7,.3); mat("brass",(.55,.38,.15),1,.42,.15); mat("hidecloth",(.13,.075,.04),0,.8,.3,scale=30)
    mat("bone",(.80,.74,.58),0,.5,.3,scale=14); mat("bone2",(.50,.44,.32),0,.6,.35,scale=14); mat("cloth",(.035,.032,.04),0,.85,.2,scale=30); mat("cloth2",(.09,.075,.08),0,.85,.3,scale=30)
    mat("silk",(.78,.78,.84),0,.55,.25,scale=34); mat("silk2",(.50,.52,.64),0,.6,.25,scale=34); mat("silktrim",(.72,.62,.38),.6,.4,.1)
    mat("iron",(.17,.18,.21),1,.48,.4,scale=22); mat("iron2",(.075,.08,.095),1,.58,.35,scale=22); mat("rivet",(.42,.44,.50),1,.35,.1); mat("navy",(.045,.055,.10),0,.8,.3,scale=30)
    mat("ironblade",(.46,.48,.54),1,.26,.12,scale=40); mat("fang",(.92,.86,.66),0,.32,.1); mat("wolf",(.27,.26,.27),0,.95,.9,scale=70); mat("wolf2",(.12,.115,.12),0,.9,.6,scale=50); mat("wolffur",(.62,.60,.56),0,.95,.9,scale=80)
    mat("ash",(.21,.21,.24),0,.8,.3,scale=30); mat("silkc",(.74,.74,.80),0,.6,.3,scale=30); mat("petal",(.78,.27,.42),0,.7,.3,scale=30)
    # 弓と矢（手に持つ道具）
    mat("yew",(.34,.15,.055),0,.42,.35,scale=24); mat("horn",(.66,.55,.36),0,.35,.15); mat("cord",(.85,.82,.72),0,.7); mat("shaft",(.52,.36,.19),0,.6,.1); mat("fletch",(.62,.10,.08),0,.8,.2); mat("quiver",(.15,.07,.032),0,.6,.35)
    for k,c in IDCOL.items():
        m=bpy.data.materials.new("id_"+k); m.use_nodes=True; nt=m.node_tree; nt.nodes.clear(); e=nt.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value=(*c,1); o=nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(e.outputs[0],o.inputs[0]); MAT["id_"+k]=m
# ---- 装備ごとの形。slot＝どの装備の部品か（armor＝よろい、shoes＝くつ、helmet＝かぶと、cape＝マント、weapon＝剣、shield＝盾）
IDCOL=dict(armor=(1,0,0),shoes=(0,1,0),helmet=(0,0,1),cape=(1,1,0),weapon=(1,0,1),shield=(0,1,1),tool=(1,1,1))      # 「どの装備の部品が見えているか」を写す時の色
SLOT="armor"; REMAP={}; OUTFIT={}
def use(slot):
    """これから作る部品が どの装備の物かを決める（材質の入れかえも その装備の pal を使う）"""
    global SLOT,REMAP; SLOT=slot; REMAP=OUTFIT.get(slot,{}).get("pal",{})
FORMS={
    # 剣：L＝長さ、w＝刃の半分のはば、teeth＝ぎざぎざ、curve＝そり
    "bone_sword":dict(slot="weapon",L=.80,w=.041,teeth=.22,pal=dict(blade="bone",gold="bone2",leather="hide2")),
    "fang_dagger":dict(slot="weapon",L=.54,w=.047,curve=.11,guard=.13,pal=dict(blade="fang",gold="hide2",leather="hide")),
    "iron_sword":dict(slot="weapon",L=.90,w=.047,guard=.27,pal=dict(blade="ironblade",gold="iron2",leather="hide2")),
    # 盾：shape round＝丸、heater＝下がとがった形
    "bone_shield":dict(slot="shield",shape="round",r=.215,bars=1,pal=dict(gold="bone",blue="bone2",steel="bone")),
    "hide_shield":dict(slot="shield",shape="round",r=.20,studs=1,pal=dict(gold="hide2",blue="hide",steel="brass")),
    "hand_torch":dict(slot="shield",shape="torch"),      # 松明（灯している間、盾のかわりに左手に持つ。炎はゲームが 先の場所に描く）
    "iron_shield":dict(slot="shield",shape="heater",scale=1.07,pal=dict(gold="iron2",blue="iron",steel="rivet")),
    # かぶと
    "bone_helm":dict(slot="helmet",kind="skull",plume=0,pal=dict(steel="bone",steel2="bone2",gold="bone2")),
    "hide_hood":dict(slot="helmet",kind="hood",plume=0,pal=dict(steel="hide",steel2="hide2",gold="hide2")),
    "iron_helm":dict(slot="helmet",kind="great",plume=0,pal=dict(steel="iron",steel2="iron2",gold="rivet")),
    # よろい：paul＝肩当ての枚数、fauld＝腰の板、plates＝腹の板、skirt＝腰の布の長さ、ribs＝あばらの骨
    "leather_armor":dict(slot="armor",paul=1,plates=0,pal=dict(steel="hide",steel2="hide2",gold="brass",red="hidecloth",leather="hide2")),
    "bone_armor":dict(slot="armor",paul=2,plates=0,ribs=1,pal=dict(steel="bone",steel2="cloth",gold="bone2",red="cloth2")),
    "silk_robe":dict(slot="armor",paul=0,fauld=0,plates=0,skirt=.80,pal=dict(steel="silk",steel2="silk2",gold="silktrim",red="silk",leather="silktrim")),
    "iron_armor":dict(slot="armor",paul=3,paulk=1.24,pal=dict(steel="iron",steel2="iron2",gold="rivet",red="navy")),
    # くつ（すねから下）：cuff＝毛皮のふち
    "hide_shoes":dict(slot="shoes",pal=dict(steel="hide",steel2="hide2",gold="hide2")),
    "wolf_shoes":dict(slot="shoes",cuff=1,pal=dict(steel="wolf",steel2="wolf2",gold="wolffur")),
    "silk_shoes":dict(slot="shoes",pal=dict(steel="silk",steel2="silk2",gold="silktrim")),
    "iron_boots":dict(slot="shoes",pal=dict(steel="iron",steel2="iron2",gold="rivet")),
    # マント（色だけ）
    "ash_cape":dict(slot="cape",pal=dict(red="ash")),"silk_cape":dict(slot="cape",pal=dict(red="silkc")),"petal_cape":dict(slot="cape",pal=dict(red="petal")),
}
def wear(*forms):
    """身につける装備の形を決める（build の前に呼ぶ）"""
    OUTFIT.clear()
    for f in forms:
        if f in FORMS: OUTFIT[FORMS[f]["slot"]]=FORMS[f]
def obj(name,verts,faces,m,smooth=True,coll=None):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.materials.append(MAT[REMAP.get(m,m)]); me.update()
    if smooth:
        for p in me.polygons: p.use_smooth=True
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); o["slot"]=SLOT; return o
def lathe(name,prof,m,sx=1,sy=1,n=28,bend=None,a0=0,a1=360,ridge=0):
    vs=[];fs=[];full=abs(a1-a0)>=360; k=n if full else n+1
    for r,z in prof:
        for i in range(k):
            a=math.radians(a0+(a1-a0)*i/n); x=math.cos(a)*r*sx; y=math.sin(a)*r*sy
            if ridge and math.cos(a)>0: x+=ridge*r*max(0,1-abs(math.sin(a))*2.2)
            p=V(x,y,z); vs.append(bend(p) if bend else p)
    for j in range(len(prof)-1):
        for i in range(n if full else n):
            a=j*k+i;b=j*k+(i+1)%k; fs.append((a,b,b+k,a+k))
    return obj(name,vs,fs,m)
def solid(o,t):
    md=o.modifiers.new("s","SOLIDIFY"); md.thickness=t; md.offset=0; return o
def bevel_box(name,sz,m,bev=.01,taper=None,off=(0,0,0)):
    x,y,z=[s/2 for s in sz]; vs=[V(i*x,j*y,k*z) for k in(-1,1) for j in(-1,1) for i in(-1,1)]
    if taper: vs=[taper(v) for v in vs]
    o=obj(name,[v+V(*off) for v in vs],[(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)],m,False)
    b=o.modifiers.new("b","BEVEL"); b.width=bev; b.segments=3; return o
def ring(name,r,z,m,sx=1,sy=1,t=.012,bend=None,a0=0,a1=360,ridge=0):
    return lathe(name,[(r,z-t),(r+t*.9,z-t*.5),(r+t*.9,z+t*.5),(r,z+t)],m,sx,sy,a0=a0,a1=a1,bend=bend,ridge=ridge)
class Part:
    k=1.0
    def __init__(s,*os): s.os=os
    def put(s,p,R):
        R=R*s.k; M=Matrix(((*R[0],p[0]),(*R[1],p[1]),(*R[2],p[2]),(0,0,0,1)))
        for o in s.os: o.matrix_world=M
def build():
    P={}; drop=lambda os_:[bpy.data.objects.remove(o,do_unlink=True) for o in os_]
    AR,SH,HE,WE,SD=[OUTFIT.get(k,{}) for k in("armor","shoes","helmet","weapon","shield")]
    for s in "LR":
        use("armor")
        # 太もも（z: 0＝股 → THIGH＝ひざ）
        P["thigh"+s]=Part(lathe("th",[(.06,-.03),(.088,.02),(.092,.12),(.080,.26),(.064,.38),(.058,.43)],"steel2"),
            solid(lathe("cuisse",[(.099,.06),(.101,.14),(.090,.26),(.076,.35)],"steel",a0=-115,a1=115),.008), ring("cr",.078,.345,"gold",a0=-115,a1=115,t=.008))
        P["knee"+s]=Part(lathe("kn",[(.001,-.085),(.045,-.07),(.070,-.03),(.074,.005),(.066,.04),(.040,.07),(.001,.08)],"steel",sx=1.08),
            lathe("fan",[(.001,-.012),(.085,-.008),(.085,.008),(.001,.012)],"gold",sx=.5,sy=1.0))
        use("shoes")
        P["shin"+s]=Part(lathe("sh",[(.056,-.01),(.062,.05),(.070,.12),(.064,.21),(.048,.33),(.044,.40),(.052,.43)],"steel",ridge=.12,bend=lambda p:p+V(-.018*math.sin(min(1,max(0,p[2]/.3))*math.pi),0,0)),
            ring("gr",.064,.045,"gold",t=.022 if SH.get("cuff") else .008,ridge=.12))
        # 足（x＝つま先の向き、z＝上）
        vs=[];fs=[];pr=[(-.085,.030,.075),(-.05,.046,.105),(.01,.050,.110),(.07,.053,.085),(.12,.050,.066),(.155,.040,.050)]
        n=14
        for x,w,h in pr:
            for i in range(n):
                a=2*math.pi*i/n; z=math.sin(a); vs.append(V(x,math.cos(a)*w,(z*h if z>0 else z*.012)-.085))
        for j in range(len(pr)-1):
            for i in range(n): a=j*n+i;b=j*n+(i+1)%n; fs.append((a,b,b+n,a+n))
        fs+= [tuple(range(n))[::-1]]
        foot=obj("foot",vs,fs,"steel2")
        pl=[]
        for k,(x,w,h) in enumerate([(.03,.056,.102),(.075,.056,.080),(.12,.051,.062)]):
            o=lathe("lame",[(1,-.022),(1.03,0),(1,.022)],"steel",a0=10,a1=170,n=12)
            for v in o.data.vertices: c=v.co.copy(); v.co=(x+c[2],c[0]*w,c[1]*h-.083)
            pl.append(solid(o,.006))
        tv=[];tf=[]; tp=[(-.035,.046,.060),(.0,.050,.058),(.04,.043,.048),(.085,.020,.032),(.105,.004,.020)]
        for x,w,h in tp:
            for i in range(n): a=2*math.pi*i/n; z=math.sin(a); tv.append(V(x,math.cos(a)*w,(z*h if z>0 else z*.010)-.005))
        for j in range(len(tp)-1):
            for i in range(n): a=j*n+i;b=j*n+(i+1)%n; tf.append((a,b,b+n,a+n))
        P["toe"+s]=Part(obj("toe",tv,tf,"steel"))
        P["foot"+s]=Part(foot,*pl)
        use("armor")
        P["uarm"+s]=Part(lathe("ua",[(.040,-.02),(.056,.04),(.058,.14),(.048,.24),(.044,.29)],"steel2"),solid(lathe("rer",[(.063,.10),(.065,.16),(.055,.235)],"steel",a0=-140,a1=140),.007))
        P["elbow"+s]=Part(lathe("el",[(.001,-.062),(.040,-.045),(.056,0),(.040,.045),(.001,.062)],"steel"),lathe("ef",[(.001,-.009),(.066,-.006),(.066,.006),(.001,.009)],"gold",sx=.62))
        P["farm"+s]=Part(lathe("fa",[(.044,-.01),(.056,.05),(.054,.12),(.042,.21),(.040,.235),(.060,.20)][:5],"steel"),lathe("cuff",[(.040,.17),(.066,.165),(.060,.20),(.043,.255)],"steel2"),ring("cf",.063,.168,"gold",t=.007))
        P["hand"+s]=Part(lathe("ha",[(.001,-.045),(.032,-.035),(.043,0),(.040,.035),(.022,.055),(.001,.06)],"steel2",sx=1.0,sy=.85))
        # 肩当て（3枚重ね）
        sg=1 if s=="L" else -1; os_=[]
        for k,(r,dz,tilt) in enumerate([(.110,.035,0),(.102,-.018,10),(.092,-.062,18)][:AR.get("paul",3)]):
            pf=[(r*math.cos(math.radians(a)),r*.82*math.sin(math.radians(a))) for a in ((85,65,45,25,8,-6) if k==0 else (38,20,5,-8))]
            pf=[(max(.001,a),b) for a,b in pf]
            o=lathe("pa",pf,"steel",sx=1.05,sy=.95); rr=ring("pr",r*.995,-.008 if k<2 else -.011,"gold" if k!=1 else "steel2",sx=1.05,sy=.95,t=.007)
            for q in (o,rr):
                for v in q.data.vertices:
                    c=Rx(-sg*(18+tilt))@np.array(v.co)+V(0,sg*(.012+k*.014),dz); v.co=c
            os_+= [solid(o,.006),rr]
        P["paul"+s]=Part(*os_)
    # 腰（z＝上、原点＝腰の中心）
    P["hip"]=Part(lathe("pelv",[(.10,-.09),(.150,-.05),(.158,.02),(.140,.08),(.125,.13)],"steel2",sx=.84),
        *[solid(lathe("fa%d"%k,[(.150+k*.013,.055-k*.036),(.172+k*.013,.010-k*.036)],"steel",sx=.86),.006) for k in range(3 if AR.get("fauld",1) else 0)],
        ring("belt",.150,.075,"leather",sx=.86,t=.020),bevel_box("buck",(.02,.07,.055),"gold",.006,off=(.142,0,.075)))
    # 胸（原点＝背骨のつけ根、z＝上）
    def cb(p): return p+V(.018*math.sin(max(0,min(1,(p[2])/.36))*math.pi),0,0)
    P["chest"]=Part(lathe("cu",[(.118,-.03),(.126,.03),(.150,.10),(.178,.19),(.190,.27),(.180,.34),(.140,.395),(.085,.425),(.060,.44)],"steel",sx=.78,sy=1.02,bend=cb,ridge=.13),
        ring("cw",.121,.0,"gold",sx=.80,sy=1.03,t=.012,bend=cb,ridge=.13),ring("gor",.098,.415,"gold",sx=.86,sy=1.0,t=.010),
        lathe("gorg",[(.105,.405),(.082,.45),(.070,.49),(.074,.505)],"steel2",sx=.92),
        *[solid(lathe("pl%d"%k,[(.134+k*.012,.055+k*.035),(.150+k*.012,.088+k*.035)],"steel2",sx=.80,sy=1.03,bend=cb,ridge=.13,a0=-70,a1=70),.005) for k in range(2 if AR.get("plates",1) else 0)],
        *[ring("rib%d"%k,r,z,"gold",sx=.80,sy=1.03,t=.013,bend=cb,ridge=.13,a0=-105,a1=105) for k,(r,z) in enumerate([(.156,.10),(.178,.175),(.192,.25),(.188,.32)] if AR.get("ribs") else [])])
    use("helmet")
    # 頭（原点＝首の上、z＝上）：とがったかぶと＋横の目の穴
    def hb(p): return p+V(.012+.10*max(0,(.12-p[2]))*(1 if p[0]>0 else -.3)*(1 if p[2]<.12 else 0),0,0)
    helm=lathe("he",[(.080,-.045),(.100,-.01),(.112,.05),(.118,.11),(.114,.165),(.095,.215),(.062,.250),(.024,.270),(.001,.276)],"steel",sx=1.08,sy=.90,bend=hb,ridge=.16)
    vis=solid(lathe("vi",[(.112,-.035),(.123,.02),(.124,.088)],"steel2",sx=1.10,sy=.92,a0=-88,a1=88,bend=hb,ridge=.20),.007)
    slit=lathe("sl",[(.1195,.094),(.1245,.098),(.1245,.116),(.1195,.120)],"dark",sx=1.10,sy=.92,a0=-74,a1=74,bend=hb,ridge=.18)
    brow=ring("br",.119,.130,"gold",sx=1.10,sy=.92,a0=-95,a1=95,t=.008,bend=hb,ridge=.17)
    comb=solid(obj("comb",[V(.10*math.cos(math.radians(a))*r+.01,0,.13+.155*math.sin(math.radians(a))*r) for a in range(0,181,15) for r in(.93,1.06)],[(2*i,2*i+2,2*i+3,2*i+1) for i in range(12)],"gold"),.014)
    holes=[]
    for sgn in(1,-1):
        for i in range(3):
            for j in range(2):
                a=math.radians(sgn*(18+j*14)); z=.012+i*.024; r=.1235
                p=hb(V(math.cos(a)*r*1.10+.20*r*max(0,1-abs(math.sin(a))*2.2),math.sin(a)*r*.92,z)); o=bevel_box("h",(.012,.010,.010),"dark",.002,off=p); holes.append(o)
    P["head"]=Part(helm,vis,slit,brow,comb,*holes)
    if HE.get("kind"): drop(P["head"].os); P["head"]=Part(*head_form(HE["kind"]))
    use("weapon")
    # 剣（z＝刃の向き、原点＝にぎり）
    L=.86; w=.034; bl=[V(0,-w,.09),V(.010,0,.09),V(0,w,.09),V(-.010,0,.09),V(0,-w*.72,L-.10),V(.007,0,L-.10),V(0,w*.72,L-.10),V(-.007,0,L-.10),V(0,0,L)]
    bf=[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)]+[(4+i,4+(i+1)%4,8) for i in range(4)]
    if WE: bl,bf=blade_form(WE)
    P["sword"]=Part(obj("bl",bl,bf,"blade",False),bevel_box("gd",(.026,WE.get("guard",.23),.028),"gold",.008,off=(0,0,.085)),lathe("gp",[(.016,-.085),(.019,0),(.016,.075)],"leather"),lathe("pm",[(.001,-.125),(.026,-.112),(.028,-.098),(.001,-.08)],"gold"))
    use("shield")
    # 盾（x＝おもて、z＝上）
    def sh(scale,x0,m,nm):
        vs=[];fs=[];N=14;M=9
        for j in range(N+1):
            t=j/N; z=.25-.58*t; wd=.205*(1 if t<.42 else math.sqrt(max(0,1-((t-.42)/.58)**2.1)))
            for i in range(M):
                u=i/(M-1)*2-1; y=u*max(wd,.004)*scale; vs.append(V(x0-.9*y*y*1.1+.02*(1-abs(u)),y,(z+.04)*scale-.04))
        for j in range(N):
            for i in range(M-1): a=j*M+i; fs.append((a,a+1,a+1+M,a+M))
        return solid(obj(nm,vs,fs,m),.012)
    P["shield"]=Part(sh(1,.0,"gold","s1"),sh(.90,.010,"blue","s2"),bevel_box("c1",(.014,.036,.42),"gold",.005,off=(.034,0,-.03)),bevel_box("c2",(.014,.25,.036),"gold",.005,off=(.026,0,.07)),lathe("bo",[(.001,.05),(.03,.045),(.04,.03)],"steel"))
    for v in P["shield"].os[-1].data.vertices: c=v.co.copy(); v.co=(c[2]+.0,c[1],c[0]+.07)
    if SD.get("shape")=="round": drop(P["shield"].os); P["shield"]=Part(*round_shield(SD))
    elif SD.get("shape")=="torch": drop(P["shield"].os); P["shield"]=Part(*torch())
    elif SD.get("shape")=="heater":
        drop(P["shield"].os[2:4]); P["shield"]=Part(*P["shield"].os[:2],P["shield"].os[4],*[bevel_box("rv",(.012,.022,.022),"steel",.004,off=(.022,y,z)) for y,z in((-.13,.17),(.13,.17),(-.10,-.05),(.10,-.05),(0,-.22))])
    P['head'].k=1.14; P['paulL'].k=P['paulR'].k=1.13; P['shield'].k=.94; P['elbowL'].k=P['elbowR'].k=P['kneeL'].k=P['kneeR'].k=1.08; P['sword'].k=1.12; P['handL'].k=P['handR'].k=1.15; P['footL'].k=P['footR'].k=1.06
    if AR.get("paulk"): P['paulL'].k=P['paulR'].k=AR["paulk"]
    if SD.get("scale"): P['shield'].k*=SD["scale"]
    return P
def blade_form(sp):
    """剣の刃：長さ・はば・ぎざぎざ・そり"""
    L,w,cv,te=sp.get("L",.86),sp.get("w",.034),sp.get("curve",0),sp.get("teeth",0); n=10; vs=[]; fs=[]
    for i in range(n+1):
        u=i/n; z=.09+(L-.19)*u; hw=w*(1-.30*u**1.5)*(1+(te if i%2 and 0<i<n else 0)-(te*.5 if i%2==0 and 0<i<n else 0)); t=.010-.003*u; y=cv*L*u*u
        vs+=[V(0,y-hw,z),V(t,y,z),V(0,y+hw,z),V(-t,y,z)]
    vs.append(V(0,cv*L*1.08,L))
    for i in range(n): fs+=[(i*4+k,i*4+(k+1)%4,i*4+4+(k+1)%4,i*4+4+k) for k in range(4)]
    fs+=[(n*4+k,n*4+(k+1)%4,n*4+4) for k in range(4)]; return vs,fs
TORCH_L=.54      # にぎる所から、火のつく先までの長さ
def torch():
    """松明（z＝先の向き。0＝にぎる所）：木の柄、革のにぎり、鉄の輪、油をしみこませた布の頭"""
    return [lathe("tk",[(.001,-.20),(.020,-.19),(.022,-.05),(.024,.12),(.027,.30),(.030,.40),(.001,.41)],"quiver"),lathe("tg",[(.024,-.07),(.029,-.05),(.029,.06),(.024,.08)],"leather"),
        lathe("tc",[(.030,.33),(.052,.37),(.062,.44),(.060,.51),(.040,.54),(.001,.55)],"hide2"),ring("t1",.054,.385,"iron2",t=.014),ring("t2",.064,.47,"rivet",t=.012)]
def torch_at(J):
    """（にぎる所, 先の向き）。両手を使う動きでは J["torch_at"]（背中）"""
    if "torch_at" in J: return J["torch_at"]
    return J["armL"][2]+norm(J["hfL"])*.06,norm(norm(J["shup"])*.45+V(.62,.16,.62))
def round_shield(sp):
    """丸い盾（x＝おもて、z＝上）"""
    r=sp.get("r",.20); zc=-.02
    def disc(rr,x0,m,nm,dome=.045):
        N=24; vs=[V(x0+dome,0,zc)]; fs=[]; R=[.3,.6,.85,1.0]
        for q in R: vs+=[V(x0+dome*(1-q*q),math.cos(2*math.pi*i/N)*rr*q,zc+math.sin(2*math.pi*i/N)*rr*q) for i in range(N)]
        fs+=[(0,1+i,1+(i+1)%N) for i in range(N)]
        for j in range(len(R)-1): fs+=[(1+j*N+i,1+(j+1)*N+i,1+(j+1)*N+(i+1)%N,1+j*N+(i+1)%N) for i in range(N)]
        return solid(obj(nm,vs,fs,m),.014)
    os_=[disc(r,0,"gold","s1"),disc(r*.86,.012,"blue","s2")]
    boss=lathe("bo",[(.001,.055),(.035,.048),(.050,.03),(.055,.012)],"steel")
    for v in boss.data.vertices: c=v.co.copy(); v.co=(c[2]+.045,c[1],c[0]+zc)
    os_.append(boss)
    if sp.get("bars"): os_+=[bevel_box("b%d"%k,(.016,.034,r*1.62),"gold",.006,taper=lambda p,a=a:Rx(a)@p,off=(.040,0,zc)) for k,a in enumerate((35,-35))]
    if sp.get("studs"): os_+=[bevel_box("st",(.014,.024,.024),"steel",.005,off=(.030,math.cos(a)*r*.68,zc+math.sin(a)*r*.68)) for a in [2*math.pi*i/8 for i in range(8)]]
    return os_
def head_form(kind):
    """かぶとの形：skull＝骨（角つき）、hood＝皮のずきん、great＝平たい頭の大かぶと"""
    def hb(p): return p+V(.012,0,0)
    if kind=="skull":
        os_=[lathe("he",[(.078,-.04),(.100,-.005),(.112,.05),(.117,.11),(.110,.165),(.088,.21),(.050,.235),(.001,.243)],"steel",sx=1.08,sy=.92,bend=hb),
            lathe("face",[(.108,-.02),(.1175,.04),(.1205,.085)],"dark",sx=1.09,sy=.92,a0=-62,a1=62,bend=hb),
            solid(lathe("jaw",[(.118,-.045),(.124,-.005),(.122,.022)],"steel2",sx=1.09,sy=.93,a0=-80,a1=80,bend=hb),.008),
            ring("br",.1205,.105,"steel",sx=1.09,sy=.93,a0=-85,a1=85,t=.014,bend=hb)]
        for sg in(1,-1):      # 角：横から出て、上へ そる
            pr=[(.034,0),(.030,.05),(.022,.10),(.012,.15),(.001,.19)]
            h=lathe("horn",pr,"steel2",bend=lambda p:p+V(.0,0,0)); 
            for v in h.data.vertices: c=np.array(v.co); u=c[2]/.19; q=V(c[0]+.02,sg*(.095+c[2]*.75)+c[1]*.6,.13+c[1]*sg*.2+.16*u*u); v.co=q
            os_.append(h)
        return os_
    if kind=="hood":
        def bk(p): return p+V(.010-.10*max(0,p[2]-.12)**1.0*(1.2),0,0)      # てっぺんは うしろへ たれる
        return [lathe("he",[(.092,-.075),(.112,-.03),(.121,.04),(.123,.11),(.114,.17),(.090,.215),(.055,.245),(.020,.262),(.001,.266)],"steel",sx=1.10,sy=.95,bend=bk),
            lathe("face",[(.105,-.03),(.1235,.03),(.1255,.095),(.121,.14)],"dark",sx=1.10,sy=.93,a0=-50,a1=50,bend=bk),
            solid(lathe("cowl",[(.105,-.045),(.135,-.085),(.170,-.125)],"steel2",sx=1.0,sy=1.12),.010)]
    # great
    return [lathe("he",[(.094,-.055),(.108,-.02),(.113,.06),(.115,.17),(.108,.205),(.070,.222),(.001,.226)],"steel",sx=1.10,sy=.93,bend=hb,ridge=.10),
        lathe("sl",[(.1165,.086),(.1185,.089),(.1185,.107),(.1165,.110)],"dark",sx=1.10,sy=.93,a0=-70,a1=70,bend=hb,ridge=.10),
        bevel_box("nas",(.012,.022,.21),"gold",.004,off=(.140,0,.075)),
        ring("tb",.1155,.165,"steel2",sx=1.10,sy=.93,t=.010,bend=hb,ridge=.10),ring("bb",.109,-.02,"steel2",sx=1.10,sy=.93,t=.010,bend=hb,ridge=.10),
        *[bevel_box("h",(.010,.010,.010),"dark",.002,off=hb(V(math.cos(math.radians(a))*.1165*1.10+.012*max(0,1-abs(math.sin(math.radians(a)))*2.2),math.sin(math.radians(a))*.1165*.93,z))) for a in(22,38,-22,-38) for z in(.02,.05)]]
def ik(a,b,l1,l2,pole):
    d=b-a; L=np.linalg.norm(d); m=(l1+l2)*.999
    if L>m: b=a+d/L*m; d=b-a; L=m
    u=d/L; h=(l1*l1-l2*l2+L*L)/(2*L); r=math.sqrt(max(0,l1*l1-h*h)); p=norm(pole-u*np.dot(pole,u)); return a+u*h+p*r,b
def frame(z,x):
    z=norm(z); x=norm(x-z*np.dot(x,z)); y=np.cross(z,x); return np.stack([x,y,z],1)
CAPE=(11,16)
class Sim:
    """マントの布：点と糸で、重さ・風・体との当たりを計算する"""
    def __init__(s): s.p=None
    def grid(s,C,Rc):
        W,H=CAPE; g=np.zeros((H,W,3))
        for j in range(H):
            for i in range(W):
                u=i/(W-1)*2-1; w=.175+.13*j/(H-1); g[j,i]=C+Rc@V(-.175+.055*abs(u)-.02*j/(H-1),u*w,.385-.045*u*u)+V(-.01*j,0,-j*1.0/(H-1))
        return g
    def step(s,J,wind,dt,n=1):
        C,Rc=J["C"],J["Rc"]; W,H=CAPE; g=s.grid(C,Rc)
        if s.p is None: s.p=g.copy(); s.o=g.copy()
        rest_v=1.0/(H-1); 
        for _ in range(n):
            vel=(s.p-s.o)*.965; s.o=s.p.copy(); j=np.arange(H)[:,None]; i=np.arange(W)[None,:]
            flut=np.stack([np.zeros((H,W)),np.sin(J["t"]*9+j*.7+i*.9)*1.6,np.broadcast_to(np.sin(J["t"]*13+j*.9)*1.4,(H,W))],2)*(.2+np.linalg.norm(wind)/6)
            s.p=s.p+vel+(V(0,0,-9.8)+wind*1.0+flut)*dt*dt; s.p[0]=g[0]
            for _k in range(9):
                for A,B,r in ((np.s_[:-1,:],np.s_[1:,:],rest_v),(np.s_[:-2,:],np.s_[2:,:],rest_v*2)):
                    d=s.p[B]-s.p[A]; L=np.linalg.norm(d,axis=2,keepdims=True)+1e-9; c=d/L*(L-r)*.5*(1 if r==rest_v else np.where(L<r*.8,.5,0)); s.p[A]+=c; s.p[B]-=c
                wr=2*(.175+.13*np.arange(H)/(H-1))/(W-1); d=s.p[:,1:]-s.p[:,:-1]; L=np.linalg.norm(d,axis=2,keepdims=True)+1e-9; c=d/L*(L-wr[:,None,None])*.5; s.p[:,:-1]+=c; s.p[:,1:]-=c
                s.p[0]=g[0]
                for a,b,r in J["caps"]:
                    ab=b-a; t=np.clip(((s.p-a)@ab)/(ab@ab),0,1)[...,None]; q=a+t*ab; d=s.p-q; L=np.linalg.norm(d,axis=2,keepdims=True)+1e-9; s.p=np.where(L<r,q+d/L*r,s.p)
                s.p[...,2]=np.maximum(s.p[...,2],.02)
        return s.p
def solve(po):
    """姿勢の数字 → 全部の関節。root＝体の向き（度）"""
    R0=Rz(po.get("root",0)); o=V(po.get("x",0),po.get("y",0),0); T=lambda p:o+R0@np.asarray(p,float); J={"t":po.get("t",0)}
    Rp=R0@Rz(po["pyaw"])@Ry(po["lean"])@Rx(po.get("roll",0)); pel=T(po["pel"]); Rc=Rp@Rz(po["twist"])@Ry(po.get("bend",0))@Rx(po.get("side",0)); C=pel+Rp@V(0,0,.11)
    J.update(pel=pel,Rp=Rp,C=C,Rc=Rc)
    for s,sg in(("L",1),("R",-1)):
        h=pel+Rp@V(0,sg*.095,-.03); f=T(po["f"+s]); fy=po.get("fy"+s,0); fp=po["fp"+s]; Rf=R0@Rz(fy)@Ry(fp); ank=f+Rf@V(0,0,0)
        k,ank=ik(h,ank,THIGH,SHIN,Rf@V(1,0,0)*.5+Rp@V(1,sg*.12,0)); J["leg"+s]=(h,k,ank,Rf)
        sh=C+Rc@V(0,sg*.205,.335); H=C+Rc@np.asarray(po["h"+s],float); el,H=ik(sh,H,UARM,FARM,Rc@np.asarray(po.get("el"+s,(-.6,sg*.7,-.6)),float)); J["arm"+s]=(sh,el,H)
    J["Rh"]=R0@Rz(po.get("hyaw",0))@Ry(po.get("hpitch",4)); J["neck"]=C+Rc@V(.012,0,.50)
    sd=po["sword"]; J["sdir"]=norm(Rc@np.asarray(sd,float)); J["sedge"]=norm(Rc@np.asarray(po.get("edge",(0,0,1)),float))
    J["shn"]=norm(Rc@np.asarray(po.get("shn",(.5,.85,0)),float)); J["shup"]=norm(Rc@np.asarray(po.get("shup",(0,0,1)),float))
    J["caps"]=[(pel,C+Rc@V(0,0,.36),.165),(pel+Rp@V(0,.06,0),C+Rc@V(0,.10,.33),.145),(pel+Rp@V(0,-.06,0),C+Rc@V(0,-.10,.33),.145),(J["legL"][0],J["legL"][1],.10),(J["legR"][0],J["legR"][1],.10),(J["legL"][1],J["legL"][2],.08),(J["legR"][1],J["legR"][2],.08),(J["armL"][0],J["armL"][1],.09),(J["armR"][0],J["armR"][1],.09)]
    return J
DYN={}
def dyn(name,verts,faces,m,th):
    if name not in DYN:
        o=solid(obj(name,verts,faces,m),th); sb=o.modifiers.new("sub","SUBSURF"); sb.levels=1; sb.render_levels=1; DYN[name]=o
    me=DYN[name].data
    me.vertices.foreach_set("co",np.asarray(verts,float).ravel()); me.update()
def SD_torch(): return OUTFIT.get("shield",{}).get("shape")=="torch"
def place(P,J,cape):
    for s in "LR":
        h,k,a,Rf=J["leg"+s]; fw=Rf@V(1,0,0)
        bendx=norm(k-(h+a)/2) if np.linalg.norm(k-(h+a)/2)>.03 else fw
        if "legx"+s in J: bendx=norm(J["legx"+s]+J["shinx"+s])
        P["thigh"+s].put(h,frame(k-h,J.get("legx"+s,bendx))); P["shin"+s].put(k,frame(a-k,J.get("shinx"+s,bendx))); P["knee"+s].put(k+bendx*.012,frame((a-h),bendx)); P["foot"+s].put(a,Rf)
        if "toe"+s in J: P["toe"+s].put(a+Rf@V(.14,0,-.075),J["toe"+s][1])
        S,e,H=J["arm"+s]; out=norm(e-(S+H)/2); P["uarm"+s].put(S,frame(e-S,out)); P["elbow"+s].put(e,frame(H-S,out)); P["farm"+s].put(e,frame(H-e,out)); hf=J.get("hf"+s,H-e); P["hand"+s].put(H+norm(hf)*.045,frame(hf,out))
        up=norm(J["Rc"]@V(0,0,1)*1.0-norm(e-S)*.35); P["paul"+s].put(S+J["Rc"]@V(0,0,.012),frame(up,J["Rc"]@V(1,0,0)))
    P["hip"].put(J["pel"],J["Rp"]); P["chest"].put(J["C"],J["Rc"]); P["head"].put(J["neck"],J["Rh"])
    place_bow(P,J)
    e=J["armR"]; P["sword"].put(*J["sword_at"]) if "sword_at" in J else P["sword"].put(e[2]+norm(J.get("hfR",e[2]-e[1]))*.06,frame(J["sdir"],np.cross(J["sedge"],J["sdir"])))
    S,e,H=J["armL"]
    if SD_torch(): g,d=torch_at(J); P["shield"].put(g,frame(d,J["Rc"]@V(1,0,0)))
    else: P["shield"].put(*J["shield_at"]) if "shield_at" in J else P["shield"].put((e*.35+H*.65)+J["shn"]*.075,frame(J["shup"],J["shn"]))
    use("cape"); W,Hh=CAPE; dyn("cape",cape.reshape(-1,3),[(j*W+i,j*W+i+1,(j+1)*W+i+1,(j+1)*W+i) for j in range(Hh-1) for i in range(W-1)],"red",.010)
    use("armor"); n,m=20,5; ab=[]
    for j in range(m):
        u=j/(m-1)
        for i in range(n):
            a=2*math.pi*i/n; p0=J["pel"]+J["Rp"]@V(math.cos(a)*.118,math.sin(a)*.140,.07); p1=J["C"]+J["Rc"]@V(math.cos(a)*.108,math.sin(a)*.128,.03); ab.append(p0*(1-u)+p1*u+(J["Rp"]@V(0,0,1)-J["Rc"]@V(0,0,1))*.05*math.sin(math.pi*u))
    dyn("belly",ab,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)],"steel2",.004)
    # 腰の布：足の動きに押されて開く
    n,m=30,6; vs=[]; SKL=OUTFIT.get("armor",{}).get("skirt",.37)
    tl,tr=[norm(J["leg"+s][1]-J["leg"+s][0]) for s in "LR"]; dn=V(0,0,-1)
    for j in range(m):
        t=j/(m-1)
        for i in range(n):
            a=2*math.pi*i/n; w=.5+.5*max(-1,min(1,math.sin(a)*2)); d=norm(norm(tl*w+tr*(1-w))*.75+dn*.55+J["Rp"]@V(math.cos(a)*.16,math.sin(a)*.20,0))
            p=J["pel"]+J["Rp"]@V(math.cos(a)*.148,math.sin(a)*.168,.0)+d*(SKL+.03*math.sin(a*6+J["t"]*8))*t
            for s in "LR":
                A,B=J["leg"+s][0],J["leg"+s][1]; ab=B-A; u=np.clip((p-A)@ab/(ab@ab),0,1); q=A+ab*u; dd=p-q; L=np.linalg.norm(dd)
                if L<.118: p=q+dd/(L+1e-9)*.118
            vs.append(p)
    dyn("skirt",vs,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)],"red",.009)
    # 羽かざり
    if not OUTFIT.get("helmet",{}).get("plume",1): return
    use("helmet"); Rh=J["Rh"]; b=J["neck"]+Rh@V(-.02,0,.305); lag=J.get("lag",V(-.5,0,0)); pts=[]; d=norm(Rh@V(-.25,0,1)); p=b.copy(); N=9
    for k in range(N): pts.append(p.copy()); d=norm(d+(lag*.55+V(0,0,-.17))*(.5+.10*k)+V(0,.05*math.sin(J["t"]*14+k),.05*math.sin(J["t"]*17+k*.8))); p=p+d*.041
    vs=[];M=10
    for k in range(N):
        t=k/(N-1); tn=norm(pts[min(k+1,N-1)]-pts[max(k-1,0)]); F=frame(tn,Rh@V(0,1,0)); w=.038*math.sin(math.pi*min(1,.18+t*.86))**.7+.002; h=w*1.9
        for i in range(M): a=2*math.pi*i/M; q=.86+.14*math.cos(a*5+k); vs.append(pts[k]+F@V(math.cos(a)*w*q,math.sin(a)*h*q,0))
    dyn("plume",vs,[(k*M+i,k*M+(i+1)%M,(k+1)*M+(i+1)%M,(k+1)*M+i) for k in range(N-1) for i in range(M)]+[tuple(range((N-1)*M,N*M))],"plume",.001)
# ---------- 弓（手に持つ道具。slot は tool）：J["bow"] がある時だけ出る
#   J["bow"]＝{grip 握りの場所, fw ねらう向き, up 弓の上の向き, nock 弦をつまむ手の場所（引いていない時は None）, shake 放した後の弦のふるえ, arrow 矢が弓にあるか}
def tube(pts,rs,n=8,flat=1.0,side=None):
    """点をつないだ管。flat＝厚み（side の向きは そのまま、もう片方を うすく）"""
    vs=[];N=len(pts)
    for k in range(N):
        tn=norm(pts[min(k+1,N-1)]-pts[max(k-1,0)]); F=frame(tn,side if side is not None else V(.3,1,.2))
        for i in range(n): a=2*math.pi*i/n; vs.append(pts[k]+F@V(math.cos(a)*rs[k],math.sin(a)*rs[k]*flat,0))
    return vs,[(k*n+i,k*n+(i+1)%n,(k+1)*n+(i+1)%n,(k+1)*n+i) for k in range(N-1) for i in range(n)]+[tuple(range(n))[::-1],tuple(range((N-1)*n,N*n))]
def dynm(name,vf,m):
    """毎コマ形の変わる部品（厚みは付けない）"""
    if name not in DYN: DYN[name]=obj(name,vf[0],vf[1],m)
    me=DYN[name].data; me.vertices.foreach_set("co",np.asarray(vf[0],float).ravel()); me.update()
def place_bow(P,J):
    use("tool"); b=J.get("bow"); far=V(0,0,-60)
    if b is None:
        if "bw1" not in DYN: return
        b=dict(grip=far,fw=V(1,0,0),up=V(0,0,1),nock=None,shake=0,arrow=None,quiver=(far,np.eye(3)))
    g,f,u=b["grip"],norm(b["fw"]),b["up"]; u=norm(u-f*(u@f)); sd=np.cross(u,f); H=.66
    dist=max(0,(g-b["nock"])@f) if b["nock"] is not None else 0; pull=min(1,max(0,(dist-.17)/.55))
    def limb(q):        # q＝−1（下の先）〜1（上の先）。引くほど先が うしろへ、内へ
        a=abs(q); return g+f*(.035-.215*a**1.7-.16*pull*a**2+.10*max(0,a-.78)**1.0*1.6)+u*(q*H*(1-.11*pull*a))
    qs=np.linspace(-1,1,25); body=[limb(q) for q in qs]
    dynm("bw1",tube(body,[.014+.020*(1-abs(q))**.7 for q in qs],8,.72,sd),"yew")
    for k,sg in enumerate((-1,1)):
        t=[limb(sg*q) for q in(.93,.97,1.0,1.03)]; dynm("bwt%d"%k,tube(t,[.014,.016,.014,.006],8,1,sd),"horn")
        w=[limb(sg*q) for q in(.16,.19,.22)]; dynm("bww%d"%k,tube(w,[.030,.032,.030],10,.8,sd),"horn")
    dynm("bwg",tube([limb(q) for q in np.linspace(-.14,.14,7)],[.030,.033,.034,.035,.034,.033,.030],10,.9,sd),"leather")
    A,B=limb(-.985),limb(.985); mid=b["nock"] if b["nock"] is not None else (A+B)/2+f*.035*b.get("shake",0)
    st=[A+(mid-A)*t for t in(0,.5,.97)]+[mid]+[mid+(B-mid)*t for t in(.03,.5,1)]
    dynm("bws",tube(st,[.0088]*7,6,1,sd),"cord")
    if b.get("arrow") is not None: tail,ad=b["arrow"]; ad=norm(ad)
    else: tail,ad=far,V(1,0,0)
    L=.86; dynm("ars",tube([tail,tail+ad*L*.5,tail+ad*L],[.0095]*3,8),"shaft")
    dynm("arh",tube([tail+ad*(L-.01),tail+ad*(L+.02),tail+ad*(L+.05),tail+ad*(L+.13)],[.012,.030,.024,.001],4,.45,u),"blade")
    for k in range(3):
        a=2*math.pi*k/3+.5; F=frame(ad,u); r=F@V(math.cos(a),math.sin(a),0); n=F@V(-math.sin(a),math.cos(a),0)*.0035; q=[(.03,.006),(.03,.040),(.06,.046),(.19,.014),(.19,.006)]
        vs=[tail+ad*x+r*y+n*s for s in(-1,1) for x,y in q]; dynm("arf%d"%k,(vs,[(0,1,2,3,4),(9,8,7,6,5)]+[(i,(i+1)%5,5+(i+1)%5,5+i) for i in range(5)]),"fletch")
    # 矢づつ（右の腰）
    qp,qR=b["quiver"]; w=lambda p:qp+qR@V(*p)
    dynm("qv",tube([w((0,0,-.40)),w((0,0,-.38)),w((0,0,0)),w((0,0,.02)),w((0,0,.03))],[.030,.050,.062,.068,.056],12),"quiver"); dynm("qvr",tube([w((0,0,-.05)),w((0,0,-.02)),w((0,0,.01))],[.064,.070,.066],12),"gold")
    for k,(x,y,z) in enumerate(((.022,.0,.15),(-.02,.022,.17),(-.014,-.026,.13))):
        dynm("qs%d"%k,tube([w((x,y,0)),w((x*1.5,y*1.5,z+.04))],[.008,.008],6),"shaft"); dynm("qf%d"%k,tube([w((x*1.3,y*1.3,z-.10)),w((x*1.4,y*1.4,z-.06)),w((x*1.5,y*1.5,z+.03))],[.006,.030,.026],4,.25),"fletch")
CAMYAW,CAMPITCH=24,7
def scene(w,h,ortho,spp=40,cz=None,add=0):
    """add＝カメラと光を、体のまわりに回す角度（180 で、体の左側から見た絵＝左向き用）"""
    sc=bpy.context.scene; r=sc.render; r.engine="CYCLES"; sc.cycles.device="CPU"; sc.cycles.samples=spp; sc.cycles.use_denoising=False; sc.cycles.max_bounces=4
    r.resolution_x=w; r.resolution_y=h; r.film_transparent=True; r.image_settings.file_format="PNG"; r.image_settings.color_mode="RGBA"; sc.view_settings.view_transform="Standard"; r.use_persistent_data=True; sc.cycles.pixel_filter_type="BLACKMAN_HARRIS"
    cam=bpy.data.cameras.new("c"); cam.type="ORTHO"; cam.ortho_scale=ortho; co=bpy.data.objects.new("c",cam); sc.collection.objects.link(co); sc.camera=co
    a,b=math.radians(CAMYAW+add),math.radians(CAMPITCH); d=V(math.sin(a)*math.cos(b),-math.cos(a)*math.cos(b),math.sin(b)); right=V(math.cos(a),math.sin(a),0); up=np.cross(right,-d); tgt=V(0,0,.0)+up*(cz if cz is not None else ortho*h/w/2-.25)
    R=np.stack([right,up,d],1); p=tgt+d*12; co.matrix_world=Matrix(((*R[0],p[0]),(*R[1],p[1]),(*R[2],p[2]),(0,0,0,1)))
    def sun(dirv,e,c,ang=12):
        l=bpy.data.lights.new("s","SUN"); l.energy=e; l.color=c; l.angle=math.radians(ang); o=bpy.data.objects.new("s",l); sc.collection.objects.link(o); z=norm(Rz(add)@V(*dirv)); R=frame(z,V(1,0.01,0)); o.matrix_world=Matrix(((*R[0],0),(*R[1],0),(*R[2],0),(0,0,0,1)))
    sun((-.35,-.75,1.0),3.6,(1,.97,.92)); sun((1.0,.55,.45),3.2,(1,.66,.36)); sun((-1,.5,.35),1.0,(.5,.62,1))
    wd=bpy.data.worlds.new("w"); sc.world=wd; wd.use_nodes=True; nt=wd.node_tree; bg=nt.nodes["Background"]; tc=nt.nodes.new("ShaderNodeTexCoord"); sp=nt.nodes.new("ShaderNodeSeparateXYZ"); rp=nt.nodes.new("ShaderNodeValToRGB")
    nt.links.new(tc.outputs["Generated"],sp.inputs[0]); mr=nt.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value=-1; nt.links.new(sp.outputs[2],mr.inputs[0]); nt.links.new(mr.outputs[0],rp.inputs[0]); nt.links.new(rp.outputs[0],bg.inputs[0])
    e=rp.color_ramp.elements; e[0].color=(.02,.018,.02,1); e[0].position=.30; e[1].color=(.55,.62,.80,1); e[1].position=.95; q=e.new(.50); q.color=(.34,.24,.22,1); q=e.new(.62); q.color=(.20,.22,.32,1); bg.inputs[1].default_value=1.0
def project(p,add=0):
    a,b=math.radians(CAMYAW+add),math.radians(CAMPITCH); d=V(math.sin(a)*math.cos(b),-math.cos(a)*math.cos(b),math.sin(b)); right=V(math.cos(a),math.sin(a),0); up=np.cross(right,-d); return p@right,p@up
