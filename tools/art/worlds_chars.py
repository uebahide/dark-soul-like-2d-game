# 第2・第3ワールドの敵とボスの絵を描く。
#   python3 tools/art/worlds_chars.py            … 全部描く（1分ほど）
#   python3 tools/art/worlds_chars.py w2_crab …  … 名前を書いた物だけ描く
# 絵は assets/sprites/ に、コマの並び方は tools/sprite_meta.json に入る。
# 人型は chars.py の骨組み（rig）に「頭の形・色・武器」を変えて描き、
# 生き物（かに・くらげ・タコなど）は下の関数で1コマずつ描いている。
import os, sys, json, math
here = os.path.dirname(os.path.abspath(__file__))
g = {'__file__': os.path.join(here, 'chars.py')}
exec(open(os.path.join(here, 'chars.py')).read(), g)
for _k in ['Canvas', 'V', 'add', 'lerp', 'P', 'sheet', 'recol', 'meta', 'np', 'Image', 'SO', 'SK', 'FI', 'SP', 'PR', 'HK', 'PA', 'TR', 'OR', 'BL', 'BO', 'WA', 'BI', 'GI', 'FK',
           'so', 'pr', 'hk', 'tk', 'bo', 'bo2']:
    globals()[_k] = g[_k]
O = os.path.join(here, '..', '..', 'assets', 'sprites', '')
ONLY = sys.argv[1:]
NEW = {}
def want(n): return not ONLY or n in ONLY
def R3(c, d=.58, l=1.32): return (tuple(int(v * d) for v in c), tuple(c), tuple(min(255, int(v * l + 14)) for v in c))
DARK = ((12, 10, 16),) * 3
def flat(c): return (tuple(c),) * 3

# ---------------------------------------------------------------- 生き物の描き方の土台
def pose(anim, i, n):
    """コマごとの「動きの量」。bob=ゆれ、walk=歩きの位相、wind=ためる、hit=くり出す、hurt、dead=倒れぐあい"""
    t = i / n
    q = dict(anim=anim, i=i, t=t, bob=math.sin(t * 2 * math.pi), walk=0.0, wind=0.0, hit=0.0, hurt=0, dead=0.0)
    if anim == 'walk': q['walk'] = t * 2 * math.pi
    elif anim in ('hurt', 'stagger'): q['hurt'] = 1
    elif anim == 'death': q['dead'] = (i + 1) / n
    elif anim != 'idle':
        q['wind'] = min(1, t / .38) if t < .46 else max(0, 1 - (t - .46) / .1)
        q['hit'] = 0 if t < .44 else max(0, 1 - abs(t - .58) / .24)
    return q
