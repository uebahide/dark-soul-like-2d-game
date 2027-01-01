# ゲームの主人公の動きの表：名前・コマ数・速さ・くり返すか・その時刻の姿
#   写す：  python anims.py render <何番目> <分ける数> [名前,名前…]
#   まとめる：python anims.py pack   → hero/player.png・hero/meta.json（コマの並び方と、手や剣の位置の表）
# 時間はゲームに合わせてある（scripts/player/player.gd の ATTACKS。当たりの出る時間に剣がふりぬかれる）
import sys, math, os, json
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np, knight as K, moves
from moves import ual, warp, mixS, bend, arm, front, shield_front, style, ss, norm
V = K.V
OUT = os.environ.get('HERO_OUT', os.path.join(HERE, 'hero'))      # 写したコマと、まとめた絵の置き場
GRIP = int(os.environ.get('GRIP', '1'))          # 走り・立ちの剣の持ち方（1＝正面にかまえる、2＝立てる）
DASH = int(os.environ.get('DASH', '3'))          # ダッシュの持ち方（3＝突きのかまえ）
A = moves.MovePlan(2 + GRIP)                     # 走り：A 力強い走り
B = moves.MovePlan(5 if DASH == 3 else 2 + GRIP)  # ダッシュ：B 盾をかまえた突進
B.base = 2
M = np.diag([1, -1, 1.])
SIDE = os.environ.get('SIDE', 'R')               # R＝右向きの絵、L＝左向き用（体の左前から写して、左右をうら返す。ゲームが うら返して出すと、剣は右手のまま）
ADD = 180 - 2 * K.CAMYAW                         # 左向き用：カメラと光を 体のまわりに回す角度（右向きの絵と 鏡うつしの位置になる）


def mir(S):
    """左右を入れかえる（右手で投げる動きを、左手で投げる動きに）"""
    o = {}
    for k, (p, R) in S.items():
        k2 = k[:-1] + {'L': 'R', 'R': 'L'}[k[-1]] if k[-1] in 'LR' else k
        o[k2] = (M @ p, None if R is None else M @ R @ M)
    return o


def clip(name, keys, mirror=False, loop=False):
    def f(t):
        S, _ = ual(name, warp(keys, t) if keys else t, loop)
        return mir(S) if mirror else S
    return f


def _guard(S, sw=0.0):
    """盾を体の前に立てて、その後ろで剣を引いてかまえる（盾の面が見えるよう、少し手前へ向ける）"""
    R = S['ch'][1].T; d = lambda v: R @ norm(V(*v))
    S = arm(S, 'R', V(.04 + .01 * sw, -.29, -.03), .92, d((.42, .0, .91)), d((.75, .1, -.4)), V(-.5, -.8, -.3))
    return arm(S, 'L', V(.40 + .01 * sw, -.03, .25), .97, d((.05, .0, 1)), d((.35 if SIDE == 'L' else -.35, -.93, .0)), V(-.2, .9, -.6))      # 盾の面は カメラのほうへ少し向ける


def guard(t):
    S, _ = ual('Idle_Shield_Loop', t * 1.875, True)
    return _guard(style(S, 7, .05))


def guard_walk(t):
    T = 12 / 10.5; S, _ = ual('Walk_Loop', t / T * 1.3333, True); sw = math.sin(2 * math.pi * t / T)
    return _guard(style(S, 8, .04), sw)


def held(fn, kind=1, w=.8):
    """空中などでも、剣は順手で前にかまえたまま"""
    return lambda t: front(fn(t), 0, kind, w=w)


def get(t):
    """手に入れた物を、左手で高くかかげる"""
    S = A.still(0); u = ss(t / .28)
    S = arm(S, 'L', V(.12, .16, .90), .97 * u, V(.25, -.1, .96), V(.05, -.25, .96), V(-.2, .9, -.3))
    return bend(S, -5 * u)


