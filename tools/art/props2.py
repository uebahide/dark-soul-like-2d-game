import os,random,math
from PIL import Image,ImageDraw
P=os.path.expanduser('~/dark-castle-game/assets/props/');random.seed(5)
def new(w,h): im=Image.new('RGBA',(w,h));return im,ImageDraw.Draw(im)
OUT=(14,11,20)
def outline(im):
    import numpy as np
    a=np.array(im);M=a[...,3]>0;Q=np.pad(M,1);o=(Q[:-2,1:-1]|Q[2:,1:-1]|Q[1:-1,:-2]|Q[1:-1,2:])&~M;a[o]=(*OUT,255);return Image.fromarray(a)
G=[(48,52,62),(84,90,104),(128,136,150),(176,184,196)]
# 墓石
im,d=new(18,26);d.rectangle([3,8,14,25],G[1]);d.pieslice([3,2,14,14],180,360,G[1]);d.line([4,8,4,24],G[2]);d.arc([3,2,14,14],180,270,G[2]);d.line([13,9,13,25],G[0]);d.line([8,8,8,16],G[0]);d.line([6,11,10,11],G[0]);d.rectangle([1,23,16,25],G[0]);d.point((6,20),G[0]);d.point((11,18),G[0]);outline(im).save(P+'gravestone.png')
im,d=new(18,30);d.rectangle([7,2,10,29],G[1]);d.rectangle([2,8,15,11],G[1]);d.line([7,2,7,29],G[2]);d.line([2,8,15,8],G[2]);d.line([10,3,10,29],G[0]);d.rectangle([4,27,13,29],G[0]);outline(im).save(P+'cross.png')
# 吊り檻
im,d=new(26,48);R=[(40,34,30),(84,70,56),(130,110,86)]
d.line([13,0,13,10],R[1]);d.rectangle([4,10,21,13],R[1]);d.rectangle([4,40,21,43],R[1]);d.line([4,10,21,10],R[2])
for x in(5,9,13,17,20): d.line([x,13,x,40],R[1])
d.ellipse([9,30,15,36],(190,186,160));d.point((11,32),OUT);d.point((13,32),OUT);outline(im).save(P+'cage.png')
# 鐘
im,d=new(34,44);B=[(96,70,30),(160,122,50),(220,180,90),(250,226,150)]
d.line([17,0,17,8],G[1]);d.rectangle([13,6,20,9],B[0]);d.polygon([(11,10),(22,10),(26,30),(30,36),(3,36),(7,30)],B[1]);d.polygon([(11,10),(14,10),(10,30),(6,36),(3,36),(7,30)],B[2]);d.line([12,12,9,28],B[3]);d.rectangle([3,34,30,36],B[0]);d.ellipse([14,36,19,41],B[0]);outline(im).save(P+'bell.png')
# 金床
im,d=new(26,18);d.polygon([(1,3),(24,3),(20,8),(16,9),(16,13),(21,17),(4,17),(9,13),(9,9),(5,8)],G[1]);d.line([1,3,24,3],G[3]);d.line([2,4,22,4],G[2]);d.line([5,17,20,17],G[0]);outline(im).save(P+'anvil.png')
# 石の棺
im,d=new(44,22);I=[(40,60,90),(74,106,146),(120,160,200),(190,220,244)]
d.rectangle([2,8,41,21],I[1]);d.polygon([(0,8),(4,3),(39,3),(43,8)],I[2]);d.line([4,3,39,3],I[3]);d.line([2,21,41,21],I[0]);d.line([2,14,41,14],I[0])
for x in(10,22,34): d.line([x,10,x,12],I[3]);d.line([x-1,11,x+1,11],I[3])
outline(im).save(P+'sarcophagus.png')
# 氷の結晶（光る）
im,d=new(18,28);d.polygon([(9,0),(15,10),(12,27),(5,27),(2,10)],I[2]);d.polygon([(9,0),(9,27),(5,27),(2,10)],I[3]);d.line([9,2,12,26],(240,252,255));d.polygon([(13,16),(17,20),(15,27),(12,27)],I[1]);outline(im).save(P+'crystal.png')
# 石碑（技を覚える）
im,d=new(26,36);d.polygon([(3,35),(3,8),(8,2),(18,2),(22,8),(22,35)],G[1]);d.line([4,8,4,34],G[2]);d.line([8,2,18,2],G[3]);d.line([21,9,21,35],G[0])
for y in(10,15,20,25): d.line([8,y,17,y],(110,230,250));d.point((random.randint(8,17),y+2),(110,230,250))
d.rectangle([0,33,25,35],G[0]);outline(im).save(P+'skill_stone.png')
# 炎の吹き出し（4コマ、各16x48）
im,d=new(64,48)
for f in range(4):
    ox=f*16
    for y in range(47,2,-1):
        k=(47-y)/45;w=6*(1-k)**.7+math.sin(y*.5+f*1.6)*1.2*(k)
        cx=ox+8+math.sin(y*.3+f*1.9)*1.5*k
        col=(255,240,170) if k<.25 else (255,170,50) if k<.6 else (220,80,30)
        d.line([cx-w,y,cx+w,y],col+(255 if k<.8 else 170,))
        if k<.5: d.line([cx-w*.4,y,cx+w*.4,y],(255,250,220))
