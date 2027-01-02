# 飛ぶ矢の絵（3種類 × 角度）。弓を構える主人公の矢（knight.py の place_bow）と同じ形・同じ光・同じ細かさで写す。
#   python arrows.py            → out_arrows.png（横＝角度 ANG、縦＝KINDS と、刺さった時の KINDS。1コマ 64×64、まん中＝矢の中ほど）
#   python arrows.py hold       → 構えている間の矢の場所の表（コマごとの［先の x, y, 角度］。足もとから、ゲームのドット）
import sys, math
import numpy as np
import anims, knight as K, moves
from PIL import Image
V, norm = K.V, K.norm
KINDS = ['arrow_bone', 'arrow_iron', 'arrow_silk']
ANG = list(range(-15, 91, 5))

if len(sys.argv) > 1 and sys.argv[1] == 'hold':
    a = [x for x in anims.ANIMS if x[0] == 'bow'][0]
    for side in 'RL':
        row = []
        for f in range(a[1]):
            t = anims.times(a, f); J = moves.toJ(a[4](t), t); J.update(a[4](t)['_bow'](J) if 'bow' not in J else {})
            ar = J['bow']['arrow']
            if ar is None: row.append(None); continue
            tail, d = ar; d = norm(d); p, q = anims.scr(tail, side), anims.scr(tail + d * .99, side); v = q - p
            row.append([round(float(q[0] - 128) / 2, 1), round(float(q[1] - 96) / 2, 1), round(math.degrees(math.atan2(v[1], v[0])), 1)])
        print(side, row)
    sys.exit()

import bpy
K.reset(); K.mats(); K.use('tool')
K.mat('bhead', (.93, .88, .74), 0, .45, .2, scale=40); K.mat('shead', (.10, .07, .16), .6, .25); K.mat('silk', (.92, .90, 1.0), 0, .6)
K.mat('f_bone', (.36, .22, .11), 0, .8, .2); K.mat('f_silk', (.36, .16, .62), 0, .8, .2); K.mat('thorn', (.55, .40, .95), .2, .3)
K.scene(256, 192, 5.7, 52, cz=0); r = bpy.context.scene.render; r.threads_mode = 'FIXED'; r.threads = 4
sheet = Image.new('RGBA', (64 * len(ANG), 64 * 6))
L = .86


def tube(name, d, u, pts, rs, m, n=8, flat=1.0):
    K.dynm(name, K.tube([tail + d * x + u * y for x, y in pts], rs, n, flat, u), m)


for j, kind in enumerate(KINDS * 2):          # 下の3段は、刺さった矢（矢じりなし）
    for o in list(bpy.data.objects):
        if o.type == 'MESH': bpy.data.objects.remove(o)
    K.DYN.clear()
    for i, deg in enumerate(ANG):
        e = math.radians(deg); d = V(math.cos(e), 0, -math.sin(e)); u = V(math.sin(e), 0, math.cos(e)); tail = -d * .495
        tube('ars', d, u, [(0, 0), (L * .5, 0), (L, 0)], [.0105] * 3, 'shaft')
        if j > 2: pass
        elif kind == 'arrow_bone':        # 骨をけずった、太くて ぎざぎざの矢じり。骨の節つき
            tube('arh', d, u, [(L - .05, 0), (L - .02, 0), (L + .01, 0), (L + .05, 0), (L + .14, 0)], [.014, .046, .030, .036, .001], 'bhead', 5, .6)
            tube('ark', d, u, [(L - .11, 0), (L - .09, 0), (L - .07, 0)], [.014, .022, .014], 'bhead', 6)
        elif kind == 'arrow_iron':      # 鍛えた鉄の、ひし形の矢じり
            tube('arh', d, u, [(L - .03, 0), (L, 0), (L + .045, 0), (L + .15, 0)], [.014, .030, .044, .001], 'blade', 4, .45)
            tube('ark', d, u, [(L - .08, 0), (L - .03, 0)], [.018, .018], 'gold', 8)
        else:                           # 黒い石の細い矢じりと、巻いた白い糸
            tube('arh', d, u, [(L - .02, 0), (L + .02, 0), (L + .06, 0), (L + .16, 0)], [.014, .034, .026, .001], 'thorn', 4, .5)
            for k in range(3): tube('ark%d' % k, d, u, [(L - .07 - k * .07, 0), (L - .045 - k * .07, 0), (L - .02 - k * .07, 0)], [.014, .030, .014], 'silk', 8)
        fm = {'arrow_bone': 'f_bone', 'arrow_iron': 'fletch', 'arrow_silk': 'f_silk'}[kind]
        for k in range(3):
            a = 2 * math.pi * k / 3 + .5; F = K.frame(d, u); rr = F @ V(math.cos(a), math.sin(a), 0); n = F @ V(-math.sin(a), math.cos(a), 0) * .0035; q = [(.02, .006), (-.01, .052), (.05, .056), (.21, .016), (.21, .006)]
            vs = [tail + d * x + rr * y + n * s for s in (-1, 1) for x, y in q]
            K.dynm('arf%d' % k, (vs, [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(z, (z + 1) % 5, 5 + (z + 1) % 5, 5 + z) for z in range(5)]), fm)
        r.filepath = '/tmp/arrow_one.png'; bpy.ops.render.render(write_still=True)
        sheet.paste(anims.fin('/tmp/arrow_one.png').crop((96, 64, 160, 128)), (64 * i, 64 * j))
sheet.save(anims.HERE + '/out_arrows.png')
