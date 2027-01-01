"""立体（Blender）で作って写す道具の土台：材質・カメラ・光・仕上げ。単位は m、1m＝44.9ドット（2倍の絵）。
カメラは真横から10度上、光は左奥の夕日＋青い補助光（hero-3d/src/scene3d.py と同じ決まり）。Python は bpy の入った venv で動かす。"""
import sys,os,math,random
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','art'))
import bpy,numpy as np,k3 as K
from mathutils import Matrix
from PIL import Image
V=K.V;norm=K.norm;PX=44.9;PITCH=10.;OUT=os.environ.get('B3OUT','/tmp/b3');os.makedirs(OUT,exist_ok=True)
SP,CP=math.sin(math.radians(PITCH)),math.cos(math.radians(PITCH))
def N(nt,t,**k):
    n=nt.nodes.new('ShaderNode'+t)
    for a,v in k.items():
        if hasattr(n,a): setattr(n,a,v)
        else: n.inputs[a.replace('_',' ')].default_value=v
    return n
def ramp(nt,f,stops):
    r=nt.nodes.new('ShaderNodeValToRGB');e=r.color_ramp.elements
    while len(e)<len(stops): e.new(.5)
    for q,(p,c) in zip(e,stops): q.position=p;q.color=(*c,1)
    nt.links.new(f,r.inputs[0]);return r.outputs[0]
def mix(nt,f,a,b,mode='MIX'):
    m=nt.nodes.new('ShaderNodeMix');m.data_type='RGBA';m.blend_type=mode
    for i,v in((0,f),(6,a),(7,b)):
        if isinstance(v,(int,float)): m.inputs[i].default_value=v
        elif isinstance(v,tuple): m.inputs[i].default_value=(*v,1)
        else: nt.links.new(v,m.inputs[i])
    return m.outputs[2]
def rich(name,dark,mid,light,scale=6,stretch=(1,1,1),bump=.6,dist=.03,crack=0,top=None,topk=.55,rough=.9,world=False,fine=6,island=False):
    """こまかいでこぼこ・色むら・割れ目（crack）・上を向いた面のこけや落ち葉（top）のある材質"""
    m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=rough;b.inputs['Specular IOR Level'].default_value=.25
    tc=N(nt,'TexCoord');g=N(nt,'NewGeometry');mp=N(nt,'Mapping');mp.inputs['Scale'].default_value=stretch;nt.links.new(g.outputs['Position'] if world else tc.outputs['Object'],mp.inputs[0]);P=mp.outputs[0]
    n1=N(nt,'TexNoise',Scale=scale,Detail=8.,Roughness=.62);n2=N(nt,'TexNoise',Scale=scale*fine,Detail=4.,Roughness=.7)
    for n in(n1,n2): nt.links.new(P,n.inputs['Vector'])
    c=ramp(nt,n1.outputs[0],[(.30,dark),(.50,mid),(.70,light)]);c=mix(nt,.5,c,ramp(nt,n2.outputs[0],[(.3,(.35,)*3),(.7,(1.,)*3)]),'MULTIPLY')
    if island:                                                                # 石ごとに 明るさと色を変え、大きな しみをつける
        r=ramp(nt,g.outputs['Random Per Island'],[(0,(.50,.48,.50)),(.35,(.80,.76,.72)),(.7,(1.,.98,1.0)),(1,(1.35,1.24,1.10))]);c=mix(nt,1.,c,r,'MULTIPLY');big=N(nt,'TexNoise',Scale=.8,Detail=5.);nt.links.new(g.outputs['Position'],big.inputs['Vector']);c=mix(nt,1.,c,ramp(nt,big.outputs[0],[(.34,(.38,.40,.36)),(.56,(1,1,1))]),'MULTIPLY')
    h=N(nt,'Math',operation='ADD');s=N(nt,'Math',operation='MULTIPLY');s.inputs[1].default_value=.45;nt.links.new(n2.outputs[0],s.inputs[0]);nt.links.new(n1.outputs[0],h.inputs[0]);nt.links.new(s.outputs[0],h.inputs[1]);H=h.outputs[0]
    if crack:
        v=N(nt,'TexVoronoi',feature='DISTANCE_TO_EDGE');v.inputs['Scale'].default_value=crack;w=N(nt,'VectorMath',operation='ADD');ns=N(nt,'TexNoise',Scale=crack*1.3);nt.links.new(P,ns.inputs['Vector']);ws=N(nt,'VectorMath',operation='SCALE');ws.inputs['Scale'].default_value=.5/crack
        nt.links.new(ns.outputs[1],ws.inputs[0]);nt.links.new(P,w.inputs[0]);nt.links.new(ws.outputs[0],w.inputs[1]);nt.links.new(w.outputs[0],v.inputs['Vector'])
        k=ramp(nt,v.outputs['Distance'],[(0,(.12,)*3),(.07,(1.,)*3)]);c=mix(nt,1.,c,k,'MULTIPLY');q=N(nt,'Math',operation='MULTIPLY');nt.links.new(H,q.inputs[0]);nt.links.new(k,q.inputs[1]);H=q.outputs[0]
    if top:
        z=N(nt,'SeparateXYZ');nt.links.new(g.outputs['Normal'],z.inputs[0]);a=N(nt,'Math',operation='ADD');nt.links.new(z.outputs[2],a.inputs[0]);o=N(nt,'Math',operation='SUBTRACT');nt.links.new(n1.outputs[0],o.inputs[0]);o.inputs[1].default_value=.5;nt.links.new(o.outputs[0],a.inputs[1])
        c=mix(nt,ramp(nt,a.outputs[0],[(topk,(0,0,0)),(min(1,topk+.18),(1,1,1))]),c,mix(nt,n2.outputs[0],tuple(x*.45 for x in top),tuple(min(1,x*1.5) for x in top)))
    nt.links.new(c,b.inputs['Base Color']);bp=N(nt,'Bump',Strength=bump,Distance=dist);nt.links.new(H,bp.inputs['Height']);nt.links.new(bp.outputs[0],b.inputs['Normal']);K.MAT[name]=m;return m
