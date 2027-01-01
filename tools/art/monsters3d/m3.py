"""立体から敵の絵を作る道具（主人公と同じ作り方）。Blender（Python の bpy）で形を作り、動かして、写して、ドットの絵にする。
用意：B3D（ふつうは /root/b3d）に hero-3d/src の knight.py・moves.py・mocap.py と mo/（動きの記録）を置き、venv に bpy pillow numpy scikit-image を入れる。
使い方：/root/b3d/v/bin/python tools/art/monsters3d/skeleton.py  （全部写して assets/sprites と sprite_meta.json に書く）
        … skeleton.py look walk attack   （その動きだけ写して /tmp/m3/look.png にならべる）
決まり：2倍の絵で 1m＝44.9ドット。カメラは真横から24度、7度上。コマの大きさ・足もとの位置・動きの名前・秒数は、前の絵と同じ（場面を作り直さなくてよい）。"""
import sys,os,math,json,subprocess
B3D=os.environ.get('B3D','/root/b3d');HERE=os.path.dirname(os.path.abspath(__file__));ROOT=os.path.normpath(os.path.join(HERE,'..','..','..'))
sys.path[:0]=[B3D]
import numpy as np,bpy
import knight as K
from mathutils import Matrix
V=K.V;norm=K.norm;frame=K.frame;PX=44.9
Rx,Ry,Rz=K.Rx,K.Ry,K.Rz
ss=lambda u:(lambda u:u*u*(3-2*u))(min(1,max(0,u)))
def D(a,o=0,s=-1):
    """角度 → 向き。a：0＝真下、＋＝前。o：外へひらく角度（s＝-1 右・手前、+1 左・奥）"""
    a,o=math.radians(a),math.radians(o);return V(math.sin(a)*math.cos(o),s*math.sin(o),-math.cos(a)*math.cos(o))
# ---------- 材質 ----------
def mat(name,col,col2=None,rough=.7,bump=.4,scale=20,metal=0,ao=.1,aod=.9,emit=0,attr=None,lo=.35,hi=.65,stretch=None):
    """col＝明るい所、col2＝しみ・くぼみの色。ao＝くぼみの広さ（m）、aod＝くぼみの暗さ。attr＝皮をかぶせた体の模様の位置（rest）"""
    m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;N=nt.nodes;L=nt.links.new;b=N["Principled BSDF"];K.MAT[name]=m
    b.inputs["Metallic"].default_value=metal;b.inputs["Roughness"].default_value=rough
    if emit: b.inputs["Emission Color"].default_value=(*col,1);b.inputs["Emission Strength"].default_value=emit;b.inputs["Base Color"].default_value=(*col,1);return m
    col2=col2 or tuple(c*.4 for c in col)
    if attr: tc=N.new("ShaderNodeAttribute");tc.attribute_name=attr;out=tc.outputs["Vector"]
    else: tc=N.new("ShaderNodeTexCoord");out=tc.outputs["Object"]
    if stretch: mp=N.new("ShaderNodeMapping");mp.inputs["Scale"].default_value=stretch;L(out,mp.inputs["Vector"]);out=mp.outputs["Vector"]
    n=N.new("ShaderNodeTexNoise");n.inputs["Scale"].default_value=scale;n.inputs["Detail"].default_value=7;n.inputs["Roughness"].default_value=.62;L(out,n.inputs["Vector"])
    r=N.new("ShaderNodeValToRGB");e=r.color_ramp.elements;e[0].position=lo;e[1].position=hi;e[0].color=(*col2,1);e[1].color=(*col,1);L(n.outputs["Fac"],r.inputs["Fac"]);c=r.outputs["Color"]
    if ao:
        a=N.new("ShaderNodeAmbientOcclusion");a.inputs["Distance"].default_value=ao;a.samples=6;q=N.new("ShaderNodeValToRGB");q.color_ramp.elements[0].position=.25;q.color_ramp.elements[1].position=.95
        k=1-aod;q.color_ramp.elements[0].color=(k,k*.85,k*.8,1);L(a.outputs["AO"],q.inputs["Fac"]);x=N.new("ShaderNodeMixRGB");x.blend_type="MULTIPLY";x.inputs[0].default_value=1;L(c,x.inputs[1]);L(q.outputs["Color"],x.inputs[2]);c=x.outputs["Color"]
    L(c,b.inputs["Base Color"])
    if bump: p=N.new("ShaderNodeBump");p.inputs["Strength"].default_value=bump;p.inputs["Distance"].default_value=.02;L(n.outputs["Fac"],p.inputs["Height"]);L(p.outputs["Normal"],b.inputs["Normal"])
    return m
