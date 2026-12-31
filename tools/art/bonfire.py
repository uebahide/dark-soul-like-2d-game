# 【前の絵】いまのかがり火は props_real.py の bonfire()（2倍の細かさ、assets/props/bonfire.ctex）。ここは色（torch_art.py が使う）を残すため
# かがり火の絵を作る → /tmp/bonfire_old.png（64×64 のコマが横に9つ：火なし1＋火あり8）
#   python3 tools/art/bonfire.py            絵を作る
#   python3 tools/art/bonfire.py preview    大きくした見本も /tmp/bonfire_preview.png に出す
# 形：石の輪の中に まきを組み、鉄の三脚から「残り火のかご」を下げた、このゲームだけの かがり火。
# コマの大きさや数を変えたら、tools/build_project.gd の strip_frames("bonfire", …) と
# scenes/props/bonfire.tscn の Sprite の offset、scripts/ui/level_screen.gd も合わせる。
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = '/tmp/bonfire_old.png'
W, H = 64, 64
LIT = 8                      # 火ありのコマ数（最後が最初につながる）
GROUND = 62                  # 地面の高さ（コマの中の y）
CX = 32
CAGE_Y = 20                  # 残り火のかごの まん中の高さ

INK = (14, 11, 18, 255)
IRON = [(24, 22, 30, 255), (52, 50, 62, 255), (92, 92, 108, 255), (150, 152, 170, 255)]
STONE = [(34, 32, 40, 255), (62, 60, 70, 255), (96, 94, 104, 255), (138, 136, 142, 255)]
WOOD = [(30, 20, 16, 255), (66, 42, 28, 255), (104, 68, 42, 255), (150, 104, 64, 255)]
ASH = [(40, 37, 42, 255), (70, 66, 70, 255), (120, 114, 112, 255), (176, 170, 160, 255)]
FIRE = [(120, 26, 18), (204, 62, 22), (244, 128, 36), (255, 196, 76), (255, 240, 176), (255, 252, 232)]


def put(img, x, y, c):
    if 0 <= x < W and 0 <= y < H:
        img.putpixel((int(x), int(y)), c)


def line(img, x0, y0, x1, y1, c):
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    for i in range(n + 1):
        t = i / max(1, n)
        put(img, round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)


def stone(img, cx, cy, rx, ry, seed, warm=0.0):
    """丸い石1つ。上が明るく下が暗い。warm は火の照り返し（0〜1）"""
    rnd = np.random.RandomState(seed)
    for y in range(-ry - 1, ry + 2):
        for x in range(-rx - 1, rx + 2):
            d = (x / (rx + 0.5)) ** 2 + (y / (ry + 0.5)) ** 2
            if d > 1.0:
                continue
            edge = d > 0.7
            shade = (y / max(1, ry)) * 0.9 + (x / max(1, rx)) * 0.25 + rnd.uniform(-0.18, 0.18)
            c = STONE[0] if edge and (y >= 0 or abs(x) >= rx) else STONE[3] if shade < -0.55 else STONE[2] if shade < 0.05 else STONE[1]
            if warm > 0.0 and y <= 0:
                k = warm * (0.55 if shade < -0.2 else 0.3)
                c = (min(255, int(c[0] + 120 * k)), min(255, int(c[1] + 52 * k)), int(c[2] * (1 - 0.35 * k)), 255)
            put(img, cx + x, cy + y, c)
    for x in range(-rx + 1, rx):                       # 地面に落ちる影
        put(img, cx + x, cy + ry + 1, INK)


def log(img, x0, y0, x1, y1, thick, seed, glow=0.0):
    """まき1本（x0,y0 が手前のはし）。glow は燃えて赤く光るひび（0〜1）"""
    rnd = np.random.RandomState(seed)
    n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
    nx, ny = -(y1 - y0), (x1 - x0)
    ln = math.hypot(nx, ny) or 1.0
    nx, ny = nx / ln, ny / ln
    if ny > 0:
        nx, ny = -nx, -ny                              # 法線は上向き
    for i in range(n + 1):
        t = i / n
        px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        for k in range(-thick, thick + 1):
            u = k / max(1, thick)                      # 1 が上のふち、-1 が下のふち
            c = WOOD[3] if u > 0.55 else WOOD[2] if u > -0.1 else WOOD[1] if u > -0.7 else WOOD[0]
            if rnd.rand() < 0.05:
                c = WOOD[1]
            burnt = t > 0.55                           # 火に入っている側は こげて黒い
            if burnt:
                c = WOOD[0] if u < 0.4 else WOOD[1]
                if glow > 0.0 and rnd.rand() < 0.34 * glow:
                    c = FIRE[2] + (255,) if rnd.rand() < 0.6 else FIRE[3] + (255,)
            put(img, round(px + nx * k), round(py + ny * k), c)
    # 手前の切り口（年輪）
    for y in range(-thick, thick + 1):
        for x in range(-thick, thick + 1):
            d = math.hypot(x, y) / (thick + 0.4)
            if d <= 1.0:
                put(img, x0 + x, y0 + y, WOOD[0] if d > 0.8 else WOOD[3] if d > 0.45 else WOOD[2])