def glow(name,c,e):
    m=bpy.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();n=N(nt,'Emission');n.inputs[0].default_value=(*c,1);n.inputs[1].default_value=e;o=N(nt,'OutputMaterial');nt.links.new(n.outputs[0],o.inputs[0]);K.MAT[name]=m
def mats():
    rich('bark',(.03,.018,.016),(.17,.115,.09),(.42,.31,.24),7,(1,1,.16),1.,.10,top=(.12,.15,.055),topk=.9)
    rich('wood',(.05,.026,.015),(.25,.145,.08),(.50,.32,.19),8,(1,1,.13),1.,.04)          # z方向に木目
    rich('woodx',(.05,.026,.015),(.27,.155,.085),(.54,.35,.20),8,(.13,1,1),1.,.04,top=(.14,.16,.06),topk=.97)        # x方向に木目
    rich('cut',(.20,.12,.07),(.36,.24,.14),(.50,.36,.23),14,bump=.3)
    rich('stone',(.13,.125,.13),(.36,.35,.35),(.62,.60,.57),5,bump=1.,dist=.06,top=(.13,.17,.06),topk=.86)
    rich('stone2',(.10,.095,.10),(.33,.315,.31),(.58,.55,.52),6,bump=1.,dist=.07,crack=1.6,top=(.12,.15,.055),topk=.9)
    rich('moss',(.05,.07,.02),(.13,.17,.055),(.24,.28,.10),12,bump=1,dist=.04)
    rich('dark',(.008,.007,.008),(.014,.012,.013),(.03,.026,.026),8,bump=.3)
    rich('iron',(.05,.04,.04),(.12,.095,.085),(.24,.17,.13),9,bump=.5,rough=.55)
    rich('bone',(.26,.21,.15),(.52,.45,.34),(.74,.67,.54),7,bump=.4)
    rich('char',(.008,.007,.007),(.025,.02,.02),(.07,.055,.05),9,bump=1,dist=.03)
    rich('rope',(.10,.07,.04),(.25,.18,.11),(.40,.31,.20),22,bump=.8)
    m=K.mat('blade',(.25,.255,.105),0,.9);K.mat('blade2',(.34,.25,.12),0,.9);K.mat('leaf',(.28,.12,.045),0,.9);glow('fire',(1,.34,.06),2.6);glow('ember',(1,.22,.03),6)
def M4(p,R): return Matrix(((*R[0],p[0]),(*R[1],p[1]),(*R[2],p[2]),(0,0,0,1)))
def place(objs,p,R=None,s=1):
    R=np.eye(3) if R is None else R;m=M4(p,R*s)
    for o in objs: o.matrix_world=m@o.matrix_world
    return objs
def put(o,p=(0,0,0),R=None,s=1): place([o],p,R,s);return o
def light_pt(p,e,c=(1,.52,.18),r=.12):
    l=bpy.data.lights.new('pl','POINT');l.energy=e;l.color=c;l.shadow_soft_size=r;o=bpy.data.objects.new('pl',l);bpy.context.scene.collection.objects.link(o);o.location=p;return o
