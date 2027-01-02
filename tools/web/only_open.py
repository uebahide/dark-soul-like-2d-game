#!/usr/bin/env python3
"""ブラウザ版から、いま遊べるステージ（game.gd の OPEN_STAGES）に出てこない敵の絵を外す。もとのファイルは消さない。
使い方： python3 tools/web/only_open.py <export_presets.cfg の場所>   （make_web.sh が呼ぶ。終わると cfg は もとにもどる）
調べ方：外さない物（スクリプト・開いているステージ・部屋・小物）から「res://…」と「uid://…」をたどり、
どこからも使われていない 敵のシーン・動きの表（resources/*_frames.tres）・絵（assets/sprites/）だけを書き出しから外す。
OPEN_STAGES に新しいステージを足せば、そのステージの敵は自動でもどる。OPEN_STAGES が空なら何も外さない。"""
import fnmatch, glob, os, re, sys

cfg = sys.argv[1]
game = open("scripts/core/game.gd", encoding="utf-8").read()
opened = re.findall(r'"([^"]+)"', re.search(r"const OPEN_STAGES := \[([^\]]*)\]", game).group(1))
text = open(cfg, encoding="utf-8").read()
old = re.search(r'^exclude_filter="([^"]*)"', text, re.M).group(1)
if not opened:
    print("only_open: 全ステージが開いているので、何も外さない")
    sys.exit()
already = [e.strip() for e in old.split(",") if e.strip()]
EXT = ("gd", "tscn", "tres", "gdshader", "godot")

files = {}                      # 道 → 中身（字のファイルだけ）
for d, dirs, names in os.walk("."):
    dirs[:] = [x for x in dirs if not x.startswith(".") and not (d == "." and x in ("build", "tools"))]
    for n in names:
        p = os.path.relpath(os.path.join(d, n), ".").replace(os.sep, "/")
        if p.rsplit(".", 1)[-1] in EXT and not any(fnmatch.fnmatch(p, e) for e in already):
            files[p] = open(os.path.join(d, n), encoding="utf-8").read()

uid = {}                        # uid → 道
for p, t in files.items():
    m = re.match(r'\[gd_\w+[^\]]*uid="(uid://\w+)"', t)
    if m:
        uid[m.group(1)] = p
for p in glob.glob("**/*.uid", recursive=True):
    uid[open(p).read().strip()] = p[:-4]
for p in glob.glob("assets/**/*.import", recursive=True):
    m = re.search(r'^uid="(uid://\w+)"', open(p, encoding="utf-8").read(), re.M)
    if m:
        uid[m.group(1)] = p[:-7]


def may_drop(p):
    return (p.startswith("scenes/enemies/") and p.endswith(".tscn")) or (p.startswith("resources/") and p.endswith("_frames.tres")) \
        or (p.startswith("assets/sprites/") and p.endswith((".png", ".ctex", ".tres")))


keep = set()
todo = [p for p in files if not may_drop(p)]
# 名前だけで呼び出す敵：門の召喚士が、開いているステージで呼ぶ手下
pool = open("scripts/enemies/gate_summoner.gd", encoding="utf-8").read()
for s in opened:
    m = re.search(r'"%s": \[([^\]]*)\]' % s, pool)
    todo += ["scenes/enemies/%s.tscn" % n for n in (re.findall(r'"(\w+)"', m.group(1)) if m else ["soldier", "wolf"])]
while todo:
    p = todo.pop()
    if p in keep or not os.path.exists(p):
        continue
    keep.add(p)
    t = files.get(p, "")
    # 名前を組み立てて読む絵（"res://assets/sprites/spells/%s.png" など）は、あてはまる物を全部残す（2027-01-02 魔法の絵が無くてブラウザ版が止まった）
    for q in re.findall(r'res://(assets/sprites/[^"\'\s:]*%[^"\'\s:]*)', t):
        todo += glob.glob(re.sub(r"%\w", "*", q))
    todo += re.findall(r'res://([^"\'\s:]+\.\w+)', t) + [uid[u] for u in re.findall(r"uid://\w+", t) if u in uid]
    base, ext = os.path.splitext(p)          # .ctex と .tres、.png は 名前が同じ物どうし いっしょに残す
    if p.startswith("assets/sprites/"):
        todo += [q for q in (base + ".png", base + ".ctex", base + ".tres") if q != p and os.path.exists(q)]

drop = [p for p in files if may_drop(p) and p not in keep]
drop += [p for p in glob.glob("assets/sprites/**/*.*", recursive=True) if may_drop(p) and p not in keep and p not in drop]
new = ",".join(already + sorted(drop))
open(cfg, "w", encoding="utf-8").write(text.replace('exclude_filter="%s"' % old, 'exclude_filter="%s"' % new, 1))
foes = sorted(os.path.basename(p)[:-5] for p in keep if p.startswith("scenes/enemies/"))
size = sum(os.path.getsize(p) for p in drop) / 1e6
print("only_open: 開いているステージ %s／残す敵 %d（%s）／外す %d ファイル・もとの大きさ %.1fMB" % (opened, len(foes), " ".join(foes), len(drop), size))