def tripod(img, lit, back):
    """鉄の三脚。back=True は奥の1本、False は手前の2本と かご"""
    apex = (CX, 6)
    if back:
        line(img, CX + 3, GROUND - 6, apex[0], apex[1] + 1, IRON[0])
        line(img, CX + 4, GROUND - 6, apex[0] + 1, apex[1] + 1, IRON[1])
        return
    for sx in (-1, 1):
        fx = CX + sx * 21
        line(img, fx, GROUND - 1, apex[0] + sx, apex[1], IRON[0])
        line(img, fx - sx, GROUND - 1, apex[0], apex[1], IRON[2] if sx < 0 else IRON[1])
        put(img, fx, GROUND, IRON[0])
        put(img, fx - sx, GROUND, IRON[1])
        put(img, fx + sx, GROUND, IRON[0])
    # てっぺんの しばり目と、とがった先
    for y, wdt in ((3, 0), (4, 0), (5, 1), (6, 2), (7, 2), (8, 1)):
        for x in range(-wdt, wdt + 1):
            put(img, CX + x, y, IRON[3] if x < 0 and y in (6, 7) else IRON[2] if y in (6, 7) else IRON[1])
    put(img, CX - 2, 9, IRON[1])
    put(img, CX + 2, 9, IRON[1])
    # くさり
    for y in range(9, CAGE_Y - 5):
        put(img, CX, y, IRON[2] if y % 2 == 0 else IRON[0])
    # 残り火のかご（鉄のわく。火がつくと中が光る）
    top, bot = CAGE_Y - 5, CAGE_Y + 5
    core = [FIRE[5], FIRE[4], FIRE[3], FIRE[2]] if lit else None
    for y in range(top, bot + 1):
        half = [1, 3, 4, 4, 4, 4, 4, 4, 3, 2, 1][y - top]
        for x in range(-half, half + 1):
            rim = abs(x) == half or y in (top, bot)
            bar = x in (-2, 2) or y == CAGE_Y + 2
            if rim or bar:
                c = IRON[3] if (x < 0 and y < CAGE_Y) and rim else IRON[2] if rim and x <= 0 else IRON[1]
                if lit and not rim:
                    c = (120, 60, 30, 255)
            elif lit:
                d = math.hypot(x, (y - CAGE_Y) * 0.9)
                c = core[min(3, int(d))] + (255,)
            else:
                c = (30, 24, 28, 255) if (x + y) % 2 else (46, 36, 36, 255)
            put(img, CX + x, y, c)
    put(img, CX, bot + 1, IRON[1])
    put(img, CX, bot + 2, IRON[2])


def flame_field(f):
    """炎の強さ（0〜1）の地図。f はコマ番号。サインの重ね合わせで、最後のコマが最初につながる"""
    ph = 2.0 * math.pi * f / LIT
    ys, xs = np.mgrid[0:H, 0:W].astype(float)
    base = GROUND - 9                                   # 炎の根もと
    t = (base - ys) / 30.0                              # 0 が根もと、1 がいちばん上
    sway = (np.sin(ys * 0.21 - ph) * 2.2 + np.sin(ys * 0.47 - 2 * ph + 1.3) * 1.1) * np.clip(t, 0, 1.2)
    half = 11.5 * (1.0 - np.clip(t, 0, 1)) ** 0.62 + 0.4
    body = 1.0 - np.abs(xs - CX - sway) / half
    body = np.clip(body, 0, 1) ** 0.8 * np.clip(1.15 - t, 0, 1)
    # 上へ流れる ゆらぎ（3つの波。位相がコマで1周する）
    n = (np.sin(xs * 0.55 + ys * 0.33 + ph) + np.sin(xs * 0.31 - ys * 0.52 - 2 * ph + 2.0)
         + np.sin(xs * 0.83 + ys * 0.71 + 3 * ph + 4.0)) / 3.0
    tongues = np.sin((xs - CX) * 0.62 + np.sin(ys * 0.3 - ph) * 1.2) * 0.5 + 0.5      # 炎の舌の たてのすじ
    v = body * (0.78 + 0.3 * n) + body * tongues * 0.22 * np.clip(t * 2.0, 0, 1)
    v = np.where((ys > base + 1) | (t > 1.12), 0.0, v)
    # 根もとは横に広がる
    foot = np.clip(1.0 - np.abs(xs - CX) / 11.0, 0, 1) * np.clip(1.0 - np.abs(ys - base) / 3.5, 0, 1)
    return np.maximum(v, foot * 0.72)


