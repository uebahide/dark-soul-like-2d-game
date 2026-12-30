# 手に持つ松明と、火台（ひだい）の絵を作る
#   python3 tools/art/torch_art.py   → assets/props/hand_torch.png（16×36、8コマ）・fire_stand.png（32×48、火なし1＋火あり8）
# 炎の色と、鉄の色は かがり火（bonfire.py）にそろえてある。
import math
import os

import numpy as np
from PIL import Image

from bonfire import FIRE, INK, IRON, WOOD

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'props')
N = 8


def put(img, x, y, c):
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((int(x), int(y)), c if len(c) == 4 else c + (255,))


def flame(img, cx, base, half, tall, f, seed=0):
    """炎1つ。base＝根もとの y。8コマで1周する"""
    ph = 2 * math.pi * f / N
    ys, xs = np.mgrid[0:img.height, 0:img.width].astype(float)
    t = (base - ys) / tall
    sway = (np.sin(ys * 0.35 - ph + seed) * 1.5 + np.sin(ys * 0.8 - 2 * ph) * 0.7) * np.clip(t, 0, 1.2)
    w = half * (1 - np.clip(t, 0, 1)) ** 0.6 * (0.75 + 0.5 * np.clip(t * 3, 0, 0.5)) + 0.3
    v = np.clip(1 - np.abs(xs - cx - sway) / w, 0, 1) ** 0.75 * np.clip(1.2 - t, 0, 1)
    n = (np.sin(xs * 0.9 + ys * 0.5 + ph) + np.sin(xs * 0.5 - ys * 0.8 - 2 * ph + 2) + np.sin(xs * 1.2 + ys + 3 * ph + 4)) / 3
    v = np.where((ys > base) | (t > 1.1), 0, v * (0.85 + 0.35 * n))
    for y in range(img.height):
        for x in range(img.width):
            k = v[y, x]
            if k < 0.12:
                continue
            c = FIRE[5] if k > .78 else FIRE[4] if k > .62 else FIRE[3] if k > .46 else FIRE[2] if k > .3 else FIRE[1] if k > .2 else FIRE[0]
            put(img, x, y, c + (255 if k > .2 else 160,))
    rnd = np.random.RandomState(5 + seed)
    for s in range(3):                         # 火の粉
        age = (f + s * 3) % N
        put(img, round(cx + rnd.uniform(-half, half) * .7 + math.sin(age + s) * 1.2), round(base - tall * .75 - age * 1.4), FIRE[3 if age < 3 else 2 if age < 6 else 1])


def hand(f):
    img = Image.new('RGBA', (16, 36), (0, 0, 0, 0))
    for y in range(19, 35):                    # 木の柄
        for x, c in ((6, INK), (7, WOOD[3]), (8, WOOD[2 if y % 4 else 1]), (9, WOOD[0])):
            put(img, x, y, c)
    for y in range(14, 20):                    # 油をしみこませた布と、鉄の輪
        half = [3, 4, 4, 4, 3, 2][y - 14]
        for x in range(-half, half):
            c = IRON[2] if y == 18 else (IRON[1] if y == 14 else ((92, 60, 40, 255) if (x + y) % 3 else (58, 38, 30, 255)))
            put(img, 8 + x, y, INK if x in (-half, half - 1) else c)
    flame(img, 7.6, 16, 5.2, 14, f)
    return img


def stand(lit, f=0):
    img = Image.new('RGBA', (32, 48), (0, 0, 0, 0))
    g = 47
    for s, col in ((0, IRON[1]), (-1, IRON[2]), (1, IRON[1])):      # 3本の足
        for i in range(17):
            u = i / 16
            x = 16 + s * (2 + 8 * u ** 1.7)
            put(img, x + 1, g - 17 + i + (0 if s else -1), INK)
            put(img, x, g - 17 + i + (0 if s else -1), col)
            put(img, x - 1, g - 17 + i + (0 if s else -1), IRON[3] if s < 0 and i < 6 else IRON[0] if s >= 0 else col)
    for x in range(10, 23):                                        # 足をつなぐ輪
        put(img, x, g - 8, IRON[2] if x < 16 else IRON[1])
        put(img, x, g - 7, INK)
    if lit:
        flame(img, 16, g - 21, 10.5, 24, f, 2)
    for y in range(9):                                             # 鉄の皿
        half = [12, 12, 11, 10, 9, 8, 6, 5, 3][y]
        for x in range(-half, half + 1):
            rim = y in (0, 1)
            sh = x / half
            c = IRON[3] if rim and sh < -.1 else IRON[2] if rim or (-.75 < sh < -.2) else IRON[1] if sh < .45 else IRON[0]
            if abs(x) == half or y == 8:
                c = INK
            if lit and y == 0 and abs(x) < half - 1:
                c = FIRE[3 if (x + f) % 3 else 4] + (255,)
            elif lit and 1 < y < 4 and (x * 3 + y) % 5 == 0 and abs(x) < half - 2:
                c = FIRE[1] + (255,)                               # 皿の すき間から もれる光
            put(img, 16 + x, g - 25 + y, c)
    if not lit:
        rnd = np.random.RandomState(4)
        for x in range(-9, 10):                                    # 燃えていない炭
            for k in range(int(3 - abs(x) / 4 + rnd.uniform(0, 1.4))):
                put(img, 16 + x, g - 26 - k, (44, 38, 42, 255) if rnd.rand() < .6 else (78, 72, 74, 255))
    return img


if __name__ == '__main__':
    a = Image.new('RGBA', (16 * N, 36))
    b = Image.new('RGBA', (32 * (N + 1), 48))
    b.paste(stand(False), (0, 0))
    for i in range(N):
        a.paste(hand(i), (16 * i, 0))
        b.paste(stand(True, i), (32 * (i + 1), 0))
    a.save(os.path.join(OUT, 'hand_torch.png'))
    b.save(os.path.join(OUT, 'fire_stand.png'))
    v = Image.new('RGBA', (b.width, 90), (40, 36, 50, 255))
    v.alpha_composite(b, (0, 0))
    v.alpha_composite(a, (0, 50))
    v.resize((v.width * 4, v.height * 4), 0).save('/tmp/art/a.png')
