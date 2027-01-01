"""地面の絵に描きこまれた木の、幹の場所を「できあがった絵」から見つけて書き出す（くもが はりつくため。scripts/enemies/spider_nest.gd が読む）。
地面の絵（tools/art3d/ground3.py）を写し直したら、これも回す。絵そのものを見るので、置き方の決まりが変わっても ずれない。
  python3 tools/art/monsters3d/trees.py stage1_forest [見る絵.png]      → resources/trees.json（数秒）
見つけ方：空を背にして、まっすぐ上へ続く 細い物（太さ 9〜24 ドット、高さ 56 ドット以上）＝幹。
遠くのうすい木と、がけ（高すぎる・明るい・まっ黒）は外す。
中身：{ステージ: [[x, y, 8ドット下の x, 16ドット下の x, …], …]}（ゲームのドット。x, y＝幹がふたまたに分かれる すぐ下。どの高さに つかまるかは spider_nest.gd が地面から決める）"""
import os,sys,json,glob,io;sys.dont_write_bytecode=True
import numpy as np
from PIL import Image,ImageDraw
H_=os.path.dirname(os.path.abspath(__file__));ROOT=os.path.normpath(os.path.join(H_,'..','..','..'));sys.path.insert(0,os.path.join(H_,'..'))
import hd
STEP=8;WMIN,WMAX,LONG,TALL=9,24,56,130;DARK=(40,95)   # DARK＝近い木の幹の赤の明るさ
DOWN=1        # 幹のいちばん上から何段下に つかまるか
def strip(f):
    P=[]
    for p in glob.glob(os.path.join(ROOT,f'assets/ground3d/{f}_*.json')):
        i=p.rsplit('_',1)[1][:-5]
        if i.isdigit(): P.append((int(i),json.load(open(p))))
    P=[(i,d['b'],hd.load(f'ground3d/{f}_b{i}').convert('RGBA')) for i,d in sorted(P,key=lambda q:q[0]) if 'b' in d]
    x1=max(b[0]+im.width//2 for _,b,im in P);y0=min(b[1] for _,b,_ in P);y1=max(b[1]+im.height//2 for _,b,im in P);o=Image.new('RGBA',(x1,y1-y0))
    for _,b,im in P: o.alpha_composite(im.resize((im.width//2,im.height//2),Image.BOX),(max(0,b[0]),b[1]-y0),(max(0,-b[0]),0))
    return o,y0
def runs(row):
    d=np.diff(np.r_[0,row.astype(int),0]);return list(zip(np.where(d==1)[0],np.where(d==-1)[0]))
def row_at(row,x): return bool(row[int(x)])
def find(a):
    live=[];done=[]
    for y in range(0,a.shape[0],STEP):
        rs=[((s+e-1)/2,e-s) for s,e in runs(a[y]) if WMIN<=e-s<=WMAX];nl=[]
        for t in live:
            c=[r for r in rs if abs(r[0]-t['x'][-1])<=4.5 and .72<r[1]/t['w'][-1]<1.4]
            if c: r=min(c,key=lambda r:abs(r[0]-t['x'][-1]));rs.remove(r);t['miss']=0;t['x'].append(float(r[0]));t['w'].append(int(r[1]));nl.append(t)
            elif t['miss']<2 and row_at(a[y],t['x'][-1]): t['miss']+=1;t['x'].append(t['x'][-1]);t['w'].append(t['w'][-1]);nl.append(t)   # 枝の付け根で太く見える段（2段まで）は とばす
            else: done.append(t)
        live=nl+[dict(y=y,x=[float(r[0])],w=[int(r[1])],miss=0) for r in rs]
    return [t for t in done+live if LONG<=(len(t['x'])-1)*STEP<=TALL]
if __name__=='__main__':
    f=sys.argv[1];im,y0=strip(f);a=np.asarray(im)
    T=[t for t in find(a[...,3]>128) if DARK[0]<np.median([a[t['y']+i*STEP,int(x),0] for i,x in enumerate(t['x'])])<DARK[1]]
    out=sorted([round(t['x'][DOWN],1),t['y']+y0+DOWN*STEP]+[round(x,1) for x in t['x'][DOWN+1:]] for t in T)
    p=os.path.join(ROOT,'resources','trees.json');old=json.load(open(p)) if os.path.exists(p) else {};old[f]=out
    open(p,'w').write(json.dumps(old).replace('], [','],\n[')+'\n');print(f,len(out),'本',[o[:2] for o in out])
    if len(sys.argv)>2:
        o=Image.new('RGBA',im.size,(200,150,140,255));o.alpha_composite(im);d=ImageDraw.Draw(o)
        for t in T: d.line([(x,t['y']+i*STEP) for i,x in enumerate(t['x'])],fill=(255,0,0,255),width=3)
        n=5;w=im.width//n+1;s=Image.new('RGB',(w,n*430));
        for i in range(n):
            c=o.crop((i*w,0,i*w+w,im.height));m=np.asarray(im.crop((i*w,0,i*w+w,im.height)))[...,3].any(1);y=int(np.argmax(m));s.paste(c.crop((0,y,w,y+428)).convert('RGB'),(0,i*430))
        s.save(sys.argv[2])
