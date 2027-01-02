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


RECOVER = 5          # 戻りのコマ数（6こまの さいごは 立ち姿と同じなので 入れない）
for _n, _d in [('attack1', .30), ('attack2', .30), ('attack3', .32), ('heavy', .34), ('attack1_g', .32), ('attack2_g', .32), ('attack3_g', .34), ('heavy_g', .36)]:
    ANIMS.append((_n + '_r', RECOVER, 6 / _d, 0, recover(_n, _d), 0))
ANIMS.append(('turn', 5, 30, 0, turn(), 0))
# ---------- 弓：矢づつから矢を抜いてつがえ、ほおまで引いて放し、ゆっくり下ろす
BOW_T, BOW_SHOT = .66, .40         # 全部の長さ、放す時刻（scripts/player/subs.gd の BOW_TIME・BOW_SHOT と同じ）


def key(ks, t):
    """(時刻, 位置) の表を、なめらかにつなぐ"""
    for (a, x), (b, y) in zip(ks, ks[1:]):
        if t <= b: u = ss((t - a) / (b - a)); return np.asarray(x, float) * (1 - u) + np.asarray(y, float) * u
    return np.asarray(ks[-1][1], float)


def reach(S, s, p, w, f, pole):
    """手を世界の位置 p へ（体の向きが変わっても ずれない）。w＝親指の側、f＝指の向き、pole＝ひじの向き"""
    o = dict(S); sh = S['sh' + s][0]; e, h = K.ik(sh, p, .28, .27, pole); o['el' + s] = (e, S['el' + s][1]); o['ha' + s] = (h, S['ha' + s][1]); o['w' + s] = (norm(w), None); o['f' + s] = (norm(f), None); return o


def bow(t):
    S0 = A.still(0); k = float(key([(0, 0), (.14, .85), (.34, 1), (.46, 1), (BOW_T, .15)], t)); kick = math.exp(-max(0, t - BOW_SHOT) * 16) if t > BOW_SHOT else 0
    S = style(S0, -2 * k - 2 * kick, .035 * k, 1 + .22 * k); S = turnS2(S, -20 * k); S = bend(S, 0, -46 * k, 0, 62 * k)      # 左肩を前へ出して、顔は まとへ
    c = S['ch'][0]; sl, sr = S['shL'][0], S['shR'][0]; hd = S['hd'][0]
    aim = np.array([sl[0] + .525, sl[1] * .55 + .02, sl[2] + .035])                                                             # ねらう時の 弓の手
    low = np.array([c[0] + .36, .16, c[2] - .30]); gp = key([(0, low), (.17, aim - V(.05, 0, .02)), (.36, aim), (.47, aim + V(.01, 0, -.01)), (BOW_T, low)], t) + V(.018, 0, -.01) * kick
    fw = norm(key([(0, (.75, .05, -.62)), (.17, (1, 0, .0)), (.47, (1, 0, 0)), (BOW_T, (.78, .05, -.60))], t)); up = norm(V(.0, -.16, 1) - fw * (V(.0, -.16, 1) @ fw))
    cheek = np.array([hd[0] + .055, hd[1] - .115, gp[2] + .012]); rest = gp - fw * .17; quiv = S['pel'][0] + V(-.02, -.24, .20)
    hand = key([(0, quiv), (.13, rest), (.17, rest), (.34, cheek), (BOW_SHOT, cheek - V(.012, 0, 0)), (.45, cheek + V(-.13, -.05, .0)), (BOW_T, S['pel'][0] + V(.16, -.28, .10))], t)
    on = .12 <= t <= BOW_SHOT
    S = reach(S, 'L', gp - fw * .055, up, fw, V(-.1, .6, -.8)); S = reach(S, 'R', hand - fw * .05 if on else hand, V(0, .25, 1) if t < .47 else V(.3, 0, .9), fw if t > .08 else V(.1, 0, -1), V(-.55, -.55, .30))

    def things(J):
        gl = J['armL'][2] + norm(J['hfL']) * .055; hr = J['armR'][2] + norm(J['hfR']) * .055
        q = J['pel'] + J['Rp'] @ V(-.03, -.215, .02); Q = J['Rp'] @ K.Ry(-24) @ K.Rx(10)
        ar = (hr, norm(gl + V(0, -.02, .03) - hr)) if on else ((hr + V(0, 0, -.02), V(.15, 0, -1) * (1 - ss(t / .11)) + fw * ss(t / .11)) if .03 < t < .12 else None)
        sg = J['pel'] + J['Rp'] @ V(.10, .205, .06); sh = J['C'] + J['Rc'] @ V(-.255, .0, .20)
        return dict(bow=dict(grip=gl, fw=fw, up=up, nock=hr if on else None, shake=math.sin((t - BOW_SHOT) * 110) * kick, arrow=ar, quiver=(q, Q)),
                    sword_at=(sg, K.frame(J['Rp'] @ V(-.80, .10, -.60), J['Rp'] @ V(0, 1, 0))), shield_at=(sh, K.frame(J['Rc'] @ V(.05, 0, 1), J['Rc'] @ V(-1, 0, .05))))
    S['_bow'] = things; return S


