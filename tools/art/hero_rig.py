# 主人公の「リアルな描き方」。rig.py の draw() から、設定に real=1 があるときだけ呼ばれる。
# ・HDCanvas：6倍の大きさで形を描き、丸みに合わせて光と影をつけてから、ドットの大きさに縮める。
#   色は部分ごとに LEVELS 段の決まった色だけを使う（装備で色を置きかえる仕組みが、色の一致で動くため）。
# ・draw_real：体つき（頭が小さく、手足が長い）と、よろいの部品（ひざ当て・肩当て・こて・すね当て）を描く。
# ポーズの数字（lean・armF など）と、装備の形（head・weapon・shield・pauldron・bulk・skirt・capeL）は rig.py と同じ意味。
# 描き直すとき：python3 tools/art/hero.py（player.png と色の表と、装備の重ね絵を全部作り直す）
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from rig import Canvas, V, add, lerp, OUT

HK = 6                                                  # 何倍で描くか
D = 2                                                   # 出す絵の細かさ。2＝ゲームの1ドットを 縦横2つに分けた絵（HK÷D 倍から縮める）。ゲームは 半分の大きさで置く（game.gd の hero_texture）
LIGHT = (0.50, -0.72, 0.48)                             # 光の向き（右上の前から）
BRIGHT = 0.13                                           # 全体の明るさの底上げ（ゲームでは色が暗く出るので、明るめに描く）
ETCH = 1.4                                              # 細かい描きこみ（継ぎ目・びょう・ひだ）の濃さ。0 で描きこみ無し
LEVELS = (0.06, 0.20, 0.35, 0.50, 0.64, 0.80, 0.96)     # 明るさの段。0.2=暗・0.5=中・0.8=明（ramp の3色）


def ramp_color(ramp, t):
    dk, md, lt = ramp
    if t <= 0.2:
        k = 0.62 + 0.38 * t / 0.2
        return tuple(int(round(v * k)) for v in dk)
    if t <= 0.5:
        k = (t - 0.2) / 0.3
        return tuple(int(round(dk[i] + (md[i] - dk[i]) * k)) for i in range(3))
    if t <= 0.8:
        k = (t - 0.5) / 0.3
        return tuple(int(round(md[i] + (lt[i] - md[i]) * k)) for i in range(3))
    k = (t - 0.8) / 0.2 * 0.45
    return tuple(int(round(lt[i] + (255 - lt[i]) * k)) for i in range(3))


def ramp_levels(ramp):
    return [ramp_color(ramp, t) for t in LEVELS]


