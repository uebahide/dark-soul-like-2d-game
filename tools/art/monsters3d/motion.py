"""自然な動きの道具：人の動きの記録（moves.ual）を、体の大きさのちがう敵の関節に写す。キーの間を なめらかな曲線でつなぎ、体の部分ごとに時間をずらす"""
from m3 import *
import moves
from moves import bend,mixS,turnS,warp,ual
def ikleg(hp,tg,a,b,x):
    d=tg-hp;L=np.linalg.norm(d);mx=(a+b)*.995
    if L>mx: tg=hp+d/L*mx
    return K.ik(hp,tg,a,b,norm(x)*1.)
def retarget(S,h,x=0.,k=None,spread=1.,drop=0.,low=0.):
    """S＝記録の関節 → 敵の体（h＝骨の長さの表）。足首の場所を守って、ひざは計算し直す（足がすべらない）"""
    J={};sc=(h['th']+h['sh'])/(np.linalg.norm(S['knL'][0]-S['thL'][0])+np.linalg.norm(S['anL'][0]-S['knL'][0])) if k is None else k
    Rp,Rc=S['pel'][1],S['ch'][1];tk=h['to']/.5;p0=S['pel'][0];hip=(S['thL'][0]+S['thR'][0])/2;pel=V(p0[0]*sc+x,p0[1]*sc,hip[2]*sc+.03-drop+(h['an']-.085)*.5);pel[2]=max(pel[2],low);J['pel'],J['Rp'],J['Rc']=pel,Rp,Rc
    for s,sg in(('R',-1),('L',1)):
        hp=pel+Rp@V(0,sg*h['hw'],-.03);a=S['an'+s][0];tg=V(a[0]*sc+x,a[1]*sc*spread+sg*(h['hw']-.095),max(h['an'],(a[2]-.09)*sc+h['an']));kx=S['th'+s][1]@V(1,0,0);kn,an=ikleg(hp,tg,h['th'],h['sh'],kx);J['leg'+s]=(hp,kn,an,S['an'+s][1]);J['legx'+s]=norm(kx);J['shinx'+s]=norm(S['kn'+s][1]@V(1,0,0))
    C=pel+Rp@V(0,0,.13)+(Rp@V(0,0,.01)+Rc@V(0,0,.01));J['C']=C
    for s,sg in(('R',-1),('L',1)):
        sh=C+Rc@V((Rc.T@(S['sh'+s][0]-S['ch'][0]))[0]*.7,sg*h['sw'],.345*tk+max(-.03,min(.05,(Rc.T@(S['sh'+s][0]-S['ch'][0]))[2]-.14)));e=sh+norm(S['el'+s][0]-S['sh'+s][0])*h['ua'];H=e+norm(S['ha'+s][0]-S['el'+s][0])*h['fa'];J['arm'+s]=(sh,e,H);J['hf'+s]=S['f'+s][0]
    R=S['hd'][1];q=R@V(1,0,0);q=norm(V(q[0],q[1],0));F=np.stack([q,np.cross(V(0,0,1),q),V(0,0,1)],1);U_,_,W=np.linalg.svd(R*.5+F*.5);J['Rh']=U_@W;J['neck']=C+Rc@V(0,0,.47*tk)
    f,w=S['fR'][0],S['wR'][0];J['sdir']=norm(w+f*.22);J['sedge']=norm(f-J['sdir']*(f@J['sdir']));J['shn']=V(0,1,0);J['shup']=V(0,0,1);return J
def spline(keys,t,lag=None):
    """keys＝[(秒, {数字})…]。行きすぎない なめらかな曲線（単調3次）。lag＝{名前:遅れる秒}"""
    o={};T=[k[0] for k in keys];n=len(keys)
    for c in {c for _,d in keys for c in d}:
        y=[d.get(c,0) for _,d in keys];tt=t-(lag or {}).get(c,0);tt=min(max(tt,T[0]),T[-1]);i=min(max(np.searchsorted(T,tt,'right')-1,0),n-2);d=[(y[j+1]-y[j])/(T[j+1]-T[j]) for j in range(n-1)]
        m=[d[0]*0]+[0 if d[j-1]*d[j]<=0 else 2*d[j-1]*d[j]/(d[j-1]+d[j]) for j in range(1,n-1)]+[0];l=T[i+1]-T[i];u=(tt-T[i])/l;o[c]=(2*u**3-3*u*u+1)*y[i]+(u**3-2*u*u+u)*l*m[i]+(-2*u**3+3*u*u)*y[i+1]+(u**3-u*u)*l*m[i+1]
    return o