# ---------- 形（距離の式で作って、表面を取り出す） ----------
class Sdf:
    """丸い管・だ円をなめらかにくっつけて、けずって、1つの形にする"""
    def __init__(s,k=.01): s.ops=[];s.k=k
    def cap(s,a,b,ra,rb=None,k=None,sub=0,sq=None): s.ops.append(('c',V(*a),V(*b),ra,ra if rb is None else rb,s.k if k is None else k,sub,sq));return s
    def ball(s,c,r,k=None,sub=0,R=None): r=V(*r) if hasattr(r,'__len__') else V(r,r,r);s.ops.append(('e',V(*c),r,R,None,s.k if k is None else k,sub,None));return s
    def mirror(s,f): f(1);f(-1);return s
    def mesh(s,name,m,res=.006,pad=.02):
        from skimage.measure import marching_cubes
        P=[]
        for o in s.ops:
            if o[6]: continue
            if o[0]=='c': r=max(o[3],o[4]);P+=[o[1]-r,o[1]+r,o[2]-r,o[2]+r]
            else: r=o[2] if o[3] is None else V(*[max(o[2])]*3);P+=[o[1]-r,o[1]+r]
        lo,hi=np.min(P,0)-pad,np.max(P,0)+pad;n=np.ceil((hi-lo)/res).astype(int)+1;ax=[lo[i]+np.arange(n[i])*res for i in range(3)];F=np.full(n,.2)
        for t,a,b,c,d,k,sub,sq in s.ops:
            if t=='c': r=max(c,d);l,h=np.minimum(a,b)-r,np.maximum(a,b)+r
            else: r=b if c is None else V(*[max(b)]*3);l,h=a-r,a+r
            mg=max(.03,k*2);z=tuple(slice(max(0,int((l[i]-mg-lo[i])/res)),min(n[i],int((h[i]+mg-lo[i])/res)+2)) for i in range(3))
            G=np.stack(np.meshgrid(*[ax[i][z[i]] for i in range(3)],indexing='ij'),-1)
            if not G.size: continue
            if t=='c':
                ab=b-a;u=np.clip(((G-a)@ab)/(ab@ab+1e-12),0,1);q=G-(a+u[...,None]*ab)
                if sq is not None: q=q/np.array(sq)
                d_=np.linalg.norm(q,axis=-1)-(c+(d-c)*u)
            else:
                q=G-a
                if c is not None: q=q@c
                w=q/b;g=np.linalg.norm(w,axis=-1);d_=(g-1)*g/(np.linalg.norm(w/b,axis=-1)+1e-9);d_=np.where(g<.3,-min(b)*.7,d_)
            f=F[z]
            if sub: h_=np.clip(.5-.5*(f+d_)/k,0,1) if k else (f<-d_)*1.;F[z]=f*(1-h_)+(-d_)*h_+k*h_*(1-h_)
            else: h_=np.clip(.5+.5*(f-d_)/k,0,1) if k else (d_<f)*1.;F[z]=f*(1-h_)+d_*h_-k*h_*(1-h_)
        vs,fs,_,_=marching_cubes(F,0,spacing=(res,)*3);return K.obj(name,vs+lo,fs[:,::-1].tolist(),m)
def tube(pts,rs,m,n=8,name='tb',sq=1.,up=(0,0,1),cap=True):
    """曲がった管。rs＝太さ（点ごと）"""
    pts=[V(*p) for p in pts];rs=[rs]*len(pts) if not hasattr(rs,'__len__') else rs;vs=[];N=len(pts)
    for i,(p,r) in enumerate(zip(pts,rs)):
        t=norm(pts[min(i+1,N-1)]-pts[max(i-1,0)]);F=frame(t,V(*up)+V(.013,.007,.003))
        vs+=[p+F@V(math.cos(2*math.pi*j/n)*r,math.sin(2*math.pi*j/n)*r*sq,0) for j in range(n)]
    fs=[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(N-1) for j in range(n)]
    if cap: fs+=[tuple(range(n))[::-1],tuple(range((N-1)*n,N*n))]
    return K.obj(name,vs,fs,m)
