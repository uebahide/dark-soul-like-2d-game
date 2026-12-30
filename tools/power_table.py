#!/usr/bin/env python3
"""ボスごとの「目安の強さ」から、敵とボスの強さの表（resources/power.json）を作る。
使い方： python3 tools/power_table.py        （表を作り直す）
         python3 tools/power_table.py show   （作らずに、数字だけ見る）

考え方（2026-12-30 にユーザーが決めた形）：
・ボス1体ずつに、たどり着くころの「目安」を決める（下の GOALS）：レベル・武器の攻撃力アップ・
  受けるダメージを減らす割合・かぶとなどのHPアップ・魔法のレベル。
・目安どおりの主人公が、ボスを BOSS_HITS 回の弱攻撃で倒せて、BOSS_KILL 発くらうと負ける、にそろえる。
・道中の敵は、そのステージの「ふつうの敵」（まん中の強さの敵）を FOE_HITS 回で倒せて、FOE_KILL 発で負ける、にそろえる。
・敵1体ずつのもとの数字（scenes/enemies の max_hp や攻撃の damage）は、そのステージの中での強い・弱いの差として生きる。
目安を変えたいときは GOALS を直して、これを回す。敵やステージを変えたときも回す（make_web.sh が自動で回す）。
"""
import json, os, re, statistics, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
BOSS_HITS = 38.0     # 目安どおりなら、弱攻撃 何回ぶんで ボスを倒せるか
BOSS_KILL = 4.5      # 目安どおりなら、ボスの攻撃 何発で負けるか（回復なし）
BASE_DAMAGE = 20.0   # 主人公の弱攻撃のもとの値（player.gd の base_damage）

# ステージ → 目安。level レベル／atk 武器の攻撃力アップ／def 受けるダメージを減らす割合（よろい＋盾など）／
# hp かぶとなどのHPアップ／magic 魔法のレベル／flask 回復びんの数／hits・kill ふつうの敵を倒す回数・負けるまでの回数
# レベルは「そのステージまでの敵を1回ずつ倒して もらえる残り火の半分を、レベルアップに使った」くらい。
# 武器と防具は「そのステージまでに取れる素材で作れる物」。
GOALS = {
    "stage1_forest":    {"level": 7,  "atk": 0.15, "def": 0.10, "hp": 0,   "magic": 1, "flask": 3, "hits": 3.0, "kill": 9.0},
    "stage2_castle":    {"level": 11, "atk": 0.25, "def": 0.12, "hp": 20,  "magic": 1, "flask": 3, "hits": 3.2, "kill": 8.5},
    "stage3_dungeon":   {"level": 16, "atk": 0.35, "def": 0.18, "hp": 35,  "magic": 2, "flask": 4, "hits": 3.4, "kill": 8.0},
    "stage4_cathedral": {"level": 20, "atk": 0.45, "def": 0.25, "hp": 50,  "magic": 2, "flask": 4, "hits": 3.6, "kill": 8.0},
    "stage5_forge":     {"level": 25, "atk": 0.55, "def": 0.25, "hp": 50,  "magic": 3, "flask": 4, "hits": 3.8, "kill": 7.5},
    "stage6_tomb":      {"level": 30, "atk": 0.65, "def": 0.30, "hp": 50,  "magic": 3, "flask": 5, "hits": 4.0, "kill": 7.5},
    "w2_1_beach":       {"level": 34, "atk": 0.80, "def": 0.40, "hp": 80,  "magic": 3, "flask": 5, "hits": 3.6, "kill": 8.0},
    "w2_2_coral":       {"level": 37, "atk": 0.90, "def": 0.40, "hp": 80,  "magic": 3, "flask": 5, "hits": 3.8, "kill": 8.0},
    "w2_3_town":        {"level": 40, "atk": 0.95, "def": 0.45, "hp": 80,  "magic": 4, "flask": 5, "hits": 4.0, "kill": 7.5},
    "w2_4_temple":      {"level": 43, "atk": 1.00, "def": 0.45, "hp": 100, "magic": 4, "flask": 6, "hits": 4.0, "kill": 7.5},
    "w2_5_abyss":       {"level": 46, "atk": 1.10, "def": 0.50, "hp": 100, "magic": 4, "flask": 6, "hits": 4.2, "kill": 7.0},
    "w2_6_seathrone":   {"level": 50, "atk": 1.15, "def": 0.50, "hp": 100, "magic": 4, "flask": 6, "hits": 4.2, "kill": 7.0},
    "w3_1_swamp":       {"level": 54, "atk": 1.20, "def": 0.50, "hp": 100, "magic": 4, "flask": 6, "hits": 3.8, "kill": 8.0},
    "w3_2_roots":       {"level": 58, "atk": 1.20, "def": 0.50, "hp": 100, "magic": 4, "flask": 6, "hits": 4.0, "kill": 7.5},
    "w3_3_canopy":      {"level": 62, "atk": 1.30, "def": 0.50, "hp": 120, "magic": 4, "flask": 6, "hits": 4.2, "kill": 7.5},
    "w3_4_hollow":      {"level": 66, "atk": 1.35, "def": 0.55, "hp": 120, "magic": 5, "flask": 7, "hits": 4.2, "kill": 7.0},
    "w3_5_mush":        {"level": 71, "atk": 1.50, "def": 0.55, "hp": 140, "magic": 5, "flask": 7, "hits": 4.4, "kill": 7.0},
    "w3_6_crown":       {"level": 76, "atk": 1.50, "def": 0.60, "hp": 140, "magic": 5, "flask": 7, "hits": 4.4, "kill": 6.5},
}