def mixJ(A,B,u):
    """関節どうしを まぜる（前の絵の数字の姿勢 ⇔ 記録の姿勢）"""
    if u<=0: return A
    if u>=1: return B
    def m(a,b):
        if isinstance(a,tuple): return tuple(m(x,y) for x,y in zip(a,b))
        if a is None: return b
        r=a*(1-u)+b*u
        if r.ndim==2: U_,_,W=np.linalg.svd(r);return U_@W
        return r
    return {k:(m(A[k],B[k]) if k in A and k in B else A.get(k,B.get(k))) for k in set(A)|set(B)}
def smooth(P,n=5):
    """光のすじの がたつきを なくす"""
    P=np.array(P,float);Q=np.concatenate([P[:1]]*n+[P]+[P[-1:]]*n);return [tuple(map(tuple,Q[i:i+2*n+1].mean(0))) for i in range(len(P))]
def land(H_,w,L,r=.03,lo=.05):
    """武器の先が 地面にもぐらないように、向きをなおす"""
    w=norm(w);z=H_[2]-r+w[2]*L
    if z>=lo: return w
    t=max(-1,min(1,(lo-H_[2]+r)/L));h=norm(V(w[0],w[1],0) if abs(w[0])+abs(w[1])>.05 else V(1,0,0));return h*math.sqrt(1-t*t)+V(0,0,t)
_M=np.diag([1.,-1.,1.])
def mir(S):
    """左右を入れかえる（右手で投げる動きを、左手で投げる動きに）"""
    o={}
    for k,(p,R) in S.items(): o[k[:-1]+{'L':'R','R':'L'}[k[-1]] if k[-1] in 'LR' else k]=(_M@p,None if R is None else _M@R@_M)
    return o
bl=lambda t,a,b:ss((t-a)/(b-a))
def loop(n,fps,f):
    """くり返す動き。f(0〜1)→コマの数字"""
    return (fps,1,[f(i/n) for i in range(n)])
def once(T,fps,f):
    """1回の動き。f(秒)→コマの数字。T＝長さ（秒）"""
    return (fps,0,[f(i/fps) for i in range(int(round(T*fps)))])
def flow(ps,k=2,loop=False,lead=None):
    """手で決めたポーズの間を、行きすぎない なめらかな曲線でつなぐ（fill の代わり。コマの時刻は同じ）。
    lead＝{数字の名前:先に動くぶん（元のコマで数えて）}。腰と胸を先に、頭と布を後に動かすと自然になる"""
    L=dict(lean=.35,tw=.35,x=.2,lF=.25,kF=.25,lB=.25,kB=.25,loF=.25,loB=.25,h=.3,skr=-.35,hy=-.35,jaw=-.1,aB=-.2,eB=-.3);L.update(lead or {});n=len(ps);o=[]
    num=lambda v:isinstance(v,(int,float)) and not isinstance(v,bool)
    for i in range(n if loop else n):
        for j in range(k):
            u=i+j/k;q=dict(mixq(ps[i],ps[(i+1)%n if loop else min(i+1,n-1)],j/k))
            for c,v in list(q.items()):
                if not all(num(p.get(c,0)) for p in ps): continue
                y=[p.get(c,v if num(v) else 0) for p in ps];t=u+L.get(c,0)
                if loop: a=int(math.floor(t));f=t-a;Y=lambda m:y[m%n]
                else: t=min(max(t,0),n-1);a=min(int(t),n-2) if n>1 else 0;f=t-a;Y=lambda m:y[min(max(m,0),n-1)]
                d0,d1,d2=Y(a)-Y(a-1),Y(a+1)-Y(a),Y(a+2)-Y(a+1);m=lambda p,q_:0 if p*q_<=0 else 2*p*q_/(p+q_);m0,m1=m(d0,d1),m(d1,d2);q[c]=(2*f**3-3*f*f+1)*Y(a)+(f**3-2*f*f+f)*m0+(-2*f**3+3*f*f)*Y(a+1)+(f**3-f*f)*m1
            o.append(q)
    return o
def arms_from(J,A,w=1.,sw=0.):
    """腕と武器は A の姿勢のまま、体は J にする。胸を基準に移すので、体のゆれに ついてくる。sw＝腕の前後のゆれ（m）"""
    J=dict(J);R=J['Rc']@A['Rc'].T
    for s,g in(('R',1),('L',-1)):
        a=J['arm'+s];b=A['arm'+s];S=a[0];e=S+R@(b[1]-b[0]);H=S+R@(b[2]-b[0])+V(sw*g,0,0);n=e-S;L1,L2=np.linalg.norm(b[1]-b[0]),np.linalg.norm(b[2]-b[1]);e,H=K.ik(S,H,L1,L2,n);m=lambda x,y:x*(1-w)+y*w
        J['arm'+s]=(S,m(a[1],e),m(a[2],H));J['hf'+s]=norm(m(J['hf'+s],R@A['hf'+s]))
    J['sdir']=norm(J['sdir']*(1-w)+R@A['sdir']*w);return J
