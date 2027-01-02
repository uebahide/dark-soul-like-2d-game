"""（COMP=1 だと写し直さず、前に写した絵の色合わせだけ やり直す）ステージの地面を立体で作って写す。当たりの形（マスと坂の線）を そのまま厚みのある土と岩にする。
先に  godot … res://tools/test.tscn -- dump3d stage1_forest  で /tmp/shots/d3_◯◯.json を作る。
  python ground3.py stage1_forest <何番目の絵> [dry]   1枚＝よこ512ドット（ゲームの中の大きさ）。うしろの絵 b と、主人公の手前に重なる草 f"""
from b3 import *
import props3 as P3,hd,json,zlib
from PIL import ImageDraw
from scipy import ndimage as nd
from skimage.measure import marching_cubes
from mathutils.bvhtree import BVHTree
S=PX/2;T=16;CW=512;MG=112                    # 1m＝22.45ドット。MG＝となりの絵とつなぐための のりしろ
DY=dict(big_tree=2.6,big_tree2=2.6,bonfire=0,rubble=1.1,skulls=1.0)     # 飾りが道のまん中から どれだけ奥に立つか（m）。絵は sin10°ぶん上へ ずらす
BACK,FRONT=7.5,-1.55
NAT=os.environ.get('NAT','1')!='0'      # 1＝見本のような自然な置き方：飾りも この場面の中に立てて、いっしょに写す
if NAT: BACK=9.5;MG=160
# 森に あとから足した道（足す前の はじめのドット, 足したドット）。「足す前の場所」で計算するので、前に写した絵と ぴったり つながる。
# 1枚ごとに、地形データを 左へ FR ドットずらして写し、置き場所だけ 右へもどす。nature3.py の数字は 全部 足す前のまま（build_project.gd の FOREST_ADD と そろえる）
ADDS=[(1024,1024),(1536,1024),(3904,1536),(8192,1536),(10240,1536)];FR=0
XE=896;STAGE='stage1_forest';KIND='wood'                                      # KIND：wood＝外の土と草、cave＝岩だけの洞窟（第2ステージ。絵の番号 8〜16）
def spans():
    """足した道の (いまの はじめ, おわり, 足す前のはじめ, ドット数, それまでに足した合計)"""
    o=[];t=0
    for a,n in ADDS: o.append((a+t,a+t+n,a,n,t));t+=n
    return o
def fwd(x): return x+sum(n for a,n in ADDS if x>=a)                  # 足す前 → いま
def canon(x): x=x+FR;return x-sum(n for s,e,a,n,t in spans() if x>=e)     # 写している場所 → 乱数のもと（足した道の中は 左からの続き）
def was(x):                                                          # いま → 足す前（足した道の中は その入口）
    for s,e,a,n,t in spans():
        if x<s: return x-t
        if x<e: return a
    return x-sum(n for _,n in ADDS)
