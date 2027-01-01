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
