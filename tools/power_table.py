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
# 2026-12-31 ユーザー「ボスの実際の防御力や攻撃力が思ったほど大したことない。目安に到達していなくても第五ステージは余裕で勝ててしまった」
# → 前は 38回・4.5発。弱攻撃の3連は 1.2秒で 3.4回ぶん入るので、38回ぶんは 斬りつづけて14秒。強攻撃・魔法・サブ武器・盾返しもある。
#   受けるほうも、回復びん4本・回復の魔法・防御力のステータス・盾があるので、4.5発どころか 10発以上たえられた。
BOSS_HITS = 80.0     # 目安どおりなら、弱攻撃 何回ぶんで ボスを倒せるか（斬りつづけて約30秒。よけながらで 1分半〜2分の戦い）
BOSS_KILL = 3.2      # 目安どおりなら、ボスの攻撃 何発で負けるか（回復なし。びんを使えば 8発くらい）
BASE_DAMAGE = 20.0   # 主人公の弱攻撃のもとの値（player.gd の base_damage）
STRENGTH_UP = 0.05   # 筋力1回で増える攻撃（game.gd の STRENGTH_UP と同じ）
VITALITY_UP = 10.0   # 生命力1回で増えるHP（game.gd の VITALITY_UP と同じ）
LEVEL_STEP = 2       # ステータスを何回上げると、レベルが1上がるか（game.gd の LEVEL_STEP と同じ）
# 目安の主人公の ステータスの振り方。ステータスは5つ（生命力・持久力・筋力・防御力・魔力）なので、ふつうに振ると 筋力は4割くらい。
# 2026-12-31 ユーザー「目安攻撃力に対して目安レベルが低すぎる」（第4ステージで レベル31・攻撃力82・HP300。目安は レベル22・攻撃力113 だった）
# → 前は「85％を筋力に」で計算していて、そのレベルで その攻撃力には とどかなかった。ユーザーの実際の育ち方に合わせた。
STR_SHARE = 0.40     # 筋力に入れる割合
VIT_SHARE = 0.18     # 生命力に入れる割合（のこりは 持久力・防御力・魔力。防御力のぶんは計算に入れない＝防御力を上げた人は そのぶん楽になる）
START = {"points": 0, "atk": 0.0, "plus": 0, "def": 0.0, "hp": 0}     # ゲームを始めたときの主人公

# 2027-01-02 ユーザー「武器や防具の強化の恩恵を感じない」→ 装備の数字を大きく、レベル上げは補助にした。atk・def・hp は 新しい装備の数字、plus は武器を鍛えた段（1段 ＋10％）。
# ステージ → 目安。points ステータスを上げた回数（生命力＋持久力＋筋力）／atk 武器の攻撃力アップ／def 受けるダメージを減らす割合（よろい＋盾など）／
# hp かぶとなどのHPアップ／magic 魔法のレベル／flask 回復びんの数／hits・kill ふつうの敵を倒す回数・負けるまでの回数
# points は「そのボスの前までの敵とボスを ひととおり倒す経験値の 約4.4倍（第1ステージは3倍、第2は3倍、第3は4倍）を、全部レベルアップに使った」くらい。
# やられて やり直すぶん・素材集め・強い敵のごほうびで、実際は それくらい たまる（2026-12-31、ユーザーが第4ステージのボスの前で 60回＝レベル31 だった）。
# 画面に出るレベルは 1 + points ÷ LEVEL_STEP（game.gd の LEVEL_STEP と同じ数にする）。
# 武器と防具は「そのステージまでに取れる素材で作れる物」。
GOALS = {
    "stage1_forest":    {"points": 12,  "atk": 0.40, "plus": 0, "def": 0.20, "hp": 0,   "magic": 1, "flask": 3, "hits": 3.0, "kill": 9.0},
    "stage2_castle":    {"points": 26,  "atk": 0.80, "plus": 1, "def": 0.22, "hp": 35,  "magic": 1, "flask": 3, "hits": 3.2, "kill": 8.5},
    "stage3_dungeon":   {"points": 46,  "atk": 1.05, "plus": 2, "def": 0.32, "hp": 60,  "magic": 2, "flask": 4, "hits": 4.4, "kill": 6.0},
    "stage4_cathedral": {"points": 60,  "atk": 1.30, "plus": 2, "def": 0.40, "hp": 85,  "magic": 2, "flask": 4, "hits": 4.6, "kill": 6.0},
    "stage5_forge":     {"points": 74,  "atk": 1.55, "plus": 2, "def": 0.40, "hp": 85,  "magic": 3, "flask": 4, "hits": 4.8, "kill": 5.5},
    "stage6_tomb":      {"points": 92,  "atk": 1.80, "plus": 2, "def": 0.45, "hp": 85,  "magic": 3, "flask": 5, "hits": 5.0, "kill": 5.5},
    "w2_1_beach":       {"points": 106, "atk": 2.20, "plus": 2, "def": 0.54, "hp": 135,  "magic": 3, "flask": 5, "hits": 4.6, "kill": 6.0},
    "w2_2_coral":       {"points": 114, "atk": 2.40, "plus": 2, "def": 0.54, "hp": 135,  "magic": 3, "flask": 5, "hits": 4.8, "kill": 6.0},
    "w2_3_town":        {"points": 130, "atk": 2.55, "plus": 2, "def": 0.58, "hp": 135,  "magic": 4, "flask": 5, "hits": 5.0, "kill": 5.5},
    "w2_4_temple":      {"points": 140, "atk": 2.70, "plus": 2, "def": 0.58, "hp": 170, "magic": 4, "flask": 6, "hits": 5.0, "kill": 5.5},
    "w2_5_abyss":       {"points": 150, "atk": 2.90, "plus": 2, "def": 0.62, "hp": 170, "magic": 4, "flask": 6, "hits": 5.2, "kill": 5.0},
    "w2_6_seathrone":   {"points": 160, "atk": 3.05, "plus": 2, "def": 0.62, "hp": 170, "magic": 4, "flask": 6, "hits": 5.2, "kill": 5.0},
    "w3_1_swamp":       {"points": 174, "atk": 3.20, "plus": 2, "def": 0.62, "hp": 170, "magic": 4, "flask": 6, "hits": 4.8, "kill": 6.0},
    "w3_2_roots":       {"points": 186, "atk": 3.20, "plus": 2, "def": 0.62, "hp": 170, "magic": 4, "flask": 6, "hits": 5.0, "kill": 5.5},
    "w3_3_canopy":      {"points": 198, "atk": 3.40, "plus": 2, "def": 0.62, "hp": 200, "magic": 4, "flask": 6, "hits": 5.2, "kill": 5.5},
    "w3_4_hollow":      {"points": 212, "atk": 3.55, "plus": 2, "def": 0.66, "hp": 200, "magic": 5, "flask": 7, "hits": 5.2, "kill": 5.0},
    "w3_5_mush":        {"points": 228, "atk": 3.70, "plus": 2, "def": 0.66, "hp": 235, "magic": 5, "flask": 7, "hits": 5.4, "kill": 5.0},
    "w3_6_crown":       {"points": 242, "atk": 3.90, "plus": 2, "def": 0.70, "hp": 235, "magic": 5, "flask": 7, "hits": 5.4, "kill": 5.0},
}