def raise_(J,z):
    """体ぜんたいを持ち上げる（とびあがり）"""
    J=dict(J);v=V(0,0,z)
    for a in('pel','C','neck'): J[a]=J[a]+v
    for s in'LR': J['leg'+s]=tuple(p+v for p in J['leg'+s][:3])+(J['leg'+s][3],);J['arm'+s]=tuple(p+v for p in J['arm'+s])
    return J
def gait(u,h,clip='Walk_Loop',lean=0.,drop=.02,stride=1.,tw=0.,spread=1.,low=0.,T=1.3333):
    """歩き（人の記録）。u＝0〜1"""
    return retarget(moves.style(ual(clip,(u%1)*T,True)[0],lean,drop,stride,tw*math.sin(u*6.283)),h,spread=spread,low=low)
STEP=('str','ar','held','n','low','hook','only','back','head','eye','lo')
LEAD=dict(lean=.05,tw=.05,x=.03,lF=.03,kF=.03,lB=.03,kB=.03,skr=-.04,hy=-.04)
def line(keys,t,lead=LEAD):
    """手で決めたポーズ [(秒,数字の表)…] を、なめらかな曲線でつなぐ。体のひねりは先に、頭は後に動く。矢を持つ・糸など「あるか無いか」の数字は そのまま切りかわる"""
    i=max(j for j,(a,_) in enumerate(keys) if a<=t+1e-6) if t>=keys[0][0] else 0;j=min(i+1,len(keys)-1);d=keys[j][0]-keys[i][0];q=dict(mixq(keys[i][1],keys[j][1],min(1,(t-keys[i][0])/d) if d>0 else 0))
    for c in STEP:
        if c in keys[i][1]: q[c]=keys[i][1][c]
        else: q.pop(c,None)
    nm=[c for c in q if c not in STEP and all(isinstance(k.get(c,0),(int,float)) for _,k in keys)];K_=[(a,{c:k.get(c,0) for c in nm}) for a,k in keys];q.update(spline(K_,t,{c:-v for c,v in lead.items()}));return q
def legs_from(J,g):
    """足と腰の高さだけ、記録の歩き g からもらう"""
    J=raise_(J,g['pel'][2]-J['pel'][2]);v=(J['pel']-g['pel'])*V(1,1,0)
    for s in'LR': a=g['leg'+s];J['leg'+s]=tuple(p+v for p in a[:3])+(a[3],);J['legx'+s]=g['legx'+s];J['shinx'+s]=g['shinx'+s]
    return J

# ---- 体の形を選ばない道具（足が何本でも、数字の組でも使える） ----
def flat_(q):
    """(x,y) や ((x,y),…) を、f.0.1 のような名前の 1つずつの数字にばらす"""
    o={}
    def w(n,v):
        if isinstance(v,(tuple,list)): [w(n+'.%d'%i,x) for i,x in enumerate(v)]
        else: o[n]=v
    for k,v in q.items(): w(k,v)
    return o
def unflat(o):
    t={}
    for k,v in o.items():
        d=t;p=k.split('.')
        for a in p[:-1]: d=d.setdefault(a,{})
        d[p[-1]]=v
    f=lambda d:tuple(f(d[str(i)]) for i in range(len(d))) if isinstance(d,dict) else d
    return {k:f(v) for k,v in t.items()}
def _lg(n,lag): return max(((len(k),v) for k,v in lag.items() if n==k or n.startswith(k+'.')),default=(0,0))[1]
def gline(keys,t,lag={},step=()):
    """keys＝[(秒, コマの数字)…]。lag＝{名前:遅れる秒}（先に動くものは −）。step＝切りかわるだけの数字"""
    ks=[(a,flat_(q)) for a,q in keys];T=[a for a,_ in ks];t=min(max(t,T[0]),T[-1]);i=max(j for j,a in enumerate(T) if a<=t+1e-6)
    sp=[c for c in ks[0][1] if c.split('.')[0] in step];o=spline([(a,{c:v for c,v in q.items() if c not in sp}) for a,q in ks],t,{c:_lg(c,lag)*min(1,(T[-1]-t)/.12) for c in ks[0][1]})
    o.update({c:ks[i][1][c] for c in sp});return unflat(o)
def gloop(ps,n,fps,lag={},step=()):
    """くり返すポーズを、輪のようにつないだ曲線で n コマに。lag は1周を1とした遅れ"""
    m=len(ps);ks=[((i-m)/m,ps[i%m]) for i in range(3*m+1)];return (fps,1,[gline(ks,i/n,lag,step) for i in range(n)])
def tl(T,fps,keys,lag={},step=(),add=None):
    """1回の動き（秒とポーズの表から）。add(t,q)＝ふるえなどを足す"""
    def f(t): q=gline(keys,t,lag,step);return add(t,q) or q if add else q
    return once(T,fps,f)
