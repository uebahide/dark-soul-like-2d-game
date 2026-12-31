import json,sys,os
sys.path.insert(0,os.path.dirname(__file__))
from rig import *
O=os.path.expanduser('~/dark-castle-game/assets/sprites/')
steel=((58,64,84),(112,122,146),(188,198,214));blade=((120,130,150),(200,210,222),(250,252,255))
def knight(c,h,s,p,R):
    x,y=h
    c.part([('poly',[(x-1*s,y-4*s),(x-5.5*s,y-6*s),(x-8*s-p['cape']*.05,y-3*s),(x-6*s,y-1*s),(x-3*s,y-1.5*s)])],R['plume'])
    c.part([('ell',(x,y-.3*s),3.9*s,4.2*s),('poly',[(x-3*s,y),(x+3.6*s,y),(x+2.8*s,y+4*s),(x-2.4*s,y+4*s)])],R['helm'])
    c.part([('limb',(x+.6*s,y-.2*s),(x+3.6*s,y-.2*s),1.1*s,1.1*s)],((10,8,14),)*3,False)
    c.px(x+2.6*s,y-.2*s,(255,214,140))
    # 細かい描きこみ（主人公の2倍の絵だけ）：面ほおの ふち・息ぬきの穴・首まわりの板・びょう
    H_=R['helm']
    c.line((x-.2*s,y-1.25*s),(x+3.8*s,y-1.15*s),.5*s,-.18,H_);c.line((x+.2*s,y+.95*s),(x+3.5*s,y+.95*s),.5*s,-.15,H_)
    for dx in (1.5,2.2,2.9): c.line((x+dx*s,y+1.7*s),(x+dx*s,y+2.9*s),.35*s,-.28,H_)
    c.line((x-2.7*s,y+2.5*s),(x+.6*s,y+3.0*s),.5*s,-.18,H_)
    c.line((x-2.6*s,y-2.2*s),(x-.2*s,y-4.0*s),.45*s,.10,H_)
    c.stud((x-.7*s,y-.1*s),.36*s,.24,H_);c.stud((x-1.6*s,y+1.6*s),.32*s,.2,H_)
def hollow(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y),3.3*s,3.9*s)],R['skin'])
    c.part([('poly',[(x-4*s,y+.2*s),(x-3.8*s,y-3.4*s),(x-.5*s,y-5.2*s),(x+3*s,y-3.8*s),(x+4.2*s,y-.8*s),(x-1*s,y-1.2*s)])],R['helm'])
    c.px(x+2*s,y+.6*s,(255,70,40));c.px(x+3*s,y+.6*s,(150,30,20))
def hood(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x+.4*s,y+.3*s),3*s,3.6*s)],((8,6,12),)*3,False)
    c.part([('poly',[(x-4.4*s,y+4*s),(x-4.6*s,y-1*s),(x-2*s,y-5*s),(x+1.6*s,y-5.2*s),(x+3.6*s,y-2.6*s),(x+1*s,y-2.4*s),(x-.4*s,y+1*s),(x+.6*s,y+4.4*s)])],R['cape'])
    c.px(x+1.8*s,y-.2*s,(255,190,70));c.px(x+2.8*s,y-.2*s,(200,110,40))
def bucket(c,h,s,p,R):
    x,y=h
    c.part([('poly',[(x-3.8*s,y+4*s),(x-4*s,y-3.6*s),(x-1*s,y-5*s),(x+3.4*s,y-4.2*s),(x+4.4*s,y+.4*s),(x+3.2*s,y+4*s)])],R['helm'])
    c.part([('limb',(x+.4*s,y-.8*s),(x+4*s,y-.8*s),.9*s,.9*s)],((10,8,14),)*3,False)
    c.part([('limb',(x+2.2*s,y-3.6*s),(x+2.4*s,y+3*s),.8*s,.8*s)],R['trim'],False)
    c.px(x+3.2*s,y-.8*s,(255,60,50));c.px(x+2.1*s,y-.8*s,(255,60,50))
    for d in(-1,1): c.part([('poly',[(x-1.5*s,y-4*s),(x-3.5*s+d*1.5*s,y-9*s),(x+.6*s,y-4.6*s)])],R['bone'])
def king(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y),3.4*s,4.2*s),('poly',[(x-2*s,y+1*s),(x+3.2*s,y+1*s),(x+2.4*s,y+4.6*s),(x-1*s,y+4.4*s)])],R['bone'])
    c.part([('ell',(x+1.6*s,y+.2*s),1*s,1.1*s)],((12,6,8),)*3,False)
    c.part([('poly',[(x-.6*s,y+3*s),(x+2.8*s,y+3*s),(x+1.6*s,y+9*s),(x+.4*s,y+7*s),(x-.4*s,y+8*s)])],R['beard'])
    pts=[(x-4*s,y-2*s),(x-5*s,y-7.5*s),(x-2.8*s,y-5*s),(x-1.6*s,y-9.5*s),(x+.2*s,y-5.4*s),(x+1.8*s,y-9*s),(x+2.6*s,y-5*s),(x+5*s,y-7*s),(x+4*s,y-1.6*s)]
    c.part([('poly',pts)],R['crown'])
    for dx in(0,1,2): c.px(x+1.2*s+dx-.5,y+.2*s,(255,150,50))
    c.px(x+1.6*s,y+.2*s-1,(255,235,170))
PL=dict(real=1,s=1.15,leg=9.5,torso=10.2,arm=7.2,bulk=.92,headS=.86,head=knight,shield=1,weapon=dict(kind='sword',len=17,w=2.6),slashcol=((150,190,235),(240,250,255)),
 ramps=dict(armor=steel,helm=((58,64,85),(112,122,147),(188,198,215)),boot=((44,48,64),(88,96,116),(150,160,178)),cloth=((60,20,30),(112,34,42),(166,58,56)),cape=((74,16,28),(140,30,40),(196,58,52)),plume=((100,20,30),(178,40,46),(232,86,70)),trim=((150,110,50),(206,162,84),(240,210,130)),shield=((40,46,70),(70,80,116),(130,144,180)),blade=blade,wood=((60,40,30),(92,62,42),(130,92,60))))
run=[P(lean=16,legF=48,knF=-14,legB=-38,knB=-40,armF=-30,elF=45,armB=45,elB=50,wep=-40,cape=48,dy=0),
     P(lean=17,legF=22,knF=-6,legB=-14,knB=-88,armF=-10,elF=45,armB=20,elB=60,wep=-30,cape=42,dy=0),
     P(lean=16,legF=-12,knF=-10,legB=28,knB=-70,armF=10,elF=45,armB=-5,elB=60,wep=-25,cape=50,dy=-1),
     P(lean=16,legF=-38,knF=-40,legB=48,knB=-14,armF=25,elF=45,armB=-25,elB=60,wep=-20,cape=46,dy=0),
     P(lean=17,legF=-14,knF=-88,legB=22,knB=-6,armF=10,elF=45,armB=-5,elB=60,wep=-28,cape=42,dy=0),
     P(lean=16,legF=28,knF=-70,legB=-12,knB=-10,armF=-10,elF=45,armB=20,elB=60,wep=-34,cape=50,dy=-1)]
crouch=dict(legF=62,knF=-95,legB=10,knB=-95)
def rolls(n): return [P(lean=70,legF=100,knF=-125,legB=80,knB=-120,armF=60,elF=80,armB=60,elB=80,wep=-60+0,cape=20,rot=i*360/n+20,dy=2.5,head=1) for i in range(n)]
lun=dict(legF=44,knF=-26,legB=-40,knB=-8)
def deaths(e={}): return [P(lean=-14,armF=40,elF=20,wep=80,cape=5,**e),P(lean=10,legF=60,knF=-100,legB=5,knB=-85,armF=20,elF=20,wep=75,**e),P(lean=26,legF=40,knF=-110,legB=-10,knB=-80,armF=40,elF=20,wep=85,**e),P(lean=52,legF=20,knF=-100,legB=-10,knB=-80,armF=60,elF=20,wep=88,**e),P(lean=80,legF=-60,knF=-22,legB=-70,knB=-16,armF=85,elF=10,armB=70,elB=10,wep=90,cape=-60,dy=1.5,**e),P(lean=88,legF=-82,knF=-6,legB=-86,knB=-3,armF=90,elF=0,armB=80,elB=10,wep=90,cape=-80,dy=.5,**e)]
pl=dict(idle=(8,1,cyc([P(),P(lean=4.6,armF=21,elF=37,cape=12,dy=.35,wep=64,head=.15),P(lean=5.2,armF=22,elF=38,cape=15,dy=.7,wep=62,head=.25,knF=-12,knB=-14),P(lean=4.5,armF=20.5,cape=11,dy=.3,wep=63.5,head=.1)],8)),
 run=(18,1,cyc(run,12)),
 jump=(16,0,seq([P(lean=18,legF=62,knF=-84,legB=-30,knB=-2,armF=-24,elF=50,armB=66,elB=38,cape=22,wep=20,dy=-0.5),P(lean=10,legF=80,knF=-112,legB=-20,knB=-26,armF=24,elF=44,armB=96,elB=24,cape=-12,wep=34,head=0.2,dy=-3.3),P(lean=5,legF=74,knF=-118,legB=40,knB=-112,armF=46,elF=30,armB=84,elB=24,cape=6,wep=40,head=0.2,dy=-8.6)],6)),
 fall=(12,0,seq([P(lean=3,legF=62,knF=-94,legB=26,knB=-84,armF=56,elF=24,armB=80,elB=20,cape=34,wep=48,dy=-5.2),P(lean=1,legF=36,knF=-46,legB=-4,knB=-42,armF=60,elF=22,armB=92,elB=16,cape=66,wep=58,dy=-1.8),P(lean=0,legF=22,knF=-18,legB=-14,knB=-24,armF=66,elF=18,armB=104,elB=12,cape=92,wep=62,head=-0.2,dy=-0.5)],6)),
 roll=(16,0,rolls(7)),
 attack1=(15,0,[P(lean=-4,armF=140,elF=30,wep=205,legF=20,legB=-20),P(lean=-8,armF=165,elF=30,wep=235,legF=18,legB=-26),P(lean=14,armF=100,elF=10,wep=110,slash=(225,110),cape=30,**lun),P(lean=20,armF=55,elF=8,wep=42,slash=(150,45),cape=36,**lun),P(lean=18,armF=50,elF=8,wep=36,cape=26,**lun),P(lean=10,armF=35,elF=25,wep=50,cape=14,legF=26,knF=-16,legB=-26)]),
 attack2=(15,0,[P(lean=14,armF=10,elF=10,wep=-10,legF=26,knF=-16,legB=-26),P(lean=16,armF=-14,elF=10,wep=-45,legF=26,knF=-16,legB=-26),P(lean=12,armF=70,elF=8,wep=80,slash=(-30,80),cape=30,**lun),P(lean=4,armF=120,elF=10,wep=150,slash=(50,150),cape=34,**lun),P(lean=2,armF=126,elF=10,wep=160,cape=22,**lun),P(lean=4,armF=70,elF=30,wep=120,legF=26,knF=-16,legB=-26)]),
 attack3=(15,0,[P(lean=-4,armF=-10,elF=100,wep=90,legF=20,legB=-20),P(lean=-10,armF=-40,elF=125,wep=90,legF=14,legB=-30),P(lean=-10,armF=-44,elF=130,wep=90,legF=14,legB=-30),P(lean=24,armF=88,elF=2,wep=90,trail=30,cape=50,legF=56,knF=-40,legB=-52,knB=-2),P(lean=24,armF=88,elF=2,wep=90,trail=14,cape=44,legF=56,knF=-40,legB=-52,knB=-2),P(lean=22,armF=84,elF=6,wep=90,cape=30,legF=54,knF=-38,legB=-50,knB=-2),P(lean=10,armF=50,elF=30,wep=80,legF=30,knF=-20,legB=-28)]),
 heavy=(12,0,[P(lean=-4,armF=150,elF=20,wep=200,armB=140,elB=20),P(lean=-12,armF=175,elF=20,wep=240,armB=160,elB=20,legF=10,legB=-30),P(lean=-14,armF=180,elF=20,wep=248,armB=165,elB=20,legF=10,legB=-30),P(lean=-14,armF=182,elF=20,wep=250,armB=165,elB=20,legF=10,legB=-30),P(lean=22,armF=110,elF=6,wep=110,slash=(250,110),cape=45,legF=56,knF=-40,legB=-52,knB=-2),P(lean=32,armF=58,elF=4,wep=50,slash=(170,50),cape=50,legF=58,knF=-44,legB=-54,knB=-2),P(lean=32,armF=56,elF=4,wep=48,cape=36,legF=58,knF=-44,legB=-54,knB=-2),P(lean=26,armF=50,elF=10,wep=48,cape=26,legF=54,knF=-40,legB=-48,knB=-2),P(lean=12,armF=35,elF=25,wep=55,legF=28,knF=-18,legB=-26)]),
 guard=(6,1,[P(lean=8,armB=50,elB=45,shield=1,armF=-20,elF=40,wep=20,legF=28,knF=-24,legB=-26,knB=-10),P(lean=9,armB=50,elB=46,shield=1,armF=-20,elF=40,wep=20,legF=28,knF=-26,legB=-26,knB=-10)]),
 heal=(8,0,[P(armF=60,elF=50,wep=0,),P(lean=-4,armF=100,elF=70,flask=1),P(lean=-10,armF=112,elF=78,flask=1,head=-.5),P(lean=-12,armF=114,elF=82,flask=1,head=-.8),P(lean=-12,armF=112,elF=80,flask=1,head=-.8),P(lean=-4,armF=70,elF=60,flask=1),P()]),
 hurt=(10,0,[P(lean=-22,head=-1,armF=50,elF=30,armB=40,wep=100,legF=34,knF=-6,legB=-6,cape=-20),P(lean=-14,head=-.5,armF=40,elF=30,armB=30,wep=85,legF=28,knF=-6,legB=-10,cape=-6)]),
 death=(9,0,deaths()),
 rest=(3,1,[P(lean=14,legF=78,knF=-88,legB=-8,knB=-84,armF=40,elF=30,wep=4,cape=6,head=.6),P(lean=15,legF=78,knF=-88,legB=-8,knB=-84,armF=40,elF=30,wep=4,cape=8,head=.8)]))