def curve(pts,n=6):
    """点をなめらかにつなぐ"""
    P=[V(*pts[0])]+[V(*p) for p in pts]+[V(*pts[-1])];o=[]
    for i in range(1,len(P)-2):
        a,b,c,d=P[i-1:i+3]
        for t in np.linspace(0,1,n,endpoint=False): o.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return o+[P[-2]]
def torus(R,r,sq):
    vs=[];n,m=14,6
    for i in range(n):
        a=2*math.pi*i/n
        for j in range(m): b=2*math.pi*j/m;vs.append(V((R+r*math.cos(b))*math.cos(a)*sq,r*math.sin(b),(R+r*math.cos(b))*math.sin(a)))
    return vs,[(i*m+j,((i+1)%n)*m+j,((i+1)%n)*m+(j+1)%m,i*m+(j+1)%m) for i in range(n) for j in range(m)]
def cone(a,b,r,m,n=8): return tube([a,V(*a)*.5+V(*b)*.5,b],[r,r*.62,.001],m,n)
class Part(K.Part): pass
HIDE=(V(0,0,-50),np.eye(3))
class Kit:
    """部品の集まり。T（名前→場所と向き）をもらって置く。書いていない部品は見えない所へ"""
    def __init__(s): s.P={}
    def add(s,n,*os,k=1.): p=Part(*os);p.k=k;s.P[n]=p
    def put(s,T,only=None):
        for n,p in s.P.items(): a,R=T.get(n,HIDE);p.put(a,R)
DYN={}
def dyn(name,verts,faces,m,th=0,sub=0,smooth=True):
    """コマごとに形の変わる面（布・管）。名前ごとに、頂点の数は変えない"""
    if name not in DYN:
        o=K.obj(name,verts,faces,m,smooth)
        if th: K.solid(o,th)
        if sub: q=o.modifiers.new("sub","SUBSURF");q.levels=q.render_levels=sub
        DYN[name]=o
    me=DYN[name].data;me.vertices.foreach_set("co",np.asarray(verts,'f').ravel());me.update();return DYN[name]
def strip(name,top,side,dirs,w,L,m,seed=0,th=.006,n=7,tear=.35):
    """たれた布きれ。top＝付け根、side＝横の向き、dirs＝上から下までの たれる向き（関数 u→向き）、先はやぶれている"""
    r=np.random.RandomState(seed);M=5;c=V(*top);vs=[];cut=1-r.rand(M)*tear;cut[r.randint(M)]=1
    line=[c.copy()]
    for i in range(n-1): c=c+norm(dirs(i/(n-1)))*L/(n-1);line.append(c.copy())
    for i in range(n):
        u=i/(n-1)
        for j in range(M):
            q=u*cut[j]*(n-1);k=min(int(q),n-2);p=line[k]*(1-q+k)+line[k+1]*(q-k);s=(j/(M-1)*2-1)*w*(1-.35*u);vs.append(p+V(*side)*s+V(.012,0,0)*math.sin(j*2.2+seed+u*4)*u)
    return dyn(name,vs,[(i*M+j,i*M+j+1,(i+1)*M+j+1,(i+1)*M+j) for i in range(n-1) for j in range(M-1)],m,th)
