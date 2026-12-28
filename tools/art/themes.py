import os,random,math
from PIL import Image,ImageDraw,ImageFilter
import numpy as np
A=os.path.expanduser('~/dark-castle-game/assets/');T=16
def noise(d,box,cols,n):
    x0,y0,x1,y1=box
    for _ in range(n): d.point((random.randint(x0,x1),random.randint(y0,y1)),random.choice(cols))
def mul(c,k): return tuple(max(0,min(255,int(v*k))) for v in c)
def tiles(name,S,style,cap=None,back=None,wood=None,pillar=None,accent=None):
    random.seed(hash(name)%1000)
    S0,S1,S2,S3,S4=S;im=Image.new('RGBA',(T*8,T*8));d=ImageDraw.Draw(im)
    capc=cap or (S3,S4,S2)
    for m in range(16):
        ox,oy=m%4*T,m//4*T;U,R,D,L=m&1,m&2,m&4,m&8
        d.rectangle([ox,oy,ox+15,oy+15],S1)
        if style=='brick':
            for r in range(2):
                y=oy+r*8;off=(r*4+(ox//16)*3)%8
                d.line([ox,y+7,ox+15,y+7],S0)
                for x in range(off,16,8): d.line([ox+x,y,ox+x,y+6],S0)
                d.line([ox,y,ox+15,y],S2)
        elif style=='block':   # 大きな石
            d.line([ox,oy+15,ox+15,oy+15],S0);d.line([ox+(8 if (ox//16+oy//16)%2 else 15),oy,ox+(8 if (ox//16+oy//16)%2 else 15),oy+15],S0);d.line([ox,oy,ox+15,oy],S2)
        elif style=='earth':
            for _ in range(5):
                x,y=ox+random.randint(1,13),oy+random.randint(2,13);d.rectangle([x,y,x+random.randint(1,2),y+1],S0)
            for _ in range(3):
                x,y=ox+random.randint(1,13),oy+random.randint(2,13);d.point((x,y),S3)
        elif style=='rock':
            for _ in range(3):
                x,y=ox+random.randint(0,12),oy+random.randint(1,12);d.line([x,y,x+random.randint(2,5),y+random.randint(-2,3)],S0)
            if accent and random.random()<.5:
                x,y=ox+random.randint(2,12),oy+random.randint(4,12);d.line([x,y,x+2,y+1],accent);d.point((x+1,y),mul(accent,1.3))
        elif style=='ice':
            for _ in range(2):
                x,y=ox+random.randint(0,10),oy+random.randint(2,12);d.line([x,y,x+random.randint(3,6),y-random.randint(1,3)],S3)
            d.line([ox+random.randint(2,12),oy+3,ox+random.randint(2,12),oy+13],S0)
        noise(d,(ox,oy,ox+15,oy+15),[S2,S1,S0],22)
        if not U:
            d.rectangle([ox,oy,ox+15,oy+2],capc[0]);d.line([ox,oy,ox+15,oy],capc[1]);d.line([ox,oy+3,ox+15,oy+3],S0)
            if style=='earth':   # 草
                for x in range(0,16,2):
                    if random.random()<.7: d.point((ox+x,oy+3),capc[0])
                    if random.random()<.4: d.point((ox+x+1,oy+4),capc[2])
            if style=='ice':
                for x in range(1,16,3): d.point((ox+x,oy+3+random.randint(0,1)),capc[1])
            noise(d,(ox,oy+1,ox+15,oy+2),[capc[2],capc[1]],4)
        if not D:
            d.line([ox,oy+15,ox+15,oy+15],S0);d.line([ox,oy+14,ox+15,oy+14],mul(S1,.75))
            if style=='ice':   # つらら
                for x in (2,7,12): d.line([ox+x,oy+13,ox+x,oy+15],S4)
        if not L: d.line([ox,oy,ox,oy+15],S0);d.line([ox+1,oy+1,ox+1,oy+15],S3)
        if not R: d.line([ox+15,oy,ox+15,oy+15],S0);d.line([ox+14,oy+1,ox+14,oy+15],mul(S1,.75))
    W0,W1,W2,W3=wood or ((38,24,20),(78,50,34),(116,78,50),(160,116,74))
    for i in range(3):
        ox,oy=(4+i)*T,0
        d.rectangle([ox,oy,ox+15,oy+4],W1);d.line([ox,oy,ox+15,oy],W3);d.line([ox,oy+1,ox+15,oy+1],W2);d.line([ox,oy+5,ox+15,oy+5],W0)
        for x in (3,11): d.point((ox+x,oy+2),W0)
        if i==0: d.line([ox,oy,ox,oy+4],W0);d.line([ox+2,oy+6,ox+7,oy+11],W1);d.line([ox+3,oy+6,ox+8,oy+11],W0)
        if i==2: d.line([ox+15,oy,ox+15,oy+4],W0);d.line([ox+13,oy+6,ox+8,oy+11],W1);d.line([ox+12,oy+6,ox+7,oy+11],W0)
    ox,oy=7*T,0
    for k in range(4):
        x=ox+k*4;d.polygon([(x,oy+15),(x+1,oy+5),(x+2,oy+5),(x+3,oy+15)],(96,100,116));d.line([x+1,oy+5,x+1,oy+15],(170,176,190));d.point((x+2,oy+4),(210,214,224))
    B0,B1,B2=back or (mul(S0,.75),mul(S1,.66),mul(S2,.62))
    for i in range(8):
        ox,oy=(4+i%4)*T,(1+i//4)*T
        d.rectangle([ox,oy,ox+15,oy+15],B1)
        if style in('brick','ice','block'):
            for r in range(2):
                y=oy+r*8
                d.line([ox,y+7,ox+15,y+7],B0)
                for x in range((r*4)%8,16,8): d.line([ox+x+3,y,ox+x+3,y+6],B0)
        else:
            for _ in range(3):
                x,y=ox+random.randint(0,12),oy+random.randint(1,13);d.line([x,y,x+random.randint(1,4),y+random.randint(-1,2)],B0)
        noise(d,(ox,oy,ox+15,oy+15),[B2,B0,B1],14+i*2)
        if i==5: d.line([ox+4,oy+2,ox+7,oy+7],B0);d.line([ox+7,oy+7,ox+6,oy+13],B0)
        if i==6: d.rectangle([ox+2,oy+9,ox+9,oy+14],B0)
        if i==7 and accent: noise(d,(ox,oy+8,ox+15,oy+15),[mul(accent,.35),mul(accent,.5)],14)
    P0,P1,P2,P3=pillar or (mul(S0,.9),S1,S2,S3)
    for i in range(3):
        ox,oy=(4+i)*T,3*T
        if style=='earth':   # 木の幹
            d.rectangle([ox+4,oy,ox+11,oy+15],P1);d.line([ox+4,oy,ox+4,oy+15],P0);d.line([ox+11,oy,ox+11,oy+15],P0);d.line([ox+6,oy,ox+6,oy+15],P2)
            for y in range(1,16,5): d.line([ox+8,oy+y+i,ox+9,oy+y+2+i],P0)
            if i==0: d.line([ox+4,oy+6,ox,oy+1],P1);d.line([ox+11,oy+9,ox+15,oy+3],P1);d.line([ox+7,oy,ox+9,oy-1],P1)
            if i==2: d.polygon([(ox+1,oy+15),(ox+4,oy+9),(ox+11,oy+9),(ox+14,oy+15)],P1);d.line([ox+1,oy+15,ox+4,oy+9],P0)
            continue
        d.rectangle([ox+3,oy,ox+12,oy+15],P1);d.line([ox+3,oy,ox+3,oy+15],P0);d.line([ox+12,oy,ox+12,oy+15],P0)
        d.line([ox+5,oy,ox+5,oy+15],P2);d.line([ox+6,oy,ox+6,oy+15],P3);d.line([ox+10,oy,ox+10,oy+15],P0)
        if i==0: d.rectangle([ox,oy,ox+15,oy+4],P2);d.line([ox,oy,ox+15,oy],P3);d.rectangle([ox,oy+4,ox+15,oy+5],P0);d.rectangle([ox+1,oy+6,ox+14,oy+7],P1)
        if i==2: d.rectangle([ox,oy+11,ox+15,oy+15],P2);d.line([ox,oy+11,ox+15,oy+11],P3);d.rectangle([ox+1,oy+9,ox+14,oy+10],P1);d.line([ox,oy+15,ox+15,oy+15],P0)
    ox,oy=7*T,3*T;d.rectangle([ox,oy,ox+15,oy+15],(8,8,14))
    im.save(A+'tiles/%s_tiles.png'%name)
W,H=480,270
def sky(name,top,bot,stars=0,moon=None,glowc=None,clouds=None,extra=None):
    random.seed(len(name)*7);a=np.zeros((H,W,3),np.float32)
    for y in range(H): a[y]=np.array(top)*(1-y/H)+np.array(bot)*(y/H)
    img=Image.fromarray(a.astype(np.uint8));d=ImageDraw.Draw(img)
    for _ in range(stars):
        x,y=random.randint(0,W-1),random.randint(0,150);c=random.randint(90,200);d.point((x,y),(c,c,min(255,c+30)))
    if moon:
        mx,my,r=moon;g=Image.new('L',(W,H),0);ImageDraw.Draw(g).ellipse([mx-r*2.2,my-r*2.2,mx+r*2.2,my+r*2.2],110);g=g.filter(ImageFilter.GaussianBlur(22))
        img=Image.composite(Image.new('RGB',(W,H),glowc or (110,120,160)),img,g);d=ImageDraw.Draw(img)
        d.ellipse([mx-r,my-r,mx+r,my+r],(226,226,208));d.ellipse([mx-r*.5,my-r*.6,mx,my-r*.1],(204,204,188));d.ellipse([mx+r*.2,my+r*.1,mx+r*.55,my+r*.45],(204,204,188))
    if clouds:
        for _ in range(7):
            x,y=random.randint(-40,W),random.randint(30,150);w=random.randint(70,160)
            for k in range(5): d.ellipse([x+k*w//6,y+random.randint(-4,4),x+k*w//6+w//3,y+10+random.randint(0,6)],clouds)
    if extra: extra(img,d)
    img.save(A+'background/%s_sky.png'%name)
def layer(name,which,fn):
    random.seed(len(name)*13+len(which));i=Image.new('RGBA',(W,H));d=ImageDraw.Draw(i);fn(i,d);i.save(A+'background/%s_%s.png'%(name,which))
def tree(d,x,base,h,col,branches=4):
    w=max(2,h//14);d.polygon([(x-w,base),(x-w//2,base-h),(x+w//2,base-h),(x+w,base)],col)
    for k in range(branches):
        y=base-h*random.uniform(.45,.95);s=random.choice([-1,1]);L=random.randint(h//6,h//3)
        d.line([x,y,x+s*L,y-L*random.uniform(.4,.9)],col,max(1,w//2))
        d.line([x+s*L*.6,y-L*.4,x+s*L*.9,y-L*1.1],col,1)
# ================= 森 =================
tiles('forest',((20,16,18),(44,34,30),(62,48,40),(84,66,52),(110,88,68)),'earth',cap=((52,74,48),(92,120,70),(36,52,38)),back=((14,16,20),(24,28,30),(34,40,40)),pillar=((16,14,16),(34,28,28),(48,40,38),(60,52,48)))
sky('forest',(14,18,34),(46,52,70),stars=70,moon=(110,60,20),glowc=(120,130,150),clouds=(34,38,58))
def f(i,d):
    for x in range(0,W,14): tree(d,x+random.randint(-5,5),H,random.randint(70,150),(24,28,44),3)
    d.rectangle([0,236,W,H],(24,28,44))
layer('forest','far',f)
def f(i,d):
    for x in range(10,W,60): tree(d,x+random.randint(-12,12),H,random.randint(150,230),(12,13,22),6)
    for x in range(30,W,75):
        y=256;d.rectangle([x,y-14,x+8,y],(12,13,22));d.pieslice([x,y-19,x+8,y-9],180,360,(12,13,22))
        if random.random()<.5: d.line([x+20,y,x+20,y-18],(12,13,22),2);d.line([x+15,y-12,x+25,y-12],(12,13,22),2)
    d.rectangle([0,254,W,H],(12,13,22))
layer('forest','near',f)
# ================= 地下牢 =================
tiles('dungeon',((14,20,20),(32,44,42),(46,62,58),(64,84,76),(92,116,104)),'brick',cap=((56,76,66),(96,124,104),(40,58,50)),accent=(60,140,90))
sky('dungeon',(8,12,14),(16,26,28))
def f(i,d):
    for x in range(-20,W,96):
        d.rectangle([x,0,x+18,H],(14,22,24));d.pieslice([x+18,40,x+96,150],180,360,(14,22,24));d.rectangle([x+18,0,x+96,95],(14,22,24));d.pieslice([x+26,56,x+88,150],180,360,(0,0,0,0))
        for yy in range(110,H,3): d.point((x+56+random.randint(-20,20),yy),(22,36,36))
layer('dungeon','far',f)
def f(i,d):
    for x in range(20,W,120):
        for k in range(0,40,8): d.rectangle([x+k,60,x+k+2,H],(8,12,14))
        d.rectangle([x-4,60,x+40,64],(8,12,14));d.rectangle([x-4,150,x+40,154],(8,12,14))
    for x in range(70,W,160): d.line([x,0,x,random.randint(60,130)],(8,12,14),2)
layer('dungeon','near',f)
# ================= 大聖堂 =================
tiles('cathedral',((30,28,38),(66,62,76),(88,84,98),(120,116,128),(164,160,168)),'block',cap=((132,126,134),(186,180,180),(98,94,106)),accent=(150,110,60),wood=((40,22,26),(92,40,44),(136,64,60),(190,150,90)))
sky('cathedral',(18,14,30),(44,34,56))
def f(i,d):
    cols=[(150,50,60),(60,90,160),(190,150,70),(70,140,110),(130,70,150)]
    for x in range(20,W,115):
        d.rectangle([x-8,0,x+68,H],(26,22,38));d.pieslice([x,40,x+60,120],180,360,(14,12,22));d.rectangle([x,80,x+60,230],(14,12,22))
        for yy in range(52,226,12):
            for xx in range(x+3,x+57,11):
                if 80<=yy or (xx-x-30)**2+(yy-80)**2<30**2: d.rectangle([xx,yy,xx+8,yy+9],random.choice(cols) if random.random()<.8 else (20,18,30))
        d.line([x+30,42,x+30,230],(14,12,22),2)
    g=Image.new('RGBA',(W,H),(18,14,30,120));i.alpha_composite(g)
layer('cathedral','far',f)
def f(i,d):
    for x in range(-10,W,140):
        d.rectangle([x,0,x+14,H],(12,10,20));d.rectangle([x-4,0,x+18,10],(12,10,20));d.rectangle([x-4,H-16,x+18,H],(12,10,20))
        d.arc([x+14,-60,x+140,80],0,180,(12,10,20),5)
    for x in range(60,W,140):
        d.line([x,0,x,70],(12,10,20));d.ellipse([x-9,66,x+9,78],(12,10,20))
        for k in(-7,0,7): d.point((x+k,64),(250,200,110))
layer('cathedral','near',f)
# ================= 鍛冶場 =================
tiles('forge',((20,10,12),(46,26,28),(64,36,36),(92,52,46),(134,80,62)),'rock',cap=((98,56,48),(160,96,70),(70,38,36)),accent=(255,120,30),back=((16,8,10),(32,16,18),(46,24,24)),wood=((20,20,26),(56,56,66),(84,84,98),(130,130,146)),pillar=((16,14,18),(44,42,50),(66,64,74),(96,94,108)))
def ex(img,d):
    g=Image.new('L',(W,H),0);ImageDraw.Draw(g).ellipse([-80,200,W+80,360],160);g=g.filter(ImageFilter.GaussianBlur(40));img.paste(Image.composite(Image.new('RGB',(W,H),(230,90,30)),img,g))
sky('forge',(16,6,10),(70,22,18),extra=ex)
def f(i,d):
    x=0
    while x<W:
        w=random.randint(40,90);h=random.randint(60,170);d.polygon([(x-10,H),(x+w*.3,H-h),(x+w*.6,H-h*.8),(x+w+10,H)],(36,14,16));x+=w
    for x in range(40,W,130):
        for y in range(H-80,H,2): d.point((x+random.randint(-2,2),y),(240,110,40))
layer('forge','far',f)
def f(i,d):
    for x in range(30,W,150):
        d.rectangle([x,0,x+10,H],(14,6,8));d.rectangle([x-20,90,x+30,100],(14,6,8))
        for y in range(0,90,8): d.ellipse([x+40,y,x+45,y+7],outline=(14,6,8))
        d.polygon([(x+34,90),(x+52,90),(x+46,112),(x+40,112)],(14,6,8))
    d.rectangle([0,H-10,W,H],(14,6,8))
layer('forge','near',f)
# ================= 王墓 =================
tiles('tomb',((22,34,54),(52,78,112),(74,106,144),(112,152,188),(176,212,236)),'ice',cap=((190,214,232),(240,248,255),(140,176,208)),accent=(120,220,255),back=((14,22,38),(28,42,66),(40,60,90)),wood=((24,34,54),(70,96,130),(110,140,176),(170,200,226)))
def ex(img,d):
    a=Image.new('RGBA',(W,H),(0,0,0,0));da=ImageDraw.Draw(a)
    for k in range(3):
        pts=[(x,40+k*22+math.sin(x*.02+k)*18) for x in range(0,W+1,8)]
        da.line(pts,(80,220,190,70) if k%2==0 else (120,150,240,60),9)
    a=a.filter(ImageFilter.GaussianBlur(7));img.paste(Image.alpha_composite(img.convert('RGBA'),a).convert('RGB'))
sky('tomb',(8,14,34),(38,62,96),stars=110,extra=ex)
def f(i,d):
    x=0
    while x<W:
        w=random.randint(24,60);h=random.randint(60,190);d.polygon([(x,H),(x+w*.5,H-h),(x+w,H)],(30,48,78));d.line([x+w*.5,H-h,x+w*.62,H],(48,72,108));x+=int(w*.8)
layer('tomb','far',f)
def f(i,d):
    for x in range(10,W,110):
        d.rectangle([x,0,x+12,H],(12,20,36));d.pieslice([x+12,60,x+110,170],180,360,(12,20,36));d.rectangle([x+12,0,x+110,115],(12,20,36));d.pieslice([x+22,78,x+100,170],180,360,(0,0,0,0))
        for k in range(x+16,x+106,9): d.polygon([(k,115 if abs(k-x-61)>38 else 80),(k+2,125+random.randint(0,22) if abs(k-x-61)>38 else 80),(k+4,115 if abs(k-x-61)>38 else 80)],(60,90,130))
layer('tomb','near',f)
# 城のファイル名もそろえる
for n in('sky','far_castle','near_castle'):
    src=A+'background/%s.png'%n
    if os.path.exists(src): Image.open(src).save(A+'background/castle_%s.png'%({'sky':'sky','far_castle':'far','near_castle':'near'}[n]))
# 確認
names=['forest','dungeon','cathedral','forge','tomb'];p=Image.new('RGB',(W*2,H*3))
for k,n in enumerate(names):
    c=Image.open(A+'background/%s_sky.png'%n).convert('RGBA');c.alpha_composite(Image.open(A+'background/%s_far.png'%n));c.alpha_composite(Image.open(A+'background/%s_near.png'%n))
    t=Image.open(A+'tiles/%s_tiles.png'%n);c.alpha_composite(t.resize((256,256),0).crop((0,0,256,128)),(0,0));p.paste(c.convert('RGB'),(k%2*W,k//2*H))
p.save('/tmp/themes.png')