def edge(e): return -(-e//CW)*CW                                     # 足した道のおわりを ふくむ絵の 右はし
def old(x): x=x+FR;return x-sum(n for s,e,a,n,t in spans() if x>=edge(e)-256)
def noise3(P,f,seed):                        # なめらかな3Dのでこぼこ（−1〜1）
    from mathutils import noise as mn
    R=np.random.RandomState(seed);g=R.uniform(-1,1,(32,32,32)).astype('f4');q=[(c*f)%32 for c in P];return nd.map_coordinates(g,q,order=1,mode='grid-wrap',prefilter=False)
def fbm(P,f,seed,o=3):
    x=P[2]*S+FR;lo,hi=float(x.min()),float(x.max())
    L=[(edge(e),n) for _,e,_,n,_ in spans()];P2=(P[0],P[1],(x-sum(n for B,n in L if lo>=B-160))/S)
    for B,n in L:
        if lo<B-160 and hi>B-360: k=np.clip((x-(B-360))/200,0,1);return fbm0(P2,f,seed,o)*(1-k)+fbm0((P[0],P[1],P2[2]-n/S),f,seed,o)*k
    return fbm0(P2,f,seed,o)
def fbm0(P,f,seed,o=3): return sum(noise3(P,f*2.1**i,seed+i)*.5**i for i in range(o))
def branch(px,y):
    """丘へのびる小道（nature3.SIDES）の 道の度合い"""
    import nature3 as NN;o=np.zeros(len(px))
    if STAGE!='stage1_forest': return o
    for x,d in NN.SIDES: q=x+d*S*(.95*(1-np.cos(np.maximum(0,y-1.2)*.55)));o=np.maximum(o,np.clip((.56*(1-.03*y)-np.abs(px-q)/S)/.16,0,1)*(y>.8))
    return o
class Ground:
    def __init__(s,d,x0,w=CW,bottom=None):
        s.x0=x0-MG;s.w=w+2*MG;g=np.array([c for c in d['ground'] if s.x0//T-1<=c[0]<=(s.x0+s.w)//T+1]);rows=g[:,1]
        top=rows.min()*T-48;s.top=top
        m=Image.new('L',(s.w,2000),0);q=ImageDraw.Draw(m)
        for c,r in g: q.rectangle((c*T-s.x0,r*T-top,c*T-s.x0+T-1,r*T-top+T-1),fill=255)
        for sh in d['shapes']:
            if sh[0][0]<s.x0+s.w and max(p[0] for p in sh)>s.x0: q.polygon([(p[0]-s.x0,p[1]-top) for p in sh],fill=255)
        for u,mir in((424,0),) if STAGE=='stage1_forest' else ():      # くずれた穴：岩だなの下は 壁ぎわほど厚く、ごつごつ（見た目だけ。当たりは マスのまま）
            jr=random.Random(u)
            for a0,b0,r0,dn in((5,8,6,3.0),(0,2,9,2.6)):
                lf=a0<2;w0,e0=(-.2,b0+1) if lf else(9.2,a0);n=6;pl=[(w0,r0),(e0,r0),(e0+(.18 if lf else -.18),r0+.35)]
                for j in range(1,n+1): t=j/n;pl.append((e0+(w0-e0)*t+jr.uniform(-.14,.14),r0+.75+(dn-.75)*t**1.25+jr.uniform(-.28,.28)))
                q.polygon([((u+(9-x if mir else x))*T-s.x0,(34+y)*T-top) for x,y in pl],fill=255)
        a=np.asarray(m)>0;last=min(len(a),(rows.max()+1)*T-top);a=a[:last]
        fl=[int(np.argmax(~a[::-1,x])) for x in range(4*T,s.w-4*T,T)];cut=max(0,last-max([q for q in fl if q<(1100 if STAGE=='stage1_forest' else 1400)] or [last])-300);cut=cut if KIND=='wood' else max(0,int(min(r_ for c_,r_ in d['back'] if s.x0//T<=c_<=(s.x0+s.w)//T)*T-top-140));a=a[cut:];top+=cut;s.top=top;last-=cut             # 空まで とどく かべは、見える高さで切る
        if (s.x0<0): a[:,:-s.x0]=a[:,-s.x0:-s.x0+1]                                     # 左はしの外
        xe=XE*T-s.x0
        if xe<s.w: a[:,xe:]=a[:,xe-1:xe]
        if KIND=='cave':                                                          # 天井と壁の かどを とって、自然な でこぼこに（見た目だけ。床の線は そのまま）
            fl=np.zeros_like(a);fl[1:]=a[1:]&~a[:-1];near=nd.binary_dilation(fl,np.ones((45,1)),iterations=1)
            yy_,xx_=np.mgrid[0:a.shape[0],0:a.shape[1]].astype('f4');wob=fbm((yy_/S+s.top/S,np.zeros_like(xx_),xx_/S+s.x0/S),.55,61,3)
            a=np.where(near,a,nd.gaussian_filter(a.astype('f4'),13)+wob*.16>.5)
        air=np.argwhere(~a);low=air[:,0].max();s.h=min(last,low+112);a=a[:s.h];s.mask=a
        s.back=np.zeros_like(a)
        for c,r in d['back']:
            x,y=c*T-s.x0,r*T-top
            if -T<x<s.w and 0<=y<s.h: s.back[y:y+T,max(0,x):x+T]=1
        e=np.pad(a,((0,1),(0,0)),constant_values=True);s.sdf=(nd.distance_transform_edt(e)-nd.distance_transform_edt(~e)).astype('f4')[:s.h]/S
        s.ind=nd.distance_transform_edt(~s.back)/S                                       # 0＝洞くつの中
        rd=np.zeros(s.w)
        for r in d['roads']:
            for p in r:
                i=int(p[0]-s.x0)
                if 0<=i<s.w: rd[max(0,i-9):i+10]=1
        s.road=nd.gaussian_filter1d(rd,14)
    def deep(s,px,z):                                                               # 土の中へ 何m入っているか（空中は マイナス）。石が 洞くつの中や 出口の前に浮かないように
        return float(s.sdf[min(s.h-1,max(0,int(-z*S*CP))),min(s.w-1,max(0,int(px-s.x0)))])
    def col(s,x): return np.clip((np.asarray(x)*S).astype(int),0,s.w-1)
    def mesh(s,vx=.075,vy=.10):
        nx=int(s.w/S/vx);nz=int(s.h/S/vx);ny=int((BACK-FRONT+.8)/vy);X=np.arange(nx)*vx;Z=np.arange(nz)*vx;Y=FRONT-.4+np.arange(ny)*vy
        sd=nd.map_coordinates(s.sdf,np.meshgrid(Z*S,X*S,indexing='ij'),order=1,mode='nearest').astype('f4');ind=nd.map_coordinates(s.ind.astype('f4'),np.meshgrid(Z*S,X*S,indexing='ij'),order=1,mode='nearest')
        gz,gx=np.gradient(nd.gaussian_filter(sd,2.5));L=np.hypot(gz,gx)+1e-6;side=np.clip(np.abs(gx)/L*1.5-.35,0,1);ceil=np.clip(-gz/L,0,1)     # がけ・天井ほど ごつごつ
        zz,yy,xx=np.meshgrid(Z+s.top/S,Y,X+s.x0/S,indexing='ij');xx=xx.astype('f4');yy=yy.astype('f4');zz=zz.astype('f4')
        zz0=zz;n1=fbm((zz,yy,xx),.9,3);n2=fbm((zz*1.3,yy,xx),2.6,9,2);del zz
        sl=np.clip(yy-1.0,0,9);
        if NAT: F=sd[:,None,:]+sl*.055+np.clip(yy-1.3,0,2)*(fbm((zz0*.0+3,yy*.8,xx),.30,21,2)*.17+n1*.035)
        else: F=sd[:,None,:]+sl*.045+np.clip(yy-1.3,0,2)*n1*.16                       # 奥は少し のぼる
        way=np.clip((1.25-np.abs(yy))/.35,0,1)*(1-side[:,None,:])*(1-ceil[:,None,:]) if NAT else 0;amp=.035*(1-.85*way)+.25*np.maximum(side,ceil*.5)[:,None,:];F=F+(n1*.7+n2*.45)*amp
        rut=(.4 if NAT else 1)*-.045*np.exp(-((np.abs(yy)-.42)/.16)**2)*s.road[s.col(X)][None,None,:]*(1-side[:,None,:]);F+=rut+(.3 if NAT else 1)*.05*np.exp(-((np.abs(yy)-1.02)/.18)**2)*(1-side[:,None,:])           # わだちと 道のふち
        inside=np.clip(1-ind/.6,0,1)[:,None,:];wall=np.minimum(yy-1.55,.9)+n1*.35+n2*.2;F=np.where(inside>0,np.maximum(F,wall-(1-inside)*9),F)            # 洞くつの 奥の壁
        fr=(yy-FRONT)+(n1*.5+n2*.35)*(.05+.29*np.clip((sd[:,None,:]-.15)/.9,0,1) if NAT else .34);F=np.minimum(F,fr)
        for e in(slice(0,6),slice(-6,None)): F[:,:,e]=np.where(inside[:,:,e]>0,1.*(yy[:,:,e]>FRONT)-.5,F[:,:,e])          # 洞くつの はしを ふさぐ（横から光が入ると、となりの絵と 明るさが ちがってしまう）
        F[:,-1,:]=-1;F[:,0,:]=-1
        v,f,_,_=marching_cubes(F,0,spacing=(vx,vy,vx));v=v[:,[2,1,0]];v[:,1]+=Y[0];v[:,2]*=-1/CP;s.v=v;s.f=f
        # 点ごとの色の種：赤＝道、緑＝表面からの深さ、青＝洞くつ
        iy=np.clip((-v[:,2]*S*CP).astype(int),0,s.h-1);ix=s.col(v[:,0]);dep=s.sdf[iy,ix];c=np.zeros((len(v),4));c[:,0]=s.road[ix]*np.clip((1.12-np.abs(v[:,1]))/.25,0,1);c[:,0]=np.maximum(c[:,0],branch(v[:,0]*S+s.x0,v[:,1]) if NAT else 0);c[:,1]=np.clip(dep/3.2,0,1);c[:,2]=np.clip(1-s.ind[iy,ix]/1.5,0,1);c[:,3]=1
        me=bpy.data.meshes.new('g');me.from_pydata(v.tolist(),[],f.tolist());me.update();a=me.color_attributes.new('k','FLOAT_COLOR','POINT');a.data.foreach_set('color',c.astype('f4').ravel());me.polygons.foreach_set('use_smooth',[True]*len(me.polygons));me.materials.append(ground_mat());o=bpy.data.objects.new('g',me);bpy.context.scene.collection.objects.link(o)
        nv=[x.co for x in me.vertices];s.tree=BVHTree.FromPolygons(nv,f.tolist());return o
    def at(s,px,y=0,fromz=None):             # 世界の点（ゲームのドット px）の地面の高さ
        r=s.tree.ray_cast(((px-s.x0)/S,y,2. if fromz is None else -(fromz-s.top)/S/CP),(0,0,-1));return r[0].z if r[0] else None
def haze(nt,z,g,c): return c
def ground_mat():
    """上を向いた面＝道の土・草地・落ち葉。横を向いた面＝土の断面から岩へ"""
    m=bpy.data.materials.new('ground');m.use_nodes=True;nt=m.node_tree;b=nt.nodes['Principled BSDF'];b.inputs['Roughness'].default_value=.95;b.inputs['Specular IOR Level'].default_value=.2;L=nt.links.new
    g=N(nt,'NewGeometry');P=g.outputs['Position'];at=N(nt,'VertexColor',layer_name='k');rgb=N(nt,'SeparateColor');L(at.outputs[0],rgb.inputs[0]);z=N(nt,'SeparateXYZ');L(g.outputs['Normal'],z.inputs[0])
    def noi(sc,d=6,r=.6,st=None):
        n=N(nt,'TexNoise',Scale=sc,Detail=float(d),Roughness=r)
        if st: q=N(nt,'Mapping');q.inputs['Scale'].default_value=st;L(P,q.inputs[0]);L(q.outputs[0],n.inputs['Vector'])
        else: L(P,n.inputs['Vector'])
        return n.outputs[0]
    def ma(op,a,b2=0.,c=None):
        n=N(nt,'Math',operation=op)
        for i,v in enumerate((a,b2) if c is None else(a,b2,c)):
            if isinstance(v,(int,float)): n.inputs[i].default_value=v
            else: L(v,n.inputs[i])
        return n.outputs[0]
    big,mid,fin=noi(1.1),noi(4.5,7),noi(17,5,.7)
    def vor(sc,f='DISTANCE_TO_EDGE'):
        v=N(nt,'TexVoronoi',feature=f);v.inputs['Scale'].default_value=sc;q=N(nt,'VectorMath',operation='ADD');n=N(nt,'TexNoise',Scale=sc*.9);L(P,n.inputs['Vector']);w=N(nt,'VectorMath',operation='SCALE');w.inputs['Scale'].default_value=.55/sc;L(n.outputs[1],w.inputs[0]);L(P,q.inputs[0]);L(w.outputs[0],q.inputs[1]);L(q.outputs[0],v.inputs['Vector']);return v
    road=ramp(nt,mid,[(.3,(.10,.066,.046)),(.5,(.22,.15,.10)),(.72,(.35,.25,.17))]);peb=vor(5.5);pk=ramp(nt,peb.outputs['Distance'],[(.10,(0,0,0)),(.22,(1,1,1))]);pc=vor(5.5,'F1');sel=ramp(nt,pc.outputs['Color'],[(.60,(0,0,0)),(.62,(1,1,1))]);stone=ma('MULTIPLY',pk,sel);road=mix(nt,stone,road,(.36,.33,.31))
    grass=ramp(nt,mid,[(.3,(.026,.024,.013)),(.5,(.070,.066,.032)),(.7,(.135,.115,.058))]);leaf=ramp(nt,fin,[(.56,(0,0,0)),(.64,(1,1,1))]);grass=mix(nt,ma('MULTIPLY',leaf,ramp(nt,big,[(.42,(0,0,0)),(.58,(1,1,1))])),grass,(.24,.115,.045))
    grass=mix(nt,ramp(nt,big,[(.40,(0,0,0)),(.60,(1,1,1))]),ramp(nt,mid,[(.28,(.055,.050,.050)),(.5,(.145,.130,.125)),(.74,(.27,.25,.235))]),ramp(nt,fin,[(.3,(.07,.06,.052)),(.7,(.20,.17,.145))])) if KIND=='cave' else grass
    top=mix(nt,ramp(nt,ma('ADD',rgb.outputs[0],ma('MULTIPLY',ma('SUBTRACT',mid,.5),.9)),[(.42,(0,0,0)),(.60,(1,1,1))]),grass,road)
    soil=ramp(nt,mid,[(.28,(.030,.018,.013)),(.5,(.088,.055,.038)),(.74,(.17,.11,.075))]);cr=vor(.9);ck=ramp(nt,cr.outputs['Distance'],[(0,(.30,)*3),(.035,(.80,)*3),(.2,(1,1,1))]);rock=mix(nt,1.,ramp(nt,mid,[(.28,(.060,.052,.050)),(.5,(.165,.145,.135)),(.74,(.31,.28,.255))]),ck,'MULTIPLY')
    rk=ramp(nt,ma('ADD',ma('ADD',rgb.outputs[1],ma('MULTIPLY',ma('SUBTRACT',big,.5),1.5)),ma('MULTIPLY',rgb.outputs[2],.6)),[(.52,(0,0,0)),(.66,(1,1,1))]);sd=mix(nt,1. if KIND=='cave' else rk,soil,rock)
    up=ramp(nt,ma('ADD',z.outputs[2],ma('MULTIPLY',ma('SUBTRACT',fin,.5),.5)),[(.52,(0,0,0)),(.66,(1,1,1))]);c=mix(nt,up,sd,top);c=haze(nt,z,g,c) if NAT else c;L(mix(nt,.35,c,ramp(nt,fin,[(.3,(.3,)*3),(.7,(1,)*3)]),'MULTIPLY'),b.inputs['Base Color'])
    h=ma('ADD',ma('ADD',mid,ma('MULTIPLY',fin,.4)),ma('ADD',ma('MULTIPLY',ma('MULTIPLY',stone,up),.35),ma('MULTIPLY',ma('MULTIPLY',ck,rk),.8)));bp=N(nt,'Bump',Strength=1.,Distance=.07);L(h,bp.inputs['Height']);L(bp.outputs[0],b.inputs['Normal']);return m
def spots(G,per,salt):                      # 世界の32ドットごとに乱数を決めて、場所を出す。per＝1mあたりの数
    for b in range(G.x0//32-1,(G.x0+G.w)//32+1):
        R=random.Random(old(b*32)//32*977+salt);n=per*32/S;n=int(n)+(R.random()<n%1)
        for _ in range(n):
            q=random.Random(R.random());px=b*32+q.uniform(0,32)
            if G.x0+4<px<G.x0+G.w-4: yield q,px
def blades(G,salt,n,ylo,yhi,h,m,keep):
    vs=[];fs=[]
    for R,px in spots(G,n,salt):
        x=(px-G.x0)/S;y=R.uniform(ylo,yhi)
        if not keep(px,y): continue
        z=G.at(px,y)
        if z is None: continue
        for b in range(R.randint(4,8)):
            a=R.uniform(0,6.28);d=V(math.cos(a),math.sin(a),0);t=V(-d[1],d[0],0)*.012;hh=h*R.uniform(.45,1.15);l=R.uniform(.05,.6)*hh;k=len(vs);p=V(x,y,z-.02)+d*R.uniform(0,.06);vs+=[p-t,p+t,p+d*l*.35+V(0,0,hh*.6)+t*.6,p+d*l*.35+V(0,0,hh*.6)-t*.6,p+d*l+V(0,0,hh)];fs+=[(k,k+1,k+2,k+3),(k+3,k+2,k+4)]
    return K.obj('bl',vs,fs,m,False) if vs else None
import time
T0=time.time()
def tick(n): print('  %.1f %s'%(time.time()-T0,n),flush=True)
def run(f,i,dry=False,spp=40):
    global FR,STAGE,KIND
    STAGE=f;KIND='wood' if f=='stage1_forest' or i<8 else 'cave'
    d=json.load(open(f'/tmp/shots/d3_{f}.json'));x0=i*CW;off=0
    if f!='stage1_forest': ADDS.clear()
    off=FR=sum(n for _,e,_,n,_ in spans() if x0>=e);x0-=off;q=off//T;d['ground']=[[c-q,r] for c,r in d['ground']];d['back']=[[c-q,r] for c,r in d['back']]
    for k in('shapes','roads'): d[k]=[[[p[0]-off,p[1]] for p in s] for s in d[k]]
    for p in d['props']: p['x']-=off
    P3.fresh();R=random.Random((i-off//CW)*7+1);G=Ground(d,x0);g=G.mesh();tick('mesh');W=G.w/S;back=[g];front=[]
    out=lambda px: 0<=px<=896*T
    def add(o,px,y,dz=0,Rm=None):
        z=G.at(px,y)
        if z is None: return
        put(o,((px-G.x0)/S,y,z+dz),Rm);back.append(o)
    for R,px in spots(G,3.2,1):                                          # 石ころ（道の上は小さく少なく）
        y=R.choice([R.uniform(-1.4,-.95),R.uniform(.95,1.5),R.uniform(1.5,7)]);r=R.choice([.05,.07,.09,.12,.2])*R.uniform(.8,1.3);add(P3.rock(R,r,'stone2' if r>.1 else 'stone'),px,y,r*.15,K.Rz(R.uniform(0,360)))
    for R,px in spots(G,1.6,2):                                            # 断面に うまった石と根
        z=G.at(px,-1.3)
        if z is None: continue
        r=R.uniform(.09,.26);o=P3.rock(R,r,'stone2');zz=z-R.uniform(.35,3.6);put(o,((px-G.x0)/S,FRONT+.05,zz),K.Rz(R.uniform(0,360))@K.Rx(R.uniform(0,90)))
        if G.deep(px,zz)>r*.8: back.append(o)
        else: bpy.data.objects.remove(o)
    Tt=P3.Tube()
    for R,px in spots(G,.8 if KIND=='wood' else 0,3):
        z=G.at(px,-1.3)
        if z is None: continue
        p=V((px-G.x0)/S,FRONT+.1,z-.12);dd=V(R.uniform(-.6,.6),-.25,-.7);pts=[p];L=R.uniform(.5,1.7)
        for q in range(9): dd=norm(dd+V(R.gauss(0,.35),0,R.gauss(-.05,.25)));p=p+dd*L/9;p[1]=FRONT-.06-.03*math.sin(q);pts.append(p)
        r=R.uniform(.014,.042);Tt.limb(pts,[r*(1-.8*q/9) for q in range(10)],6)
    if KIND=='wood': back.append(Tt.obj('bark'))
    tick('rocks')
    for n,a,b,h,m in () if KIND=='cave' else ((9,1.02,1.7,.20,'blade'),(26,1.5,7,.17,'blade'),(9,1.3,7,.24,'blade2'),(5,-1.5,-1.02,.13,'blade')):
        o=blades(G,int(h*1000)+n,n,a,b,h,m,lambda px,y:not(NAT and f=='stage1_forest' and __import__('nature3').onpath(px,y)))
        if o: back.append(o)
    lf=[];ff=[]                                                                     # 落ち葉
    for R,px in spots(G,26 if KIND=='wood' else 0,4):
        x=(px-G.x0)/S;y=R.uniform(-1.4,4);z=G.at(x*S+G.x0,y)
        if z is None: continue
        a=R.uniform(0,6.28);c=V(math.cos(a),math.sin(a),R.uniform(-.3,.3))*.045;e=V(-c[1],c[0],R.uniform(-.02,.02))*.6;p=V(x,y,z+.02);n=len(lf);lf+=[p-c,p+e,p+c,p-e];ff.append((n,n+1,n+2,n+3))
    if lf: back.append(K.obj('lf',lf,ff,'leaf',False))
    o=KIND=='wood' and blades(G,77,5,-1.45,-1.12,.24,'blade',lambda px,y:noise1(px)>.1)
    if o: front.append(o)
    tick('grass')
    mid=[]
    if NAT: NN=__import__('nature3' if f=='stage1_forest' else 'wild3');mid=NN.dress(G,d,back,front,i-off//CW)
    # 飾り：絵には写さず、影と灯ろうの光だけを地面に落とす
    sh=[];cache={}
    for p in d['props']:
        t=p['t'];
        if not(G.x0-60<p['x']<G.x0+G.w+60): continue
        t={'':'sign_wood' if p['n'].startswith('Sign') else ''}.get(t,t);y=p['y']+(p['h']/2 if p['h'] else 0);z=G.at(p['x'],0,y-20)
        if z is None: continue
        loc=V((p['x']-G.x0)/S,.0,z)
        bk=NAT and t in NN.BAKE and z>G.at(p['x'],0)-1 if NAT else False
        if bk: continue
        if t=='road_lantern': light_pt(loc+V(0,-.1,1.5),75,(1,.50,.17),.2)
        if t=='bonfire': light_pt(loc+V(0,-.3,.8),260,(1,.42,.12),.3)
        if t in('torch','candle'): light_pt(loc+V(0,-.3,1.),45,(1,.48,.15),.2)
        if (not NAT or z>G.at(p['x'],0)-1) and 'b_'+t in P3.__dict__ and t not in('candle','road_log'):
            o=link(P3.__dict__['b_'+t](random.Random(sum(map(ord,t)))));put(o,loc+V(0,DY.get(t,1.3),.14),None,p['sx']);sh.append(o)
    tick('parts');NN.light(KIND,spp) if f!='stage1_forest' else setup(spp,11.,.95,.62,.16,(.62,1.,.42)) if NAT else setup(spp)
    H=G.h*2;res=[];cx,cy=-MG*2+0,0
    for o in sh: o.visible_camera=False
    for o in front: o.hide_render=True
    U=300 if NAT and KIND=="wood" else 40;
    for o in mid: o.hide_render=True
    Hh=H+U*2;b=shoot(f'gb{i}',CW*2,Hh,-MG*2,U*2)                                         # 上に40ドットの よゆう
    tick('render');
    for o in back: o.visible_camera=False
    for o in front: o.hide_render=False
    cv=KIND=='cave'                                                             # 洞窟は 奥の1枚だけ（もや・手前の草・遠くの木は無い）
    if NAT and not cv:
        dz=depth(f'gd{i}',CW*2,Hh,-MG*2,U*2,1.5,9.5)[...,None]
        for o in back: o.visible_camera=True;o.is_holdout=True
    fr=Image.new('RGBA',(CW*2,Hh)) if cv else shoot(f'gf{i}',CW*2,Hh,-MG*2,U*2);b=grade(b,1.15,.03,outline=False)
    if NAT and not cv: q=np.asarray(b).astype(float);h=dz*(.46 if KIND=='wood' else 0);q[...,:3]=q[...,:3]*(1-h)+np.array([176,112,104] if f=='stage1_forest' else [74,84,120])*h;b=Image.fromarray(q.astype('uint8'),'RGBA')
    fr=grade(fr,1.15,.0,outline=False)
    if NAT and not cv:
        for o in front: o.hide_render=True
        for o in back+front: o.is_holdout=False;o.visible_camera=False
        for o in mid: o.hide_render=False
        for o in back: o.hide_render=True
        wx=np.array([was(off+x0+q/2) for q in range(CW*2)]);yd=(0 if f!='stage1_forest' else 1)*(np.clip((wx-6000)/420,0,1)*np.clip((8760-wx)/300,0,1))[None,:,None]                  # 集団墓地の 遠い木は くらい
        md=grade(shoot(f'gm{i}',CW*2,Hh,-MG*2,U*2),1.15,.03,outline=False);q=np.asarray(md).astype(float);FC=([98,88,122],[146,112,118]) if f=='stage1_forest' else ([44,52,86],[70,80,112]);v=np.clip((np.arange(Hh)/Hh)/max(.05,(U*2+120)/Hh),0,1)[:,None,None];q[...,:3]=q[...,:3]*.30+((np.array(FC[0])*(1-v)+np.array(FC[1])*v)*(1-yd)+(np.array([46,46,70])*(1-v)+np.array([72,64,86])*v)*yd)*.70;md=Image.fromarray(q.astype('uint8'),'RGBA')
        md.alpha_composite(b);b=md
    a=np.asarray(b).astype(float);yy=np.clip(np.arange(Hh)//2-U,0,G.h-1);col=slice(MG,MG+CW);dep=nd.gaussian_filter(np.maximum(G.sdf,0),5)[yy][:,col].repeat(2,1);k=np.interp(dep,[0,.9,2.2,3.6,4.6],[1,.9,.5,.14,0])[...,None]
    a[...,:3]=a[...,:3]*k+np.array([9,7,10])*(1-k)
    sol=G.mask[yy][:,col].repeat(2,1);sol[:U*2]=0;ab=nd.distance_transform_edt(~sol)/2;cave=np.clip(1-G.ind[yy][:,col].repeat(2,1),0,1);z=(np.clip((ab-5)/24,0,1)*(.0 if NAT else .26)*(1-cave))[...,None];a[...,:3]=a[...,:3]*(1-z)+np.array([196,118,104])*z      # 奥は夕もやに かすむ
    fr=np.asarray(fr).copy();fr[...,3]=fr[...,3]*(dep<1.2)                      # 手前の草が 断面の下に落ちたぶんを消す
    g=a.copy();g[...,3]*=sol;g[sol&(a[...,3]<250)]=[9,7,10,255];a[...,3]*=~sol;res={}
    for n,q in(('b',a),('g',g),('f',np.asarray(fr).astype(float))):                         # b＝線より上（奥の草地・がけの でこぼこ）、g＝線より下（土）、f＝手前の草
        m=q[...,3]>20
        if not m.any(): continue
        r=np.where(m.any(1))[0];c=np.where(m.any(0))[0];y0,y1,X0,X1=r[0]//2*2,min(Hh,r[-1]//2*2+2),c[0]//2*2,c[-1]//2*2+2;im=Image.fromarray(q[y0:y1,X0:X1].astype('uint8'),'RGBA');im.save(f'{OUT}/g3{"n" if NAT else ""}{n}{i}.png');res[n]=[int(off+x0+X0//2),int(G.top-U+y0//2)];nm=f'ground3d/{f}_{n}{i}'
        if not dry: os.makedirs(os.path.join(hd.R,'assets',os.path.dirname(nm)),exist_ok=True);hd.save(im,nm,quality=88)
    res['end']=int(G.top+G.h);print(i,res,flush=True)
    if not dry: json.dump(res,open(os.path.join(hd.R,f'assets/ground3d/{f}_{i}.json'),'w'))
def noise1(x): return math.sin(x*.021)+math.sin(x*.057+2)*.6
if __name__=='__main__': run(sys.argv[1],int(sys.argv[2]),'dry' in sys.argv,int(os.environ.get('SPP','20')))
