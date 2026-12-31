"""画面の部品の絵（assets/ui）を、2倍の細かさにする道具。ui_art.py の save が使う。
・smooth：ななめの段々を なめらかにしながら2倍にする（1ドットを 2×2 に分け、角だけ となりの色にする）
・bevel ：枠の絵用。色の境い目に、細い光（上と左）と影（下と右）を1本ずつ入れて、彫ったように見せる
・grade ：バーの中身用。色の段を なめらかな ぼかしにする
出した絵は hd.save で .ctex（見かけの大きさは もとのまま）になるので、置く場所や のびる枠の数字は 変えなくてよい。"""
import numpy as np
from PIL import Image


def smooth(img):
    a = np.array(img.convert('RGBA')); h, w = a.shape[:2]
    v = a.view(np.uint32).reshape(h, w).copy(); v[a[..., 3] == 0] = 0           # すきとおった所は 全部同じ色とみなす
    p = np.pad(v, 1, mode='edge'); A = p[:-2, 1:-1]; D = p[2:, 1:-1]; C = p[1:-1, :-2]; B = p[1:-1, 2:]
    out = np.zeros((h * 2, w * 2), np.uint32)
    out[0::2, 0::2] = np.where((C == A) & (C != D) & (A != B), A, v)
    out[0::2, 1::2] = np.where((A == B) & (A != C) & (B != D), B, v)
    out[1::2, 0::2] = np.where((D == C) & (D != B) & (C != A), C, v)
    out[1::2, 1::2] = np.where((B == D) & (B != A) & (D != C), D, v)
    return Image.fromarray(out.view(np.uint8).reshape(h * 2, w * 2, 4), 'RGBA')


def bevel(img, amount=0.20, dark=40):
    """img：もう2倍にした絵。明るい色（金の線など）の 上と左のふちを明るく、下と右のふちを暗くする"""
    a = np.array(img.convert('RGBA')).astype(np.float32); rgb = a[..., :3]; al = a[..., 3]
    lum = rgb.mean(axis=2); solid = (al > 200) & (lum > dark)
    key = (a[..., 0].astype(np.int64) * 65536 + a[..., 1] * 256 + a[..., 2]).astype(np.int64) + (al > 0) * (1 << 24)
    p = np.pad(key, 1, mode='edge')
    up = p[:-2, 1:-1] != key; lf = p[1:-1, :-2] != key; dn = p[2:, 1:-1] != key; rt = p[1:-1, 2:] != key
    hi = solid & (up | lf) & ~(dn | rt); lo = solid & (dn | rt) & ~(up | lf)
    rgb[hi] = np.clip(rgb[hi] * (1 + amount) + 255 * amount * 0.25, 0, 255); rgb[lo] = rgb[lo] * (1 - amount * 1.1)
    a[..., :3] = rgb
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def grade(img):
    """バーの中身（上から下へ 色の段）を、2倍の高さの なめらかな ぼかしにする"""
    w, h = img.size
    return img.resize((w * 2, h * 2), Image.BICUBIC)


def soft(img, edge=6):
    """全画面の背景用：中は なめらかに2倍、ふちの edge ドットだけは くっきり2倍"""
    w, h = img.size
    out = img.resize((w * 2, h * 2), Image.BICUBIC); sharp = smooth(img)
    m = Image.new('L', (w * 2, h * 2), 255); m.paste(0, (edge * 2, edge * 2, (w - edge) * 2, (h - edge) * 2))
    out.paste(sharp, (0, 0), m)
    return out