for n in ('heal',):
    fps,l,ps=pl[n]
    for q in ps: q.setdefault('flask',0)
nosword=dict(PL);meta={}
meta['player']=sheet(PL,pl,128,96,88,O+'player.png')
# --- 亡者の兵 ---
SO=dict(s=1,head=hollow,weapon=dict(kind='sword',len=14,w=2.8,guard=2),skirt=1,bulk=.86,pauldron=2.2,slashcol=((190,150,120),(255,235,205)),
 ramps=dict(armor=((62,52,46),(112,96,80),(166,146,118)),helm=((66,56,54),(118,102,92),(172,152,130)),skin=((84,86,70),(140,142,110),(186,188,146)),boot=((54,44,40),(92,76,66),(134,112,92)),cloth=((40,44,40),(74,80,68),(108,114,92)),trim=((80,60,40),(128,98,60),(170,138,86)),blade=((90,84,84),(156,148,142),(214,206,192)),wood=((50,34,26),(84,58,40),(116,84,56))))
st=dict(lean=14,head=.6,armF=20,elF=30,armB=20,elB=30,wep=40,legF=20,knF=-24,legB=-16,knB=-20)
wk=[P(**{**st,'legF':28,'knF':-14,'legB':-26,'knB':-20}),P(**{**st,'legF':6,'knF':-10,'legB':0,'knB':-50,'dy':-.5}),P(**{**st,'legF':-26,'knF':-20,'legB':28,'knB':-14}),P(**{**st,'legF':0,'knF':-50,'legB':6,'knB':-10,'dy':-.5})]
S=lambda **k:P(**{**st,**k})
def atk(): return dict(
 attack=(11,0,[S(armF=120,wep=190),S(lean=2,armF=160,wep=230),S(lean=-2,armF=170,wep=240),S(lean=-2,armF=172,wep=242),S(lean=26,armF=95,elF=8,wep=100,slash=(240,100),**lun),S(lean=30,armF=50,elF=8,wep=38,slash=(150,38),**lun),S(lean=30,armF=46,elF=8,wep=36,**lun),S(lean=24,armF=40,wep=40,**lun),S()]),
 attack2=(11,0,[S(armF=-10,wep=-20),S(lean=20,armF=-30,wep=-60),S(lean=20,armF=-34,wep=-66),S(lean=16,armF=80,elF=6,wep=86,slash=(-60,86),**lun),S(lean=10,armF=120,elF=8,wep=150,slash=(40,150),**lun),S(lean=10,armF=122,wep=152,**lun),S(armF=60,wep=80)]))
so=dict(idle=(4,1,cyc([S(),S(lean=17,dy=.6,wep=36)],4)),walk=(8,1,cyc(wk,6)),**atk(),hurt=(10,0,[S(lean=-18,head=-1,armF=60,wep=100,legF=34,knF=-6),S(lean=-8,armF=50,wep=80,legF=28,knF=-6)]),death=(9,0,deaths()))

def bright(ch,k):
    ch['ramps']={n:tuple(tuple(min(255,int(v*k)) for v in c) for c in r) for n,r in ch['ramps'].items()}
bright(SO,1.3)
meta['soldier']=sheet(SO,so,96,72,66,O+'soldier.png')
# --- 弓兵 ---
AR=dict(s=1,head=hood,bow=1,bulk=.82,pauldron=2,slashcol=SO['slashcol'],capeL=15,capeW=6,ramps=dict(armor=((40,50,50),(72,88,84),(112,130,118)),boot=((46,38,36),(80,66,58),(118,98,82)),cloth=((36,46,44),(62,78,70),(94,112,98)),cape=((30,44,44),(54,76,72),(86,112,100)),trim=((80,60,40),(128,98,60),(170,138,86)),wood=((92,60,36),(150,102,60),(204,154,96))))
A=lambda **k:P(**{**dict(lean=4,armF=20,elF=40,armB=60,elB=10,wep=90,legF=18,knF=-10,legB=-18,knB=-10,glow=0),**k})
ar=dict(idle=(4,1,cyc([A(armB=30,elB=20,wep=60),A(armB=32,elB=20,wep=60,dy=.6)],4)),
 walk=(8,1,cyc([A(armB=30,elB=20,wep=60,legF=28,knF=-14,legB=-26,knB=-20),A(armB=30,elB=20,wep=60,legF=4,legB=0,knB=-50),A(armB=30,elB=20,wep=60,legF=-26,knF=-20,legB=28,knB=-14),A(armB=30,elB=20,wep=60,legF=0,knF=-50,legB=4)],6)),
 attack=(9,0,[A(armB=80,elB=8,armF=70,elF=30),A(armB=88,elB=2,armF=70,elF=20,glow=1),A(armB=90,elB=0,armF=20,elF=80,glow=1),A(lean=-2,armB=90,elB=0,armF=-10,elF=110,glow=1),A(lean=-3,armB=90,elB=0,armF=-20,elF=120,glow=1),A(lean=-3,armB=90,elB=0,armF=-20,elF=120,glow=1),A(lean=2,armB=90,elB=0,armF=-40,elF=70),A(armB=80,elB=0,armF=-20,elF=60),A(armB=50,elB=10)]),
 hurt=(10,0,[A(lean=-18,head=-1,armF=60,legF=34),A(lean=-8,armF=50,legF=28)]),death=(9,0,deaths()))
bright(AR,1.4)
meta['archer']=sheet(AR,ar,96,72,66,O+'archer.png')
# --- 重騎士 ---
HK=dict(s=1.4,head=bucket,shield=1.25,weapon=dict(kind='sword',len=18,w=3.6,guard=3),bulk=1.12,pauldron=3.6,capeL=16,capeW=7,slashcol=((210,120,110),(255,225,205)),
 ramps=dict(armor=((38,38,50),(76,76,94),(136,136,154)),helm=((44,44,56),(84,84,102),(146,146,164)),boot=((32,32,42),(62,62,78),(110,110,128)),cloth=((46,20,48),(80,34,78),(120,58,112)),cape=((38,16,44),(68,28,72),(106,50,106)),trim=((120,50,40),(178,78,54),(224,126,86)),shield=((44,34,48),(78,62,82),(130,108,130)),blade=((100,96,104),(168,164,172),(226,222,226)),wood=((50,34,26),(84,58,40),(116,84,56)),bone=((130,116,96),(190,174,144),(230,218,188))))
H=lambda **k:P(**{**dict(lean=6,armF=16,elF=30,armB=40,elB=45,wep=40,legF=18,knF=-14,legB=-18,knB=-10,shield=1,cape=8),**k})
hk=dict(idle=(4,1,cyc([H(),H(lean=8,dy=.5)],4)),walk=(7,1,cyc([H(legF=28,knF=-14,legB=-26,knB=-20),H(legF=4,legB=0,knB=-46),H(legF=-26,knF=-20,legB=28,knB=-14),H(legF=0,knF=-46,legB=4)],6)),
 attack=(10,0,[H(armF=140,wep=200,shield=0),H(lean=-8,armF=172,wep=240,shield=0),H(lean=-10,armF=178,wep=246,shield=0),H(lean=-10,armF=178,wep=246,shield=0),H(lean=-10,armF=178,wep=248,shield=0),H(lean=22,armF=95,elF=8,wep=100,slash=(246,100),shield=0,**lun),H(lean=30,armF=52,elF=8,wep=44,slash=(160,44),shield=0,**lun),H(lean=30,armF=50,elF=8,wep=42,shield=0,**lun),H(lean=26,armF=48,elF=8,wep=42,shield=0,**lun),H()]),
 attack2=(10,0,[H(armB=20,elB=30,lean=-6),H(armB=0,elB=60,lean=-12),H(armB=0,elB=60,lean=-12),H(armB=84,elB=8,lean=26,cape=40,**lun),H(armB=84,elB=8,lean=26,cape=30,**lun),H(armB=70,elB=14,lean=18,**lun),H()]),
 hurt=(10,0,[H(lean=-18,head=-1,armF=60,wep=100,shield=0,legF=34,knF=-6),H(lean=-8,armF=50,wep=80,shield=0)]),death=(8,0,deaths()))
bright(HK,1.25)
meta['heavy']=sheet(HK,hk,144,104,96,O+'heavy.png')
# --- ボス ---
BO=dict(s=2.3,head=king,weapon=dict(kind='sword',len=27,w=4.4,guard=4.2),bulk=1.05,pauldron=3.9,capeL=19,capeW=10,skirt=1.7,fuller=1,slashcol=((230,110,50),(255,232,180)),
 ramps=dict(armor=((40,34,44),(78,68,82),(142,126,136)),pauld=((56,46,52),(104,88,92),(176,154,146)),boot=((32,28,36),(62,54,66),(108,96,108)),cloth=((48,18,24),(88,30,34),(134,54,48)),cape=((40,14,24),(76,24,34),(118,42,44)),trim=((124,82,36),(186,132,62),(236,190,108)),blade=((70,62,72),(126,116,126),(204,192,192)),wood=((50,34,26),(84,58,40),(116,84,56)),bone=((124,112,96),(184,170,142),(226,214,186)),crown=((86,80,78),(146,136,128),(214,204,190)),beard=((96,92,96),(150,146,146),(204,200,194))))
