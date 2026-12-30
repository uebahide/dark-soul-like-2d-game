# 装備の錬成の値段（お金・残り火・素材）を、強さの段階に合わせて書き直す。
#   python3 tools/rebalance_recipes.py            … きびしさ「ふつう」
#   python3 tools/rebalance_recipes.py やさしめ   … 「やさしめ」「ふつう」「きびしめ」から選ぶ
# もとの値段は tools/recipes_base.json に取ってあり、毎回そこから計算するので、何度かけても同じ結果になる。
# 新しい装備を items.gd の EQUIPMENT に足したら、足したときの値段が その装備の「もとの値段」になる。
#
# 段階：1＝ふつうの素材だけ／2＝錬成素材が1種／3＝錬成素材が2種／4＝いちばん上の錬成素材（竜炎の核・海王の心・大樹の心臓石）も要る
# 第2・第3ワールドの装備は、第1ワールドの素材（段階2）や 第1ワールドの錬成素材（段階3・4）も必ず使う。
import os, re, json, math, sys
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
GD = os.path.join(ROOT, 'scripts', 'core', 'items.gd'); BASE = os.path.join(ROOT, 'tools', 'recipes_base.json')
S = {'やさしめ': .5, 'ふつう': 1.0, 'きびしめ': 2.0}[sys.argv[1] if len(sys.argv) > 1 else 'ふつう']

# ふつうの素材 → それから作る錬成素材
REF = dict(bone='hardbone', fang='hardbone', hide='leather', silk='leather', iron='ingot', steel='ingot', ember='ingot', magic='crystal', spirit='crystal',
           shell='shellpowder', seaweed='seacloth', jelly='seacloth', crabshell='shellplate', coral='coralsteel', doubloon='goldbar', pearl='moonpearl', deeplight='moonpearl', mermaid='seacloth',
           toadskin='venomleather', venom='venomleather', spore='sporemed', thorn='thornthread', amber='amberorb', beetle='beetlesteel', petal='floweroil', mist='sporemed', leaf='amberorb')
HARD = ('weapon', 'armor', 'shield', 'helmet')        # かたい装備。それ以外（くつ・アクセサリー）は魔法寄りの素材を使う
R2 = {1: ('alloy', 'crystal'), 2: ('coralsteel', 'moonpearl'), 3: ('beetlesteel', 'amberorb')}       # 上の錬成素材（かたい装備用, それ以外用）
CORE = {1: 'dragoncore', 2: 'seaheart', 3: 'heartstone'}
BOSS = ('scale', 'seaking', 'heartwood')
W1_RAW = dict(weapon='steel', armor='hide', shield='iron', helmet='iron', shoes='silk', accessory='magic')
W1_REF = dict(weapon='alloy', armor='leather', shield='ingot', helmet='hardbone', shoes='leather', accessory='crystal')

gd = open(GD, encoding='utf-8').read()
a = gd.index('const EQUIPMENT'); b = gd.index('\n}', a)
marks = [gd.index('# ==== 第2ワールド', a), gd.index('# ==== 第3ワールド', a)]
PAT = re.compile(r'^\t"(\w+)": \{"slot": "(\w+)".*?("gold": (\d+)(?:, "souls": (\d+))?, "mats": \{([^}]*)\})\},', re.M)
items = []
for m in PAT.finditer(gd, a, b):
    if '"drop_up"' in m.group(0): continue      # 素材の指輪（前の指輪から育てる）は、値段を手で決めているので さわらない
    world = 1 + sum(m.start() > k for k in marks)
    mats = {k: int(v) for k, v in re.findall(r'"(\w+)": (\d+)', m.group(6))}
    items.append(dict(id=m.group(1), slot=m.group(2), world=world, span=m.span(3), gold=int(m.group(4)), souls=int(m.group(5) or 0), mats=mats))