# 道中の敵を、前のボスの目安と このボスの目安の どのあたりに合わせるか（0.5＝まん中、1.0＝このボスの目安）。
# 2026-12-30 ユーザー「第二ステージをクリアしたレベルでは、第三ステージが簡単すぎる」→ 第3ステージから先は、
# このボスの目安に近い強さ（0.8）にして、倒すまでの回数 hits を＋1、負けるまでの回数 kill を−2 した（下限 5）。
# 最初の2つのボスは、少しだけ やさしく（ステージ → [倒すまでの回数, 負けるまでの回数]）。ほかは BOSS_HITS・BOSS_KILL
BOSS_EASY = {"stage1_forest": [50.0, 4.5], "stage2_castle": [70.0, 3.5]}

LEAD = {"stage1_forest": 0.5, "stage2_castle": 0.5}
LEAD_LATER = 0.8

# とても強い中ボス（ボスの部屋ではない所にいる）：敵のファイル名 → 倒すまでの回数・負けるまでの回数
ELITES = {
    "w2_den_boss": {"hits": 70.0, "kill": 3.4},
}

# もらえる経験値の倍率は、前の表（2026-12-30 の STAGE_POWER）のまま。強さを変えても、育つ速さは変えないため
OLD_HP = {
    "stage1_forest": 1.0, "stage2_castle": 1.2, "stage3_dungeon": 1.4, "stage4_cathedral": 1.6, "stage5_forge": 1.85, "stage6_tomb": 2.1,
    "w2_1_beach": 1.3, "w2_2_coral": 1.4, "w2_3_town": 1.5, "w2_4_temple": 1.6, "w2_5_abyss": 1.7, "w2_6_seathrone": 1.8,
    "w3_1_swamp": 1.4, "w3_2_roots": 1.5, "w3_3_canopy": 1.6, "w3_4_hollow": 1.7, "w3_5_mush": 1.85, "w3_6_crown": 2.0,
}


# 2026-12-31 ユーザー「モンスターが多い」→ 森の敵を 43体 → 26体 に減らした。もらえる経験値が半分近くになるので、
# 森だけ 1体ぶんを 1.6倍にして、ひととおり倒すと ステータスを 約9回 上げられるようにした（前は 約11回）。
# 森のボスの目安も 18回 → 12回（レベル10 → 7）に下げた：休んでも敵が復活しなくなり、何周もかせぐ遊び方では なくなったため
# 2027-01-02 ユーザー「最初のステージでは経験値を今の半分ぐらいの量しか もらえないように。レベル7に到達するのが簡単すぎる」
# → 森は 敵（1.6 → 0.8）・ボス・落ちている かたまり（pickup）の 全部を半分にした
SOULS_UP = {"stage1_forest": 0.8}
BOSS_SOULS = {"stage1_forest": 0.5}
PICKUP = {"stage1_forest": 0.5}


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
    strength = round(g["points"] * STR_SHARE)
    vitality = round(g["points"] * VIT_SHARE)
    attack = BASE_DAMAGE * (1.0 + STRENGTH_UP * strength) * (1.0 + g["atk"]) * (1.0 + 0.1 * g["plus"])
    hp = 100.0 + VITALITY_UP * vitality + g["hp"]
    return attack, hp