im.save(P+'flame.png')
im,d=new(16,8);d.rectangle([2,2,13,7],G[0]);d.rectangle([4,0,11,3],G[1]);d.line([4,0,11,0],G[2]);d.rectangle([6,0,9,1],(20,10,10));outline(im).save(P+'nozzle.png')
# 動く足場・くずれる床
im,d=new(48,12);d.rectangle([0,0,47,8],G[1]);d.line([0,0,47,0],G[3]);d.line([0,1,47,1],G[2]);d.line([0,8,47,8],G[0])
for x in(4,23,43): d.point((x,4),G[0]);d.point((x,3),G[3])
d.polygon([(6,9),(41,9),(36,11),(11,11)],G[0]);im.save(P+'platform.png')
im,d=new(32,12);d.rectangle([0,0,31,9],G[1]);d.line([0,0,31,0],G[3]);d.line([0,9,31,9],G[0]);d.line([10,1,13,5],G[0]);d.line([13,5,11,9],G[0]);d.line([22,0,20,4],G[0]);d.line([20,4,24,9],G[0]);d.line([4,3,6,7],G[0])
d.polygon([(3,10),(8,11),(12,10)],G[0]);d.polygon([(18,10),(24,11),(28,10)],G[0]);im.save(P+'falling_floor.png')
# 弾：魔法の玉・火の玉・氷の槍・光の刃
def orb(name,c0,c1,c2):
    im,d=new(14,14);d.ellipse([1,1,12,12],c0+(150,));d.ellipse([3,3,10,10],c1);d.ellipse([5,5,8,8],c2);im.save(P+name+'.png')
orb('orb',(120,60,200),(190,130,255),(250,235,255));orb('fireball',(220,70,20),(255,160,50),(255,245,190))
im,d=new(18,7);d.polygon([(0,3),(12,0),(17,3),(12,6)],(150,210,245));d.polygon([(2,3),(12,1),(16,3)],(235,250,255));im.save(P+'ice_shard.png')
im,d=new(22,26)
for k,(c,a) in enumerate([((90,200,255),130),((180,240,255),230),((255,255,255),255)]):
    d.arc([-14+k*2,1+k,19-k,24-k],-70,70,c+(a,),3-k if k<2 else 1)
im.save(P+'light_blade.png')
# 飾り：枯れ木（森）
im,d=new(40,64);Wd=[(20,16,20),(40,32,34),(60,50,48)]
d.polygon([(16,63),(18,20),(22,20),(25,63)],Wd[1]);d.line([18,22,17,63],Wd[2]);d.line([20,30,6,10],Wd[1],2);d.line([21,24,34,6],Wd[1],2);d.line([10,16,4,18],Wd[1]);d.line([30,12,37,14],Wd[1]);d.line([20,20,20,6],Wd[1],2);d.line([20,10,25,2],Wd[1]);d.line([8,13,8,5],Wd[1])
outline(im).save(P+'dead_tree.png')
print('ok')
# ---- 通り道のとびら（色は後からつける）・ひびの床・氷の壁・水晶でひらく とびら ----
im,d=new(34,50)
d.rectangle([2,6,31,49],G[1]);d.pieslice([2,-8,31,22],180,360,G[1]);d.rectangle([6,12,27,49],(10,8,18));d.pieslice([6,0,27,24],180,360,(10,8,18))
for y in range(10,49,3): d.line([9,y,24,y],(60,60,80) if y%2 else (40,40,60))
d.ellipse([11,18,22,40],(120,120,150));d.ellipse([13,22,20,36],(200,200,230));d.ellipse([15,26,18,32],(255,255,255))
d.line([2,49,31,49],G[0]);d.line([3,10,3,48],G[2]);d.arc([2,-8,31,22],180,270,G[3])
outline(im).save(P+'passage.png')
im,d=new(48,16);ST=[(52,50,58),(92,88,98),(132,126,138)]
d.rectangle([0,0,47,15],ST[1]);d.line([0,0,47,0],ST[2]);d.line([0,15,47,15],ST[0])
for pts in ([(6,0),(10,5),(8,9),(13,15)],[(22,0),(20,4),(25,8),(23,12),(27,15)],[(38,0),(41,6),(37,10),(40,15)],[(10,5),(16,6)],[(25,8),(31,7),(34,10)],[(41,6),(45,8)]):
    d.line(pts,(18,14,22));
for x in (3,17,30,44): d.point((x,3),ST[2]);d.point((x+1,11),ST[0])
im.save(P+'cracked_floor.png')
im,d=new(16,48);I2=[(60,100,150),(110,160,210),(170,210,240),(230,246,255)]
d.rectangle([0,0,15,47],I2[1]+(230,));d.polygon([(0,0),(6,0),(2,20),(0,24)],I2[2]);d.polygon([(9,10),(15,6),(15,30),(11,40)],I2[0]+(230,))
d.line([4,4,2,18],I2[3]);d.line([7,22,5,44],I2[3]);d.line([12,8,13,26],I2[2]);d.line([0,47,15,47],I2[0])
im.save(P+'ice_wall.png')