def plunge(t):
    """落下こうげき：剣を下に向けて、両手でつき下ろす"""
    S, _ = ual('Jump_Loop', t, True); R = S['ch'][1].T
    S = arm(S, 'R', V(.24, -.10, .30), .95, R @ norm(V(.16, 0, -.99)), R @ norm(V(.2, .5, .85)), V(-.3, -.9, .2))
    return arm(S, 'L', V(.25, .0, .24), .9, V(.2, .2, 1), V(.4, -.9, .1), V(-.3, .9, .2))


def dash(t):
    """空中ダッシュ：体をたおして、まっすぐ つっこむ"""
    S = B.run(.18 + .04 * math.sin(2 * math.pi * t / .25))
    return S


CB, HC = 'Sword_Regular_Combo', 'Sword_Heavy_Combo'
# 名前, コマ数, 1秒のコマ数, くり返す, 姿(時刻), 走る速さ（マントの風）
ANIMS = [
    ('idle', 12, 4.8, 1, lambda t: A.still(t), 0),
    ('run', 16, 24, 1, lambda t: A.run(t / (16 / 24)), 1),
    ('sprint', 16, 16 / .6, 1, lambda t: B.run(t / .6), 1.25),
    ('dash', 2, 8, 1, dash, 1.6),
    ('jump', 8, 8 / .375, 0, held(clip('Jump_Start', [(0, .03), (.375, .50)])), 0),
    ('jump2', 8, 24, 0, held(clip('NinjaJump_Start', [(0, .08), (.333, .55)])), 0),
    ('fall', 5, 10, 0, held(clip('Jump_Loop', [(0, 0), (.5, .6)])), 0),
    ('land', 6, 6 / .29, 0, held(clip('Jump_Land', [(0, .05), (.29, .62)]), w=.7), 0),
    ('roll', 10, 10 / .44, 0, clip('Roll', [(0, .08), (.44, 1.05)]), .6),
    ('attack1', 10, 25, 0, clip(CB, [(0, 0), (.11, .14), (.24, .31), (.40, .43)]), 0),
    ('attack2', 10, 25, 0, clip(CB, [(0, .43), (.11, .60), (.24, .77), (.40, .96)]), 0),
    ('attack3', 12, 12 / .47, 0, clip(CB, [(0, 1.11), (.19, 1.52), (.32, 1.73), (.47, 2.01)]), 0),
    ('heavy', 16, 16 / .75, 0, clip('Sword_Attack', [(0, 0), (.33, .29), (.50, .50), (.75, 1.0)]), 0),
    ('attack1_g', 12, 30, 0, clip(HC, [(0, .12), (.11, .36), (.24, .55), (.40, .74)]), 0),
    ('attack2_g', 12, 30, 0, clip(HC, [(0, .74), (.11, .98), (.24, 1.28), (.40, 1.50)]), 0),
    ('attack3_g', 14, 14 / .47, 0, clip(HC, [(0, 1.50), (.19, 1.69), (.32, 1.93), (.47, 2.20)]), 0),
    ('heavy_g', 18, 24, 0, clip(HC, [(0, 2.15), (.33, 2.49), (.50, 2.66), (.75, 3.3)]), 0),
    ('guard', 4, 3, 1, guard, 0),
    ('guard_walk', 12, 10.5, 1, guard_walk, .25),
    ('hurt', 4, 20, 0, clip('Hit_Chest', [(0, .02), (.2, .27)]), 0),
    ('death', 14, 14, 0, clip('Death01', [(0, 0), (1.0, 1.45)]), 0),
    ('heal', 11, 12.5, 0, clip('Consume', [(0, .05), (.88, 1.30)]), 0),
    ('get', 6, 6 / .56, 0, get, 0),
    ('rest', 4, 1.5, 1, clip('Crouch_Idle_Loop', None, loop=True), 0),
    ('charge', 4, 4, 1, clip('Spell_Simple_Idle_Loop', None, loop=True), 0),
    ('aim', 2, 6, 1, clip('Spell_Simple_Shoot', [(0, .10), (.333, .30)]), 0),
    ('throw', 6, 18, 0, clip('OverhandThrow', [(0, .15), (.333, .38)], True), 0),
    ('plunge', 2, 8, 1, plunge, 0),
]
def recover(name, dur):
    """ふり終わりの姿から、立ち姿へ なめらかに戻る（攻撃のあとに出す）"""
    a = next(x for x in ANIMS if x[0] == name); end = a[4](a[1] / a[2]); rest = A.still(0)
    def f(t):
        u = min(1, max(0, t / dur)); e = ss(u) ** .85                 # ゆっくり動き出して、ゆっくり おさまる
        S = mixS(end, rest, e); k = math.sin(math.pi * u)
        return bend(S, 2.5 * k)
    return f


