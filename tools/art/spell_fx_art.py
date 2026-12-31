"""魔法の絵（コマ送りの1枚絵）を作る。【装備・錬成担当のファイル】
使い方：python3 tools/art/spell_fx_art.py [名前 …]  →  assets/sprites/spells/<名前>.png（numpy と Pillow が要る。全部で1分くらい）
炎・煙は、空気の流れを本当に計算して作る（class Air）。たつまきは砂つぶ、氷は面ごとの光、雷は枝分かれの線。
色は「明るさを足す」形（premultiplied alpha）で入れてある。透明なのに色がある点は、下の絵を明るくする「光」。
絵を足したら .import の process/fix_alpha_border を false にする。コマの大きさと数は、下の SHEETS と scripts/player/spell_fx.gd の SHEETS を同じにする。
"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/sprites/spells')
SHEETS = {}     # 名前 → (幅, 高さ, コマ数, 作る関数)
def sheet(name, w, h, n):
    def deco(f): SHEETS[name] = (w, h, n, f); return f
    return deco

# ---------------------------------------------------------------- 道具
def blur(a, s):
    if s <= 0: return a
    r = max(1, int(s * 3)); x = np.arange(-r, r + 1); k = np.exp(-x * x / (2 * s * s)); k /= k.sum()
    for ax in (0, 1):
        p = [(0, 0)] * a.ndim; p[ax] = (r, r); b = np.pad(a, p)
        a = sum(k[i] * np.take(b, np.arange(i, i + a.shape[ax]), axis=ax) for i in range(len(k)))
    return a
def noise(h, w, cell, rs, per=True):
    """なめらかな まだら模様（上下左右がつながる）"""
    gh, gw = max(2, round(h / cell)), max(2, round(w / cell)); g = rs.rand(gh, gw)
    y = np.arange(h) * gh / h; x = np.arange(w) * gw / w; yi, xi = y.astype(int), x.astype(int)
    fy = (y - yi)[:, None]; fx = (x - xi)[None]; fy = fy * fy * (3 - 2 * fy); fx = fx * fx * (3 - 2 * fx)
    a = g[yi % gh][:, xi % gw]; b = g[yi % gh][:, (xi + 1) % gw]; c = g[(yi + 1) % gh][:, xi % gw]; d = g[(yi + 1) % gh][:, (xi + 1) % gw]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy
def fbm(h, w, cell, rs, o=4): return sum(noise(h, w, cell / 2 ** i, rs) / 2 ** i for i in range(o)) / (2 - 2 ** (1 - o))
def ramp(v, stops):
    """数 → 色。stops＝[(数, (r,g,b,a)), …]"""
    xs = [s[0] for s in stops]; return np.stack([np.interp(v, xs, [s[1][i] for s in stops]) for i in range(4)], -1)
def down(a, k):
    h, w = a.shape[0] // k, a.shape[1] // k; return a[:h * k, :w * k].reshape(h, k, w, k, *a.shape[2:]).mean((1, 3))
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 - .47
def grain(v, n=12):
    """ドット絵らしく、明るさを n 段に分ける（境目は点々）"""
    h, w = v.shape; b = np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]; return np.clip(np.round(v * n + b * .8), 0, None) / n
def add(img, glow): img[..., :3] += glow; return img
def over(dst, src): return src + dst * (1 - np.clip(src[..., 3:4], 0, 1))
def grid(h, w, k=1): return np.mgrid[0:h * k, 0:w * k] / k + .5 / k
def loop(fr, n):
    """はじめと終わりをつなぐ：余分に作ったコマを、はじめに まぜる"""
    m = len(fr) - n; return [fr[i] if i >= m else fr[i] * ((i + 1) / (m + 1)) + fr[n + i] * (1 - (i + 1) / (m + 1)) for i in range(n)]

class Air:
    """空気の流れ（2次元）。t＝熱さ、s＝煙。k＝1ドットを何マスで計算するか"""
    def __init__(self, w, h, k=2, pad=24, seed=1):
        self.k, self.pad, self.w, self.h = k, pad, w, h; H, W = (h + pad * 2) * k, (w + pad * 2) * k; self.H, self.W = H, W
        self.u = np.zeros((H, W)); self.v = np.zeros((H, W)); self.t = np.zeros((H, W)); self.s = np.zeros((H, W)); self.rs = np.random.RandomState(seed)
        ky = np.fft.fftfreq(H)[:, None] * 2 * np.pi; kx = np.fft.rfftfreq(W)[None] * 2 * np.pi; self.kx, self.ky = kx, ky; self.k2 = kx * kx + ky * ky; self.k2[0, 0] = 1
        self.Y, self.X = np.mgrid[0:H, 0:W].astype(float); self.y = (self.Y + .5) / k - pad; self.x = (self.X + .5) / k - pad      # 絵の中の位置（ドット）
    def move(self, a, dt, u, v):
        X = np.clip(self.X - u * dt * self.k, 0, self.W - 1.01); Y = np.clip(self.Y - v * dt * self.k, 0, self.H - 1.01); xi, yi = X.astype(int), Y.astype(int); fx, fy = X - xi, Y - yi
        i = yi * self.W + xi; f = a.ravel(); return (f[i] * (1 - fx) + f[i + 1] * fx) * (1 - fy) + (f[i + self.W] * (1 - fx) + f[i + self.W + 1] * fx) * fy
    def step(self, dt, lift=300., curl=14., cool=1.2, fade=.6, burst=None, floor=None, wind=None):
        """1歩すすむ。lift＝熱い空気が のぼる強さ、curl＝うず、burst＝ふくらむ強さ、floor＝地面の高さ"""
        self.v -= lift * self.t * dt
        w = (np.roll(self.v, -1, 1) - np.roll(self.v, 1, 1) - np.roll(self.u, -1, 0) + np.roll(self.u, 1, 0)) / 2; m = np.abs(w)
        gx = np.roll(m, -1, 1) - np.roll(m, 1, 1); gy = np.roll(m, -1, 0) - np.roll(m, 1, 0); L = np.hypot(gx, gy) + 1e-4
        self.u += curl * gy / L * w * dt; self.v -= curl * gx / L * w * dt
        if floor is not None:
            b = self.y > floor; self.v[b] = np.minimum(self.v[b], 0) * .2; self.u[b] *= .8
        if wind is not None: self.u += (wind - self.u) * min(1, dt * 1.5)
        U, V = np.fft.rfft2(self.u), np.fft.rfft2(self.v); D = 1j * (self.kx * U + self.ky * V)
        if burst is not None: D = D - np.fft.rfft2(burst)
        P = -D / self.k2; P[0, 0] = 0; U -= 1j * self.kx * P; V -= 1j * self.ky * P; self.u = np.fft.irfft2(U, (self.H, self.W)); self.v = np.fft.irfft2(V, (self.H, self.W))
        u, v = self.u, self.v; self.t = self.move(self.t, dt, u, v); self.s = self.move(self.s, dt, u, v); self.u, self.v = self.move(u, dt, u, v), self.move(v, dt, u, v)
        self.t *= np.exp(-cool * dt); self.t = np.maximum(0, self.t - .25 * cool * dt * (self.t < .5)); self.s *= np.exp(-fade * dt)
    def view(self, a): p = self.pad * self.k; return down(a[p:-p, p:-p], self.k)

FIRE = [(0, (0, 0, 0, 0)), (.1, (.22, .02, .0, .25)), (.25, (.62, .10, .01, .6)), (.42, (.95, .32, .03, .8)), (.62, (1, .62, .12, .9)), (.82, (1, .87, .42, .95)), (1.05, (1, .98, .86, 1))]
def flame(t, s=None, n=13):
    img = ramp(grain(np.clip(t, 0, 1.1), n), FIRE)
    if s is not None:                    # 煙（下から火に照らされる）
        a = grain(np.clip(s, 0, 1), 8) * .62; lit = np.clip(blur(t, 5) * 1.4, 0, .5); sm = np.stack([a * (.24 + lit * .9), a * (.215 + lit * .36), a * (.21 + lit * .08), a], -1); img = over(sm, img)
    return add(img, blur(np.clip(t, 0, 1), 5)[..., None] * np.array([.42, .13, .02]))
def sparks(img, ps, size=1):
    """火の粉など [(x, y, (r,g,b)), …]"""
    H, W = img.shape[:2]
    for x, y, c in ps:
        x, y = int(x), int(y)
        if 0 <= x < W and 0 <= y < H: img[y, x, :3] = np.maximum(img[y, x, :3], c); img[y, x, 3] = max(img[y, x, 3], max(c) * .8)
    return img

# ---------------------------------------------------------------- 火
@sheet('fire_ball', 76, 44, 12)
def fire_ball(w, h, n):          # 玉のまん中は (56, 22)。右へ飛ぶので、風は左へ流れる
    a = Air(w, h, 2, 20, 3); out = []; q = a.rs; m = 4; emb = [(q.rand(), q.uniform(-7, 7), q.uniform(.6, 1.3)) for _ in range(16)]
    r = np.hypot(a.x - 56, a.y - 22); src = np.clip((8.2 - r) / 2.5, 0, 1)
    for i in range(22 + n + m):
        for _ in range(3):
            nz = fbm(a.H, a.W, 9, q, 2); a.t = np.maximum(a.t, src * (.72 + .55 * nz)); a.s = np.maximum(a.s, src * .3)
            a.u = np.where(r < 9, a.u * .3 - 25, a.u); a.v += src * (noise(a.H, a.W, 12, q) - .5) * 900 * .016
            a.step(.016, 60, 26, 1.5, 2.5, wind=-125. * np.ones_like(r))
        if i >= 22:
            y, x = grid(h, w); rr = np.hypot(x - 57, y - 22); t = a.view(a.t) + np.clip(1 - rr / 7.5, 0, 1) * .55
            img = flame(t, a.view(a.s) * .6); j = i - 22
            out.append(sparks(img, [(54 - ((p + j / n) % 1) * 56, 22 + dy * (1 + ((p + j / n) % 1)) , np.array([1, .6, .15]) * (1.1 - (p + j / n) % 1)) for p, dy, _ in emb]))
    return loop(out, n)
@sheet('fire_ball_hit', 136, 120, 20)
def fire_hit(w, h, n):           # 地面は y=112、まん中 x=68。はじめに ふくらみ、火柱になって、煙になる
    a = Air(w, h, 2, 24, 8); q = a.rs; out = []; g = 112; x0 = 68
    r = np.hypot((a.x - x0) / 1.25, a.y - (g - 9)); lump = fbm(a.H, a.W, 15, q, 4); lump = (lump - lump.min()) / np.ptp(lump); a.t = np.clip((14 - r) / 4, 0, 1) * (.3 + 1.2 * lump); a.s = np.clip(a.t, 0, 1)
    c = fbm(a.H, a.W, 11, q, 4); c = np.clip((c - .32) * 2.8, 0, 1)            # 冷めやすさの まだら（いっしょに流れる）→ 黒い すきまができる
    em = [(q.uniform(-1, 1) * 170, -q.uniform(70, 260), q.uniform(.35, .9)) for _ in range(46)]; blobs = [(x0 + q.uniform(-15, 15), g - q.uniform(3, 20), q.uniform(3.5, 7), q.uniform(.6, 1.7)) for _ in range(13)]
    B = sum(np.exp(-(((a.x - X) ** 2 + (a.y - Y) ** 2) / (R * R))) * p for X, Y, R, p in blobs)
    for i in range(n):
        for j in range(3):
            tm = i * 3 + j; b = B * max(0, 1 - tm / 8) * 30
            if tm < 30:
                f = np.clip(1 - np.abs(a.x - x0) / (24 + 6 * np.sin(tm)), 0, 1) ** .7 * np.exp(-((a.y - g + 3) / 4) ** 2) * (1 - tm / 30); a.t = np.maximum(a.t, f * (.3 + 1.2 * noise(a.H, a.W, 13, q))); a.s = np.maximum(a.s, f * .8)
            a.step(.0165, 900, 34, .5 if tm < 10 else 1.4, 1.1, burst=b, floor=g); c = a.move(c, .0165, a.u, a.v); a.t *= np.exp(-.0165 * 7.5 * c * min(1, tm / 6)); a.t[a.t < .02] = 0
        img = flame(np.clip(a.view(a.t), 0, 1) ** 1.25 * 1.1, a.view(a.s) * 1.1 * min(1, (n - i) / 6)); T = i * .05
        if i < 2: y, x = grid(h, w); add(img, (np.exp(-(np.hypot((x - x0) / 1.4, y - g + 14) / 26) ** 2) * [1.0, .5][i])[..., None] * np.array([1, .72, .35]))
        ps = [(x0 + vx * T * (1 - .35 * T), g - 8 + vy * T + 210 * T * T, np.array([1, .72, .25]) * max(0, 1 - T / L)) for vx, vy, L in em if T < L]; img = sparks(img, [p for p in ps if p[1] < g]); img[g:] *= .0; out.append(img)
    return out
@sheet('fire_pop', 88, 88, 14)
def fire_pop(w, h, n):           # まん中 (44, 48)。空中で まるく はじけて、煙になる（火の玉 Lv1〜3）
    a = Air(w, h, 2, 20, 11); q = a.rs; out = []; cx, cy = 44, 48; r = np.hypot(a.x - cx, a.y - cy); lump = fbm(a.H, a.W, 12, q, 4); lump = (lump - lump.min()) / np.ptp(lump)
    a.t = np.clip((10.5 - r * (.55 + 1.0 * fbm(a.H, a.W, 10, q, 3))) / 4, 0, 1) * (.1 + 1.45 * lump); a.s = np.clip(a.t, 0, 1) * .8; c = np.clip((fbm(a.H, a.W, 9, q, 4) - .36) * 4.2, 0, 1)
    ang = q.uniform(0, 6.283, 9); B = sum(np.exp(-(((a.x - cx - np.cos(t) * R) ** 2 + (a.y - cy - np.sin(t) * R) ** 2) / (S * S))) * p for t, R, S, p in zip(ang, q.uniform(3, 12, 9), q.uniform(2, 4, 9), q.uniform(.6, 2.2, 9)))
    em = [(np.cos(t) * v, np.sin(t) * v - 30, L) for t, v, L in zip(q.uniform(0, 6.283, 26), q.uniform(50, 170, 26), q.uniform(.25, .6, 26))]
    for i in range(n):
        for j in range(3):
            tm = i * 3 + j; a.step(.0165, 420, 34, .6 if tm < 6 else 2.2, 1.6, burst=B * max(0, 1 - tm / 6) * 34); c = a.move(c, .0165, a.u, a.v); a.t *= np.exp(-.0165 * 13 * c * min(1, tm / 2)); a.t[a.t < .02] = 0
        img = flame(np.clip(a.view(a.t), 0, 1) ** 1.2 * 1.1, a.view(a.s) * min(1, (n - i) / 6)); T = i * .05
        if i < 2: y, x = grid(h, w); add(img, (np.exp(-(np.hypot(x - cx, y - cy) / 17) ** 2) * [1.0, .45][i])[..., None] * np.array([1, .72, .35]))
        out.append(sparks(img, [(cx + vx * T * (1 - .35 * T), cy + vy * T + 190 * T * T, np.array([1, .72, .25]) * max(0, 1 - T / L)) for vx, vy, L in em if T < L]))
    return out
@sheet('fire_ground', 96, 48, 16)
def fire_ground(w, h, n):        # 地面は y=44
    a = Air(w, h, 2, 20, 5); q = a.rs; out = []; g = 44; m = 5; base = noise(1, a.W, 14, q)[0] * .7 + noise(1, a.W, 40, q)[0] * .6
    prof = np.clip((40 - np.abs(a.x - 48)) / 10, 0, 1) * np.exp(-((a.y - g + 2.5) / 3.4) ** 2); em = [(q.uniform(12, 84), q.rand(), q.uniform(2, 6)) for _ in range(12)]
    for i in range(18 + n + m):
        for _ in range(3): a.t = np.maximum(a.t, prof * np.clip(base * 1.1 + noise(a.H, a.W, 20, q) * .9 - .42, 0, 1.2)); a.s = np.maximum(a.s, prof * .35); a.step(.016, 600, 12, 2.9, 2.2, floor=g)
        if i >= 18:
            j = i - 18; img = flame(a.view(a.t) * 1.15, a.view(a.s) * .5); img = sparks(img, [(x + np.sin((p + j / n) * 6.3) * s, 40 - ((p + j / n) % 1) * 38, np.array([1, .6, .15]) * (1 - (p + j / n) % 1)) for x, p, s in em]); img[g:] = 0; out.append(img)
    return loop(out, n)

# ---------------------------------------------------------------- 炎の剣（この3枚は2倍の細かさ。下の数字は画面のドットで、HD を通すと2倍で書き出される）
HD = {'flame_sword', 'flame_sword_hold', 'flame_sword_run'}
def flame2(t, s=None):           # flame() の2倍版：細かいので、光のにじみを広くする
    img = ramp(grain(np.clip(t, 0, 1.1), 18), FIRE)
    if s is not None: a = grain(np.clip(s, 0, 1), 10) * .6; lit = np.clip(blur(t, 9) * 1.4, 0, .5); img = over(np.stack([a * (.24 + lit * .9), a * (.215 + lit * .36), a * (.21 + lit * .08), a], -1), img)
    return add(img, blur(np.clip(t, 0, 1), 10)[..., None] * np.array([.46, .15, .025]))
def crop(a, v): p = a.pad * a.k; return v[p:-p, p:-p]
@sheet('flame_sword', 184, 152, 14)
def flame_sword(w, h, n):        # 肩 (82, 84) を中心に、うしろの上から 前の下へ ふりぬく大きな炎。地面は y=118
    a = Air(w, h, 2, 16, 14); q = a.rs; out = []; cx, cy, g = 82, 84, 119; X, Y = a.x - cx, a.y - cy; r = np.hypot(X, Y); an = np.degrees(np.arctan2(Y, X)); an = np.where(an > 100, an - 360, an)      # -260〜100。0＝前、-90＝上
    tear = fbm(a.H, a.W, 13, q, 4); tear = (tear - tear.min()) / np.ptp(tear); cool = np.clip((fbm(a.H, a.W, 10, q, 4) - .36) * 3.2, 0, 1); head = lambda tm: -168 + 222 * np.clip(tm / 10, 0, 1) ** 1.25      # 刃の向き
    em = []; tan = (-Y / (r + 1), X / (r + 1))
    for i in range(n):
        for j in range(3):
            tm = i * 3 + j; dt = .0145
            if tm <= 11:
                h0, h1 = head(tm - 1), head(tm); swept = np.clip((h1 - an) / 5, 0, 1); d = np.clip(h1 - an, 0, 400); wide = np.clip(1 - d / 62, 0, 1) ** .7 * swept      # 刃のうしろに 尾をひく
                ridge = np.clip(1.25 - np.abs(r - 50 + 5 * (1 - wide)) / (5 + 14 * wide), 0, 1); f = wide * ridge * np.clip(.1 + 1.5 * tear, 0, 1.2); a.t = np.maximum(a.t, f * 1.15); a.s = np.maximum(a.s, f * .45)
                a.u += (tan[0] * 26 + X / (r + 1) * 52 * tear) * f; a.v += (tan[1] * 26 + Y / (r + 1) * 52 * tear) * f
                for _ in range(5): A = np.radians(h1 - q.uniform(0, 25)); R = q.uniform(34, 68); em.append((tm, cx + np.cos(A) * R, cy + np.sin(A) * R, -np.sin(A) * q.uniform(60, 210) + np.cos(A) * 60, np.cos(A) * q.uniform(60, 210) - 40, q.uniform(.2, .55)))
            if 9 <= tm <= 17: b = np.exp(-((X - 48) / 20) ** 2 - ((a.y - g + 4) / 5) ** 2) * (1 - (tm - 9) / 9); a.t = np.maximum(a.t, b * (.3 + tear)); a.v -= b * 60            # 地面に たたきつけた炎
            a.step(dt, 430, 30, .7 if tm < 14 else 1.5, 1.6, floor=g); cool = a.move(cool, dt, a.u, a.v); a.t *= np.exp(-dt * 6.5 * cool * np.clip((tm - 8) / 10, 0, 1)); a.t[a.t < .02] = 0
        t = crop(a, a.t); img = flame2(np.clip(t, 0, 1.05) ** 1.15 * 1.12, crop(a, a.s) * min(1, (n - i) / 6))
        y, x = grid(h, w, 2); XX, YY = x - cx, y - cy; rr = np.hypot(XX, YY); aa = np.degrees(np.arctan2(YY, XX)); aa = np.where(aa > 100, aa - 360, aa); tm = i * 3 + 2
        if i < 5:            # 刃の通ったあとの、白く光る三日月
            h1 = head(tm); L = [80, 110, 120, 105, 70][i]; u = np.clip((h1 - aa) / L, 0, 1) * (aa <= h1); tp = np.where(aa <= h1, (1 - u) ** .8, 0) * np.clip((h1 - aa) / 5, 0, 1); d = rr - 60; edge = np.where(d > 0, np.exp(-(d / 1.1) ** 2), np.exp(d / (1 + 9 * tp))) * tp * [1, 1, 1, .7, .35][i]
            add(img, edge[..., None] * np.array([1, .86, .5]) + (edge ** 2)[..., None] * np.array([.6, .8, .8]) + blur(edge, 8)[..., None] * np.array([.8, .30, .06])); img[..., 3] = np.maximum(img[..., 3], np.clip(edge, 0, 1))
        if i in (3, 4): add(img, (np.exp(-(np.hypot((XX - 48) / 1.7, y - g + 6) / 15) ** 2) * (.95 if i == 3 else .4))[..., None] * np.array([1, .72, .35]))
        now = i * .0435; ps = []
        for t0, x0, y0, vx, vy, Lf in em:
            T = now - t0 * .0145
            if 0 <= T < Lf: px, py, c = x0 + vx * T * (1 - .5 * T), y0 + vy * T + 150 * T * T, np.array([1, .74, .28]) * (1 - T / Lf); ps += [(px * 2 + o, py * 2 + o2, c) for o in (0, 1) for o2 in (0, 1)] if py < g else []
        img = sparks(img, ps); img[int(g * 2):] = 0; out.append(img)
    return out
def lick(nz, x, y, up, bend):       # 上へ流れる まだら模様（炎の舌の形）。x・y は画面のドット、up＝流れた長さ
    H, W = nz.shape; return nz[((y + up) * 2).astype(int) % H, ((x + bend) * 2).astype(int) % W]
@sheet('flame_sword_hold', 88, 72, 12)
def flame_hold(w, h, n):         # 剣にまとう炎。つばは (26, 50)、刃は右へ 28ドット。炎は上へ のぼる
    q = np.random.RandomState(5); A, B = fbm(144, 176, 15, q, 4), fbm(96, 176, 7, q, 3); out = []; y, x = grid(h, w, 2); u = np.clip((x - 25) / 34, 0, 1); em = [(q.uniform(28, 58), q.rand(), q.uniform(2, 6)) for _ in range(18)]
    for i in range(n):
        f = i / n; v = 52 - y; sway = 3.2 * np.sin(v / 9 - f * 6.283 + x / 13) * np.clip(v / 20, 0, 1) + v * .22; X = x + sway; U = np.clip((X - 25) / 34, 0, 1); a = lick(A, X, y, f * 72, 0); b = lick(B, X, y, f * 96, 3)       # 12コマで ちょうど1周
        top = (7 + 32 * np.sin(np.clip(U, 0, 1) ** .8 * np.pi) ** .7) * np.clip(.1 + 2.1 * (a - .5) + 1.5 * (b - .5) + .62, .15, 1.5); body = np.clip(1.12 - v / np.maximum(top, 1), 0, 1) * np.clip((v + 3) / 3, 0, 1) * np.clip((X - 25) / 3, 0, 1) * np.clip((60 - X) / 3, 0, 1)
        t = np.clip(body ** 1.35 * 1.12 - np.clip(v / 26, 0, 1) * (1 - b) * .8 - (1 - a) * .3, 0, 1.05); core = np.exp(-((y - 50) / 1.7) ** 2) * np.clip((x - 26) / 3, 0, 1) * np.clip((60 - x) / 6, 0, 1)
        img = flame2(np.maximum(t, core * .9)); add(img, core[..., None] * np.array([.7, .6, .4]))
        ps = [(x0 - 6 * ((p + f) % 1) + np.sin((p + f) * 6.3) * s, 48 - ((p + f) % 1) * 46, np.array([1, .66, .2]) * (1 - (p + f) % 1)) for x0, p, s in em]; out.append(sparks(img, [(px * 2 + o, py * 2 + o2, c) for px, py, c in ps for o in (0, 1) for o2 in (0, 1)]))
    return out
@sheet('flame_sword_run', 72, 96, 14)
def flame_run(w, h, n):          # 地面を走る炎の1つ。前へ かたむいた炎の牙が つき出て、ちぎれて消える。地面は y=88、まん中 x=30
    q = np.random.RandomState(8); A, B = fbm(256, 192, 17, q, 4), fbm(256, 192, 8, q, 3); out = []; g = 88; y, x = grid(h, w, 2); em = [(q.uniform(-.3, 1) * 90, -q.uniform(90, 250), q.uniform(.25, .6)) for _ in range(26)]
    for i in range(n):
        T = i * .0435; f = i / n; grow = 1 - (1 - min(1, (i + 1) / 4)) ** 2; H = 72 * grow; v = g - y; k = np.clip(v / H, 0, 1.2); a = lick(A, x, y, T * 210, 0); b = lick(B, x, y, T * 280, 5); out_ = np.clip((f - .3) / .7, 0, 1)
        x0 = x; x = x + ((a - .5) * 17 + (b - .5) * 9) * np.clip(v / 16, 0, 1); xc = 27 + 16 * k ** 1.6 * grow + 3.5 * np.sin(v / 10 - T * 20) * k; W = (15 * (1 - k).clip(0) ** .75 + 1.5) * (1 + .5 * (a - .5) * 2) * (1 - .3 * out_); side = [np.clip(1 - np.abs(x - 27 - dx - .2 * v) / (6 * np.clip(1 - v / (hh * grow), 0, 1) ** .8 + .01), 0, 1) * (v < hh * grow - 1) for dx, hh in ((-13, 26), (13, 34))]
        t = np.maximum(np.clip(1.1 - np.abs(x - xc) / W, 0, 1), np.maximum(*side) * .9) * (k < 1.05); t = np.clip(t * 1.2 - k * (1 - b) * .8 - (1 - a) * .35 - out_ * (.35 + 1.25 * (1 - a)) - .5 * out_ * (1 - k.clip(0, 1)), 0, 1.05) * (v > 0)
        sm = np.clip(np.exp(-((x - xc) / 15) ** 2) * np.clip(1 - np.abs(v - 30 - 40 * f) / 34, 0, 1) * (a * 2 - .55), 0, 1) * np.clip(f * 3 - .6, 0, 1) * np.clip((1 - f) * 2.2, 0, 1) * .7; img = flame2(t, sm); x = x0
        if i < 2: add(img, (np.exp(-(np.hypot((x - 30) / 1.5, y - g + 5) / 13) ** 2) * [.8, .35][i])[..., None] * np.array([1, .72, .35]))
        ps = [(30 + vx * T, g - 6 + vy * T + 260 * T * T, np.array([1, .72, .25]) * (1 - T / L)) for vx, vy, L in em if T < L]; img = sparks(img, [(px * 2 + o, py * 2 + o2, c) for px, py, c in ps if py < g for o in (0, 1) for o2 in (0, 1)]); img[g * 2:] = 0; out.append(img)
    return out

# ---------------------------------------------------------------- 風
@sheet('wind_blade', 84, 92, 16)
def wind(w, h, n):               # 地面は y=86、まん中 x=42。砂ぼこりを巻いた たつまき
    q = np.random.RandomState(6); k = 2; N = 5200; out = []; g = 86; cx = 42
    h0 = q.rand(N); ph = q.rand(N) * 6.283; rev = q.choice([1, 2, 2, 3], N); wob = q.normal(0, 1, N); br = q.uniform(.3, 1, N) * np.where(q.rand(N) < .06, 3.2, 1)
    band = np.clip(np.sin(h0 * 26 + ph * 1.0) * .8 + .5, .06, 1); br = br * band
    leaf = [(q.rand(), q.rand() * 6.283, q.choice([1, 2]), q.uniform(3, 9), q.rand() * 6) for _ in range(13)]; deb = [(q.rand() * 6.283, q.uniform(14, 34), q.uniform(0, 9)) for _ in range(150)]
    def path(hh, p, t, extra=0):
        r = 3.5 + 21 * hh ** 1.35 + 2.0 * np.sin(hh * 9 + 6.283 * t) + extra; ax = cx + np.sin(hh * 4.2 + 6.283 * t) * (2 + 4 * hh); return ax + np.cos(p) * r, g - 3 - hh * 76 + np.sin(p) * r * .24, np.sin(p)
    for f in range(n):
        F = np.zeros((h * k, w * k)); B = np.zeros_like(F)
        for s in range(9):
            t = (f + s * .16) / n; hh = (h0 + t) % 1; p = ph + rev * 6.283 * t; x, y, z = path(hh, p, t, wob * (1 + hh * 1.6)); fade = np.minimum(1, hh * 9) * np.minimum(1, (1 - hh) * 3.2)
            xi = (x * k).astype(int); yi = (y * k).astype(int); ok = (xi >= 0) & (xi < w * k) & (yi >= 0) & (yi < h * k)
            for A, sel in ((F, ok & (z > -.1)), (B, ok & (z <= -.1))): np.add.at(A, (yi[sel], xi[sel]), (br * fade)[sel])
        # 地面の砂ぼこり
        for p, r, up in deb:
            x = cx + np.cos(p + 6.283 * f / n) * r; y = g - 1 - up * .5 + np.sin(p + 6.283 * f / n) * r * .16
            if 0 <= x < w and 0 <= y < h: (F if np.sin(p + 6.283 * f / n) > 0 else B)[int(y * k), int(x * k)] += 7
        F, B = [down(blur(A, .8) * .36 + blur(A, 3) * .34, k) for A in (F, B)]
        y, x = grid(h, w); hh = np.clip((g - 3 - y) / 76, 0, 1); ax = cx + np.sin(hh * 4.2 + 6.283 * f / n) * (2 + 4 * hh); R = 3.5 + 21 * hh ** 1.35; body = np.clip(1.15 - (np.abs(x - ax) / R) ** 2, 0, 1) * (y < g - 2) * np.clip((y - 6) / 16, 0, 1)
        b = grain(np.clip(B * .55 + body * .24, 0, 1), 9); v = grain(1.2 * (1 - np.exp(-F * (.42 + .9 * hh))), 11)
        img = np.stack([b * .30, b * .40, b * .38, b * .55], -1); top = ramp(v, [(0, (0, 0, 0, 0)), (.3, (.20, .29, .27, .32)), (.6, (.48, .62, .57, .6)), (.9, (.80, .92, .86, .82)), (1.2, (1, 1, .97, .95))]); img = over(img, top)
        for hh0, p, rv, ex, ro in leaf:
            t = f / n; H = (hh0 + t) % 1; X, Y, z = path(H, p + rv * 6.283 * t, t, ex); c = np.array([.50, .40, .17, 1]) * (1 if z > 0 else .55); X, Y = int(X), int(Y); fl = np.sin(ro + f * 1.7) > 0
            for dx, dy in ((0, 0), (1, 0), (0, 1)) if fl else ((0, 0), (1, 1), (2, 1)):
                if 0 <= X + dx < w and 0 <= Y + dy < h and H < .93: img[Y + dy, X + dx] = c
        out.append(img)
    return out

# ---------------------------------------------------------------- 氷
def crystal(img, base, tip, wid, q, a=.86, k=4):
    """とがった氷の柱1本（面ごとに明るさがちがう）。img は k倍の大きさ"""
    H, W = img.shape[:2]; b, t = np.array(base, float), np.array(tip, float); d = t - b; L = np.hypot(*d) + 1e-6; d /= L; o = np.array([-d[1], d[0]])
    y, x = grid(H // k, W // k, k); X, Y = x - b[0], y - b[1]; u = (X * d[0] + Y * d[1]) / L; v = (X * o[0] + Y * o[1]) / wid
    top = q.uniform(.68, .8); hw = np.where(u < top, 1 - .18 * u / top * 0 - .12 * (1 - u / top), np.clip((1 - u) / (1 - top), 0, 1)); ins = (np.abs(v) < hw) & (u > 0) & (u < 1)
    e1, e2 = q.uniform(-.45, -.2), q.uniform(.2, .5); cap = u > top + .10 * np.sin(v * 3)
    sh = np.where(v < e1 * hw, .92, np.where(v < e2 * hw, .58, .30)); sh = np.where(cap, sh * .8 + .28, sh); fr = NZ[:H, :W]
    sh = sh + (fr - .5) * .38 + .16 * u; crack_ = np.abs(NZ2[:H, :W] - .5) < .012; sh = np.where(crack_, sh + .35, sh); edge = (np.abs(np.abs(v) - hw) < .09) | (np.abs(v - e1 * hw) < .05); sh = np.where(edge, sh + .42, sh)
    c = ramp(np.clip(sh, 0, 1.3), [(0, (.03, .10, .24, 1)), (.3, (.10, .32, .56, 1)), (.6, (.34, .66, .86, 1)), (.9, (.76, .93, 1, 1)), (1.25, (1, 1, 1, 1))]); al = a * (.72 + .28 * np.clip(sh, 0, 1)) * ins; c = c * al[..., None]; return over(img, c)
_q = np.random.RandomState(21); NZ = fbm(640, 640, 34, _q, 4); NZ2 = fbm(640, 640, 60, _q, 3)
def quant(img, n=18): a = img.copy(); a[..., :3] = np.round(a[..., :3] * n) / n; return a
@sheet('ice_spear', 60, 24, 8)
def ice_spear(w, h, n):          # 先は x=52、まん中 y=12。冷たい霧を引く
    q0 = 5; body = np.zeros((h * 4, w * 4, 4)); q = np.random.RandomState(q0); body = crystal(body, (18, 13.4), (40, 8.6), 2.0, q); body = crystal(body, (17, 10.5), (37, 15.6), 1.8, q); body = crystal(body, (13, 12.2), (53, 12), 3.1, q, .95); body = quant(down(body, 4)); nz = fbm(h, 96, 11, q, 3); out = []
    for i in range(n):
        y, x = grid(h, w); m = np.roll(nz, -int(i * 96 / n), 1)[:, :w]; g = np.clip(1 - np.abs(y - 12) / (3 + (46 - x).clip(0) * .16), 0, 1) * np.clip((46 - x) / 12, 0, 1) * np.clip(x / 26, 0, 1); v = grain(np.clip(g * (m * 2.3 - .55), 0, 1), 8)
        img = np.stack([v * .50, v * .68, v * .80, v * .5], -1); img = over(img, body); add(img, blur(body[..., 3], 3.2)[..., None] * np.array([.06, .17, .28]))
        q = np.random.RandomState(i); out.append(sparks(img, [(q.uniform(2, 44), 12 + q.normal(0, 4), np.array([.8, .95, 1]) * q.uniform(.4, 1)) for _ in range(7)]))
    return out
@sheet('ice_spear_hit', 112, 84, 14)
def ice_hit(w, h, n):            # 地面 y=78、まん中 x=56。氷の柱が つき出る
    q = np.random.RandomState(9); g = 78; cs = []
    for x, L, lean in [(-27, 20, -.75), (28, 23, .72), (-19, 34, -.5), (20, 38, .46), (-11, 50, -.24), (12, 54, .22), (-35, 11, -1), (36, 12, 1), (0, 66, .02), (-6, 28, -.3), (7, 30, .34)]: cs.append((56 + x * .55, L, lean, 2.6 + L * .075, q.randint(1000), q.uniform(0, .8)))
    out = []; nz = fbm(h, w * 2, 15, q, 4); bits = [(q.uniform(-1, 1) * 120, -q.uniform(50, 190), q.uniform(.3, .75)) for _ in range(44)]
    for i in range(n):
        T = i * .055; img = np.zeros((h * 4, w * 4, 4))
        for x, L, ln, wd, sd, dl in cs:
            z = np.clip((i + 1 - dl) / 2.4, 0, 1); z = 1 - (1 - z) ** 3
            if z > 0: d = np.array([ln, -1]) / np.hypot(ln, 1); img = crystal(img, (x, g + 2), (x + d[0] * L * z, g + 2 + d[1] * L * z), wd * (.6 + .4 * z), np.random.RandomState(sd), .84)
        img = quant(down(img, 4)); fade = np.clip((n - i) / 5, 0, 1); img *= fade
        y, x = grid(h, w); m = np.roll(nz, i * 3, 1)[:, :w]; sp = 26 + 28 * (1 - np.exp(-i / 3)); f = np.clip(1 - np.abs(x - 56) / sp, 0, 1) ** .7 * np.clip(1 - (g - y) / (13 + i), 0, 1); v = grain(np.clip(f * (m * 2.4 - .6), 0, 1) * np.clip((n - i) / 7, 0, 1), 8); img = over(img, np.stack([v * .55, v * .72, v * .82, v * .55], -1))
        add(img, blur(img[..., 3], 5)[..., None] * np.array([.05, .16, .27]) + (np.exp(-(np.hypot(x - 56, (y - g + 18)) / 24) ** 2) * (.75 if i == 0 else .3 if i == 1 else 0))[..., None] * np.array([.7, .9, 1]))
        ps = [(56 + vx * T, g - 14 + vy * T + 260 * T * T, np.array([.8, .95, 1]) * (1 - T / L)) for vx, vy, L in bits if T < L]; img = sparks(img, [p for p in ps if p[1] < g]); img[g:] = 0; out.append(img)
    return out
@sheet('ice_block', 48, 64, 2)
def ice_block(w, h, n):          # とじこめる氷のかたまり。まん中 (24, 38)、下は y=57
    out = []
    for i in range(n):
        q = np.random.RandomState(31 + i); k = 4; y, x = grid(h, w, k); pts = np.array([(q.uniform(3, 45), q.uniform(6, 58)) for _ in range(17)]); D = np.stack([np.hypot(x - a, (y - b) * .8) for a, b in pts]); o = np.sort(D, 0); idx = D.argmin(0); nrm = q.rand(17)
        ang = np.arctan2(y - 36, x - 24); P = [(a_ + q.uniform(-.25, .25), rr * q.uniform(.92, 1.08)) for a_, rr in zip(np.arange(9) * 6.283 / 9 + i * .3, (17, 18, 20, 18, 17, 18, 23, 26, 20))]; dd = np.min([rr - ((x - 24) * np.cos(a_) * 1.05 + (y - 36) * np.sin(a_) * .92) for a_, rr in P], 0); ins = (dd > 0) & (y < 57); e = np.clip(dd / 7, 0, 1)
        sh = nrm[idx] * .5 + .12 + (NZ[:h * k, :w * k] - .5) * .5 + (1 - e) ** 2 * .55 + np.where(o[1] - o[0] < .55, .45, 0) + np.clip((x + y - 34) / -60, 0, .4)
        c = ramp(np.clip(sh, 0, 1.3), [(0, (.05, .15, .32, 1)), (.35, (.16, .42, .66, 1)), (.7, (.50, .80, .95, 1)), (1.0, (.90, .98, 1, 1)), (1.3, (1, 1, 1, 1))]); al = (.30 + .36 * (1 - e) + .3 * np.clip(sh - .55, 0, 1)) * ins; img = down(c * al[..., None], k); add(img, blur(img[..., 3], 3)[..., None] * np.array([.04, .12, .2])); img[57:] = 0; out.append(quant(img))
    return out
@sheet('ice_break', 96, 80, 10)
def ice_break(w, h, n):          # 氷が くだける。まん中 (48, 46)、地面 y=66
    return shards(w, h, n, 48, 46, 66, 34, 15, 6, [(0, (.05, .16, .34, 1)), (.5, (.36, .68, .88, 1)), (1, (.95, 1, 1, 1))], (.7, .9, 1), 330)
def shards(w, h, n, cx, cy, g, cnt, spread, size, cols, flash, grav, ring=False):
    q = np.random.RandomState(12); k = 4; S = []; out = []
    for _ in range(cnt): a = q.rand() * 6.283; r = spread * q.uniform(.4, 1); m = q.randint(3, 6); S.append((np.cos(a) * r, np.sin(a) * r * 1.2, np.cos(a) * q.uniform(50, 210), np.sin(a) * q.uniform(50, 210) - 35, np.sort(q.rand(m) * 6.283), q.uniform(.45, 1, m) * size * q.uniform(.4, 1.1), q.rand() * 6, q.uniform(-14, 14)))
    dust = [(q.rand() * 6.283, q.uniform(60, 330), q.uniform(.15, .5)) for _ in range(80)]
    for i in range(n):
        T = i * .05; lay = np.zeros((h * k, w * k, 4))
        for x, y, vx, vy, an, rr, sp, om in S:
            X, Y = cx + x + vx * T * (1 - T * .5), cy + y + vy * T + grav * T * T / 2; Y = min(Y, g - 1) if g else Y; tilt = np.cos(sp + om * T * .7); p = np.stack([X + np.cos(an + sp + om * T) * rr, Y + np.sin(an + sp + om * T) * rr * (.35 + .65 * abs(tilt))], 1) * k
            im = Image.new('L', (w * k, h * k)); d = ImageDraw.Draw(im); P = [tuple(v) for v in p]; d.polygon(P, fill=255); m = np.asarray(im) / 255.; e = Image.new('L', (w * k, h * k)); ImageDraw.Draw(e).line(P + P[:1], fill=255, width=2); e = np.asarray(e) / 255.
            v = np.clip(.5 + .5 * tilt + (NZ[:h * k, :w * k] - .5) * .5, 0, 1); c = ramp(np.maximum(v, e), cols); al = np.maximum(m * (.45 + .45 * max(0, tilt)), e * .95); lay = over(lay, c * al[..., None])
        img = quant(down(lay, k)) * np.clip((n - i) / 4, 0, 1); y, x = grid(h, w); r = np.hypot(x - cx, y - cy)
        if ring: R = 16 + 50 * (1 - np.exp(-i / 3.2)); add(img, (np.exp(-((r - R) / (1.2 + i * .35)) ** 2) * .9 * (1 - i / n) ** 1.3 + np.exp(-((r - R + 5) / 6) ** 2) * .3 * (1 - i / n))[..., None] * np.array(flash))
        add(img, (np.exp(-(r / (spread * 1.3)) ** 2) * [1., .45, .15][i] if i < 3 else np.zeros_like(r))[..., None] * np.array(flash))
        img = sparks(img, [(cx + np.cos(a) * (spread * .6 + s * T * (1 - T * .8)), cy + np.sin(a) * (spread * .6 + s * T * (1 - T * .8)) + grav * T * T / 2, np.array(flash) * (1 - T / L)) for a, s, L in dust if T < L])
        if g: img[g:] = 0
        out.append(img)
    return out

# ---------------------------------------------------------------- 雷
def fork(q, a, b, rough=.24, depth=7):
    p = np.array([a, b], float)
    for i in range(depth):
        d = p[1:] - p[:-1]; L = np.hypot(d[:, 0], d[:, 1]); o = np.stack([-d[:, 1], d[:, 0]], 1); m = (p[1:] + p[:-1]) / 2 + o * (q.normal(0, rough, len(d)) * (1 if i else .6))[:, None]; r = np.empty((len(p) + len(m), 2)); r[::2] = p; r[1::2] = m; p = r
        if L.min() < 1.2: break
    return p
def bolt(w, h, q, a, b, branches, k=3, rough=.16):
    im = Image.new('F', (w * k, h * k)); d = ImageDraw.Draw(im); main = fork(q, a, b, rough); side = Image.new('F', (w * k, h * k)); ds = ImageDraw.Draw(side)
    def ln(D, p, wd, v): D.line([tuple(x * k) for x in p], fill=v, width=wd, joint='curve')
    dr = np.array(b, float) - np.array(a); LL = np.hypot(*dr); base = np.arctan2(dr[1], dr[0])
    def br(p0, ang, L, v, dep):
        e = p0 + np.array([np.cos(ang), np.sin(ang)]) * L; p = fork(q, p0, e, .2)
        for j in range(len(p) - 1): ds.line([tuple(p[j] * k), tuple(p[j + 1] * k)], fill=v * (1 - .75 * j / len(p)), width=2 if dep == 0 else 1)
        if dep < 2:
            for _ in range(2): br(p[int(len(p) * q.uniform(.2, .8))], ang + q.uniform(-.8, .8), L * q.uniform(.35, .55), v * .6, dep + 1)
    for i in range(branches): br(main[int(len(main) * q.uniform(.08, .8))], base + q.choice([-1, 1]) * q.uniform(.35, .95), LL * q.uniform(.15, .36), .8, 0)
    ln(d, main, k + 3, 1.); return down(np.asarray(im), k), down(np.asarray(side), k)
def plasma(m, s, e):
    core = np.clip(m * 1.6 + s * .9, 0, 1.2) * min(1, e * 1.3); g1 = blur(m, 1.6) * 1.5 + blur(s, 1.2) * .8; g2 = blur(m, 6) * 2.4 + blur(s, 4) * .6; g3 = blur(m, 16) * 2.6
    c = core[..., None] * np.array([1, .98, 1]) + g1[..., None] * np.array([.62, .52, 1.]) * e + g2[..., None] * np.array([.26, .20, .72]) * e + g3[..., None] * np.array([.12, .10, .34]) * e; return np.concatenate([c, np.clip(core * .9, 0, 1)[..., None]], -1)
@sheet('thunder', 128, 200, 14)
def thunder(w, h, n):            # 落ちる所 (64, 182)。前半7コマ・後半7コマで 別の形
    out = []; g = 182
    for sd in (4, 17):
        q = np.random.RandomState(sd); m, s = bolt(w, h, q, (50 + sd, -6), (64, g), 7); m2, s2 = bolt(w, h, q, (50 + sd, -6), (64, g), 3); sm = fbm(h, w, 18, q, 4)
        sp = [(q.uniform(-1, 1) * 260, -q.uniform(40, 260), q.uniform(.1, .4)) for _ in range(46)]; ar = [bolt(w, h, q, (64, g - 1), (64 + dx, g - 1 - q.uniform(0, 10)), 2, 3, .3)[0] for dx in (-38, 34, -22, 25)]
        for i, e in enumerate((1.25, .9, .35, 1.05, .5, .22, .08)):
            M, S = (m, s) if i < 3 else (m2, s2 * .5); img = plasma(M * min(1, e * 1.4), S * min(1, e) * (1 if i != 2 else .4), e); y, x = grid(h, w); T = i * .055
            fl = np.exp(-(np.hypot((x - 64) / 1.9, y - g + 2) / (13 + i)) ** 2) * e; add(img, fl[..., None] * np.array([.95, .88, 1]))
            if i < 5: img = np.maximum(img, plasma(ar[i % 4] * .7 + ar[(i + 1) % 4] * .5, S * 0, .5 * min(1, e + .2)))
            f = np.exp(-(np.hypot((x - 64) / (18 + i * 5), (y - g + 6 + i * 2) / (6 + i * 2.6))) ** 2) * np.clip(sm * 2.2 - .5, 0, 1) * min(1, i / 2) * .6; v = grain(f, 8); img = over(np.stack([v * .22, v * .2, v * .28, v], -1), img)
            img = sparks(img, [p for p in [(64 + vx * T, g - 3 + vy * T + 600 * T * T, np.array([1, .95, .8]) * (1 - T / L)) for vx, vy, L in sp if T < L] if p[1] < g]); img[g + 3:] = 0; out.append(img)
    return out
@sheet('thunder_link', 96, 40, 8)
def link(w, h, n):               # 左(4,20)から右(92,20)へ。長さに合わせて のばして使う
    out = []
    for i in range(n): q = np.random.RandomState(60 + i); m, s = bolt(w, h, q, (4, 20), (92, 20), 3, 3, .13); out.append(plasma(m * .85, s * .8, .8))
    return out

# ---------------------------------------------------------------- 光・いやし・バリア・となえた瞬間
GOLD = np.array([1, .72, .26])
@sheet('light_blade', 80, 64, 12)
def light_blade(w, h, n):        # 三日月の先は x=60、まん中 y=32。光のすじを引く
    k = 2; q = np.random.RandomState(2); out = []; y, x = grid(h, w, k); nz = fbm(h * k, 256, 26, q, 4); st = np.repeat(noise(h * k, 1, 3, q), 1, 1) if False else noise(h * k, 64, 3, q)[:, :1]
    cx, R = 30., 30.; r = np.hypot(x - cx, y - 32); an = np.abs(np.arctan2(y - 32, x - cx)); tap = np.clip(1 - an / 1.12, 0, 1) ** .7; d = r - R
    for i in range(n):
        m = np.roll(nz, -int(i * 256 / n), 1)[:, :w * k]; edge = np.where(d > 0, np.exp(-(d / .9) ** 2), np.exp(d / (1.2 + 7 * tap))) * tap * (x > cx); trail = np.clip(1 - (R - r) / 30, 0, 1) ** 1.6 * (d < 0) * (x > 6) * np.exp(-((y - 32) / 17) ** 4) * np.clip(m * 2.6 - .85 + (st - .5) * .8, 0, 1) * np.clip((x - 4) / 24, 0, 1)
        core = np.exp(-(d / 1.15) ** 2) * tap * (x > cx); e, t, c = down(edge, k), down(trail, k), down(core, k); v = grain(np.clip(e * .75 + t * .6, 0, 1.2), 12)
        img = np.zeros((h, w, 4)); add(img, v[..., None] * np.array([1, .76, .32]) + np.clip(c * 1.3, 0, 1)[..., None] * np.array([.7, .75, .85]) + blur(c, 4)[..., None] * GOLD * .9 + blur(c, 9)[..., None] * GOLD * .8); img[..., 3] = np.clip(c * .9 + v * .35, 0, 1)
        q2 = np.random.RandomState(i % 6); out.append(sparks(img, [(q2.uniform(2, 50), 32 + q2.normal(0, 13), np.array([1, .9, .55]) * q2.uniform(.4, 1)) for _ in range(10)]))
    return out
@sheet('light_blade_hit', 112, 112, 12)
def light_hit(w, h, n):          # まん中 (56, 56)。光がはじけて、すじが のびる
    q = np.random.RandomState(3); y, x = grid(h, w); X, Y = x - 56, y - 56; r = np.hypot(X, Y) + .01; an = np.arctan2(Y, X); ray = np.interp((an + np.pi) / 6.2832 * 180, np.arange(181), np.append(p := q.rand(180) ** 3.2, p[0])); out = []; ds = [(q.rand() * 6.283, q.uniform(40, 210), q.uniform(.2, .6)) for _ in range(54)]
    for i in range(n):
        f = i / n; e = (1 - f) ** 1.7; L = 20 + 42 * (1 - np.exp(-i / 2.2)); g = np.exp(-(r / (9 + 9 * f)) ** 2) * 1.5 * e; rays = ray * np.clip(1 - r / L, 0, 1) ** 1.2 * np.clip(r / 5 - i * .55, 0, 1) * 1.2 * e
        fl = (np.exp(-np.abs(X) / (1.3 * e + .25)) * np.exp(-(Y / (30 * e + 8)) ** 2) + np.exp(-np.abs(Y) / (1.0 * e + .2)) * np.exp(-(X / (17 * e + 5)) ** 2) * .8) * e * 1.3; halo = np.exp(-((r - L * .72) / (2.2 + 3 * f)) ** 2) * .16 * e
        v = grain(np.clip(rays + halo + g * .4, 0, 1.3), 12); img = np.zeros((h, w, 4)); add(img, v[..., None] * np.array([1, .78, .36]) + (g[..., None] + fl[..., None]) * np.array([1, .93, .72]) + (np.exp(-r / 22) * .5 * e)[..., None] * GOLD); img[..., 3] = np.clip(g * .7 + fl * .7, 0, 1); T = i * .042
        out.append(sparks(img, [(56 + np.cos(a) * s * T * (1 - T), 56 + np.sin(a) * s * T * (1 - T) - 14 * T, np.array([1, .88, .5]) * (1 - T / Q)) for a, s, Q in ds if T < Q]))
    return out
@sheet('light_mark', 32, 32, 12)
def light_mark(w, h, n):
    y, x = grid(h, w); X, Y = x - 16, y - 16; r = np.hypot(X, Y); out = []
    for i in range(n):
        p = .85 + .15 * np.sin(i / n * 6.283); fl = np.exp(-np.abs(X) / .8) * np.exp(-(Y / (7.5 * p)) ** 2) + np.exp(-np.abs(Y) / .7) * np.exp(-(X / (4.8 * p)) ** 2) * .8; g = np.exp(-(r / 2.6) ** 2); img = np.zeros((h, w, 4)); add(img, (fl + g)[..., None] * np.array([1, .93, .7]) + (np.exp(-r / 5) * .55 * p)[..., None] * GOLD * np.clip(1.6 - r / 10, 0, 1)[..., None]); img[..., 3] = np.clip((fl + g) * .8, 0, 1); a = i / n * 6.283
        out.append(sparks(img, [(16 + np.cos(a + j * 2.09) * 9, 16 + np.sin(a + j * 2.09) * 3.4, np.array([1, .85, .45])) for j in range(3)]))
    return out
@sheet('heal', 80, 100, 16)
def heal(w, h, n):               # 地面のまん中 (40, 90)。木もれ日のような光と、のぼる光のつぶ
    q = np.random.RandomState(14); y, x = grid(h, w); out = []; a1 = noise(1, 160, 9, q)[0]; a2 = noise(1, 160, 5, q)[0]; caus = fbm(64, 160, 13, q, 3); mo = [(q.uniform(-22, 22), q.rand(), q.uniform(1, 4), q.rand() * 6, q.choice([0, 0, 1])) for _ in range(34)]
    for i in range(n):
        t = i / n; wd = 25 - (90 - y) * .07; u = (x - 40) / wd; sway = np.sin(6.283 * t) * 5; s1 = np.interp(((x + (90 - y) * .10) * 2 + sway) % 160, np.arange(160), a1); s2 = np.interp(((x + (90 - y) * .06) * 2 - sway * 1.4 + 40) % 160, np.arange(160), a2)
        sh = np.clip(s1 * s2 * 3.4 - .45, 0, 1) * np.clip(1 - u * u, 0, 1) * np.clip((y - 4) / 70, 0, 1) ** 1.1 * (y < 90); b = np.clip(1 - u * u, 0, 1) * np.clip((y - 10) / 80, 0, 1) ** 2 * .20 * (y < 90)
        e = np.hypot((x - 40) / 28, (y - 90) / 7.5); C = caus[(np.clip((y - 80) * 3, 0, 63)).astype(int), ((x * 2 + 160 * t) % 160).astype(int)] * caus[::-1][(np.clip((y - 80) * 3, 0, 63)).astype(int), ((x * 2 - 160 * t) % 160).astype(int)]; pool = np.clip(1 - e, 0, 1) ** .6 * (.22 + np.clip(C * 4 - .8, 0, 1) * .8) + np.exp(-((e - .93) / .07) ** 2) * .5
        v = grain(np.clip(sh * .55 + b, 0, 1), 11); img = np.zeros((h, w, 4)); add(img, v[..., None] * np.array([.62, .95, .50]) + pool[..., None] * np.array([.50, 1, .45]) + (np.clip(1 - e, 0, 1) ** 2 * .3)[..., None] * np.array([1, .95, .6])); img[..., 3] = np.clip(v * .15 + pool * .35, 0, 1)
        for mx, p, s, ph, big in mo:
            c = (p + t) % 1; X = 40 + mx * (1 - .25 * c) + np.sin(ph + 6.283 * t) * s; Y = 90 - c * 84; g = np.exp(-(((x - X) ** 2 + (y - Y) ** 2) / (3.2 if big else 1.1))) * np.sin(np.pi * c) ** .7; add(img, g[..., None] * np.array([.95, 1, .65]) + (np.exp(-np.hypot(x - X, y - Y) / 2.6) * .22 * np.sin(np.pi * c))[..., None] * np.array([.4, .9, .3]))
        out.append(img)
    return out
@sheet('barrier', 72, 84, 16)
def barrier(w, h, n):            # まん中 (36, 42)。うすいガラスの玉。ふちだけ光り、六角の模様が流れる
    k = 3; y, x = grid(h, w, k); X, Y = (x - 36) / 27, (y - 42) / 34; r = np.hypot(X, Y); ins = r < 1; z = np.sqrt(np.clip(1 - r * r, 0, 1)); lon = np.arctan2(X, z + .05); lat = np.arcsin(np.clip(Y, -1, 1)); q = np.random.RandomState(8); nz = fbm(128, 256, 40, q, 4); out = []
    a, b = lon * 4.2, lat * 4.2; best = np.full(a.shape, 9.); sec = best.copy()      # 六角の境目までの遠さ
    for o in (0, .5):
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                cx = np.round(a - o) + o + dx; cy = (np.round(b / 1.732 - o) + o + dy) * 1.732; d = np.hypot(a - cx, b - cy); m = d < best; sec = np.where(m, best, np.minimum(sec, np.where(d > best + 1e-9, d, 9))); best = np.where(m, d, best)
    hexl = np.exp(-((sec - best) / .085) ** 2)
    for i in range(n):
        t = i / n; f = nz[(np.clip((lat + 1.6) / 3.2 * 127, 0, 127)).astype(int), ((lon + 1.6) / 3.2 * 150 + 256 * t).astype(int) % 256]; wave_ = np.clip(f * 2.8 - 1.0, 0, 1); fres = (1 - z) ** 3.2 * ins; sweep = np.exp(-((Y + 1.5 - 3 * ((t * 1) % 1)) / .28) ** 2)
        hi = np.exp(-(((X + .45) * 2.6 + (Y + .5) * 1.5) ** 2 * 3 + ((Y + .5) * 1.7 - (X + .45) * 1.6) ** 2 * .9) * 1.6) + np.exp(-(((X - .5) / .12) ** 2 + ((Y - .55) / .1) ** 2)) * .5; rim = np.exp(-((r - .975) / .022) ** 2)
        v = fres * (.55 + .5 * wave_) + hexl * ins * (.05 + .42 * wave_ * (.4 + (1 - z)) + .30 * sweep) + .015 * ins; g = grain(np.clip(down(v, k), 0, 1.2), 14); W_ = down(rim * (.55 + .45 * wave_) + hi * ins * .6, k); y1, x1 = grid(h, w); out_g = np.exp(-np.clip(np.hypot((x1 - 36) / 27, (y1 - 42) / 34) - 1, 0, 9) * 16) * .22 * (np.hypot((x1 - 36) / 27, (y1 - 42) / 34) > .97)
        img = np.zeros((h, w, 4)); add(img, g[..., None] * np.array([.30, .68, 1.]) + W_[..., None] * np.array([.80, .95, 1]) + out_g[..., None] * np.array([.10, .32, .75])); img[..., 3] = np.clip(g * .30 + W_ * .5 + down(ins * .04, k), 0, 1); img[..., :3] *= 1; out.append(img)
    return out
@sheet('barrier_hit', 144, 144, 11)
def barrier_hit(w, h, n): return shards(w, h, n, 72, 72, 0, 46, 27, 8, [(0, (.05, .20, .48, 1)), (.5, (.28, .62, .95, 1)), (1, (.95, 1, 1, 1))], (.55, .85, 1), 260, True)
@sheet('circle', 72, 60, 12)
def circle(w, h, n):             # 地面のまん中 (36, 50)。白黒で作り、色は魔法ごとに付ける。光が足もとから わき上がる
    a = Air(w, h, 2, 20, 11); q = a.rs; out = []; g = 50; y, x = grid(h, w); e = np.hypot((x - 36) / 27, (y - g) / 7); ps = [(q.rand() * 6.283, q.uniform(8, 24), q.uniform(25, 75), q.uniform(0, .2)) for _ in range(34)]
    for i in range(n):
        for j in range(3):
            tm = (i * 3 + j) / (n * 3); R = 6 + 18 * (1 - (1 - tm) ** 3); f = np.exp(-((np.abs(a.x - 36) - R) / 3) ** 2) * np.exp(-((a.y - g + 1) / 2) ** 2) * (tm < .6); a.t = np.maximum(a.t, f * (.4 + .8 * noise(a.H, a.W, 9, q))); a.step(.016, 330, 22, 4.2, 1, floor=g)
        F = 1 - i / n; R = .25 + .75 * (1 - (i / n - 1) ** 2 if 0 else 1 - F ** 3); v = np.clip(a.view(a.t), 0, 1) * .8 + np.exp(-(e / .8) ** 2) * .55 * F ** 1.2 + np.exp(-((e - R) / .10) ** 2) * .65 * F; v = grain(np.clip(v, 0, 1), 11); img = np.stack([v, v, v, v * .25], -1); T = i * .05
        out.append(sparks(img, [(36 + np.cos(A) * r * (1 - .3 * T), g + np.sin(A) * r * .25 - s * max(0, T - d), np.ones(3) * F) for A, r, s, d in ps if T >= d]))
    return out

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for name in sys.argv[1:] or SHEETS:
        w, h, n, f = SHEETS[name]; fr = f(w, h, n); w, h = fr[0].shape[1], fr[0].shape[0]; assert len(fr) == n, name; cols = 8; rows = (n + cols - 1) // cols; im = np.zeros((h * rows, w * min(n, cols), 4))
        for i, a in enumerate(fr): im[i // cols * h:(i // cols + 1) * h, i % cols * w:(i % cols + 1) * w] = a
        im = np.clip(im, 0, 1); im[..., :3][im[..., :3].max(-1) < .02] = 0; im = np.round(im * 255); lit = im[..., :3].max(-1) > 0; im[..., 3] = np.where(lit, np.maximum(im[..., 3], 1), im[..., 3])
        Image.fromarray(im.astype(np.uint8), 'RGBA').save(os.path.join(OUT, name + '.png'), optimize=True); print(name, w, h, n)
