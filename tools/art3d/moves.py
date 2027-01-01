# 動きの3案：1＝剣の達人（UAL）、2＝重い騎士（UAL を作り変え）、3＝本物の人の記録（CMU）
import numpy as np, math
import knight as K
from mocap import *
V=K.V; norm=K.norm
G1,G2=Glb('ual1.glb'),Glb('ual2.glb'); REST=G1.pose('A_TPose',0); ss=lambda u:(lambda u:u*u*(3-2*u))(min(1,max(0,u)))
BN=dict(pel='pelvis',ch='spine_03',hd='Head')
for s,t in(('L','_l'),('R','_r')): BN.update({'th'+s:'thigh'+t,'kn'+s:'calf'+t,'an'+s:'foot'+t,'ba'+s:'ball'+t,'cl'+s:'clavicle'+t,'sh'+s:'upperarm'+t,'el'+s:'lowerarm'+t,'ha'+s:'hand'+t})
def ual(name,t,loop=False):
    g=G1 if name in G1.an else G2; T=g.clip(name)[1]; t=t%T if loop else min(max(t,0),T); p=g.pose(name,t); r=p['root'][0]; S={}
    for k,n in BN.items(): S[k]=(p[n][0]-r*V(1,1,0),p[n][1]@REST[n][1].T)
    for s,q in(('L','_l'),('R','_r')):
        h=p['hand'+q][0]; f=norm(p['middle_01'+q][0]-h); w=norm(p['index_01'+q][0]-p['pinky_01'+q][0]); S['f'+s]=(f,None); S['w'+s]=(norm(w-f*(w@f)),None)
    return S,r
CN=dict(pel='Hips',ch='Spine1',hd='Head')
for s,t in(('L','Left'),('R','Right')): CN.update({'th'+s:t+'UpLeg','kn'+s:t+'Leg','an'+s:t+'Foot','ba'+s:t+'ToeBase','cl'+s:t+'Shoulder','sh'+s:t+'Arm','el'+s:t+'ForeArm','ha'+s:t+'Hand'})
BV={}
def cmu(f,fr,yaw=None,ref=None,floor=None):
    """ref＝この位置を原点にする。yaw＝体の向き（度）を正面へもどす"""
    if f not in BV: BV[f]=Bvh(f+'.bvh')
    B=BV[f]; i=int(fr); u=fr-i; a,b=B.fk(i),B.fk(i+1); SC=.0565; Y=K.Rz(-yaw); S={}
    for k,n in CN.items():
        R=a[n][1]*(1-u)+b[n][1]*u; U,_,W=np.linalg.svd(R); p=a[n][0]*(1-u)+b[n][0]*u; S[k]=(Y@((p-ref)*SC)+V(0,0,-floor*SC),Y@U@W)
    # CMU の体はすこし細い：胸の位置と肩を、よろいに合わせる
    for s,sg in(('L',1),('R',-1)):
        R=S['ha'+s][1]; S['f'+s]=(R@V(0,sg,0),None); S['w'+s]=(R@V(1,0,0),None)
        for k in('sh','el','ha'): S[k+s]=(S[k+s][0]+S['ch'][1]@V(0,sg*.02,0),S[k+s][1])
    S['ch']=(S['ch'][0]+S['ch'][1]@V(0,0,-.02),S['ch'][1]); S['hd']=(S['hd'][0]+S['ch'][1]@V(0,0,.02),S['hd'][1])
    return S
def mixS(A,B,u):
    o={}
    for k in A:
        p=A[k][0]*(1-u)+B[k][0]*u; R=None
        if A[k][1] is not None: U,_,W=np.linalg.svd(A[k][1]*(1-u)+B[k][1]*u); R=U@W
        else: p=norm(p)
        o[k]=(p,R)
    for k in('extra',):pass
    return o
def turnS(S,yaw,c=None):
    R=K.Rz(yaw); c=S['pel'][0]*V(1,1,0) if c is None else c
    return {k:((R@(p-c)+c) if Q is not None else R@p, None if Q is None else R@Q) for k,(p,Q) in S.items()}