# ---------- 皮をかぶせた体：止まった形を1回作って、骨に合わせて曲げる ----------
class Skin:
    """sdf＝止まった姿勢での体の形。bones＝{名前:(a,b,x向き,ききめの太さ)}。deform に動いたあとの骨をわたす"""
    def __init__(s,name,o,bones,soft=.05,extra=None):
        me=o.data;n=len(me.vertices);s.o=o;v=np.zeros(n*3,'f');me.vertices.foreach_get("co",v);s.v=v=v.reshape(-1,3).astype(float)
        at=me.attributes.new("rest","FLOAT_VECTOR","POINT");at.data.foreach_set("vector",v.astype('f').ravel());s.names=list(bones);s.rest={};W=[]
        root=v if extra is None else extra        # 毛などは、根もとの場所で ききめを決める
        for k in s.names:
            a,b,x,r=bones[k];a,b=V(*a),V(*b);ab=b-a;u=np.clip(((root-a)@ab)/(ab@ab),0,1);d=np.linalg.norm(root-(a+u[:,None]*ab),axis=1)-r;W.append(d);s.rest[k]=(a,frame(ab,V(*x)),np.linalg.norm(ab))
        W=np.array(W).T;d0=W.min(1,keepdims=True);W=np.exp(-((W-d0)/soft)**2*1.0-(W-d0)/soft*.8);W[W<.02]=0;s.W=W/W.sum(1,keepdims=True)
    def deform(s,bones,fat=None):
        out=np.zeros_like(s.v)
        for i,k in enumerate(s.names):
            w=s.W[:,i];z=np.nonzero(w)[0]
            if not len(z): continue
            a0,F0,L0=s.rest[k];a,b,x=bones[k][:3];a,b=V(*a),V(*b);F=frame(b-a,V(*x));l=np.linalg.norm(b-a)/L0;q=(s.v[z]-a0)@F0;q[:,2]*=l
            if l>1: q[:,:2]*=max(.6,l**-.35)
            out[z]+=w[z,None]*(q@F.T+a)
        me=s.o.data;me.vertices.foreach_set("co",out.astype('f').ravel());me.update();return out
def tufts(o,m,count,L,flow,w=.012,seed=1,lift=.35,where=None,name='fur',jit=.35,tries=4):
    """体の表面に毛のふさをはやす。flow(p,n)→毛の流れる向き、L(p)→長さ。返すのは (毛の絵, 根もとの場所)"""
    me=o.data;r=np.random.RandomState(seed);n=len(me.vertices);v=np.zeros(n*3,'f');me.vertices.foreach_get("co",v);v=v.reshape(-1,3);nn=np.zeros(n*3,'f');me.vertex_normals.foreach_get("vector",nn);nn=nn.reshape(-1,3);fl=np.zeros(len(me.polygons)*3,'f');me.polygons.foreach_get("center",fl);pn=np.zeros(len(me.polygons)*3,'f');me.polygons.foreach_get("normal",pn);ar=np.zeros(len(me.polygons),'f');me.polygons.foreach_get("area",ar);nn=nn*(1 if ((fl.reshape(-1,3)*pn.reshape(-1,3)).sum(1)*ar).sum()>0 else -1)      # 面の向きが内がわなら、ひっくり返す
    vs=[];fs=[];rt=[]
    for i in r.permutation(n)[:count*tries]:
        p,q=v[i].astype(float),nn[i].astype(float)
        if where and not where(p,q): continue
        l=L(p)*(.65+.7*r.rand())
        if l<=.002: continue
        f=V(*flow(p,q))+r.randn(3)*jit*.5;f=norm(f-q*(f@q));d=norm(f+q*lift);sd=norm(np.cross(q,f))*w*(.7+.6*r.rand());k=len(vs);e=p+d*l-V(0,0,1)*l*.12
        vs+=[p-sd-q*.004,p+sd-q*.004,p+q*w*.8,p+d*l*.55+sd*.6,p+d*l*.55-sd*.6,e];fs+=[(k,k+1,k+3,k+4),(k+4,k+3,k+5),(k+1,k+2,k+3),(k+2,k,k+4),(k+2,k+4,k+3)];rt+=[p]*6
        if len(vs)>=count*6: break
    return K.obj(name,vs,fs,m),np.array(rt)