def between(a, b, lead=0.5):
    """道中の敵は、前のボスの目安と このボスの目安の 間の強さに合わせる。lead 0.5＝まん中、1.0＝このボスの目安そのもの。"""
    return {k: a[k] + (b[k] - a[k]) * lead for k in ("points", "atk", "plus", "def", "hp")}


def level_of(g):
    return 1 + int(g["points"]) // LEVEL_STEP


# 敵の顔ぶれが変わっても、強さの倍率を変えないステージ（自動の計算は「まん中の敵」で決まるので、弱い敵を足すと ほかの敵まで強くなってしまう）。
# 2027-01-02：武器と防具の数字を大きくしたので、そのころの装備＋レベルで 前と同じ回数になるように直した（森 1.25・1.15、城 1.6・1.35 から。回数は tools/hit_table.py）
# 2027-01-01：森の坂に小さい敵を足したら、攻撃が 1.15 → 1.42 に上がったので止めた
FIXED = {"stage1_forest": {"hp": 1.36, "atk": 1.20}, "stage2_castle": {"hp": 1.92, "atk": 1.45}}      # 第2ステージ：まだボスが無いので 手で決めた（森より少しだけ強い）


def main():
    foes = read_enemies()
    stages = {}
    bosses = {}
    elites = {}
    before = START
    for key, g in GOALS.items():
        with open(os.path.join(ROOT, "scenes", "levels", key + ".tscn"), encoding="utf-8") as f:
            text = f.read()
        ext = dict((m.group(2), m.group(1)) for m in re.finditer(r'path="res://scenes/enemies/([^"]+)\.tscn" id="([^"]+)"', text))
        here = [ext[m.group(1)] for m in re.finditer(r'instance=ExtResource\("([^"]+)"\)', text) if m.group(1) in ext]
        attack, hp = goal_stats(g)
        way = between(before, g, LEAD.get(key, LEAD_LATER))
        way_attack, way_hp = goal_stats(way)
        before = g
        normal = [n for n in here if foes[n]["boss"] == "" and n not in ELITES]
        # 魔法使い3種は、わざと ふつうの敵の1.8倍のHPにした手ごわい敵。そのまま数えると ほかの敵のHPが下がるので、1.8で割って数える
        mid_hp = statistics.median([foes[n]["hp"] / (1.8 if re.search(r"(^|_)(nurse|summoner|mage)$", n) else 1.0) for n in normal])
        mid_hit = statistics.median([statistics.mean(foes[n]["hits"]) for n in normal if foes[n]["hits"]])
        stages[key] = {
            "hp": round(g["hits"] * way_attack / mid_hp, 2),
            "atk": round(way_hp / (g["kill"] * mid_hit * (1.0 - way["def"])), 2),
            "souls": round((1.0 + (OLD_HP[key] - 1.0) * 0.5) * SOULS_UP.get(key, 1.0), 2),
            "goal": {"level": level_of(g), "attack": round(attack), "hp": round(hp), "def": g["def"], "magic": g["magic"], "flask": g["flask"]},
        }
        stages[key].update(FIXED.get(key, {}))
        if key in PICKUP:
            stages[key]["pickup"] = PICKUP[key]       # 落ちている経験値の かたまり（scripts/world/pickup.gd）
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
                "hp": round(BOSS_EASY.get(key, [BOSS_HITS])[0] * attack / 10.0) * 10,
                "atk": round(hp / (BOSS_EASY.get(key, [0, BOSS_KILL])[1] * statistics.mean(b["hits"]) * (1.0 - g["def"])), 2),
                "souls": round((1.0 + (OLD_HP[key] * 1.2 - 1.0) * 0.5) * BOSS_SOULS.get(key, 1.0), 2),
                "stage": key,
            }
            if len(sys.argv) > 1:
                print("%-16s Lv%2d 攻撃%3d HP%3d ｜ 敵 HP×%.2f 攻撃×%.2f（まん中 HP%3.0f・%2.0f）｜ ボス %-14s HP %5d（今 %4.0f）攻撃×%.2f → 1発 %2.0f〜%2.0f" % (
                    key, level_of(g), attack, hp, stages[key]["hp"], stages[key]["atk"], mid_hp, mid_hit, b["boss"], bosses[b["boss"]]["hp"],
                    b["hp"] * OLD_HP[key] * 1.2, bosses[b["boss"]]["atk"],
                    min(b["hits"]) * bosses[b["boss"]]["atk"] * (1 - g["def"]), max(b["hits"]) * bosses[b["boss"]]["atk"] * (1 - g["def"])))
    if len(sys.argv) > 1:
        return
    with open(os.path.join(ROOT, "resources", "power.json"), "w", encoding="utf-8") as f:
        json.dump({"stages": stages, "bosses": bosses, "elites": elites}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("power.json：ステージ %d、ボス %d" % (len(stages), len(bosses)))


main()