def bend(S,lean=0,twist=0,drop=0,head=0):
    """腰から上を、前へたおす・ひねる（背骨で少しずつ）"""
    o=dict(S); c=S['pel'][0]+V(0,0,.08); 
    up=[k for k in S if k[:2] in('ch','hd','cl','sh','el','ha')]+[a+s for a in'fw' for s in'LR']
    R=S['pel'][1]@K.Rz(twist)@K.Ry(lean)@S['pel'][1].T
    for k in up: p,Q=S[k]; o[k]=(R@(p-c)+c,R@Q) if Q is not None else (R@p,None)
    if head: p,Q=o['hd']; o['hd']=(p,K.Rz(head)@Q)
    return o
def arm(S,s,target,w,wr,f,pole):
    """手を target（胸から見た位置）へ。剣や盾の向き wr、指の向き f も胸から見て決める"""
    Rc=S['ch'][1]; o=dict(S); sh=S['sh'+s][0]; C=S['ch'][0]-Rc@V(0,0,.205); t=S['ha'+s][0]*(1-w)+(C+Rc@target)*w
    e,h=K.ik(sh,t,.28,.27,Rc@pole); o['el'+s]=(e,S['el'+s][1]); o['ha'+s]=(h,S['ha'+s][1])
    o['w'+s]=(norm(S['w'+s][0]*(1-w)+Rc@norm(wr)*w),None); o['f'+s]=(norm(S['f'+s][0]*(1-w)+Rc@norm(f)*w),None); return o
def carry(S,sw,amp=1):
    """走るとき：剣は低く うしろへ流し、盾は体の前"""
    c=-sw
    S=arm(S,'R',V(-.06-.19*c*amp,-.34+.03*c,-.04+.05*abs(c)),.92,V(-.62-.12*c,-.16,-.62+.12*c),V(.30,-.05,-.9),V(-.8,-.5,-.5))
    return arm(S,'L',V(.22+.13*c*amp,.17-.02*c,.16+.04*c),.9,V(.10,-.1,1),V(.75,-.55,.1),V(-.7,.8,-.5))
def front(S,sw,kind,amp=1,w=.92):
    """剣を体の前にかまえる（順手）。kind 1＝中段（切っ先を前ななめ上）、2＝立てて肩口に、3＝突きのかまえ（切っ先を前へ）
    剣の向きは「進む向き」から決める（体が前にたおれても ねじれても、切っ先は ふらつかない）"""
    c=-sw*amp; a=abs(c); R=S['ch'][1].T; d=lambda v,p=0: R@(K.Ry(-p)@norm(V(*v)))
    if kind==1: return arm(S,'R',V(.29+.03*c,-.20,-.03+.02*a),w,d((.74,.0,.67),3*c),d((.85,.05,-.50)),V(-.3,-.8,-.5))
    if kind==2: return arm(S,'R',V(.21+.03*c,-.27,.08+.02*a),w,d((.22,.0,.975),3*c),d((.80,.10,.20)),V(-.4,-.8,-.5))
    return arm(S,'R',V(.02+.03*c,-.31,.03+.01*a),w,d((.99,.0,.12),2*c),d((.72,.0,-.69)),V(-.7,-.6,-.2))
def shield_front(S,sw,low=False):
    c=-sw
    if low: return arm(S,'L',V(.31+.04*c,.09,.27+.03*c),.95,V(.18,.05,1),V(.30,-.95,.0),V(-.3,.9,-.6))
    return arm(S,'L',V(.23+.12*c,.17-.02*c,.17+.04*c),.85,V(.12,-.1,1),V(.75,-.55,.1),V(-.7,.8,-.5))
def run_ual(name,ph):
    S,_=ual(name,ph*G1.clip(name)[1],True); 
    d=[ual(name,x/8*G1.clip(name)[1],True)[0] for x in range(8)] if name not in RM else None
    if d: q=[(x['haR'][0]-x['pel'][0])[0] for x in d]; RM[name]=(np.mean(q),(max(q)-min(q))/2)
    m,a=RM[name]; sw=((S['haR'][0]-S['pel'][0])[0]-m)/a; return S,max(-1,min(1,sw))
