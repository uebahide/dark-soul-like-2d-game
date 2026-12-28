# ワールド選びの画面の見本（480×270）。案A：夜空に浮かぶ小さな世界／案B：古い海図
from PIL import Image, ImageDraw, ImageFont
import random, math
F = ImageFont.truetype('/root/dark-castle-game/assets/fonts/DotGothic16-Japanese.ttf', 16)
W, H = 480, 270
FL = ImageFont.truetype('/root/dark-castle-game/assets/fonts/DotGothic16-Latin.ttf', 16)
def text(d, xy, s, c, anchor='la', shadow=True):
    # 英数字は Latin のフォント、ほかは日本語のフォントで、1文字ずつ描く
    x, y = xy
    w = sum(d.textlength(ch, font=FL if ord(ch) < 128 else F) for ch in s)
    if anchor[0] == 'm': x -= w / 2
    if anchor[0] == 'r': x -= w
    if anchor[1] == 'm': y -= 9
    for ch in s:
        f = FL if ord(ch) < 128 else F
        if shadow: d.text((x + 1, y + 1), ch, font=f, fill=(0, 0, 0))
        d.text((x, y), ch, font=f, fill=c); x += d.textlength(ch, font=f)
def castle(d, cx, cy, dim=False):
    k = (lambda c: tuple(v // 3 for v in c)) if dim else (lambda c: c)
    d.ellipse((cx - 34, cy + 8, cx + 34, cy + 24), fill=k((44, 40, 56)))
    d.polygon([(cx - 34, cy + 16), (cx + 34, cy + 16), (cx + 14, cy + 40), (cx - 6, cy + 46), (cx - 20, cy + 34)], fill=k((30, 27, 40)))
    d.ellipse((cx - 32, cy + 6, cx + 32, cy + 18), fill=k((52, 78, 60)))
    for x, h, w in [(-20, 22, 8), (-6, 34, 12), (12, 26, 9)]:
        d.rectangle((cx + x, cy + 12 - h, cx + x + w, cy + 12), fill=k((92, 96, 118)))
        d.rectangle((cx + x, cy + 12 - h, cx + x + 2, cy + 12), fill=k((60, 62, 82)))
        d.polygon([(cx + x - 2, cy + 12 - h), (cx + x + w + 2, cy + 12 - h), (cx + x + w / 2, cy - h)], fill=k((150, 50, 56)))
        d.rectangle((cx + x + w // 2 - 1, cy + 4 - h + 12, cx + x + w // 2, cy + 8 - h + 12), fill=k((255, 200, 90)))
    for x in (-28, 24): d.polygon([(cx + x, cy + 12), (cx + x + 4, cy), (cx + x + 8, cy + 12)], fill=k((30, 50, 40)))
def sea(d, cx, cy, dim=False):
    k = (lambda c: tuple(v // 3 for v in c)) if dim else (lambda c: c)
    d.ellipse((cx - 36, cy - 26, cx + 36, cy + 40), fill=k((16, 44, 78)))
    d.pieslice((cx - 36, cy - 26, cx + 36, cy + 40), 180, 360, fill=k((30, 84, 130)))
    d.rectangle((cx - 36, cy + 6, cx + 36, cy + 8), fill=k((120, 200, 230)))
    d.polygon([(cx - 24, cy + 5), (cx - 4, cy + 5), (cx - 8, cy + 12), (cx - 20, cy + 12)], fill=k((110, 70, 44)))   # 難破船
    d.line((cx - 14, cy + 5, cx - 10, cy - 14), fill=k((110, 70, 44)), width=2); d.polygon([(cx - 10, cy - 14), (cx, cy - 6), (cx - 11, cy - 2)], fill=k((210, 200, 180)))
    for x, h in [(4, 14), (12, 20), (22, 12)]:                                                                    # 沈んだ都
        d.rectangle((cx + x, cy + 34 - h, cx + x + 6, cy + 34), fill=k((70, 120, 130)))
        d.polygon([(cx + x - 1, cy + 34 - h), (cx + x + 7, cy + 34 - h), (cx + x + 3, cy + 28 - h)], fill=k((100, 170, 170)))
    for x, y in [(-18, 24), (-10, 30), (-22, 32)]: d.line((cx + x, cy + y + 6, cx + x, cy + y), fill=k((230, 110, 130)), width=2)  # さんご
    for x, y in [(-2, 18), (20, 14), (-14, 20)]: d.point((cx + x, cy + y), fill=k((200, 240, 255)))
def unknown(d, cx, cy):
    d.ellipse((cx - 30, cy - 20, cx + 30, cy + 36), fill=(22, 20, 30), outline=(50, 46, 66))
    text(d, (cx, cy + 8), '？', (90, 84, 110), 'mm')
def cursor(d, cx, cy, t=0):
    g = (255, 214, 110)
    d.polygon([(cx - 6, cy - 46), (cx + 6, cy - 46), (cx, cy - 38)], fill=g)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = cx + sx * 44, cy + 10 + sy * 42
            d.line((x, y, x - sx * 8, y), fill=g, width=2); d.line((x, y, x, y - sy * 8), fill=g, width=2)
def dotted(d, a, b, c, n=14):
    for i in range(1, n):
        x = a[0] + (b[0] - a[0]) * i / n; y = a[1] + (b[1] - a[1]) * i / n + math.sin(i / n * math.pi) * -8
        d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=c)
def panel(d, name, lines, hint):
    d.rectangle((0, 190, W, H), fill=(10, 9, 16)); d.line((0, 190, W, 190), fill=(120, 100, 60))
    text(d, (14, 194), name, (255, 214, 110))
    for i, l in enumerate(lines): text(d, (14, 213 + i * 18), l, (200, 200, 212))
    text(d, (W - 10, 250), hint, (140, 138, 158), 'ra')

# ---- 案A：夜空に浮かぶ小さな世界 ----
random.seed(3); im = Image.new('RGB', (W, H), (12, 11, 22)); d = ImageDraw.Draw(im)
for y in range(196): d.line((0, y, W, y), fill=(12 + y // 14, 11 + y // 18, 22 + y // 7))
for _ in range(90): d.point((random.randrange(W), random.randrange(190)), fill=random.choice([(90, 90, 120), (170, 170, 200), (255, 255, 255)]))
text(d, (W // 2, 8), '行き先を選ぶ', (230, 226, 240), 'ma')
P = [(90, 92), (240, 92), (390, 92)]
dotted(d, (P[0][0] + 40, 104), (P[1][0] - 42, 104), (255, 214, 110)); dotted(d, (P[1][0] + 42, 104), (P[2][0] - 36, 104), (70, 66, 90))
castle(d, *P[0]); sea(d, *P[1]); unknown(d, *P[2]); cursor(d, *P[1])
for (x, y), s, c in zip(P, ['暗いお城', '沈んだ海の都', '？？？'], [(170, 168, 186), (255, 214, 110), (90, 84, 110)]): text(d, (x, 152), s, c, 'ma')
text(d, (P[0][0], 169), 'クリア', (120, 200, 140), 'ma')
panel(d, '第2ワールド　沈んだ海の都', ['のろいで海の底に沈んだ、古い都', 'ボス 2/6　　休んだ場所：さんごの洞くつ'], '左右：選ぶ　E：行く　D：もどる')
im.resize((W * 3, H * 3), Image.NEAREST).save('/mnt/project-files/game-ds/mock-worldmap-a.png')

# ---- 案B：古い海図 ----
random.seed(5); im = Image.new('RGB', (W, H), (196, 170, 122)); d = ImageDraw.Draw(im)
for _ in range(900):
    x, y = random.randrange(W), random.randrange(196); v = random.randrange(-14, 10); d.point((x, y), fill=(196 + v, 170 + v, 122 + v))
d.rectangle((6, 6, W - 7, 183), outline=(110, 80, 46)); d.rectangle((9, 9, W - 10, 180), outline=(150, 118, 74))
for i in range(5):                                                       # 波のしるし
    for x in range(30 + i * 37 % 60, W - 30, 90):
        y = 40 + i * 32; d.arc((x, y, x + 10, y + 6), 180, 360, fill=(140, 112, 76)); d.arc((x + 10, y, x + 20, y + 6), 180, 360, fill=(140, 112, 76))
d.ellipse((414, 22, 450, 58), outline=(110, 80, 46)); d.polygon([(432, 18), (436, 40), (432, 62), (428, 40)], fill=(150, 60, 50)); 
Q = [(96, 70), (236, 96), (372, 78)]
def route(a, b, c):
    n = 16
    for i in range(n + 1):
        t = i / n; x = a[0] + (b[0] - a[0]) * t; y = a[1] + (b[1] - a[1]) * t + math.sin(t * math.pi) * 14
        if i % 2 == 0: d.rectangle((x - 1, y - 1, x + 2, y + 1), fill=c)
route((Q[0][0] + 36, Q[0][1] + 20), (Q[1][0] - 40, Q[1][1] + 4), (150, 50, 44)); route((Q[1][0] + 40, Q[1][1]), (Q[2][0] - 30, Q[2][1] + 10), (150, 128, 90))
for q in Q[:2]: d.ellipse((q[0] - 42, q[1] - 34, q[0] + 42, q[1] + 48), fill=(212, 190, 144), outline=(110, 80, 46))
castle(d, Q[0][0], Q[0][1] - 4); sea(d, Q[1][0], Q[1][1])
d.ellipse((Q[2][0] - 30, Q[2][1] - 22, Q[2][0] + 30, Q[2][1] + 38), outline=(130, 100, 64)); text(d, (Q[2][0], Q[2][1] + 8), '？', (130, 100, 64), 'mm')
x, y = Q[1][0], Q[1][1] - 44                                               # 選んでいるしるし（赤い旗）
d.line((x, y, x, y + 14), fill=(70, 40, 30), width=2); d.polygon([(x + 1, y), (x + 13, y + 4), (x + 1, y + 8)], fill=(190, 50, 44))
d.ellipse((Q[1][0] - 46, Q[1][1] - 38, Q[1][0] + 46, Q[1][1] + 52), outline=(190, 50, 44), width=2)
for (qx, qy), s, c in zip(Q, ['暗いお城', '沈んだ海の都', '？？？'], [(90, 64, 40), (150, 40, 36), (130, 100, 64)]):
    text(d, (qx, qy + 54), s, c, 'ma', False)
text(d, (Q[0][0], Q[0][1] + 70), 'クリア', (40, 120, 60), 'ma', False)
panel(d, '第2ワールド　沈んだ海の都', ['のろいで海の底に沈んだ、古い都', 'ボス 2/6　　休んだ場所：さんごの洞くつ'], '左右：選ぶ　E：行く　D：もどる')
im.resize((W * 3, H * 3), Image.NEAREST).save('/mnt/project-files/game-ds/mock-worldmap-b.png')