B=lambda **k:P(**{**dict(lean=8,armF=18,elF=26,armB=16,elB=40,wep=58,legF=18,knF=-14,legB=-20,knB=-10,cape=10),**k})
bl=dict(legF=44,knF=-28,legB=-42,knB=-6)
bo=dict(idle=(5,1,cyc([B(),B(lean=11,dy=.5,wep=55,cape=14)],6)),
 walk=(8,1,cyc([B(legF=30,knF=-14,legB=-28,knB=-20,cape=22),B(legF=4,legB=0,knB=-50,cape=18),B(legF=-28,knF=-20,legB=30,knB=-14,cape=24),B(legF=0,knF=-50,legB=4,cape=18)],8)),
 slash=(12,0,[B(armF=130,wep=195),B(lean=-6,armF=165,wep=232),B(lean=-10,armF=175,wep=246),B(lean=-10,armF=176,wep=248),B(lean=-10,armF=177,wep=250),B(lean=20,armF=100,elF=8,wep=112,slash=(250,112),cape=40,**bl),B(lean=28,armF=55,elF=6,wep=48,slash=(165,48),cape=46,**bl),B(lean=28,armF=52,elF=6,wep=44,cape=34,**bl),B(lean=22,armF=44,elF=12,wep=46,cape=22,**bl),B()]),
 sweep=(12,0,[B(lean=16,armF=0,wep=-20,**bl),B(lean=20,armF=-24,wep=-60,**bl),B(lean=20,armF=-28,wep=-68,**bl),B(lean=20,armF=-28,wep=-70,**bl),B(lean=14,armF=70,elF=6,wep=84,slash=(-65,84),cape=40,**bl),B(lean=2,armF=118,elF=8,wep=152,slash=(30,152),cape=44,**bl),B(lean=0,armF=122,elF=8,wep=160,cape=30,**bl),B(armF=70,wep=110)]),
 thrust=(12,0,[B(lean=-4,armF=-10,elF=100,wep=90),B(lean=-12,armF=-44,elF=130,wep=90),B(lean=-14,armF=-48,elF=134,wep=90),B(lean=-14,armF=-50,elF=136,wep=90),B(lean=-14,armF=-50,elF=136,wep=90),B(lean=26,armF=88,elF=2,wep=90,trail=40,cape=56,**bl),B(lean=26,armF=88,elF=2,wep=90,trail=24,cape=50,**bl),B(lean=24,armF=84,elF=6,wep=90,cape=36,**bl),B(lean=14,armF=50,elF=20,wep=76,**bl),B()]),
 leap=(10,0,[B(lean=20,legF=60,knF=-80,legB=20,knB=-80,armF=150,wep=210),B(lean=0,armF=175,elF=8,wep=215,legF=50,knF=-80,legB=-20,knB=-50,cape=-10),B(lean=6,armF=178,elF=8,wep=222,legF=50,knF=-90,legB=-10,knB=-60,cape=30),B(lean=10,armF=178,elF=8,wep=225,legF=50,knF=-90,legB=-10,knB=-60,cape=60)]),
 slam=(12,0,[B(lean=40,armF=70,elF=4,wep=52,slash=(210,52),legF=66,knF=-80,legB=-30,knB=-40,cape=60),B(lean=42,armF=62,elF=4,wep=48,legF=66,knF=-80,legB=-30,knB=-40,cape=40),B(lean=42,armF=62,elF=4,wep=48,legF=66,knF=-80,legB=-30,knB=-40,cape=30),B(lean=36,armF=56,elF=4,wep=48,legF=56,knF=-66,legB=-26,knB=-30),B(lean=20)]),
 roar=(8,0,[B(lean=16,head=1),B(lean=-6,head=-.6,armF=60,elF=20,wep=120,armB=60),B(lean=-16,head=-1.2,armF=100,elF=20,wep=160,armB=-60,elB=20,cape=30),B(lean=-18,head=-1.2,armF=104,elF=20,wep=164,armB=-64,elB=20,cape=36),B(lean=-16,head=-1.2,armF=100,elF=20,wep=160,armB=-60,elB=20,cape=30),B(lean=-18,head=-1.2,armF=104,elF=20,wep=164,armB=-64,elB=20,cape=36),B()]),
 stagger=(6,1,[B(lean=34,head=1,legF=78,knF=-88,legB=-8,knB=-84,armF=40,elF=20,wep=20),B(lean=37,head=1,legF=78,knF=-88,legB=-8,knB=-84,armF=42,elF=20,wep=20)]),
 death=(6,0,[B(lean=-14,armF=50,wep=90),B(lean=20,legF=78,knF=-88,legB=-8,knB=-84,armF=30,wep=60),*deaths()[2:]]))
meta['boss']=sheet(BO,bo,240,190,180,O+'boss.png')
# --- コウモリ ---
def bat(f,dead=0,atk=0):
    c=Canvas(48,40);x,y=24,20;w=[-9,-3,6,2][f%4] if not dead else 6
    r=((36,24,46),(70,46,82),(120,84,130))
    for sx in(-1,1):
        c.part([('poly',[(x+sx*2,y-1),(x+sx*8,y+w-3),(x+sx*17,y+w*1.1),(x+sx*13,y+w*.7+4),(x+sx*9,y+w*.4+3),(x+sx*6,y+5),(x+sx*2,y+4)])],r)
    c.part([('ell',(x,y+1),4,5)],((44,30,54),(84,56,94),(140,100,146)))
    c.part([('poly',[(x-4,y-2),(x-4,y-8),(x-1,y-4),(x+1,y-4),(x+4,y-8),(x+4,y-2)])],r)
    if not dead: c.px(x,y-1,(255,80,60));c.px(x+3,y-1,(255,80,60));
    if atk: c.px(x+1,y+2,(255,255,240));c.px(x+3,y+2,(255,255,240))
    c.outline();return c.img().rotate(180*dead)
fr=[bat(i) for i in range(4)]+[bat(3,0,1),bat(2,0,1)]+[bat(0)]+[bat(1,1)]*2
im=Image.new('RGBA',(48*9,40));[im.paste(f,(i*48,0)) for i,f in enumerate(fr)];im.save(O+'bat.png')
meta['bat']=dict(w=48,h=40,cols=9,anims=dict(idle=dict(start=0,n=4,fps=9,loop=1),walk=dict(start=0,n=4,fps=11,loop=1),attack=dict(start=4,n=2,fps=8,loop=1),hurt=dict(start=6,n=1,fps=8,loop=0),death=dict(start=7,n=2,fps=8,loop=0)))

# ================= 追加：主人公の技 =================
pl['plunge']=(8,1,[P(lean=6,armF=30,elF=-20,wep=5,armB=30,elB=-10,legF=40,knF=-80,legB=10,knB=-70,cape=150),P(lean=6,armF=32,elF=-22,wep=4,armB=30,elB=-10,legF=42,knF=-82,legB=8,knB=-70,cape=165)])
pl['dash']=(8,1,[P(lean=44,armF=-40,elF=20,wep=-70,armB=60,elB=20,legF=-30,knF=-20,legB=-60,knB=-10,cape=85,trail=10),P(lean=44,armF=-40,elF=20,wep=-70,armB=60,elB=20,legF=-34,knF=-20,legB=-56,knB=-10,cape=90,trail=16)])
pl['aim']=(6,1,[P(lean=6,armF=84,elF=6,armB=30,elB=40,legF=24,knF=-18,legB=-24,knB=-8,cape=14,nowep=1),P(lean=7,armF=86,elF=5,armB=30,elB=42,legF=24,knF=-19,legB=-24,knB=-8,cape=16,nowep=1)])   # サブ武器：道具を前にかまえる（剣は描かない）
pl['guard_walk']=(7,1,cyc([P(lean=8,armB=50,elB=45,shield=1,armF=-20,elF=40,wep=20,legF=30,knF=-20,legB=-24,knB=-8,cape=10),P(lean=9.5,armB=52,elB=47,shield=1,armF=-20,elF=42,wep=23,legF=14,knF=-30,legB=2,knB=-60,cape=15),P(lean=8,armB=50,elB=45,shield=1,armF=-20,elF=40,wep=20,legF=-24,knF=-8,legB=30,knB=-20,cape=10),P(lean=9.5,armB=48,elB=44,shield=1,armF=-20,elF=38,wep=17,legF=2,knF=-60,legB=14,knB=-30,cape=15)],8));pl['jump2']=(18,0,seq([P(lean=-6,legF=8,knF=-3,legB=-10,knB=-5,armF=-26,elF=24,armB=-18,elB=26,cape=-24,wep=96,head=0.4,dy=0.1),P(lean=-2,legF=14,knF=-8,legB=-14,knB=-8,armF=-10,elF=30,armB=4,elB=30,cape=10,wep=80,head=0.2,dy=-0.1),P(lean=8,legF=58,knF=-78,legB=-8,knB=-56,armF=40,elF=36,armB=104,elB=22,cape=52,wep=44,dy=-4.8),P(lean=12,legF=86,knF=-124,legB=46,knB=-116,armF=52,elF=30,armB=122,elB=18,cape=78,wep=36,head=0.2,dy=-9.0)],6));pl['throw']=(12,0,[P(lean=-8,armF=196,elF=40,armB=40,elB=40,legF=16,legB=-22,cape=4,nowep=1),P(lean=-12,armF=214,elF=50,armB=50,elB=40,legF=12,legB=-28,cape=0,nowep=1),P(lean=14,armF=100,elF=10,armB=10,elB=50,cape=30,nowep=1,**lun),P(lean=20,armF=44,elF=8,armB=-10,elB=50,cape=36,nowep=1,**lun)]);pl['land']=(14,0,seq([P(lean=20,legF=58,knF=-92,legB=6,knB=-90,armF=32,elF=50,armB=30,elB=40,cape=-25,wep=40,head=.5),P(lean=14,legF=40,knF=-60,legB=-4,knB=-56,armF=24,elF=42,cape=0,wep=52,head=.3),P(lean=6,legF=18,knF=-18,legB=-13,knB=-20,armF=21,cape=14,wep=62)],4));pl['sprint']=(20,1,cyc([dict(q,lean=q['lean']+13,legF=q['legF']*1.16,legB=q['legB']*1.16,armF=q['armF']*1.25-12,armB=q['armB']*1.2,cape=q['cape']+30,wep=q['wep']-22,head=.6) for q in run],12));pl['charge']=(8,1,cyc([P(lean=0,armB=84,elB=8,armF=-14,elF=24,wep=18,legF=24,knF=-18,legB=-22,knB=-8,cape=20,head=.2),P(lean=-1,armB=87,elB=5,armF=-16,elF=26,wep=16,legF=24,knF=-20,legB=-22,knB=-9,cape=28,head=.2)],4))   # サブ武器：腕をふって投げる・ふり下ろす（剣は描かない）
pl['get']=(9,0,[P(lean=2,armF=64,elF=48,head=-.2,nowep=1),P(lean=-3,armF=126,elF=26,head=-.5,cape=-4,nowep=1,legF=20,legB=-18),P(lean=-7,armF=177,elF=8,head=-.9,cape=-12,dy=-.6,nowep=1,legF=20,legB=-20,armB=28,elB=34),P(lean=-6,armF=174,elF=6,head=-.8,cape=-6,nowep=1,legF=20,legB=-20,armB=30,elB=36),P(lean=-6.5,armF=175,elF=7,head=-.85,cape=-9,dy=.3,nowep=1,legF=20,legB=-20,armB=29,elB=35)])   # 何かを手に入れた：右手を高くかかげる（剣は描かない。物の絵は get_show.gd が手の上に出す）
meta['player']=sheet(PL,pl,128,96,88,O+'player.png')
# ================= 追加：新しい敵 =================
def skull(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y-.6*s),3.3*s,3.5*s),('poly',[(x-1.6*s,y+1*s),(x+3*s,y+1*s),(x+2.4*s,y+4*s),(x-.6*s,y+4*s)])],R['skin'])
    c.part([('ell',(x+1.6*s,y-.4*s),1.1*s,1.2*s)],((14,10,16),)*3,False);c.px(x+1.8*s,y-.4*s,(120,220,255))
    c.px(x+1*s,y+3*s,(20,14,20));c.px(x+2.4*s,y+3*s,(20,14,20))
