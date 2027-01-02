"""ボスごとの目安の装備（PLAN）が、そのステージまでの素材で作れるか調べる。使い方：python3 tools/gear_check.py
全部の装備を順に作っていくとして、足りない素材と、それを集めるのに いまのステージか1つ前のステージを何周するかを出す。999周＝まだ取れない。
PLAN は tools/power_table.py の GOALS に合わせて、手で書いてある（装備, 火の玉のLv）。ボスを倒した素材は、次のステージから数える。【装備・錬成担当】"""
import re,glob,collections,json,os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..',''); it=open(R+'scripts/core/items.gd',encoding='utf-8').read()
def tab(n):
    a=it.index('const %s := {'%n); b=it.index('\n}',a); return re.sub(r'#.*','',it[a:b])
DR=dict(re.findall(r'"(\w+)": "(\w+)"',tab('DROPS'))); BD=dict(re.findall(r'"(\w+)": "(\w+)"',tab('BOSS_DROPS')))
ST=['stage1_forest','stage2_castle','stage3_dungeon','stage4_cathedral','stage5_forge','stage6_tomb','w2_1_beach','w2_2_coral','w2_3_town','w2_4_temple','w2_5_abyss','w2_6_seathrone','w3_1_swamp','w3_2_roots','w3_3_canopy','w3_4_hollow','w3_5_mush','w3_6_crown']
SD={a:dict(re.findall(r'"(\w+)": "(\w+)"',b)) for a,b in re.findall(r'"(\w+)": \{([^}]*)\}',tab('STAGE_DROPS'))}
def dr(e,st): return SD.get(st,{}).get(e,DR.get(e,'bone'))
def cost(tb):
    o={}
    for l in tab(tb).split('\n'):
        m=re.match(r'\s*"(\w+)": \{',l)
        if m: o[m[1]]=dict(gold=int((re.search(r'"gold": (\d+)',l) or [0,0])[1]),souls=int((re.search(r'"souls": (\d+)',l) or [0,0])[1]),mats={a:int(b) for a,b in re.findall(r'"(\w+)": (\d+)',l[l.index('"mats"'):])})
    return o
EQ,RF=cost('EQUIPMENT'),cost('REFINED')
sp=open(R+'scripts/player/spells.gd',encoding='utf-8').read(); fl=re.search(r'"fire_ball": \[(\{.*)\]',sp)[1]
MG=[{a:int(b) for a,b in re.findall(r'"(\w+)": (\d+)',x)} for x in re.findall(r'\{[^}]*\}',fl)]; GD=[300,900,2600,6000]
def raw(mats,n=1):
    c=collections.Counter(); g=0
    for m,k in mats.items():
        if m in RF:
            r,gg=raw(RF[m]['mats'],k*n); c+=r; g+=gg+RF[m]['gold']*k*n
        else: c[m]+=k*n
    return c,g
def num(t,k,d):
    m=re.search(r'^%s = ([\d.]+)'%k,t,re.M); return float(m[1]) if m else d
pw=json.load(open(R+'resources/power.json'))
RA={a:int(b) for a,b in re.findall(r'"(\w+)": (\d)',tab('RARITY'))}; RD=eval(re.search(r'const RARITY_DROP := (.*)',it)[1]); DM=eval(re.search(r'const DROP_MORE := (.*)',it)[1]); SM=eval(re.search(r'const STAGE_MORE := (.*)',it)[1]); AL=eval(re.search(r'const ALSO_DROPS := (.*)',it)[1])
def lap(st):
    s=open(R+f'scenes/levels/{st}.tscn').read(); ids=dict((b,a) for a,b in re.findall(r'path="res://scenes/enemies/(\w+)\.tscn" id="([^"]+)"',s)); m=collections.Counter(); g=0; boss=None
    for i in re.findall(r'instance=ExtResource\("([^"]+)"\)',s):
        if i not in ids: continue
        e=ids[i]; t=open(R+f'scenes/enemies/{e}.tscn').read(); so=num(t,'souls',10)*pw['stages'][st]['souls']
        if e.startswith('boss'): b=re.search(r'boss_id = "(\w+)"',t); boss=(BD.get(b[1] if b else 'ash_king','scale'),so*.4); continue
        el='elite = true' in t; k=dr(e,st); m[k]+=2 if el else num(t,'drop_chance',.6)*RD[RA[k]]*DM.get(k,1)*SM.get(st,1); g+=so*.4
        if e in AL: m[AL[e][0]]+=float(AL[e][1])
    return m,g,boss
