# 主人公の絵の「どの色が どの部分か」を調べて assets/sprites/player_parts.json に書く。
# （装備で見た目の色を変えるために使う。chars.py で主人公を描き直したら、これも実行する）
import os, json, time
from PIL import Image
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'chars.py')).read().split('\n')
head = '\n'.join(src[:67]); extra = '\n'.join(l for l in src[67:140] if l.startswith("pl['"))
import sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
g = {'__file__': os.path.abspath(__file__)}; exec(head, g); exec(extra, g)
PL, pl, sheet = g['PL'], g['pl'], g['sheet']
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'sprites', '')
t = time.time(); sheet(PL, pl, 128, 96, 88, '/tmp/pl_base.png'); print('render', round(time.time() - t, 1), 's')
base = Image.open('/tmp/pl_base.png').convert('RGBA'); bp = base.load(); W, H = base.size
parts = {}
for k in PL['ramps']:
    q = dict(PL); q['ramps'] = dict(PL['ramps']); q['ramps'][k] = ((255, 0, 255), (255, 0, 254), (255, 0, 253))
    sheet(q, pl, 128, 96, 88, '/tmp/pl_k.png'); kp = Image.open('/tmp/pl_k.png').convert('RGBA').load()
    cols = {}
    for y in range(H):
        for x in range(W):
            if bp[x, y] != kp[x, y] and bp[x, y][3] == 255: cols[bp[x, y][:3]] = cols.get(bp[x, y][:3], 0) + 1
    parts[k] = cols
# 2つ以上の部分に出てくる色（ふち取りなど）は、いちばん多い部分のものにする
own = {}
for k, cols in parts.items():
    for c, n in cols.items():
        if c not in own or n > own[c][1]: own[c] = (k, n)
out = {k: {'ramp': [list(c) for c in PL['ramps'][k]], 'colors': sorted([list(c) for c, (kk, n) in own.items() if kk == k])} for k in parts}
json.dump(out, open(OUT + 'player_parts.json', 'w'))
for k, v in out.items(): print(k, len(v['colors']), v['colors'])
