"""強い敵が持っている鍵のアイコン3つ（ワールドごと）：assets/icons/foekey_1〜3.png（48×48、2倍の細かさ）
動かし方：python3 tools/art/monsters/foe_keys.py"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
S = 12
OUT = os.path.join(os.path.dirname(__file__), "../../../assets/icons")


def shape(k):
    """たてに立てた鍵の形（白＝鍵）。k＝ワールド"""
    im = Image.new("L", (48 * S, 48 * S), 0)
    d = ImageDraw.Draw(im)
    p = lambda *a: [v * S for v in a]
    d.rounded_rectangle(p(22, 19, 26, 44), 1.2 * S, fill=255)      # 軸
    for y in (20.5, 23.5):
        d.rounded_rectangle(p(20, y, 28, y + 2), S, fill=255)      # 輪かざり
    if k == 1:      # 鉄と金：三つ葉の頭に、しゃれこうべの穴
        for x, y, r in ((24, 7.5, 5.5), (17.5, 13.5, 5.2), (30.5, 13.5, 5.2)):
            d.ellipse(p(x - r, y - r, x + r, y + r), fill=255)
        d.ellipse(p(18, 7, 30, 19), fill=255)
        for x, y, r in ((24, 7, 2.3), (17, 13.7, 2.2), (31, 13.7, 2.2)):
            d.ellipse(p(x - r, y - r, x + r, y + r), fill=0)
        d.ellipse(p(20.6, 11.5, 23.3, 14.8), fill=0); d.ellipse(p(24.7, 11.5, 27.4, 14.8), fill=0)
        teeth = [(26, 33, 33, 36), (26, 38, 34, 41), (31, 38, 34, 43.5), (30, 33, 33, 38)]
    elif k == 2:    # 海：巻き貝と、波の歯
        d.ellipse(p(13, 1.5, 35, 21.5), fill=255)
        d.arc(p(16.5, 4.8, 31.5, 18.5), 40, 350, fill=0, width=int(1.7 * S))
        d.arc(p(20.3, 8, 28.3, 15.4), 200, 520, fill=0, width=int(1.5 * S))
        for i in range(5):
            x = 14 + i * 4.6
            d.polygon(p(x, 5 - (2 if i in (1, 3) else 0) + abs(i - 2) * 2.4, x + 1.8, -0.2 + abs(i - 2) * 2.4, x + 3.6, 5 + abs(i - 2) * 2.0), fill=255)
        teeth = [(26, 32, 32, 34.5), (26, 36.5, 35, 39), (26, 41, 32, 43.5)]
    else:           # 森：輪になった枝と、葉
        d.ellipse(p(14, 1.5, 34, 20.5), fill=255); d.ellipse(p(17.6, 5, 30.4, 17), fill=0)
        for a, b, c in (((15, 13), (10.5, 17.5), (17, 18)), ((33, 13), (37.5, 17.5), (31, 18))):
            d.polygon([q * S for t in (a, b, c) for q in t], fill=255)
        d.ellipse(p(21, 8, 27, 14.5), fill=255)
        d.line(p(24, 14, 24, 20), fill=255, width=2 * S); d.line(p(24, 9, 24, 3), fill=255, width=2 * S)
        teeth = [(26, 34, 34, 36.5), (31.5, 31, 34, 36.5), (26, 40, 31.5, 42.5)]
    for t in teeth:
        d.rectangle(p(*t), fill=255)
    return im


PAL = {1: ((70, 44, 20), (196, 146, 62), (255, 236, 170)), 2: ((20, 58, 66), (92, 176, 168), (236, 255, 236)), 3: ((34, 44, 14), (132, 146, 52), (255, 232, 140))}


def draw(k):
    m = shape(k).rotate(-38, Image.BICUBIC, center=(24 * S, 23 * S))
    a = np.asarray(m, float) / 255
    h = sum(np.asarray(m.filter(ImageFilter.GaussianBlur(r * S)), float) / 255 for r in (.35, .8, 1.5)) / 3      # ふくらみ
    gy, gx = np.gradient(h * 2.6 * S)
    n = np.dstack([-gx, -gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    l = np.array([-.55, -.68, .48]); l /= np.linalg.norm(l)
    lit = np.clip(n @ l, 0, 1)
    rng = np.random.default_rng(k)
    rust = np.asarray(Image.fromarray((rng.random((26, 26)) * 255).astype("uint8")).resize(m.size, Image.BICUBIC), float) / 255
    t = np.clip(lit * 1.15 + .04 - .22 * (rust > .66), 0, 1)[..., None]
    lo, mid, hi = (np.array(c, float) for c in PAL[k])
    c = np.where(t < .55, lo + (mid - lo) * t / .55, mid + (hi - mid) * (t - .55) / .45)
    rgba = np.dstack([c, a * 255])
    prem = np.dstack([c * a[..., None], a * 255])
    sm = np.asarray(Image.fromarray(prem.clip(0, 255).astype("uint8"), "RGBA").resize((48, 48), Image.BOX), float)
    al = sm[..., 3:] / 255
    rgb = sm[..., :3] / np.maximum(al, .02)
    solid = al[..., 0] > .42
    edge = solid.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        edge |= np.roll(solid, (dy, dx), (0, 1))
    edge[0] = edge[-1] = False; edge[:, 0] = edge[:, -1] = False
    out = np.zeros((48, 48, 4), "uint8")
    out[edge] = (18, 12, 14, 255)
    out[solid] = np.dstack([rgb.clip(0, 255), np.full((48, 48), 255.)])[solid].astype("uint8")
    Image.fromarray(out).save(f"{OUT}/foekey_{k}.png")
    return Image.fromarray(out)


if __name__ == "__main__":
    s = Image.new("RGB", (48 * 3, 48), (60, 58, 70))
    for k in (1, 2, 3):
        i = draw(k); s.paste(i, (48 * (k - 1), 0), i)
    s.resize((48 * 3 * 8, 48 * 8), 0).save("/tmp/w/keys.png")