# ---------- 人の形：角度の数字 → 関節 ----------
HUM=dict(th=.43,sh=.42,ua=.29,fa=.27,to=.50,sw=.185,hw=.095,an=.085)
def hum(q,h=HUM):
    """lean＝体のかたむき、tw＝胸のひねり（＋＝右肩が前）、aF/eF＝右（手前）の腕、aB/eB＝左の腕、lF/kF・lB/kB＝足（向きはどれも 0＝真下・＋＝前）、
    oF/oB＝腕をひらく角度、skr＝頭のかたむき（＋＝下を向く）、hy＝頭のひねり、wep＝武器の向き、ext＝腕がのびる長さ(m)、lift・bury・x(m)"""
    g=lambda k,d=0:q.get(k,d);J={};le=g('lean');Rp=Rz(g('py'))@Ry(le*g('pk',.45));mn=0;L={}
    for s,n,sg in(('R','F',-1),('L','B',1)):
        hp=Rp@V(0,sg*h['hw'],-.03);kn=hp+Rz(g('py'))@D(g('l'+n),g('lo'+n,4),sg)*h['th'];an=kn+Rz(g('py'))@D(g('l'+n)+g('k'+n),g('lo'+n,4)*.5,sg)*h['sh'];L[s]=(hp,kn,an);mn=min(mn,an[2])
    z=-mn+h['an'];pel=V(g('x'),g('y'),z+g('lift')-g('bury'));J['pel']=pel;J['Rp']=Rp
    for s,n,sg in(('R','F',-1),('L','B',1)):
        hp,kn,an=[p+pel for p in L[s]];a=an[2]-h['an']-g('lift')+g('bury');sh=g('l'+n)+g('k'+n);f=g('f'+n,None);p=f if f is not None else min(62,max(0,a*230)) if sh<8 else -min(22,max(0,(sh-8)*.7));Rf=Rz(g('py'))@Ry(p)
        if f is None and p>0: an=an+V(0,0,0)
        J['leg'+s]=(hp,kn,an,Rf);x=norm(np.cross(V(0,1,0),an-hp));x=x if x[0]>0 else -x;J['legx'+s]=J['shinx'+s]=Rz(g('py'))@x
    Rc=Rz(g('py'))@Ry(le*g('ck',1.12))@Rz(g('tw'))@Rx(g('ro'));C=pel+(Rp@V(0,0,.13)+Rz(g('py'))@Ry(le*.8)@V(0,0,.02));J['Rc']=Rc;J['C']=C;k=h['to']/.5
    for s,n,sg in(('R','F',-1),('L','B',1)):
        S=C+Rc@V(g('sx'+n),sg*h['sw'],.345*k);a,e,o=g('a'+n),g('e'+n),g('o'+n,10);Y=Rz(g('yw'+n)+g('py'));E=S+Y@D(a,o,sg)*h['ua'];d=Y@D(a+e,g('p'+n,o*.3),sg);H=E+d*(h['fa']+(g('ext') if n=='F' else 0));J['arm'+s]=(S,E,H);J['hf'+s]=Y@D(a+e+g('w'+n),0,sg)
    J['neck']=C+Rc@V(.0,0,.47*k);J['Rh']=Rz(g('hy')+g('py'))@Ry(g('skr')+g('nk'))@Rx(g('hr'))
    w=Rz(g('py')+g('ww'))@D(g('wep',80),g('wo'),-1);J['sdir']=w;J['sedge']=norm(D(g('wep',80)-90));J['shn']=V(0,1,0);J['shup']=V(0,0,1);return J
def mixq(a,b,u):
    o={}
    for k in set(a)|set(b): x,y=a.get(k,b.get(k)),b.get(k,a.get(k));o[k]=(x+(y-x)*u) if isinstance(x,(int,float)) and isinstance(y,(int,float)) else tuple(float(m)+(float(n)-float(m))*u for m,n in zip(x,y)) if isinstance(x,tuple) and isinstance(y,tuple) and len(x)==3 and not isinstance(x[0],str) else (x if u<.5 else y)
    return o
def mixr(a,b,u):
    """前の絵の数字（中に組が入っていてもよい）をまぜる"""
    if isinstance(a,dict): return {k:mixr(a[k],b[k],u) for k in a}
    if isinstance(a,(tuple,list)): return tuple(mixr(x,y,u) for x,y in zip(a,b)) if isinstance(b,(tuple,list)) and len(a)==len(b) else (a if u<.5 else b)
    return a+(b-a)*u if isinstance(a,(int,float)) and isinstance(b,(int,float)) else (a if u<.5 else b)
def old(file):
    """前の絵のスクリプト（tools/art/monsters/）を読む。動きの数字（ANIMS）をそのまま使うため"""
    import importlib.util as U;d=os.path.join(ROOT,'tools','art','monsters');sys.path.insert(1,d);sp=U.spec_from_file_location('old_'+file,os.path.join(d,file+'.py'));m=U.module_from_spec(sp);sp.loader.exec_module(m);return m