def turnS2(S, a):
    """腰から下も少し横を向く（足の場所は そのまま）"""
    o = dict(S); R = K.Rz(a); c = S['pel'][0]
    for k, (p, Q) in S.items():
        if k[:2] in ('an', 'ba'): continue
        o[k] = (R @ (p - c) + c, R @ Q) if Q is not None else (R @ p, None)
    for s in 'LR':
        h, kn, a2 = o['th' + s][0], S['kn' + s][0], S['an' + s][0]; l1, l2 = np.linalg.norm(kn - S['th' + s][0]), np.linalg.norm(a2 - kn); k2, a3 = K.ik(h, a2, l1, l2, R @ norm(kn - (S['th' + s][0] + a2) / 2 + S['pel'][1] @ V(.25, 0, 0))); o['kn' + s] = (k2, S['kn' + s][1])
    return o


ANIMS.append(('bow', 11, 11 / BOW_T, 0, bow, 0))


# ---------- 崖の端につかまる（hang）→ よじ登る（climb）
#   場所は「崖の角」から見た足もとの位置（m）。同じ表が scripts/player/ledge.gd の PATH にある（ゲームは この道にそって主人公を動かす）
CLIMB_T = .66
PATH = [(0, (-.32, -1.74)), (.10, (-.32, -1.66)), (.28, (-.24, -.98)), (.42, (-.02, -.50)), (.56, (.26, -.10)), (CLIMB_T, (.36, 0))]


def climb_root(t): p = key(PATH, t); return V(p[0], 0, p[1])


def leg(S, s, p, pitch=0, pole=(1, 0, .1)):
    """足首を p（足もとから見た場所）へ。pitch＝つま先の上げ下げ（度）"""
    o = dict(S); h, k, a = S['th' + s][0], S['kn' + s][0], S['an' + s][0]; l1, l2 = np.linalg.norm(k - h), np.linalg.norm(a - k); k2, a2 = K.ik(h, np.asarray(p, float), l1, l2, V(*pole))
    up = norm(h - k2); x = norm(V(1, 0, 0) - up * up[0]); T = np.stack([x, np.cross(up, x), up], 1); up2 = norm(k2 - a2); x2 = norm(V(1, 0, .02) - up2 * (V(1, 0, .02) @ up2)); T2 = np.stack([x2, np.cross(up2, x2), up2], 1); F = K.Ry(pitch)
    o['th' + s] = (h, T); o['kn' + s] = (k2, T2); o['an' + s] = (a2, F); o['ba' + s] = (a2 + F @ V(.14, 0, -.075), F); return o


