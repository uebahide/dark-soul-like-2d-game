# 怨骨のいばら（2個めの かがり火の先を ふさぐ壁）。太い枯れいばらが からみあい、古い骨が まきこまれている。
#   python thorn.py → out_thorn.png（1枚。192×288、足もと＝下から 14 ドット）
import math, random
import numpy as np
import anims, knight as K
V, norm = K.V, K.norm
import bpy
anims.W, anims.H = 192, 288
K.reset(); K.mats(); K.use('tool')
K.mat('bark', (.20, .125, .085), 0, .75, .8, scale=11); K.mat('bark2', (.11, .075, .07), 0, .8, .8, scale=9); K.mat('thorn', (.62, .46, .30), 0, .5, .2)
K.mat('bone', (.80, .73, .58), 0, .55, .35, scale=14); K.mat('hole', (.015, .01, .012), 0, 1); K.mat('soil', (.13, .08, .05), 0, .95, .9, scale=7); K.mat('ember', (.9, .25, .08), 0, .6, emit=2.5)
K.scene(192, 288, 288 / anims.PX, 56, cz=288 / anims.PX / 2 - 14 / anims.PX); r = bpy.context.scene.render; r.threads_mode = 'FIXED'; r.threads = 4
random.seed(7); rng = np.random.default_rng(7); N = [0]


def add(vf, m): N[0] += 1; K.obj('o%d' % N[0], vf[0], vf[1], m)


def vine(pts, r0, r1, m, thorns=True):
    """なめらかな くねった枝。とげつき"""
    pts = [np.asarray(p, float) for p in pts]; out = []
    for i in range(len(pts) - 1):
        p0, p1, p2, p3 = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for k in range(7):
            t = k / 7; out.append(.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1]); n = len(out); rs = [(r0 + (r1 - r0) * i / (n - 1)) * (1 + .13 * math.sin(i * 1.9 + r0 * 90)) for i in range(n)]; rs[-1] *= .2
    add(K.tube(out, rs, 9), m)
    if thorns:
        for i in range(2, n - 2, 2):
            tn = norm(out[i + 1] - out[i - 1]); a = rng.uniform(0, 6.28); F = K.frame(tn, V(.3, 1, .2)); d = norm(F @ V(math.cos(a), math.sin(a), .35)); L = rs[i] * 1.5 + .07
            add(K.tube([out[i] + d * rs[i] * .7, out[i] + d * (rs[i] + L * .45), out[i] + d * (rs[i] + L) + tn * .02], [.030, .018, .001], 6), 'thorn')


def bone(a, b, r):
    a, b = np.asarray(a, float), np.asarray(b, float); d = norm(b - a); L = np.linalg.norm(b - a)
    add(K.tube([a, a + d * .05, a + d * .12, a + d * L * .5, b - d * .12, b - d * .05, b], [r * .9, r * 1.9, r * 1.1, r * .9, r * 1.1, r * 1.9, r * .9], 9), 'bone')


def skull(c, s, yaw):
    R = K.Rz(yaw) @ K.Ry(8); c = np.asarray(c, float)
    def ball(p, q, m, k=12):
        vs = [c + R @ (np.array(p) * s + np.array([math.sin(i * math.pi / k) * math.cos(j * 2 * math.pi / k) * q[0], math.sin(i * math.pi / k) * math.sin(j * 2 * math.pi / k) * q[1], math.cos(i * math.pi / k) * q[2]]) * s) for i in range(k + 1) for j in range(k)]
        add((vs, [(i * k + j, (i + 1) * k + j, (i + 1) * k + (j + 1) % k, i * k + (j + 1) % k) for i in range(k) for j in range(k)]), m)
    ball((0, 0, .1), (.50, .44, .46), 'bone'); ball((.26, 0, -.22), (.30, .28, .28), 'bone'); ball((.47, -.18, .02), (.10, .13, .13), 'hole'); ball((.47, .18, .02), (.10, .13, .13), 'hole'); ball((.53, 0, -.14), (.06, .05, .08), 'hole')
    for k in range(-2, 3): ball((.50 - abs(k) * .03, k * .075, -.38), (.05, .035, .08), 'bone', 6)


# 土のもり上がり
vs, fs = [], []
for i in range(25):
    for j in range(9):
        x = -1.5 + 3 * i / 24; y = -.6 + 1.2 * j / 8; vs.append(V(x, y, -.10 + .34 * math.exp(-(x / .85) ** 2 - (y / .5) ** 2) + .05 * math.sin(x * 9 + y * 7)))
add((vs, [(i * 9 + j, (i + 1) * 9 + j, (i + 1) * 9 + j + 1, i * 9 + j + 1) for i in range(24) for j in range(8)]), 'soil')
# 太い幹 → からみあう枝 → 細い つる
for k in range(7):
    x = -.75 + k * .25; h = 5.0 + .5 * math.sin(k * 2.1); s = (-1) ** k
    vine([(x * 1.15, rng.uniform(-.25, .25), -.15)] + [(x * .9 + s * .34 * math.sin(z * 1.5 + k), .28 * math.cos(z * 1.3 + k * 2), z * h / 5) for z in (.7, 1.4, 2.1, 2.8, 3.5, 4.2)] + [(x * .7 - s * .5, .1, h)], .135, .045, 'bark' if k % 2 else 'bark2')
for k in range(9):
    z = .5 + k * .50; s = (-1) ** k
    vine([(-s * .95, rng.uniform(-.3, .1), z - .35), (-s * .55, -.34, z), (0, -.38, z + .22), (s * .5, -.30, z + .30), (s * .95, rng.uniform(-.1, .2), z + .62), (s * 1.15, .05, z + .45)], .085, .028, 'bark2' if k % 3 else 'bark')
for k in range(8):
    s = 1 if k % 2 else -1; z = .3 + k * .55
    vine([(s * .7, -.1, z), (s * 1.05, -.15, z + .28), (s * 1.28, -.1, z + .15), (s * 1.34, -.1, z - .12)], .045, .012, 'bark')
skull((.10, -.52, 2.55), .46, -70); skull((-.52, -.50, .95), .36, -115); skull((.52, -.46, 4.0), .33, -50)
bone((-.75, -.48, 1.95), (.05, -.56, 1.72), .040); bone((.20, -.52, 1.25), (.85, -.46, 1.62), .042); bone((-.60, -.50, 3.05), (-.25, -.54, 3.65), .038); bone((.45, -.5, 3.1), (.82, -.46, 2.55), .036); bone((-.2, -.5, .35), (.55, -.5, .18), .042); bone((-.75, -.4, 4.15), (-.1, -.5, 4.4), .034)
for k in range(5):      # 肋骨
    z = 3.25 + k * .13; add(K.tube([V(-.02 + .34 * math.cos(a), -.46 - .14 * math.sin(a), z - .10 * math.sin(a)) for a in np.linspace(-.3, 2.6, 9)], [.022] * 8 + [.006], 6), 'bone')
r.filepath = '/tmp/thorn_raw.png'; bpy.ops.render.render(write_still=True)
anims.fin('/tmp/thorn_raw.png').save(anims.HERE + '/out_thorn.png')
