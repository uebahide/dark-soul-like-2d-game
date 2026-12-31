"""ブラウザ版のデータを小さくする：Godot が読みこんだ絵（.godot/imported/*.ctex）の中身（WebP）を、もっと強く圧縮し直す。
絵は1ドットも変わらない（可逆のまま）。Godot の書く WebP は圧縮が弱いので、2〜3割 小さくなる。
make_web.sh が、読みこみ（--import）のあと・書き出しの前に呼ぶ。済んだ絵は .godot/squeezed.json に覚えて、次からは とばす。
使い方： python3 tools/web/squeeze_tex.py        （プロジェクトのフォルダで）"""
import glob, hashlib, io, json, os, struct, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
D = '.godot/imported/'
NOTE = '.godot/squeezed.json'


def md5(b):
    return hashlib.md5(b).hexdigest()


def squeeze(path):
    b = open(path, 'rb').read()
    if len(b) < 64 or b[:4] != b'GST2':
        return path, None, 0, 0
    fmt, w, h, mips, pix = struct.unpack('<IHHII', b[36:52])
    size = struct.unpack('<I', b[52:56])[0]
    if fmt != 2 or mips != 0 or 56 + size != len(b) or b[56:60] != b'RIFF':       # WebP が1枚だけ入った絵だけを あつかう
        return path, md5(b), len(b), len(b)
    old = Image.open(io.BytesIO(b[56:]))
    o = io.BytesIO(); old.save(o, 'WEBP', lossless=True, quality=100, method=6, exact=True); new = o.getvalue()
    if len(new) >= size * 0.97:
        return path, md5(b), len(b), len(b)
    back = Image.open(io.BytesIO(new))
    if back.mode != old.mode or not (np.asarray(back) == np.asarray(old)).all():      # 念のため：もどした絵が同じか
        return path, md5(b), len(b), len(b)
    out = b[:52] + struct.pack('<I', len(new)) + new
    open(path, 'wb').write(out)
    m = path[:-5] + '.md5'                       # Godot は ここの dest_md5 で「読みこみ直すか」を決める → 合わせておく
    if os.path.exists(m):
        t = open(m).read().split('\n')
        t = [('dest_md5="%s"' % md5(out)) if l.startswith('dest_md5=') else l for l in t]
        open(m, 'w').write('\n'.join(t))
    return path, md5(out), len(b), len(out)


if __name__ == '__main__':
    done = json.load(open(NOTE)) if os.path.exists(NOTE) else {}
    todo = []
    for p in sorted(glob.glob(D + '*.ctex')):
        if done.get(p) != md5(open(p, 'rb').read()):
            todo.append(p)
    a = b = 0
    with Pool(max(1, os.cpu_count() or 2)) as pool:
        for p, h, x, y in pool.imap_unordered(squeeze, todo, chunksize=4):
            if h:
                done[p] = h
            a += x; b += y
    done = {p: h for p, h in done.items() if os.path.exists(p)}
    json.dump(done, open(NOTE, 'w'))
    print('squeeze: %d枚 %.1fMB → %.1fMB' % (len(todo), a / 1048576, b / 1048576))