def turn(back=False, dur=6 / 30):
    """ふり向き：腰を少し落として、頭から先に回る。back＝左向きから右向きへ"""
    def f(t):
        u = min(1, max(0, t / dur)); e = ss(u); k = math.sin(math.pi * u); sg = 1 if back else -1
        S = mixS(A.still(0), A.run(.12), .22 * k); S = style(S, 5 * k, .035 * k)
        S = bend(S, 0, sg * 24 * k, 0, sg * 22 * k)
        return moves.turnS(S, (-ADD + ADD * e) if back else -ADD * e)      # 左向きの絵は、右のカメラで見ると 体を ADD 度 回した姿と同じ
    return f


RECOVER = 6          # 戻りのコマ数
for _n, _d in [('attack1', .30), ('attack2', .30), ('attack3', .32), ('heavy', .34), ('attack1_g', .32), ('attack2_g', .32), ('attack3_g', .34), ('heavy_g', .36)]:
    ANIMS.append((_n + '_r', RECOVER, RECOVER / _d, 0, recover(_n, _d), 0))
ANIMS.append(('turn', 5, 30, 0, turn(), 0))
EXTRA = [('turn_b', 5, 30, 0, turn(True), 0)]     # 右のカメラで写すだけの物（左向き → 右向き。表には「turn」として入る）
FR = OUT if SIDE == 'R' else OUT + '/L'           # 写したコマの置き場
COLS, W, H, PX, CZ = 16, 256, 192, 256 / 5.7, 1.80
LIGHT = .70          # ゲームの中では 主人公の明かりで約1.4倍に明るくなるので、そのぶん暗く作る
def SW(name, u=0.0):
    """剣の大きさ。大剣の動き（_g）は大きく。その戻り（_g_r）は、立ち姿の大きさへ もどす"""
    if name.endswith('_g'): return 1.45
    if name.endswith('_g_r'): return 1.45 + (1.12 - 1.45) * ss(min(1, u))
    return 1.12


def times(a, f):
    name, n, fps, loop, fn, v = a; T = n / fps
    t = (f + 1) / fps
    return t % T if loop else min(max(t, 0), T)


def scr(q, side='R'):
    """体のまわりの点 → コマの中の位置。side L は、うら返した後の絵での位置"""
    x, y = K.project(q) if side == 'R' else K.project(q, ADD)
    return np.array([128 + (x if side == 'R' else -x) * PX, 96 - (y - CZ) * PX])


def blade(a, t, side='R'):
    """（切っ先・刃の中ほど・手）の画面の位置と、切っ先の本当の位置"""
    S = a[4](t); J = moves.toJ(S, t); g = J['armR'][2] + norm(J['hfR']) * .06; L = .95 * SW(a[0], t * a[2] / a[1]) / 1.12; c = lambda q: scr(q, side)
    return c(g + J['sdir'] * L), c(g + J['sdir'] * .40), c(g), g + J['sdir'] * L, c(J['armL'][2])