def fish(c,h,s,p,R):
    x,y=h
    c.part([('poly',[(x-3.6*s,y+3.6*s),(x-4*s,y-2*s),(x-1*s,y-4.6*s),(x+3*s,y-3*s),(x+6*s,y+.6*s),(x+3*s,y+3*s)])],R['skin'])
    c.part([('poly',[(x-2*s,y-4*s),(x-5*s,y-8*s),(x+1.6*s,y-4.6*s)]),('poly',[(x-4*s,y-1*s),(x-7.5*s,y-.5*s),(x-4*s,y+2.6*s)])],R['fin'])
    c.part([('ell',(x+1.6*s,y-1*s),1.3*s,1.3*s)],((230,230,150),)*3,False);c.px(x+1.9*s,y-1*s,(10,10,10))
    c.part([('limb',(x+2.4*s,y+1.6*s),(x+5.4*s,y+1.4*s),.5*s,.5*s)],((20,20,26),)*3,False)
def mitre(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y),3.2*s,3.9*s)],R['bone'])
    c.part([('ell',(x+1.6*s,y+.2*s),.9*s,1*s)],((12,6,8),)*3,False);c.px(x+1.7*s,y+.2*s,(255,230,120))
    c.part([('poly',[(x-4*s,y-1.6*s),(x-3.6*s,y-8*s),(x,y-13*s),(x+3.6*s,y-8*s),(x+4*s,y-1.6*s)])],R['crown'])
    c.part([('limb',(x,y-11*s),(x,y-3*s),.7*s,.7*s),('limb',(x-3.4*s,y-3.4*s),(x+3.4*s,y-3.4*s),.7*s,.7*s)],R['trim'],False)
    c.part([('poly',[(x-3.6*s,y+1*s),(x-4.6*s,y+8*s),(x-2*s,y+7*s),(x-1*s,y+2*s)])],R['crown'])
def mask(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y),3.8*s,4.2*s)],R['helm'])
    for k in(-2,0,2): c.part([('limb',(x+k*s+1*s,y-3*s),(x+k*s+1*s,y+3.6*s),.5*s,.5*s)],((14,12,18),)*3,False)
    c.part([('limb',(x-3.6*s,y-.6*s),(x+3.8*s,y-.6*s),.8*s,.8*s)],R['trim'],False)
    c.px(x+2*s,y-2*s,(120,255,220));c.px(x+2*s+1,y-2*s,(120,255,220))
def horned(c,h,s,p,R):
    x,y=h
    for d in(-1,1): c.part([('poly',[(x+d*2*s,y-2.6*s),(x+d*7*s,y-4*s),(x+d*8.4*s,y-9*s),(x+d*4.6*s,y-5*s),(x+d*1*s,y-4*s)])],R['bone'])
    c.part([('ell',(x,y),3.8*s,4.2*s),('poly',[(x-2.4*s,y+1*s),(x+3.6*s,y+1*s),(x+3*s,y+4.8*s),(x-1.6*s,y+4.8*s)])],R['helm'])
    c.part([('limb',(x+.6*s,y-.4*s),(x+3.4*s,y-.4*s),1*s,1*s)],((255,150,40),)*3,False);c.px(x+2*s,y-.4*s,(255,240,180))
    c.part([('limb',(x+.4*s,y+3*s),(x+3*s,y+3*s),.6*s,.6*s)],((255,110,30),)*3,False)
def recol(base,**r):
    d=dict(base);d['ramps']=dict(base['ramps']);d['ramps'].update(r);return d
bone=((120,116,104),(186,182,160),(236,232,210))
SK=recol(SO,skin=bone,armor=bone,boot=bone,helm=bone,cloth=((50,44,52),(84,74,86),(120,108,120)));SK.update(head=skull,bulk=.6,pauldron=1.6,skirt=.7)
meta['skeleton']=sheet(SK,so,96,72,66,O+'skeleton.png')
FI=recol(SO,skin=((30,84,84),(52,136,124),(110,196,170)),fin=((120,60,40),(190,100,60),(240,160,90)),armor=((34,70,80),(58,112,116),(104,168,160)),boot=((30,60,66),(50,98,100),(92,150,140)),cloth=((60,50,30),(104,88,50),(150,130,80)),blade=((110,120,120),(180,190,186),(236,240,232)),wood=((70,50,34),(112,80,52),(156,116,76)))
FI.update(head=fish,weapon=dict(kind='spear',len=20,w=3),bulk=.9,slashcol=((120,200,190),(220,255,245)))
meta['fishman']=sheet(FI,so,96,72,66,O+'fishman.png')
SP=recol(SO,skin=((90,120,150),(150,186,214),(214,236,250)),helm=((60,90,130),(104,146,190),(170,208,236)),armor=((54,80,120),(94,134,180),(160,200,232)),boot=((44,66,100),(80,112,156),(134,172,208)),cloth=((36,50,84),(60,82,126),(100,128,170)),blade=((150,200,230),(210,240,255),(255,255,255)),wood=((60,80,110),(96,126,160),(140,172,204)),trim=((120,170,200),(180,220,240),(230,250,255)))
SP.update(weapon=dict(kind='spear',len=22,w=3.2),slashcol=((140,210,255),(235,250,255)))
meta['spearman']=sheet(SP,so,96,72,66,O+'spearman.png')
SM=recol(SO,skin=((90,60,50),(150,100,76),(200,150,110)),helm=((40,34,36),(74,62,62),(120,100,96)),armor=((50,36,34),(92,64,54),(148,104,80)),boot=((40,30,30),(70,52,48),(110,84,74)),cloth=((90,40,20),(150,70,30),(210,120,50)),blade=((70,66,72),(120,114,120),(180,172,176)),wood=((50,34,26),(84,58,40),(116,84,56)),trim=((170,80,30),(230,130,50),(255,190,100)))
SM.update(weapon=dict(kind='hammer',len=13,w=2.4),bulk=1.0,fuller=1,slashcol=((255,150,60),(255,236,190)))
bright(SM,1.3)
meta['smith']=sheet(SM,so,96,72,66,O+'smith.png')
PR=recol(SO,skin=((70,60,80),(120,104,130),(170,150,176)),armor=((80,70,100),(140,126,160),(200,190,214)),boot=((60,50,76),(100,88,120),(150,136,168)),cloth=((90,80,110),(150,138,170),(210,200,224)),cape=((70,40,90),(120,70,140),(170,110,186)),blade=((150,110,220),(210,170,255),(255,240,255)),wood=((90,70,40),(150,120,60),(210,180,100)),trim=((150,120,50),(210,176,80),(250,224,140)))
PR.update(head=hood,weapon=dict(kind='staff',len=15,w=1.8),bulk=.8,pauldron=1.8,capeL=14,capeW=6,skirt=1.5)
C=lambda **k:P(**{**dict(lean=4,armF=30,elF=30,armB=20,elB=30,wep=8,legF=14,knF=-8,legB=-14,knB=-8,cape=8),**k})
pr=dict(idle=(4,1,cyc([C(),C(dy=.6,cape=11)],4)),walk=(8,1,cyc([C(legF=24,knF=-12,legB=-22,knB=-18),C(legF=4,legB=0,knB=-44),C(legF=-22,knF=-18,legB=24,knB=-12),C(legF=0,knF=-44,legB=4)],6)),
 attack=(9,0,[C(armF=60,elF=40,wep=20),C(armF=110,elF=40,wep=10,lean=-4),C(armF=140,elF=30,wep=0,lean=-8,glow=1),C(armF=144,elF=30,wep=-2,lean=-8),C(armF=144,elF=30,wep=-2,lean=-8),C(armF=142,elF=30,wep=0,lean=-8),C(armF=80,elF=10,wep=70,lean=14),C(armF=70,elF=10,wep=74,lean=12),C()]),
 hurt=(10,0,[C(lean=-18,head=-1,armF=60,legF=34),C(lean=-8,armF=50,legF=28)]),death=(9,0,deaths()))