def creature(name, like, fn):
    """like（もとの敵）と同じコマ数・同じ大きさで、fn(pose) の絵をならべる"""
    if not want(name): return
    m = meta[like]; W, H, cols = m['w'], m['h'], m['cols']
    total = max(a['start'] + a['n'] for a in m['anims'].values()); frames = [None] * total
    for an, a in m['anims'].items():
        for i in range(a['n']):
            if frames[a['start'] + i] is None: frames[a['start'] + i] = fn(pose(an, i, a['n']))
    im = Image.new('RGBA', (W * cols, H * ((total + cols - 1) // cols)))
    for k, f in enumerate(frames): im.paste(f, (k % cols * W, k // cols * H))
    im.save(O + name + '.png'); NEW[name] = m; print(name)
def fade(c, a):
    arr = c.a.copy(); arr[..., 3] = (arr[..., 3] * a).astype(np.uint8); return Image.fromarray(arr, 'RGBA')
def chain(c, p, ang, seg, n, w0, w1, curl, ramp, wave=0.0, ph=0.0):
    """しっぽ・触手・へびの体。p から ang の向きへ、少しずつ曲がりながら n 節のびる。先の点を返す"""
    for k in range(n):
        a = ang + curl * k + math.sin(ph + k * .9) * wave
        q = add(p, V(a, seg)); t0, t1 = k / n, (k + 1) / n
        c.part([('limb', p, q, lerp(w0, w1, t0), lerp(w0, w1, t1))], ramp); p = q
    return p
def eyes(c, x, y, col=(255, 230, 120), dead=0):
    if dead > .6: c.px(x, y, (30, 20, 30)); return
    c.px(x, y, col); c.px(x + 1, y, (20, 10, 10))

# ---------------------------------------------------------------- 第2ワールド：海の生き物
def crab(q):          # 岩がに：大きなはさみを前にかまえて守る
    c = Canvas(72, 44); g_ = 40; sh = R3((200, 78, 60)); dk = R3((128, 46, 48)); d = q['dead']
    x = 33 + q['hit'] * 4 - q['wind'] * 2; y = g_ - 11 + q['bob'] * .6 + d * 5
    for side, r in ((-1, dk), (1, sh)):
        for k in range(3):
            a = math.sin(q['walk'] + k * 2.1 + (0 if side > 0 else math.pi)) * 3
            bx = x - 8 + k * 7; kn = (bx + (k - 1) * 4 + a * .4, y - 3 + d * 4); ft = (bx + (k - 1) * 7 + a, g_ - 1)
            c.part([('limb', (bx, y + 3), kn, 1.8, 1.5), ('limb', kn, ft, 1.5, .8)], r)
    c.part([('limb', (x - 9, y + 1), (x - 15, y - 2), 2.4, 2), ('ell', (x - 17, y - 3), 3.2, 2.6)], dk)
    c.part([('ell', (x, y), 13.5, 7.6)], sh)
    for dx, dy in ((-6, -3), (-1, -4), (4, -2), (-4, 1)): c.px(x + dx, y + dy, sh[0])
    for ex in (4, 8): c.part([('limb', (x + ex, y - 6), (x + ex + 1, y - 11 + d * 3), .9, .9)], dk, False); eyes(c, x + ex + 1, y - 12 + d * 3, (255, 255, 230), d)
    el = (x + 15, y - 3 - q['wind'] * 6); cw = (x + 20 + q['hit'] * 9, y - 6 - q['wind'] * 9 + q['hit'] * 8 + d * 6)
    c.part([('limb', (x + 9, y), el, 3, 2.6), ('limb', el, cw, 2.6, 3)], sh)
    op = 2 + q['wind'] * 4
    c.part([('ell', cw, 5.6, 4.6), ('poly', [(cw[0] + 2, cw[1] - 4), (cw[0] + 10, cw[1] - 2 - op), (cw[0] + 5, cw[1])]), ('poly', [(cw[0] + 2, cw[1] + 3), (cw[0] + 10, cw[1] + 1 + op * .5), (cw[0] + 4, cw[1] - 1)])], R3((232, 116, 84)))
    c.outline(); return c.img()
def jelly(q):         # 電気くらげ：ふわふわ浮く。光る
    c = Canvas(48, 40); f = q['i']; d = q['dead']; x = 24; y = 14 + [0, 1, 2, 1][f % 4] + d * 12
    bell = R3((150, 170, 250)); rim = R3((210, 150, 250)); atk = q['anim'] == 'attack'
    for k in range(6):
        tx = x - 9 + k * 3.6; sw = math.sin(f * 1.6 + k * 1.3) * (2.5 + 2 * atk)
        chain(c, (tx, y + 4), sw * 4, 4, 4 - (k % 2), 1.2, .5, sw * 3, rim, 14, f * 1.5 + k)
    sq = [0, 1.2, 0, -1.2][f % 4]
    c.part([('ell', (x, y), 11 + sq, 9 - sq - d * 4), ('poly', [(x - 11 - sq, y), (x + 11 + sq, y), (x + 9, y + 5), (x - 9, y + 5)])], bell)
    c.part([('ell', (x, y + 3), 9, 2.4)], rim)
    c.part([('ell', (x - 2, y - 2), 4, 3)], R3((230, 240, 255)), False)
    if atk or q['hurt']:
        for k in range(6): a = k * 60 + f * 40; c.px(x + math.sin(math.radians(a)) * 15, y + 6 + math.cos(math.radians(a)) * 11, (255, 255, 160))
    c.outline((30, 30, 70)); return fade(c, 1 - d * .4)
def eel(q):           # うつぼ：地面をはう。大きな口でかみつく
    c = Canvas(64, 44); g_ = 40; body = R3((96, 140, 84)); bel = R3((190, 190, 110)); d = q['dead']
    lunge = q['hit'] * 9 - q['wind'] * 5; hx = 44 + lunge; hy = g_ - 14 + q['bob'] - q['wind'] * 5 + d * 10
    pts = []
    for k in range(9):
        t = k / 8; px = lerp(hx, 8, t); py = lerp(hy, g_ - 3, min(1, t * 2.4)) + math.sin(q['walk'] + t * 7) * (1.5 if t > .3 else 0)
        pts.append((px, py))
    for k in range(8): c.part([('limb', pts[k + 1], pts[k], lerp(5.6, 2, (k + 1) / 8), lerp(5.6, 2, k / 8))], body)
    for k in range(2, 7): c.part([('poly', [(pts[k][0] - 2, pts[k][1] - 2), (pts[k][0], pts[k][1] - 6 + d * 3), (pts[k][0] + 3, pts[k][1] - 2)])], bel)   # 背びれ
    op = 1 + q['wind'] * 5 + q['hurt'] * 2
    c.part([('poly', [(hx - 2, hy - 4), (hx + 9, hy - 2 - op * .6), (hx + 4, hy + 1)]), ('ell', (hx, hy), 5, 4.4)], body)
    c.part([('poly', [(hx - 1, hy + 1), (hx + 8, hy + 1 + op), (hx + 1, hy + 4)])], bel)
    for k in range(3): c.px(hx + 4 + k * 1.6, hy - 1 - op * .3, (250, 250, 230)); c.px(hx + 4 + k * 1.4, hy + 1 + op * .6, (250, 250, 230))
    eyes(c, hx + 1, hy - 2, (255, 240, 120), d)
    c.outline(); return c.img()
def shark(q):         # 陸ざめ：4本の足で走る さめ
    c = Canvas(64, 44); g_ = 40; top = R3((92, 110, 140)); bel = R3((200, 210, 220)); d = q['dead']
    x = 30 + q['hit'] * 6 - q['wind'] * 3; y = g_ - 13 + q['bob'] * .5 + d * 6; pit = q['wind'] * 4 - q['hit'] * 2
    for k, bx in enumerate((x - 9, x - 5, x + 7, x + 11)):
        a = math.sin(q['walk'] + k * 1.7) * 5 * (0 if d else 1)
        c.part([('limb', (bx, y + 4), (bx + a, g_ - 1 if not d else y + 8), 2.6, 1.8)], top if k % 2 else R3((66, 80, 106)))
    chain(c, (x - 12, y), -100, 5, 3, 5, 1.6, -8, top, 10, q['walk'])
    c.part([('poly', [(x - 26, y - 8), (x - 22, y + 1), (x - 27, y + 6), (x - 19, y + 1)])], top)   # 尾びれ
    c.part([('limb', (x - 12, y), (x + 12, y - pit), 8, 7.5)], top)
    c.part([('limb', (x - 9, y + 3), (x + 10, y + 3 - pit), 4, 4)], bel)
    c.part([('poly', [(x - 4, y - 6), (x - 1, y - 15 + d * 6), (x + 5, y - 6)])], top)   # 背びれ
    hx, hy = x + 16, y - 1 - pit; op = 1 + q['wind'] * 5
    c.part([('poly', [(hx - 6, hy - 6), (hx + 10, hy - 3 - op * .5), (hx + 2, hy + 1), (hx - 6, hy + 2)])], top)
    c.part([('poly', [(hx - 5, hy + 1), (hx + 6, hy + 1 + op), (hx - 4, hy + 5)])], bel)
    for k in range(4): c.px(hx + k * 1.8, hy + .5 - op * .2, (255, 255, 245)); c.px(hx - 1 + k * 1.6, hy + 1 + op * .7, (255, 255, 245))
    eyes(c, hx + 1, hy - 3, (255, 60, 50), d)
    c.outline(); return c.img()
def deepfish(q):      # 深海の目：ちょうちんを下げた魚。光の玉をはく
    c = Canvas(56, 56); f = q['i']; d = q['dead']; x = 26; y = 28 + [0, 1, 2, 1][f % 4] + d * 12
    body = R3((60, 70, 130)); fin = R3((110, 80, 170)); op = 2 + q['wind'] * 6 + q['hit'] * 3
    c.part([('poly', [(x - 10, y), (x - 20, y - 8 + math.sin(f * 1.5) * 2), (x - 17, y), (x - 20, y + 8 - math.sin(f * 1.5) * 2)])], fin)
    c.part([('ell', (x, y), 12, 10)], body)
    c.part([('poly', [(x - 4, y - 9), (x, y - 15), (x + 4, y - 9)]), ('poly', [(x - 3, y + 8), (x - 1, y + 13), (x + 3, y + 8)])], fin)
    c.part([('poly', [(x + 3, y - 2), (x + 14, y - 1 - op * .4), (x + 12, y + 1 + op), (x + 2, y + 6)])], DARK, False)   # 口の中
    for k in range(4): c.part([('poly', [(x + 5 + k * 2.4, y - 2 - op * .3), (x + 6 + k * 2.4, y + 1), (x + 7 + k * 2.4, y - 2 - op * .3)])], flat((240, 240, 220)), False)
    for k in range(3): c.part([('poly', [(x + 5 + k * 2.6, y + 3 + op), (x + 6 + k * 2.6, y + op * .3), (x + 7 + k * 2.6, y + 3 + op)])], flat((240, 240, 220)), False)
    c.part([('ell', (x + 3, y - 5), 2.6, 2.6)], flat((230, 240, 200)), False); c.px(x + 4, y - 5, (10, 10, 20))
    lx, ly = x + 13, y - 15 + math.sin(f * 1.5) * 1.5
    c.part([('limb', (x + 2, y - 9), (x + 8, y - 17), .8, .8), ('limb', (x + 8, y - 17), (lx, ly), .8, .8)], body, False)
    c.outline()
    glow = (255, 240, 150) if not d else (90, 90, 110)
    c.part([('ell', (lx, ly + 1), 2.4 + q['hit'] * 1.5, 2.4 + q['hit'] * 1.5)], flat(glow), False); c.px(lx, ly, (255, 255, 255))
    return fade(c, 1 - d * .3)
def wisp(q):          # 海の鬼火：青い火の玉。剣がすりぬける
    c = Canvas(48, 56); f = q['i']; d = q['dead']; x = 24; y = 30 + [0, 1, 2, 1][f % 4]; atk = q['anim'] == 'attack'
    outer = R3((60, 190, 220)); inner = R3((190, 250, 255)); r = 10 + atk * 2 - d * 5
    fl = [0, 2, -1, 1][f % 4]
    c.part([('ell', (x, y), r, r), ('poly', [(x - r, y - 2), (x - 4 + fl, y - r - 12), (x - 1, y - r - 3), (x + 3 - fl, y - r - 16 + d * 8), (x + 5, y - r - 2), (x + 8 + fl, y - r - 8), (x + r, y - 2)])], outer, False)
    c.part([('ell', (x, y + 1), r * .62, r * .66), ('poly', [(x - 5, y), (x + fl * .5, y - r - 6 + d * 6), (x + 5, y)])], inner, False)
    if d < .6:
        c.part([('ell', (x - 3, y), 1.5, 2 + atk), ('ell', (x + 3, y), 1.5, 2 + atk)], flat((20, 40, 80)), False)
        if atk: c.part([('ell', (x, y + 5), 2.4, 2)], flat((20, 40, 80)), False)
    for k in range(3): c.px(x - 8 + k * 8 + fl, y - r - 14 - k * 3 + f % 3, (200, 250, 255))
    return fade(c, .88 - d * .5)
def clam(q):          # 大貝：かたい殻で守る。口をあけて かみつく・真珠をはく
    c = Canvas(96, 72); g_ = 66; sh = R3((204, 190, 214)); dk = R3((140, 120, 160)); d = q['dead']
    hop = abs(math.sin(q['walk'])) * 4 if q['anim'] == 'walk' else 0
    x = 46 + q['hit'] * 6; y = g_ - 9 - hop
    op = 4 + q['bob'] * 1.5 + q['wind'] * 15 - q['hit'] * 14 - q['hurt'] * 4 + d * 12
    if q['anim'] == 'attack2': op = 4 + q['wind'] * 10 + q['hit'] * 4
    op = max(0, op)
    c.part([('poly', [(x - 17, y), (x + 17, y), (x + 14, y + 8), (x, y + 10), (x - 14, y + 8)])], dk)   # 下の殻
    if op > 2:
        c.part([('poly', [(x - 15, y), (x + 15, y), (x + 13, y - op * .7), (x - 13, y - op * .7)])], R3((230, 130, 150)))   # 中身
        c.part([('ell', (x + 4, y - op * .4), 3, 3)], R3((250, 250, 255)))   # 真珠
        if not d:
            for ex in (-8, -4, 10): eyes(c, x + ex, y - op * .5, (120, 230, 255))
    ang = -op * 2.2   # 上の殻は左のちょうつがいで開く
    def rot(px, py): r = math.radians(ang); dx, dy = px + 17, py; return (x - 17 + dx * math.cos(r) - dy * math.sin(r), y + dx * math.sin(r) + dy * math.cos(r))
    c.part([('poly', [rot(-17, 0), rot(-15, -9), rot(-7, -15), rot(3, -16), rot(12, -11), rot(17, 0)])], sh)
    for k in range(5): a = rot(-12 + k * 6, -1); b = rot(-9 + k * 4.5, -12); c.part([('limb', a, b, .5, .5)], dk, False)
    c.outline(); return c.img()

# ---------------------------------------------------------------- 第3ワールド：沼と森の生き物
def snake(q):         # 沼へび：かま首をもたげる。とびのいて かみつく
    c = Canvas(72, 44); g_ = 40; body = R3((120, 150, 60)); bel = R3((220, 210, 120)); d = q['dead']
    hx = 46 + q['hit'] * 12 - q['wind'] * 6; hy = g_ - 20 - q['wind'] * 4 + q['hit'] * 6 + q['bob'] + d * 16
    pts = [(hx, hy), (hx - 5, hy + 7 - d * 4), (hx - 4, min(g_ - 4, hy + 14))]
    for k in range(7): pts.append((36 - k * 4.4, g_ - 4 + math.sin(q['walk'] + k * 1.2) * 1.8))
    for k in range(len(pts) - 1): c.part([('limb', pts[k + 1], pts[k], lerp(4.6, 1.4, (k + 1) / 9), lerp(4.6, 1.4, k / 9))], body)
    for k in range(3, 9, 2): c.px(pts[k][0], pts[k][1] - 1, body[0]); c.px(pts[k][0] + 1, pts[k][1] - 1, body[0])
    op = q['wind'] * 4 + q['hit'] * 2
    c.part([('ell', (hx - 3, hy + 4), 5.6 - d * 2, 5)], body)   # コブラのえり
    c.part([('poly', [(hx - 3, hy - 3), (hx + 7, hy - 2 - op * .5), (hx + 6, hy + 1), (hx - 3, hy + 2)])], body)
    c.part([('poly', [(hx - 2, hy + 1), (hx + 6, hy + 1 + op), (hx - 2, hy + 3)])], bel)
    if op > 1: c.px(hx + 5, hy, (255, 255, 240)); c.px(hx + 5, hy + 1, (255, 255, 240)); c.part([('limb', (hx + 6, hy + 1), (hx + 10, hy + 2), .5, .5)], flat((230, 60, 80)), False)
    eyes(c, hx + 2, hy - 1, (255, 200, 60), d)
    c.outline(); return c.img()
def wasp(q):          # 毒ばち：すばやく飛んで、針で刺す
    c = Canvas(48, 40); f = q['i']; d = q['dead']; x = 23; y = 18 + [0, 1, 0, -1][f % 4] + d * 12; atk = q['anim'] == 'attack'
    ye = R3((240, 200, 50)); bk = R3((50, 40, 40)); wg = [-8, 6, -4, 8][f % 4]
    if not d:
        for dx in (-2, 3): c.part([('poly', [(x + dx, y - 4), (x + dx - 10, y - 10 - wg), (x + dx - 3, y - 14 - wg * .5), (x + dx + 3, y - 5)])], flat((220, 236, 250)), False)
    ax, ay = (x - 9, y + 3) if not atk else (x - 5, y + 8)
    c.part([('limb', (x - 2, y), (ax, ay), 5, 3.6)], ye)
    for k in range(3): t = .25 + k * .28; px, py = lerp(x - 2, ax, t), lerp(y, ay, t); c.part([('limb', (px - 1, py - 4), (px + 1, py + 4), 1.1, 1.1)], bk, False)
    tip = (ax - 5, ay + 2) if not atk else (ax + 2, ay + 7)
    c.part([('limb', (ax, ay), tip, 1.2, .4)], bk, False)
    c.part([('ell', (x + 3, y - 1), 4.4, 4)], bk); c.part([('ell', (x + 9, y), 3.6, 3.6)], ye)
    c.part([('ell', (x + 10, y - 1), 1.6, 2)], flat((200, 40, 40)), False)
    c.part([('limb', (x + 10, y - 3), (x + 14, y - 8), .5, .5), ('limb', (x + 2, y + 3), (x, y + 8), .6, .5), ('limb', (x + 5, y + 3), (x + 6, y + 8), .6, .5)], bk, False)
    c.outline(); return fade(c, 1 - d * .3)
def mist(q):          # 霧の精霊：もやの体。剣がすりぬける
    c = Canvas(48, 56); f = q['i']; d = q['dead']; x = 24; y = 22 + [0, 1, 2, 1][f % 4]; atk = q['anim'] == 'attack'
    a = R3((176, 170, 226)); b = R3((226, 222, 250)); w = [0, 1.5, 0, -1.5][f % 4]
    c.part([('poly', [(x - 9, y + 4), (x - 11 + w, y + 22), (x - 6 - w, y + 17), (x - 2 + w, y + 28 - d * 8), (x + 3 - w, y + 18), (x + 8 + w, y + 24), (x + 10, y + 4)])], a, False)
    for cx, cy, r in ((-6, 0, 7), (6, -1, 7.5), (0, -6, 8), (0, 4, 9)): c.part([('ell', (x + cx + w * .5, y + cy), r - d * 3, r - d * 3)], a, False)
    for cx, cy, r in ((-3, -4, 5), (4, -2, 4.5)): c.part([('ell', (x + cx, y + cy), r - d * 2, r - d * 2)], b, False)
    for side in (-1, 1):
        ex = x + side * (13 + atk * 4); ey = y + 4 - atk * 6
        c.part([('limb', (x + side * 8, y + 2), (ex, ey), 3, 1.6)], a, False)
    if d < .6:
        c.part([('ell', (x - 3, y - 2), 1.6, 2.2), ('ell', (x + 4, y - 2), 1.6, 2.2)], flat((90, 60, 170)), False); c.px(x - 3, y - 2, (255, 255, 255)); c.px(x + 4, y - 2, (255, 255, 255))
        if atk: c.part([('ell', (x + .5, y + 4), 2.4, 3)], flat((90, 60, 170)), False)
    return fade(c, .86 - d * .5)
def moth(q):          # りんぷんの蛾：目玉もようの羽。りんぷんの玉をとばす
    c = Canvas(56, 56); f = q['i']; d = q['dead']; x = 28; y = 28 + [0, 1, 2, 1][f % 4] + d * 12
    fl = [1, .55, .2, .6][f % 4] if not d else .3; wing = R3((206, 150, 196)); w2 = R3((150, 110, 170)); fur = R3((236, 226, 200))
    sp = 1 + q['wind'] * .25
    for side in (-1, 1):
        c.part([('poly', [(x, y - 3), (x + side * 22 * fl * sp, y - 17), (x + side * 24 * fl * sp, y - 3), (x + side * 9 * fl, y + 2)])], wing)
        c.part([('poly', [(x, y + 1), (x + side * 16 * fl, y + 4), (x + side * 13 * fl, y + 15), (x + side * 3, y + 9)])], w2)
        c.part([('ell', (x + side * 14 * fl * sp, y - 9), 3.4 * fl + .6, 3.4)], flat((40, 30, 60)), False); c.px(x + side * 14 * fl * sp, y - 9, (255, 220, 120))
    c.part([('ell', (x, y + 2), 3.6, 8), ('ell', (x, y - 7), 3.4, 3.4)], fur)
    c.part([('limb', (x - 1, y - 9), (x - 6, y - 16), .5, .5), ('limb', (x + 1, y - 9), (x + 6, y - 16), .5, .5)], w2, False)
    c.px(x - 1, y - 7, (255, 90, 60)); c.px(x + 2, y - 7, (255, 90, 60))
    c.outline()
    if q['wind'] > .5 or q['hit'] > 0:
        for k in range(6): c.px(x - 10 + k * 4, y + 12 + (k * 7 + f * 3) % 8, (255, 240, 170))
    return fade(c, 1 - d * .3)

def frog(q):          # 毒ガエル：とびかかる。倒すと毒の雲を残す
    c = Canvas(96, 72); g_ = 66; skin = R3((116, 156, 62)); dk = R3((80, 112, 50)); bel = R3((226, 214, 130)); d = q['dead']; an = q['anim']
    hop = abs(math.sin(q['walk'])) * 5 if an == 'walk' else 0
    x = 44 + q['hit'] * 8 - q['wind'] * 3; y = g_ - 13 - hop - q['hit'] * 6 + q['wind'] * 3 + d * 6 + q['bob'] * .6
    st = min(1, hop / 4 + q['hit'])
    c.part([('limb', (x - 10, y + 4), (x - 19 + st * 4, y - 2 + st * 8), 7, 5), ('limb', (x - 19 + st * 4, y - 2 + st * 8), (x - 12 - st * 8, g_ - 3), 4.6, 3), ('ell', (x - 9 - st * 10, g_ - 2), 6, 2)], dk)
    c.part([('ell', (x, y), 16, 11.5 - d * 3)], skin)
    c.part([('ell', (x + 4, y + 5), 11, 6.5 - d * 2)], bel)
    for dx, dy in ((-9, -5), (-4, -8), (-12, 1), (-1, -4)): c.part([('ell', (x + dx, y + dy), 1.6, 1.3)], dk)
    c.part([('limb', (x + 8, y + 5), (x + 12 + q['hit'] * 4, g_ - 3 - q['hit'] * 4), 3.6, 2.6), ('ell', (x + 14 + q['hit'] * 4, g_ - 2 - q['hit'] * 4), 4.4, 1.8)], skin)
    hx, hy = x + 11, y - 4; op = 1 + q['wind'] * 4 + q['hurt'] * 2 + (5 if an == 'attack2' and q['hit'] > 0 else 0)
    c.part([('ell', (hx, hy), 10, 7)], skin)
    c.part([('poly', [(hx - 4, hy + 1), (hx + 10, hy), (hx + 9, hy + 2 + op), (hx - 3, hy + 4 + op * .6)])], flat((120, 30, 50)), False)
    c.part([('poly', [(hx - 5, hy + 3 + op * .7), (hx + 9, hy + 2 + op), (hx + 6, hy + 6 + op), (hx - 3, hy + 7 + op * .6)])], bel)
    if an == 'attack2' and q['hit'] > 0: c.part([('limb', (hx + 6, hy + 3), (hx + 12 + q['hit'] * 16, hy + 4), 1.6, 2), ('ell', (hx + 13 + q['hit'] * 16, hy + 4), 2.6, 2.2)], R3((236, 110, 140)))
    for side in (-3, 5):
        c.part([('ell', (hx + side, hy - 6), 3.4, 3.4)], skin)
        if d > .5: c.px(hx + side, hy - 6, (20, 10, 10))
        else: c.part([('ell', (hx + side + .5, hy - 6.5), 2, 2)], flat((250, 210, 70)), False); c.px(hx + side + 1, hy - 6, (20, 10, 10))
    c.outline(); return c.img()

# ---------------------------------------------------------------- 大きな生き物のボス
def tentacle(c, base, ang, n, seg, w0, curl, ramp, wave, ph_):
    tip = chain(c, base, ang, seg, n, w0, w0 * .22, curl, ramp, wave, ph_)
    return tip
def octopus(q):       # 大ダコ：触手でたたく・なぎはらう・つく
    W, H, g_ = 300, 230, 220; c = Canvas(W, H); skin = R3((196, 84, 100)); dk = R3((130, 50, 76)); bel = R3((240, 190, 180)); d = q['dead']; an = q['anim']
    x = 138; lift = {'leap': 30, 'roar': 10}.get(an, 0) * (1 if an != 'leap' else 1) + q['wind'] * 6
    sq = (q['hit'] if an == 'slam' else 0) * 14 + d * 44 + (10 if q['hurt'] else 0)
    y = g_ - 86 - lift + sq + q['bob'] * 2
    w = q['walk'] + q['t'] * 6.28
    # 奥の触手
    for k, a0 in enumerate((-100, -70, 60, 95)):
        tentacle(c, (x + (k - 1.5) * 16, y + 44 - sq * .5), a0 + (0 if not d else (k - 1.5) * 12), 7, 13, 11, (-9 if a0 < 0 else 9) * (1 - d * .5), dk, 14, w + k)
    # 頭（外とう）
    c.part([('ell', (x - 6, y - 14), 52, 62 - sq * .5), ('ell', (x, y + 26 - sq * .3), 44, 30)], skin)
    for dx, dy, r in ((-30, -40, 6), (-10, -56, 5), (-38, -8, 4), (12, -46, 4)): c.part([('ell', (x + dx, y + dy), r, r * .8)], dk)
    # 目
    ex, ey = x + 24, y + 14 - sq * .3
    if d > .5 or q['hurt']: c.part([('limb', (ex - 8, ey), (ex + 8, ey + 2), 2, 2)], DARK, False)
    else:
        c.part([('ell', (ex, ey), 11, 9)], R3((240, 220, 110))); c.part([('limb', (ex - 6, ey), (ex + 7, ey + 1), 2.6, 2.6)], DARK, False)
        c.part([('limb', (ex - 12, ey - 11), (ex + 12, ey - 7 + q['wind'] * 3), 3, 3)], dk)
    # 手前の触手（攻撃に使う1本と、支える2本）
    for k, a0 in enumerate((-60, 40)):
        tentacle(c, (x - 16 + k * 30, y + 48 - sq * .5), a0, 7, 13, 12, (-10 if a0 < 0 else 10), skin, 16, w + 2 + k)
    base = (x + 34, y + 36 - sq * .4)
    if an == 'slash': a0, curl = lerp(120, 185 + q['wind'] * 10, q['wind']) if q['hit'] == 0 else lerp(190, 96, min(1, q['hit'] * 1.6)), -6 + q['hit'] * 4
    elif an == 'sweep': a0, curl = lerp(100, 60, q['wind']) if q['hit'] == 0 else lerp(60, 98, q['hit']), lerp(8, -3, q['hit'])
    elif an == 'thrust': a0, curl = 92, lerp(26, 0, q['hit']) if q['hit'] > 0 else lerp(10, 26, q['wind'])
    elif an in ('roar', 'cast'): a0, curl = 150 + q['wind'] * 20, -8
    elif an == 'slam': a0, curl = 96, 2
    else: a0, curl = 108 - d * 10, 9 * (1 - d)
    tip = tentacle(c, base, a0, 9, 14, 14, curl, skin, 6, w)
    for k in range(4): t = add(base, V(a0 + curl * k * 2, 14 * (k * 2 + 1))); c.part([('ell', (t[0], t[1] + 3), 2.2, 1.6)], bel, False)   # 吸ばん
    if an == 'cast' and q['hit'] > 0: c.part([('ell', (x + 44, y + 30), 6 + q['hit'] * 5, 5 + q['hit'] * 4)], flat((40, 30, 60)), False)   # 墨
    c.outline(); return c.img()
def lantern(q):       # ちょうちんの大魚：大きな口でかみつく。地面にもぐる
    W, H, g_ = 240, 150, 140; c = Canvas(W, H); body = R3((54, 62, 120)); bel = R3((120, 110, 170)); fin = R3((100, 70, 160)); d = q['dead']; an = q['anim']
    lift = 26 if an == 'leap' else 0; sq = (q['hit'] * 8 if an == 'slam' else 0) + d * 18
    x = 108 + (q['hit'] * 16 - q['wind'] * 8 if an in ('slash', 'thrust', 'sweep') else 0); y = g_ - 50 - lift + sq + q['bob'] * 1.5
    op = 8 + q['wind'] * 34 - q['hit'] * 30 + (30 if an in ('roar', 'cast') else 0) * math.sin(q['t'] * 3.14) + q['hurt'] * 10 + d * 6
    if an == 'thrust': op = 30
    op = max(3, op)
    for k, bx in enumerate((x - 30, x + 10)):   # ひれの足
        a = math.sin(q['walk'] + k * 3.14) * 8
        c.part([('limb', (bx, y + 30), (bx + a + 6, g_ - 2), 8, 5), ('poly', [(bx + a - 2, g_ - 6), (bx + a + 20, g_ - 1), (bx + a - 4, g_ - 1)])], fin)
    tw = math.sin(q['walk'] * 1 + q['t'] * 6.28) * 8 + (q['hit'] * 30 if an == 'sweep' else 0)
    c.part([('poly', [(x - 58, y), (x - 96, y - 34 + tw), (x - 84, y + 2), (x - 98, y + 30 + tw), (x - 58, y + 12)])], fin)   # 尾びれ
    c.part([('ell', (x - 6, y), 62, 44 - sq)], body)
    for k in range(5): c.part([('poly', [(x - 44 + k * 16, y - 38 + abs(k - 2) * 5), (x - 38 + k * 16, y - 56 + abs(k - 2) * 6 + d * 10), (x - 30 + k * 16, y - 38 + abs(k - 2) * 5)])], fin)   # 背のとげ
    c.part([('ell', (x - 12, y + 20), 40, 18 - sq * .5)], bel)
    # 口
    mx = x + 22
    c.part([('poly', [(mx - 4, y - 8), (mx + 44, y - 12 - op * .5), (mx + 46, y + 6 + op * .7), (mx - 6, y + 24)])], flat((30, 10, 30)), False)
    c.part([('poly', [(mx - 10, y - 22), (mx + 46, y - 14 - op * .5), (mx + 40, y - 6 - op * .5), (mx - 6, y - 6)])], body)
    c.part([('poly', [(mx - 10, y + 22), (mx + 46, y + 4 + op * .7), (mx + 50, y + 12 + op * .7), (mx - 4, y + 34)])], body)
    for k in range(6):
        tx = mx + 4 + k * 7; c.part([('poly', [(tx, y - 8 - op * .5 * (k / 5)), (tx + 2.5, y + 4 - op * .2), (tx + 5, y - 8 - op * .5 * (k / 5))])], flat((244, 240, 220)), False)
        c.part([('poly', [(tx, y + 14 + op * .7 * (k / 5)), (tx + 2.5, y + 2 + op * .2), (tx + 5, y + 14 + op * .7 * (k / 5))])], flat((244, 240, 220)), False)
    c.part([('ell', (x + 14, y - 22), 7, 7)], flat((240, 240, 200)), False); c.part([('ell', (x + 16, y - 22), 3, 3)], DARK, False)
    lx, ly = x + 62, y - 70 + q['bob'] * 3 + q['wind'] * 6
    c.part([('limb', (x + 4, y - 40), (x + 30, y - 78), 2.4, 2), ('limb', (x + 30, y - 78), (lx, ly), 2, 1.6)], body)
    c.outline()
    gl = (255, 240, 150) if d < .8 else (100, 100, 120)
    c.part([('ell', (lx, ly + 4), 8 + q['hit'] * 3, 8 + q['hit'] * 3)], flat(gl), False); c.part([('ell', (lx - 2, ly + 2), 3, 3)], flat((255, 255, 240)), False)
    return c.img()
def toad(q):          # 沼の主の大ガエル：とびかかる・舌をのばす・毒の雲
    W, H, g_ = 240, 150, 140; c = Canvas(W, H); skin = R3((104, 140, 62)); dk = R3((70, 100, 50)); bel = R3((216, 206, 130)); d = q['dead']; an = q['anim']
    lift = 30 if an == 'leap' else 0; sq = (q['hit'] * 12 if an == 'slam' else 0) + d * 16 + q['wind'] * 6 * (an in ('slash', 'thrust', 'sweep'))
    x = 104 + (q['hit'] * 14 if an in ('slash', 'sweep') else 0); y = g_ - 44 - lift + sq + q['bob'] * 1.5
    sac = (math.sin(q['t'] * 3.14) * 16 if an in ('roar', 'cast') else 0) + max(0, q['bob']) * 3
    # うしろ足（たたんでいる／のばす）
    st = 1 if an == 'leap' else 0
    c.part([('limb', (x - 34, y + 14), (x - 62 + st * 10, y - 4 + st * 30), 20, 13), ('limb', (x - 62 + st * 10, y - 4 + st * 30), (x - 40 - st * 30, g_ - 6 + st * 4), 12, 8), ('ell', (x - 30 - st * 40, g_ - 4), 16, 4.5)], dk)
    c.part([('ell', (x - 10, y), 60, 40 - sq * .6)], skin)
    c.part([('ell', (x + 6, y + 18 + sac * .3), 40 + sac * .4, 22 + sac * .5 - sq * .3)], bel)
    for dx, dy, r in ((-40, -18, 6), (-22, -30, 5), (-52, 2, 5), (-8, -34, 4), (-30, -4, 4)): c.part([('ell', (x + dx, y + dy), r, r * .8)], dk)
    # 前足
    fa = math.sin(q['walk']) * 8; sl = (q['hit'] * 24 - q['wind'] * 18) if an == 'slash' else 0
    c.part([('limb', (x + 22, y + 16), (x + 34 + fa + sl, y + 30 - abs(sl) * .5 - q['wind'] * 10 * (an == 'slash')), 11, 8), ('limb', (x + 34 + fa + sl, y + 30 - q['wind'] * 14 * (an == 'slash')), (x + 42 + fa + sl * 1.4, g_ - 4 - q['wind'] * 20 * (an == 'slash')), 8, 6), ('ell', (x + 48 + fa + sl * 1.4, g_ - 3 - q['wind'] * 20 * (an == 'slash')), 12, 4)], skin)
    # 頭と口
    hx, hy = x + 34, y - 14 - sq * .3; op = 2 + q['wind'] * 8 + (16 if an == 'thrust' and q['hit'] > 0 else 0) + (14 * math.sin(q['t'] * 3.14) if an in ('roar', 'cast') else 0) + q['hurt'] * 6
    c.part([('ell', (hx, hy), 34, 22)], skin)
    c.part([('poly', [(hx - 20, hy + 4), (hx + 34, hy + 2), (hx + 30, hy + 8 + op), (hx - 16, hy + 12 + op * .6)])], flat((120, 30, 50)), False)
    c.part([('poly', [(hx - 22, hy + 8 + op * .7), (hx + 32, hy + 6 + op), (hx + 24, hy + 16 + op), (hx - 14, hy + 20 + op * .6)])], bel)
    if an == 'thrust' and q['hit'] > 0: c.part([('limb', (hx + 20, hy + 8), (hx + 34 + q['hit'] * 70, hy + 14), 5, 6), ('ell', (hx + 36 + q['hit'] * 70, hy + 14), 8, 7)], R3((236, 110, 140)))   # 舌
    for side in (-10, 16):
        c.part([('ell', (hx + side, hy - 18), 10, 10)], skin)
        if d > .5 or q['hurt']: c.part([('limb', (hx + side - 5, hy - 18), (hx + side + 5, hy - 17), 1.6, 1.6)], DARK, False)
        else: c.part([('ell', (hx + side + 1, hy - 19), 6.5, 6.5)], flat((250, 210, 70)), False); c.part([('limb', (hx + side - 3, hy - 19), (hx + side + 5, hy - 19), 2, 2)], DARK, False)
    c.px(hx + 28, hy - 2, (30, 20, 20)); c.px(hx + 24, hy - 3, (30, 20, 20))
    c.outline(); return c.img()
def worm(q):          # 根をはむ大虫：地面から体を出して たたきつける・もぐる
    W, H, g_ = 240, 190, 180; c = Canvas(W, H); bark = R3((156, 116, 76)); band = R3((110, 78, 54)); bel = R3((226, 196, 140)); d = q['dead']; an = q['anim']
    # 体は地面（x=96）から上へのび、頭のほうで前へ曲がる
    rear = q['wind'] * (26 if an in ('slash', 'slam') else 8); fwd = q['hit'] * (34 if an in ('slash', 'slam') else 16) + (q['hit'] * 44 if an == 'thrust' else 0) - q['wind'] * 12 * (an == 'thrust')
    low = (q['hit'] * 50 if an == 'sweep' else 0) + d * 70 + (20 if q['hurt'] else 0) + (q['hit'] * 40 if an == 'slash' else 0)
    up = 24 if an == 'leap' else (14 * math.sin(q['t'] * 3.14) if an in ('roar', 'cast') else 0)
    n = 9; pts = []
    for k in range(n + 1):
        t = k / n
        px = 96 + math.sin(q['walk'] + t * 3) * 5 * (1 - t) + (fwd + 30) * t * t - rear * t * (1 - t) * 2.5 + math.sin(q['t'] * 6.28 + t * 4) * 3
        py = g_ - 4 - (118 + up - low) * (t ** .8) + rear * t * .3
        pts.append((px, py))
    for k in range(4): chain(c, (70 + k * 18, g_ - 2), -150 + k * 90 + math.sin(q['walk'] + k) * 10, 9, 3, 3, 1, 12, band, 8, q['t'] * 6 + k)   # 根
    for k in range(n):
        w0 = lerp(30, 22, k / n); c.part([('limb', pts[k], pts[k + 1], w0, w0 - 1)], bark if k % 2 else band)
        c.part([('ell', (pts[k][0] + 6, pts[k][1]), w0 * .3, w0 * .25)], bel)
    hx, hy = pts[-1]; aim = V(60 - low * .5 + rear, 1); op = 6 + q['wind'] * 10 + (10 * math.sin(q['t'] * 3.14) if an in ('roar', 'cast') else 0) + q['hurt'] * 4 - d * 4
    cx, cy = hx + aim[0] * 8, hy + aim[1] * 8
    c.part([('ell', (cx, cy), 17, 17)], bark)
    c.part([('ell', (cx + aim[0] * 6, cy + aim[1] * 6), 7 + op * .6, 7 + op * .6)], flat((70, 20, 30)), False)   # 丸い口
    for k in range(8):
        a = k * 45 + q['t'] * 40; r = 8 + op * .6; t0 = (cx + aim[0] * 6 + math.sin(math.radians(a)) * r, cy + aim[1] * 6 + math.cos(math.radians(a)) * r)
        c.part([('limb', t0, (cx + aim[0] * 6 + math.sin(math.radians(a)) * r * .45, cy + aim[1] * 6 + math.cos(math.radians(a)) * r * .45), 2.2, .6)], flat((244, 236, 210)), False)
    for k in (-1, 1): c.part([('poly', [(cx - 8, cy - 12 * k), (cx - 20, cy - 22 * k), (cx - 2, cy - 15 * k)])], band)   # つの
    if d < .6 and not q['hurt']: c.px(cx - 6, cy - 9, (255, 220, 90)); c.px(cx - 5, cy - 9, (255, 220, 90)); c.px(cx - 6, cy - 8, (255, 220, 90))
    c.outline(); return c.img()

creature('w2_crab', 'crawler', crab); creature('w2_jelly', 'bat', jelly); creature('w2_eel', 'spider', eel); creature('w2_shark', 'wolf', shark)
creature('w2_deepfish', 'gazer', deepfish); creature('w2_wisp', 'ghost', wisp); creature('w2_clam', 'bloated', clam)
creature('w3_toad', 'bloated', frog); creature('w3_snake', 'crawler', snake); creature('w3_wasp', 'bat', wasp); creature('w3_mist', 'ghost', mist); creature('w3_moth', 'gazer', moth)
creature('boss_w2_octopus', 'boss_giant', octopus); creature('boss_w2_lantern', 'boss_wolf', lantern); creature('boss_w3_toad', 'boss_wolf', toad); creature('boss_w3_worm', 'boss_warden', worm)

# ---------------------------------------------------------------- 人型：頭の形
BLK = ((14, 10, 16),) * 3
def tricorn(c, h, s, p, R):       # 海ぞく：どくろに三角帽子
    x, y = h
    c.part([('ell', (x, y - .4 * s), 3.3 * s, 3.5 * s), ('poly', [(x - 1.6 * s, y + 1 * s), (x + 3 * s, y + 1 * s), (x + 2.4 * s, y + 4 * s), (x - .6 * s, y + 4 * s)])], R['skin'])
    c.part([('ell', (x + 1.6 * s, y - .2 * s), 1.1 * s, 1.2 * s)], BLK, False); c.px(x + 1.8 * s, y - .2 * s, (120, 255, 230))
    c.px(x + 1 * s, y + 3 * s, (20, 14, 20)); c.px(x + 2.4 * s, y + 3 * s, (20, 14, 20))
    c.part([('poly', [(x - 6.5 * s, y - 2 * s), (x - 3 * s, y - 4.4 * s), (x - 1 * s, y - 7.6 * s), (x + 2.6 * s, y - 5 * s), (x + 7 * s, y - 2.4 * s), (x + 4 * s, y - 1.6 * s), (x - 4 * s, y - 1.2 * s)])], R['helm'])
    c.part([('limb', (x - 5 * s, y - 2 * s), (x + 5.4 * s, y - 2.4 * s), .6 * s, .6 * s)], R['trim'], False)
    if 'beard' in R: c.part([('poly', [(x - .6 * s, y + 3 * s), (x + 2.8 * s, y + 3 * s), (x + 1.6 * s, y + 8 * s), (x + .4 * s, y + 6 * s), (x - .4 * s, y + 7 * s)])], R['beard'])
def sharkhead(c, h, s, p, R):     # 魚人の槍兵：さめの頭
    x, y = h
    c.part([('poly', [(x - 3.6 * s, y + 3.6 * s), (x - 4 * s, y - 2 * s), (x - 1 * s, y - 4.4 * s), (x + 3 * s, y - 3 * s), (x + 7.4 * s, y - .4 * s), (x + 3.4 * s, y + 1 * s), (x + 4 * s, y + 3.4 * s)])], R['skin'])
    c.part([('poly', [(x - 2.6 * s, y - 3.6 * s), (x - 4 * s, y - 9 * s), (x + 1 * s, y - 4.2 * s)])], R['fin'])
    for k in range(3): c.px(x + (3.6 + k * .9) * s, y + 1.2 * s, (255, 255, 240))
    c.part([('ell', (x + 1.8 * s, y - 1.4 * s), .9 * s, .9 * s)], BLK, False); c.px(x + 1.9 * s, y - 1.4 * s, (255, 70, 60))
    for k in range(3): c.part([('limb', (x - (1 + k) * s, y + .4 * s), (x - (1.4 + k) * s, y + 2.4 * s), .3 * s, .3 * s)], BLK, False)
def siren(c, h, s, p, R):         # 人魚：長い髪と 貝のかんむり
    x, y = h
    c.part([('poly', [(x - 3 * s, y - 3 * s), (x - 6.5 * s - p['cape'] * .04, y + 2 * s), (x - 7 * s - p['cape'] * .06, y + 11 * s), (x - 3.4 * s, y + 9 * s), (x - 2 * s, y + 3 * s)])], R['hair'])
    c.part([('ell', (x, y), 3.2 * s, 3.8 * s)], R['skin'])
    c.part([('poly', [(x - 3.6 * s, y - .6 * s), (x - 3 * s, y - 4.4 * s), (x + 1 * s, y - 4.8 * s), (x + 3.2 * s, y - 2.6 * s), (x + 1 * s, y - 2.2 * s), (x - 1.6 * s, y + 1 * s)])], R['hair'])
    c.part([('poly', [(x - 2.4 * s, y - 4 * s), (x - 1.6 * s, y - 7 * s), (x - .2 * s, y - 4.8 * s), (x + 1 * s, y - 7.6 * s), (x + 2 * s, y - 4.4 * s)])], R['crown'])
    c.px(x + 1.8 * s, y - .2 * s, (20, 30, 60)); c.px(x + 1.8 * s, y - .2 * s - 1, (120, 255, 240)); c.px(x + 2 * s, y + 2 * s, (200, 60, 90))
    c.part([('poly', [(x - 3 * s, y - 1 * s), (x - 5.6 * s, y - 2.6 * s), (x - 3.2 * s, y + 1 * s)])], R['fin'])
def diver(c, h, s, p, R):         # おぼれた騎士：丸い潜水かぶとに ふじつぼ
    x, y = h
    c.part([('ell', (x, y), 4.6 * s, 4.8 * s)], R['helm'])
    c.part([('ell', (x + 1.6 * s, y - .2 * s), 2.3 * s, 2.3 * s)], R['trim']); c.part([('ell', (x + 1.6 * s, y - .2 * s), 1.5 * s, 1.5 * s)], ((10, 30, 40), (20, 60, 70), (60, 140, 140)))
    c.px(x + 1.8 * s, y - .4 * s, (150, 255, 240)); c.px(x + 2.6 * s, y - .4 * s, (150, 255, 240))
    for dx, dy in ((-2.6, -3), (-3.4, 1), (-.6, -4.2), (-1.6, 3.4)): c.part([('ell', (x + dx * s, y + dy * s), .9 * s, .8 * s)], R['bone'])
    c.part([('limb', (x - 3 * s, y + 4.4 * s), (x + 3.4 * s, y + 4.4 * s), 1 * s, 1 * s)], R['trim'], False)
def cobra(c, h, s, p, R):         # 海へびの衛兵：えりを広げた へびの頭
    x, y = h
    c.part([('poly', [(x - 2 * s, y - 4 * s), (x - 5.6 * s, y - 1 * s), (x - 4.6 * s, y + 4.4 * s), (x - 1 * s, y + 5 * s), (x + 1 * s, y + 1 * s)])], R['fin'])
    c.part([('poly', [(x - 2.6 * s, y + 3 * s), (x - 3 * s, y - 2.6 * s), (x - .4 * s, y - 4.6 * s), (x + 3.4 * s, y - 3.4 * s), (x + 6.4 * s, y - .6 * s), (x + 5.6 * s, y + 1.4 * s), (x + 1.6 * s, y + 2 * s)])], R['skin'])
    c.part([('limb', (x + 1.2 * s, y - 1.6 * s), (x + 3 * s, y - 1.2 * s), .7 * s, .5 * s)], flat((255, 220, 70)), False); c.px(x + 2.2 * s, y - 1.4 * s, (20, 10, 10))
    c.part([('limb', (x + 6 * s, y + .6 * s), (x + 8.4 * s, y + 1.4 * s), .3 * s, .3 * s)], flat((230, 60, 80)), False)
def coralhead(c, h, s, p, R):     # さんごのゴーレム：頭から さんごが生えている
    x, y = h; y += 1.5 * s; x += 1.5 * s
    for bx, top, lean_ in ((-3, 9, -2.4), (-.6, 11.5, .4), (2, 8.6, 2.6)):
        c.part([('limb', (x + bx * s, y - 2 * s), (x + (bx + lean_) * s, y - top * s), 1.5 * s, .9 * s), ('limb', (x + (bx + lean_ * .5) * s, y - top * .55 * s), (x + (bx + lean_ * .5 + 2.2) * s, y - top * .8 * s), 1 * s, .7 * s)], R['wart'])
    c.part([('ell', (x, y), 4.6 * s, 4 * s), ('poly', [(x - 2 * s, y + 1 * s), (x + 5 * s, y + 1.6 * s), (x + 4 * s, y + 5.4 * s), (x - 2 * s, y + 5 * s)])], R['skin'])
    c.part([('ell', (x + 1.6 * s, y - .4 * s), 1.2 * s, 1.2 * s)], BLK, False); c.px(x + 1.8 * s, y - .4 * s, (120, 255, 240)); c.px(x + 1.8 * s + 1, y - .4 * s, (120, 255, 240))
    c.part([('limb', (x + .4 * s, y + 3.4 * s), (x + 4 * s, y + 3.6 * s), .6 * s, .6 * s)], BLK, False)
def toadhead(c, h, s, p, R):      # 毒ガエル：横に広い口と とび出た目
    x, y = h
    c.part([('ell', (x + .6 * s, y + 1 * s), 4.6 * s, 3.4 * s)], R['skin'])
    c.part([('ell', (x - .6 * s, y - 2 * s), 1.9 * s, 1.9 * s), ('ell', (x + 2.6 * s, y - 2.2 * s), 1.9 * s, 1.9 * s)], R['skin'])
    for ex in (-.4, 2.8): c.part([('ell', (x + ex * s, y - 2.3 * s), 1.1 * s, 1.1 * s)], flat((250, 210, 70)), False); c.px(x + (ex + .2) * s, y - 2.3 * s, (20, 10, 10))
    c.part([('limb', (x - 2 * s, y + 2 * s), (x + 4.8 * s, y + 1.6 * s), .5 * s, .5 * s)], BLK, False)
    c.part([('ell', (x + 1 * s, y + 3.6 * s), 3.4 * s, 1.4 * s)], R['wart'])
def cap(c, h, s, p, R):           # きのこ：大きなかさに白い点
    x, y = h
    c.part([('ell', (x, y + 1 * s), 2.6 * s, 3 * s)], R['skin'])
    c.px(x + 1.2 * s, y + 1 * s, (20, 14, 20)); c.px(x + 2.2 * s, y + 1 * s, (20, 14, 20))
    c.part([('poly', [(x - 6.4 * s, y - .4 * s), (x - 5 * s, y - 4.4 * s), (x - 1.6 * s, y - 7.4 * s), (x + 2.4 * s, y - 7 * s), (x + 6 * s, y - 3.6 * s), (x + 6.6 * s, y - .6 * s), (x, y - 1.6 * s)])], R['helm'])
    for dx, dy, r in ((-3.4, -3.6, 1), (.4, -5.4, 1.2), (3.6, -3, .9), (-1, -2.6, .6)): c.part([('ell', (x + dx * s, y + dy * s), r * s, r * .8 * s)], R['bone'])
def rhino(c, h, s, p, R):         # よろい虫：一本づのの かぶと虫
    x, y = h
    c.part([('ell', (x, y), 4.2 * s, 4.2 * s)], R['helm'])
    c.part([('poly', [(x + 1 * s, y - 1 * s), (x + 6 * s, y - 3 * s), (x + 8.6 * s, y - 8 * s), (x + 9.6 * s, y - 5 * s), (x + 7 * s, y - .6 * s), (x + 3 * s, y + 1.6 * s)])], R['bone'])
    c.part([('poly', [(x - 1 * s, y - 3.6 * s), (x + .4 * s, y - 7 * s), (x + 1.6 * s, y - 3.6 * s)])], R['bone'])
    c.px(x + 2 * s, y - .6 * s, (255, 120, 40)); c.px(x + 2 * s + 1, y - .6 * s, (255, 120, 40))
    c.part([('limb', (x - 3.6 * s, y + 1.6 * s), (x + 3 * s, y + 2.4 * s), .5 * s, .5 * s)], BLK, False)
def flower(c, h, s, p, R):        # 食人花：花びらのまん中に 牙のある口
    x, y = h; x += 1 * s
    for k in range(7):
        a = k * 51 + 10; t = add((x, y), V(a, 6.2 * s))
        c.part([('limb', (x, y), t, 2.4 * s, 1.6 * s)], R['helm'] if k % 2 else R['plume'])
    c.part([('ell', (x, y), 3.6 * s, 3.6 * s)], R['skin'])
    c.part([('ell', (x + 1 * s, y + .4 * s), 2.4 * s, 2 * s)], flat((90, 16, 40)), False)
    for k in range(4): c.part([('poly', [(x + (-.6 + k * .9) * s, y - 1.2 * s), (x + (-.2 + k * .9) * s, y + .2 * s), (x + (.2 + k * .9) * s, y - 1.2 * s)])], flat((250, 246, 220)), False)
    for k in range(3): c.part([('poly', [(x + (-.2 + k * 1) * s, y + 2 * s), (x + (.2 + k * 1) * s, y + .8 * s), (x + (.6 + k * 1) * s, y + 2 * s)])], flat((250, 246, 220)), False)
def witchhat(c, h, s, p, R):      # 森の魔女：とんがり帽子と 光る目
    x, y = h
    c.part([('ell', (x + .4 * s, y + .3 * s), 3 * s, 3.6 * s)], ((8, 6, 12),) * 3, False)
    c.part([('poly', [(x - 4.4 * s, y + 4 * s), (x - 4.6 * s, y - 1 * s), (x - 2 * s, y - 3 * s), (x + 2 * s, y - 3 * s), (x + 3.6 * s, y - 1.6 * s), (x + 1 * s, y - 1.4 * s), (x - .4 * s, y + 1 * s), (x + .6 * s, y + 4.4 * s)])], R['cape'])
    c.part([('poly', [(x - 7 * s, y - 2 * s), (x - 2.6 * s, y - 4 * s), (x - 3.6 * s - p['cape'] * .03, y - 13 * s), (x + 1 * s, y - 8 * s), (x + 2.6 * s, y - 4 * s), (x + 7 * s, y - 2.6 * s), (x, y - 1.6 * s)])], R['helm'])
    c.part([('limb', (x - 2.6 * s, y - 3.8 * s), (x + 2.6 * s, y - 3.8 * s), .6 * s, .6 * s)], R['trim'], False)
    c.px(x + 1.8 * s, y - .2 * s, (170, 255, 120)); c.px(x + 2.8 * s, y - .2 * s, (120, 200, 80))
def leafhelm(c, h, s, p, R):      # いばらの番人：葉っぱのかぶと
    x, y = h
    c.part([('ell', (x, y), 3.3 * s, 3.9 * s)], R['skin'])
    c.part([('poly', [(x - 4 * s, y + 1 * s), (x - 4.4 * s, y - 3 * s), (x - 1.6 * s, y - 8.6 * s), (x + 1 * s, y - 5 * s), (x + 4.4 * s, y - 4.6 * s), (x + 3.6 * s, y - 1 * s), (x - 1 * s, y - 1 * s)])], R['helm'])
    c.part([('limb', (x - 1.6 * s, y - 7.6 * s), (x - .6 * s, y - 1.6 * s), .4 * s, .4 * s)], R['trim'], False)
    c.px(x + 2 * s, y + .4 * s, (255, 230, 90)); c.px(x + 3 * s, y + .4 * s, (200, 160, 60))
def treehead(c, h, s, p, R):      # 古木：葉のしげった頭と うろの目
    x, y = h; y += 1.5 * s; x += 1 * s
    for dx, dy, r in ((-3, -5, 4), (2.4, -6, 4.4), (-.4, -8.6, 3.6), (5, -3.4, 3), (-5.4, -2, 3)): c.part([('ell', (x + dx * s, y + dy * s), r * s, r * .85 * s)], R['wart'])
    c.part([('ell', (x, y), 4.2 * s, 4.4 * s), ('poly', [(x - 2 * s, y + 1 * s), (x + 4.6 * s, y + 1.6 * s), (x + 3.6 * s, y + 5.6 * s), (x - 2 * s, y + 5 * s)])], R['skin'])
    for ex in (.2, 2.8): c.part([('ell', (x + ex * s, y - .4 * s), .9 * s, 1.2 * s)], BLK, False); c.px(x + ex * s, y - .4 * s, (255, 200, 80))
    c.part([('poly', [(x + .4 * s, y + 2.6 * s), (x + 3.6 * s, y + 2.8 * s), (x + 2 * s, y + 4.6 * s)])], BLK, False)
    c.part([('limb', (x + 4 * s, y + .6 * s), (x + 6.6 * s, y - .4 * s), .7 * s, .4 * s)], R['skin'])
def antler(c, h, s, p, R):        # 森の守り手・うろの騎士：鹿のつののかぶと
    x, y = h
    for d_ in (-1, 1):
        b = (x + d_ * 1.6 * s, y - 3.4 * s); m = (x + d_ * 3.6 * s, y - 7.6 * s); t = (x + d_ * 2.6 * s, y - 11.6 * s)
        c.part([('limb', b, m, 1 * s, .8 * s), ('limb', m, t, .8 * s, .4 * s), ('limb', m, (x + d_ * 6.4 * s, y - 9 * s), .7 * s, .4 * s), ('limb', (x + d_ * 2.6 * s, y - 5.6 * s), (x + d_ * 5.4 * s, y - 5.4 * s), .6 * s, .4 * s)], R['bone'])
    c.part([('ell', (x, y - .3 * s), 3.9 * s, 4.2 * s), ('poly', [(x - 3 * s, y), (x + 3.6 * s, y), (x + 2.8 * s, y + 4 * s), (x - 2.4 * s, y + 4 * s)])], R['helm'])
    c.part([('poly', [(x + .2 * s, y - 1.6 * s), (x + 3.8 * s, y - 1.2 * s), (x + 3 * s, y + 2.6 * s), (x + .6 * s, y + 2.4 * s)])], BLK, False)
    c.px(x + 2 * s, y - .2 * s, (255, 190, 60)); c.px(x + 2 * s, y - .2 * s + 1, (255, 150, 40))
def idolhead(c, h, s, p, R):      # 石の海神像：四角い石の顔に ひれのかざり
    x, y = h
    for d_ in (-1, 1): c.part([('poly', [(x + d_ * 3 * s, y - 3 * s), (x + d_ * 8 * s, y - 7 * s), (x + d_ * 7 * s, y - 1 * s), (x + d_ * 9 * s, y + 2 * s), (x + d_ * 3.4 * s, y + 2 * s)])], R['crown'])
    c.part([('poly', [(x - 4 * s, y - 4.6 * s), (x + 4.2 * s, y - 4.6 * s), (x + 4.6 * s, y + 4.6 * s), (x - 3.6 * s, y + 4.6 * s)])], R['helm'])
    c.part([('poly', [(x - 3 * s, y - 4.6 * s), (x, y - 9 * s), (x + 3.4 * s, y - 4.6 * s)])], R['crown'])
    for ex in (-.6, 2.6): c.part([('limb', (x + ex * s, y - 1.2 * s), (x + (ex + 1.4) * s, y - 1.2 * s), .9 * s, .9 * s)], flat((90, 255, 240)), False)
    c.part([('limb', (x + .4 * s, y + 2.4 * s), (x + 3.4 * s, y + 2.4 * s), .6 * s, .6 * s)], BLK, False); c.part([('limb', (x + 1.9 * s, y - .4 * s), (x + 1.9 * s, y + 1.2 * s), .5 * s, .5 * s)], BLK, False)
def seaking(c, h, s, p, R):       # 沈んだ都の王：さんごの冠と 長いひげ
    x, y = h
    c.part([('ell', (x, y), 3.4 * s, 4.2 * s), ('poly', [(x - 2 * s, y + 1 * s), (x + 3.2 * s, y + 1 * s), (x + 2.4 * s, y + 4.6 * s), (x - 1 * s, y + 4.4 * s)])], R['bone'])
    c.part([('ell', (x + 1.6 * s, y + .2 * s), 1 * s, 1.1 * s)], BLK, False); c.px(x + 1.6 * s, y + .2 * s, (120, 255, 250)); c.px(x + 1.6 * s + 1, y + .2 * s, (120, 255, 250))
    c.part([('poly', [(x - 1.6 * s, y + 3 * s), (x + 3 * s, y + 3 * s), (x + 3.4 * s, y + 8 * s), (x + 1.4 * s, y + 13 * s), (x + .6 * s, y + 9 * s), (x - 1 * s, y + 11 * s)])], R['beard'])
    for bx, top, ln in ((-3.4, 8, -2), (-1, 10.6, -.4), (1.6, 9.6, 1.4), (3.8, 7, 2.6)):
        c.part([('limb', (x + bx * s, y - 2.6 * s), (x + (bx + ln) * s, y - top * s), 1.1 * s, .6 * s), ('limb', (x + (bx + ln * .5) * s, y - top * .6 * s), (x + (bx + ln * .5 + 1.6) * s, y - top * .82 * s), .7 * s, .4 * s)], R['crown'])
    c.part([('limb', (x - 4 * s, y - 2.4 * s), (x + 4 * s, y - 2.4 * s), 1 * s, 1 * s)], R['trim'], False)
def veil(c, h, s, p, R):          # 胞子の女王：大きなきのこの かさと ベール
    x, y = h
    c.part([('poly', [(x - 5 * s, y - 2 * s), (x - 7 * s - p['cape'] * .03, y + 9 * s), (x - 3 * s, y + 7 * s), (x - 1 * s, y + 2 * s)])], R['plume'])
    c.part([('ell', (x, y + 1 * s), 2.8 * s, 3.4 * s)], R['skin'])
    c.px(x + 1.4 * s, y + .6 * s, (255, 120, 220)); c.px(x + 1.4 * s + 1, y + .6 * s, (255, 120, 220)); c.px(x + 1.8 * s, y + 3 * s, (120, 30, 80))
    c.part([('poly', [(x - 9 * s, y - .4 * s), (x - 7.6 * s, y - 5 * s), (x - 3 * s, y - 9.6 * s), (x + 3 * s, y - 9.4 * s), (x + 8 * s, y - 4.6 * s), (x + 9 * s, y - .6 * s), (x, y - 2 * s)])], R['helm'])
    for dx, dy, r in ((-5, -4.4, 1.4), (-.6, -7, 1.7), (4.6, -4.6, 1.3), (1.6, -3.6, .9), (-2.6, -2.8, .8)): c.part([('ell', (x + dx * s, y + dy * s), r * s, r * .8 * s)], R['bone'])
    for k in range(5): c.part([('limb', (x + (-7 + k * 3.6) * s, y - .8 * s), (x + (-7 + k * 3.6) * s, y + (.6 + (k % 2)) * s), .4 * s, .3 * s)], R['bone'], False)
def heartcrown(c, h, s, p, R):    # 大樹の心臓：木の顔に 枝のかんむり
    x, y = h
    for bx, top, ln in ((-4, 9, -3), (-1.6, 12, -1), (1.4, 12.6, 1), (4, 9.6, 3)):
        m = (x + (bx + ln * .5) * s, y - top * .6 * s)
        c.part([('limb', (x + bx * s, y - 2.6 * s), m, 1.3 * s, 1 * s), ('limb', m, (x + (bx + ln) * s, y - top * s), 1 * s, .5 * s), ('limb', m, (x + (bx + ln * .5 + 2.2) * s, y - top * .8 * s), .7 * s, .4 * s)], R['crown'])
        c.part([('ell', (x + (bx + ln) * s, y - top * s), 1.6 * s, 1.3 * s)], R['wart'])
    c.part([('ell', (x, y), 3.8 * s, 4.4 * s), ('poly', [(x - 2.4 * s, y + 1 * s), (x + 3.4 * s, y + 1 * s), (x + 2.6 * s, y + 5 * s), (x - 1.4 * s, y + 5 * s)])], R['bone'])
    for ex in (-.2, 2.2): c.part([('ell', (x + ex * s, y - .2 * s), .9 * s, 1.3 * s)], BLK, False); c.px(x + ex * s, y - .2 * s, (160, 255, 130)); c.px(x + ex * s, y - .2 * s + 1, (160, 255, 130))
    c.part([('poly', [(x - .6 * s, y + 3 * s), (x + 2.8 * s, y + 3 * s), (x + 2 * s, y + 8 * s), (x + .6 * s, y + 6.4 * s), (x - .2 * s, y + 7.4 * s)])], R['wart'])

# ---------------------------------------------------------------- 人型：色と武器
def human(name, base, anims, like, **over):
    if not want(name): return
    if name.startswith('boss'): over.setdefault('pauldron', 2.2)     # ボスは肩当てを小さく（顔がかくれないように）
    m = meta[like]; ch = recol(base, **over.pop('ramps', {})); ch.update(over)
    ground = over.pop('ground', None) or {72: 66, 104: 96, 90: 84, 150: 140, 190: 180, 230: 220, 200: 190}[m['h']]
    NEW[name] = sheet(ch, anims, m['w'], m['h'], ground, O + name + '.png'); print(name)
# -- 第2ワールド
human('w2_pirate', SK, so, 'skeleton', head=tricorn, bulk=.72, pauldron=1.8, skirt=1.3, weapon=dict(kind='sword', len=15, w=3.4, guard=2.6), slashcol=((90, 220, 210), (230, 255, 250)),
      ramps=dict(skin=R3((150, 226, 214)), armor=R3((46, 74, 110)), boot=R3((60, 44, 40)), helm=R3((40, 40, 60)), cloth=R3((150, 50, 60)), trim=R3((220, 180, 70)), blade=R3((190, 220, 226))))
human('w2_fishman', FI, so, 'fishman', head=sharkhead, bulk=1.0, pauldron=2.6, weapon=dict(kind='spear', len=24, w=4.4), slashcol=((120, 190, 255), (230, 245, 255)),
      ramps=dict(skin=R3((96, 126, 176)), fin=R3((70, 96, 150)), armor=R3((214, 110, 110)), boot=R3((80, 104, 150)), cloth=R3((60, 150, 150)), blade=R3((220, 236, 240)), trim=R3((240, 200, 90))))
human('w2_mermaid', PR, pr, 'priest', head=siren, bulk=.74, pauldron=1.4, skirt=2.3, capeL=0.1, capeW=0.1, weapon=dict(kind='staff', len=15, w=2.2),
      ramps=dict(skin=R3((170, 220, 210)), hair=R3((60, 170, 160)), fin=R3((230, 130, 160)), crown=R3((250, 230, 240)), armor=R3((230, 150, 170)), boot=R3((70, 170, 170)), cloth=R3((60, 150, 170)), cape=R3((60, 170, 160)), blade=R3((250, 250, 255)), wood=R3((230, 150, 160)), trim=R3((250, 220, 120))))
human('w2_knight', HK, hk, 'heavy', head=diver, weapon=dict(kind='hammer', len=18, w=3.4), shield=1.3, slashcol=((110, 220, 200), (220, 255, 245)),
      ramps=dict(armor=R3((70, 128, 112)), helm=R3((150, 120, 70)), boot=R3((56, 100, 92)), cloth=R3((60, 60, 100)), cape=R3((40, 80, 90)), trim=R3((214, 170, 80)), shield=R3((200, 96, 100)), blade=R3((90, 100, 110)), wood=R3((110, 80, 56)), bone=R3((226, 222, 200))))
human('w2_serpent', SP, so, 'spearman', head=cobra, bulk=.9, pauldron=2.4, weapon=dict(kind='spear', len=23, w=3.4), slashcol=((120, 250, 220), (230, 255, 245)),
      ramps=dict(skin=R3((70, 190, 150)), fin=R3((230, 200, 80)), armor=R3((40, 130, 130)), helm=R3((40, 130, 130)), boot=R3((40, 110, 100)), cloth=R3((230, 200, 80)), blade=R3((230, 250, 240)), wood=R3((90, 70, 60)), trim=R3((240, 210, 100))))
human('w2_golem', TR, tk, 'troll', head=coralhead, weapon=dict(kind='hammer', len=15, w=4.2), slashcol=((255, 170, 180), (255, 236, 236)),
      ramps=dict(skin=R3((150, 150, 166)), wart=R3((240, 120, 140)), armor=R3((150, 150, 166)), helm=R3((150, 150, 166)), boot=R3((120, 120, 140)), cloth=R3((230, 110, 130)), cape=R3((90, 150, 150)), trim=R3((240, 150, 160)), blade=R3((240, 130, 150)), wood=R3((230, 110, 130))))
# -- 第3ワールド
human('w3_shroom', SK, so, 'skeleton', head=cap, bulk=.86, pauldron=1.2, skirt=1.0, weapon=dict(kind='hammer', len=10, w=2.2), slashcol=((255, 170, 230), (255, 240, 250)),
      ramps=dict(skin=R3((236, 226, 200)), armor=R3((236, 226, 200)), boot=R3((200, 190, 166)), helm=R3((206, 70, 150)), bone=R3((255, 246, 236)), cloth=R3((150, 110, 150)), trim=R3((200, 160, 190)), blade=R3((150, 110, 90)), wood=R3((130, 96, 70))))
human('w3_beetle', HK, hk, 'heavy', head=rhino, bulk=1.25, pauldron=4.2, weapon=dict(kind='spear', len=20, w=4), shield=1.5, slashcol=((160, 255, 180), (236, 255, 240)),
      ramps=dict(armor=R3((40, 110, 90)), helm=R3((30, 84, 80)), boot=R3((40, 60, 60)), cloth=R3((110, 90, 40)), cape=R3((36, 90, 96)), trim=R3((200, 170, 70)), shield=R3((36, 120, 110)), blade=R3((90, 70, 50)), wood=R3((90, 70, 50)), bone=R3((70, 56, 44))))
human('w3_flower', OR, so, 'orc', head=flower, bulk=.95, pauldron=2.2, skirt=1.6, weapon=dict(kind='sword', len=13, w=2.6, guard=1.4), slashcol=((255, 130, 200), (255, 236, 246)),
      ramps=dict(skin=R3((236, 200, 90)), helm=R3((236, 80, 150)), plume=R3((250, 150, 200)), armor=R3((70, 140, 70)), boot=R3((56, 110, 60)), cloth=R3((110, 170, 80)), trim=R3((40, 90, 50)), blade=R3((120, 180, 90)), wood=R3((60, 110, 60))))
human('w3_witch', PR, pr, 'priest', head=witchhat, bulk=.8, pauldron=1.6, skirt=1.8, weapon=dict(kind='staff', len=16, w=2.2),
      ramps=dict(armor=R3((70, 96, 60)), boot=R3((60, 50, 44)), cloth=R3((90, 60, 110)), cape=R3((60, 84, 56)), helm=R3((74, 54, 96)), blade=R3((150, 250, 110)), wood=R3((110, 84, 56)), trim=R3((210, 180, 80))))
human('w3_thorn', SP, so, 'spearman', head=leafhelm, bulk=.92, pauldron=2.6, weapon=dict(kind='spear', len=23, w=3), slashcol=((170, 240, 120), (240, 255, 220)),
      ramps=dict(skin=R3((150, 120, 84)), helm=R3((70, 150, 70)), armor=R3((110, 84, 60)), boot=R3((84, 64, 48)), cloth=R3((60, 120, 60)), blade=R3((200, 220, 130)), wood=R3((70, 100, 50)), trim=R3((230, 110, 90))))
human('w3_treant', TR, tk, 'troll', head=treehead, bulk=1.6, weapon=dict(kind='hammer', len=17, w=3.2), slashcol=((190, 230, 130), (245, 255, 220)),
      ramps=dict(skin=R3((126, 92, 60)), wart=R3((70, 140, 60)), armor=R3((126, 92, 60)), helm=R3((126, 92, 60)), boot=R3((100, 72, 48)), cloth=R3((70, 130, 56)), cape=R3((60, 110, 50)), trim=R3((70, 140, 60)), blade=R3((110, 80, 54)), wood=R3((96, 70, 46))))
human('w3_guard', PA, hk, 'paladin', head=antler, shield=1.6, weapon=dict(kind='sword', len=19, w=3.6, guard=3.2), slashcol=((190, 255, 150), (245, 255, 230)),
      ramps=dict(armor=R3((96, 136, 80)), helm=R3((110, 84, 56)), boot=R3((84, 64, 46)), cloth=R3((150, 110, 50)), cape=R3((50, 100, 56)), trim=R3((226, 190, 90)), shield=R3((110, 84, 56)), bone=R3((226, 214, 180)), blade=R3((226, 236, 200))))
# -- ボス（人型）
human('boss_w2_captain', BO, bo2, 'boss', head=tricorn, pauldron=2.3, weapon=dict(kind='sword', len=25, w=5, guard=4.6), skirt=2.0, fuller=0, slashcol=((90, 230, 220), (230, 255, 250)),
      ramps=dict(skin=R3((150, 230, 216)), beard=R3((90, 170, 170)), helm=R3((34, 40, 64)), armor=R3((40, 70, 110)), pauld=R3((200, 160, 70)), boot=R3((50, 40, 44)), cloth=R3((150, 40, 56)), cape=R3((30, 56, 90)), trim=R3((230, 190, 80)), blade=R3((180, 226, 230))))
human('boss_w2_witch', BI, bo2, 'boss_bishop', head=siren, weapon=dict(kind='staff', len=27, w=3.4), skirt=2.8, bulk=.86, capeL=0.1, capeW=0.1, slashcol=((255, 170, 210), (255, 240, 250)),
      ramps=dict(skin=R3((176, 226, 216)), hair=R3((90, 60, 150)), fin=R3((240, 130, 170)), crown=R3((250, 236, 244)), armor=R3((110, 80, 160)), pauld=R3((240, 150, 180)), boot=R3((60, 150, 160)), cloth=R3((60, 150, 170)), cape=R3((90, 60, 150)), trim=R3((250, 220, 130)), blade=R3((250, 200, 230)), wood=R3((230, 190, 120))))
human('boss_w2_idol', WA, bo2, 'boss_warden', head=idolhead, weapon=dict(kind='hammer', len=25, w=5.6), bulk=1.3, slashcol=((90, 240, 230), (230, 255, 250)),
      ramps=dict(armor=R3((120, 130, 136)), pauld=R3((90, 100, 110)), helm=R3((136, 146, 150)), crown=R3((70, 150, 140)), boot=R3((96, 106, 112)), cloth=R3((60, 130, 120)), cape=R3((50, 110, 104)), trim=R3((70, 200, 190)), blade=R3((110, 120, 126)), wood=R3((90, 100, 106))))
human('boss_w2_king', FK, bo2, 'boss_first_king', head=seaking, pauldron=2.3, weapon=dict(kind='spear', len=31, w=7), fuller=0, slashcol=((110, 220, 255), (236, 250, 255)),
      ramps=dict(bone=R3((150, 190, 200)), beard=R3((70, 150, 160)), crown=R3((240, 110, 130)), armor=R3((40, 76, 130)), pauld=R3((226, 180, 80)), boot=R3((36, 60, 104)), cloth=R3((60, 150, 160)), cape=R3((30, 60, 110)), trim=R3((236, 196, 90)), blade=R3((240, 220, 130)), wood=R3((200, 160, 70))))
human('boss_w3_witch', BI, bo2, 'boss_bishop', head=witchhat, weapon=dict(kind='staff', len=27, w=3.4), skirt=2.6, bulk=.9, slashcol=((170, 255, 130), (240, 255, 220)),
      ramps=dict(armor=R3((70, 100, 60)), pauld=R3((90, 60, 110)), boot=R3((60, 50, 44)), cloth=R3((96, 60, 116)), cape=R3((56, 84, 54)), helm=R3((70, 50, 94)), blade=R3((160, 255, 120)), wood=R3((110, 84, 56)), trim=R3((214, 184, 84))))
human('boss_w3_knight', BO, bo2, 'boss', head=antler, weapon=dict(kind='sword', len=28, w=5, guard=4.6), fuller=1, fullercol=(255, 200, 80), slashcol=((255, 200, 110), (255, 244, 210)),
      ramps=dict(helm=R3((116, 86, 56)), bone=R3((226, 210, 170)), armor=R3((110, 84, 60)), pauld=R3((80, 130, 70)), boot=R3((84, 64, 48)), cloth=R3((60, 110, 56)), cape=R3((50, 96, 50)), trim=R3((230, 170, 70)), blade=R3((150, 110, 70))))
human('boss_w3_queen', GI, bo2, 'boss_giant', head=veil, weapon=dict(kind='staff', len=24, w=4), skirt=2.8, bulk=1.0, capeL=0.1, capeW=0.1, fuller=0, slashcol=((255, 150, 230), (255, 236, 250)),
      ramps=dict(skin=R3((240, 226, 210)), helm=R3((200, 70, 160)), bone=R3((255, 244, 240)), plume=R3((236, 190, 230)), armor=R3((226, 200, 216)), pauld=R3((200, 70, 160)), boot=R3((190, 160, 180)), cloth=R3((150, 80, 150)), cape=R3((150, 80, 150)), trim=R3((250, 220, 130)), blade=R3((255, 150, 230)), wood=R3((190, 160, 150))))
human('boss_w3_heart', FK, bo2, 'boss_first_king', head=heartcrown, weapon=dict(kind='hammer', len=24, w=4.6), fuller=1, fullercol=(170, 255, 120), bulk=1.2, slashcol=((170, 255, 130), (240, 255, 220)),
      ramps=dict(bone=R3((150, 112, 74)), wart=R3((80, 160, 70)), crown=R3((120, 88, 58)), armor=R3((126, 94, 62)), pauld=R3((80, 150, 70)), boot=R3((100, 74, 50)), cloth=R3((70, 130, 60)), cape=R3((56, 110, 54)), trim=R3((170, 240, 110)), blade=R3((110, 82, 54)), wood=R3((96, 70, 46))))

# コマの並び方を tools/sprite_meta.json に足す
mp = os.path.join(here, '..', 'sprite_meta.json'); allm = json.load(open(mp)); allm.update(NEW); json.dump(allm, open(mp, 'w'))
print(len(NEW), 'sheets')