def climb(t, sway=0.0):
    r = climb_root(t); S = A.still(0)
    lean = float(key([(0, -4), (.12, 2), (.28, 20), (.42, 44), (.56, 30), (CLIMB_T, 4)], t)); drop = float(key([(0, 0), (.28, .04), (.42, .34), (.56, .22), (CLIMB_T, .0)], t))
    o = dict(S); pel = S['pel'][0] * V(1, 1, 1) + V(.0, 0, -drop); dd = pel - S['pel'][0]
    for k_, (p, Q) in S.items():
        if k_[:2] not in ('an', 'ba', 'kn') and Q is not None: o[k_] = (p + dd, Q)
    o['pel'] = (pel, K.Ry(lean * .45) @ np.eye(3)); R = o['pel'][1]; o = bend(o, lean * .75, sway * 2, 0, 0)
    hd = o['hd']; o['hd'] = (hd[0], K.Ry(-min(32, 14 + lean * .5) if t < .45 else 0) @ hd[1])
    for s, sg in (('L', 1), ('R', -1)):
        o['th' + s] = (pel + R @ V(0, sg * .095, -.03), o['th' + s][1])
    top = lambda x, y: V(x, y, .10) - r                                         # 崖の上に置いた足
    fL = key([(0, (-.10 + .03 * sway, .10, .08)), (.12, (-.16, .10, .16)), (.28, (.10, .12, .36)), (.38, top(.24, .13)), (CLIMB_T, top(.50, .12))], t) if t < .38 else key([(.38, top(.24, .13)), (.50, top(.36, .13)), (CLIMB_T, S['anL'][0])], t)
    fR = key([(0, (-.02 - .03 * sway, -.10, .05)), (.12, (.06, -.10, .14)), (.28, (-.16, -.10, .10)), (.42, (-.34, -.10, .12)), (.54, (-.20, -.11, .22)), (CLIMB_T, S['anR'][0])], t)
    o = leg(o, 'L', fL, float(key([(0, 42), (.28, 20), (.38, 0), (CLIMB_T, 0)], t))); o = leg(o, 'R', fR, float(key([(0, 48), (.28, 50), (.46, 62), (CLIMB_T, 0)], t)))
    for s, sg in (('L', 1), ('R', -1)):
        g = V(.07, sg * .21, -.03) - r; u = ss((t - .44) / .18); rest = S['ha' + s][0]; p = g * (1 - u) + rest * u
        o = reach(o, s, p, V(.15, -sg * .95, .1) * (1 - u) + S['w' + s][0] * u, V(.8, 0, .35 - .6 * ss(t / .3)) * (1 - u) + S['f' + s][0] * u, norm(V(-.25, sg * .55, -.9) if t < .3 else V(-.6, sg * .7, .1)))

    def things(J):
        sg = J['pel'] + J['Rp'] @ V(.10, .205, .06); sh = J['C'] + J['Rc'] @ V(-.255, .0, .20)
        return dict(sword_at=(sg, K.frame(J['Rp'] @ V(-.62, .10, -.78), J['Rp'] @ V(0, 1, 0))), shield_at=(sh, K.frame(J['Rc'] @ V(.05, 0, 1), J['Rc'] @ V(-1, 0, .05))))
    o['_bow'] = things; return o


ANIMS.append(('hang', 2, 2.2, 1, lambda t: climb(0, math.sin(2 * math.pi * t / (2 / 2.2))), 0))
ANIMS.append(('climb', 12, 12 / CLIMB_T, 0, climb, 0))
# ---------- しのび足（かがんで そっと歩く）。止まっている時は 0コマめで止める（player.gd の State.CROUCH）
SNEAK_T = .84


def sneak(t):
    u = t / SNEAK_T; S, _ = ual('Crouch_Fwd_Loop', u * moves.G1.clip('Crouch_Fwd_Loop')[1], True); sw = math.sin(2 * math.pi * u)
    S = front(S, .25 * sw, 3, w=.80)
    return arm(S, 'L', V(.30 + .02 * sw, .12, .06), .9, V(.15, -.1, 1), V(.55, -.8, .1), V(-.5, .9, -.5))


ANIMS.append(('sneak', 10, 10 / SNEAK_T, 1, sneak, .15))
# ---------- 松明をふる：左手で、ななめ上から横へ ふりぬく（1回だけ）。剣は右手で低く引いておく
TORCH_T = .44         # 全部の長さ（player.gd の ATTACKS の "torch" と同じ）