def draw_flame(img, f):
    v = flame_field(f)
    for y in range(H):
        for x in range(W):
            k = v[y, x]
            if k < 0.16:
                continue
            c = FIRE[5] if k > 0.8 else FIRE[4] if k > 0.66 else FIRE[3] if k > 0.5 else FIRE[2] if k > 0.34 else FIRE[1] if k > 0.23 else FIRE[0]
            a = 255 if k > 0.23 else 170
            put(img, x, y, c + (a,))
    # ちぎれて上がる火と、火の粉（コマごとに少しずつ上へ）
    rnd = np.random.RandomState(7)
    for s in range(7):
        x0 = CX + rnd.randint(-9, 10)
        speed = rnd.uniform(2.6, 4.2)
        start = rnd.randint(0, LIT)
        drift = rnd.uniform(-0.7, 0.7)
        age = (f - start) % LIT
        y = GROUND - 26 - age * speed
        x = x0 + drift * age + math.sin(age * 1.3 + s) * 1.2
        if y < 2:
            continue
        c = FIRE[4] if age < 2 else FIRE[3] if age < 4 else FIRE[2] if age < 6 else FIRE[1]
        put(img, round(x), round(y), c + (255,))
        if age < 3 and s % 2 == 0:
            put(img, round(x), round(y) + 1, FIRE[2] + (255,))


def frame(lit, f=0):
    img = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    warm = 1.0 if lit else 0.0
    # 地面の影と灰
    d.ellipse([CX - 22, GROUND - 5, CX + 22, GROUND + 1], fill=(12, 10, 16, 150))
    d.ellipse([CX - 15, GROUND - 9, CX + 15, GROUND - 2], fill=ASH[0])
    d.ellipse([CX - 12, GROUND - 9, CX + 12, GROUND - 4], fill=ASH[1])
    rnd = np.random.RandomState(3)
    for _ in range(26):
        x, y = CX + rnd.randint(-12, 13), GROUND - 3 - rnd.randint(0, 6)
        put(img, x, y, ASH[3] if rnd.rand() < 0.35 else ASH[2])
    tripod(img, lit, True)
    # 奥の石
    for i, (dx, rx, ry) in enumerate([(-13, 4, 3), (-5, 4, 3), (4, 5, 3), (13, 4, 3)]):
        stone(img, CX + dx, GROUND - 10, rx, ry, 20 + i, warm * 0.5)
    # まき（奥から手前へ組む）
    log(img, CX - 16, GROUND - 9, CX + 5, GROUND - 19, 2, 31, warm)
    log(img, CX + 16, GROUND - 9, CX - 5, GROUND - 20, 2, 32, warm)
    log(img, CX - 7, GROUND - 8, CX + 2, GROUND - 23, 2, 33, warm)
    log(img, CX + 8, GROUND - 8, CX - 1, GROUND - 22, 2, 34, warm)
    if lit:
        draw_flame(img, f)
        # 炎の手前に見える まきの先（黒いかげ）
        log(img, CX - 16, GROUND - 9, CX - 9, GROUND - 12, 2, 31, 0.0)
        log(img, CX + 16, GROUND - 9, CX + 9, GROUND - 12, 2, 32, 0.0)
        for (x, y) in [(CX - 8, GROUND - 13), (CX + 8, GROUND - 13)]:      # 炎に入る所は赤く光る
            put(img, x, y, FIRE[2] + (255,))
            put(img, x, y - 1, FIRE[1] + (255,))
        # 灰の上の おき火
        for i in range(9):
            x, y = CX + rnd.randint(-11, 12), GROUND - 4 - rnd.randint(0, 3)
            on = (i + f) % 3 != 0
            put(img, x, y, (FIRE[3] if on else FIRE[1]) + (255,))
    else:
        # 火なし：白い灰と、こげたまき。かすかな赤い点が1つだけ残る
        for _ in range(7):
            x, y = CX + rnd.randint(-6, 7), GROUND - 14 - rnd.randint(0, 6)
            put(img, x, y, ASH[3] if rnd.rand() < 0.5 else ASH[2])
        put(img, CX + 1, GROUND - 10, (150, 50, 30, 255))
    # 手前の石（まきの根もとを かくす）
    for i, (dx, dy, rx, ry) in enumerate([(-19, 0, 3, 2), (-12, -1, 4, 3), (-2, 0, 5, 3), (8, -1, 4, 3), (16, 0, 3, 3), (22, 1, 2, 2)]):
        stone(img, CX + dx, GROUND - 3 + dy, rx, ry, 40 + i, warm * (0.9 if abs(dx) < 12 else 0.55))
    tripod(img, lit, False)
    if lit:
        # かごの明かり：まわりに ほのかな光
        for (dx, dy) in [(-6, 0), (6, 0), (0, -7), (-5, -4), (5, -4), (-5, 4), (5, 4)]:
            if img.getpixel((CX + dx, CAGE_Y + dy))[3] == 0:
                put(img, CX + dx, CAGE_Y + dy, (255, 170, 70, 90 if (f + dx) % 2 == 0 else 60))
    return img


def sheet():
    out = Image.new('RGBA', (W * (1 + LIT), H), (0, 0, 0, 0))
    out.paste(frame(False), (0, 0))
    for f in range(LIT):
        out.paste(frame(True, f), (W * (1 + f), 0))
    return out


if __name__ == '__main__':
    img = sheet()
    img.save(OUT)
    print('bonfire ok', img.size)
    if len(sys.argv) > 1 and sys.argv[1] == 'preview':
        bg = Image.new('RGBA', img.size, (26, 22, 34, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 4, img.height * 4), Image.NEAREST).save('/tmp/bonfire_preview.png')