RM={}
L0,L1=13,99
def run_cmu(ph):
    f='35_22'; 
    if f not in BV: BV[f]=Bvh(f+'.bvh')
    B=BV[f]
    if 'cmu' not in RM:
        Q=lambda i:{k:B.fk(i)[CN[k]][0]-B.fk(i)['Hips'][0] for k in('anL','anR','knL','knR','haL','haR')}; a=Q(L0); best=min(range(L0+70,L0+105),key=lambda i:sum(np.linalg.norm(a[k]-Q(i)[k]) for k in a)); fl=min(B.fk(i)[k][0][2] for i in range(L0,best,3) for k in('LeftToeBase','RightToeBase')); RM['cmu']=(best-L0,fl)
    N,fl=RM['cmu']; ph%=1; x=L0+ph*N
    def g(x):
        h=B.fk(int(x))['Hips'][0]; h2=B.fk(int(x)+1)['Hips'][0]; h=h+(h2-h)*(x-int(x)); return cmu(f,x,YAW[f],h*V(1,1,0)+V(0,0,0),fl)
    d0=B.fk(L0)['Hips'][0]; d1=B.fk(L0+N)['Hips'][0]; YAW[f]=math.degrees(math.atan2((d1-d0)[1],(d1-d0)[0])); S=g(x)
    if ph>.85: S=mixS(S,g(x-N),ss((ph-.85)/.15)*1.0) if x-N>=1 else S
    return S,max(-1,min(1,((S['haR'][0]-S['pel'][0])[0]-.12)/.16))
YAW={}
def sword_cmu(t,a=1755,b=2130,rate=1.35):
    f='02_07'
    if f not in BV: BV[f]=Bvh(f+'.bvh')
    B=BV[f]
    if f not in YAW:
        r=B.fk(a); x=r['Hips'][1]@V(1,0,0); YAW[f]=math.degrees(math.atan2(x[1],x[0])); RM[f]=(r['Hips'][0]*V(1,1,0),min(B.fk(i)[k][0][2] for i in range(a,b,20) for k in('LeftToeBase','RightToeBase')))
    return cmu(f,min(b,a+t*120*rate),YAW[f]+34,*RM[f])
# ---- 案ごとの流れ ----
def warp(keys,t):
    """本当の時刻 → 動きの時刻（ためは長く、ふりは速く、当たりで一瞬とまる）"""
    for (a,x),(b,y) in zip(keys,keys[1:]):
        if t<=b: return x+(y-x)*(t-a)/(b-a)
    return keys[-1][1]
H=[(0,0),(.34,.30),(.42,.46),(.50,.50),(1,1)]
class Plan:
    def __init__(s,n):
        s.n=n; s.idle=('Idle_Shield_Loop' if n<3 else None); s.cyc={1:.82,2:.92,3:.72}[n]; s.turn={1:.34,2:.46,3:.42}[n]
        s.cl=G2.clip('Sword_Regular_Combo')[1] if n==1 else G2.clip('Sword_Heavy_Combo')[1] if n==2 else 375/120/1.35
        s.rate={1:1.15,2:1.12,3:1}[n]; s.comb=s.cl/s.rate; r=2*s.cyc
        s.SEQ=[('idle',.7),('runR',r),('turn',s.turn),('runL',r),('back',s.turn),('comb',s.comb),('idle',.5)]; s.TOTAL=sum(x[1] for x in s.SEQ)
    def still(s,t):
        if s.n<3: S,_=ual(s.idle,t,True); return S if s.n==1 else bend(S,3+1.2*math.sin(t*2.6))
        return sword_cmu(0)
    def run(s,ph):
        if s.n==1: S,sw=run_ual('Sprint_Loop' if False else 'Jog_Fwd_Loop',ph); S=carry(S,sw)
        elif s.n==2: S,sw=run_ual('Jog_Fwd_Loop',ph); S=bend(carry(S,sw,.75),7+2.5*math.cos(4*math.pi*ph),-5*sw)
        else: S,sw=run_cmu(ph); S=carry(S,sw)
        return S
    def raw(s,n,t):
        """(姿勢, 前へ動いたぶん m)"""
        if n=='idle': return s.still(t),0
        if n=='runR': return s.run(t/s.cyc),0
        if n=='runL': return turnS(s.run(t/s.cyc),-180),0
        if n in('turn','back'):
            u=min(1,t/s.turn); e=ss(u); a=s.run(t/s.cyc*1.15+2); b=s.still(0); S=mixS(a,b,.45+.35*math.sin(math.pi*u)); k=math.sin(math.pi*u); sg=-1 if n=='turn' else 1
            S=bend(S,6*k,sg*26*k,0,sg*26*k); return turnS(S,(-180*e) if n=='turn' else -180+180*e),0
        if n=='comb':
            if s.n==3: return sword_cmu(t),0
            S,r=ual('Sword_Regular_Combo' if s.n==1 else 'Sword_Heavy_Combo',t*s.rate); return S,r[0]
    def at(s,T):
        a=0
        for i,(n,d) in enumerate(s.SEQ):
            if T<a+d or i==len(s.SEQ)-1:
                t=max(0,T-a); S,x=s.raw(n,t); pn,pd=s.SEQ[i-1]; B=.14
                if i>0 and t<B and pn!=n:
                    q,_=s.raw(pn,pd+(t if pn.startswith('run') else 0)); S=mixS(q,S,ss(t/B))
                if n=='idle' and i: x=s.raw('comb',s.comb)[1]
                return S,x,n
            a+=d