def torch_swing(t):
    S0 = A.still(0); w = float(key([(0, 0), (.13, 1), (.17, 1), (.27, 0), (TORCH_T, 0)], t)); h = float(key([(0, 0), (.15, 0), (.28, 1), (TORCH_T, 1)], t)); k = max(w, h)
    S = style(S0, -7 * w + 15 * h, .03 * w + .085 * h, 1 + .2 * k); S = turnS2(S, 10 * w - 18 * h); S = bend(S, -4 * w + 7 * h, 30 * w - 40 * h, 0, -24 * w + 36 * h)
    fL, fR = S0['anL'][0], S0['anR'][0]; S = leg(S, 'L', fL + V(.17, 0, 0) * h + V(0, 0, .06) * math.sin(math.pi * min(1, max(0, (t - .13) / .13))), 0); S = leg(S, 'R', fR - V(.07, 0, 0) * h, 0)
    sh = S['shL'][0]; rest = S0['haL'][0] - S0['shL'][0]
    hand = sh + key([(0, rest), (.13, (-.16, .22, .36)), (.17, (-.10, .22, .42)), (.215, (.34, .16, .30)), (.26, (.50, .0, -.06)), (.32, (.34, -.16, -.34)), (TORCH_T, (.26, -.20, -.36))], t)
    d = norm(key([(0, (.62, .1, .78)), (.13, (-.72, .25, .55)), (.17, (-.60, .25, .75)), (.215, (.50, .20, .84)), (.26, (.98, .05, -.10)), (.32, (.66, -.25, -.70)), (TORCH_T, (.55, -.30, -.78))], t))
    f = norm(np.cross(d, V(0, 1, 0)) * -1); S = front(S, 0, 1, w=.9); S = reach(S, 'L', hand, d, f, V(-.3, .8, -.5))
    S['_bow'] = lambda J: dict(torch_at=(J['armL'][2] + norm(J['hfL']) * .06, d)); return S


def torch_back(J):
    """両手を使う動きの間、松明は背中に"""
    return dict(torch_at=(J['C'] + J['Rc'] @ V(-.17, .10, .10), norm(J['Rc'] @ V(-.15, .25, 1))))


TORCH_BACK = ('heal', 'get', 'rest', 'plunge', 'hang', 'climb', 'throw', 'bow')
TORCH_SKIP = ('guard', 'guard_walk', 'bow', 'throw')          # 松明を灯している間は 出ない動き


def torch_recover(t):
    u = min(1, t / .26); S = mixS({k: v for k, v in torch_swing(TORCH_T).items() if k != '_bow'}, A.still(0), ss(u) ** .85); k = math.sin(math.pi * u); d0 = norm(V(.55, -.30, -.78))

    def things(J):
        g, d = K.torch_at(J); a = ss(u); m = norm(V(.95, .0, -.1)); q = norm(d0 * (1 - a) ** 2 + m * 2 * a * (1 - a) + d * a * a); return dict(torch_at=(g, q))
    S = bend(S, 2 * k); S['_bow'] = things; return S


TORCH = [('torch', 12, 12 / TORCH_T, 0, torch_swing, 0), ('torch_r', 4, 5 / .26, 0, torch_recover, 0)]          # 灯している間だけ使う動き。絵は 防御（guard・guard_walk）のコマの場所に入れる（松明を持つ間は 防御できないので）
if os.environ.get('TRY'): ANIMS += TORCH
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


def blade(a, t, side='R', ln=1.0):
    """（切っ先・刃の中ほど・手）の画面の位置と、切っ先の本当の位置"""
    S = a[4](t); J = moves.toJ(S, t); g = J['armR'][2] + norm(J['hfR']) * .06; L = .95 * SW(a[0], t * a[2] / a[1]) / 1.12 * ln; c = lambda q: scr(q, side)
    return c(g + J['sdir'] * L), c(g + J['sdir'] * .40), c(g), g + J['sdir'] * L, c(J['armL'][2])


def fin(path):
    """仕上げ：コントラストを少し上げ、色を20段にまとめ、まわりに1ドットの暗いふちをつける"""
    from PIL import Image
    return Image.fromarray((fin_a(np.asarray(Image.open(path).convert('RGBA')).astype(float) / 255)[0] * 255).astype('uint8'), 'RGBA')


def grow(m):
    """白い所を、上下左右に1ドット広げる"""
    o = m.copy(); o[1:] |= m[:-1]; o[:-1] |= m[1:]; o[:, 1:] |= m[:, :-1]; o[:, :-1] |= m[:, 1:]; return o