meta['priest']=sheet(PR,pr,96,72,66,O+'priest.png')
PA=recol(HK,armor=((120,116,110),(190,186,176),(244,240,228)),helm=((126,122,116),(196,192,182),(248,244,232)),boot=((100,96,92),(160,156,148),(214,210,200)),cloth=((30,50,110),(50,80,160),(90,130,210)),cape=((30,50,110),(50,80,160),(90,130,210)),trim=((150,110,40),(214,170,70),(250,220,130)),shield=((120,116,110),(190,186,176),(244,240,228)),bone=((150,110,40),(214,170,70),(250,220,130)))
PA['shield']=1.6
meta['paladin']=sheet(PA,hk,144,104,96,O+'paladin.png')
JA=recol(HK,armor=((40,56,54),(72,98,90),(120,150,134)),helm=((44,48,50),(80,86,88),(132,140,140)),boot=((34,44,44),(60,76,72),(100,120,110)),cloth=((70,50,30),(112,82,48),(160,124,76)),cape=((40,50,40),(66,82,62),(100,120,90)),trim=((110,70,40),(160,104,56),(210,150,90)),blade=((60,62,66),(104,108,112),(160,166,168)))
JA.update(head=mask,weapon=dict(kind='hammer',len=17,w=3.2),shield=0)
bright(JA,1.2)
meta['jailer']=sheet(JA,hk,144,104,96,O+'jailer.png')
# ---- ボス（人型）。灰冠の王と同じ動きに cast（飛び道具）を足す ----
bo2=dict(bo);bo2['cast']=(8,0,[B(lean=4,armF=60,elF=20,wep=40),B(lean=-6,armF=130,elF=20,wep=10,armB=-40,elB=20),B(lean=-10,armF=150,elF=14,wep=0,armB=-60,elB=20,cape=20),B(lean=-10,armF=152,elF=14,wep=-2,armB=-60,elB=20,cape=26),B(lean=12,armF=80,elF=6,wep=80,cape=34),B(lean=14,armF=70,elF=6,wep=84,cape=24),B()])
WA=recol(BO,armor=((30,54,58),(56,96,96),(104,150,140)),pauld=((40,60,60),(74,104,98),(126,160,146)),boot=((26,44,48),(48,78,80),(90,124,118)),cloth=((60,50,34),(100,84,54),(146,126,84)),cape=((24,50,56),(40,84,88),(70,124,120)),trim=((100,80,40),(150,120,60),(200,170,100)),blade=((50,56,60),(92,100,104),(150,160,160)),helm=((40,46,50),(76,84,88),(126,136,138)))
WA.update(head=mask,weapon=dict(kind='hammer',len=24,w=5),fuller=0,bulk=1.2,slashcol=((90,190,200),(220,255,250)))
bright(WA,1.25)
meta['boss_warden']=sheet(WA,bo2,240,190,180,O+'boss_warden.png')
BI=recol(BO,armor=((110,104,120),(176,170,186),(236,232,240)),pauld=((120,90,40),(190,150,70),(240,206,120)),boot=((80,74,96),(130,122,150),(186,180,204)),cloth=((70,34,90),(116,58,140),(166,100,190)),cape=((60,28,80),(100,50,126),(150,86,176)),trim=((140,104,40),(206,164,70),(250,214,120)),blade=((200,150,60),(250,210,110),(255,246,200)),wood=((110,84,40),(170,134,64),(226,190,110)),bone=((140,130,124),(200,190,178),(240,232,216)),crown=((130,124,140),(196,190,204),(244,240,248)))
BI.update(s=2.1,head=mitre,weapon=dict(kind='staff',len=26,w=3),fuller=0,bulk=.9,skirt=2.6,slashcol=((230,190,90),(255,250,210)))
meta['boss_bishop']=sheet(BI,bo2,240,190,180,O+'boss_bishop.png')
GI=recol(BO,armor=((36,26,28),(70,48,46),(124,84,70)),pauld=((50,30,26),(96,56,40),(170,100,60)),boot=((30,22,24),(58,40,40),(100,70,62)),cloth=((90,36,16),(160,70,24),(230,130,50)),cape=((60,20,14),(110,40,20),(170,70,30)),trim=((180,80,20),(240,140,40),(255,210,110)),blade=((40,34,38),(78,68,70),(130,114,110)),helm=((34,26,30),(66,50,52),(116,90,84)),bone=((90,70,60),(150,120,96),(200,170,136)))
GI.update(s=2.8,head=horned,weapon=dict(kind='hammer',len=24,w=5.4),fuller=1,bulk=1.25,capeL=12,slashcol=((255,140,40),(255,236,170)))
bright(GI,1.5)
meta['boss_giant']=sheet(GI,bo2,300,230,220,O+'boss_giant.png')
FK=recol(BO,armor=((40,60,96),(76,110,160),(150,190,230)),pauld=((60,90,130),(110,150,196),(190,220,246)),boot=((34,50,84),(64,92,136),(120,156,200)),cloth=((30,36,80),(50,62,130),(90,110,186)),cape=((24,30,70),(40,52,116),(70,92,166)),trim=((130,180,210),(190,226,244),(236,250,255)),blade=((120,170,210),(190,226,250),(255,255,255)),bone=((130,150,170),(190,208,224),(232,242,250)),crown=((120,170,210),(180,220,244),(240,252,255)),beard=((150,170,190),(204,220,232),(240,248,252)))
FK.update(s=2.4,fullercol=(120,230,255),slashcol=((110,200,255),(235,250,255)))
bright(FK,1.2)
meta['boss_first_king']=sheet(FK,bo2,260,200,190,O+'boss_first_king.png')
# ---- 狼（ふつうの狼とボスで同じ絵を、大きさを変えて使う）----
def wolf(s,W,H,g,legs=(0,0,0,0),pitch=0,head=0,mouth=0,dy=0,lie=0,col=None,tail=30,ox=0):
    c=Canvas(W,H);cx=W/2+ox*s;by=g-11*s+dy*s+lie*6*s
    r=col or ((62,64,80),(112,116,136),(176,182,198));r2=tuple(tuple(int(v*.7) for v in x) for x in r)
    pr=math.radians(pitch)
    def T(x,y): # 体の中心まわりに回す
        X=x*math.cos(pr)-y*math.sin(pr);Y=x*math.sin(pr)+y*math.cos(pr);return (cx+X*s,by+Y*s)
    def leg(x,y,a,rr,L=5.2):
        hp=T(x,y);k=add(hp,V(a,L*s*(1-lie*.6)));f=add(k,V(a*.3-12,L*s*(1-lie*.6)))
        f=(f[0],min(f[1],g-1));c.part([('limb',hp,k,2.6*s,2*s),('limb',k,f,2*s,1.5*s)],rr)
    leg(-6,1,legs[2],r2);leg(7,1,legs[0],r2)
    tb=T(-9,-2);c.part([('limb',tb,add(tb,V(-90-tail,8*s)),2.4*s,1.2*s)],r)
    c.part([('limb',T(-6,0),T(7,-1),5*s*1.9,5.6*s*1.9)],r)
    c.part([('limb',T(4,-4),T(-2,-5),4*s,3*s)],((60,62,76),(104,108,124),(160,166,180)) if not col else r)
    # たてがみ（ぎざぎざの毛）
    lt=((70,72,88),(120,124,142),(180,186,200)) if not col else tuple(tuple(min(255,int(v*1.25)) for v in x) for x in r)
    for k in range(6):
        x0=9-k*3.2;c.part([('poly',[T(x0,-5.5),T(x0-2.6,-7.6-(k%2)*1.0),T(x0-3.2,-5)])],lt if k%2 else r)
    for k in range(3):
        x0=9-k*2.4;c.part([('poly',[T(x0,3.5),T(x0-1.6,7+(k%2)),T(x0-2.6,3.5)])],r2)
    leg(-6,1,legs[3],r);leg(7,1,legs[1],r)
    hd=T(13,-5+head);nk=T(8,-3)
    c.part([('limb',nk,hd,5*s,4.4*s)],r)
    sn=add(hd,(5.4*s,1.4*s-mouth*1.2*s))
    c.part([('limb',hd,sn,3.6*s,2.2*s)],r)
    if mouth: c.part([('limb',add(hd,(1.5*s,2.2*s)),add(hd,(5*s,2.4*s+mouth*1.6*s)),1.8*s,1.2*s)],r2);c.px(sn[0]-1*s,sn[1]+1.6*s,(255,255,240))
    c.part([('poly',[add(hd,(-2.6*s,-2*s)),add(hd,(-2.2*s,-6.5*s)),add(hd,(.4*s,-2.6*s))])],r)
    e=add(hd,(1.6*s,-1*s))
    if lie<1:
        for k in range(max(1,int(s))): c.px(e[0]+k,e[1],(255,90,50))
    c.outline();return c.img()