class HDCanvas(Canvas):
    def __init__(s, w, h):
        super().__init__(w, h)
        s.rid = np.zeros((h * HK, w * HK), np.int16)      # どの部分の色か（0=何もない）
        s.val = np.zeros((h * HK, w * HK), np.float32)    # 明るさ 0〜1
        s.ramps = [None]
        s.flat = False
        s.mid = set()                                     # いちばん暗い段と明るい段を使わない色（かぶとと よろいで その段の色が同じになるため）
        s.metal = set()                                   # 金属の色（光と影を強くする）

    def _ramp(s, ramp):
        ramp = tuple(tuple(c) for c in ramp)
        if ramp not in s.ramps:
            s.ramps.append(ramp)
        return s.ramps.index(ramp)

    def _raster(s, shapes, grow=0):
        K = HK
        m = Image.new('L', (s.w * K, s.h * K), 0)
        d = ImageDraw.Draw(m)
        for sh in shapes:
            k = sh[0]
            if k == 'limb':
                _, p, q, w0, w1 = sh
                p = (p[0] * K, p[1] * K); q = (q[0] * K, q[1] * K); w0 = w0 * K / 2 + grow; w1 = w1 * K / 2 + grow
                dx, dy = q[0] - p[0], q[1] - p[1]; L = math.hypot(dx, dy) or 1; nx, ny = -dy / L, dx / L
                d.polygon([(p[0] + nx * w0, p[1] + ny * w0), (q[0] + nx * w1, q[1] + ny * w1), (q[0] - nx * w1, q[1] - ny * w1), (p[0] - nx * w0, p[1] - ny * w0)], fill=255)
                d.ellipse([p[0] - w0, p[1] - w0, p[0] + w0, p[1] + w0], fill=255); d.ellipse([q[0] - w1, q[1] - w1, q[0] + w1, q[1] + w1], fill=255)
            elif k == 'poly':
                d.polygon([(x * K, y * K) for x, y in sh[1]], fill=255)
            elif k == 'ell':
                _, c, rx, ry = sh
                d.ellipse([(c[0] - rx) * K - grow, (c[1] - ry) * K - grow, (c[0] + rx) * K + grow, (c[1] + ry) * K + grow], fill=255)
        return m

    # 細かい描きこみ：もう描いた所の「明るさ」だけを変える（よろいの継ぎ目・板のふち・びょう・布のひだ）。
    # 形も色の部分も変えないので、りんかくは くずれず、装備の色がえも そのまま動く。
    # amount：足す明るさ（マイナスで暗い線）。only：この色の部分だけに描く（ほかの部品へ はみ出さない）
    def etch(s, shapes, amount, only=None):
        if s.flat or D < 2:
            return
        m = s._raster(shapes); box = m.getbbox()
        if box is None:
            return
        x0, y0, x1, y1 = box
        M = np.asarray(m.crop(box)) > 127
        rid = s.rid[y0:y1, x0:x1]
        M &= (rid == s._ramp(only)) if only is not None else (rid > 0)
        sub = s.val[y0:y1, x0:x1]; sub[M] = np.clip(sub[M] + amount * ETCH, 0.03, 1.0)

    def line(s, p, q, w, amount, only=None):          # 細い線（w＝太さ。0.5 で 絵の1ドット）
        s.etch([('limb', p, q, w, w)], amount, only)

    def ring(s, p, q, t, half, amount, only=None, w=.5):   # 手足（p→q）を横切る輪。t＝p から q への場所（0〜1）、half＝輪の半分の長さ
        dx, dy = q[0] - p[0], q[1] - p[1]; L = math.hypot(dx, dy) or 1; n = (-dy / L * half, dx / L * half)
        c = (p[0] + dx * t, p[1] + dy * t)
        s.line((c[0] - n[0], c[1] - n[1]), (c[0] + n[0], c[1] + n[1]), w, amount, only)

    def stud(s, p, r=.34, amount=.30, only=None):      # びょう（小さな光る点）
        s.etch([('ell', p, r, r)], amount, only)

    # bias：その部品だけ明るさを足し引きする（奥の手足を暗くする など）。round：丸みの強さ
    def part(s, shapes, ramp, shade=True, cut=0.45, bias=0.0, round=1.0):
        K = HK
        grow = (0.45 - cut) * K * 1.2 if cut < 0.45 else 0   # 細い線は少し太らせて、縮めても消えないようにする
        m = s._raster(shapes, grow)
        box = m.getbbox()
        if box is None:
            return
        pad = K * 3
        x0 = max(0, box[0] - pad); y0 = max(0, box[1] - pad); x1 = min(s.w * K, box[2] + pad); y1 = min(s.h * K, box[3] + pad)
        mc = m.crop((x0, y0, x1, y1)); M = np.asarray(mc) > 127
        ramp = tuple(tuple(c) for c in ramp)
        if (not shade) or ramp[0] == ramp[2]:
            v = np.full(M.shape, 0.5 + bias, np.float32)
        else:
            # 丸み：形をぼかした物を「高さ」とみなし、そのかたむきに光を当てる
            hgt = np.asarray(mc.filter(ImageFilter.GaussianBlur(K * 1.15)), np.float32) / 255.0
            gy, gx = np.gradient(hgt); gx *= K * 2.6 * round; gy *= K * 2.6 * round
            nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
            lit = (-gx * LIGHT[0] - gy * LIGHT[1]) * nz + LIGHT[2] * nz
            v = 0.5 + (lit - LIGHT[2]) * 1.05 + (hgt - 0.75) * 0.25
            if ramp in s.metal:                           # 金属：明暗をはっきり、光った所をさらに明るく
                v = 0.5 + (v - 0.5) * 1.35 + np.clip(v - 0.78, 0, 1) * 0.9
            v = np.clip(v + bias + BRIGHT, 0.0, 1.0).astype(np.float32)
            # 下にある物へ、うすい影を落とす（重なりが分かるように）
            sh_ = np.asarray(mc.filter(ImageFilter.GaussianBlur(K * 0.9)), np.float32) / 255.0
            sub = s.val[y0:y1, x0:x1]; under = (s.rid[y0:y1, x0:x1] > 0) & ~M
            sub[under] = np.clip(sub[under] - sh_[under] * 0.30, 0.0, 1.0)
        i = s._ramp(ramp)
        s.rid[y0:y1, x0:x1][M] = i; s.val[y0:y1, x0:x1][M] = v[M]

    def px(s, x, y, c):
        if s.flat:                                        # 縮めたあと：細かい絵に じかに打つ
            x, y = int(round(x * D)), int(round(y * D))
            if 0 <= x < s.w and 0 <= y < s.h:
                s.a[y:y + D, x:x + D] = (*c, 255)
            return
        k = HK // D; x, y = int(round(x * D)) * k, int(round(y * D)) * k      # 点は ゲームの1ドットの大きさ。置く場所は 絵の1ドット（半ドット）きざみ
        if 0 <= x < s.w * HK and 0 <= y < s.h * HK:
            i = s._ramp((c, c, c))
            s.rid[y:y + HK, x:x + HK] = i; s.val[y:y + HK, x:x + HK] = 0.5

    def flatten(s):                 # ドットの大きさに縮める。1マスごとに、いちばん広い部分の色と、その明るさの平均を使う
        if s.flat:
            return
        s.flat = True; K = HK // D; h, w = s.h * D, s.w * D
        s.a = np.zeros((h, w, 4), np.uint8); s.w, s.h = w, h           # ここから先（ふち取り・剣のあと）は、細かい絵の大きさで描く
        rid = s.rid.reshape(h, K, w, K); val = s.val.reshape(h, K, w, K)
        best = np.zeros((h, w), np.int32); bestn = np.zeros((h, w), np.float32); tot = np.zeros((h, w), np.float32); bv = np.zeros((h, w), np.float32)
        for i in range(1, len(s.ramps)):
            m = (rid == i); n = m.sum(axis=(1, 3)).astype(np.float32)
            if not n.any():
                continue
            sv = (val * m).sum(axis=(1, 3)); tot += n
            win = n > bestn; best[win] = i; bestn[win] = n[win]; bv[win] = sv[win] / np.maximum(n[win], 1)
        on = tot >= 0.45 * K * K
        lv = np.array(LEVELS, np.float32); q = np.abs(bv[..., None] - lv[None, None, :]).argmin(axis=2)
        for i in range(1, len(s.ramps)):
            r = s.ramps[i]; sel = on & (best == i)
            if not sel.any():
                continue
            if r[0] == r[2]:
                s.a[sel, :3] = r[1]
            else:
                s.a[sel, :3] = np.array(ramp_levels(r), np.uint8)[np.clip(q[sel], 1, 5) if r in s.mid else q[sel]]
            s.a[sel, 3] = 255

    def slash(s, c, a0, a1, r0, r1, col):
        s.flatten(); super().slash((c[0] * D, c[1] * D), a0, a1, r0 * D, r1 * D, col)

    def img(s):
        s.flatten(); return super().img()

    def outline(s, c=OUT):
        s.flatten(); super().outline(c)


