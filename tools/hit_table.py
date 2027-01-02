#!/usr/bin/env python3
"""森と城の敵を、弱攻撃 何回で倒せて、何発で負けるか。「何も無し・武器と防具だけ・レベルだけ・両方」をくらべる。
使い方： python3 tools/hit_table.py
レベルは power_table.py の目安（筋力4割・生命力2割弱）。武器と防具は、そのころ作れる物。
合言葉：武器だけ・レベルだけ では はっきり大変で、両方そろうと 森 3回くらい・城 3〜4回くらい。"""
import json, math, os, re, statistics, sys
sys.argv = sys.argv[:1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
src = open(os.path.join(ROOT, "tools", "power_table.py"), encoding="utf-8").read().replace("\nmain()\n", "\n")
P = {"__file__": os.path.abspath(__file__)}
exec(compile(src, "power_table", "exec"), P)
ITEMS = open(os.path.join(ROOT, "scripts", "core", "items.gd"), encoding="utf-8").read()
ROWS = json.load(open(os.path.join(ROOT, "resources", "power.json"), encoding="utf-8"))["stages"]


def item(i):
    line = re.search(r'^\t"%s": \{"slot".*$' % i, ITEMS, re.M)[0]
    return {k: float((re.search(r'"%s": ([\d.]+)' % k, line) or [0, 0])[1]) for k in ("atk", "def", "hp", "defense")} | {"name": re.search(r'"name": "([^"]+)"', line)[1]}


def hero(points, weapon, plus, wear):
    s, v = round(points * P["STR_SHARE"]), round(points * P["VIT_SHARE"])
    attack = 20.0 * (1 + P["STRENGTH_UP"] * s) * (1 + (item(weapon)["atk"] if weapon else 0)) * (1 + 0.1 * plus)
    left, hp, d = 1.0, 100.0 + P["VITALITY_UP"] * v, 0.0
    for w in wear:
        left *= 1 - item(w)["def"]; hp += item(w)["hp"]; d += item(w)["defense"]
    return attack, hp / (left * (1 - 0.02 * d))


foes = P["read_enemies"]()
SETS = {"stage1_forest": (12, "bone_sword", ["leather_armor"]), "stage2_castle": (26, "iron_sword", ["bone_armor", "bone_helm"])}
for key, (points, weapon, wear) in SETS.items():
    text = open(os.path.join(ROOT, "scenes", "levels", key + ".tscn"), encoding="utf-8").read()
    ext = {m[2]: m[1] for m in re.finditer(r'path="res://scenes/enemies/([^"]+)\.tscn" id="([^"]+)"', text)}
    here = sorted({ext[m[1]] for m in re.finditer(r'instance=ExtResource\("([^"]+)"\)', text) if m[1] in ext and not ext[m[1]].startswith("boss_")})
    ways = [("何も無し", 0, None, 0, []), ("装備だけ", 0, weapon, 0, wear), ("レベルだけ", points, None, 0, []), ("両方", points, weapon, 0, wear), ("両方＋2", points, weapon, 2, wear), ("両方＋5", points, weapon, 5, wear)]
    print("\n■ %s（%s、レベル%d）  倒す回数／負けるまでの発数" % (key, item(weapon)["name"], 1 + points // 2))
    print("%-22s" % "敵" + "".join("%12s" % w[0] for w in ways))
    for n in here:
        f = foes[n]
        cells = []
        for _, pts, w, plus, wr in ways:
            a, h = hero(pts, w, plus, wr)
            kill = math.ceil(f["hp"] * ROWS[key]["hp"] / a - 0.001)
            die = math.ceil(h / (statistics.mean(f["hits"]) * ROWS[key]["atk"])) if f["hits"] else 0
            cells.append("%d／%d" % (kill, die))
        print("%-22s" % n + "".join("%14s" % c for c in cells))