def wolfsheet(name,s,W,H,g,anims,col=None,cols=8):
    fr=[];idx={}
    for n,(fps,loop,ps) in anims.items():
        idx[n]=dict(start=len(fr),n=len(ps),fps=fps,loop=loop);fr+=[wolf(s,W,H,g,col=col,**p) for p in ps]
    rows=(len(fr)+cols-1)//cols;im=Image.new('RGBA',(W*cols,H*rows))
    for i,f in enumerate(fr): im.paste(f,(i%cols*W,i//cols*H))
    im.save(O+name+'.png');meta[name]=dict(w=W,h=H,cols=cols,anims=idx)
wrun=[dict(legs=(40,-30,-40,30),dy=-1,tail=50),dict(legs=(10,-50,-10,50),dy=-2,pitch=-4,tail=60),dict(legs=(-30,-20,30,40),dy=-1,tail=50),dict(legs=(-40,30,40,-30),dy=0,tail=40),dict(legs=(-50,10,50,-10),dy=-1,pitch=4,tail=30),dict(legs=(-20,-30,20,30),dy=0,tail=40)]
wst=dict(legs=(8,-8,8,-8))
crouch_w=dict(legs=(40,30,-40,-30),dy=3,pitch=6,head=2)
wdeath=[dict(legs=(30,20,-30,-20),pitch=-10,head=-3,mouth=1),dict(legs=(60,50,-60,-50),dy=3,pitch=4,lie=.4),dict(legs=(80,70,-70,-80),dy=3,lie=.8,head=4),dict(legs=(85,80,-80,-85),dy=3,lie=1,head=5,tail=5)]
wa=dict(idle=(4,1,[dict(wst),dict(wst,dy=.6,head=.6,tail=36),dict(wst,dy=.6,head=.6,tail=40),dict(wst)]),walk=(12,1,wrun),
 attack=(11,0,[dict(crouch_w),dict(crouch_w,dy=4,mouth=1),dict(crouch_w,dy=4,mouth=1),dict(legs=(50,40,-50,-40),dy=-3,pitch=-12,mouth=2,tail=60),dict(legs=(55,45,-55,-45),dy=-4,pitch=-6,mouth=2,tail=60),dict(legs=(30,20,-20,-10),dy=-1,pitch=6,mouth=1),dict(wst)]),
 hurt=(10,0,[dict(legs=(-20,-30,20,10),pitch=-10,head=-3,mouth=1),dict(wst,pitch=-4)]),death=(8,0,wdeath))
wolfsheet('wolf',1,64,44,40,wa)
howl=[dict(wst,pitch=-6,head=-2),dict(legs=(10,0,20,10),pitch=-16,head=-8,mouth=2),dict(legs=(10,0,20,10),pitch=-18,head=-9,mouth=2),dict(legs=(10,0,20,10),pitch=-16,head=-8,mouth=2),dict(legs=(10,0,20,10),pitch=-18,head=-9,mouth=2),dict(wst,pitch=-6)]
wb=dict(idle=(4,1,wa['idle'][2]),walk=(10,1,wrun),
 slash=(12,0,[dict(crouch_w),dict(crouch_w,dy=4,mouth=1),dict(crouch_w,dy=4,mouth=1),dict(crouch_w,dy=4,mouth=2),dict(crouch_w,dy=4,mouth=2),dict(legs=(50,40,-50,-40),dy=-2,pitch=-10,mouth=2,ox=3),dict(legs=(55,45,-55,-45),dy=-2,pitch=-4,mouth=0,ox=4),dict(legs=(30,20,-20,-10),pitch=4,ox=2),dict(wst),dict(wst)]),
 sweep=(12,0,[dict(legs=(-30,-60,10,0),pitch=-14,head=-3),dict(legs=(-40,-90,10,0),pitch=-20,head=-4,mouth=1),dict(legs=(-40,-95,10,0),pitch=-20,head=-4,mouth=1),dict(legs=(-40,-95,10,0),pitch=-20,head=-4,mouth=1),dict(legs=(20,60,-10,-20),pitch=8,head=2,mouth=1,ox=2),dict(legs=(20,70,-10,-20),pitch=10,head=3,ox=2),dict(legs=(10,30,-10,-10),pitch=4),dict(wst)]),
 thrust=(12,0,[dict(crouch_w),dict(crouch_w,dy=5),dict(crouch_w,dy=5,mouth=1),dict(crouch_w,dy=5,mouth=1),dict(crouch_w,dy=5,mouth=2),dict(legs=(60,50,-60,-50),dy=-2,pitch=-4,mouth=2,tail=70),dict(legs=(-50,-40,50,40),dy=-2,pitch=2,mouth=2,tail=70),dict(legs=(60,50,-60,-50),dy=-2,pitch=-2,mouth=1,tail=60),dict(legs=(30,20,-20,-10),pitch=6),dict(wst)]),
 leap=(10,0,[dict(crouch_w,dy=5),dict(legs=(50,40,-50,-40),dy=-4,pitch=-24,mouth=1,tail=70),dict(legs=(40,30,-30,-40),dy=-6,pitch=-10,mouth=2,tail=60),dict(legs=(60,50,10,0),dy=-6,pitch=16,mouth=2,tail=40)]),
 slam=(12,0,[dict(legs=(60,50,-20,-30),dy=3,pitch=14,head=3,mouth=2),dict(legs=(50,40,-20,-30),dy=4,pitch=10,head=3,mouth=1),dict(legs=(40,30,-20,-30),dy=3,pitch=8,head=2),dict(legs=(20,10,-10,-20),dy=1,pitch=4),dict(wst)]),
 roar=(8,0,howl+[dict(wst)]),cast=(8,0,howl+[dict(wst)]),
 stagger=(6,1,[dict(legs=(70,60,-60,-70),dy=3,lie=.7,head=4,mouth=1),dict(legs=(72,62,-62,-72),dy=3,lie=.72,head=4.5,mouth=1)]),
 death=(6,0,wdeath+[wdeath[-1]]*2))
wolfsheet('boss_wolf',3.6,240,150,140,wb,col=((70,68,86),(124,122,144),(190,190,206)))
# ---- カラスと亡霊 ----
def crow(f,dead=0,atk=0):
    c=Canvas(48,40);x,y=24,20;w=[-8,-2,6,1][f%4] if not dead else 5
    r=((16,16,26),(40,40,58),(84,86,110))
    for sx in(-1,1):
        c.part([('poly',[(x+sx*2,y-1),(x+sx*9,y+w-2),(x+sx*18,y+w*1.2),(x+sx*15,y+w+3),(x+sx*11,y+w*.5+3),(x+sx*7,y+w*.3+4),(x+sx*2,y+3)])],r)
    c.part([('limb',(x-4,y+1),(x+3,y),3.6,4.4)],r);c.part([('poly',[(x-4,y),(x-10,y+3),(x-9,y-1)])],r)
    c.part([('ell',(x+5,y-2),2.6,2.4)],r);c.part([('poly',[(x+7,y-3),(x+11+atk,y-1),(x+7,y-.5)])],((120,90,40),(200,160,70),(240,210,120)),False)
    if not dead: c.px(x+5,y-3,(255,60,50))
    c.outline();return c.img().rotate(180*dead)
fr=[crow(i) for i in range(4)]+[crow(3,0,1),crow(2,0,1)]+[crow(0)]+[crow(1,1)]*2
im=Image.new('RGBA',(48*9,40));[im.paste(f,(i*48,0)) for i,f in enumerate(fr)];im.save(O+'crow.png')
meta['crow']=dict(meta['bat'])
def ghost(f,atk=0,fade=0):
    c=Canvas(48,56);x,y=24,22+[0,1,2,1][f%4]
    r=((70,110,150),(130,180,214),(214,240,255))
    sw=[0,1.5,0,-1.5][f%4]
    pts=[(x-6,y-6),(x-8,y+6),(x-9+sw,y+20),(x-5+sw,y+17),(x-2-sw,y+23),(x+2+sw,y+18),(x+6-sw,y+22),(x+8,y+6),(x+6,y-6)]
    c.part([('poly',pts),('ell',(x,y-6),6,7)],r)
    c.part([('limb',(x+5,y+2),(x+11+atk*4,y+3-atk*3),2.4,1.6)],r);c.part([('limb',(x-5,y+2),(x-10,y+6),2.4,1.6)],r)
    c.part([('ell',(x+2,y-6),3.6,4.4)],((10,14,30),)*3,False)
    c.px(x+2,y-7,(190,250,255));c.px(x+4,y-7,(190,250,255))
    if atk: c.px(x+3,y-3,(190,250,255))
    c.outline((30,50,90));a=c.a.copy();a[...,3]=(a[...,3]*(0.82-fade*.3)).astype(np.uint8);return Image.fromarray(a,'RGBA')
fr=[ghost(i) for i in range(4)]+[ghost(0,1),ghost(1,1)]+[ghost(0,0,.5)]+[ghost(1,0,1),ghost(2,0,2)]
im=Image.new('RGBA',(48*9,56));[im.paste(f,(i*48,0)) for i,f in enumerate(fr)];im.save(O+'ghost.png')
meta['ghost']=dict(meta['bat'],h=56,anims=dict(meta['bat']['anims'],idle=dict(start=0,n=4,fps=6,loop=1),walk=dict(start=0,n=4,fps=7,loop=1)))

# ================= 追加2：禍々しい敵 =================
def strip(name,W,H,anims):
    fr=[];idx={}
    for n,(fps,loop,ims) in anims.items():
        idx[n]=dict(start=len(fr),n=len(ims),fps=fps,loop=loop);fr+=ims
    cols=8;rows=(len(fr)+cols-1)//cols;im=Image.new('RGBA',(W*cols,H*rows))
    for k,f in enumerate(fr): im.paste(f,(k%cols*W,k//cols*H))
    im.save(O+name+'.png');meta[name]=dict(w=W,h=H,cols=cols,anims=idx)
FL=((96,40,52),(160,80,88),(214,140,136));FD=((60,24,36),(104,44,58),(150,80,90))
def eye(c,x,y,r,look=0,shut=0):
    if shut: c.part([('limb',(x-r,y),(x+r,y),1,1)],((30,10,16),)*3,False);return
    c.part([('ell',(x,y),r,r)],((190,180,150),(236,230,200),(255,255,240)))
    c.part([('ell',(x+look,y),r*.5,r*.5)],((150,20,20),)*3,False);c.px(x+look,y,(10,0,0))
# --- 見つめる肉塊（飛ぶ・目玉だらけ） ---
def gazer(f,atk=0,dead=0,hurt=0):
    c=Canvas(56,56);x,y=28,24+[0,1,2,1][f%4]+dead*10
    for k in range(5):   # たれさがる触手
        tx=x-8+k*4;sw=math.sin(f*1.6+k)*2.5
        c.part([('limb',(tx,y+8),(tx+sw*.5,y+15),2.2,1.6),('limb',(tx+sw*.5,y+15),(tx+sw,y+21+(k%2)*3-dead*4),1.6,.8)],FD)
    c.part([('ell',(x,y),12,10+hurt),('ell',(x-7,y-5),6,5),('ell',(x+7,y-4),6,6),('ell',(x+2,y+6),8,5)],FL)
    c.part([('ell',(x-9,y+3),3,2),('ell',(x+9,y+5),2.4,2)],FD)
    eye(c,x+1,y-1,5+atk,2 if not dead else 0,dead)
    for ex,ey,r in((-8,-5,2.4),(8,-5,2.6),(-5,6,2),(7,4,1.8),(-1,-8,1.6)): eye(c,x+ex,y+ey,r,1,dead or (hurt and r<2.5))
    if atk>1: c.part([('ell',(x+1,y-1),3,3)],((200,120,255),)*3,False)
    c.outline();return c.img()
strip('gazer',56,56,dict(idle=(6,1,[gazer(k) for k in range(4)]),walk=(8,1,[gazer(k) for k in range(4)]),attack=(8,0,[gazer(0,1),gazer(1,1),gazer(2,2),gazer(3,2),gazer(0,2),gazer(1,1),gazer(2)]),hurt=(8,0,[gazer(0,0,0,1)]),death=(8,0,[gazer(0,0,.3,1),gazer(1,0,.7),gazer(2,0,1)])))
# --- 這いずる屍（四つんばい・腕が長い） ---
PALE=((90,96,84),(150,156,130),(204,208,176));PD=((56,60,56),(96,100,90),(140,144,124))
def crawler(ph=0,lunge=0,dead=0,hurt=0,up=0):
    c=Canvas(72,44);g=40;x=34+lunge*5;y=g-9-up*3+dead*5
    a=math.sin(ph)*26;b=math.sin(ph+math.pi)*26
    def arm(sx,sy,ang,L,r):
        e=add((sx,sy),V(ang,L));h=add(e,V(ang-50,L));h=(h[0],min(h[1],g-1));c.part([('limb',(sx,sy),e,2.4,1.8),('limb',e,h,1.8,1.3)],r)
        for k in(-1,0,1): c.px(h[0]+2,h[1]+k,(220,220,190))
    arm(x-8,y+1,-20+b*.6,6,PD);arm(x+8,y-2,60+b-lunge*40,9,PD)
    c.part([('limb',(x-11,y+2),(x+8,y-3-up*2),7,8.6)],PALE)
    for k in range(4): c.part([('limb',(x-8+k*4,y-5-up*.5*k),(x-9+k*4,y-8-up*.5*k),1.2,.6)],((200,200,170),)*3,False)   # 背骨のとげ
    c.part([('limb',(x-10,y+1),(x-19,y+5+dead),4,2.4)],PD)
    arm(x-7,y+2,-10+a*.6,6,PALE);arm(x+9,y-1,50+a-lunge*50,9,PALE)
    hx,hy=x+13+lunge*2,y-6-up*3+hurt*2+dead*6
    c.part([('ell',(hx,hy),4.4,4.6)],PALE)
    c.part([('poly',[(hx,hy+1),(hx+5,hy+1+lunge),(hx+4,hy+5+lunge*3),(hx-1,hy+4)])],PD)   # たれた あご
    c.part([('ell',(hx+1.6,hy-.6),1.4,1.6)],((10,6,10),)*3,False)
    if not dead: c.px(hx+2,hy-1,(255,60,40))
    for k in range(3): c.px(hx+1+k*1.4,hy+3,(240,240,210))
    c.outline();return c.img()
strip('crawler',72,44,dict(idle=(4,1,[crawler(0),crawler(0,up=.3),crawler(0,up=.5),crawler(0,up=.3)]),walk=(10,1,[crawler(k*math.pi/3) for k in range(6)]),
 attack=(11,0,[crawler(0,-.6,up=1),crawler(0,-.8,up=1.6),crawler(0,-.8,up=1.6),crawler(1,1.4),crawler(1.2,1.8),crawler(1,1),crawler(0)]),hurt=(8,0,[crawler(0,-1,hurt=1),crawler(0,-.4)]),death=(8,0,[crawler(0,-.5,.3,1),crawler(0,0,.7),crawler(0,0,1),crawler(0,0,1.2)])))
# --- 墓蜘蛛 ---
def spider(ph=0,rear=0,dead=0,lunge=0):
    c=Canvas(64,44);g=40;x=30+lunge*6;y=g-12-rear*3+dead*6
    r=((30,22,40),(64,46,80),(110,84,130));r2=((20,14,28),(44,30,56),(80,58,96))
    for side,rr in((0,r2),(1,r)):
        for k in range(4):
            sw=math.sin(ph+k*1.6+side*math.pi)*3*(1-dead)
            bx=x-6+k*4.4;kx=bx+(k-1.5)*5+sw;ky=y-8-(k%2)*2+dead*8-rear*(3 if k>1 else 0)
            fx=kx+(k-1.5)*4+sw;fy_=g-1-(rear*9 if k>1 else 0) if not dead else y+2
            c.part([('limb',(bx,y),(kx,ky),1.6,1.2),('limb',(kx,ky),(fx,fy_),1.2,.7)],rr)
    c.part([('ell',(x-7,y-1),9,7.4)],r);c.part([('ell',(x+6,y+1-rear*2),5.4,4.6)],r)
    for k in range(3): c.part([('ell',(x-11+k*4,y-3),1.3,1.6)],((170,40,60),)*3,False)   # 背中のもよう（顔のよう）
    c.part([('limb',(x-10,y+1),(x-3,y+1),.7,.7)],((170,40,60),)*3,False)
    for ex,ey in((8,-1),(10,0),(8,2),(6,-2)): c.px(x+ex,y+ey-rear*2,(255,70,50) if not dead else (60,30,40))
    c.part([('limb',(x+10,y+2-rear*2),(x+13+lunge*2,y+5-rear*2),1.2,.6),('limb',(x+9,y+3-rear*2),(x+11+lunge*2,y+6-rear*2),1.2,.6)],((220,220,200),)*3,False)
    c.outline();return c.img().rotate(180) if dead>=1 else c.img()
strip('spider',64,44,dict(idle=(5,1,[spider(0),spider(.5),spider(1),spider(.5)]),walk=(14,1,[spider(k*1.05) for k in range(6)]),
 attack=(11,0,[spider(0,1),spider(0,1.6),spider(0,1.6),spider(1,0,0,1.5),spider(2,0,0,1.8),spider(1,0,0,.8),spider(0)]),hurt=(8,0,[spider(0,1.2)]),death=(8,0,[spider(0,1,.4),spider(0,0,.8),spider(0,0,1)])))
# --- つかむ手（地面や水から生える） ---
def hand(h=1,open_=1,grab=0,sway=0):
    c=Canvas(40,64);g=60;x=20+sway;L=34*h
    r=((70,84,70),(118,136,110),(170,186,150))
    top=(x+sway+grab*8,g-L+grab*10)
    c.part([('limb',(20,g),(20+sway*.5,g-L*.5),4.4,3.6),('limb',(20+sway*.5,g-L*.5),top,3.6,3)],r)
    for k in range(5):
        a=(k-2)*26*open_+90*0-grab*10;base=add(top,((k-2)*1.6,0));tip=add(base,V(180+a*-1,8*h*(1 if k!=0 and k!=4 else .8)))
        mid=add(base,V(180+a*-1,4.5*h));tip2=add(mid,V(180+a*-1+grab*70*(1 if k>1 else -1),4*h))
        c.part([('limb',base,mid,1.4,1.2),('limb',mid,tip2,1.2,.8)],r);c.px(tip2[0],tip2[1],(230,230,200))
    eye(c,top[0],top[1]+1,2.6,0,h<.5)
    for k in range(3): c.part([('ell',(17+k*3,g-4-k*5*h),1.6,1.2)],((60,24,36),)*3,False)
    c.outline();return c.img()
strip('hand',40,64,dict(idle=(5,1,[hand(.35,0),hand(.38,0,0,.5),hand(.35,0),hand(.38,0,0,-.5)]),walk=(5,1,[hand(.35,0),hand(.38,0)]),
 attack=(10,0,[hand(.6,.5),hand(1,1),hand(1.05,1.2),hand(1.05,1.2),hand(1,1,1),hand(.9,.6,1.6),hand(.9,.4,1.6),hand(.7,.4,.8),hand(.45,0)]),hurt=(8,0,[hand(.8,1.4,0,-2)]),death=(8,0,[hand(.8,1.4,0,-2),hand(.5,.6),hand(.25,0),hand(.12,0)])))
# --- 溶けた者（どろどろのかたまり） ---
def ooze(f=0,reach=0,dead=0,hurt=0):
    c=Canvas(64,52);g=48;x=30
    r=((70,30,20),(150,60,24),(240,130,40));hot=((200,90,20),(255,170,50),(255,236,150))
    sq=[0,1.5,3,1.5][f%4]*(1-dead);hh=20-sq-dead*14+hurt*2;ww=17+sq+dead*8
    c.part([('ell',(x,g-hh*.5),ww,hh*.5+1),('ell',(x-8,g-3),ww*.6,4),('ell',(x+9,g-3),ww*.6,4)],r)
    c.part([('ell',(x-2,g-hh*.62),ww*.55,hh*.26)],hot)
    if reach: c.part([('limb',(x+8,g-hh*.6),(x+16+reach*9,g-hh*.6-4+reach*5),4,2.6)],r);c.part([('ell',(x+17+reach*9,g-hh*.6-4+reach*5),3,3)],hot)
    # 中に浮かぶ頭蓋骨
    sx,sy=x+2,g-hh*.66
    if dead<1:
        c.part([('ell',(sx,sy),4.4,4.2),('poly',[(sx-2,sy+2),(sx+3,sy+2),(sx+2.4,sy+5.4),(sx-1.4,sy+5.4)])],((120,110,90),(190,180,150),(236,230,200)))
        c.part([('ell',(sx-1.4,sy),1.2,1.4),('ell',(sx+2,sy),1.2,1.4)],((20,8,8),)*3,False);c.px(sx+2,sy,(255,220,90));c.px(sx-1.4,sy,(255,220,90))
    for k in range(3): c.px(x-10+k*9+f%2,g-hh-2-k%2*3,(255,200,90))
    c.outline();return c.img()
strip('ooze',64,52,dict(idle=(5,1,[ooze(k) for k in range(4)]),walk=(7,1,[ooze(k) for k in range(4)]),
 attack=(10,0,[ooze(2),ooze(2,0,0,1),ooze(2,0,0,1.5),ooze(2,0,0,1.5),ooze(0,.6),ooze(0,1.4),ooze(0,1.4),ooze(1,.6),ooze(1)]),hurt=(8,0,[ooze(0,0,0,-2)]),death=(8,0,[ooze(0,0,.3),ooze(0,0,.6),ooze(0,0,.9),ooze(0,0,1)])))
# --- 首なしの騎士・膨れ屍（人型） ---
def nohead(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y+3.4*s),2.4*s,1.6*s)],((40,10,16),(90,20,30),(150,40,50)))
    for k,(dx,hh) in enumerate(((-1.6,5),(0,8),(1.6,6))):
        c.part([('poly',[(x+dx*s-1*s,y+3*s),(x+dx*s+(k-1)*s*.8,y+(3-hh)*s),(x+dx*s+1*s,y+3*s)])],((40,20,90),(110,60,200),(200,160,255)),False)
HL=recol(HK,armor=((30,28,40),(60,56,76),(112,106,130)),helm=((30,28,40),(60,56,76),(112,106,130)),boot=((26,24,34),(50,46,62),(90,84,104)),cloth=((60,14,24),(110,24,36),(160,50,56)),cape=((50,10,20),(96,20,32),(146,44,50)),trim=((90,60,140),(140,100,200),(200,170,250)),shield=((34,30,46),(64,58,82),(112,104,134)),blade=((90,70,130),(150,120,200),(220,200,255)))
HL.update(head=nohead,slashcol=((140,90,230),(236,220,255)));bright(HL,1.2)
meta['headless']=sheet(HL,hk,144,104,96,O+'headless.png')
def bloat_head(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y+1*s),3.4*s,3.6*s)],R['skin'])
    c.part([('ell',(x+1.6*s,y+.4*s),1.3*s,1.5*s)],((230,230,170),)*3,False);c.px(x+2*s,y+.4*s,(20,10,10))
    c.part([('limb',(x+.6*s,y+3*s),(x+3*s,y+3.2*s),.6*s,.6*s)],((30,10,14),)*3,False)
    c.part([('ell',(x-2.4*s,y-1.6*s),1.6*s,1.4*s),('ell',(x+.4*s,y-3*s),1.2*s,1*s)],((120,130,60),(170,180,90),(214,220,130)))
