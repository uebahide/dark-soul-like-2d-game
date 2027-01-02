"""地面の絵と 当たりの形が合っているか、絵どうしの つなぎ目がずれていないかを、全部の区間で調べる。
先に  FLAT=1 で森を作る → test dump3d stage1_forest 。地形を動かしたり 地面を写し直したら、かならず回す。  python3 seam_check.py stage1_forest"""
import sys,os,json,numpy as np
from PIL import Image,ImageDraw
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'../art'))
import hd
f=sys.argv[1];T=16;d=json.load(open(f'/tmp/shots/d3_{f}.json'));A=os.path.join(hd.R,'assets/ground3d/');ng=[];last=None;i=0
while os.path.exists(A+f'{f}_{i}.json'):
    j=json.load(open(A+f'{f}_{i}.json'));x0=i*512;X,Y=j['g'];g=np.asarray(hd.load(f'ground3d/{f}_g{i}').convert('RGBA'))[...,3]>128
    m=Image.new('L',(512,1750),0);q=ImageDraw.Draw(m)
    for c,r in d['ground']:
        if x0-T<=c*T<x0+512: q.rectangle((c*T-x0,r*T,c*T-x0+T-1,r*T+T-1),fill=255)
    for s in d['shapes']:
        if min(p[0] for p in s)<x0+512 and max(p[0] for p in s)>x0: q.polygon([(p[0]-x0,p[1]) for p in s],fill=255)
    if f!='stage1_forest':                                     # 天井のある所：床（上に 3マス空いている面）を ぜんぶ 絵と くらべる
        a=np.zeros((1750,512),bool);h=min(1750-Y,g.shape[0]//2) if Y>=0 else 0;w=min(512-(X-x0),g.shape[1]//2);a[Y:Y+h,X-x0:X-x0+w]=g[:h*2:2,:w*2:2];k=np.asarray(m)>0
        fy,fx=np.where(k[48:]&~k[47:-1]&~k[24:-24][:len(k)-48]);fy+=48;e=np.array([min([abs(y-q) for q in range(max(0,y-9),y+10) if a[q,x] and not a[q-1,x]] or [9]) for y,x in zip(fy,fx)]);b=(e>2)&(fy>=Y)                  # 絵より上の 見えない地表は 調べない
        if b.sum()>6: ng.append(i);print(f'{i} 床と ちがう：{b.sum()}/{len(e)} x={x0+fx[b].min()}〜{x0+fx[b].max()} y={fy[b].min()}〜{fy[b].max()}')
        i+=1;continue
    want=np.argmax(np.asarray(m)>0,0);have=np.full(512,-1);w=min(512-(X-x0),g.shape[1]//2)
    have[X-x0:X-x0+w]=Y+np.argmax(g[:,:w*2:2],0)//2
    e=np.abs(have-want);e[:32]*=i>0;bad=np.where(e>1)[0]       # 左はしの壁は 絵に無い
    if len(bad)>3: ng.append(i);print(f'{i} 当たりと ちがう：{len(bad)}列 最大{e.max()}ドット x={x0+bad[0]}〜{x0+bad[-1]}')
    if last is not None and abs(int(have[0])-last)>1 and abs(int(want[0])-last)<=1: print(f'{i-1}と{i}の つなぎ目：{int(have[0])-last}ドット')
    last=int(have[-1]);i+=1
print('SEAM NG=',ng)