def sun(d,e,c,ang):
    l=bpy.data.lights.new('s','SUN');l.energy=e;l.color=c;l.angle=math.radians(ang);o=bpy.data.objects.new('s',l);bpy.context.scene.collection.objects.link(o);o.matrix_world=M4((0,0,0),K.frame(norm(V(*d)),V(1,.01,0)))
def setup(spp=32,key=5.2,fill=1.25,amb=.75,side=.5,d=(.42,1.0,.30)):
    sc=bpy.context.scene;r=sc.render;r.engine='CYCLES';c=sc.cycles;c.device='CPU';c.samples=spp;c.use_adaptive_sampling=True;c.use_denoising=True;c.denoiser='OPENIMAGEDENOISE';c.max_bounces=4;c.transparent_max_bounces=4;c.sample_clamp_indirect=4;r.film_transparent=True;r.image_settings.file_format='PNG';r.image_settings.color_mode='RGBA';sc.view_settings.view_transform='Standard';r.use_persistent_data=True;r.threads_mode='FIXED';r.threads=int(os.environ.get('B3T','4'))
    c.filter_width=1.0
    sun(d,key,(1,.55,.28),3);sun((-.5,-1,.9),fill,(.62,.66,1),25);sun((1.,-.42,.42),key*side,(1,.70,.45),6)
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.24,.19,.32,1);w.node_tree.nodes['Background'].inputs[1].default_value=amb
    cam=bpy.data.cameras.new('c');cam.type='ORTHO';cam.clip_end=400;o=bpy.data.objects.new('c',cam);sc.collection.objects.link(o);sc.camera=o
def shoot(name,W,H,cx,cy,at=(0,0,0)):
    """世界の点 at が、絵の (cx,cy) ドットに写るように撮る"""
    sc=bpy.context.scene;r=sc.render;r.resolution_x=W;r.resolution_y=H;sc.camera.data.ortho_scale=max(W,H)/PX
    d=V(0,-CP,SP);right=V(1,0,0);up=np.cross(right,-d);p=V(*at)+right*((W/2-cx)/PX)+up*((cy-H/2)/PX)+d*120
    sc.camera.matrix_world=M4(p,np.stack([right,up,d],1));r.filepath=f'{OUT}/{name}.png';os.environ.get('COMP') or bpy.ops.render.render(write_still=True);return Image.open(r.filepath).convert('RGBA')
def depth(name,W,H,cx,cy,y0,y1):
    """奥ゆきの絵（黒＝y0、白＝y1）。夕もやを かけるのに使う"""
    m=bpy.data.materials.new('dep');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();g=N(nt,'NewGeometry');z=N(nt,'SeparateXYZ');nt.links.new(g.outputs['Position'],z.inputs[0]);r=N(nt,'MapRange');r.inputs[1].default_value=y0;r.inputs[2].default_value=y1;nt.links.new(z.outputs[1],r.inputs[0]);e=N(nt,'Emission');nt.links.new(r.outputs[0],e.inputs[0]);o=N(nt,'OutputMaterial');nt.links.new(e.outputs[0],o.inputs[0])
    sc=bpy.context.scene;v=bpy.context.view_layer;v.material_override=m;k=sc.cycles.samples,sc.cycles.use_denoising;sc.cycles.samples=4;sc.cycles.use_denoising=False;im=shoot(name,W,H,cx,cy);v.material_override=None;sc.cycles.samples,sc.cycles.use_denoising=k
    a=np.asarray(im).astype(float)/255;c=a[...,0];return np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
def grade(im,con=1.2,bri=.04,levels=30,edge=True,outline=True):
    a=np.asarray(im).astype(float)/255;c=a[...,:3];al=a[...,3];c=np.clip((c-.5)*con+.5+bri,0,1)
    l=c.mean(2,keepdims=True);c=np.clip(l+(c-l)*1.08,0,1);c=np.round(c*levels)/levels;al=np.clip((al-.3)/.4,0,1)
    if outline:                                                            # 1ドットの暗いふち（主人公と同じ）
        m=al>.5;q=np.pad(m,1);i=~(q[:-2,1:-1]&q[2:,1:-1]&q[1:-1,:-2]&q[1:-1,2:])&m;c[i]*=.62
    return Image.fromarray((np.dstack([c,al])*255).astype('uint8'),'RGBA')
def link(objs,name='j'):
    """たくさんの部品を1つにまとめる（影だけの写しを何度も置くため）"""
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0];bpy.ops.object.convert(target='MESH');bpy.ops.object.join();o=bpy.context.view_layer.objects.active;o.name=name;return o