num2=lambda n:{a:float(b) for a,b in re.findall(r'"(\w+)": ([\d.]+)',tab(n) if n not in('CARRY','CARRY_MORE') else re.search(r'const %s := (.*)'%n,it)[1])}
CR,CW=num2('CARRY'),{x:float(re.search(r'const CARRY_WEIGHT := \{.*?%d: ([\d.]+)'%r,it)[1])*num2('CARRY_MORE').get(x,1) for x,r in RA.items() if r<5}
elites=[]; own=[]; kills=[]      # ステージごとの、そこの敵が落とす素材（ボスもふくむ）と、倒す数（強敵は2）
for st in ST:
    m,g,b=lap(st); own.append(set(m)|({b[0]} if b else set())); s=open(R+f'scenes/levels/{st}.tscn').read(); ids=dict((y,x) for x,y in re.findall(r'path="res://scenes/enemies/(\w+)\.tscn" id="([^"]+)"',s))
    elites.append(len(re.findall(r'^elite = true',s,re.M)))
    kills.append(elites[-1]+sum(2 if 'elite = true' in open(R+f'scenes/enemies/{ids[i]}.tscn').read() else 1 for i in re.findall(r'instance=ExtResource\("([^"]+)"\)',s) if i in ids and not ids[i].startswith('boss')))
def carry(i):
    """前の場所の素材（items.gd の CARRY、game.gd の carry_pools と同じ決め方）"""
    w=i//6; o=collections.Counter(); near=float(re.search(r'const NEAR_STAGE := ([\d.]+)',it)[1]); P={'stage':{},'world':{},'older':{}}; rare=set()
    for j in range(i):
        k='stage' if j//6==w else 'world' if j//6==w-1 else 'older'
        if k!='stage': rare|={x for x in own[j] if RA[x]>=5}
        for x in [x for x in own[j] if RA[x]<5]: P[k][x]=max(P[k].get(x,0),CW.get(x,2)*(near if k=='stage' and j==i-1 else 1))
    for k,v in P.items():
        for x in v: o[x]+=kills[i]*CR[k]*v[x]/sum(v.values())
    for x in rare: o[x]+=elites[i]/len(rare)
    return o
PLAN=[('bone_sword leather_armor',1),('iron_sword bone_armor bone_helm',1),('steel_sword iron_armor iron_helm',2),('magic_sword steel_armor steel_helm',2),('knight_sword',3),('ember_sword ember_armor',3),
('dragon_sword dragon_armor dragon_helm',3),('pirate_cutlass',3),('pearl_rapier crab_armor',4),('coral_sword',4),('abyss_blade mermaid_mail deep_helm',4),('anchor_blade',4),
('sea_trident',4),('',4),('thorn_rapier amber_crown',4),('amber_sword beetle_armor',5),('beetle_helm',5),('beetle_greatsword beetle_shield',5)]
inv=collections.Counter(); gold=0; lv=1; seen=[]; tot=0
for st,(items,mg) in zip(ST,PLAN):
    m,g,boss=lap(st); m=m+carry(ST.index(st)); inv+=m; gold+=g; seen.append((m,g))
    print(f'\n{st}  1周: '+' '.join(f'{k}{v:.0f}' for k,v in m.items())+f' 金{g:.0f}')
    L=[(i,EQ[i]['mats'],EQ[i]['gold']) for i in items.split()]
    while lv<mg: L.append((f'火Lv{lv+1}',MG[lv-1],GD[lv-1])); lv+=1
    for n,mt,gg in L:
        c,g2=raw(mt); g2+=gg; need={k:v-inv[k] for k,v in c.items() if v>inv[k]+.01}; laps={}
        for k,v in need.items():
            best=max(x[0][k] for x in seen[-2:]); laps[k]=v/best if best else 999
        L1=max([0]+list(laps.values())); w=max(0,g2-gold)/max(x[1] for x in seen)
        print(f'  {n:16} 金{g2:5d}',f'足りない:'+' '.join(f'{k}{v:.0f}({laps[k]:.1f}周)' for k,v in need.items()) if need else 'OK', f'金不足{w:.1f}周' if w>0 else '')
        for k,v in c.items(): inv[k]=max(0,inv[k]-v)
        gold=max(0,gold-g2); tot+=L1
    if boss: inv[boss[0]]+=3; gold+=boss[1]
print('合計の周回',round(tot,1))
if '-need' in __import__('sys').argv:      # ワールドごとに、PLAN の装備と魔法に要る素材の合計
    for w in range(3):
        c=collections.Counter()
        for items,mg in PLAN[w*6:w*6+6]:
            for i in items.split(): c+=raw(EQ[i]['mats'])[0]
        print('ワールド',w+1,dict(c.most_common()))