BL=recol(SO,skin=((70,90,60),(120,146,96),(176,196,140)),armor=((80,100,66),(132,156,104),(186,204,150)),helm=((70,90,60),(120,146,96),(176,196,140)),boot=((56,66,50),(96,110,84),(140,154,120)),cloth=((60,50,40),(100,84,64),(144,124,96)),blade=((80,76,70),(130,124,110),(184,176,156)))
BL.update(head=bloat_head,bulk=1.9,torso=10,pauldron=3.4,skirt=1.2,weapon=dict(kind='hammer',len=11,w=2.2),slashcol=((170,200,90),(240,250,190)))
meta['bloated']=sheet(BL,so,96,72,66,O+'bloated.png')

# ================= 追加3：死神・オーク・トロール・竜 =================
def reaper(f=0,sw=0,dead=0,hurt=0):
    # sw: 鎌の角度（0=かまえ、1=ふりかぶり、2=ふりぬき）
    c=Canvas(96,88);x,y=44,34+[0,1,2,1][f%4]+dead*14
    R=((16,14,26),(38,34,56),(76,70,104));Bn=((130,126,110),(196,190,166),(240,236,214))
    wv=[0,1.5,0,-1.5][f%4]
    pts=[(x-7,y-8),(x-11,y+8),(x-13+wv,y+30),(x-8+wv,y+25),(x-4-wv,y+34),(x+1+wv,y+26),(x+6-wv,y+32),(x+10,y+10),(x+7,y-8)]
    c.part([('poly',pts)],R)
    ang=[-30,-150,60][sw] if not dead else 100
    hd=(x+12,y+4);
    tip=add(hd,V(ang+180,-26));butt=add(hd,V(ang+180,14))
    c.part([('limb',butt,tip,1.2,1.2)],((60,44,30),(104,78,52),(150,116,80)),False)
    bd=V(ang+180+78,22);bt=add(tip,bd);mid=add(tip,V(ang+180+50,13))
    c.part([('poly',[tip,add(tip,V(ang+180,-4)),mid,bt,add(mid,V(ang+180,3))])],((120,130,150),(200,210,222),(250,252,255)),True,.3)
    c.part([('limb',(x+4,y-2),hd,3,2.2)],R);c.part([('ell',hd,2,2)],Bn)
    c.part([('limb',(x-4,y-1),(x-10,y+8),3,2.2)],R)
    for k in(-1,0,1): c.part([('limb',(x-10,y+8),(x-12+k*2,y+13),.7,.5)],Bn,False)
    c.part([('poly',[(x-8,y-6),(x-9,y-16),(x-2,y-23),(x+7,y-20),(x+10,y-10),(x+6,y-5)])],R)
    if dead<1:
        c.part([('ell',(x+2,y-12),4.6,5.2),('poly',[(x,y-9),(x+6,y-9),(x+5,y-4),(x+1,y-4)])],Bn)
        c.part([('ell',(x+1,y-13),1.4,1.7),('ell',(x+5,y-13),1.3,1.6)],((8,4,10),)*3,False)
        c.px(x+1,y-13,(120,255,200));c.px(x+5,y-13,(120,255,200))
        for k in range(3): c.px(x+1.5+k*1.6,y-6,(30,20,30))
    c.outline()
    if sw==2 and not dead: c.slash((x+12,y+2),-60,110,18,34,((120,255,210),(230,255,245)))
    a=c.a.copy()
    if dead: a[...,3]=(a[...,3]*(1-dead*.35)).astype(np.uint8)
    return Image.fromarray(a,'RGBA')
strip('reaper',96,88,dict(idle=(6,1,[reaper(k) for k in range(4)]),walk=(8,1,[reaper(k) for k in range(4)]),
 attack=(10,0,[reaper(0,1),reaper(1,1),reaper(2,1),reaper(3,1),reaper(0,2),reaper(1,2),reaper(2,0),reaper(3,0)]),hurt=(8,0,[reaper(0,1,0,1)]),death=(7,0,[reaper(0,0,.3),reaper(1,0,.8),reaper(2,0,1.4),reaper(3,0,2)])))
def orc_head(c,h,s,p,R):
    x,y=h
    c.part([('ell',(x,y),3.8*s,4*s),('poly',[(x-1*s,y+1*s),(x+4.6*s,y+1.4*s),(x+4*s,y+4.6*s),(x-1*s,y+4.4*s)])],R['skin'])
    c.part([('poly',[(x-3*s,y-1*s),(x-7*s,y-3*s),(x-3.4*s,y+1.4*s)])],R['skin'])   # とがった耳
    c.part([('limb',(x+.6*s,y-1.2*s),(x+3.6*s,y-.6*s),.8*s,.6*s)],((20,12,10),)*3,False);c.px(x+2.4*s,y-.6*s,(255,200,60))
    for dx in(1.4,3.6): c.part([('poly',[(x+dx*s-.6*s,y+3.4*s),(x+dx*s,y+.8*s),(x+dx*s+.6*s,y+3.4*s)])],((200,196,170),(240,236,214),(255,255,240)),False)   # きば
    c.part([('poly',[(x-3.6*s,y-2*s),(x-2*s,y-5*s),(x+2.6*s,y-4.6*s),(x+3.4*s,y-2.4*s)])],R['helm'])
GS=((40,80,40),(70,128,60),(120,180,90))
OR=recol(SO,skin=GS,armor=((70,50,36),(116,84,56),(164,124,84)),helm=((60,60,66),(104,104,112),(160,160,170)),boot=((50,36,28),(84,60,44),(124,92,66)),cloth=((80,30,24),(130,50,36),(180,84,60)),blade=((90,90,96),(150,150,158),(210,210,216)),trim=((120,100,50),(170,146,76),(220,196,116)))
OR.update(s=1.25,head=orc_head,bulk=1.25,pauldron=3.2,weapon=dict(kind='hammer',len=12,w=3),slashcol=((200,220,140),(250,255,220)))
meta['orc']=sheet(OR,so,120,90,84,O+'orc.png')
def troll_head(c,h,s,p,R):
    x,y=h;y+=1.5*s;x+=1.5*s
    c.part([('ell',(x,y),4.4*s,3.8*s),('poly',[(x-1*s,y+1*s),(x+5.4*s,y+1.6*s),(x+4.6*s,y+5.6*s),(x-1.6*s,y+5*s)])],R['skin'])
    c.part([('ell',(x+3.6*s,y+.6*s),1.8*s,1.5*s)],R['skin'])   # 大きな鼻
    c.part([('ell',(x+1.2*s,y-1*s),.9*s,.9*s)],((240,220,120),)*3,False);c.px(x+1.4*s,y-1*s,(20,10,0))
    c.part([('limb',(x+.6*s,y+3.6*s),(x+4*s,y+3.8*s),.7*s,.7*s)],((30,14,14),)*3,False)
    for dx in(1,3.4): c.part([('poly',[(x+dx*s-.5*s,y+3.8*s),(x+dx*s,y+1.8*s),(x+dx*s+.5*s,y+3.8*s)])],((220,216,190),)*3,False)
    for k in range(3): c.part([('ell',(x-3*s+k*1.6*s,y-3.4*s+(k%2)*s*.6),1*s,.9*s)],R['wart'])
