#!/usr/bin/env python3
"""かがり火の移動の一覧（resources/travel.json）を、ステージのファイルから作り直す。
使い方： python3 tools/list_travel.py
ステージにかがり火や敵を足したり、ステージを組み立て直したりしたら、もう一度これを回す
（tools/web/make_web.sh は、ブラウザ用に書き出す前に自動で回す）。
中身：ステージごとの 名前・かがり火の id（入口が先頭、ボスの先が最後）・出てくる敵・ボス。
　　　names は敵の名前（{敵のファイル名: 名前}）、boss_names はボスの名前（{boss_id: 名前}）。移動の画面が使う。
"""
import json, os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
LEVELS = os.path.join(ROOT, "scenes", "levels")
SKIP = {"dev_room.tscn", "smith_room.tscn"}
NODE = re.compile(r'^\[node name="([^"]+)"(.*)\]$')
EXT = re.compile(r'^\[ext_resource .*\]$')


def attr(line, key):
    m = re.search(key + r'="([^"]*)"', line)
    return m.group(1) if m else ""


def boss_id_of(scene):
    path = os.path.join(ROOT, "scenes", "enemies", scene + ".tscn")
    with open(path, encoding="utf-8") as f:
        m = re.search(r'^boss_id = "([^"]+)"', f.read(), re.M)
    return m.group(1) if m else "ash_king"      # 書いていなければ boss.gd の最初の値


def read_level(name):
    ext = {}          # id -> path
    nodes = []        # [名前, 元のシーン, {設定}]
    with open(os.path.join(LEVELS, name), encoding="utf-8") as f:
        for line in f.read().split("\n"):
            if EXT.match(line):
                ext[attr(line, " id")] = attr(line, "path")
                continue
            m = NODE.match(line)
            if m:
                inst = re.search(r'instance=ExtResource\("([^"]+)"\)', m.group(2))
                nodes.append([m.group(1), ext.get(inst.group(1), "") if inst else "", {}, 'parent="' not in m.group(2)])
            elif nodes and " = " in line and not line.startswith("["):
                key, value = line.split(" = ", 1)
                nodes[-1][2][key] = value.strip().strip('"')
    root = next(n for n in nodes if n[3])
    out = {"path": "res://scenes/levels/" + name, "name": root[2].get("stage_subtitle", "暗いお城"), "bonfires": [], "foes": [], "boss": ""}
    for _name, scene, props, _root in nodes:
        base = os.path.basename(scene)[:-5] if scene.endswith(".tscn") else ""
        if scene.endswith("/props/bonfire.tscn"):
            out["bonfires"].append({"id": props.get("bonfire_id", "bonfire_1"), "boss": props.get("hidden_until_boss", "false") == "true",
                                    "start": props.get("start_lit", "false") == "true"})
        elif "/scenes/enemies/" in scene:
            boss = props.get("boss_id", "") or (boss_id_of(base) if base.startswith("boss_") else "")
            if boss:
                out["boss"] = boss
            elif base not in out["foes"]:
                out["foes"].append(base)
    # 入口のかがり火を先頭に、ボスの先のかがり火を最後に（ほかはファイルに書いてある順）
    out["bonfires"].sort(key=lambda b: (0 if b["start"] else 2 if b["boss"] else 1))
    return out


def foe_names():
    """敵とボスの名前（scenes/enemies/*.tscn の display_name）"""
    names, bosses = {}, {}
    folder = os.path.join(ROOT, "scenes", "enemies")
    for n in sorted(os.listdir(folder)):
        if not n.endswith(".tscn"):
            continue
        with open(os.path.join(folder, n), encoding="utf-8") as f:
            m = re.search(r'^display_name = "([^"]+)"', f.read(), re.M)
        if m and n.startswith("boss_"):
            bosses[boss_id_of(n[:-5])] = m.group(1)
        elif m:
            names[n[:-5]] = m.group(1)
    return names, bosses


def main():
    levels = [read_level(n) for n in sorted(os.listdir(LEVELS)) if n.endswith(".tscn") and n not in SKIP]
    seen = {}
    for lv in levels:
        for b in lv["bonfires"]:
            if b["id"] in seen:
                print("同じ id のかがり火が2つ：%s（%s と %s）" % (b["id"], seen[b["id"]], lv["path"]), file=sys.stderr)
            seen[b["id"]] = lv["path"]
    out = os.path.join(ROOT, "resources", "travel.json")
    with open(out, "w", encoding="utf-8") as f:
        names, bosses = foe_names()
        json.dump({"levels": levels, "names": names, "boss_names": bosses}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("travel.json：ステージ %d、かがり火 %d" % (len(levels), len(seen)))


main()
