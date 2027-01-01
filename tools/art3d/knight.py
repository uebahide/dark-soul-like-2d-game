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
def obj(name,verts,faces,m,smooth=True,coll=None):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.materials.append(MAT[m]); me.update()
    if smooth:
        for p in me.polygons: p.use_smooth=True
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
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
    P={}
    for s in "LR":
        # 太もも（z: 0＝股 → THIGH＝ひざ）
        P["thigh"+s]=Part(lathe("th",[(.06,-.03),(.088,.02),(.092,.12),(.080,.26),(.064,.38),(.058,.43)],"steel2"),
            solid(lathe("cuisse",[(.099,.06),(.101,.14),(.090,.26),(.076,.35)],"steel",a0=-115,a1=115),.008), ring("cr",.078,.345,"gold",a0=-115,a1=115,t=.008))
        P["knee"+s]=Part(lathe("kn",[(.001,-.085),(.045,-.07),(.070,-.03),(.074,.005),(.066,.04),(.040,.07),(.001,.08)],"steel",sx=1.08),
            lathe("fan",[(.001,-.012),(.085,-.008),(.085,.008),(.001,.012)],"gold",sx=.5,sy=1.0))
        P["shin"+s]=Part(lathe("sh",[(.056,-.01),(.062,.05),(.070,.12),(.064,.21),(.048,.33),(.044,.40),(.052,.43)],"steel",ridge=.12,bend=lambda p:p+V(-.018*math.sin(min(1,max(0,p[2]/.3))*math.pi),0,0)),
            ring("gr",.064,.045,"gold",t=.008,ridge=.12))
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
        P["uarm"+s]=Part(lathe("ua",[(.040,-.02),(.056,.04),(.058,.14),(.048,.24),(.044,.29)],"steel2"),solid(lathe("rer",[(.063,.10),(.065,.16),(.055,.235)],"steel",a0=-140,a1=140),.007))
        P["elbow"+s]=Part(lathe("el",[(.001,-.062),(.040,-.045),(.056,0),(.040,.045),(.001,.062)],"steel"),lathe("ef",[(.001,-.009),(.066,-.006),(.066,.006),(.001,.009)],"gold",sx=.62))
        P["farm"+s]=Part(lathe("fa",[(.044,-.01),(.056,.05),(.054,.12),(.042,.21),(.040,.235),(.060,.20)][:5],"steel"),lathe("cuff",[(.040,.17),(.066,.165),(.060,.20),(.043,.255)],"steel2"),ring("cf",.063,.168,"gold",t=.007))
        P["hand"+s]=Part(lathe("ha",[(.001,-.045),(.032,-.035),(.043,0),(.040,.035),(.022,.055),(.001,.06)],"steel2",sx=1.0,sy=.85))
        # 肩当て（3枚重ね）
        sg=1 if s=="L" else -1; os_=[]
        for k,(r,dz,tilt) in enumerate([(.110,.035,0),(.102,-.018,10),(.092,-.062,18)]):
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
        *[solid(lathe("fa%d"%k,[(.150+k*.013,.055-k*.036),(.172+k*.013,.010-k*.036)],"steel",sx=.86),.006) for k in range(3)],
        ring("belt",.150,.075,"leather",sx=.86,t=.020),bevel_box("buck",(.02,.07,.055),"gold",.006,off=(.142,0,.075)))
    # 胸（原点＝背骨のつけ根、z＝上）
    def cb(p): return p+V(.018*math.sin(max(0,min(1,(p[2])/.36))*math.pi),0,0)
    P["chest"]=Part(lathe("cu",[(.118,-.03),(.126,.03),(.150,.10),(.178,.19),(.190,.27),(.180,.34),(.140,.395),(.085,.425),(.060,.44)],"steel",sx=.78,sy=1.02,bend=cb,ridge=.13),
        ring("cw",.121,.0,"gold",sx=.80,sy=1.03,t=.012,bend=cb,ridge=.13),ring("gor",.098,.415,"gold",sx=.86,sy=1.0,t=.010),
        lathe("gorg",[(.105,.405),(.082,.45),(.070,.49),(.074,.505)],"steel2",sx=.92),
        *[solid(lathe("pl%d"%k,[(.134+k*.012,.055+k*.035),(.150+k*.012,.088+k*.035)],"steel2",sx=.80,sy=1.03,bend=cb,ridge=.13,a0=-70,a1=70),.005) for k in range(2)])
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
    # 剣（z＝刃の向き、原点＝にぎり）
    L=.86; w=.034; bl=[V(0,-w,.09),V(.010,0,.09),V(0,w,.09),V(-.010,0,.09),V(0,-w*.72,L-.10),V(.007,0,L-.10),V(0,w*.72,L-.10),V(-.007,0,L-.10),V(0,0,L)]
    bf=[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)]+[(4+i,4+(i+1)%4,8) for i in range(4)]
    P["sword"]=Part(obj("bl",bl,bf,"blade",False),bevel_box("gd",(.026,.23,.028),"gold",.008,off=(0,0,.085)),lathe("gp",[(.016,-.085),(.019,0),(.016,.075)],"leather"),lathe("pm",[(.001,-.125),(.026,-.112),(.028,-.098),(.001,-.08)],"gold"))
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
    P['head'].k=1.14; P['paulL'].k=P['paulR'].k=1.13; P['shield'].k=.94; P['elbowL'].k=P['elbowR'].k=P['kneeL'].k=P['kneeR'].k=1.08; P['sword'].k=1.12; P['handL'].k=P['handR'].k=1.15; P['footL'].k=P['footR'].k=1.06
    return P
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
    e=J["armR"]; P["sword"].put(e[2]+norm(J.get("hfR",e[2]-e[1]))*.06,frame(J["sdir"],np.cross(J["sedge"],J["sdir"])))
    S,e,H=J["armL"]; P["shield"].put((e*.35+H*.65)+J["shn"]*.075,frame(J["shup"],J["shn"]))
    W,Hh=CAPE; dyn("cape",cape.reshape(-1,3),[(j*W+i,j*W+i+1,(j+1)*W+i+1,(j+1)*W+i) for j in range(Hh-1) for i in range(W-1)],"red",.010)
    n,m=20,5; ab=[]
    for j in range(m):
        u=j/(m-1)
        for i in range(n):
            a=2*math.pi*i/n; p0=J["pel"]+J["Rp"]@V(math.cos(a)*.118,math.sin(a)*.140,.07); p1=J["C"]+J["Rc"]@V(math.cos(a)*.108,math.sin(a)*.128,.03); ab.append(p0*(1-u)+p1*u+(J["Rp"]@V(0,0,1)-J["Rc"]@V(0,0,1))*.05*math.sin(math.pi*u))
    dyn("belly",ab,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)],"steel2",.004)
    # 腰の布：足の動きに押されて開く
    n,m=30,6; vs=[]
    tl,tr=[norm(J["leg"+s][1]-J["leg"+s][0]) for s in "LR"]; dn=V(0,0,-1)
    for j in range(m):
        t=j/(m-1)
        for i in range(n):
            a=2*math.pi*i/n; w=.5+.5*max(-1,min(1,math.sin(a)*2)); d=norm(norm(tl*w+tr*(1-w))*.75+dn*.55+J["Rp"]@V(math.cos(a)*.16,math.sin(a)*.20,0))
            p=J["pel"]+J["Rp"]@V(math.cos(a)*.148,math.sin(a)*.168,.0)+d*(.37+.03*math.sin(a*6+J["t"]*8))*t
            for s in "LR":
                A,B=J["leg"+s][0],J["leg"+s][1]; ab=B-A; u=np.clip((p-A)@ab/(ab@ab),0,1); q=A+ab*u; dd=p-q; L=np.linalg.norm(dd)
                if L<.118: p=q+dd/(L+1e-9)*.118
            vs.append(p)
    dyn("skirt",vs,[(j*n+i,j*n+(i+1)%n,(j+1)*n+(i+1)%n,(j+1)*n+i) for j in range(m-1) for i in range(n)],"red",.009)
    # 羽かざり
    Rh=J["Rh"]; b=J["neck"]+Rh@V(-.02,0,.305); lag=J.get("lag",V(-.5,0,0)); pts=[]; d=norm(Rh@V(-.25,0,1)); p=b.copy(); N=9
    for k in range(N): pts.append(p.copy()); d=norm(d+(lag*.55+V(0,0,-.17))*(.5+.10*k)+V(0,.05*math.sin(J["t"]*14+k),.05*math.sin(J["t"]*17+k*.8))); p=p+d*.041
    vs=[];M=10
    for k in range(N):
        t=k/(N-1); tn=norm(pts[min(k+1,N-1)]-pts[max(k-1,0)]); F=frame(tn,Rh@V(0,1,0)); w=.038*math.sin(math.pi*min(1,.18+t*.86))**.7+.002; h=w*1.9
        for i in range(M): a=2*math.pi*i/M; q=.86+.14*math.cos(a*5+k); vs.append(pts[k]+F@V(math.cos(a)*w*q,math.sin(a)*h*q,0))
    dyn("plume",vs,[(k*M+i,k*M+(i+1)%M,(k+1)*M+(i+1)%M,(k+1)*M+i) for k in range(N-1) for i in range(M)]+[tuple(range((N-1)*M,N*M))],"plume",.001)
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
