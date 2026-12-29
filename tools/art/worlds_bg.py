# 第2・第3ワールドの景色（地面のタイルと、3枚重ねの背景）を描く。  python3 tools/art/worlds_bg.py
# タイルと空の描き方は themes.py の関数（tiles・sky・layer・tree）を借りている。
# 背景は 遠くの空（sky）・遠景（far）・近景（near）の3枚。far と near は影絵で、すきまは透明。
import os, math, random
here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, 'themes.py')).read().split('# ================= 森')[0]
g = {}; exec(src, g)
tiles, sky, layer, tree, mul, Image, ImageDraw, ImageFilter, A = [g[k] for k in ['tiles', 'sky', 'layer', 'tree', 'mul', 'Image', 'ImageDraw', 'ImageFilter', 'A']]
A = os.path.join(here, '..', '..', 'assets', ''); g['A'] = A
W, H = 480, 270

def rays(col, n=5, alpha=34):
    """上からさしこむ光のすじ（海の中・木もれ日）"""
    def ex(img, d):
        a = Image.new('RGBA', (W, H), (0, 0, 0, 0)); da = ImageDraw.Draw(a)
        for k in range(n):
            x = 40 + k * (W // n) + random.randint(-20, 20); w = random.randint(14, 40)
            da.polygon([(x, 0), (x + w, 0), (x + w - 90, H), (x - 110, H)], col + (alpha,))
        a = a.filter(ImageFilter.GaussianBlur(5)); img.paste(Image.alpha_composite(img.convert('RGBA'), a).convert('RGB'))
    return ex
def glow(col, box, amt=150, blur=40):
    def ex(img, d):
        m = Image.new('L', (W, H), 0); ImageDraw.Draw(m).ellipse(box, amt); m = m.filter(ImageFilter.GaussianBlur(blur)); img.paste(Image.composite(Image.new('RGB', (W, H), col), img, m))
    return ex
def both(*fs):
    def ex(img, d):
        for f in fs: f(img, d)
    return ex
def kelp(d, x, h, col, w=3):
    pts = [(x + math.sin(y * .05 + x) * 6, H - y) for y in range(0, h, 6)]
    d.line(pts, col, w)
    for k, p in enumerate(pts[2::3]): d.ellipse([p[0] - 5 + (k % 2) * 6, p[1] - 3, p[0] + 1 + (k % 2) * 6, p[1] + 3], col)
def coral(d, x, base, h, col, depth=3, ang=0.0):
    if depth == 0 or h < 6: d.ellipse([x - 2, base - 2, x + 2, base + 2], col); return
    tx, ty = x + math.sin(ang) * h, base - math.cos(ang) * h
    d.line([x, base, tx, ty], col, max(2, depth * 2))
    for a in (-.6, .1, .7): coral(d, tx, ty, h * random.uniform(.5, .7), col, depth - 1, ang + a + random.uniform(-.2, .2))
def column(d, x, top, w, col, broken=0):
    d.rectangle([x, top + broken, x + w, H], col); d.rectangle([x - 4, top + broken, x + w + 4, top + broken + 6], col); d.rectangle([x - 4, H - 10, x + w + 4, H], col)
    if broken: d.polygon([(x, top + broken), (x + w * .4, top + broken - 8), (x + w * .7, top + broken - 2), (x + w, top + broken - 12), (x + w, top + broken)], col)
def mushroom(d, x, base, h, col, rim=None):
    w = h * .7; d.polygon([(x - h * .07, base), (x - h * .04, base - h), (x + h * .04, base - h), (x + h * .07, base)], col)
    d.pieslice([x - w, base - h - w * .7, x + w, base - h + w * .7], 180, 360, col)
    if rim:
        d.arc([x - w, base - h - w * .7, x + w, base - h + w * .7], 180, 360, rim, 2)
        for k in range(4): d.ellipse([x - w * .6 + k * w * .4, base - h - w * .45 + (k % 2) * 6, x - w * .6 + k * w * .4 + 4, base - h - w * .45 + (k % 2) * 6 + 3], rim)
def leaves(d, x, y, r, col, n=7):
    for k in range(n): a = random.uniform(0, 6.28); rr = random.uniform(.4, 1) * r; d.ellipse([x + math.cos(a) * r * .7 - rr * .6, y + math.sin(a) * r * .4 - rr * .45, x + math.cos(a) * r * .7 + rr * .6, y + math.sin(a) * r * .4 + rr * .45], col)
def dots(d, n, cols, box=(0, 0, W, H)):
    for _ in range(n): x, y = random.randint(box[0], box[2] - 1), random.randint(box[1], box[3] - 1); d.point((x, y), random.choice(cols))

# ================================================================ 第2ワールド：沈んだ海の都
# ---- 1 難破船の浜（砂の地面、月夜の海、難破船）
tiles('beach', ((40, 34, 30), (84, 72, 56), (112, 98, 74), (150, 132, 98), (196, 178, 136)), 'earth', cap=((206, 188, 140), (236, 222, 176), (160, 142, 104)), back=((20, 28, 38), (34, 46, 58), (48, 62, 76)), pillar=((30, 22, 20), (64, 46, 36), (88, 64, 48), (110, 84, 62)))
sky('beach', (10, 20, 44), (60, 96, 120), stars=80, moon=(360, 56, 22), glowc=(150, 180, 200), clouds=(30, 46, 76))
def f(i, d):
    d.rectangle([0, 176, W, H], (26, 56, 84))                                  # 海
    for y in range(178, H, 5):
        for _ in range(26 - (y - 178) // 6): x = random.randint(0, W); d.line([x, y, x + random.randint(4, 16), y], (60, 110, 140))
    for k in range(40): d.point((330 + random.randint(-40, 60), 178 + k * 2), (190, 210, 220))   # 月の道
    for x, w, h in ((40, 70, 26), (190, 50, 16), (420, 80, 30)): d.polygon([(x, 178), (x + w * .3, 178 - h), (x + w * .7, 178 - h * .7), (x + w, 178)], (18, 30, 52))
layer('beach', 'far', f)
def f(i, d):
    c = (10, 14, 26)
    d.polygon([(250, H), (270, 190), (300, 176), (430, 168), (470, 150), (470, 204), (450, H)], c)            # 船体（かたむいている）
    for x, top in ((320, 60), (392, 86)):
        d.line([x, 176, x + 16, top], c, 5); d.line([x - 26, top + 40, x + 46, top + 30], c, 3)
        d.polygon([(x - 22, top + 44), (x + 40, top + 34), (x + 30, top + 80), (x + 6, top + 70), (x - 10, top + 92)], c)   # やぶれた帆
    for k in range(6): d.line([300 + k * 26, 172 - k, 300 + k * 26, 158 - k], c, 2)
    for x in (30, 120, 200): d.polygon([(x, H), (x + 12, H - random.randint(20, 46)), (x + 30, H - random.randint(10, 30)), (x + 50, H)], c)
    d.rectangle([0, 258, W, H], c)
layer('beach', 'near', f)
# ---- 2 さんごの洞くつ
tiles('coral', ((30, 22, 40), (70, 50, 80), (96, 70, 104), (136, 100, 136), (190, 150, 180)), 'rock', cap=((230, 120, 140), (250, 180, 180), (170, 80, 110)), accent=(255, 130, 150), back=((18, 20, 36), (30, 34, 56), (44, 50, 76)))
sky('coral', (8, 20, 40), (20, 60, 80), extra=rays((120, 220, 230), 4, 26))
def f(i, d):
    for x in range(20, W, 70): coral(d, x + random.randint(-14, 14), H, random.randint(50, 90), (70, 40, 80), 3)
    for x in range(0, W, 30): d.polygon([(x, 0), (x + 10, random.randint(20, 60)), (x + 22, 0)], (24, 30, 52))
layer('coral', 'far', f)
def f(i, d):
    for x in range(10, W, 44): kelp(d, x + random.randint(-8, 8), random.randint(60, 150), (12, 30, 40))
    dots(d, 40, [(140, 220, 230), (90, 170, 190)])
    d.rectangle([0, 262, W, H], (12, 30, 40))
layer('coral', 'near', f)
# ---- 3 沈んだ町
tiles('town', ((18, 30, 36), (44, 70, 76), (60, 92, 96), (86, 124, 124), (130, 170, 164)), 'brick', cap=((70, 130, 110), (120, 180, 150), (50, 96, 86)), accent=(90, 200, 170), wood=((20, 30, 30), (50, 70, 64), (76, 100, 90), (110, 140, 124)))
sky('town', (6, 30, 46), (30, 84, 96), extra=rays((140, 230, 220), 5, 30))
def f(i, d):
    x = 0
    while x < W:
        w = random.randint(40, 70); h = random.randint(60, 140); c = (20, 50, 62)
        d.rectangle([x, H - h, x + w, H], c); d.polygon([(x - 6, H - h), (x + w / 2, H - h - random.randint(20, 40)), (x + w + 6, H - h)], c)
        for wy in range(H - h + 12, H - 20, 26):
            for wx in range(x + 8, x + w - 10, 18): d.rectangle([wx, wy, wx + 7, wy + 11], (60, 130, 130) if random.random() < .25 else (12, 34, 44))
        x += w + random.randint(4, 30)
layer('town', 'far', f)
def f(i, d):
    c = (8, 22, 30)
    for x in range(30, W, 150):
        d.rectangle([x, 60, x + 14, H], c); d.rectangle([x + 90, 100, x + 104, H], c); d.arc([x, 20, x + 104, 120], 180, 300, c, 8)
    for x in range(0, W, 60): kelp(d, x + random.randint(-10, 10), random.randint(30, 80), c, 2)
    d.rectangle([0, 260, W, H], c)
layer('town', 'near', f)
# ---- 4 海底の神殿
tiles('temple', ((26, 34, 54), (60, 78, 108), (84, 106, 136), (124, 148, 174), (180, 204, 220)), 'block', cap=((150, 190, 200), (210, 236, 236), (100, 136, 156)), accent=(110, 220, 210), wood=((30, 40, 60), (70, 90, 120), (110, 134, 160), (220, 190, 110)))
sky('temple', (10, 16, 44), (30, 56, 100), extra=rays((150, 190, 250), 4, 30))
def f(i, d):
    c = (26, 40, 76)
    d.polygon([(60, 70), (240, 14), (420, 70)], c); d.rectangle([60, 70, 420, 84], c)
    for x in range(76, 410, 46): column(d, x, 84, 18, c)
layer('temple', 'far', f)
def f(i, d):
    c = (10, 16, 36)
    for x, br in ((10, 0), (150, 70), (310, 0), (440, 110)): column(d, x, 20, 26, c, br)
    for x in (90, 250, 390): d.line([x, 0, x, random.randint(50, 110)], c, 2); d.ellipse([x - 6, 100, x + 6, 114], c)
    d.rectangle([0, 258, W, H], c)
layer('temple', 'near', f)
# ---- 5 深海のさけ目
tiles('abyss', ((8, 10, 24), (24, 28, 56), (36, 42, 78), (56, 66, 110), (90, 110, 160)), 'rock', cap=((50, 70, 120), (90, 130, 180), (34, 46, 86)), accent=(90, 240, 230), back=((6, 6, 16), (12, 14, 30), (20, 22, 44)))
sky('abyss', (2, 4, 14), (10, 16, 40))
def f(i, d):
    x = 0
    while x < W:
        w = random.randint(30, 70); h = random.randint(80, 210); d.polygon([(x, H), (x + w * .4, H - h), (x + w * .6, H - h * .9), (x + w, H)], (12, 18, 44)); x += int(w * .8)
    for _ in range(50):
        x, y = random.randint(0, W), random.randint(20, H - 20); c = random.choice([(90, 240, 230), (130, 160, 255), (240, 240, 150)]); d.point((x, y), c); d.point((x + 1, y), mul(c, .5)); d.point((x, y + 1), mul(c, .5))
layer('abyss', 'far', f)
def f(i, d):
    c = (4, 6, 16)
    for k in range(6): x = 60 + k * 62; d.arc([x - 30, 120, x + 50, 420], 190, 280, c, 6)      # 大きなあばら骨
    d.line([40, 232, 440, 232], c, 8)
    for x in range(10, W, 50):
        for k in range(3): xx = x + k * 6; hh = random.randint(14, 40); d.line([xx, H, xx, H - hh], c, 3); d.ellipse([xx - 3, H - hh - 4, xx + 3, H - hh + 2], (150, 60, 90))
    d.rectangle([0, 262, W, H], c)
layer('abyss', 'near', f)
# ---- 6 海の王の玉座
tiles('seathrone', ((20, 26, 60), (46, 60, 120), (66, 84, 150), (100, 124, 190), (160, 184, 230)), 'block', cap=((220, 180, 90), (250, 226, 150), (160, 124, 60)), accent=(240, 200, 100), wood=((40, 30, 20), (120, 90, 40), (190, 150, 70), (250, 220, 130)))
sky('seathrone', (8, 12, 50), (30, 60, 130), extra=both(glow((120, 190, 240), [120, 20, 360, 230], 130, 46), rays((200, 220, 255), 3, 24)))
def f(i, d):
    c = (24, 36, 90)
    for k in range(9): a = math.radians(200 + k * 17.5); d.polygon([(240, 200), (240 + math.cos(a) * 170, 200 + math.sin(a) * 170), (240 + math.cos(a + .26) * 170, 200 + math.sin(a + .26) * 170)], c if k % 2 else (30, 46, 108))   # 大きな貝のかざり
    d.rectangle([200, 150, 280, H], (18, 28, 74)); d.polygon([(196, 150), (240, 96), (284, 150)], (18, 28, 74))
layer('seathrone', 'far', f)
def f(i, d):
    c = (8, 12, 40)
    for x in (16, 136, 330, 450):
        column(d, x - 10, 0, 22, c); d.polygon([(x + 14, 30), (x + 44, 30), (x + 44, 120), (x + 29, 104), (x + 14, 120)], (60, 40, 20)); d.line([x + 14, 30, x + 44, 30], (150, 120, 50), 2)
    d.rectangle([0, 258, W, H], c)
layer('seathrone', 'near', f)

# ================================================================ 第3ワールド：毒の沼と大樹の森
# ---- 1 毒の沼
tiles('swamp', ((20, 24, 18), (46, 52, 36), (64, 72, 46), (88, 98, 60), (120, 132, 80)), 'earth', cap=((90, 110, 50), (140, 160, 70), (60, 76, 40)), back=((14, 18, 16), (24, 32, 26), (36, 46, 36)), pillar=((18, 16, 14), (40, 36, 28), (56, 50, 38), (72, 66, 50)))
sky('swamp', (20, 30, 30), (80, 100, 70), stars=20, moon=(120, 70, 26), glowc=(150, 170, 110), clouds=(50, 66, 54))
def f(i, d):
    for x in range(0, W, 22): tree(d, x + random.randint(-6, 6), H, random.randint(60, 130), (40, 56, 46), 4)
    a = Image.new('RGBA', (W, H), (0, 0, 0, 0)); da = ImageDraw.Draw(a)
    for k in range(5): da.ellipse([-60 + k * 110, 190 + (k % 2) * 16, 120 + k * 110, 250], (130, 160, 120, 70))
    i.alpha_composite(a.filter(ImageFilter.GaussianBlur(10)))                     # もや
layer('swamp', 'far', f)
def f(i, d):
    c = (12, 18, 14)
    for x in range(20, W, 110):
        xx = x + random.randint(-16, 16); tree(d, xx, H, random.randint(170, 240), c, 7)
        for k in range(8): mx = xx + random.randint(-50, 50); my = random.randint(40, 130); d.line([mx, my, mx + random.randint(-2, 2), my + random.randint(16, 44)], c, 1)   # たれさがる苔
    for x in range(0, W, 9): d.line([x, H, x + random.randint(-3, 3), H - random.randint(10, 30)], c, 1)        # あし
    d.rectangle([0, 260, W, H], c)
layer('swamp', 'near', f)
# ---- 2 大樹の根の国
tiles('roots', ((24, 16, 12), (56, 38, 26), (78, 54, 36), (106, 76, 50), (146, 110, 74)), 'earth', cap=((110, 84, 50), (160, 126, 80), (76, 56, 36)), back=((16, 12, 10), (30, 22, 18), (44, 32, 26)), pillar=((20, 14, 10), (50, 34, 22), (70, 50, 32), (92, 68, 46)))
sky('roots', (12, 8, 8), (40, 26, 18))
def f(i, d):
    for k in range(6):
        x0 = random.randint(-40, W); pts = [(x0 + math.sin(y * .02 + k) * 40 + y * (.4 if k % 2 else -.3), y) for y in range(0, H + 1, 10)]
        d.line(pts, (50, 34, 24), random.randint(14, 30))
    for _ in range(26): x, y = random.randint(0, W), random.randint(60, H - 10); d.ellipse([x - 2, y - 2, x + 2, y + 1], (120, 220, 150)); d.line([x, y, x, y + 4], (70, 130, 90))
layer('roots', 'far', f)
def f(i, d):
    c = (10, 6, 6)
    for x in range(0, W, 26):
        hh = random.randint(30, 150); pts = [(x + math.sin(y * .08 + x) * 5, y) for y in range(0, hh, 6)]; d.line(pts, c, random.randint(1, 4))
    for x in range(40, W, 140): d.arc([x - 60, 180, x + 90, 380], 180, 360, c, 12)
    d.rectangle([0, 262, W, H], c)
layer('roots', 'near', f)
# ---- 3 こずえの道（木の上。明るい緑）
tiles('canopy', ((30, 22, 14), (74, 52, 32), (100, 72, 44), (136, 100, 62), (180, 140, 90)), 'earth', cap=((70, 140, 60), (130, 200, 90), (44, 96, 46)), back=((20, 40, 28), (30, 60, 38), (44, 80, 50)), pillar=((24, 18, 12), (60, 42, 26), (84, 60, 38), (110, 82, 54)))
sky('canopy', (20, 50, 70), (110, 170, 130), stars=30, moon=(390, 50, 16), glowc=(200, 230, 190), clouds=(60, 110, 110), extra=rays((230, 250, 200), 5, 26))
def f(i, d):
    for x in range(-10, W, 90):
        xx = x + random.randint(-10, 10); d.polygon([(xx, H), (xx + 8, 0), (xx + 30, 0), (xx + 40, H)], (30, 70, 70))
        for k in range(3): leaves(d, xx + 20 + random.randint(-40, 40), random.randint(20, 150), random.randint(26, 46), (36, 90, 76))
layer('canopy', 'far', f)
def f(i, d):
    c = (10, 30, 26); c2 = (16, 44, 34)
    for y0, s in ((70, 1), (190, -1)):
        pts = [(x, y0 + math.sin(x * .013 + y0) * 18 + x * .04 * s) for x in range(-10, W + 20, 12)]; d.line(pts, c, 11)
        for p in pts[::4]: leaves(d, p[0], p[1] - 10, 24, c2 if random.random() < .5 else c, 6)
    for x in range(30, W, 70): hh = random.randint(40, 120); d.line([(x + math.sin(y * .1) * 3, 70 + y) for y in range(0, hh, 5)], c, 1)   # つる
    for k in range(4): leaves(d, k * 150 + 20, 4, 50, c, 9)
layer('canopy', 'near', f)
# ---- 4 大樹のうろ（木の中）
tiles('hollow', ((30, 18, 10), (74, 46, 24), (102, 66, 34), (138, 94, 50), (186, 136, 80)), 'rock', cap=((150, 110, 60), (200, 160, 96), (106, 74, 40)), accent=(250, 190, 80), back=((22, 14, 8), (44, 28, 16), (62, 40, 22)), wood=((30, 18, 10), (80, 52, 28), (120, 82, 44), (170, 124, 70)))
sky('hollow', (22, 12, 6), (70, 42, 20), extra=glow((240, 180, 90), [140, -60, 340, 120], 120, 40))
def f(i, d):
    for x in range(0, W, 9):
        d.line([(x + math.sin(y * .03 + x * .2) * 4, y) for y in range(0, H + 1, 12)], (50, 30, 16) if x % 18 else (40, 24, 12), 2)     # 木目
    for x, y, r in ((90, 80, 22), (300, 150, 30), (410, 60, 16)):
        d.ellipse([x - r, y - r * 1.4, x + r, y + r * 1.4], (30, 18, 10)); d.ellipse([x - r * .6, y - r, x + r * .6, y + r], (150, 110, 60)); d.ellipse([x - r * .3, y - r * .6, x + r * .3, y + r * .5], (230, 190, 110))   # ふし穴から光
layer('hollow', 'far', f)
def f(i, d):
    c = (14, 8, 4)
    for x in range(-30, W, 160): d.arc([x, 10, x + 200, 500], 180, 360, c, 16); d.rectangle([x - 8, 150, x + 8, H], c)
    for _ in range(24): x, y = random.randint(0, W), random.randint(30, 240); d.point((x, y), (255, 230, 120)); d.point((x + 1, y), (200, 150, 60))   # ほたる
    d.rectangle([0, 260, W, H], c)
layer('hollow', 'near', f)
# ---- 5 光るきのこの谷
tiles('mush', ((20, 12, 34), (48, 30, 76), (66, 44, 100), (96, 68, 136), (150, 116, 190)), 'rock', cap=((90, 220, 200), (170, 250, 230), (50, 140, 140)), accent=(120, 250, 220), back=((12, 8, 24), (24, 16, 44), (36, 26, 62)))
sky('mush', (8, 4, 24), (40, 20, 70), stars=40)
def f(i, d):
    for x in range(10, W, 64): mushroom(d, x + random.randint(-12, 12), H, random.randint(70, 150), (44, 28, 86), (110, 220, 210))
layer('mush', 'far', f)
def f(i, d):
    c = (10, 6, 26)
    for x in (40, 230, 400): mushroom(d, x, H, random.randint(150, 210), c, (70, 150, 170))
    for x in range(0, W, 30): mushroom(d, x + random.randint(-8, 8), H, random.randint(14, 34), c, (140, 250, 230))
    dots(d, 30, [(150, 250, 230), (230, 160, 250)])
    d.rectangle([0, 262, W, H], c)
layer('mush', 'near', f)
# ---- 6 大樹のいただき（雲の上）
tiles('crown', ((34, 24, 16), (80, 58, 36), (108, 80, 50), (146, 112, 70), (196, 160, 110)), 'block', cap=((110, 180, 80), (180, 230, 120), (70, 124, 60)), accent=(250, 220, 120), back=((30, 46, 40), (44, 70, 54), (60, 94, 70)), wood=((40, 28, 16), (96, 70, 40), (140, 106, 62), (196, 160, 100)))
sky('crown', (30, 40, 100), (250, 170, 130), stars=50, moon=(240, 150, 34), glowc=(255, 230, 170))
def f(i, d):
    for k in range(3):
        c = [(190, 150, 160), (150, 130, 170), (110, 110, 160)][k]; y = 170 + k * 26
        for x in range(-30, W, 40): d.ellipse([x + random.randint(-10, 10), y + random.randint(-8, 8), x + 70, y + 60], c)      # 雲の海
    d.rectangle([0, 250, W, H], (110, 110, 160))
layer('crown', 'far', f)
def f(i, d):
    c = (16, 40, 30); c2 = (24, 56, 38)
    for x0, s in ((-10, 1), (W + 10, -1)):
        pts = [(x0 + s * t * 3.2, 40 + t * .5 + math.sin(t * .05) * 16) for t in range(0, 70, 4)]; d.line(pts, (20, 14, 10), 12)
        for p in pts[::3]: leaves(d, p[0], p[1] - 8, 30, c if random.random() < .5 else c2, 8)
    for k in range(5): leaves(d, k * 110 + 20, H - 4, 40, c, 8)
layer('crown', 'near', f)

# 確認用：12枚をならべた絵（/tmp/worlds_bg.png）
names = ['beach', 'coral', 'town', 'temple', 'abyss', 'seathrone', 'swamp', 'roots', 'canopy', 'hollow', 'mush', 'crown']; p = Image.new('RGB', (W * 3, H * 4))
for k, n in enumerate(names):
    c = Image.open(A + 'background/%s_sky.png' % n).convert('RGBA'); c.alpha_composite(Image.open(A + 'background/%s_far.png' % n)); c.alpha_composite(Image.open(A + 'background/%s_near.png' % n))
    t = Image.open(A + 'tiles/%s_tiles.png' % n); c.alpha_composite(t.resize((256, 256), 0).crop((0, 0, 128, 128)), (0, 0)); p.paste(c.convert('RGB'), (k % 3 * W, k // 3 * H))
p.save('/tmp/worlds_bg.png'); print('worlds bg ok')