def fin(path):
    """仕上げ：コントラストを少し上げ、色を20段にまとめ、まわりに1ドットの暗いふちをつける"""
    from PIL import Image
    a = np.asarray(Image.open(path).convert('RGBA')).astype(float) / 255; c, al = a[..., :3], a[..., 3]
    c = np.clip((c - .5) * 1.18 + .60, 0, 1); c = np.round(c * 20) / 20; hard = np.clip((al - .25) / .45, 0, 1); m = al > .35; o = np.zeros_like(m)
    o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]
    out = np.zeros((H, W, 4)); out[..., :3] = c * hard[..., None] + np.array([.05, .03, .05]) * (1 - hard[..., None]); out[..., 3] = np.maximum(hard, (o | m) * 1.0)
    return Image.fromarray((out * 255).astype('uint8'), 'RGBA')


def render(part, parts, only=None):
    import bpy
    K.reset(); K.mats(); P = K.build(); K.scene(W, H, 5.7, 52, cz=CZ, add=0 if SIDE == 'R' else ADD); r = bpy.context.scene.render; r.threads_mode = 'FIXED'; r.threads = 1 if parts > 2 else 2
    todo = sorted([a for a in ANIMS + EXTRA if (not only or a[0] in only) and (SIDE == 'R' or not a[0].startswith('turn'))], key=lambda a: -a[1]); load = [0] * parts; mine = []
    for a in todo:
        k = load.index(min(load)); load[k] += a[1] * (2 if a[3] else 1.3)
        if k == part: mine.append(a)
    for a in mine:
        name, n, fps, loop, fn, v = a; T = n / fps; sub = max(1, round(120 / fps)); sim = K.Sim(); lag = V(0, 0, 0); os.makedirs(f'{FR}/{name}', exist_ok=True)
        for f in list(range(-n if loop else -max(2, int(.4 * fps)), n)):
            for k in range(sub):
                t = (f + (k + 1) / sub) / fps; t = t % T if loop else min(max(t, 0), T)
                J = moves.toJ(fn(t), t); w = V(-4.2 * 2.3 * v - .3, 0, .8 * abs(v)); cape = sim.step(J, w, 1 / (fps * sub), 1); lag += (w * .11 - lag) * .12
            J['lag'] = lag
            if f >= 0:
                P['sword'].k = SW(name, (f + 1) / n)
                K.place(P, J, cape); r.filepath = f'{FR}/{name}/{f:02d}.png'; bpy.ops.render.render(write_still=True)
        print('done', name, n, flush=True)