base = json.load(open(BASE)) if os.path.exists(BASE) else {}
for it in items:
    if it['id'] not in base: base[it['id']] = dict(gold=it['gold'], souls=it['souls'], mats=it['mats'])
json.dump(base, open(BASE, 'w'), ensure_ascii=False, indent=1)

def tier(it):
    bs = base[it['id']]
    if any(k in BOSS for k in bs['mats']): return 4
    if it['world'] == 1: return 1 if bs['gold'] <= 250 else (2 if bs['gold'] < 600 else 3)
    same = sorted(base[o['id']]['gold'] for o in items if o['world'] == it['world'] and not any(k in BOSS for k in base[o['id']]['mats']))
    return 2 if bs['gold'] <= same[len(same) // 2 - 1] else 3
up = lambda n, f: int(math.ceil(n * f))
r = lambda n: max(1, int(round(n * S)))
def add(d, k, n): d[k] = d.get(k, 0) + n
def recipe(it):
    bs = base[it['id']]; t = tier(it); w = it['world']; hard = it['slot'] in HARD
    old = list(bs['mats'].items())[:2]; out = {}
    gold = bs['gold']; souls = bs['souls']
    if t == 1:
        for k, n in old: add(out, k, up(n, 1.5))
    elif t == 2:
        for k, n in old: add(out, k, up(n, 1.2))
        add(out, REF[old[0][0]], r(1))
        if w > 1: add(out, W1_RAW[it['slot']], 6 if w == 2 else 8)
        gold *= 1.5
    elif t == 3:
        for k, n in old: add(out, k, up(n, 1.5))
        add(out, REF[old[0][0]], r(2))
        second = REF[old[1][0]] if len(old) > 1 and REF[old[1][0]] != REF[old[0][0]] else R2[w][0 if hard else 1]
        add(out, second, r(1))
        if w > 1: add(out, W1_REF[it['slot']], 2 if w == 2 else 3)
        gold *= 2; souls *= 1.5
    else:
        for k, n in old:
            if k == 'scale': add(out, k, n)                 # 竜のうろこは何度でも集められるので、そのまま使う
            elif k not in BOSS: add(out, k, up(n, 1.5))     # 海王の宝珠・大樹の心材は1回しか手に入らないので、核（海王の心・大樹の心臓石）の中にだけ使う
        add(out, CORE[w], r(1))
        add(out, R2[w][0 if hard else 1], r(2))
        if w > 1: add(out, 'alloy' if hard else 'crystal', 2 if w == 2 else 3)
        gold *= 2.5; souls *= 2
    rnd = lambda v: int(round(v / 50.0) * 50)
    return t, rnd(gold), rnd(souls), out

new = gd; shift = 0; rows = []
for it in items:
    t, gold, souls, mats = recipe(it)
    text = '"gold": %d%s, "mats": {%s}' % (gold, ', "souls": %d' % souls if souls else '', ', '.join('"%s": %d' % kv for kv in mats.items()))
    # items.gd の書き方は「gold, souls, mats」の順
    text = '"gold": %d, ' % gold + ('"souls": %d, ' % souls if souls else '') + '"mats": {%s}' % ', '.join('"%s": %d' % kv for kv in mats.items())
    s0, s1 = it['span']; new = new[:s0 + shift] + text + new[s1 + shift:]; shift += len(text) - (s1 - s0)
    rows.append((it['world'], t, it['id'], gold, souls, mats))
open(GD, 'w', encoding='utf-8').write(new)
names = dict(re.findall(r'"(\w+)": "([^"]+)"', gd[gd.index('const MATERIALS'):gd.index('const RARITY')]))
for w, t, i, g, so, m in rows: print('W%d 段階%d %-18s お金%5d 残り火%5d  %s' % (w, t, i, g, so, '、'.join('%s×%d' % (names.get(k, k), n) for k, n in m.items())))
print('装備', len(rows), '種。段階ごとの数:', {t: sum(1 for x in rows if x[1] == t) for t in (1, 2, 3, 4)})