def dense(anims,k=2,keep=()):
    """コマを k 倍に（時間は同じ）。keep＝そのままにする動き"""
    o={}
    for n,(f,l,ps) in anims.items():
        if n in keep or len(ps)<2: o[n]=(f,l,list(ps));continue
        q=[]
        for i in range(len(ps)): b=ps[(i+1)%len(ps)] if l or i+1<len(ps) else ps[i];q+=[mixr(ps[i],b,j/k) for j in range(k)]
        o[n]=(f*k,l,q)
    return o
def tubes(name,pts,rs,m,n=7,up=(0,0,1)):
    """コマごとに形の変わる管"""
    pts=[V(*p) for p in pts];N=len(pts);rs=[rs]*N if not hasattr(rs,'__len__') else rs;vs=[]
    for i,(p,r) in enumerate(zip(pts,rs)):
        t=norm(pts[min(i+1,N-1)]-pts[max(i-1,0)]);F=frame(t,V(*up)+V(.013,.007,.003));vs+=[p+F@V(math.cos(2*math.pi*j/n)*r,math.sin(2*math.pi*j/n)*r,0) for j in range(n)]
    return dyn(name,vs,[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(N-1) for j in range(n)]+[tuple(range(n))[::-1],tuple(range((N-1)*n,N*n))],m)
def fill(ps,k=2,loop=False,ease=None):
    """ポーズの間をうめて k 倍のコマにする。元のコマの時刻は ずれない（当たりの時間が変わらないように）"""
    o=[];n=len(ps)
    for i in range(n):
        b=ps[(i+1)%n] if loop or i+1<n else ps[i]
        for j in range(k): u=j/k;o.append(mixq(ps[i],b,ease(u) if ease else u))
    return o
# ---------- 写す ----------
def scene(W,H,G,X,k=1.,spp=40,lift=1.):
    """W,H＝コマの大きさ（2倍の絵で）、G＝地面の行、X＝体の中心の列、k＝体の大きさ（倍）"""
    b=float(os.environ.get('BIG','1'));px=PX*k;K.scene(W,H,W/px if W>=H else H/px,spp,cz=(G-H/2)/px);co=bpy.context.scene.camera;a=math.radians(K.CAMYAW);r=V(math.cos(a),math.sin(a),0)*((W/2-X)/px);co.location=[co.location[i]+r[i] for i in range(3)]
    R=bpy.context.scene.render;R.resolution_percentage=int(b*100);R.threads_mode="FIXED";R.threads=int(os.environ.get('M3_THREADS','1'));co.data.clip_end=60
LEFT=os.environ.get('SIDE')=='L'      # 左向き用の絵：体を左右うら返しの形で写す（ゲームが うら返して出すので、剣は右手のまま）
TURN=132.      # ふり向き：左向きの姿は、右のカメラから見ると 体を 132 度回した姿と同じ（180−2×24）
ROOT_=[None]
def whole(yaw=0.):
    """全部の形を まとめて回す・うら返す"""
    if ROOT_[0] is None: e=bpy.data.objects.new('whole',None);bpy.context.scene.collection.objects.link(e);ROOT_[0]=e
    e=ROOT_[0];e.scale=(1,-1 if LEFT else 1,1);e.rotation_euler=(0,0,math.radians(yaw))
    for o in bpy.data.objects:
        if o.type=='MESH' and o.parent is None: o.parent=e
def reset_():
    """前のコマで回した（ふり向き）ぶんを もどしてから、次のコマの部品を置く"""
    if ROOT_[0] is not None: ROOT_[0].rotation_euler=(0,0,0);ROOT_[0].scale=(1,1,1);bpy.context.view_layer.update()
def turning(pose,n=5):
    """ふり向きのコマ：pose(u)→コマの数字。反対向きから正面へ"""
    return (30,0,[dict(pose(i/n),yaw_=TURN*(1-ss((i+.5)/n))*1.) for i in range(n)])
def pix(p,W,H,G,X,k=1.):
    p=V(*p)*V(1,-1 if LEFT else 1,1);x,y=K.project(p);return X+x*PX*k,G-y*PX*k
