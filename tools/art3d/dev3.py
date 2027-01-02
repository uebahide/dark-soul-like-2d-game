"""開発室（dev_room）を 第2ステージの城と同じ 立体の石づくりで写す。石・床・光の作りは castle3.py のまま、中の飾りだけ ここに書く。
先に FLAT=1 で開発室を作る → test dump3d dev_room。  python dev3.py <何番目の絵 0〜13> [dry]   1枚＝32列
部屋を足した・動かした時は、下の表（WIN・BAYS など。数字は 列と行）も直して、その列の絵だけ 写し直す"""
import castle3 as C3
from castle3 import *
g3.XE=448
C3.IN.update(fill=.85,amb=.80)                                                  # 開発室は 見やすいように 城より少し明るい
# 窓：まん中の列, 窓の下の行, はば m, 高さ m
WIN=[(c,22,2.1,5.6) for c in(23.5,43.5,63.5,83.5,103.5,123.5)]+[(c,22,2.1,5.6) for c in(159.5,189.5)]+[(c,17,1.5,4.6) for c in(254,267,279)]+[(c,21.5,1.5,4.2) for c in(317,330.5,338.5)]+[(432,19.5,1.5,4.)]
WIN=[(c*16,r*16,w,h) for c,r,w,h in WIN]
# 柱と アーチの列：左の列, 右の列, 床の行, 天井までの行, 間（列）, 石
BAYS=[(-1.5,148.5,28,20,10,'castle'),(144.5,204.5,28,20,10,'castle'),(205.5,241.5,28,7,9,'damp')]
PIL=[251.5,262.5,271.5,284.5,302.5,308.5,326.5,334.5,342.5,356.5,365.5,374.5,393,402,410,426.5,438.5]      # たいまつの うしろの ひかえ柱
FLAG=[(33.5,18),(53.5,18),(73.5,16),(169.5,17),(179.5,17),(322.8,16),(345,16)]       # 赤い旗：列, 上の行
IVY=[(420.5,12,6),(429,12,4.5),(435,11,5.5),(442,12,7),(247,9,6),(276,10,5),(289,9,7),(353,15,3)]
CELL=[210,228,379,389,406]                                                           # 牢の さく（まん中の列）
CHAIN=[(219,21,1.6),(236,21,2.),(359,14,3.),(370.5,14,2.4),(397,14,3.2),(412,14,2.6)]
BARREL=[(151.6,0),(153,1),(196.6,0),(243.5,0),(297.4,0),(298.8,1),(344.3,0),(76.4,0),(77.8,1)]
BONES=[217,240,377,399,412.5]
PLAT=[]
def ground(d,x0):
    """下から とびのれる うすい足場（上も下も あいている 1マスの列）は、石のかたまりにしないで 木の板にする"""
    g={tuple(c) for c in d['ground']};t=sorted(c for c in g if (c[0],c[1]-1) not in g and (c[0],c[1]+1) not in g);PLAT.clear()
    for c,r in sorted(t,key=lambda q:(q[1],q[0])):
        if PLAT and PLAT[-1][2]==r and PLAT[-1][1]==c: PLAT[-1][1]=c+1
        else: PLAT.append([c,c+1,r])
    d['ground']=[c for c in d['ground'] if tuple(c) not in set(t)];return Ground(d,x0)
