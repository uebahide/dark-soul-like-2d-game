"""ボスごとの目安の装備（PLAN）が、そのステージまでの素材で作れるか調べる。使い方：python3 tools/gear_check.py
全部の装備を順に作っていくとして、足りない素材と、それを集めるのに いちばん取れるステージを何周するかを出す。999周＝まだ取れない。
PLAN は tools/power_table.py の GOALS に合わせて、手で書いてある（装備, 火の玉のLv）。ボスを倒した素材は、次のステージから数える。【装備・錬成担当】"""
import re,glob,collections,json,os
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..',''); it=open(R+'scripts/core/items.gd',encoding='utf-8').read()
def tab(n):
    a=it.index('const %s := {'%n); b=it.index('\n}',a); return re.sub(r'#.*','',it[a:b])
DR=dict(re.findall(r'"(\w+)": "(\w+)"',tab('DROPS'))); BD=dict(re.findall(r'"(\w+)": "(\w+)"',tab('BOSS_DROPS')))
ST=['stage1_forest','stage2_castle','stage3_dungeon','stage4_cathedral','stage5_forge','stage6_tomb','w2_1_beach','w2_2_coral','w2_3_town','w2_4_temple','w2_5_abyss','w2_6_seathrone','w3_1_swamp','w3_2_roots','w3_3_canopy','w3_4_hollow','w3_5_mush','w3_6_crown']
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
def lap(st):
    s=open(R+f'scenes/levels/{st}.tscn').read(); ids=dict((b,a) for a,b in re.findall(r'path="res://scenes/enemies/(\w+)\.tscn" id="([^"]+)"',s)); m=collections.Counter(); g=0; boss=None
    for i in re.findall(r'instance=ExtResource\("([^"]+)"\)',s):
        if i not in ids: continue
        e=ids[i]; t=open(R+f'scenes/enemies/{e}.tscn').read(); so=num(t,'souls',10)*pw['stages'][st]['souls']
        if e.startswith('boss'): b=re.search(r'boss_id = "(\w+)"',t); boss=(BD.get(b[1] if b else '','scale'),so*.4); continue
        el='elite = true' in t; m[DR.get(e,'bone')]+=2 if el else num(t,'drop_chance',.6); g+=so*.4
    return m,g,boss
PLAN=[('bone_sword leather_armor',1),('iron_sword bone_armor bone_helm',1),('steel_sword iron_armor iron_helm',2),('magic_sword steel_armor steel_helm',2),('knight_sword',3),('ember_sword ember_armor',3),
('dragon_sword dragon_armor dragon_helm',3),('pirate_cutlass',3),('pearl_rapier crab_armor',4),('coral_sword deep_helm',4),('abyss_blade mermaid_mail',4),('anchor_blade',4),
('sea_trident',4),('',4),('thorn_rapier amber_crown',4),('amber_sword beetle_armor',5),('beetle_greatsword beetle_helm',5),('beetle_shield',5)]
inv=collections.Counter(); gold=0; lv=1; seen=[]; tot=0
for st,(items,mg) in zip(ST,PLAN):
    m,g,boss=lap(st); inv+=m; gold+=g; seen.append((m,g))
    print(f'\n{st}  1周: '+' '.join(f'{k}{v:.0f}' for k,v in m.items())+f' 金{g:.0f}')
    L=[(i,EQ[i]['mats'],EQ[i]['gold']) for i in items.split()]
    while lv<mg: L.append((f'火Lv{lv+1}',MG[lv-1],GD[lv-1])); lv+=1
    for n,mt,gg in L:
        c,g2=raw(mt); g2+=gg; need={k:v-inv[k] for k,v in c.items() if v>inv[k]+.01}; laps={}
        for k,v in need.items():
            best=max(x[0][k] for x in seen); laps[k]=v/best if best else 999
        L1=max([0]+list(laps.values())); w=max(0,g2-gold)/max(x[1] for x in seen)
        print(f'  {n:16} 金{g2:5d}',f'足りない:'+' '.join(f'{k}{v:.0f}({laps[k]:.1f}周)' for k,v in need.items()) if need else 'OK', f'金不足{w:.1f}周' if w>0 else '')
        for k,v in c.items(): inv[k]=max(0,inv[k]-v)
        gold=max(0,gold-g2); tot+=L1
    if boss: inv[boss[0]]+=3; gold+=boss[1]
print('合計の周回',round(tot,1))