def draw_real(ch, p, W, H, ground):
    s = ch['s']; c = HDCanvas(W, H); R = ch['ramps']
    lg = ch.get('leg', 7) * s; to = ch.get('torso', 11) * s; ar = ch.get('arm', 6) * s; b = ch.get('bulk', 1) * s; hs = ch.get('headS', 1) * s
    c.metal = {tuple(tuple(v) for v in R[k]) for k in ('armor', 'helm', 'boot', 'blade', 'shield', 'trim', 'pauld') if k in R}
    c.metal -= {tuple(tuple(v) for v in R[k]) for k in ch.get('matte', ())}                     # 革や布の装備は 光らせない
    if ch.get('ownhead'):
        c.mid = {tuple(tuple(v) for v in R['helm'])}
    fx = lambda k, *a: ch[k](c, *a, s, b, R) if k in ch else None                           # 装備ごとの かざり（hero_gear.py）
    armor = R['armor']; cloth = R['cloth']; boot = R['boot']; pauld = R.get('pauld', armor)

    def leg(a, k):
        kn = V(a, lg); ft = add(kn, V(a + k, lg)); return kn, ft
    kF, fF = leg(p['legF'], p['knF']); kB, fB = leg(p['legB'], p['knB'])
    low = max(fF[1], fB[1])
    hip = (W / 2 + p['dx'] * s, ground - 1.6 * s - low + p['dy'] * s)
    le = math.radians(p['lean'])
    up = lambda l: (math.sin(le) * l, -math.cos(le) * l)          # 背すじにそって上へ
    fw = lambda l: (math.cos(le) * l, math.sin(le) * l)           # 体の前へ
    neck = add(hip, up(to)); sh = add(hip, up(to * .9)); hd = add(neck, add(up(3.3 * hs), (p['head'] * s, 0)))
    elF = add(sh, V(p['armF'], ar)); haF = add(elF, V(p['armF'] + p['elF'], ar))
    shB = add(sh, fw(-.8 * s))
    elB = add(shB, V(p['armB'], ar)); haB = add(elB, V(p['armB'] + p['elB'], ar))

    # ---- マント（奥）。ひだを3本重ねる
    if 'cape' in R:
        n = 6; L = ch.get('capeL', 17) * s * 1.12; cw = ch.get('capeW', 6) * s
        root = add(sh, (-1.6 * s, -.6 * s)); mid = []; back = []; front = []
        for i in range(n + 1):
            t = i / n; ang = -p['cape'] * (0.5 + t) - p['lean'] * .3
            q = add(root, V(ang, L * t)); wd = lerp(2.6 * s, cw, t)
            mid.append(q); back.append((q[0] - wd * .55, q[1])); front.append((q[0] + wd * .55, q[1]))
        tail = []
        for i in range(1, 5):                                   # ぼろぼろの裾
            t = i / 5; x = lerp(front[-1][0], back[-1][0], t); y = lerp(front[-1][1], back[-1][1], t) + (2.0 * s if i % 2 else -1.0 * s)
            tail.append((x, min(y, ground)))
        c.part([('poly', [add(sh, (1.2 * s, -1 * s))] + front + tail + back[::-1])], R['cape'], bias=-.10, round=.6)
        for k, bi in ((-.30, -.04), (.26, .06)):                # ひだ
            pts = [(lerp(m[0], (f if k > 0 else bk)[0], abs(k) * 1.5), m[1]) for m, f, bk in zip(mid, front, back)]
            for i in range(1, n):
                c.part([('limb', pts[i], pts[i + 1], lerp(1.6 * s, cw * .42, i / n), lerp(1.6 * s, cw * .42, (i + 1) / n))], R['cape'], bias=bi)
        for k, amt in ((-.78, -.13), (-.05, -.10), (.62, .10)):  # 細いひだ（暗い谷と、明るい山）
            pts = [(lerp(m[0], (f if k > 0 else bk)[0], abs(k)), m[1]) for m, f, bk in zip(mid, front, back)]
            for i in range(1, n):
                c.line(pts[i], pts[i + 1], .5 * s, amt, R['cape'])
        c.line(add(back[-1], (0, -.9 * s)), add(front[-1], (0, -.9 * s)), .6 * s, -.14, R['cape'])   # すその ぬい目
        fx('capefn', mid, back, front, ground)

    def shield(at, front):
        if not ch.get('shield'):
            return
        k = ch['shield']; x, y = at
        w = (2.3 if not front else 3.2) * s * k; h = 6.2 * s * k
        pts = [(x - w * .6, y - h), (x + w, y - h * .9), (x + w * 1.35, y), (x + w * .7, y + h * .75), (x - w * .2, y + h * 1.05), (x - w * .9, y + h * .3), (x - w, y - h * .5)]
        if 'shieldfn' in ch:
            return ch['shieldfn'](c, x, y, w, h, front, s, R)
        cx = sum(q[0] for q in pts) / len(pts); cy = sum(q[1] for q in pts) / len(pts)
        c.part([('poly', pts)], R['trim'], bias=-.06 if front else -.2)                                    # ふち
        c.part([('poly', [(cx + (q[0] - cx) * .84, cy + (q[1] - cy) * .88) for q in pts])], R['shield'], bias=0 if front else -.15)
        c.part([('limb', (x + w * .15, y - h * .55), (x + w * .1, y + h * .5), 1 * s, 1 * s)], R['trim'], bias=-.02)
        c.part([('limb', (x - w * .45, y - h * .15), (x + w * .75, y - h * .15), 1 * s, 1 * s)], R['trim'], bias=-.02)
        inner = [(cx + (q[0] - cx) * .84, cy + (q[1] - cy) * .88) for q in pts]
        for i in range(len(inner)):                                                                        # 板の ふちの影（内がわを一周）
            c.line(inner[i], inner[(i + 1) % len(inner)], .5 * s, -.16, R['shield'])
        for q in pts:                                                                                      # ふちの びょう
            c.stud((cx + (q[0] - cx) * .93, cy + (q[1] - cy) * .95), .36 * s, .26, R['trim'])
        if front:
            c.line((x - w * .35, y - h * .62), (x + w * .5, y - h * .74), .5 * s, .12, R['shield'])          # 板の てり

    def arm(S, E, Ha, bias):
        c.part([('limb', S, E, 3.5 * b, 3.0 * b)], armor, bias=bias)                                         # 上腕
        c.part([('limb', E, Ha, 3.0 * b, 2.5 * b)], armor, bias=bias + .03)                                  # こて
        c.part([('ell', E, 1.85 * b, 1.85 * b)], armor, bias=bias + .08)                                      # ひじ当て
        c.part([('ell', Ha, 1.65 * b, 1.65 * b)], boot, bias=bias)                                            # 手
        c.ring(S, E, .62, 2.0 * b, -.18, armor)                                                               # 上腕の板の ふち
        c.ring(E, Ha, .34, 1.8 * b, -.20, armor); c.ring(E, Ha, .80, 1.6 * b, -.24, armor)                    # こての ふち と 手首
        c.ring(E, Ha, .44, 1.5 * b, .12, armor)                                                               # こての板の てり
        c.stud(E, .40 * s, .24, armor)                                                                        # ひじ当ての びょう
        c.ring(E, Ha, .98, 1.3 * b, -.16, boot)                                                               # 手ぶくろの 口

    def dleg(kn, ft, bias, plate):
        Kp = add(hip, kn); F = add(hip, ft)
        dx, dy = Kp[0] - hip[0], Kp[1] - hip[1]; L = math.hypot(dx, dy) or 1; n = (dy / L, -dx / L)          # ももの前の向き
        c.part([('limb', hip, Kp, 4.5 * b, 3.5 * b)], cloth if ch.get('clothleg', 1) else boot, bias=bias - .04)
        if plate:                                                                                           # もも当て
            a0 = (lerp(hip[0], Kp[0], .32) + n[0] * .9 * b, lerp(hip[1], Kp[1], .32) + n[1] * .9 * b)
            a1 = (lerp(hip[0], Kp[0], .92) + n[0] * .5 * b, lerp(hip[1], Kp[1], .92) + n[1] * .5 * b)
            c.part([('limb', a0, a1, 3.0 * b, 2.6 * b)], armor, bias=bias)
        c.part([('limb', Kp, F, 3.5 * b, 2.8 * b)], boot, bias=bias)                                         # すね当て
        c.part([('poly', [add(F, (-1.6 * s, -1.4 * s)), add(F, (1.4 * s, -1.6 * s)), add(F, (3.7 * s, .3 * s)), add(F, (3.7 * s, 1.5 * s)), add(F, (-1.8 * s, 1.5 * s))])], boot, bias=bias - .03)
        c.part([('ell', (Kp[0] + n[0] * .6 * b, Kp[1] + n[1] * .6 * b), 2.2 * b, 2.2 * b)], armor, bias=bias + .06)   # ひざ当て
        if plate:
            c.ring(hip, Kp, .40, 2.3 * b, -.18, armor); c.ring(hip, Kp, .88, 2.0 * b, -.20, armor)           # もも当ての 上と下のふち
            c.line((lerp(hip[0], Kp[0], .46) + n[0] * 1.5 * b, lerp(hip[1], Kp[1], .46) + n[1] * 1.5 * b), (lerp(hip[0], Kp[0], .84) + n[0] * 1.1 * b, lerp(hip[1], Kp[1], .84) + n[1] * 1.1 * b), .5 * s, .13, armor)   # 板の てり
        c.ring(Kp, F, .20, 2.0 * b, -.20, boot); c.ring(Kp, F, .50, 1.8 * b, -.12, boot); c.ring(Kp, F, .80, 1.7 * b, -.22, boot)   # すね当ての 板の重なり
        sx, sy = F[0] - Kp[0], F[1] - Kp[1]; sl = math.hypot(sx, sy) or 1; sn = (sy / sl, -sx / sl)          # すねの前の向き
        c.line((lerp(Kp[0], F[0], .26) + sn[0] * .9 * b, lerp(Kp[1], F[1], .26) + sn[1] * .9 * b), (lerp(Kp[0], F[0], .74) + sn[0] * .7 * b, lerp(Kp[1], F[1], .74) + sn[1] * .7 * b), .5 * s, .12, boot)          # すねの てり
        c.line(add(F, (-1.6 * s, 1.15 * s)), add(F, (3.5 * s, 1.15 * s)), .55 * s, -.22, boot)                # くつ底
        c.line(add(F, (1.5 * s, -1.3 * s)), add(F, (2.0 * s, .6 * s)), .5 * s, -.16, boot)                    # つま先の板
        c.stud((Kp[0] + n[0] * .6 * b, Kp[1] + n[1] * .6 * b), .42 * s, .22, armor)                          # ひざ当ての びょう
        fx('bootfn', Kp, F, n, bias)

    # ---- 奥の腕と盾、足
    arm(shB, elB, haB, -.24)
    if p['shield'] < .5:
        shield(haB, False)
    dleg(kB, fB, -.22, False); dleg(kF, fF, 0.0, True)
    # ---- 腰布
    if 'skirtfn' in ch:
        ch['skirtfn'](c, hip, add(hip, kF), add(hip, kB), ground, s, b, R)
    elif ch.get('skirt', 1):
        k = ch.get('skirt', 1)
        c.part([('poly', [add(hip, (-2.9 * b, -1.6 * s)), add(hip, (2.9 * b, -1.6 * s)), add(hip, (3.7 * b, 3.6 * s * k)), add(hip, (1.3 * b, 5.2 * s * k)), add(hip, (-.5 * b, 3.8 * s * k)), add(hip, (-3.6 * b, 4.8 * s * k))])], cloth, round=.7)
    if 'skirtfn' not in ch and ch.get('skirt', 1):
        k = ch.get('skirt', 1)
        for x0, x1, l, amt in ((-1.9, -2.3, 4.2, -.15), (-.2, -.1, 3.6, -.12), (1.5, 2.0, 3.4, -.15), (.7, .9, 4.4, .09)):   # 布のひだ
            c.line(add(hip, (x0 * b, -.6 * s)), add(hip, (x1 * b, l * s * k)), .5 * s, amt, cloth)
        c.line(add(hip, (-3.4 * b, 4.2 * s * k)), add(hip, (-.6 * b, 3.3 * s * k)), .5 * s, -.14, cloth)        # すそ
    # ---- 胴：腰のよろい、胸当て、ベルト、首
    c.part([('limb', add(hip, up(.2 * s)), add(hip, up(3.0 * s)), 5.2 * b, 4.6 * b)], armor, bias=-.10)
    ch1 = add(add(hip, up(to * .63)), fw(.5 * s))
    c.part([('limb', add(hip, up(2.8 * s)), ch1, 4.5 * b, 6.7 * b), ('limb', ch1, add(hip, up(to * .88)), 6.7 * b, 5.3 * b)], armor)
    c.part([('limb', add(add(hip, up(2.6 * s)), (-2.5 * b, 0)), add(add(hip, up(2.6 * s)), (2.6 * b, 0)), 1.35 * s, 1.35 * s)], R['trim'])
    c.part([('limb', add(hip, up(to * .9)), add(neck, up(1.2 * hs)), 3.3 * b, 2.9 * b)], armor, bias=-.14)
    cross = lambda l, f0, f1: (add(add(hip, up(l)), fw(f0)), add(add(hip, up(l)), fw(f1)))                 # 胴を横切る線（l＝腰から上へ）
    for l, amt in ((1.05 * s, -.20), (1.95 * s, -.17)):                                                    # 腰の板の重なり（2段）
        c.line(*cross(l, -2.7 * b, 2.7 * b), .5 * s, amt, armor)
    c.line(*cross(to * .37, -2.4 * b, 3.3 * b), .55 * s, -.22, armor)                                      # 胸当ての 下のふち
    c.line(*cross(to * .40, -1.6 * b, 3.0 * b), .45 * s, .10, armor)                                       # その上の てり
    c.line(add(add(hip, up(to * .42)), fw(-1.5 * b)), add(add(hip, up(to * .84)), fw(-1.2 * b)), .5 * s, -.15, armor)   # わきの継ぎ目
    for l in (to * .50, to * .64, to * .78):                                                               # 継ぎ目の びょう
        c.stud(add(add(hip, up(l)), fw(-.5 * b)), .34 * s, .22, armor)
    c.line(add(add(hip, up(to * .46)), fw(2.5 * b)), add(add(hip, up(to * .76)), fw(2.9 * b)), .5 * s, .12, armor)      # 胸の前の 山の てり
    c.line(*cross(to * .94, -2.3 * b, 2.3 * b), .55 * s, -.22, armor)                                      # のど当て
    at = lambda l, f: add(hip, add(up(l * s), fw(f * s)))      # 胴の上の場所（l＝腰から上へ 0〜10、f＝前へ -3〜3）
    fx('chestfn', at)
    # ---- 頭
    ch['head'](c, hd, hs, p, R)

    # ---- 武器と手前の腕
    w = ch.get('weapon'); a = p['wep']
    if w and not p.get('nowep'):                             # nowep=1 のポーズ（サブ武器をかまえる・投げる）では剣を描かない
        L = w['len'] * s; tip = add(haF, V(a, L)); wd = w['w'] * s
        if w['kind'] == 'sword':
            sd = (math.cos(math.radians(a)), -math.sin(math.radians(a)))
            c.part([('limb', add(haF, V(a, -2.6 * s)), add(haF, V(a, 1.2 * s)), 1.35 * s, 1.35 * s)], R['wood'])       # にぎり
            c.part([('ell', add(haF, V(a, -3.1 * s)), 1.05 * s, 1.05 * s)], R['trim'])                                 # つか頭
            g = add(haF, V(a, 1.7 * s)); e = add(haF, V(a, L * .84)); h = wd / 2
            c.part([('poly', [add(g, (sd[0] * h, sd[1] * h)), add(e, (sd[0] * h * .8, sd[1] * h * .8)), tip, add(e, (-sd[0] * h * .8, -sd[1] * h * .8)), add(g, (-sd[0] * h, -sd[1] * h))])], R['blade'], True, .36)
            c.line(add(haF, V(a, 3.0 * s)), add(haF, V(a, L * .66)), .45 * s, -.20, R['blade'])                        # 刃の みぞ
            for t in (-1.9, -.9, .1):                                                                                  # にぎりの 巻き
                c.ring(add(haF, V(a, -2.6 * s)), add(haF, V(a, 1.2 * s)), (t + 2.6) / 3.8, .7 * s, -.20, R['wood'])
            gg = w.get('guard', 2.6) * s
            c.part([('limb', add(g, (sd[0] * gg, sd[1] * gg)), add(g, (-sd[0] * gg, -sd[1] * gg)), 1.35 * s, 1.35 * s)], R['trim'])
            if ch.get('fuller'):
                c.part([('limb', add(haF, V(a, 4 * s)), add(haF, V(a, L * .7)), .5 * s, .4 * s)], (ch.get('fullercol', (255, 120, 40)),) * 3, False, .4)
        elif w['kind'] == 'custom':
            w['fn'](c, haF, a, s, R)                         # 1本ずつ描く武器（hero_weapons.py）
    arm(sh, elF, haF, 0.0)
    pr = ch.get('pauldron', 2.8)
    c.part([('ell', add(sh, V(p['armF'], 2.0 * s)), pr * .78 * b, pr * .66 * b)], pauld, bias=-.08)                     # 肩当て（下の板）
    c.part([('ell', add(sh, (-.3 * s, -.5 * s)), pr * b, pr * .86 * b)], pauld, bias=.04)                               # 肩当て
    pc = add(sh, (-.3 * s, -.5 * s))                                                                         # 肩当ての ふち（下がわの影と、びょう）
    c.etch([('ell', pc, pr * b, pr * .86 * b)], -.18, pauld); c.etch([('ell', add(pc, (.22 * s, -.30 * s)), pr * .84 * b, pr * .70 * b)], .18, pauld)
    c.stud(add(pc, (-.1 * s, .1 * s)), .40 * s, .22, pauld)
    fx('pauldfn', lambda x, y: add(sh, (x * s, y * s)))
    if p['shield'] >= .5:
        shield(add(haB, (1.5 * s, 0)), True)
    if p.get('flask'):
        f = add(haF, (1 * s, -2 * s)); c.part([('ell', f, 2 * s, 2.4 * s)], ((150, 70, 20), (235, 140, 40), (255, 215, 120)))
    if p['rot']:
        im = c.img().rotate(-p['rot'], Image.NEAREST, center=(W / 2 * D, (ground - 11 * s) * D)); c.a = np.array(im)
    c.outline()
    if p['slash'] and ch.get('weapon') and not p.get('nowep'):
        L = ch['weapon']['len'] * s; a0, a1 = p['slash']; cen = add(sh, V(p['wep'], 2 * s))
        c.slash(cen, a0, a1, (L + ar) * .55, L + ar * 1.5, ch['slashcol'])
    if p['trail']:
        y = int(haF[1] * D); x = int((haF[0] + ch['weapon']['len'] * s) * D)
        for k in range(int(p['trail'] * s * D)):
            for dy, al in ((-4, 50), (-3, 90), (-2, 130), (-1, 170), (0, 205), (1, 200), (2, 140), (3, 90)) if D == 2 else ((-2, 70), (-1, 140), (0, 200), (1, 120)):
                yy, xx = y + dy, x - k
                if 0 <= xx < W * D and 0 <= yy < H * D and c.a[yy, xx, 3] == 0:
                    c.a[yy, xx] = (*ch['slashcol'][1 if dy in (0, 1) else 0], al)
    return c.img()