def damp(px): return 203*16<px<243.5*16 or 348*16<px<417*16
def room3(C,G,d,R0):
    os=[];X,Z=C.X,C.Z;m=G.mask;bk=nd.binary_dilation(G.back>0,iterations=12);vis=lambda a,b: b>C.lo and a<C.hi
    iy=lambda py:int(min(G.h-1,max(0,py-G.top)));ix=lambda px:int(min(G.w-1,max(0,px-G.x0)))
    sol=lambda px,py: 0<=py-G.top<G.h and m[iy(py),ix(px)] and G.sdf[iy(py),ix(px)]<3.4
    room=lambda px,py: 0<=py-G.top<G.h and bk[iy(py),ix(px)]
    def surf(px):
        c=m[:,ix(px)];t=np.flatnonzero(~c[:-1]&c[1:]);return [G.top+int(q)+1 for q in t if G.back[max(0,int(q)-2),ix(px)]]
    def hole(px,py):
        for c,b,w,h in WIN:
            r=w/2*S
            if abs(px-c)<r and py<b and (py>b-(h-w/2)*S*CP or ((px-c)**2+((py-(b-(h-w/2)*S*CP))/CP)**2<r*r)): return True
        return False
    Y=3.0;B=G.top+G.h;F=28*16
    for dm,mw,mb,hp,wp in((0,'castle','castle2',12,26),(1,'damp','damp',10,21)):
        os+=bricks(C,G.top,B,lambda px,py:sol(px,py) and damp(px)==dm,-1.52,4.2,8,17 if dm else 19,mw,101)
        os+=bricks(C,G.top,B,lambda px,py:room(px,py) and not hole(px,py) and damp(px)==dm,Y,.6,hp,wp,mb,202)
    os+=slabs(C,surf,-1.56,3.0,R0)
    for c,b,w,h in WIN:                                                          # 窓の わく・さん・月の光
        if not vis(c-50,c+50): continue
        R=random.Random(int(c));zs=Z(b)+h-w/2;os+=arch(R,X(c),zs,w/2,Y-.12,.5,.24,13)+[box((w+.5,.6,.2),'stone',(X(c),Y,Z(b)-.1),.03)]
        for s in(-1,1): os.append(box((.18,.5,h-w/2),'stone',(X(c)+s*(w/2+.08),Y+.1,(Z(b)+zs)/2),.02))
        for q in(-.25,.25): os.append(box((.06,.08,h),'dark',(X(c)+q*w,Y+.4,Z(b)+h/2),.01))
        for q in np.arange(.9,h-.3,1.1): os.append(box((w,.08,.05),'dark',(X(c),Y+.4,Z(b)+q),.01))
        lit(C,c,b-60,Y+.9,60,(.45,.6,1),.5)
    for a,b,fl,h,per,mt in BAYS:
        y=1.9;r=(per*8-11)/S;zs=(h*16/S/CP)-r-.45;F_=fl*16;n=int((b-a)//per)
        for k in range(n):
            c=(a+per*k+per/2)*16
            if vis(c-per*9,c+per*9): os+=arch(random.Random(int(c)),X(c),Z(F_)+zs,r,y,.8,.34,17,m=mt)
        def kp(px,py):
            if not a*16<=px<(a+per*n)*16 or not room(px,py): return False
            q=(px-a*16)%(per*16)-per*8;g=(F_-py)/S/CP;return g>=zs and (q/S)**2+(g-zs)**2>(r+.3)**2 or abs(q)>per*8-11
        os+=bricks(C,(fl-h)*16-14,B,kp,y,.8,8,15,mt,303,px0=a*16,px1=(a+per*n)*16)
        for k in range(n+1):
            c=(a+per*k)*16
            if vis(c-20,c+20) and room(c,F_-40):
                os.append(box((1.2,1.05,.2),'stone',(X(c),y+.35,Z(F_)+zs-.05),.03))
                if sol(c-9,F_+4) and sol(c+9,F_+4): os.append(box((1.25,1.1,.3),'stone',(X(c),y+.35,Z(F_)+.15),.03))
    for c in PIL:
        c*=16
        if not vis(c-20,c+20): continue
        os+=bricks(C,G.top,B,lambda px,py,c=c:abs(px-c)<12 and room(px,py),2.2,.8,8,15,'damp' if damp(c) else 'castle',401)
        if sol(c,F+4): os.append(box((1.35,1.0,.3),'stone',(X(c),2.55,Z(F)+.15),.03))
    for a,b,r in PLAT:                                                            # 板の足場：厚い板と、壁へ のびる うで木
        if not vis(a*16-20,b*16+20): continue
        R=random.Random(a*31+r);w=(b-a)*16/S;o=planks(R,-w/2,w/2,.36,(),-.75,1.0);z=Z(r*16)
        for x in(-w/2+.3,w/2-.3): o+=[log(V(x,-.7,-.17),V(x,3.05,-.17),.10,.10,'woody',R),log(V(x,.5,-.2),V(x,3.0,-1.5),.075,.07,'woody',R)]
        for y in(-.62,.85): o.append(log(V(-w/2,y,-.07),V(w/2,y,-.07),.07,.065,'woodx',R))
        os+=place(o,(X((a+b)*8),0,z),None,1)
    for c,r in FLAG:
        if vis(c*16-40,c*16+40): os+=banner(random.Random(int(c)),X(c*16),Z(r*16),1.35,4.2,2.75)
    for c,r,l in IVY:
        if vis(c*16-50,c*16+50): os+=ivy(random.Random(int(c)),X(c*16),Z(r*16),16,l,2.85,.5)
    for c in CELL:
        cc=c*16
        if vis(cc-90,cc+90):
            H=4. if c<240 else 5.
            for q in np.arange(-2.1,2.11,.42): os.append(log(V(X(cc)+q,2.75,Z(F)),V(X(cc)+q,2.75,Z(F)+H),.045,.045,'rust'))
            os+=[box((4.5,.09,.12),'rust',(X(cc),2.75,Z(F)+z),.01) for z in(1.1,H-.9)]
    for c,top,l in CHAIN:
        cc=c*16
        if vis(cc-10,cc+10):
            q=Z(top*16)-.1
            for i in range(int(l/.2)): os.append(put(K.lathe('cn',[(.075,-.025),(.10,0),(.075,.025),(.055,0),(.075,-.025)],'rust',n=10),(X(cc),1.6,q),K.Rx(90) if i%2 else K.Ry(90)));q-=.2
    for c,lie in BARREL:
        cc=c*16
        if not vis(cc-30,cc+30): continue
        R=random.Random(int(cc));L=[K.lathe('br',[(.001,0),(.40,0),(.50,.35),(.51,.62),(.44,1.1),(.001,1.1)],'woodx' if lie else 'wood',n=22)]+[K.lathe('hp',[(r_,z),(r_+.02,z+.03),(r_,z+.07)],'iron',n=22) for r_,z in((.445,.15),(.505,.45),(.465,.9))]
        if lie: place(L,(0,-.55,.52),K.Rx(-90))
        os+=place(L,(X(cc),2.2,Z(F)),K.Rz(R.uniform(-8,8)),1.)
    for c in BONES:
        if vis(c*16-30,c*16+30): os+=place(b_miner_bones(random.Random(int(c))),(X(c*16),1.5,Z(F)),None,1.)
    for q in range(int(C.lo//48),int(C.hi//48)+1):                                # 小石・くずれた石・割れ目の草
        R=random.Random(q*37+9);px=q*48+R.uniform(0,48)
        for h in surf(px):
            for _ in range(R.randint(1,3)): r=R.uniform(.04,.13);os.append(put(rock(R,r,'stone2'),(X(px+R.uniform(-8,8)),R.uniform(1.2,1.8),Z(h)+r*.3),K.Rz(R.uniform(0,360))))
            if px>418*16 or 244*16<px<292*16: os+=[put(tuft(R,R.randint(6,12),.08,.05,R.uniform(.15,.4),0,'blade'),(X(px+R.uniform(-9,9)),R.uniform(1.3,2.6),Z(h))) for _ in range(5)]
    return os
C3.inside=room3;C3.Ground=ground
if __name__=='__main__': run('dev_room',int(sys.argv[1]),'dry' in sys.argv,int(os.environ.get('SPP','24')))
