import os,random,math
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
random.seed(7)
A=os.path.expanduser('~/dark-castle-game/assets/')
T=16
def noise(d,box,cols,n):
    x0,y0,x1,y1=box
    for _ in range(n): d.point((random.randint(x0,x1),random.randint(y0,y1)),random.choice(cols))
# ---------- タイル ----------
im=Image.new('RGBA',(T*8,T*8));d=ImageDraw.Draw(im)
S0,S1,S2,S3,S4=(22,22,34),(40,42,60),(58,62,84),(84,90,114),(122,130,152)
def stone(ox,oy,mask):
    U,R,D,L=mask&1,mask&2,mask&4,mask&8
    d.rectangle([ox,oy,ox+15,oy+15],S1)
    # レンガ目地
    for r in range(2):
        y=oy+r*8;off=(r*4+ (ox//16)*3)%8
        d.line([ox,y+7,ox+15,y+7],S0)
        for x in range(off,16,8): d.line([ox+x,y,ox+x,y+6],S0)
        d.line([ox,y,ox+15,y],S2)
    noise(d,(ox,oy,ox+15,oy+15),[S2,S1,S0,(48,52,72)],26)
    if not U:
        d.rectangle([ox,oy,ox+15,oy+2],S3);d.line([ox,oy,ox+15,oy],S4);d.line([ox,oy+3,ox+15,oy+3],S0)
        for x in range(1,16,5): d.point((ox+x+((ox//16)%3),oy+1),S2)
        noise(d,(ox,oy+1,ox+15,oy+2),[S2,S4],4)
    if not D: d.line([ox,oy+15,ox+15,oy+15],S0);d.line([ox,oy+14,ox+15,oy+14],(30,30,46))
    if not L: d.line([ox,oy,ox,oy+15],S0);d.line([ox+1,oy+(0 if U else 1),ox+1,oy+15],S3 if U else S3)
    if not R: d.line([ox+15,oy,ox+15,oy+15],S0);d.line([ox+14,oy+1,ox+14,oy+15],(30,30,46))
for m in range(16): stone(m%4*T,m//4*T,m)
# 木の足場（すり抜け床） 4,0..6,0
W0,W1,W2,W3=(38,24,20),(78,50,34),(116,78,50),(160,116,74)
for i in range(3):
    ox,oy=(4+i)*T,0
    d.rectangle([ox,oy,ox+15,oy+4],W1);d.line([ox,oy,ox+15,oy],W3);d.line([ox,oy+1,ox+15,oy+1],W2);d.line([ox,oy+5,ox+15,oy+5],W0)
    for x in (3,11): d.point((ox+x,oy+2),W0)
    if i==0: d.line([ox,oy,ox,oy+4],W0);d.line([ox+2,oy+6,ox+7,oy+11],W1);d.line([ox+3,oy+6,ox+8,oy+11],W0)
    if i==2: d.line([ox+15,oy,ox+15,oy+4],W0);d.line([ox+13,oy+6,ox+8,oy+11],W1);d.line([ox+12,oy+6,ox+7,oy+11],W0)
# とげ 7,0
ox,oy=7*T,0
for k in range(4):
    x=ox+k*4;d.polygon([(x,oy+15),(x+1,oy+5),(x+2,oy+5),(x+3,oy+15)],(96,100,116));d.line([x+1,oy+5,x+1,oy+15],(170,176,190));d.point((x+2,oy+4),(210,214,224))
# 奥の壁 4..7,1 と 4..7,2
B0,B1,B2=(16,16,26),(26,27,41),(34,36,54)
for i in range(8):
    ox,oy=(4+i%4)*T,(1+i//4)*T
    d.rectangle([ox,oy,ox+15,oy+15],B1)
    for r in range(2):
        y=oy+r*8;off=(r*4)%8
        d.line([ox,y+7,ox+15,y+7],B0)
        for x in range(off,16,8): d.line([ox+x+3,y,ox+x+3,y+6],B0)
    noise(d,(ox,oy,ox+15,oy+15),[B2,B0,B1],14+i*2)
    if i==5: d.line([ox+4,oy+2,ox+7,oy+7],B0);d.line([ox+7,oy+7,ox+6,oy+13],B0)
    if i==6: d.rectangle([ox+2,oy+9,ox+9,oy+14],B0)
    if i==7: # 苔
        noise(d,(ox,oy+10,ox+15,oy+15),[(30,50,40),(38,62,46)],16)
# 柱 4..6,3 （上・中・下）
P0,P1,P2,P3=(20,20,32),(46,48,68),(70,74,98),(102,108,132)
for i in range(3):
    ox,oy=(4+i)*T,3*T
    d.rectangle([ox+3,oy,ox+12,oy+15],P1);d.line([ox+3,oy,ox+3,oy+15],P0);d.line([ox+12,oy,ox+12,oy+15],P0)
    d.line([ox+5,oy,ox+5,oy+15],P2);d.line([ox+6,oy,ox+6,oy+15],P3);d.line([ox+10,oy,ox+10,oy+15],P0)
    if i==0: d.rectangle([ox,oy,ox+15,oy+4],P2);d.line([ox,oy,ox+15,oy],P3);d.rectangle([ox,oy+4,ox+15,oy+5],P0);d.rectangle([ox+1,oy+6,ox+14,oy+7],P1)
    if i==2: d.rectangle([ox,oy+11,ox+15,oy+15],P2);d.line([ox,oy+11,ox+15,oy+11],P3);d.rectangle([ox+1,oy+9,ox+14,oy+10],P1);d.line([ox,oy+15,ox+15,oy+15],P0)
# アーチ窓枠なしの暗い穴 7,3
ox,oy=7*T,3*T;d.rectangle([ox,oy,ox+15,oy+15],(10,10,16))
im.save(A+'tiles/castle_tiles.png')
# ---------- 小物 ----------
def save(i,n): i.save(A+'props/'+n)
FL=[(255,244,190),(255,196,84),(240,120,40),(170,50,30)]
def flame(d,cx,by,h,f,w=3):
    random.seed(f*13+h)
    for y in range(h):
        t=y/h;ww=max(0,int(round(w*(1-t)**.7+math.sin(f*1.7+y*.9)*.9*(t))));sx=int(round(math.sin(f*2.1+y*.6)*t*2))
        col=FL[3] if t>.75 else FL[2] if t>.45 else FL[1]
        d.line([cx-ww+sx,by-y,cx+ww+sx,by-y],col)
        if t<.4 and ww>1: d.line([cx-ww+1+sx,by-y,cx+ww-1+sx,by-y],FL[0])
i=Image.new('RGBA',(16*4,32));d=ImageDraw.Draw(i)
for f in range(4):
    ox=f*16
    d.rectangle([ox+7,16,ox+8,29],(70,46,32));d.line([ox+7,16,ox+7,29],(110,76,50));d.rectangle([ox+5,13,ox+10,16],(60,62,80));d.line([ox+5,13,ox+10,13],(120,126,148));d.rectangle([ox+6,29,ox+9,30],(60,62,80))
    flame(d,ox+7,12,9,f)
save(i,'torch.png')
i=Image.new('RGBA',(48*5,48));d=ImageDraw.Draw(i)
for f in range(5):
    ox=f*48
    for k,(x,y,w) in enumerate([(12,44,24),(15,41,18),(18,38,13)]): d.ellipse([ox+x,y-3,ox+x+w,y+3],[(40,36,40),(58,52,54),(74,66,64)][k])
    for b in [(16,42,22,38),(30,43,26,37),(22,44,28,40),(24,41,19,36)]: d.line([ox+b[0],b[1],ox+b[2],b[3]],(196,188,170),2)
    d.line([ox+25,40,ox+22,12],(60,62,80),2);d.line([ox+26,40,ox+23,12],(150,156,176));d.line([ox+19,16,ox+27,15],(120,92,50),2);d.rectangle([ox+21,9,ox+23,12],(90,64,40))
    if f>0: flame(d,ox+24,38,16+f%2*2,f,6)
save(i,'bonfire.png')
i=Image.new('RGBA',(20,56));d=ImageDraw.Draw(i)
d.rectangle([0,0,19,2],(90,70,40));d.line([0,0,19,0],(160,130,70))
for y in range(3,52):
    w=0 if y<44 else (y-44)
    d.line([2,y,17,y],(96,24,34));d.line([2,y,3,y],(60,14,24));d.line([15,y,17,y],(136,40,44))
d.polygon([(2,52),(10,44),(17,52),(17,56),(10,50),(2,56)],(96,24,34));d.polygon([(6,44),(10,48),(14,44),(14,40),(6,40)],(96,24,34))
i2=Image.new('RGBA',(20,56));i2.paste(i);d=ImageDraw.Draw(i2)
d.polygon([(10,12),(14,20),(10,30),(6,20)],(206,162,84));d.polygon([(10,16),(12,20),(10,25),(8,20)],(96,24,34));d.line([10,30,10,36],(206,162,84));d.line([7,33,13,33],(206,162,84))
for y in range(50,56):
    for x in range(20):
        if (x//2+y)%3==0 and y>52: i2.putpixel((x,y),(0,0,0,0))
save(i2,'banner.png')
i=Image.new('RGBA',(32,56));d=ImageDraw.Draw(i)
d.pieslice([2,0,29,30],180,360,(70,74,98));d.rectangle([2,15,29,55],(70,74,98))
d.pieslice([5,3,26,27],180,360,(34,52,92));d.rectangle([5,15,26,52],(34,52,92))
for y in range(3,53):
    for x in range(5,27):
        if i.getpixel((x,y))[:3]==(34,52,92):
            t=y/53;i.putpixel((x,y),(int(40+60*(1-t)),int(66+70*(1-t)),int(120+70*(1-t)),255))
d.line([15,3,15,52],(46,48,68),2);d.line([5,22,26,22],(46,48,68),2);d.line([5,38,26,38],(46,48,68),2)
d.rectangle([0,53,31,55],(102,108,132));d.arc([2,0,29,30],180,360,(102,108,132))
save(i,'window.png')
i=Image.new('RGBA',(6,64));d=ImageDraw.Draw(i)
for y in range(0,64,6): d.ellipse([1,y,4,y+5],outline=(86,90,108));d.line([2,y+4,3,y+7],(50,52,68))
save(i,'chain.png')
i=Image.new('RGBA',(40,72));d=ImageDraw.Draw(i);G0,G1,G2=(34,36,50),(62,66,88),(96,102,128)
d.rectangle([6,60,33,71],G1);d.line([6,60,33,60],G2);d.rectangle([9,56,30,60],G1)
d.polygon([(13,56),(12,30),(16,24),(24,24),(28,30),(27,56)],G1);d.ellipse([15,12,25,24],G1);d.polygon([(14,16),(20,6),(26,16)],G1)
d.line([20,22,20,58],G0);d.rectangle([19,26,21,58],G2);d.line([15,32,25,32],G2,2)   # 剣を突き立てた像
d.line([12,30,12,56],G0);d.line([27,30,27,56],G2);d.point((18,17),(10,10,16));d.point((22,17),(10,10,16))
save(i,'statue.png')
i=Image.new('RGBA',(56,80));d=ImageDraw.Draw(i);K0,K1,K2,K3=(26,20,30),(58,44,60),(92,70,88),(180,140,70)
d.polygon([(10,80),(10,18),(20,4),(28,0),(36,4),(46,18),(46,80)],K1);d.polygon([(14,80),(14,20),(22,9),(28,6),(34,9),(42,20),(42,80)],K0)
d.rectangle([14,24,41,56],(70,22,30));d.rectangle([6,52,49,60],K2);d.line([6,52,49,52],K3);d.rectangle([8,60,47,79],K1);d.rectangle([4,40,10,60],K2);d.rectangle([45,40,51,60],K2)
for x in(20,28,36): d.point((x,4 if x==28 else 8),K3)
d.line([10,18,46,18],K3)
save(i,'throne.png')
i=Image.new('RGBA',(16*4,16));d=ImageDraw.Draw(i)
for f in range(4):
    ox=f*16;r=[4,5,6,5][f]
    d.ellipse([ox+8-r,8-r,ox+8+r,8+r],(60,150,130,90));d.ellipse([ox+5,5,ox+11,11],(130,230,200,220));d.ellipse([ox+6,6,ox+9,9],(240,255,250))
    d.point((ox+8+[0,3,-2,1][f],2+f%2),(200,255,240))
save(i,'soul.png')
i=Image.new('RGBA',(18,5));d=ImageDraw.Draw(i);d.line([0,2,15,2],(150,110,70));d.polygon([(14,0),(17,2),(14,4)],(210,214,224));d.line([0,1,2,1],(200,60,50));d.line([0,3,2,3],(200,60,50));save(i,'arrow.png')
i=Image.new('RGBA',(24,16));d=ImageDraw.Draw(i)
for x,y in[(6,12),(14,12),(10,7),(18,11)]:
    d.ellipse([x-3,y-3,x+3,y+3],(186,178,160));d.point((x-1,y-1),(20,18,24));d.point((x+1,y-1),(20,18,24));d.line([x-1,y+2,x+1,y+2],(110,104,96))
save(i,'skulls.png')
i=Image.new('RGBA',(12,20));d=ImageDraw.Draw(i);d.rectangle([4,8,7,18],(206,196,170));d.line([4,8,4,18],(240,232,210));d.rectangle([2,18,9,19],(120,92,50));flame(d,5,7,5,1,1);save(i,'candle.png')
# 霧の門（4コマ）
i=Image.new('RGBA',(24*4,80));a=np.zeros((80,96,4),np.uint8)
rs=np.random.RandomState(3)
for f in range(4):
    for y in range(80):
        for x in range(24):
            v=math.sin((y+f*5)*.25+x*.5)+math.sin((y-f*7)*.13+x*.9)+rs.rand()*.8
            al=int(max(0,min(1,(v+1.6)/3.6))*200*(1-abs(x-11.5)/14))
            a[y,f*24+x]=(190+int(rs.rand()*50),205+int(rs.rand()*40),225,al)
Image.fromarray(a).save(A+'props/fog_gate.png')
# 鉄格子
i=Image.new('RGBA',(48,80));d=ImageDraw.Draw(i)
for x in range(3,48,8): d.rectangle([x,0,x+2,76],(52,54,70));d.line([x,0,x,76],(96,100,120));d.polygon([(x,76),(x+1,80),(x+2,76)],(96,100,120))
for y in(10,34,58): d.rectangle([0,y,47,y+2],(52,54,70));d.line([0,y,47,y],(96,100,120))
save(i,'portcullis.png')
# 光のテクスチャ
n=128;yy,xx=np.mgrid[0:n,0:n];r=np.hypot(xx-63.5,yy-63.5)/64;v=np.clip(1-r,0,1)**1.8
Image.fromarray(np.dstack([np.full((n,n),255,np.uint8)]*3+[(v*255).astype(np.uint8)])).save(A+'props/light.png')
Image.fromarray(np.dstack([np.full((8,8),255,np.uint8)]*4)).save(A+'props/white.png')
# ---------- 遠景 ----------
W,H=480,270
sky=np.zeros((H,W,3),np.float32)
for y in range(H):
    t=y/H;sky[y]=np.array([10+26*t,10+18*t,24+34*t])
img=Image.fromarray(sky.astype(np.uint8));d=ImageDraw.Draw(img)
random.seed(11)
for _ in range(90):
    x,y=random.randint(0,W-1),random.randint(0,150);c=random.randint(90,200);d.point((x,y),(c,c,min(255,c+30)))
glow=Image.new('L',(W,H),0);ImageDraw.Draw(glow).ellipse([330,20,430,120],110);glow=glow.filter(ImageFilter.GaussianBlur(22))
img=Image.composite(Image.new('RGB',(W,H),(110,120,160)),img,glow);d=ImageDraw.Draw(img)
d.ellipse([358,48,402,92],(226,226,208));d.ellipse([368,56,380,66],(204,204,188));d.ellipse([384,72,392,80],(204,204,188));d.ellipse([372,78,378,84],(210,210,194))
# 雲
for _ in range(7):
    x,y=random.randint(-40,W),random.randint(30,140);w=random.randint(70,160)
    for k in range(5): d.ellipse([x+k*w//6,y+random.randint(-4,4),x+k*w//6+w//3,y+10+random.randint(0,6)],(30,30,52))
img.save(A+'background/sky.png')
def sil(col,base,seed,towers):
    random.seed(seed);i=Image.new('RGBA',(W,H));d=ImageDraw.Draw(i)
    x=0
    while x<W:
        w=random.randint(30,70);h=random.randint(20,60);d.rectangle([x,base-h,x+w,H],col)
        for k in range(x,x+w,8): d.rectangle([k,base-h-4,k+3,base-h],col)
        x+=w
    for _ in range(towers):
        x=random.randint(10,W-50);w=random.randint(16,30);h=random.randint(90,170)
        d.rectangle([x,base-h,x+w,H],col);d.polygon([(x-4,base-h),(x+w/2,base-h-random.randint(24,50)),(x+w+4,base-h)],col)
        for yy in range(base-h+14,base-10,26):
            if random.random()<.5: d.rectangle([x+w//2-1,yy,x+w//2+1,yy+5],(250,190,90) if random.random()<.35 else tuple(max(0,c-8) for c in col))
    return i
sil((18,18,36),215,5,4).save(A+'background/far_castle.png')
i=sil((12,12,24),250,9,2);d=ImageDraw.Draw(i)
for x in range(20,W,120): # 手前のアーチ
    d.rectangle([x,150,x+10,H],(12,12,24));d.rectangle([x+70,150,x+80,H],(12,12,24));d.pieslice([x,120,x+80,190],180,360,(12,12,24));d.pieslice([x+10,132,x+70,188],180,360,(0,0,0,0))
i.save(A+'background/near_castle.png')
# アイコン
ic=Image.open(A+'sprites/player.png').crop((0,0,96,72)).crop((28,26,68,66)).resize((160,160),0)
bg=Image.new('RGBA',(192,192),(16,14,26,255));ImageDraw.Draw(bg).ellipse([24,24,168,168],(52,26,40));bg.alpha_composite(ic,(16,22));bg.save(os.path.expanduser('~/dark-castle-game/icon.png'))
p=Image.new('RGBA',(128*3,160),(60,60,80,255));t=Image.open(A+'tiles/castle_tiles.png');p.alpha_composite(t.resize((384,384),0).crop((0,0,384,160)));p.save('/tmp/t.png')
# 衝撃波
i=Image.new('RGBA',(24*3,32));d=ImageDraw.Draw(i)
for f in range(3):
    ox=f*24
    for k in range(3): flame(d,ox+5+k*6,31,[20,28,16][(k+f)%3],f+k,3)
i.save(A+'props/shockwave.png')
