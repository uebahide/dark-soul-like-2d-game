# ゲームの記録（test foe_film の film_<敵>.json）と 背景の写真（film_bg.png）から、動く絵（gif）を作る：film.py 敵のシーン 出す場所.gif [倍率] [写す はば]
import json,sys
from PIL import Image
import numpy as np
R=__file__.rsplit('/tools/',1)[0]+'/';n,out=sys.argv[1:3];Z=float(sys.argv[3]) if len(sys.argv)>3 else 2.2
d=json.load(open(f'/tmp/shots/film_{n}.json'));bg=Image.open('/tmp/shots/film_bg.png').convert('RGB');k=bg.width/d['view'][0];C={};fr=[]
def sheet(p):
    if p not in C: C[p]=Image.open(R+p[6:]).convert('RGBA')
    return C[p]
xs=[r[3][4] for row in d['rows'] for r in row];ys=[r[3][5] for row in d['rows'] for r in row];cx=(min(xs)+max(xs))/2*k;WD=float(sys.argv[4]) if len(sys.argv)>4 else 170.;W=int(WD*k);x0=0;px=None;H=int(WD*.66*k);y0=int(max(0,min(bg.height-H,max(ys)*k-H+22*k)))
for row in d['rows']:
    fx=row[0][3][4]*k if row else px;px=fx if px is None else px+max(0,abs(fx-px)-30*k)*(1 if fx>px else -1)*.35;x0=int(max(0,min(bg.width-W,px-W/2)))      # カメラは、敵がはしへ寄った時だけ追う
    im=bg.copy()
    for p,r,m,g,a in row:
        t=sheet(p).crop((r[0],r[1],r[0]+r[2],r[1]+r[3]));A=np.array([[g[0]*k,g[2]*k,g[4]*k],[g[1]*k,g[3]*k,g[5]*k],[0,0,1]])@np.array([[1,0,m[0]],[0,1,m[1]],[0,0,1]]);I=np.linalg.inv(A)
        c=np.asarray(t).astype(float)/255;c[...,:3]=np.clip(c[...,:3]**2*.95,0,1);t=Image.fromarray((c*255).astype('uint8'),'RGBA').transform(im.size,Image.AFFINE,tuple(I[:2].ravel()),Image.NEAREST);im.paste(t,(0,0),t)
    im=im.crop((x0,y0,x0+W,y0+H));fr.append(im.resize((int(W*Z/k*1.),int(H*Z/k)),Image.LANCZOS))
np.save(f'/tmp/w/fr_{n}.npy',np.stack([np.asarray(f) for f in fr]))
pal=fr[len(fr)//2].quantize(240);q=[f.quantize(palette=pal,dither=0) for f in fr];q[0].save(out,save_all=True,append_images=q[1:],duration=50,loop=0);print(out,fr[0].size,len(fr))
s=Image.new('RGB',(fr[0].width*6,fr[0].height*5))
for i in range(30): s.paste(fr[min(len(fr)-1,i*len(fr)//30)],(i%6*fr[0].width,i//6*fr[0].height))
s.save('/tmp/film_sheet.png')
