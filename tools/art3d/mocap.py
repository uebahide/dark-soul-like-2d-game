# 動きの記録（glb / bvh）を読んで、関節の位置と向きを「x＝前、y＝左、z＝上」で返す
import json,struct,numpy as np,os
import os
D=os.environ.get("MOCAP_DIR",os.path.join(os.path.dirname(os.path.abspath(__file__)),"mo"))+"/"      # 動きのデータの場所（ual1.glb・ual2.glb・cmu/*.bvh）
def q2m(q):
    x,y,z,w=q/np.linalg.norm(q); return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
def slerp(a,b,u):
    d=a@b
    if d<0:b,d=-b,-d
    if d>.9995: r=a+(b-a)*u
    else: t=np.arccos(d); r=(np.sin((1-u)*t)*a+np.sin(u*t)*b)/np.sin(t)
    return r/np.linalg.norm(r)
PM=np.array([[0,0,1.],[1,0,0],[0,1,0]])      # glTF/bvh（y上・z前）→ x前・y左・z上
class Glb:
    def __init__(s,f):
        b=open(D+f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=j=json.loads(b[20:20+n]); s.bin=b[28+n:]; s.N=j['nodes']; s.par={c:i for i,x in enumerate(s.N) for c in x.get('children',[])}
        s.id={x['name']:i for i,x in enumerate(s.N)}; s.an={a['name']:a for a in j['animations']}; s.cache={}
        s.order=[]; 
        def w(i):
            s.order.append(i); [w(c) for c in s.N[i].get('children',[])]
        for r in j['scenes'][0]['nodes']: w(r)
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; k={'SCALAR':1,'VEC3':3,'VEC4':4}[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); assert a['componentType']==5126
        return np.frombuffer(s.bin,np.float32,a['count']*k,o).reshape(-1,k).astype(float)
    def clip(s,name):
        if name not in s.cache:
            a=s.an[name]; ch={}
            for c in a['channels']:
                sm=a['samplers'][c['sampler']]; ch[(c['target']['node'],c['target']['path'])]=(s.acc(sm['input'])[:,0],s.acc(sm['output']),sm.get('interpolation','LINEAR'))
            s.cache[name]=(ch,max(v[0][-1] for v in ch.values()))
        return s.cache[name]
    def pose(s,name,t):
        ch,T=s.clip(name); W={}
        for i in s.order:
            x=s.N[i]; v={}
            for p,df in (('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])):
                if (i,p) in ch:
                    tt,o,m=ch[(i,p)]
                    if m=='CUBICSPLINE': o=o[1::3]
                    k=min(max(np.searchsorted(tt,t,'right')-1,0),len(tt)-1); k2=min(k+1,len(tt)-1); u=0 if k2==k or m=='STEP' else min(1,max(0,(t-tt[k])/(tt[k2]-tt[k])))
                    v[p]=slerp(o[k],o[k2],u) if p=='rotation' else o[k]+(o[k2]-o[k])*u
                else: v[p]=np.array(x.get(p,df),float)
            M=np.eye(4); M[:3,:3]=q2m(v['rotation'])*v['scale']; M[:3,3]=v['translation']; W[i]=W[s.par[i]]@M if i in s.par else M
        out={}
        for n,i in s.id.items():
            R=W[i][:3,:3]; R=R/np.linalg.norm(R,axis=0); out[n]=(PM@W[i][:3,3],PM@R)
        return out
def rx(a,k):
    c,s=np.cos(a),np.sin(a); return np.array([[[1,0,0],[0,c,-s],[0,s,c]],[[c,0,s],[0,1,0],[-s,0,c]],[[c,-s,0],[s,c,0],[0,0,1]]][k],float)
class Bvh:
    def __init__(s,f):
        L=open(D+'cmu/'+f).read().split('\n'); st=[]; s.J=[]; i=0
        while not L[i].strip().startswith('MOTION'):
            w=L[i].split(); i+=1
            if not w: continue
            if w[0] in('ROOT','JOINT'): s.J.append([w[1],st[-1] if st else -1,None,[]]); cur=len(s.J)-1
            elif w[0]=='End': cur=-9
            elif w[0]=='{': st.append(cur)
            elif w[0]=='}': st.pop()
            elif w[0]=='OFFSET' and st[-1]>=0: s.J[st[-1]][2]=np.array(w[1:4],float)
            elif w[0]=='CHANNELS': s.J[st[-1]][3]=w[2:]
        s.n=int(L[i+1].split()[1]); s.dt=float(L[i+2].split()[2]); s.M=np.array([[float(x) for x in l.split()] for l in L[i+3:i+3+s.n]])
    def fk(s,f):
        m=None if f is None else s.M[min(f,s.n-1)]; k=0; W=[]; out={}
        for n,p,o,c in s.J:
            t=o.copy(); R=np.eye(3)
            for x in c:
                v=0 if m is None else m[k]; k+=1
                if x.endswith('position'):
                    if p<0: t['XYZ'.index(x[0])]=v
                else: R=R@rx(np.radians(v),'XYZ'.index(x[0]))
            if p>=0: P,Q=W[p]; t=P+Q@t; R=Q@R
            W.append((t,R)); out[n]=(PM@t,PM@R@PM.T)
        return out