def fin_a(a):
    """仕上げ（数字のまま）。返す物：（絵, 中身の所＝ふちでない所）"""
    c, al = a[..., :3], a[..., 3]
    c = np.clip((c - .5) * 1.18 + .60, 0, 1); c = np.round(c * 20) / 20; hard = np.clip((al - .25) / .45, 0, 1); m = al > .35; o = grow(m)
    out = np.zeros((H, W, 4)); out[..., :3] = c * hard[..., None] + np.array([.05, .03, .05]) * (1 - hard[..., None]); out[..., 3] = np.maximum(hard, o * 1.0)
    return out, m


def render(part, parts, only=None):
    import bpy
    K.reset(); K.mats(); K.wear(*os.environ.get('WEAR', '').split(',')); P = K.build(); K.scene(W, H, 5.7, 52, cz=CZ, add=0 if SIDE == 'R' else ADD); r = bpy.context.scene.render; r.threads_mode = 'FIXED'; r.threads = 1 if parts > 2 else 2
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


BODY, WRAP = ('armor', 'shoes', 'helmet', 'cape', 'tool'), ('weapon', 'shield')      # 体の部品／体をはさんで重ねる物（剣・盾）
GREAT = ('knight_sword', 'ember_sword', 'dragon_sword', 'anchor_blade', 'heartwood_sword', 'beetle_greatsword')     # 大剣の形


def layer_anims(form):
    """その形で写す動き。ふつうの剣は大剣の動き（_g）が要らず、大剣は ふつうの攻撃が要らない。何も持たない時の剣（def_weapon）は全部"""
    sl = K.FORMS.get(form, {}).get('slot', form[4:] if form.startswith('def_') else '')
    if form == 'hand_torch': return [a for a in ANIMS if a[0] not in TORCH_SKIP] + TORCH
    if sl != 'shield': return layer_anims0(form, sl) + TORCH
    return layer_anims0(form, sl)


def layer_anims0(form, sl):
    if sl != 'weapon' or form == 'def_weapon': return list(ANIMS)
    g = form in GREAT; att = lambda n: n.startswith('attack') or n.startswith('heavy')
    return [a for a in ANIMS if not att(a[0]) or (('_g' in a[0]) == g)]


def render_layer(part, parts, form, only=None):
    """装備の重ね絵のもとを写す。form＝base（体だけ）／def_weapon・def_shield（何も持たない時の剣・盾）／FORMS の名前
    体の部品（よろい・くつ・かぶと）：体だけを写す（NN.png）＋どの装備の部品が見えているかの色分け（NNm.png）
    剣・盾：それだけを写す（NN.png）＋体に かくれない所（NNm.png の すきとおっていない所）"""
    import bpy
    spec = K.FORMS.get(form, {}); slot = spec.get('slot', form[4:] if form.startswith('def_') else 'base'); wrap = slot in WRAP
    K.reset(); K.mats(); K.wear(form); P = K.build(); K.scene(W, H, 5.7, 52, cz=CZ, add=0 if SIDE == 'R' else ADD); sc = bpy.context.scene; r = sc.render; r.threads_mode = 'FIXED'; r.threads = 1 if parts > 2 else 2
    todo = sorted([a for a in layer_anims(form) if (not only or a[0] in only) and a[0] != 'turn'] + ([a for a in EXTRA + [x for x in ANIMS if x[0] == 'turn'] if not only or a[0] in only] if SIDE == 'R' else []), key=lambda a: -a[1]); load = [0] * parts; mine = []
    for a in todo:
        k = load.index(min(load)); load[k] += a[1] * (2 if a[3] else 1.3)
        if k == part: mine.append(a)
    meshes = lambda: [o for o in bpy.data.objects if o.type == 'MESH']

    def show(slots, hold=()):
        for o in meshes(): o.hide_render = o['slot'] not in slots and o['slot'] not in hold; o.is_holdout = o['slot'] in hold
    for a in mine:
        name, n, fps, loop, fn, v = a; T = n / fps; sub = max(1, round(120 / fps)); sim = K.Sim(); lag = V(0, 0, 0); d = f'{FR}/_{form}/{name}'; os.makedirs(d, exist_ok=True)
        for f in list(range(-n if loop else -max(2, int(.4 * fps)), n)):
            for k in range(sub):
                t = (f + (k + 1) / sub) / fps; t = t % T if loop else min(max(t, 0), T)
                J = moves.toJ(fn(t), t); w = V(-4.2 * 2.3 * v - .3, 0, .8 * abs(v)); cape = sim.step(J, w, 1 / (fps * sub), 1); lag += (w * .11 - lag) * .12
            J['lag'] = lag
            if f < 0: continue
            P['sword'].k = 1.45 if form in GREAT else SW(name, (f + 1) / n)
            if form == 'hand_torch' and name in TORCH_BACK: J.update(torch_back(J))
            K.place(P, J, cape)
            show((slot,) if wrap else BODY); sc.cycles.samples = 52; r.filepath = f'{d}/{f:02d}.png'; bpy.ops.render.render(write_still=True)
            if wrap: show((slot,), BODY); sc.cycles.samples = 6
            else:
                keep = {o.name: o.data.materials[0] for o in meshes()}; sc.cycles.samples = 4
                for o in meshes(): o.data.materials[0] = K.MAT['id_' + o['slot']]
            r.filepath = f'{d}/{f:02d}m.png'; bpy.ops.render.render(write_still=True)
            if not wrap:
                for o in meshes(): o.data.materials[0] = keep[o.name]
        print('done', form, name, n, flush=True)