def finish(path,gain=1.,clip=None,cont=1.18,base=.60,tone=(1,1,1),sq=True):
    """主人公の fin.py と同じ仕上げ（コントラスト・色20段・1ドットの暗いふち）。ゲームは「色×色」で暗く出すので、先に明るくしておく（sq）"""
    from PIL import Image
    a=np.asarray(Image.open(path).convert('RGBA')).astype(float)/255;c,al=a[...,:3]*gain*np.array(tone),a[...,3].copy();H,W=al.shape
    if clip is not None: al[clip:]=0
    c=np.clip((c-.5)*cont+base,0,1);c=np.round(c*20)/20;hard=np.clip((al-.25)/.45,0,1);m=al>.35;p=np.pad(m,1);nb=sum(np.roll(p,(i,j),(0,1)).astype(int) for i in(-1,0,1) for j in(-1,0,1))[1:-1,1:-1];m&=nb>2;hard*=(hard<1)*1.*(nb>2)+(hard>=1)*(nb>2)
    p=np.pad(m,1);o=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]
    if clip is not None: o[clip:]=0
    c=c*hard[...,None]+np.array([.05,.03,.05])*(1-hard[...,None])
    if sq: c=np.sqrt(c)
    out=np.zeros((H,W,4));out[...,:3]=c;out[...,3]=(o|m)*1.;return Image.fromarray((np.clip(out,0,1)*255).round().astype('uint8'),'RGBA')
def swoosh(im,segs,col=(.80,.92,1.),al=.9,S=3):
    """武器の通ったあとの光。segs＝[(先の点, 根もとの点)…] 新しい順（絵の中の座標）"""
    from PIL import Image,ImageDraw
    W,H=im.size;o=Image.new('L',(W*S,H*S));d=ImageDraw.Draw(o);n=len(segs)-1
    for k in range(n-1,-1,-1):
        (a,a2),(b,b2)=segs[k],segs[k+1];u=k/n;q=lambda p,r,m:tuple((np.array(p)*(1-m)+np.array(r)*m)*S);m0,m1=.55+.45*u,.55+.45*(k+1)/n
        d.polygon([q(a,a2,0),q(b,b2,0),q(b,b2,1-min(1,m1)),q(a,a2,1-min(1,m0))],fill=int(235*(1-u)**1.2))
    m=np.asarray(o.resize((W,H),Image.LANCZOS)).astype(float)/255;m=np.round(m*6)/6;c=np.zeros((H,W,4))
    for i in range(3): c[...,i]=np.sqrt(col[i]*(1-m)+m)
    c[...,3]=m*al;im=im.copy();im.alpha_composite(Image.fromarray((c*255).astype('uint8'),'RGBA'));return im