def toJ(S,T):
    """関節 → よろいの部品を置くための数字"""
    J={'t':T}; J['pel']=S['pel'][0]+V(0,0,.03); J['Rp']=S['pel'][1]; Rc=S['ch'][1]; J['Rc']=Rc; J['C']=S['ch'][0]-Rc@V(.0,0,.205)
    for s,sg in(('L',1),('R',-1)):
        J['leg'+s]=(S['th'+s][0],S['kn'+s][0],S['an'+s][0],S['an'+s][1]); J['legx'+s]=S['th'+s][1]@V(1,0,0); J['shinx'+s]=S['kn'+s][1]@V(1,0,0); J['toe'+s]=(S['ba'+s][0],S['ba'+s][1])
        J['arm'+s]=(S['sh'+s][0],S['el'+s][0],S['ha'+s][0]); J['hf'+s]=S['f'+s][0]
    R=S['hd'][1]; x=R@V(1,0,0); q=norm(V(x[0],x[1],0)); F=np.stack([q,np.cross(V(0,0,1),q),V(0,0,1)],1); U,_,W=np.linalg.svd(R*.38+F*.62); J['Rh']=U@W@K.Ry(4)
    J['neck']=S['hd'][0]+Rc@V(0,0,.045)+V(0,0,.01)
    f,w=S['fR'][0],S['wR'][0]; J['sdir']=norm(w+f*.22); J['sedge']=norm(f-J['sdir']*(f@J['sdir']))
    f,w=S['fL'][0],S['wL'][0]; J['shn']=norm(np.cross(w,f)); J['shup']=w
    C=J['C']; pel=J['pel']; Rp=J['Rp']; L=lambda a,b,r:(a,b,r)
    J['caps']=[L(pel,C+Rc@V(0,0,.36),.165),L(pel+Rp@V(0,.06,0),C+Rc@V(0,.10,.33),.145),L(pel+Rp@V(0,-.06,0),C+Rc@V(0,-.10,.33),.145)]+[L(J['leg'+s][i],J['leg'+s][i+1],r) for s in'LR' for i,r in((0,.10),(1,.08))]+[L(J['arm'+s][0],J['arm'+s][1],.09) for s in'LR']
    if '_bow' in S: J.update(S['_bow'](J))          # 弓：持ち物の場所（anims.py の bow）
    return J