TR=recol(HK,skin=((60,76,84),(100,124,130),(150,176,176)),wart=((80,60,90),(124,96,134),(170,140,176)),armor=((60,76,84),(100,124,130),(150,176,176)),helm=((60,76,84),(100,124,130),(150,176,176)),boot=((50,62,70),(84,104,110),(126,150,150)),cloth=((70,50,34),(112,82,54),(156,120,84)),cape=((60,44,30),(100,74,50),(140,110,76)),trim=((90,70,50),(134,106,74),(180,150,110)),blade=((70,50,34),(116,84,56),(164,124,84)),wood=((60,42,28),(100,72,48),(144,108,74)))
TR.update(s=2.0,head=troll_head,bulk=1.5,arm=7.5,leg=6,pauldron=3.4,shield=0,weapon=dict(kind='hammer',len=16,w=3.6),slashcol=((190,170,130),(250,240,210)))
TB=lambda **k:P(**{**dict(lean=20,armF=16,elF=20,armB=30,elB=30,wep=40,legF=22,knF=-26,legB=-18,knB=-22,cape=8,head=1),**k})
tk=dict(idle=(4,1,cyc([TB(),TB(lean=23,dy=.6)],4)),walk=(6,1,cyc([TB(legF=32,knF=-18,legB=-28,knB=-24),TB(legF=6,legB=0,knB=-50),TB(legF=-28,knF=-24,legB=32,knB=-18),TB(legF=0,knF=-50,legB=6)],6)),
 attack=(10,0,[TB(armF=140,wep=200),TB(lean=4,armF=172,wep=240),TB(lean=0,armF=178,wep=246),TB(lean=0,armF=178,wep=246),TB(lean=0,armF=178,wep=248),TB(lean=30,armF=95,elF=8,wep=100,slash=(246,100),**lun),TB(lean=40,armF=52,elF=8,wep=44,slash=(160,44),**lun),TB(lean=40,armF=50,elF=8,wep=42,**lun),TB(lean=34,armF=48,elF=8,wep=42,**lun),TB()]),
 attack2=(10,0,[TB(armF=-10,wep=-30,lean=24),TB(armF=-30,wep=-70,lean=28),TB(armF=-34,wep=-76,lean=28),TB(armF=-34,wep=-76,lean=28),TB(lean=22,armF=70,elF=6,wep=84,slash=(-70,84),**lun),TB(lean=12,armF=118,elF=8,wep=150,slash=(30,150),**lun),TB(lean=12,armF=120,wep=152,**lun),TB(armF=60,wep=90)]),
 hurt=(10,0,[TB(lean=-6,head=-1,armF=60,wep=100,legF=34,knF=-6),TB(lean=8,armF=50,wep=80)]),death=(7,0,deaths()))
bright(TR,1.15)
meta['troll']=sheet(TR,tk,200,150,140,O+'troll.png')
# ---- 竜（四つ足・首が長い・火をはく） ----
def dragon(s,W,H,g,legs=(0,0,0,0),pitch=0,neck=0,mouth=0,dy=0,lie=0,wing=0,fire=0,tail=20,ox=0):
    c=Canvas(W,H);cx=W/2-6*s+ox*s;by=g-12*s+dy*s+lie*7*s
    r=((90,28,30),(160,52,44),(222,100,70));r2=((60,18,24),(110,34,34),(160,64,52));bl=((150,110,60),(214,170,96),(250,224,150))
    pr=math.radians(pitch)
    def T(x,y):
        X=x*math.cos(pr)-y*math.sin(pr);Y=x*math.sin(pr)+y*math.cos(pr);return (cx+X*s,by+Y*s)
    def leg(x,y,a,rr,L=6):
        hp=T(x,y);k=add(hp,V(a,L*s*(1-lie*.6)));f=add(k,V(a*.3-14,L*s*(1-lie*.6)));f=(f[0],min(f[1],g-1))
        c.part([('limb',hp,k,3.6*s,2.6*s),('limb',k,f,2.6*s,1.8*s)],rr)
        for q in(0,1.4,2.8): c.px(f[0]+q*s,f[1],(240,236,210))
    def wingp(rr,off):
        sh=T(1,-6);el=add(sh,V(200-wing*50+off,11*s));tp=add(el,V(250-wing*70+off,13*s))
        c.part([('poly',[sh,el,tp,add(el,V(160-wing*20,9*s)),add(sh,V(150,10*s)),T(-4,-4)])],rr)
        c.part([('limb',sh,el,1.6*s,1.2*s),('limb',el,tp,1.2*s,.6*s)],bl,False)
    wingp(r2,-14)
    leg(-7,2,legs[2],r2);leg(8,2,legs[0],r2)
    tb=T(-10,0);t1=add(tb,V(-90-tail,9*s));t2=add(t1,V(-90-tail*.3,9*s))
    c.part([('limb',tb,t1,4.4*s,2.6*s),('limb',t1,t2,2.6*s,.8*s)],r);c.part([('poly',[t2,add(t2,(-3*s,-3*s)),add(t2,(-4*s,1*s))])],bl)
    c.part([('limb',T(-7,0),T(8,-1),6.2*s*1.9,6.8*s*1.9)],r)
    c.part([('limb',T(-5,5),T(8,4.6),2.4*s,2.6*s)],bl)   # 腹
    for k in range(6): c.part([('poly',[T(7-k*3,-6.4),T(5.8-k*3,-9.4),T(4.6-k*3,-6.2)])],bl)   # 背びれ
    leg(-7,2,legs[3],r);leg(8,2,legs[1],r)
    wingp(r,0)
    nb=T(10,-4);nm=add(nb,V(140-neck*30,8*s));hd=add(nm,V(110-neck*60,7*s))
    c.part([('limb',nb,nm,5.4*s,3.8*s),('limb',nm,hd,3.8*s,3.4*s)],r)
    sn=add(hd,(7.4*s,1.6*s-mouth*1.4*s))
    c.part([('limb',hd,sn,3.8*s,2.6*s)],r)
    c.part([('limb',add(hd,(1*s,2.4*s)),add(hd,(6.6*s,2.8*s+mouth*2*s)),2*s,1.4*s)],r2)
    for q in(2.4,4.2,6): c.px(hd[0]+q*s,hd[1]+2.2*s-mouth*.6*s,(250,250,230))
    for d in(0,1): c.part([('poly',[add(hd,(-1*s,-2*s)),add(hd,(-6*s-d*s,-5.4*s+d*2*s)),add(hd,(-2.4*s,-.4*s))])],bl)   # 角
    e=add(hd,(1.8*s,-1*s))
    if lie<1: c.part([('ell',e,1*s,.8*s)],((255,220,70),)*3,False);c.px(e[0],e[1],(20,0,0))
    c.outline()
    if fire:
        m=add(sn,(1*s,1.6*s))
        for k in range(int(8*fire)):
            rr=(1.5+k*.7)*s*.6;cc=add(m,(k*2.6*s*.6,k*.5*s))
            c.part([('ell',cc,rr,rr*.8)],((230,80,20),(255,160,40),(255,236,150)),True,.4)
    return c.img()
def dsheet(name,s,W,H,g,anims,cols=8):
    fr=[];idx={}
    for n,(fps,loop,ps) in anims.items():
        idx[n]=dict(start=len(fr),n=len(ps),fps=fps,loop=loop);fr+=[dragon(s,W,H,g,**p) for p in ps]
    rows=(len(fr)+cols-1)//cols;im=Image.new('RGBA',(W*cols,H*rows))
    for k,f in enumerate(fr): im.paste(f,(k%cols*W,k//cols*H))
    im.save(O+name+'.png');meta[name]=dict(w=W,h=H,cols=cols,anims=idx)
dst=dict(legs=(8,-8,8,-8))
dwalk=[dict(legs=(30,-20,-30,20),dy=-.5,wing=.1),dict(legs=(10,-30,-10,30),dy=-1,wing=.2),dict(legs=(-20,-10,20,10),wing=.1),dict(legs=(-30,20,30,-20),dy=-.5),dict(legs=(-10,30,10,-30),dy=-1,wing=.2),dict(legs=(20,10,-20,-10),wing=.1)]
dd=[dict(legs=(30,20,-30,-20),pitch=-8,neck=-.6,mouth=2,wing=1),dict(legs=(60,50,-60,-50),dy=3,lie=.4,neck=.6,wing=.4),dict(legs=(80,70,-70,-80),dy=3,lie=.8,neck=1.2),dict(legs=(85,80,-80,-85),dy=3,lie=1,neck=1.5,tail=5)]
da=dict(idle=(4,1,[dict(dst),dict(dst,dy=.5,neck=.1,wing=.15),dict(dst,dy=.5,neck=.1,wing=.2),dict(dst)]),walk=(8,1,dwalk),
 attack=(10,0,[dict(dst,neck=-.5),dict(dst,neck=-.9,mouth=1),dict(dst,neck=-1,mouth=2),dict(dst,neck=-1,mouth=2),dict(legs=(30,20,-20,-10),neck=1.1,mouth=2,ox=3,pitch=6),dict(legs=(30,20,-20,-10),neck=1.3,mouth=0,ox=4,pitch=8),dict(dst,neck=.6,ox=2),dict(dst)]),
 attack2=(8,0,[dict(dst,neck=-.4,wing=.4),dict(dst,neck=-.9,mouth=1,wing=.8),dict(dst,neck=-1.1,mouth=1,wing=1),dict(dst,neck=-1.1,mouth=2,wing=1),dict(dst,neck=.5,mouth=2,fire=.5,wing=.6),dict(dst,neck=.6,mouth=2,fire=1,wing=.5),dict(dst,neck=.6,mouth=2,fire=1,wing=.5),dict(dst,neck=.6,mouth=2,fire=.7,wing=.4),dict(dst,neck=.3,mouth=1),dict(dst)]),
 hurt=(8,0,[dict(legs=(-20,-30,20,10),pitch=-8,neck=-.8,mouth=1,wing=.8),dict(dst,pitch=-3)]),death=(6,0,dd+[dd[-1]]))
dsheet('dragon',2.0,200,120,112,da)
# 氷の竜（火竜の色ちがい：赤と青を入れかえる）
_d=Image.open(O+'dragon.png').convert('RGBA');_r,_g,_b,_a=_d.split();Image.merge('RGBA',(_b,_g,_r,_a)).save(O+'dragon_ice.png');meta['dragon_ice']=meta['dragon']
json.dump(meta,open(os.path.expanduser('~/work/meta.json'),'w'))
# 確認用
def prev(n,k,out):
    im=Image.open(O+n+'.png');bg=Image.new('RGBA',im.size,(70,72,92,255));bg.alpha_composite(im);bg.resize((im.width*k,im.height*k),0).save(out)
prev('player',2,'/tmp/p.png');[prev(n,1,'/tmp/n_%s.png'%n) for n in ('skeleton','fishman','spearman','smith','priest','paladin','jailer','boss_warden','boss_bishop','boss_giant','boss_first_king')];[prev(n,2,'/tmp/n_%s.png'%n) for n in ('wolf','crow','ghost')];prev('boss_wolf',1,'/tmp/n_boss_wolf.png');[prev(n,3,'/tmp/n_%s.png'%n) for n in ('gazer','crawler','spider','hand','ooze')];[prev(n,2,'/tmp/n_%s.png'%n) for n in ('headless','bloated','reaper','orc')];[prev(n,1,'/tmp/n_%s.png'%n) for n in ('troll','dragon')];prev('soldier',2,'/tmp/s.png');prev('archer',2,'/tmp/a.png');prev('heavy',1,'/tmp/h.png');prev('boss',1,'/tmp/b.png')
