# 装備の重ね絵を1枚にまとめる道具（hero_parts.py が使う）。
# ・絵の すきとおり具合（アルファ）が 0 でない所が「置きかえる所」。もとの絵を消すだけの所は、アルファ 1 の黒にする（目には見えない）
# ・コマごとに「変わる所の四角」を出す。ゲーム（game.gd の hero_texture）は その四角だけを重ねるので、速い
import numpy as np
CW, CH = 128, 96          # 1コマの大きさ（ゲームでの大きさ。hero.py の W, H）


def pack(patch, mask):
    """patch：装備を着けた絵（RGBA の配列）、mask：置きかえる所（True/False）。→（1枚にした絵, 四角の表 [[x, y, w, h], …]）"""
    out = np.zeros_like(patch); out[mask] = patch[mask]
    gone = mask & (patch[..., 3] == 0); out[gone] = (0, 0, 0, 1)
    k = patch.shape[1] // (CW * 8); cw, ch = CW * k, CH * k; rects = []
    for cy in range(0, patch.shape[0], ch):
        for cx in range(0, patch.shape[1], cw):
            m = mask[cy:cy + ch, cx:cx + cw]
            if not m.any():
                continue
            ys = np.where(m.any(axis=1))[0]; xs = np.where(m.any(axis=0))[0]
            rects.append([int(cx + xs[0]), int(cy + ys[0]), int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1)])
    return out, rects