def pack():
    from PIL import Image, ImageDraw

    def trail(im, a, f, side='R'):
        t = times(a, f); dt = .0045; q = [blade(a, max(0, t - k * dt), side) for k in range(15)]; S = 4; o = Image.new('L', (W * S, H * S)); d = ImageDraw.Draw(o); hit = False
        for k in range(13, -1, -1):
            x, y = q[k], q[k + 1]; sp = np.linalg.norm(x[3] - y[3]) / dt
            if sp < 11: continue
            hit = True; z = min(1, (sp - 11) / 6); al = int(235 * (1 - k / 14) ** 1.1 * z); w = min(1, .3 + .7 * (1 - k / 14)); ib = lambda p, u: tuple((p[0] * (1 - u) + p[1] * u) * S); d.polygon([ib(x, 0), ib(y, 0), ib(y, w), ib(x, w)], fill=al)
        if not hit: return im
        g = np.asarray(o.resize((W, H), Image.LANCZOS)).astype(float) / 255; g = np.round(g * 7) / 7; c = np.zeros((H, W, 4)); c[..., 0] = .86 + .14 * g; c[..., 1] = .90 + .10 * g; c[..., 2] = 1; c[..., 3] = g * .92
        im = im.copy(); im.alpha_composite(Image.fromarray((c * 255).astype('uint8'), 'RGBA')); return im
    total = sum(a[1] for a in ANIMS); meta = {'w': 128, 'h': 96, 'cols': COLS, 'anims': {}}; pts = {'R': {}, 'L': {}}
    for side in 'RL':
        sheet = Image.new('RGBA', (W * COLS, H * -(-total // COLS))); i = 0; box = [W, H, 0, 0]
        for a in ANIMS:
            name, n, fps, loop, fn, v = a
            pts[side][name] = []
            if side == 'R': meta['anims'][name] = {'start': i, 'n': n, 'fps': round(fps, 3), 'loop': loop}
            for f in range(n):
                # ふり向き（turn）は右のカメラで写した本当の回る姿。右の絵には「左 → 右」、左の絵には「右 → 左」を うら返して入れる（ゲームは左向きの絵を うら返して出す）
                if name == 'turn': im = fin(f'{OUT}/turn_b/{f:02d}.png') if side == 'R' else fin(f'{OUT}/turn/{f:02d}.png').transpose(Image.FLIP_LEFT_RIGHT)
                elif side == 'R': im = fin(f'{OUT}/{name}/{f:02d}.png')
                else: im = fin(f'{OUT}/L/{name}/{f:02d}.png').transpose(Image.FLIP_LEFT_RIGHT)
                if (name.startswith('attack') or name.startswith('heavy')) and not name.endswith('_r'): im = trail(im, a, f, side)
                im = im.crop((0, 4, W, H + 4))                # 足もとを y=176 に（ゲームの 88×2）
                px = np.asarray(im).astype(float) / 255; px[..., :3] = np.sqrt(px[..., :3] * LIGHT); im = Image.fromarray((px * 255 + .5).astype('uint8'), 'RGBA')   # ゲームの player_look.gdshader は「色×色」で暗く出すので、先に平方根で明るくしておく。主人公の明かり（PointLight2D）で白くとぶぶんは LIGHT で先に引く
                bb = im.getbbox(); box = [min(box[0], bb[0]), min(box[1], bb[1]), max(box[2], bb[2]), max(box[3], bb[3])]
                sheet.paste(im, ((i % COLS) * W, (i // COLS) * H)); i += 1
                tip, mid, hand, _, lh = blade(a, times(a, f), side); ang = math.degrees(math.atan2(tip[1] - hand[1], tip[0] - hand[0]))
                g = lambda p: [round((p[0] - 128) / 2, 1), round((p[1] - 180) / 2, 1)]      # ゲームの大きさで、足もとを 0 に
                pts[side][name].append({'hand': g(hand), 'left': g(lh), 'angle': round(ang)})
        sheet.save(f"{OUT}/{'player' if side == 'R' else 'player_l'}.png"); print(side, 'frames', total, 'sheet', sheet.size, 'bbox in cell', box)
    json.dump({'meta': meta, 'points': pts['R'], 'points_l': pts['L']}, open(f'{OUT}/meta.json', 'w'), ensure_ascii=False)      # points_l＝左向き用の絵での位置（ゲームが うら返す前。右向きと同じ向きの数字）


def sheet_preview(names, out):
    """確かめ用：動きごとに1行、コマを横にならべる"""
    from PIL import Image, ImageDraw
    rows = [a for a in ANIMS if a[0] in names]; cw = 150; im = Image.new('RGBA', (cw * 12, 150 * len(rows)), (150, 110, 110, 255)); d = ImageDraw.Draw(im)
    for r, a in enumerate(rows):
        ids = list(range(a[1])) if a[1] <= 12 else [round(k * (a[1] - 1) / 11) for k in range(12)]
        for c, f in enumerate(ids):
            im.alpha_composite((fin(f'{FR}/{a[0]}/{f:02d}.png').transpose(Image.FLIP_LEFT_RIGHT) if SIDE == 'L' else fin(f'{FR}/{a[0]}/{f:02d}.png')).crop((53, 42, 203, 192)), (c * cw, r * 150))
        d.text((3, r * 150 + 2), a[0], fill=(255, 255, 160))
    im.convert('RGB').save(out)


if __name__ == '__main__':
    c = sys.argv[1]
    if c == 'render': render(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split(',') if len(sys.argv) > 4 else None)
    elif c == 'pack': pack()
    elif c == 'view': sheet_preview(sys.argv[3].split(','), sys.argv[2])
