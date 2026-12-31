# 主人公の絵の「どの色が どの部分か」を調べて assets/sprites/player_parts.json に書く。
# （装備で見た目の色を変えるために使う。chars.py で主人公を描き直したら、これも実行する）
import os, json, time
from PIL import Image
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'chars.py')).read().split('\n')
cut = next(i for i, l in enumerate(src) if l.startswith('nosword=dict(PL)')); end = next(i for i, l in enumerate(src) if '追加：新しい敵' in l)     # 主人公の分だけを読む（行の番号で決めない）
head = '\n'.join(src[:cut]); extra = '\n'.join(l for l in src[cut:end] if l.startswith("pl['"))
import sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
g = {'__file__': os.path.abspath(__file__)}; exec(head, g); exec(extra, g)
PL, pl, sheet = g['PL'], g['pl'], g['sheet']
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'sprites', '')
t = time.time(); sheet(PL, pl, 128, 96, 88, '/tmp/pl_base.png'); print('render', round(time.time() - t, 1), 's')
import numpy as np
base = np.array(Image.open('/tmp/pl_base.png').convert('RGBA'))
parts = {}
for k in PL['ramps']:
    q = dict(PL); q['ramps'] = dict(PL['ramps']); q['ramps'][k] = ((255, 0, 255), (255, 0, 254), (255, 0, 253))
    sheet(q, pl, 128, 96, 88, '/tmp/pl_k.png'); kp = np.array(Image.open('/tmp/pl_k.png').convert('RGBA'))
    sel = (base != kp).any(axis=2) & (base[..., 3] == 255)
    cs, ns = np.unique(base[sel][:, :3], axis=0, return_counts=True)
    parts[k] = {tuple(int(v) for v in c): int(n) for c, n in zip(cs, ns)}
# 2つ以上の部分に出てくる色（ふち取りなど）は、いちばん多い部分のものにする
own = {}
for k, cols in parts.items():
    for c, n in cols.items():
        if c not in own or n > own[c][1]: own[c] = (k, n)
out = {k: {'ramp': [list(c) for c in PL['ramps'][k]], 'colors': sorted([list(c) for c, (kk, n) in own.items() if kk == k])} for k in parts}
json.dump(out, open(OUT + 'player_parts.json', 'w'))
for k, v in out.items(): print(k, len(v['colors']), v['colors'])