def run(name,anims,draw,setup,size,clip=None,post=None,k=1.,spp=40,fin=None,extra=None,same=None):
    """anims＝{動き:(fps,くり返し,[コマの数字…])}。draw(コマの数字)＝部品を置く。setup()＝部品を作る。size＝(W,H,G,X)（1倍の大きさで）。
    4つに分けて同時に写し、まとめて1枚にする。pack を付けると、前に写した絵から まとめ直すだけ。same(動き,コマ)＝同じ絵で出すコマ（ゆっくりな所の枚数をへらして、メモリーを減らす）"""
    a=sys.argv[1:];W,H,G,X=[int(round(v*2)) for v in size];tmp=f'/tmp/m3/{name}'+('/L' if LEFT else '');os.makedirs(tmp,exist_ok=True)
    fl=[(n,i,q) for n,(f,l,qs) in anims.items() for i,q in enumerate(qs)]
    if a and a[0]=='part':
        part,parts=int(a[1]),int(a[2]);names=a[3].split(',') if len(a)>3 and a[3] else None;step=int(a[4]) if len(a)>4 else 1;K.reset();setup();scene(W,H,G,X,k,spp);r=bpy.context.scene.render
        todo=[t for t in fl if not names or t[0] in names];todo=[t for t in todo if t[1]%step==0]
        for n,i,q in todo[part::parts]: reset_(); draw(q);whole(-q.get('yaw_',0));r.filepath=f'{tmp}/{n}_{i:03d}.png';bpy.ops.render.render(write_still=True)
        return
    names=a[1:] if a and a[0]=='look' else a[1:] if a and a[0]=='some' else [];step=1
    if names and names[-1].isdigit(): step=int(names.pop())
    ps=[] if a and a[0]=='pack' else [subprocess.Popen([sys.executable,sys.argv[0],'part',str(i),'4',','.join(names),str(step)],stdout=subprocess.DEVNULL) for i in range(4)];bad=[p.wait() for p in ps];assert not any(bad),bad
    sys.path.insert(0,os.path.join(HERE,'..','monsters'));from PIL import Image
    def one(n,i,q):
        im=finish(f'{tmp}/{n}_{i:03d}.png',clip=(int(clip(q)*float(os.environ.get('BIG','1'))) if callable(clip) and clip(q) is not None else None),**(fin or {}));return post(im,n,i,q) if post else im
    if a and a[0]=='look':
        ims=[one(*t) for t in fl if (not names or t[0] in names) and t[1]%step==0];c=int(os.environ.get('COLS','6'));bb=[i.getbbox() for i in ims if i.getbbox()];bx=(min(b[0] for b in bb)-4,min(b[1] for b in bb)-4,max(b[2] for b in bb)+4,max(b[3] for b in bb)+4);W,H=bx[2]-bx[0],bx[3]-bx[1];ims=[i.crop(bx) for i in ims];o=Image.new('RGBA',(W*c,H*((len(ims)+c-1)//c)),(118,106,112,255))
        for i,im in enumerate(ims):
            z=np.asarray(im).astype(float)/255;z[...,:3]**=2;o.alpha_composite(Image.fromarray((z*255).astype('uint8'),'RGBA'),(i%c*W,i//c*H))
        z=int(os.environ.get('Z','2'));o=o.resize((o.width*z,o.height*z),0);o.save('/tmp/m3/look.png');print('look',len(ims),o.size);return
    import realistic as R
    for n,i,q in fl:      # 名前が _ で始まる物は、飛ぶ頭などの小さな絵
        if n[0]=='_' and not LEFT: extra(one(n,i,q),n,i)
    al=[];an={}
    for n,(fps,loop,qs) in anims.items():
        if n[0]=='_': continue
        an[n]=dict(start=len(al),n=len(qs),fps=fps,loop=loop);al+=[one(n,same(n,i) if same else i,q) for i,q in enumerate(qs)]
    if al: R._pack(ROOT,name+('_l' if LEFT else ''),al,an)
def legs(q,h=HUM,u=24.,m=.985):
    """前の絵の足の数字（h＝腰の高さ、nfx/nfy・ffx/ffy＝手前・奥の足の場所。1＝1ドット、u＝足の長さ）→ ももと すねの角度"""
    L=h['th']+h['sh'];o={}
    for n,a,b in(('F','nfx','nfy'),('B','ffx','ffy')):
        x=q.get(a,0)/u*L;z=min(q['h']/u*L*m,L*m)-q.get(b,0)/u*L;d=min(math.hypot(x,z),L*.998);c=(h['th']**2+d*d-h['sh']**2)/(2*h['th']*d);k=(h['th']**2+h['sh']**2-d*d)/(2*h['th']*h['sh']);o['l'+n]=math.degrees(math.atan2(x,z)+math.acos(max(-1,min(1,c))));o['k'+n]=-180+math.degrees(math.acos(max(-1,min(1,k))))
    return o
def swinger(anim,table,tip,col=(.80,.9,1.),al=.85,span=3.2):
    """table＝{動き:[(ふり始めのコマ, ふり終わりのコマ)…]}、tip(q)→[先, 根もと]（絵の中の座標）"""
    def post(im,n,i,q):
        an=anim[n][2]
        for a0,a1 in table.get(n,()):
            if a0<i<=a1+3:
                e=min(i,a1);S=[];m=36
                for j in range(m+1): f=max(a0,e-j*(span/m));k=int(f);S.append(tip(mixq(an[k],an[min(k+1,len(an)-1)],f-k)))
                return swoosh(im,S,col,al*(1-.3*(i-e)))
        return im
    return post
def small(im,name,w,h,c=None):
    """まん中を切りぬいて、小さな絵として保存（大きさは2倍の絵のドット）"""
    sys.path.insert(0,os.path.join(HERE,'..','monsters'));import realistic as R
    b=im.getbbox();x,y=c or ((b[0]+b[2])//2,(b[1]+b[3])//2);R.save_small(R.slim(im.crop((x-w//2,y-h//2,x-w//2+w,y-h//2+h))),os.path.join(ROOT,'assets','sprites',name+'.png'));print(name,b)