# ---- 移動の案（③をもとに）：0＝そのまま、1＝力強い走り、2＝盾をかまえた突進 ----
def run_real(ph,f):
    if f not in BV: BV[f]=Bvh(f+'.bvh')
    B=BV[f]
    if ('run',f) not in RM:
        Q=lambda i:np.concatenate([B.fk(i)[CN[k]][0]-B.fk(i)['Hips'][0] for k in('anL','anR','knL','knR','haL','haR')]); best=None
        for L0 in range(16,B.n-112,3):
            a=Q(L0); e,i=min((np.linalg.norm(a-Q(i)),i) for i in range(L0+70,min(B.n-2,L0+108)))
            if best is None or e<best[0]: best=(e,L0,i-L0)
        _,L0,N=best; fl=min(B.fk(i)[k][0][2] for i in range(L0,L0+N,3) for k in('LeftToeBase','RightToeBase')); d=B.fk(L0+N)['Hips'][0]-B.fk(L0)['Hips'][0]
        RM[('run',f)]=(L0,N,fl,math.degrees(math.atan2(d[1],d[0])))
    L0,N,fl,yaw=RM[('run',f)]; ph%=1; x=L0+ph*N
    def g(x):
        i=int(x); h=B.fk(i)['Hips'][0]; h=h+(B.fk(i+1)['Hips'][0]-h)*(x-i); return cmu(f,x,yaw,h*V(1,1,0),fl)
    S=g(x)
    if ph>.85: S=mixS(S,g(x-N),ss((ph-.85)/.15))
    return S
def style(S,lean=0,drop=0,stride=1,twist=0):
    """前のめり・腰を落とす・歩はばを広げる（足は地面に合わせて計算し直す）"""
    S=bend(S,lean,twist); o=dict(S); d=V(0,0,-drop); px=S['pel'][0][0]
    for k in S:
        if k[:2] in('pe','ch','hd','cl','sh','el','ha','th'): o[k]=(S[k][0]+d,S[k][1])
    for s in 'LR':
        h,k,a=o['th'+s][0],S['kn'+s][0],S['an'+s][0]; l1,l2=np.linalg.norm(k-S['th'+s][0]),np.linalg.norm(a-k); a2=a.copy(); a2[0]=px+(a[0]-px)*stride
        pole=norm(k-(S['th'+s][0]+a)/2+S['pel'][1]@V(.25,0,0)); k2,a2=K.ik(h,a2,l1,l2,pole); o['kn'+s]=(k2,S['kn'+s][1]); o['an'+s]=(a2,S['an'+s][1]); o['ba'+s]=(S['ba'+s][0]+a2-a,S['ba'+s][1])
    return o
class MovePlan(Plan):
    """v：0＝③そのまま、1＝A 力強い走り、2＝B 盾をかまえた突進、3＝A＋中段、4＝A＋立てて持つ、5＝B＋突きのかまえ"""
    def __init__(s,v):
        s.v=v; s.base=[0,1,2,1,1,2][v]; s.grip=[0,0,0,1,2,3][v]; s.n=3; s.cyc=[.72,.70,.68][s.base]; s.turn=[.42,.36,.36][s.base]; s.comb=0; r=3*s.cyc
        s.SEQ=[('idle',.6),('runR',r),('turn',s.turn),('runL',r),('back',s.turn),('idle',.6)]; s.TOTAL=sum(x[1] for x in s.SEQ)
    def still(s,t):
        if s.v==0: return sword_cmu(0)
        S,_=ual('Idle_Shield_Loop',t,True)
        return front(S,0,2 if s.grip==2 else 1,w=.85) if s.grip else S
    def run(s,ph):
        if s.v==0: S,sw=run_cmu(ph); return carry(S,sw)
        S=run_real(ph,'16_45'); sw=max(-1,min(1,((S['haR'][0]-S['pel'][0])[0]-.10)/.18)); c=-sw; b=math.cos(4*math.pi*ph)
        if s.base==1:
            S=style(S,9+1.5*b,.03,1.10,-4*sw)
            if s.grip: return shield_front(front(S,sw,s.grip),sw)
            S=arm(S,'R',V(-.08-.20*c,-.34+.03*c,-.05+.05*abs(c)),.85,V(-.66-.10*c,-.14,-.58+.10*c),V(.30,-.05,-.9),V(-.8,-.5,-.5))
            return shield_front(S,sw)
        S=style(S,15+2*b,.055,1.16,-6*sw)
        if s.grip: return shield_front(front(S,sw,s.grip,w=.95),sw,True)
        S=arm(S,'R',V(-.24-.07*c,-.31,.02+.03*c),.95,V(-.80,-.12,.42+.06*c),V(-.35,-.1,-.9),V(-.6,-.8,.2))
        return shield_front(S,sw,True)
    def raw(s,n,t):
        if n=='comb': return s.still(0),0
        return Plan.raw(s,n,t)
def get(p): return Plan(p) if p<=3 else MovePlan(p-4)