CAPES = {'ash_cape': (.21, .21, .24), 'silk_cape': (.74, .74, .80), 'petal_cape': (.78, .27, .42)}      # マントは色だけ変える（写し直さない）


def pack_layers(sides='RL'):
    """装備の重ね絵をまとめる → hero/lay/r・l/（body.hpng＝体だけ、<形>.hpng＝前に重ねる絵、<形>_b.hpng＝体の後ろに置く絵）と layers.json（コマごとの [置く x, y, はば, 高さ, 絵の中の x, y]）
    ゲームの重ね方（scripts/core/game.gd の hero_texture）：盾と剣の「後ろ」→ 体（よろい・くつ・かぶと・マントの差分をはった物）→ 盾と剣の「前」"""
    from PIL import Image, ImageDraw
    ids = {k: np.array(c, float) for k, c in K.IDCOL.items()}; names = list(ids); cells = [(a, f) for a in ANIMS for f in range(a[1])]; rows = -(-len(cells) // COLS); cells = list(enumerate(cells)) + [(rows * COLS + i, c) for i, c in enumerate((a, f) for a in TORCH for f in range(a[1]))]      # 松明をふる動きは 絵のいちばん下の次の行に（ゲームが guard の場所へ うつす）
    forms = [f for f in K.FORMS if K.FORMS[f]['slot'] != 'cape' and os.path.isdir(f'{OUT}/_{f}')]; info = {}

    def raw(side, form, a, f, m=''):
        name = a[0]; d, flip = (OUT, False) if side == 'R' else (OUT + '/L', True)
        if name == 'turn': d, name, flip = OUT, ('turn_b' if side == 'R' else 'turn'), side == 'L'
        p = f'{d}/_{form}/{name}/{f:02d}{m}.png'
        if not os.path.exists(p): return None
        x = np.asarray(Image.open(p).convert('RGBA')).astype(float) / 255
        return x[:, ::-1] if flip else x

    def done(x):
        """コマの仕上げ：足もとを y=176 に・ゲームの明るさに合わせる → 0〜255 の数字"""
        o = np.zeros((H, W, 4)); o[:H - 4] = x[4:]; o[..., :3] = np.sqrt(np.clip(o[..., :3], 0, 1) * LIGHT); return (o * 255 + .5).astype('uint8')

    def slots(x):
        """色分けの絵 → 装備ごとの「見えている所」"""
        if x is None: return {k: np.zeros((H, W), bool) for k in names}
        d = np.stack([np.abs(x[..., :3] - ids[k]).sum(2) for k in names], 0); w = d.argmin(0); v = x[..., 3] > .35
        return {k: v & (w == i) for i, k in enumerate(names)}

    def trail(a, f, side, ln):
        t = times(a, f); dt = .0045; q = [blade(a, max(0, t - k * dt), side, ln) for k in range(15)]; S = 4; o = Image.new('L', (W * S, H * S)); d = ImageDraw.Draw(o); hit = False
        for k in range(13, -1, -1):
            x, y = q[k], q[k + 1]; sp = np.linalg.norm(x[3] - y[3]) / dt
            if sp < 11: continue
            hit = True; z = min(1, (sp - 11) / 6); al = int(235 * (1 - k / 14) ** 1.1 * z); w = min(1, .3 + .7 * (1 - k / 14)); ib = lambda p, u: tuple((p[0] * (1 - u) + p[1] * u) * S); d.polygon([ib(x, 0), ib(y, 0), ib(y, w), ib(x, w)], fill=al)
        if not hit: return None
        g = np.asarray(o.resize((W, H), Image.LANCZOS)).astype(float) / 255; g = np.round(g * 7) / 7; c = np.zeros((H, W, 4)); c[..., 0] = .86 + .14 * g; c[..., 1] = .90 + .10 * g; c[..., 2] = 1; c[..., 3] = g * .92
        return c

    def over(dst, src):
        """src を dst の上に重ねる（すきとおり方も見る）"""
        a = src[..., 3:4]; da = dst[..., 3:4] * (1 - a); oa = a + da; o = np.zeros_like(dst); o[..., :3] = (src[..., :3] * a + dst[..., :3] * da) / np.maximum(oa, 1e-6); o[..., 3:4] = oa; return o
    lin = lambda c: np.clip(c, 0, 1) ** 2.2
    for side in sides:
        sd = side.lower(); od = f'{OUT}/lay/{sd}'; os.makedirs(od, exist_ok=True); sheets = {}; rects = {}

        def put(name, i, px):
            """px（0〜255）を、絵 name のコマ i に置く。空でなければ四角をおぼえる"""
            if not px[..., 3].any(): return
            if name not in sheets: sheets[name] = Image.new('RGBA', (W * COLS, H * (rows + 1))); rects[name] = []
            x0, y0 = (i % COLS) * W, (i // COLS) * H; sheets[name].paste(Image.fromarray(px, 'RGBA'), (x0, y0)); ys, xs = np.nonzero(px[..., 3]); rects[name].append([int(x0 + xs.min()), int(y0 + ys.min()), int(xs.max() - xs.min() + 1), int(ys.max() - ys.min() + 1)])
        for i, (a, f) in cells:
            b = raw(side, 'base', a, f)
            if b is None: raise SystemExit(f'体の絵が無い：{side} {a[0]} {f}')
            bf, bm = fin_a(b); bd = done(bf); bs = slots(raw(side, 'base', a, f, 'm')); put('body', i, bd); flat_back = np.zeros((H, W, 4)); flat_front = []
            others = lambda sl, ms: np.any([ms[k] for k in names if k != sl], 0)
            for form in forms + list(CAPES) + ['def_shield', 'def_weapon']:
                spec = K.FORMS.get(form, {}); sl = spec.get('slot', form[4:])
                if sl in WRAP:
                    p = raw(side, form, a, f)
                    if p is None: continue
                    pf, pm = fin_a(p); vis = raw(side, form, a, f, 'm')[..., 3] > .5; fa = pf[..., 3] > 0
                    fi = pm & vis; front = fi | (fa & ~pm & grow(fi)); back = fa & ~front
                    fr = pf * front[..., None]; bk = pf * back[..., None]
                    if sl == 'weapon' and (a[0].startswith('attack') or a[0].startswith('heavy')) and not a[0].endswith('_r'):
                        tr = trail(a, f, side, (1.45 / 1.12 if form in GREAT else 1) * spec.get('L', .86) / .86)
                        if tr is not None: fr = over(fr, tr)
                    put(form, i, done(fr)); put(form + '_b', i, done(bk))
                    if form.startswith('def_'): flat_back = over(flat_back, bk); flat_front.append(fr)
                    continue
                if form in CAPES:      # マント：体の絵のマントの所だけ、色を入れかえる
                    own = bs['cape'] | (grow(bs['cape']) & ~others('cape', bs)); v = b.copy(); shade = lin(b[..., 0]) / .42
                    v[..., :3] = np.where(own[..., None], np.clip(shade[..., None] * np.array(CAPES[form]), 0, 1) ** (1 / 2.2), b[..., :3]); vm = bm
                else:
                    v = raw(side, form, a, f)
                    if v is None: continue
                    vs = slots(raw(side, form, a, f, 'm')); own = bs[sl] | vs[sl]; vm = fin_a(v)[1]
                vd = done(fin_a(v)[0]); reg = own | (grow(grow(own)) & ~(bm & vm)); reg2 = np.zeros((H, W), bool); reg2[:H - 4] = reg[4:]
                ch = reg2 & (vd != bd).any(2); px = np.zeros((H, W, 4), 'uint8'); px[ch] = vd[ch]; px[ch & (vd[..., 3] == 0)] = (0, 0, 0, 1)      # 消すだけの所は「ほぼ透明な黒」
                put(form, i, px)
            # 何も装備していない時の1枚（player.png）も、同じ重ね方で作っておく
            fl = over(flat_back, bf)
            for fr in flat_front: fl = over(fl, fr)
            put('flat', i, done(fl))
            if i % 64 == 0: print(side, i, '/', len(cells), flush=True)
        info[sd] = {}
        for n, im in sheets.items():
            if n == 'flat': im.crop((0, 0, W * COLS, H * rows)).save(f"{OUT}/{'player' if side == 'R' else 'player_l'}.png"); continue
            # コマごとの四角だけを つめた小さな絵（.hpng＝中身は PNG。Godot に取りこませず、ゲームが じかに読む）と、[置く x, y, はば, 高さ, 絵の中の x, y] の表
            AW = 2048; x = y = rh = 0; place = []
            for r in rects[n]:
                if x + r[2] > AW: x = 0; y += rh; rh = 0
                place.append((x, y)); x += r[2]; rh = max(rh, r[3])
            at = Image.new('RGBA', (AW, max(1, y + rh))); info[sd][n] = []
            for r, (px, py) in zip(rects[n], place):
                at.paste(im.crop((r[0], r[1], r[0] + r[2], r[1] + r[3])), (px, py)); info[sd][n].append([r[0], r[1], r[2], r[3], px, py])
            at.save(f'{od}/{n}.hpng', format='PNG', optimize=True)
        print(side, 'sheets', len(sheets), flush=True)
    old = json.load(open(f'{OUT}/lay/layers.json')) if os.path.exists(f'{OUT}/lay/layers.json') else {}
    old.update(info); old['size'] = [W * COLS, H * rows]; old['guard'] = sum(a[1] for a in ANIMS[:[a[0] for a in ANIMS].index('guard')]); json.dump(old, open(f'{OUT}/lay/layers.json', 'w'))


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


def torch_points(out):
    """松明の火のつく先の場所（ゲームの大きさ。足もとが 0）と、体より手前か（1／0）の表 → assets/sprites/hero3d/torch.json。SIDE ごとに呼ぶ"""
    d = json.load(open(out)) if os.path.exists(out) else {}; e = d[SIDE.lower()] = {}
    _a = math.radians(K.CAMYAW + (0 if SIDE == 'R' else ADD)); cam = V(math.sin(_a), -math.cos(_a), 0)
    for a in ANIMS + TORCH:
        if a[0] in TORCH_SKIP: continue
        e[a[0]] = []
        for f in range(a[1]):
            t = times(a, f); tb = a[0] == 'turn'; J = moves.toJ((turn(SIDE == 'R') if tb else a[4])(t), t)
            if a[0] in TORCH_BACK: J.update(torch_back(J))
            g, q = K.torch_at(J); p = g + q * K.TORCH_L * .93; x = scr(p, 'R' if tb else SIDE); near = (p - J['C']) @ (V(math.sin(math.radians(K.CAMYAW)), -math.cos(math.radians(K.CAMYAW)), 0) if tb else cam) > .02
            if tb and SIDE == 'L': x[0] = 256 - x[0]
            e[a[0]].append([round((x[0] - 128) / 2, 1), round((x[1] - 180) / 2, 1), int(near)])
    json.dump(d, open(out, 'w'), separators=(',', ':'))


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
    if c == 'layer': render_layer(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4], sys.argv[5].split(',') if len(sys.argv) > 5 else None)
    elif c == 'render': render(int(sys.argv[2]), int(sys.argv[3]), sys.argv[4].split(',') if len(sys.argv) > 4 else None)
    elif c == 'pack': pack()
    elif c == 'torch_points': torch_points(sys.argv[2])
    elif c == 'pack_layers': pack_layers(sys.argv[2] if len(sys.argv) > 2 else 'RL')
    elif c == 'view': sheet_preview(sys.argv[3].split(','), sys.argv[2])