# とても強い中ボス（ボスの部屋ではない所にいる）：敵のファイル名 → 倒すまでの回数・負けるまでの回数
ELITES = {
    "w2_den_boss": {"hits": 45.0, "kill": 4.0},
}

# もらえる残り火の倍率は、前の表（2026-12-30 の STAGE_POWER）のまま。強さを変えても、育つ速さは変えないため
OLD_HP = {
    "stage1_forest": 1.0, "stage2_castle": 1.2, "stage3_dungeon": 1.4, "stage4_cathedral": 1.6, "stage5_forge": 1.85, "stage6_tomb": 2.1,
    "w2_1_beach": 1.3, "w2_2_coral": 1.4, "w2_3_town": 1.5, "w2_4_temple": 1.6, "w2_5_abyss": 1.7, "w2_6_seathrone": 1.8,
    "w3_1_swamp": 1.4, "w3_2_roots": 1.5, "w3_3_canopy": 1.6, "w3_4_hollow": 1.7, "w3_5_mush": 1.85, "w3_6_crown": 2.0,
}


def number(text, key, default):
    m = re.search(r"^%s = ([\d.]+)" % key, text, re.M)
    return float(m.group(1)) if m else default


def read_enemies():
    out = {}
    folder = os.path.join(ROOT, "scenes", "enemies")
    for name in os.listdir(folder):
        if not name.endswith(".tscn"):
            continue
        with open(os.path.join(folder, name), encoding="utf-8") as f:
            text = f.read()
        hits = [float(x) for x in re.findall(r"^damage = ([\d.]+)", text, re.M) if float(x) > 0]
        boss = re.search(r'^boss_id = "([^"]+)"', text, re.M)
        if name.startswith("boss_"):
            hits.append(number(text, "move_damage", 22.0))
        out[name[:-5]] = {"hp": number(text, "max_hp", 60.0), "hits": hits,
                          "boss": boss.group(1) if boss else ("ash_king" if name.startswith("boss_") else "")}
    return out


def goal_stats(g):
    points = g["level"] - 1
    strength = round(points * 0.4)
    vitality = round(points * 0.4)
    attack = BASE_DAMAGE * (1.0 + 0.08 * strength) * (1.0 + g["atk"])
    hp = 100.0 + 15.0 * vitality + g["hp"]
    return attack, hp


def main():
    foes = read_enemies()
    stages = {}
    bosses = {}
    elites = {}
    for key, g in GOALS.items():
        with open(os.path.join(ROOT, "scenes", "levels", key + ".tscn"), encoding="utf-8") as f:
            text = f.read()
        ext = dict((m.group(2), m.group(1)) for m in re.finditer(r'path="res://scenes/enemies/([^"]+)\.tscn" id="([^"]+)"', text))
        here = [ext[m.group(1)] for m in re.finditer(r'instance=ExtResource\("([^"]+)"\)', text) if m.group(1) in ext]
        attack, hp = goal_stats(g)
        normal = [n for n in here if foes[n]["boss"] == "" and n not in ELITES]
        mid_hp = statistics.median([foes[n]["hp"] for n in normal])
        mid_hit = statistics.median([statistics.mean(foes[n]["hits"]) for n in normal if foes[n]["hits"]])
        stages[key] = {
            "hp": round(g["hits"] * attack / mid_hp, 2),
            "atk": round(hp / (g["kill"] * mid_hit * (1.0 - g["def"])), 2),
            "souls": round(1.0 + (OLD_HP[key] - 1.0) * 0.5, 2),
            "goal": {"level": g["level"], "attack": round(attack), "hp": round(hp), "def": g["def"], "magic": g["magic"], "flask": g["flask"]},
        }
        for n in set(here):
            b = foes[n]
            if n in ELITES:
                elites[n] = {
                    "hp": round(ELITES[n]["hits"] * attack / 10.0) * 10,
                    "atk": round(hp / (ELITES[n]["kill"] * statistics.mean(b["hits"] or [20.0]) * (1.0 - g["def"])), 2),
                    "souls": stages[key]["souls"],
                }
                continue
            if b["boss"] == "" or not n.startswith("boss_"):
                continue
            bosses[b["boss"]] = {
                "hp": round(BOSS_HITS * attack / 10.0) * 10,
                "atk": round(hp / (BOSS_KILL * statistics.mean(b["hits"]) * (1.0 - g["def"])), 2),
                "souls": round(1.0 + (OLD_HP[key] * 1.2 - 1.0) * 0.5, 2),
                "stage": key,
            }
            if len(sys.argv) > 1:
                print("%-16s Lv%2d 攻撃%3d HP%3d ｜ 敵 HP×%.2f 攻撃×%.2f（まん中 HP%3.0f・%2.0f）｜ ボス %-14s HP %5d（今 %4.0f）攻撃×%.2f → 1発 %2.0f〜%2.0f" % (
                    key, g["level"], attack, hp, stages[key]["hp"], stages[key]["atk"], mid_hp, mid_hit, b["boss"], bosses[b["boss"]]["hp"],
                    b["hp"] * OLD_HP[key] * 1.2, bosses[b["boss"]]["atk"],
                    min(b["hits"]) * bosses[b["boss"]]["atk"] * (1 - g["def"]), max(b["hits"]) * bosses[b["boss"]]["atk"] * (1 - g["def"])))
    if len(sys.argv) > 1:
        return
    with open(os.path.join(ROOT, "resources", "power.json"), "w", encoding="utf-8") as f:
        json.dump({"stages": stages, "bosses": bosses, "elites": elites}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("power.json：ステージ %d、ボス %d" % (len(stages), len(bosses)))


main()
